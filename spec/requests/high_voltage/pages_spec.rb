# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'HighVoltage::Pages', type: :request do
  describe 'GET /' do
    it '未ログインでもトップページが表示される' do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('トップページ')
    end

    it 'CSP を強制で返し、インラインのスクリプトに同じ nonce を付ける' do
      get root_path
      nonce = response.headers['Content-Security-Policy'][/'nonce-([^']+)'/, 1]

      expect(nonce).to be_present
      expect(response.parsed_body.css('script:not([src])').pluck('nonce')).to all(eq(nonce))
      expect(response.headers['Content-Security-Policy-Report-Only']).to be_nil
    end
  end

  describe 'GET /pages/terms' do
    it '未ログインでも利用規約ページが表示される' do
      get page_path('terms')

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('利用規約')
    end
  end

  describe 'GET /pages/privacy' do
    it '未ログインでもプライバシーポリシーページが表示される' do
      get page_path('privacy')

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('プライバシーポリシー')
    end

    it '取得する情報・外部サービス・問い合わせ先が表示される' do
      get page_path('privacy')

      expect(response.body).to include('氏名、メールアドレス、プロフィール画像は保存しません。')
      expect(response.body).to include('https://policies.google.com/technologies/partner-sites')
      expect(response.body).to include('運営者：', 'フィードバックフォーム', '改定日：')
    end
  end
end
