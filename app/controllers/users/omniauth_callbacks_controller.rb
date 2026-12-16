# frozen_string_literal: true

class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  include Devise::Controllers::Rememberable
  skip_before_action :authenticate_user!
  before_action :redirect_if_already_logged_in
  # 認証開始の POST で CSRF トークンが不正な場合、OmniAuth は同じ POST リクエストのまま failure を呼び出す。
  # そのとき Rails 側の検証でも例外になるため、エラーページではなく failure と同じ案内を表示する。
  rescue_from ActionController::InvalidAuthenticityToken, with: :failure

  def google_oauth2
    auth = request.env['omniauth.auth']
    @user = User.find_or_create_by(provider: auth.provider, uid: auth.uid)
    if @user.persisted?
      request.env['devise.mapping'] = Devise.mappings[:user]
      request.env['omniauth.auth'] = auth
      remember_me(@user)
      sign_in @user, event: :authentication
    else
      session['devise.google_oauth2_data'] = request.env['omniauth.auth'].except(:extra)
    end
    set_flash_message(:notice, :success, kind: 'Google') if is_navigational_format?
    redirect_to current_walk ? walk_path(current_walk) : new_walk_path
  end

  def failure
    error = request.env['omniauth.error']
    error_type = request.env['omniauth.error.type']

    Rails.logger.error "OmniAuth認証失敗: #{error&.message} (Type: #{error_type})"

    flash[:alert] = t('users.omniauth_callbacks.failure.auth_failed')
    redirect_to root_path
  end

  private

  def redirect_if_already_logged_in
    return unless user_signed_in?

    alert = t('users.omniauth_callbacks.already_logged_in')
    if current_walk
      redirect_to walk_path(current_walk), alert: alert
    else
      redirect_to new_walk_path, alert: alert
    end
  end
end
