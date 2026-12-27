# frozen_string_literal: true

class AddCreatorAndEditorForPersonAndForCouple < ActiveRecord::Migration[7.1]
  def up
    add_column :people, :created_by_id, :bigint
    add_column :people, :edited_by_id, :bigint

    add_column :couples, :created_by_id, :bigint
    add_column :couples, :edited_by_id, :bigint

    add_foreign_key :people, :admin_users, column: :created_by_id
    add_foreign_key :people, :admin_users, column: :edited_by_id

    add_foreign_key :couples, :admin_users, column: :created_by_id
    add_foreign_key :couples, :admin_users, column: :edited_by_id
  end

  def down
    remove_column :people, :created_by_id
    remove_column :people, :edited_by_id

    remove_column :couples, :created_by_id
    remove_column :couples, :edited_by_id
  end
end
