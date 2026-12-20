# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Maintenances', type: :request do
  around do |example|
    ENV['MAINTENANCE'] = '1'
    example.run
  ensure
    ENV.delete('MAINTENANCE')
  end

  it 'メンテナンス中は 503 とメンテナンスページを返す' do
    get root_path

    expect(response).to have_http_status(:service_unavailable)
    expect(response.body).to include('メンテナンス中')
  end

  it 'メンテナンスページの style タグに CSP の nonce を付ける' do
    get root_path
    policy = response.headers['Content-Security-Policy'] || response.headers['Content-Security-Policy-Report-Only']
    nonce = policy[/'nonce-([^']+)'/, 1]
    styles = response.parsed_body.css('style')

    expect(styles).to be_present
    expect(styles.pluck('nonce')).to all(eq(nonce))
  end
end
