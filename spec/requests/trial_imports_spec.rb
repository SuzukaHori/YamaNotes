# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'TrialImports', type: :request do
  describe 'POST /trial_import' do
    let(:user) { FactoryBot.create(:user) }
    let(:arrivals) do
      [
        { station_id: 1, arrived_at: 2.hours.ago.iso8601, memo: '出発！' },
        { station_id: 2, arrived_at: 1.hour.ago.iso8601, memo: '' }
      ]
    end
    let(:params) { { walk: { clockwise: true, arrivals: } } }

    context '未ログインのとき' do
      it '保存しない' do
        expect { post trial_import_path, params:, as: :json }.not_to change(Walk, :count)
      end
    end

    context 'ログイン済みで歩行中でないとき' do
      before do
        sign_in user
        post trial_import_path, params:, as: :json
      end

      it 'お試しの記録を歩行中の歩行として保存する' do
        walk = user.walks.last
        expect(walk).to have_attributes(active: true, clockwise: true)
        expect(walk.arrivals.order(:created_at).pluck(:station_id, :memo)).to eq([[1, '出発！'], [2, '']])
      end

      it '保存した歩行のダッシュボードに移り、引き継いだことを伝える' do
        expect(response.parsed_body['redirect_url']).to eq(walk_path(user.walks.last))
        expect(flash[:notice]).to eq('お試しの記録を引き継ぎました。')
      end
    end

    context 'ログイン済みで歩行中のとき' do
      let!(:user) { FactoryBot.create(:user, :with_walk) }
      let!(:active_walk) { user.walks.first }

      before do
        sign_in user
        post trial_import_path, params:, as: :json
      end

      it 'お試しの記録を終了済みの歩行として保存し、歩行中の歩行はそのままにする' do
        expect(user.walks.count).to eq(2)
        expect(user.walks.last.active).to be false
        expect(active_walk.reload.active).to be true
      end

      it '歩行中の歩行のダッシュボードに移り、終了済みとして引き継いだことを伝える' do
        expect(response.parsed_body['redirect_url']).to eq(walk_path(active_walk))
        expect(flash[:notice]).to eq('歩行中の記録があるため、お試しの記録は終了済みとして引き継ぎました。')
      end
    end

    context '隣の駅ではない到着が含まれるとき' do
      let(:arrivals) { [{ station_id: 1, arrived_at: 2.hours.ago.iso8601 }, { station_id: 5, arrived_at: 1.hour.ago.iso8601 }] }

      before { sign_in user }

      it '何も保存せず、422 を返す' do
        expect { post trial_import_path, params:, as: :json }.not_to change(Walk, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(flash[:alert]).to eq('お試しの記録を引き継げませんでした。')
      end
    end

    context '到着がないとき' do
      let(:arrivals) { [] }

      before { sign_in user }

      it '何も保存せず、422 を返す' do
        expect { post trial_import_path, params:, as: :json }.not_to change(Walk, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end
end
