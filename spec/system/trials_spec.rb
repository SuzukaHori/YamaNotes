# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Trials', :js, type: :system do
  def start_trial(clockwise: true)
    visit trial_path
    select '品川'
    choose '内回り' unless clockwise
    click_on 'はじめる'
  end

  def expect_next_station(name)
    expect(page).to have_css("[data-trial-target='nextStation']", text: name)
  end

  before { FeatureFlag.enable!(:guest_trial) }

  it 'トップページからお試し画面を開ける' do
    visit root_path
    click_on 'ログインせずに試してみる'
    expect(page).to have_text('お試し中です。記録はこのブラウザにだけ保存されます。')
  end

  it '到着とメモを記録でき、再読み込みしても記録が残る' do
    start_trial
    click_on '到着'
    fill_in '今いる駅のメモ', with: '大崎に着いた'
    click_on 'メモを保存'
    expect(page).to have_text('保存しました')

    visit trial_path
    expect(page).to have_text('1駅(残り29駅)')
    expect(page).to have_text('大崎に着いた')
  end

  it '最後の到着を取り消せる' do
    start_trial(clockwise: false)
    click_on '到着'
    expect_next_station('田町')

    click_on '取り消す'
    expect_next_station('高輪ゲートウェイ')
  end

  describe 'お試し中に Google でログインしたとき' do
    let(:uid) { '12345678901234567890' }

    before do
      OmniAuth.config.test_mode = true
      OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(provider: 'google_oauth2', uid:)
    end

    after do
      OmniAuth.config.mock_auth[:google_oauth2] = nil
      OmniAuth.config.test_mode = false
    end

    it 'お試しの記録が引き継がれる' do
      start_trial
      click_on '到着'
      expect_next_station('五反田')

      click_on 'Googleでログインして記録を残す'
      expect(page).to have_text('お試しの記録を引き継ぎました。')
      expect(User.find_by(uid:).walks.last.arrivals.order(:created_at).map { it.station.key }).to eq(%w[shinagawa osaki])
    end
  end
end
