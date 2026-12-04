require 'rails_helper'

RSpec.describe 'Live updates', type: :system, committed_database: true do
  self.use_transactional_tests = false

  before do
    driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1000]
    # Rails disables Live controller threads in tests; exercise real streaming here.
    allow_any_instance_of(Api::V1::ServerSentEventsController).to receive(:new_controller_thread) do |controller, &block|
      controller.send(:original_new_controller_thread, &block)
    end
    allow_any_instance_of(Api::V1::ServerSentEventsController).to receive(:clean_up_thread_locals) do |controller, *args|
      controller.send(:original_clean_up_thread_locals, *args)
    end
    User.create!(username: 'live_user', email: 'live@example.com', password: 'password123',
                 first_name: 'Live', last_name: 'User')
  end

  after { page.driver.quit }

  it 'restores login in a new tab and signs both tabs out through the server' do
    visit '/'
    fill_in 'Username:', with: 'live_user'
    fill_in 'Password:', with: 'password123'
    click_button 'Sign In'
    expect(page).to have_text('Signed in as')
    first_tab = current_window
    second_tab = open_new_window

    within_window second_tab do
      visit '/tickets'
      expect(page).to have_text('Signed in as')
      expect(page).to have_css('h2', text: 'Tickets')
      expect(page).not_to have_button('Sign In')
      accept_confirm('Really sign out?') { click_link 'Sign out' }
      expect(page).to have_button('Sign In')
      page.refresh
      expect(page).to have_button('Sign In')
    end

    within_window first_tab do
      expect(page).to have_button('Sign In')
      fill_in 'Username:', with: 'live_user'
      fill_in 'Password:', with: 'password123'
      click_button 'Sign In'
      expect(page).to have_text('Signed in as')
    end
    second_tab.close
  end

  it 'shares one persistent stream across navigation, refreshes changed lists, and closes on sign-out' do
    visit '/'
    page.execute_script(<<~JS)
      const NativeEventSource = window.EventSource;
      window.liveStreams = [];
      window.EventSource = class extends NativeEventSource {
        constructor(...args) {
          super(...args);
          window.liveStreams.push(this);
          this.events = [];
          for (const event of ["ready", "ticket", "contact", "user"]) {
            this.addEventListener(event, () => {
              this.events.push(event);
              document.body.dataset.liveEvent = event;
            });
          }
        }
      };
    JS
    fill_in 'Username:', with: 'live_user'
    fill_in 'Password:', with: 'password123'
    click_button 'Sign In'
    expect(page).to have_text('Signed in as')
    expect(page).to have_link('Contacts')
    expect(page).to have_css('body[data-live-event="ready"]', wait: 10)

    click_link 'Contacts', exact: true
    expect(page).to have_css('h2', text: 'Contacts')
    contact = Contact.create!(last_name: 'StreamContact', email: 'stream@example.com')
    expect(page).to have_text('StreamContact', wait: 10)
    expect(page.evaluate_script('window.liveStreams[0].events.includes("ready")')).to be(true)
    contact.update!(last_name: 'UpdatedContact')
    expect(page).to have_text('UpdatedContact', wait: 10)
    expect(page).not_to have_text('StreamContact')
    contact.destroy!
    expect(page).to have_text('0 contacts found.', wait: 10)
    expect(page).not_to have_text('UpdatedContact')

    click_link 'Tickets', exact: true
    expect(page).to have_css('h2', text: 'Tickets')
    click_link 'Users', exact: true
    expect(page).to have_css('h2', text: 'Users')
    expect(page.evaluate_script('window.liveStreams.length')).to eq(1)
    expect(page.evaluate_script('window.liveStreams[0].readyState')).to eq(1)

    accept_confirm('Really sign out?') { click_link 'Sign out' }
    expect(page).to have_text('Sign in')
    expect(page.evaluate_script('window.liveStreams[0].readyState')).to eq(2)
  end
end
