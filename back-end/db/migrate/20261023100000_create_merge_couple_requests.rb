# frozen_string_literal: true

class CreateMergeCoupleRequests < ActiveRecord::Migration[7.1]
  def change
    create_table :merge_couple_requests do |t|
      t.references :couple_a, foreign_key: { to_table: :couples, on_delete: :nullify }
      t.references :couple_b, foreign_key: { to_table: :couples, on_delete: :nullify }
      t.jsonb :choices, null: false, default: {}
      t.jsonb :merged_couple
      t.string :status, null: false, default: 'draft'
      t.datetime :applied_at
      t.timestamps
      t.check_constraint "status IN ('draft', 'applied')", name: 'merge_couple_requests_status_check'
    end

    create_table :merge_ambiguous_items do |t|
      t.references :merge_couple_request, null: false, foreign_key: { on_delete: :cascade }
      t.references :person_a, foreign_key: { to_table: :people, on_delete: :nullify }
      t.references :person_b, foreign_key: { to_table: :people, on_delete: :nullify }
      t.jsonb :choices, null: false, default: {}
      t.timestamps
      t.index %i[merge_couple_request_id person_a_id], unique: true
      t.index %i[merge_couple_request_id person_b_id], unique: true
    end

    create_table :merged_people do |t|
      t.references :merge_ambiguous_item, foreign_key: { on_delete: :nullify }
      t.references :merged_into, foreign_key: { to_table: :people, on_delete: :nullify }
      t.bigint :original_person_id, null: false
      t.jsonb :person_attributes, null: false
      t.timestamps
    end
  end
end
