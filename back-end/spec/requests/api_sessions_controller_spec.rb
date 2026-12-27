# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'API session' do
  let!(:admin_user) { FactoryBot.create(:admin_user, first_name: 'Olga', last_name: 'Petrova') }

  it 'hides every endpoint until an admin signs in' do
    ['/api/couples', '/api/people', '/api/admin_users', '/api/session'].each do |path|
      get path

      expect(response).to have_http_status(:unauthorized), path
      expect(response.parsed_body['error']).to eq 'Sign in as an admin.'
    end
  end

  it 'signs an admin in and out' do
    post '/api/session', params: { email: admin_user.email, password: 'password' }

    expect(response.parsed_body).to eq('id' => admin_user.id, 'name' => "##{admin_user.id} Olga Petrova")
    expect(response.headers['X-CSRF-Token']).to be_present
    get '/api/couples'
    expect(response).to have_http_status :ok

    delete '/api/session'
    get '/api/couples'
    expect(response).to have_http_status :unauthorized
  end

  it 'keeps an admin signed in when asked' do
    post '/api/session', params: { email: admin_user.email, password: 'password', remember_me: true }

    expect(response.cookies['remember_admin_user_token']).to be_present
  end

  it 'rejects a wrong password' do
    post '/api/session', params: { email: admin_user.email, password: 'wrong' }

    expect(response).to have_http_status :unauthorized
    expect(response.parsed_body['error']).to eq 'Invalid email or password.'
    get '/api/session'
    expect(response).to have_http_status :unauthorized
  end

  it 'shows the signed-in admin' do
    sign_in admin_user, scope: :admin_user

    get '/api/session'

    expect(response.parsed_body['id']).to eq admin_user.id
  end
end
