# frozen_string_literal: true

class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  include Devise::Controllers::Rememberable
  skip_before_action :verify_authenticity_token, only: %i[google_oauth2 failure]
  skip_before_action :authenticate_user!
  before_action :redirect_if_already_logged_in

  def google_oauth2
    auth = request.env['omniauth.auth']
    @user = guest? ? user_from_guest(auth) : User.find_or_create_by(provider: auth.provider, uid: auth.uid)
    if @user.persisted?
      request.env['devise.mapping'] = Devise.mappings[:user]
      request.env['omniauth.auth'] = auth
      remember_me(@user)
      sign_in @user, event: :authentication
    else
      session['devise.google_oauth2_data'] = request.env['omniauth.auth'].except(:extra)
    end
    set_flash_message(:notice, :success, kind: 'Google') if is_navigational_format?
    # ゲストから切り替えた場合 current_user はゲストのままのため、@user から歩行を探す
    walk = @user.walks.find_by(active: true)
    redirect_to walk ? walk_path(walk) : new_walk_path
  end

  def failure
    error = request.env['omniauth.error']
    error_type = request.env['omniauth.error.type']

    Rails.logger.error "OmniAuth認証失敗: #{error.message} (Type: #{error_type})"

    flash[:alert] = t('users.omniauth_callbacks.failure.auth_failed')
    redirect_to root_path
  end

  private

  # ゲストの記録を Google アカウントに引き継ぐ
  # 未登録の Google アカウントなら、ゲストをそのまま Google アカウントのユーザーにする
  def user_from_guest(auth)
    guest_user = current_user
    user = User.find_by(provider: auth.provider, uid: auth.uid)
    if user
      flash[:alert] = t('.guest_walk_finished') if current_walk && user.walks.exists?(active: true)
      guest_user.hand_over_walks_to!(user)
      user
    else
      guest_user.update(guest: false, provider: auth.provider, uid: auth.uid)
      guest_user
    end
  end

  def redirect_if_already_logged_in
    return unless user_signed_in?
    return if guest?

    alert = t('users.omniauth_callbacks.already_logged_in')
    if current_walk
      redirect_to walk_path(current_walk), alert: alert
    else
      redirect_to new_walk_path, alert: alert
    end
  end
end
