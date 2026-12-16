# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# アプリ全体の Content Security Policy を定義する。
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header
#
# いまは Report-Only で配信している。違反してもブロックはされず、ブラウザのコンソールに出るだけ。
# 違反が出ないことを本番で確かめてから、content_security_policy_report_only を外して強制に切り替える。
#
# 外部のスクリプトや画像などを増やすときは、ここに読み込み元を足す。

Rails.application.configure do
  leaflet_cdn = 'https://unpkg.com'
  google_tag_manager = 'https://*.googletagmanager.com'
  google_analytics = ['https://*.google-analytics.com', 'https://*.analytics.google.com', google_tag_manager].freeze

  # 添付画像は Active Storage から R2 の署名付き URL へリダイレクトして表示するため、R2 のオリジンも許可する。
  # ローカルのディスクに保存する開発・テスト環境では設定がなく、何も足さない。
  image_storage = [ENV['CLOUDFLARE_R2_ENDPOINT'].presence].compact.map do |endpoint|
    URI.parse(endpoint).then { |uri| "#{uri.scheme}://#{uri.host}" }
  end

  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src  :self, leaflet_cdn, google_tag_manager
    # style 属性を使っているビューがあり、nonce を付けられないため unsafe-inline を許可する
    policy.style_src   :self, :unsafe_inline, leaflet_cdn, 'https://fonts.googleapis.com'
    policy.font_src    :self, 'https://fonts.gstatic.com'
    # data: は画像を添付する前のプレビュー(FileReader)と、CSS に埋め込んだアイコンで使う
    policy.img_src     :self, :data, 'https://api.maptiler.com', 'https://*.google-analytics.com', google_tag_manager, *image_storage
    policy.connect_src :self, *google_analytics
    policy.object_src  :none
    policy.base_uri    :self
    # ログインのフォームは、送信したあと Google の認証画面へリダイレクトする
    policy.form_action :self, 'https://accounts.google.com'
    policy.frame_ancestors :self
  end

  # importmap やインラインのスクリプトを、nonce を付けたものだけ許可する。
  # Turbo でページを移ると、ブラウザは最初に読み込んだページの nonce で判定し続ける。
  # リクエストごとに nonce を変えると移った先のスクリプトが違反になるため、セッションに保存して使い回す。
  # Rails の雛形にある request.session.id は、セッションがまだない初回アクセスで空になるので使わない。
  config.content_security_policy_nonce_generator = ->(request) { request.session[:csp_nonce] ||= SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]

  # 違反を報告するだけで、ブロックはしない。
  config.content_security_policy_report_only = true
end
