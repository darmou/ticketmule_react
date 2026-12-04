require 'rails_helper'

RSpec.describe 'Admin user form', type: :system do
  before do
    driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1000]
    user = User.create!(username: 'admin_layout', email: 'admin-layout@example.com', password: 'password123',
                        first_name: 'Admin', last_name: 'Layout', admin: true)
    visit '/'
    page.execute_script(<<~JS, user.email, user.authentication_token, user.id.to_s)
      sessionStorage.setItem("email", arguments[0]);
      sessionStorage.setItem("authentication_token", arguments[1]);
      sessionStorage.setItem("id", arguments[2]);
      sessionStorage.setItem("username", "admin_layout");
      sessionStorage.setItem("admin", "true");
    JS
    visit '/admin/users'
    expect(page).to have_button('Add User')
  end

  after { page.driver.quit }

  def layout
    page.evaluate_script(<<~JS)
      (() => {
        const form = document.querySelector('[data-testid="user-form"]').getBoundingClientRect();
        const label = document.querySelector('label[for="user-username"]').getBoundingClientRect();
        const input = document.querySelector('#user-username').getBoundingClientRect();
        const controls = [...document.querySelectorAll('[data-testid="user-form"] input, [data-testid="user-form"] select')];
        return {
          gap: input.left - label.right, topDifference: input.top - label.top,
          rightGap: form.right - input.right,
          stacked: input.top >= label.bottom,
          contained: controls.every(control => {
            const rect = control.getBoundingClientRect();
            return rect.left >= form.left && rect.right <= form.right + 1;
          })
        };
      })()
    JS
  end

  it 'aligns labels beside full-width fields and stacks them on small screens' do
    dimensions = layout
    expect(dimensions['gap']).to be_within(1).of(10)
    expect(dimensions['topDifference']).to be_within(1).of(0)
    expect(dimensions['rightGap']).to be_within(1).of(0)
    expect(dimensions['contained']).to be(true)

    click_button 'Add User'
    expect(page).to have_text('Username is required')
    fill_in 'Username:', with: 'new_user'
    expect(page).to have_field('Username:', with: 'new_user')
    expect(page).to have_select('Time zone:', selected: '(GMT-06:00) Central Time (US & Canada)')
    expect(layout['contained']).to be(true)

    page.current_window.resize_to(600, 1000)
    expect(layout['stacked']).to be(true)
    expect(layout['contained']).to be(true)
  end
end
