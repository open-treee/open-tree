# frozen_string_literal: true

class AddFiratNameLastNameForAdmin < ActiveRecord::Migration[7.1]
  def change
    add_column :admin_users, :first_name, :string
    add_column :admin_users, :last_name, :string
  end
end
