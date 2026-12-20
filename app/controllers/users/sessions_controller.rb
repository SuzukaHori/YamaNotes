# frozen_string_literal: true

class Users::SessionsController < Devise::SessionsController
  # ログアウトでセッションがリセットされても、CSP の nonce は引き継ぐ。
  # Turbo でページを移ると、ブラウザはログアウト前のページのポリシーを使い続けるため、
  # nonce が変わると移った先のインラインのスクリプトがブロックされる
  def destroy
    csp_nonce = session[:csp_nonce]
    super
    session[:csp_nonce] = csp_nonce if csp_nonce
  end
end
