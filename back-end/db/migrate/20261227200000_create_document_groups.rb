# frozen_string_literal: true

class CreateDocumentGroups < ActiveRecord::Migration[7.1]
  NAME = 'documents_single_owner'
  PERSON_OR_FAMILY = 'person_id IS NULL OR couple_id IS NULL'
  PERSON_FAMILY_OR_GROUP =
    '(person_id IS NOT NULL) + (couple_id IS NOT NULL) + (document_group_id IS NOT NULL) <= 1'

  def change
    create_table :document_groups do |t|
      t.references :person, foreign_key: { on_delete: :nullify }
      t.references :couple, foreign_key: { on_delete: :nullify }
      t.string :title, null: false
      t.text :description
      t.timestamps
      t.check_constraint PERSON_OR_FAMILY, name: 'document_groups_single_owner'
    end

    add_reference :documents, :document_group, foreign_key: { on_delete: :nullify }
    add_column :documents, :folder, :string
    remove_check_constraint :documents, PERSON_OR_FAMILY, name: NAME
    add_check_constraint :documents, PERSON_FAMILY_OR_GROUP, name: NAME
  end
end
