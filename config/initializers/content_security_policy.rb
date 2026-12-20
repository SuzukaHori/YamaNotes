# Be sure to restart your server when you modify this file.

# Define an application-wide content security policy.
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  config.content_security_policy do |policy|
    google_analytics = %w[https://*.google-analytics.com https://*.analytics.google.com https://*.googletagmanager.com]

    policy.default_src :self
    policy.base_uri    :self
    policy.object_src  :none
    # Leaflet(unpkg)、Google Analytics
    policy.script_src  :self, 'https://unpkg.com', 'https://*.googletagmanager.com'
    # Leaflet(unpkg)、トップページの Google Fonts
    policy.style_src   :self, 'https://unpkg.com', 'https://fonts.googleapis.com'
    policy.font_src    :self, 'https://fonts.gstatic.com'
    # data: は画像プレビュー(FileReader)、R2 は到着の画像(Active Storage のリダイレクト先)、MapTiler は地図タイル
    policy.img_src     :self, :data, 'https://unpkg.com', 'https://api.maptiler.com',
                       'https://*.r2.cloudflarestorage.com', *google_analytics
    policy.connect_src :self, *google_analytics
    # Specify URI for violation reports
    # policy.report_uri "/csp-violation-report-endpoint"
  end

  # Generate session nonces for permitted importmap, inline scripts, and inline styles.
  # request.session.id はセッションがまだない初回アクセスで空になるため、乱数をセッションに保存して使う
  config.content_security_policy_nonce_generator = ->(request) { request.session[:csp_nonce] ||= SecureRandom.base64(16) }
  # style-src は Turbo がプログレスバー用に挿入する <style> のため
  config.content_security_policy_nonce_directives = %w[script-src style-src]

  # Automatically add `nonce` to `javascript_tag`, `javascript_include_tag`, and `stylesheet_link_tag`
  # if the corresponding directives are specified in `content_security_policy_nonce_directives`.
  # config.content_security_policy_nonce_auto = true

  # Report violations without enforcing the policy.
  # config.content_security_policy_report_only = true
end
