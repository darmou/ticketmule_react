require 'rails_helper'

RSpec.describe 'Ticket filters', type: :request do
  let!(:user) do
    User.create!(username: 'filter_user', email: 'filter@example.com', password: 'password123',
                 first_name: 'Filter', last_name: 'User')
  end
  let(:headers) { { 'X-User-Email' => user.email, 'X-User-Token' => user.authentication_token } }
  let(:group) { Group.create!(name: 'Support') }
  let(:status) { Status.create!(name: 'Open') }
  let(:priority) { Priority.create!(name: 'Normal') }
  let(:time_type) { TimeType.create!(name: 'Billable') }
  let(:contact) { Contact.create!(last_name: 'Contact', email: 'contact@example.com') }

  around { |example| Time.use_zone('America/Chicago') { example.run } }

  before do
    allow(TicketAlertMailer).to receive(:ticket_alert)
  end

  def create_ticket(attributes = {})
    Ticket.create!({
      title: 'Network & email + VPN #1', details: 'Connection problem',
      group: group, status: status, priority: priority, time_type: time_type,
      contact: contact, creator: user, owner: user
    }.merge(attributes))
  end

  def filter(search)
    get '/api/v1/tickets', params: { search: search }, headers: headers
  end

  def ticket_ids
    expect(response).to have_http_status(:ok)
    response.parsed_body.fetch('data').map { |ticket| ticket.fetch('id') }
  end

  it 'combines partial title matching with every dropdown filter' do
    matching = create_ticket
    create_ticket(title: 'Unrelated ticket')
    create_ticket(group: Group.create!(name: 'Other'))
    create_ticket(status: Status.create!(name: 'Closed'))
    create_ticket(priority: Priority.create!(name: 'Urgent'))
    create_ticket(time_type: TimeType.create!(name: 'Non-billable'))
    create_ticket(contact: Contact.create!(last_name: 'Other', email: 'other@example.com'))
    create_ticket(owner: User.create!(username: 'other', email: 'other@example.com',
                                     password: 'password123', first_name: 'Other', last_name: 'User'))

    filter(title: '& email + VPN #', group_id: group.id, contact_id: contact.id,
           status_id: status.id, priority_id: priority.id, time_type_id: time_type.id, owned_by: user.id)

    expect(ticket_ids).to eq([matching.id])
    expect(response.parsed_body.fetch('pagy')).to include('count' => 1, 'page' => 1)
  end

  it 'includes both endpoints of a date range but excludes the next midnight across daylight saving' do
    create_ticket(created_at: Time.zone.parse('2026-03-07 23:59:59'))
    first = create_ticket(created_at: Time.zone.parse('2026-03-08 00:00:00'))
    last = create_ticket(created_at: Time.zone.parse('2026-03-09 23:59:59'))
    create_ticket(created_at: Time.zone.parse('2026-03-10 00:00:00'))

    filter(created_at_gte: '2026-03-08', created_at_lt: '2026-03-09')

    expect(ticket_ids).to contain_exactly(first.id, last.id)
  end

  it 'supports a From date without a To date' do
    create_ticket(created_at: Time.zone.parse('2026-03-07 23:59:59'))
    matching = create_ticket(created_at: Time.zone.parse('2026-03-08 00:00:00'))

    filter(created_at_gte: '2026-03-08')

    expect(ticket_ids).to eq([matching.id])
  end

  it 'supports a To date without a From date' do
    matching = create_ticket(created_at: Time.zone.parse('2026-03-08 23:59:59'))
    create_ticket(created_at: Time.zone.parse('2026-03-09 00:00:00'))

    filter(created_at_lt: '2026-03-08')

    expect(ticket_ids).to eq([matching.id])
  end

  it 'combines date ranges with title and dropdown filters' do
    matching = create_ticket(created_at: Time.zone.parse('2026-03-08 12:00:00'))
    create_ticket(created_at: Time.zone.parse('2026-03-09 12:00:00'))
    create_ticket(title: 'Unrelated ticket', created_at: matching.created_at)
    create_ticket(group: Group.create!(name: 'Other'), created_at: matching.created_at)

    filter(title: 'VPN', group_id: group.id, created_at_gte: '2026-03-08', created_at_lt: '2026-03-08')

    expect(ticket_ids).to eq([matching.id])
  end

  it 'ignores blank fields' do
    matching = create_ticket

    filter(title: '', group_id: '', created_at_gte: '', created_at_lt: '')

    expect(ticket_ids).to eq([matching.id])
  end

  it 'returns no records when nothing matches' do
    create_ticket

    filter(title: 'Missing')

    expect(ticket_ids).to be_empty
  end

  it 'rejects invalid dates with a useful error' do
    filter(created_at_gte: '2026-02-30')

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body.fetch('message')).to include('valid dates')
  end

  it 'rejects reversed date ranges with a useful error' do
    filter(created_at_gte: '2026-03-09', created_at_lt: '2026-03-08')

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body.fetch('message')).to eq('To date must be on or after From date.')
  end
end
