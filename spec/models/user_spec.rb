# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User, type: :model do
  include ActiveSupport::Testing::TimeHelpers

  describe 'バリデーション' do
    it 'ゲストは uid と provider がなくても有効' do
      expect(FactoryBot.build(:user, :guest)).to be_valid
    end

    it 'ゲストでなければ uid と provider が必要' do
      user = FactoryBot.build(:user, uid: nil, provider: nil)
      expect(user).not_to be_valid
    end
  end

  describe '.expired_guests' do
    let!(:old_guest) { FactoryBot.create(:user, :guest, created_at: 31.days.ago) }
    let!(:new_guest) { FactoryBot.create(:user, :guest) }

    before do
      FactoryBot.create(:user, created_at: 31.days.ago)
    end

    it '保持期間が過ぎたゲストだけを返す' do
      expect(described_class.expired_guests).to contain_exactly(old_guest)
    end

    it '保持期間内に到着を記録したゲストは返さない' do
      FactoryBot.create(:walk, :with_arrivals, user: old_guest)
      expect(described_class.expired_guests).to be_empty
      expect(new_guest).to be_persisted
    end

    it '最後の到着の更新から保持期間が過ぎたゲストは返す' do
      walk = FactoryBot.create(:walk, :with_arrivals, user: old_guest)
      walk.arrivals.update_all(updated_at: 31.days.ago) # rubocop:disable Rails/SkipsModelValidations
      expect(described_class.expired_guests).to contain_exactly(old_guest)
    end
  end

  describe '#hand_over_walks_to!' do
    let(:guest) { FactoryBot.create(:user, :guest) }
    let(:user) { FactoryBot.create(:user) }
    let!(:guest_walk) { FactoryBot.create(:walk, :with_arrivals, user: guest) }

    it '歩行中でないユーザーには、ゲストの歩行を歩行中のまま引き継ぐ' do
      guest.hand_over_walks_to!(user)
      expect(guest_walk.reload).to have_attributes(user:, active: true)
      expect(described_class.exists?(guest.id)).to be false
    end

    it '歩行中のユーザーには、ゲストの歩行を終了済みにして引き継ぐ' do
      user_walk = FactoryBot.create(:walk, :with_arrivals, user:)
      guest.hand_over_walks_to!(user)
      expect(guest_walk.reload).to have_attributes(user:, active: false)
      expect(user_walk.reload.active).to be true
    end
  end

  describe '#remember_me?' do
    it 'ゲストは remember_for(3日)を過ぎても保持期間内ならログイン状態を保つ' do
      guest = FactoryBot.create(:user, :guest)
      guest.remember_me!
      generated_at = 1.minute.from_now.utc
      travel_to(10.days.from_now) do
        expect(guest.remember_me?(guest.remember_token, generated_at)).to be true
      end
    end

    it 'ゲストでも保持期間を過ぎるとログイン状態が切れる' do
      guest = FactoryBot.create(:user, :guest)
      guest.remember_me!
      generated_at = 1.minute.from_now.utc
      travel_to(31.days.from_now) do
        expect(guest.remember_me?(guest.remember_token, generated_at)).to be false
      end
    end

    it 'ゲストでなければ remember_for(3日)を過ぎるとログイン状態が切れる' do
      user = FactoryBot.create(:user)
      user.remember_me!
      generated_at = 1.minute.from_now.utc
      travel_to(4.days.from_now) do
        expect(user.remember_me?(user.remember_token, generated_at)).to be false
      end
    end
  end
end
