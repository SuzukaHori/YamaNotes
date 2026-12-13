# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Users::OmniauthCallbacks', type: :request do
  let(:uid) { '12345678901234567890' }

  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(provider: 'google_oauth2', uid:)
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  describe 'ゲストが Google でログインしたとき' do
    let(:guest) { FactoryBot.create(:user, :guest) }
    let!(:guest_walk) { FactoryBot.create(:walk, :with_arrivals, user: guest) }

    before { sign_in guest }

    context '未登録の Google アカウントのとき' do
      it 'ゲストがそのまま Google アカウントのユーザーになり、記録が残る' do
        expect { get user_google_oauth2_omniauth_callback_path }.not_to change(User, :count)
        expect(guest.reload).to have_attributes(guest: false, provider: 'google_oauth2', uid:)
        expect(response).to redirect_to(walk_path(guest_walk))
      end
    end

    context '登録済みの Google アカウントのとき' do
      let!(:user) { FactoryBot.create(:user, uid:) }

      it 'ゲストの記録が既存のユーザーに引き継がれ、ゲストは削除される' do
        get user_google_oauth2_omniauth_callback_path
        expect(guest_walk.reload.user).to eq(user)
        expect(User.exists?(guest.id)).to be false
        expect(response).to redirect_to(walk_path(guest_walk))
      end

      it '既存のユーザーが歩行中なら、そちらを優先する' do
        user_walk = FactoryBot.create(:walk, :with_arrivals, user:)
        get user_google_oauth2_omniauth_callback_path
        expect(guest_walk.reload.active).to be false
        expect(response).to redirect_to(walk_path(user_walk))
        expect(flash[:alert]).to eq('このアカウントで歩行中の記録があるため、お試し中の記録は終了済みとして引き継ぎました。')
      end
    end
  end
end
