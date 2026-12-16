# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'ContentSecurityPolicy', type: :request do
  describe 'GET /' do
    before { get root_path }

    let(:policy) { response.headers['Content-Security-Policy-Report-Only'] }

    it 'Report-Only のヘッダーだけを返し、強制はしない' do
      expect(policy).to be_present
      expect(response.headers['Content-Security-Policy']).to be_nil
    end

    it '外部の読み込み元を、使っているものだけに絞る' do
      expect(policy).to include(
        "default-src 'self'",
        "object-src 'none'",
        'https://unpkg.com',
        'https://api.maptiler.com',
        "form-action 'self' https://accounts.google.com"
      )
    end

    it 'インラインのスクリプトに、ヘッダーと同じ nonce を付ける' do
      nonce = policy[/script-src [^;]*'nonce-([^']+)'/, 1]

      expect(nonce).to be_present
      inline_scripts = response.parsed_body.css('script:not([src])')
      expect(inline_scripts).not_to be_empty
      expect(inline_scripts.pluck('nonce')).to all(eq(nonce))
    end
  end
end
