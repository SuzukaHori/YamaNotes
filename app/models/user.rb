# frozen_string_literal: true

class User < ApplicationRecord
  # ゲストの記録を残す期間。最後に使ってからこの期間が過ぎると、ログイン状態が切れ、記録も削除される
  GUEST_RETENTION_PERIOD = 30.days

  devise :omniauthable, :rememberable, omniauth_providers: %i[google_oauth2]
  has_many :walks, dependent: :destroy
  has_many :arrivals, through: :walks
  validates :uid, uniqueness: { scope: :provider }, format: { with: /\A\d+\z/ }, presence: true, unless: :guest?
  validates :provider, inclusion: { in: ['google_oauth2'] }, presence: true, unless: :guest?

  # 最後の到着記録の更新(なければゲストの作成)から保持期間が過ぎたゲスト
  scope :expired_guests, lambda {
    last_used_at = Arrival.joins(:walk).where('walks.user_id = users.id').select('MAX(arrivals.updated_at)')
    where(guest: true).where("COALESCE((#{last_used_at.to_sql}), users.created_at) < ?", GUEST_RETENTION_PERIOD.ago)
  }

  # ゲストの記録を Google アカウントのユーザーに引き継ぐ
  # 引き継ぎ先がすでに歩行中なら、引き継ぎ先の歩行を優先し、ゲストの歩行は終了状態にする
  def hand_over_walks_to!(user)
    transaction do
      if user.walks.exists?(active: true)
        walks.update_all(user_id: user.id, active: false) # rubocop:disable Rails/SkipsModelValidations
      else
        walks.update_all(user_id: user.id) # rubocop:disable Rails/SkipsModelValidations
      end
      reload.destroy!
    end
  end

  def remember_expires_at
    guest? ? GUEST_RETENTION_PERIOD.from_now : super
  end

  # Devise は remember_for(3日)を過ぎた Cookie を無効にするため、ゲストだけ保持期間まで有効にする
  def remember_me?(token, generated_at)
    return super unless guest?

    generated_at = time_from_json(generated_at) if generated_at.is_a?(String)
    generated_at.is_a?(Time) &&
      GUEST_RETENTION_PERIOD.ago < generated_at &&
      generated_at > (remember_created_at || Time.current).utc &&
      Devise.secure_compare(rememberable_value, token)
  end
end
