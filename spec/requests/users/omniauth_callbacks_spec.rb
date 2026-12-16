# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Users::OmniauthCallbacks', type: :request do
  around do |example|
    original = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = original
  end

  describe 'POST /users/auth/google_oauth2' do
    context 'CSRF トークンがない場合' do
      it '認証を開始せず、エラーメッセージ付きでルートにリダイレクトされる' do
        post user_google_oauth2_omniauth_authorize_path
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('認証に失敗しました。もう一度お試しください。')
      end
    end

    context 'CSRF トークンが正しい場合' do
      it 'Google の認証画面にリダイレクトされる' do
        get root_path
        token = response.body[/name="authenticity_token" value="([^"]+)"/, 1]
        post user_google_oauth2_omniauth_authorize_path, params: { authenticity_token: token }
        expect(response).to have_http_status(:found)
        expect(response.location).to start_with('https://accounts.google.com/')
      end
    end
  end

  describe '/users/auth/google_oauth2/callback' do
    before do
      OmniAuth.config.test_mode = true
      OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(provider: 'google_oauth2', uid: '1234567890')
    end

    after do
      OmniAuth.config.mock_auth[:google_oauth2] = nil
      OmniAuth.config.test_mode = false
    end

    context 'GET の場合' do
      it 'ユーザーが作成されてログインする' do
        expect { get user_google_oauth2_omniauth_callback_path }.to change(User, :count).by(1)
        expect(response).to redirect_to(new_walk_path)
        expect(flash[:notice]).to eq('Google アカウントでログインしました。')
      end
    end

    context 'CSRF トークンのない POST の場合' do
      it 'ログインできず、エラーメッセージ付きでルートにリダイレクトされる' do
        expect { post user_google_oauth2_omniauth_callback_path }.not_to change(User, :count)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('認証に失敗しました。もう一度お試しください。')
      end
    end
  end
end
