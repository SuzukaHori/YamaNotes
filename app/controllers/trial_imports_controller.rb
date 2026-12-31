# frozen_string_literal: true

# お試し中に localStorage に保存した記録を、ログインしたユーザーの歩行として保存する(trial_import_controller.js)
class TrialImportsController < ApplicationController
  def create
    walk = import_trial_walk
    flash[:notice] = walk.active ? t('.imported') : t('.imported_as_finished')
    render json: { redirect_url: walk_path(current_walk || walk) }
  rescue ActiveRecord::RecordInvalid, ActionController::ParameterMissing
    flash[:alert] = t('.failed')
    render json: { redirect_url: current_walk ? walk_path(current_walk) : new_walk_path }, status: :unprocessable_content
  end

  private

  # すでに歩行中なら、そちらを優先し、お試しの記録は終了済みとして保存する
  def import_trial_walk
    arrivals = trial_params.fetch(:arrivals, [])
    raise ActionController::ParameterMissing, :arrivals if arrivals.empty?

    walk = current_user.walks.new(clockwise: trial_params[:clockwise], active: current_walk.nil?)
    Walk.transaction do
      walk.save!
      arrivals.each { |arrival| walk.arrivals.create!(arrival) }
    end
    walk
  end

  def trial_params
    params.require(:walk).permit(:clockwise, arrivals: %i[station_id arrived_at memo])
  end
end
