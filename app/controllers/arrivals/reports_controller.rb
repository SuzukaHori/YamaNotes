# frozen_string_literal: true

class Arrivals::ReportsController < ApplicationController
  # 到着レポートは X などでシェアするためのページなので、ログインなしで誰でも見られる。
  # Walk の publish フラグも確認しないのは仕様。表示するのは駅名と時刻だけで、
  # メモ・画像・ユーザー情報は出さない。
  skip_before_action :authenticate_user!

  def show
    @arrival = Arrival.find(params[:arrival_id])
    @walk = @arrival.walk
  end
end
