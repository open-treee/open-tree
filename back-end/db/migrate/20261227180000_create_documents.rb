# frozen_string_literal: true

class CreateDocuments < ActiveRecord::Migration[7.1]
  def change
    create_table :documents do |t|
      t.references :person, foreign_key: { on_delete: :nullify }
      t.references :couple, foreign_key: { on_delete: :nullify }
      t.string :title
      t.text :description
      t.timestamps
      t.check_constraint 'person_id IS NULL OR couple_id IS NULL', name: 'documents_single_owner'
    end
  end
end
