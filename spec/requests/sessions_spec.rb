require 'rails_helper'

RSpec.describe 'JSON sessions', type: :request do
  let!(:user) do
    User.create!(username: 'session_user', email: 'session@example.com', password: 'password123',
                 first_name: 'Session', last_name: 'User')
  end
  let(:headers) { { 'Accept' => 'application/json' } }

  def login(password = 'password123')
    post '/api/v1/users/sign_in', params: { user: { username: user.username, password: password } },
         headers: headers, as: :json
  end

  it 'restores the signed-in user from the session cookie' do
    login
    expect(response).to have_http_status(:created)

    get '/api/v1/session', headers: headers

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include('id' => user.id, 'username' => user.username)
    expect(response.parsed_body).not_to have_key('encrypted_password')
  end

  it 'returns JSON instead of redirecting when logging in with an existing session' do
    login
    login

    expect(response).to have_http_status(:created)
    expect(response.media_type).to eq('application/json')
    expect(response.parsed_body.fetch('id')).to eq(user.id)
    expect(response.headers['Location']).to be_nil
  end

  it 'still validates credentials when a session already exists' do
    login
    login('wrong-password')

    expect(response).to have_http_status(:unauthorized)
  end

  it 'clears the server session and rotates the API token on sign-out' do
    login
    old_token = user.reload.authentication_token

    delete '/api/v1/users/sign_out', headers: headers

    expect(response).to have_http_status(:no_content)
    expect(user.reload.authentication_token).not_to eq(old_token)
    get '/api/v1/session', headers: headers
    expect(response).to have_http_status(:unauthorized)
  end

  it 'returns unauthorized rather than redirecting when no session exists' do
    get '/api/v1/session', headers: headers

    expect(response).to have_http_status(:unauthorized)
    expect(response.headers['Location']).to be_nil
  end
end
