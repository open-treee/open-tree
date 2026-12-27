# frozen_string_literal: true

class AddWomanMaidenNameToCouples < ActiveRecord::Migration[7.1]
  def change
    add_column :couples, :woman_maiden_name, :string
  end
end
