# frozen_string_literal: true

namespace :guests do
  desc '保持期間が過ぎたゲストユーザーを記録ごと削除する'
  task cleanup: :environment do
    count = 0
    User.expired_guests.find_each do |user|
      user.destroy!
      count += 1
    end
    Rails.logger.info "[guests:cleanup] 期限切れのゲストを#{count}件削除しました"
    puts "期限切れのゲストを#{count}件削除しました"
  end
end
