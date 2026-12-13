# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Devise::Controllers::Rememberable

  around_action :switch_locale
  before_action :render_maintenance, if: :maintenance?
  before_action :authenticate_user!
  before_action :extend_guest_login, if: :guest?
  helper_method :current_walk, :guest?, :image_upload_available?

  # 現在実施中の歩行を返す
  # active: true の歩行は一度に一つしか持てない仕様
  def current_walk
    return nil unless user_signed_in?

    @current_walk ||= current_user.walks.find_by(active: true)
  end

  def guest?
    user_signed_in? && current_user.guest?
  end

  # ゲストはストレージの費用と不適切な画像への対策のため、画像を添付できない
  def image_upload_available?
    FeatureFlag.enabled?(:image_upload) && !guest?
  end

  private

  # ゲストは Cookie が切れると記録に戻れなくなるため、使うたびにログイン状態の期限を延ばす
  def extend_guest_login
    remember_me(current_user)
  end

  def maintenance?
    ENV['MAINTENANCE'] == '1'
  end

  def render_maintenance
    render 'pages/maintenance', layout: false, status: :service_unavailable
  end

  def switch_locale(&action)
    locale = params[:locale]
    if I18n.available_locales.map(&:to_s).include?(locale)
      I18n.with_locale(locale, &action)
    else
      I18n.with_locale(I18n.default_locale, &action)
    end
  end

  def default_url_options
    I18n.locale == I18n.default_locale ? {} : { locale: I18n.locale }
  end
end
