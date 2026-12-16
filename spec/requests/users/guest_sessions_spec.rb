# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Users::GuestSessions', type: :request do
  describe 'POST /guest_session' do
    subject(:create_guest) { post guest_session_path }

    context 'ゲストお試しが無効のとき' do
      it '404 を返し、ゲストを作らない' do
        expect { create_guest }.not_to change(User, :count)
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'ゲストお試しが有効のとき' do
      before { FeatureFlag.enable!(:guest_trial) }

      it 'ゲストを作ってログインし、歩行の開始画面に進む' do
        expect { create_guest }.to change { User.where(guest: true).count }.by(1)
        expect(response).to redirect_to(new_walk_path)
        follow_redirect!
        expect(response.body).to include('お試し中です。記録はこの端末にだけ保存され、30日間使わないと削除されます。')
      end

      it 'ログアウトのメニューが表示されない' do
        create_guest
        follow_redirect!
        expect(response.body).not_to include('ログアウト')
      end

      it 'ログイン済みならゲストを作らない' do
        sign_in FactoryBot.create(:user)
        expect { create_guest }.not_to change(User, :count)
      end
    end
  end
end
