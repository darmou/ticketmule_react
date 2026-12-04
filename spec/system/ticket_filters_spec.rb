require 'rails_helper'

RSpec.describe 'Custom ticket filter', type: :system do
  before do
    driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1000]
    allow(TicketAlertMailer).to receive(:ticket_alert)

    @user = User.create!(username: 'filter_user', email: 'filter@example.com', password: 'password123',
                         first_name: 'Filter', last_name: 'User')
    @group = Group.create!(name: 'Support')
    @status = Status.create!(name: 'Open')
    @closed_status = Status.create!(name: 'Closed')
    @priority = Priority.create!(name: 'Normal')
    @time_type = TimeType.create!(name: 'Billable')
    @contact = Contact.create!(last_name: 'Contact', email: 'contact@example.com')

    11.times { |index| create_ticket(title: "Active ticket #{index}") }
    @matching = create_ticket(title: 'Email & VPN + network #1', status: @closed_status,
                              created_at: Time.zone.parse('2026-03-08 12:00:00'))
    create_ticket(title: 'Email & VPN + network #2', status: @closed_status,
                  created_at: Time.zone.parse('2026-03-09 12:00:00'))

    visit '/'
    page.execute_script(<<~JS, @user.email, @user.authentication_token, @user.id.to_s)
      sessionStorage.setItem("email", arguments[0]);
      sessionStorage.setItem("authentication_token", arguments[1]);
      sessionStorage.setItem("id", arguments[2]);
      sessionStorage.setItem("username", "filter_user");
      sessionStorage.setItem("admin", "false");
    JS
    visit '/tickets'
  end

  after do
    page.driver.quit
  end

  def create_ticket(attributes)
    Ticket.create!({
      details: 'Connection problem', group: @group, status: @status, priority: @priority,
      time_type: @time_type, contact: @contact, creator: @user, owner: @user
    }.merge(attributes))
  end

  def filter_layout
    page.evaluate_script(<<~JS)
      (() => {
        const tickets = document.querySelector('#tickets-panel').getBoundingClientRect();
        const filter = document.querySelector('#ticket-filter').getBoundingClientRect();
        const title = document.querySelector('#filter-title').getBoundingClientRect();
        const group = document.querySelector('#search_group_id').getBoundingClientRect();
        return {
          ticketsWidth: tickets.width, filterWidth: filter.width,
          ticketsLeft: tickets.left, filterLeft: filter.left,
          gap: filter.top - tickets.bottom,
          titleTop: title.top, groupTop: group.top,
          titleRight: title.right, groupLeft: group.left,
          fieldsContained: [...document.querySelectorAll('#ticket-filter input, #ticket-filter select')]
            .every(field => {
              const rect = field.getBoundingClientRect();
              return rect.left >= filter.left && rect.right <= filter.right;
            })
        };
      })()
    JS
  end

  it 'shows a matching-width horizontal panel beneath Tickets and wraps fields on smaller screens' do
    expect(page).to have_text('Active ticket')
    find('span', text: 'Custom Filter...').click
    expect(page).to have_css('#ticket-filter-panel form#ticket-filter')
    expect(page).to have_css('h2', text: 'Custom Filter')
    layout = filter_layout
    expect(layout['filterWidth']).to be_within(1).of(layout['ticketsWidth'])
    expect(layout['filterLeft']).to be_within(1).of(layout['ticketsLeft'])
    expect(layout['gap']).to be_within(1).of(15)
    expect(layout['groupTop']).to be_within(1).of(layout['titleTop'])
    expect(layout['groupLeft']).to be > layout['titleRight']
    expect(layout['fieldsContained']).to be(true)

    page.current_window.resize_to(700, 1000)
    layout = filter_layout
    expect(layout['filterWidth']).to be_within(1).of(layout['ticketsWidth'])
    expect(layout['fieldsContained']).to be(true)

    page.current_window.resize_to(400, 1000)
    layout = filter_layout
    expect(layout['groupTop']).to be > layout['titleTop']
    expect(layout['fieldsContained']).to be(true)
  end

  it 'opens, submits, validates, clears, and reopens the form without losing the ticket list' do
    expect(page).to have_text('Active ticket')
    find('#filter-links', text: 'Custom Filter').find('span', text: 'Custom Filter...').click
    expect(page).to have_css('form#ticket-filter')

    # Start on a later page to check that applying a filter resets pagination.
    click_button '2', exact: true
    expect(page).to have_text('Active ticket 10')

    within '#ticket-filter' do
      fill_in 'Title', with: '& VPN + network #'
      select 'Support', from: 'Group'
      select 'Contact', from: 'Contact'
      select 'Closed', from: 'Status'
      select 'Normal', from: 'Priority'
      select 'Billable', from: 'Time Type'
      select 'filter_user', from: 'Owner'
      fill_in 'From', with: '2026-03-08'
      fill_in 'To', with: '2026-03-08'
      click_button 'Submit'
    end

    expect(page).to have_link(@matching.title)
    expect(page).not_to have_link('Email & VPN + network #2')
    expect(page).not_to have_text('Active ticket')
    expect(page).to have_current_path('/tickets')

    within '#ticket-filter' do
      fill_in 'From', with: '2026-03-10'
      click_button 'Submit'
      expect(page).to have_css('[role="alert"]', text: 'To date must be on or after From date.')
      find('span', text: 'Clear Form').click
      expect(page).to have_field('Title', with: '')
      expect(page).to have_field('From', with: '')
      expect(page).to have_field('To', with: '')
      expect(page).to have_select('Status', selected: '')
      expect(page).not_to have_css('[role="alert"]')
      click_button 'Submit'
    end

    expect(page).to have_text('Active ticket')
    within '#ticket-filter' do
      fill_in 'Title', with: '& VPN + network #'
      click_button 'Submit'
    end
    expect(page).to have_link(@matching.title)
    expect(page).to have_link('Email & VPN + network #2')
    within '#ticket-filter' do
      fill_in 'Title', with: 'No matching ticket'
      click_button 'Submit'
    end
    expect(page).to have_text('0 tickets found.')
    expect(page).to have_css('form#ticket-filter')
    within '#ticket-filter' do
      find('span', text: 'Clear Form').click
      click_button 'Submit'
    end
    expect(page).to have_text('Active ticket')
    find('span', text: 'Custom Filter...').click
    expect(page).not_to have_css('form#ticket-filter')
    find('span', text: 'Custom Filter...').click
    expect(page).to have_field('Title', with: '')
    expect(page).to have_text('Active ticket')
  end

  it 'closes the custom panel when selecting any preset filter' do
    expect(page).to have_text('Active ticket')
    ['My Open Tickets', 'My Closed Tickets', 'All Active Tickets', 'All Closed Tickets'].each do |preset|
      find('span', text: 'Custom Filter...').click
      expect(page).to have_css('form#ticket-filter')
      within '#filter-links' do
        find('span', text: preset, exact_text: true).click
      end
      expect(page).not_to have_css('form#ticket-filter')
    end
  end
end
