# frozen_string_literal: true

class Public::Walks::ArrivalsController < ApplicationController
  skip_before_action :authenticate_user!
  before_action :set_walk, only: %i[index]

  content_security_policy_report_only
  content_security_policy do |policy|
    policy.default_src :self
    policy.script_src  :self, 'https://unpkg.com', 'https://*.googletagmanager.com'
    policy.style_src   :self, :unsafe_inline, 'https://unpkg.com', 'https://fonts.googleapis.com'
    policy.font_src    :self, 'https://fonts.gstatic.com'
    policy.img_src     :self, :data, 'https://api.maptiler.com', 'https://*.r2.cloudflarestorage.com',
                       'https://*.google-analytics.com', 'https://*.googletagmanager.com'
    policy.connect_src :self, 'https://*.google-analytics.com', 'https://*.analytics.google.com', 'https://*.googletagmanager.com'
    policy.object_src  :none
    policy.base_uri    :self
    policy.form_action :self, 'https://accounts.google.com'
    policy.frame_ancestors :self
  end

  def index
    if @walk.publish
      @arrivals = @walk.arrivals.order(:created_at).includes(:station, image_attachment: :blob)
      @user = current_user
      render 'walk/arrivals/index'
    else
      redirect_to root_path, notice: t('.private')
    end
  end

  private

  def set_walk
    @walk = Walk.find(params[:walk_id])
  end
end
