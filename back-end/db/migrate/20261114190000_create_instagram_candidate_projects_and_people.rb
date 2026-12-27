# frozen_string_literal: true

class CreateInstagramCandidateProjectsAndPeople < ActiveRecord::Migration[7.1]
  def change
    create_table :instagram_candidate_projects do |t|
      t.references :admin_user, null: false, foreign_key: true
      t.string :source_url, null: false
      t.string :source_username, null: false
      t.timestamps
    end

    create_table :instagram_candidate_people do |t|
      t.references :instagram_candidate_project, null: false, index: false, foreign_key: true
      t.references :matched_person, foreign_key: { to_table: :people }
      t.references :person, foreign_key: { to_table: :people }
      t.string :username, null: false
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :profile_pic_url
      t.string :review_status, null: false, default: 'checking'
      t.text :review_reason
      t.float :face_distance
      t.json :face_descriptor
      t.timestamps
    end

    add_index :instagram_candidate_people, %i[instagram_candidate_project_id username], unique: true,
                                                                                       name: 'index_instagram_candidate_people_on_project_and_username'
    add_check_constraint :instagram_candidate_people,
                         "review_status IN ('checking', 'ready', 'duplicate', 'uncheckable', 'no_face', 'added')",
                         name: 'instagram_candidate_people_review_status_check'
  end
end
