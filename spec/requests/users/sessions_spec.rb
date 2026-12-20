# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Users::Sessions', type: :request do
  describe 'POST /logout' do
    let(:user) { FactoryBot.create(:user) }

    def csp_nonce
      response.parsed_body.at_css('meta[name="csp-nonce"]')['content']
    end

    before { sign_in user }

    it 'ログアウトする' do
      post destroy_user_session_path
      get new_walk_path

      expect(response).to redirect_to(root_path)
    end

    # Turbo でページを移ると、ブラウザはログアウト前のページの CSP を使い続けるため
    it 'ログアウトしても CSP の nonce は変わらない' do
      get root_path
      nonce_before_logout = csp_nonce

      post destroy_user_session_path
      get root_path

      expect(csp_nonce).to eq(nonce_before_logout)
    end
  end
end
