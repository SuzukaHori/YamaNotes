# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Trials', type: :request do
  describe 'GET /trial' do
    context 'お試しが無効のとき' do
      it '404 を返す' do
        get trial_path
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'お試しが有効のとき' do
      before { FeatureFlag.enable!(:guest_trial) }

      it '未ログインならお試し画面を表示する' do
        get trial_path
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('お試し中です。記録はこのブラウザにだけ保存されます。')
      end

      it 'ログイン済みで歩行中でなければ、歩行の作成画面に移る' do
        sign_in FactoryBot.create(:user)
        get trial_path
        expect(response).to redirect_to(new_walk_path)
      end

      it 'ログイン済みで歩行中なら、ダッシュボードに移る' do
        user = FactoryBot.create(:user, :with_walk)
        sign_in user
        get trial_path
        expect(response).to redirect_to(walk_path(user.walks.first))
      end
    end
  end
end
