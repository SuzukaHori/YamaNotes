# frozen_string_literal: true

class Users::GuestSessionsController < ApplicationController
  skip_before_action :authenticate_user!
  before_action :require_guest_trial_enabled
  rate_limit to: 10, within: 10.minutes, only: :create

  def create
    if user_signed_in?
      redirect_to current_walk ? walk_path(current_walk) : new_walk_path
      return
    end

    user = User.create!(guest: true)
    remember_me(user)
    sign_in user
    redirect_to new_walk_path, notice: t('.started')
  end

  private

  def require_guest_trial_enabled
    raise ActionController::RoutingError, 'Not Found' unless FeatureFlag.enabled?(:guest_trial)
  end
end
