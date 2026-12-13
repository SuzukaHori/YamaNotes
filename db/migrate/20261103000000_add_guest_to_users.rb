# frozen_string_literal: true

class AddGuestToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :guest, :boolean, null: false, default: false
    change_column_null :users, :provider, true
    change_column_null :users, :uid, true
  end
end
