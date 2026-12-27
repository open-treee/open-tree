# frozen_string_literal: true

class AddThirdNameToPeople < ActiveRecord::Migration[7.1]
  def change
    add_column :people, :third_name, :string
  end
end
