# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Walk publications', :js, type: :system do
  let!(:user) { FactoryBot.create(:user) }
  let(:walk) { user.walks.take }

  before do
    sign_in user
    start_walk
    visit edit_walk_path(walk)
  end

  it 'スイッチを切り替えると、到着履歴を公開できる' do
    find('label[for="walk_publish"]').click
    expect(page).to have_text('到着履歴を公開しました。URLで到着履歴を共有しましょう。')
    expect(walk.reload.publish).to be true
  end

  it '公開中にスイッチを切り替えると、到着履歴を非公開にできる' do
    find('label[for="walk_publish"]').click
    expect(page).to have_text('到着履歴を公開しました。URLで到着履歴を共有しましょう。')

    find('label[for="walk_publish"]').click
    expect(page).to have_text('到着履歴を非公開にしました。')
  end
end
