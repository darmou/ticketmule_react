require 'rails_helper'

RSpec.describe Api::V1::ServerSentEventsController, type: :controller do
  include Devise::Test::ControllerHelpers

  describe 'GET #watch' do
    it 'rejects clients without a signed-in session' do
      get :watch

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe '#watch' do
    let(:stream) { double('stream', write: nil, close: nil) }

    before do
      controller.response = response
      allow(controller.response).to receive(:stream).and_return(stream)
    end

    it 'keeps one stream open, emits only changes, and closes on disconnect' do
      initial = { ticket: [2, Time.utc(2026, 12, 4), 2], user: [1, nil, 1], contact: [1, nil, 1] }
      updated = initial.merge(ticket: [3, Time.utc(2026, 12, 5), 3])
      deleted = updated.merge(contact: [0, nil, nil])
      allow(controller).to receive(:resource_versions).and_return(initial, initial, updated, deleted)
      polls = 0
      allow(controller).to receive(:sleep).with(described_class::POLL_INTERVAL) do
        polls += 1
        raise ActionController::Live::ClientDisconnected if polls == 4
      end

      controller.watch

      expect(stream).to have_received(:write).with(a_string_including("event: ready\n")).once
      expect(stream).to have_received(:write).with(a_string_including("event: ticket\n")).once
      expect(stream).to have_received(:write).with(a_string_including("event: contact\n")).once
      expect(stream).not_to have_received(:write).with(a_string_including("event: user\n"))
      expect(stream).to have_received(:write).with(": heartbeat\n\n").exactly(3).times
      expect(stream).to have_received(:close).once
      expect(controller.response.headers['X-Accel-Buffering']).to eq('no')
    end

    it 'closes the stream but does not hide unexpected server errors' do
      allow(controller).to receive(:resource_versions).and_raise(ActiveRecord::StatementInvalid, 'query failed')

      expect { controller.watch }.to raise_error(ActiveRecord::StatementInvalid, 'query failed')
      expect(stream).to have_received(:close)
    end
  end

  describe '#resource_versions' do
    it 'detects creation, updates, and deletion without caching stale query results' do
      initial = controller.send(:resource_versions)
      contact = Contact.create!(last_name: 'Live', email: 'live@example.com')
      created = controller.send(:resource_versions)
      expect(created[:contact]).not_to eq(initial[:contact])

      contact.update!(updated_at: 1.day.from_now)
      updated = controller.send(:resource_versions)
      expect(updated[:contact]).not_to eq(created[:contact])

      contact.destroy!
      expect(controller.send(:resource_versions)[:contact]).to eq(initial[:contact])
    end
  end
end
