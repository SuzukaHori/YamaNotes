# frozen_string_literal: true

# ログインせずに試せるお試し画面
# 記録はサーバーに保存せず、ブラウザの localStorage にだけ保存する(trial_controller.js)
class TrialsController < ApplicationController
  skip_before_action :authenticate_user!
  before_action :require_guest_trial_enabled

  def show
    if user_signed_in?
      redirect_to current_walk ? walk_path(current_walk) : new_walk_path
      return
    end

    gon.maptiler_key = ENV.fetch('MAPTAILER_KEY', nil)
    @stations = Station.cache_all
  end

  private

  def require_guest_trial_enabled
    raise ActionController::RoutingError, 'Not Found' unless FeatureFlag.enabled?(:guest_trial)
  end
end
