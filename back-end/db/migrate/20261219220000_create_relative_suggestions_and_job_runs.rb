class CreateRelativeSuggestionsAndJobRuns < ActiveRecord::Migration[7.1]
  def change
    create_table :relative_suggestions do |t|
      t.references :person, null: false, index: false, foreign_key: { to_table: :people, on_delete: :cascade }
      t.references :candidate, null: false, foreign_key: { to_table: :people, on_delete: :cascade }
      t.string :relation, null: false
      t.integer :score, null: false
      t.json :reasons, default: [], null: false
      t.string :status, default: 'pending', null: false
      t.datetime :reviewed_at
      t.timestamps

      t.index %i[person_id candidate_id relation], unique: true
      t.index :status
      t.check_constraint 'person_id <> candidate_id', name: 'relative_suggestions_distinct_people'
      t.check_constraint "relation IN ('father', 'mother', 'sibling')", name: 'relative_suggestions_relation_check'
      t.check_constraint "status IN ('pending', 'accepted', 'rejected')", name: 'relative_suggestions_status_check'
    end

    create_table :job_runs do |t|
      t.string :job_class, null: false
      t.string :active_job_id, null: false
      t.string :queue_name
      t.json :arguments, default: [], null: false
      t.string :status, default: 'queued', null: false
      t.text :error
      t.datetime :started_at
      t.datetime :finished_at
      t.timestamps

      t.index :active_job_id, unique: true
      t.index :status
      t.check_constraint "status IN ('queued', 'running', 'succeeded', 'failed')", name: 'job_runs_status_check'
    end

    create_table :job_run_events do |t|
      t.references :job_run, null: false, foreign_key: { on_delete: :cascade }
      t.text :message, null: false
      t.datetime :created_at, null: false
    end
  end
end
