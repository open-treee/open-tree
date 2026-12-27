# frozen_string_literal: true

class AddCityToPeople < ActiveRecord::Migration[7.1]
  def change
    add_column :people, :city, :string
  end
end
