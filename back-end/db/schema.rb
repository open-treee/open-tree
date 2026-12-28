# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define() do
  create_table "active_admin_comments", force: :cascade do |t|
    t.string "namespace"
    t.text "body"
    t.string "resource_type"
    t.bigint "resource_id"
    t.string "author_type"
    t.bigint "author_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_type", "author_id"], name: "index_active_admin_comments_on_author"
    t.index ["namespace"], name: "index_active_admin_comments_on_namespace"
    t.index ["resource_type", "resource_id"], name: "index_active_admin_comments_on_resource"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "activities", force: :cascade do |t|
    t.string "subject_type", null: false
    t.bigint "subject_id", null: false
    t.string "subject_name", null: false
    t.integer "person_id"
    t.integer "admin_user_id"
    t.string "action", null: false
    t.json "changeset", default: {}, null: false
    t.datetime "created_at", null: false
    t.index ["admin_user_id"], name: "index_activities_on_admin_user_id"
    t.index ["created_at"], name: "index_activities_on_created_at"
    t.index ["person_id"], name: "index_activities_on_person_id"
    t.index ["subject_type", "subject_id"], name: "index_activities_on_subject_type_and_subject_id"
    t.check_constraint "action IN ('created', 'updated', 'deleted', 'restored')", name: "activities_action_check"
    t.check_constraint "subject_type IN ('Person', 'Couple', 'Photo', 'PhotoComment', 'MediaItem', 'Document', 'DocumentGroup', 'GodparentLink')", name: "activities_subject_type_check"
  end

  create_table "admin_users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name"
    t.string "last_name"
    t.index ["email"], name: "index_admin_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admin_users_on_reset_password_token", unique: true
  end

  create_table "albums", force: :cascade do |t|
    t.integer "person_id"
    t.string "title", null: false
    t.string "facebook_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["person_id", "facebook_url"], name: "index_albums_on_person_id_and_facebook_url", unique: true
  end

  create_table "authors", force: :cascade do |t|
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "profile_key"
    t.integer "person_id"
    t.index ["person_id"], name: "index_authors_on_person_id"
    t.index ["profile_key"], name: "index_authors_on_profile_key", unique: true
  end

  create_table "couple_hierarchies", id: false, force: :cascade do |t|
    t.integer "ancestor_id", null: false
    t.integer "descendant_id", null: false
    t.integer "generations", null: false
    t.index ["ancestor_id", "descendant_id", "generations"], name: "couple_anc_desc_idx", unique: true
    t.index ["descendant_id"], name: "couple_desc_idx"
  end

  create_table "couples", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "uuid", null: false
    t.bigint "man_id"
    t.bigint "woman_id"
    t.integer "man_position"
    t.integer "woman_position"
    t.string "start_date"
    t.string "end_date"
    t.bigint "created_by_id"
    t.bigint "edited_by_id"
    t.index ["man_id", "woman_id"], name: "index_couples_on_man_id_and_woman_id", unique: true
    t.index ["uuid"], name: "index_couples_on_uuid", unique: true
    t.index ["woman_id"], name: "index_couples_on_woman_id"
    t.check_constraint "man_id <> woman_id", name: "couples_distinct_partners"
  end

  create_table "document_groups", force: :cascade do |t|
    t.integer "person_id"
    t.integer "couple_id"
    t.string "title", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["couple_id"], name: "index_document_groups_on_couple_id"
    t.index ["person_id"], name: "index_document_groups_on_person_id"
    t.check_constraint "person_id IS NULL OR couple_id IS NULL", name: "document_groups_single_owner"
  end

  create_table "documents", force: :cascade do |t|
    t.integer "person_id"
    t.integer "couple_id"
    t.string "title"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "document_group_id"
    t.string "folder"
    t.string "uuid", null: false
    t.index ["couple_id"], name: "index_documents_on_couple_id"
    t.index ["document_group_id"], name: "index_documents_on_document_group_id"
    t.index ["person_id"], name: "index_documents_on_person_id"
    t.index ["uuid"], name: "index_documents_on_uuid", unique: true
    t.check_constraint "(person_id IS NOT NULL) + (couple_id IS NOT NULL) + (document_group_id IS NOT NULL) <= 1", name: "documents_single_owner"
  end

  create_table "godparent_links", force: :cascade do |t|
    t.integer "person_id", null: false
    t.integer "godparent_id"
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["godparent_id"], name: "index_godparent_links_on_godparent_id"
    t.index ["person_id", "godparent_id"], name: "index_godparent_links_on_person_and_godparent", unique: true, where: "godparent_id IS NOT NULL"
    t.index ["person_id", "name"], name: "index_godparent_links_on_person_and_name", unique: true, where: "godparent_id IS NULL"
    t.index ["person_id"], name: "index_godparent_links_on_person_id"
    t.check_constraint "godparent_id IS NOT NULL OR (name IS NOT NULL AND name <> '')", name: "godparent_links_name_or_person"
    t.check_constraint "godparent_id IS NULL OR godparent_id <> person_id", name: "godparent_links_distinct_people"
  end

  create_table "grandparent_links", force: :cascade do |t|
    t.integer "grandparent_id", null: false
    t.integer "grandchild_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["grandchild_id"], name: "index_grandparent_links_on_grandchild_id"
    t.index ["grandparent_id", "grandchild_id"], name: "index_grandparent_links_on_grandparent_id_and_grandchild_id", unique: true
    t.check_constraint "grandparent_id <> grandchild_id", name: "grandparent_links_distinct_people"
  end

  create_table "instagram_candidate_people", force: :cascade do |t|
    t.integer "instagram_candidate_project_id", null: false
    t.integer "matched_person_id"
    t.integer "person_id"
    t.string "username", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "profile_pic_url"
    t.string "review_status", default: "checking", null: false
    t.text "review_reason"
    t.float "face_distance"
    t.json "face_descriptor"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["instagram_candidate_project_id", "username"], name: "index_instagram_candidate_people_on_project_and_username", unique: true
    t.index ["matched_person_id"], name: "index_instagram_candidate_people_on_matched_person_id"
    t.index ["person_id"], name: "index_instagram_candidate_people_on_person_id"
    t.check_constraint "review_status IN ('checking', 'ready', 'duplicate', 'uncheckable', 'no_face', 'added')", name: "instagram_candidate_people_review_status_check"
  end

  create_table "instagram_candidate_projects", force: :cascade do |t|
    t.integer "admin_user_id", null: false
    t.string "source_url", null: false
    t.string "source_username", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admin_user_id"], name: "index_instagram_candidate_projects_on_admin_user_id"
  end

  create_table "job_run_events", force: :cascade do |t|
    t.integer "job_run_id", null: false
    t.text "message", null: false
    t.datetime "created_at", null: false
    t.index ["job_run_id"], name: "index_job_run_events_on_job_run_id"
  end

  create_table "job_runs", force: :cascade do |t|
    t.string "job_class", null: false
    t.string "active_job_id", null: false
    t.string "queue_name"
    t.json "arguments", default: [], null: false
    t.string "status", default: "queued", null: false
    t.text "error"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_job_runs_on_active_job_id", unique: true
    t.index ["status"], name: "index_job_runs_on_status"
    t.check_constraint "status IN ('queued', 'running', 'succeeded', 'failed')", name: "job_runs_status_check"
  end

  create_table "media_items", force: :cascade do |t|
    t.integer "person_id", null: false
    t.string "kind", null: false
    t.string "title"
    t.text "body"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["person_id"], name: "index_media_items_on_person_id"
  end

  create_table "merge_ambiguous_items", force: :cascade do |t|
    t.bigint "merge_couple_request_id", null: false
    t.bigint "person_a_id"
    t.bigint "person_b_id"
    t.json "choices", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["merge_couple_request_id", "person_a_id"], name: "idx_on_merge_couple_request_id_person_a_id_ab8747dfe8", unique: true
    t.index ["merge_couple_request_id", "person_b_id"], name: "idx_on_merge_couple_request_id_person_b_id_9574bcc935", unique: true
    t.index ["merge_couple_request_id"], name: "index_merge_ambiguous_items_on_merge_couple_request_id"
    t.index ["person_a_id"], name: "index_merge_ambiguous_items_on_person_a_id"
    t.index ["person_b_id"], name: "index_merge_ambiguous_items_on_person_b_id"
  end

  create_table "merge_couple_requests", force: :cascade do |t|
    t.bigint "couple_a_id"
    t.bigint "couple_b_id"
    t.json "choices", default: {}, null: false
    t.json "merged_couple"
    t.string "status", default: "draft", null: false
    t.datetime "applied_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["couple_a_id"], name: "index_merge_couple_requests_on_couple_a_id"
    t.index ["couple_b_id"], name: "index_merge_couple_requests_on_couple_b_id"
    t.check_constraint "status IN ('draft', 'applied')", name: "merge_couple_requests_status_check"
  end

  create_table "merged_people", force: :cascade do |t|
    t.bigint "merge_ambiguous_item_id"
    t.bigint "merged_into_id"
    t.bigint "original_person_id", null: false
    t.json "person_attributes", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["merge_ambiguous_item_id"], name: "index_merged_people_on_merge_ambiguous_item_id"
    t.index ["merged_into_id"], name: "index_merged_people_on_merged_into_id"
  end

  create_table "pending_people", force: :cascade do |t|
    t.string "instagram_url", null: false
    t.string "first_name"
    t.string "last_name", null: false
    t.string "gender"
    t.datetime "rejected_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["instagram_url"], name: "index_pending_people_on_instagram_url", unique: true
  end

  create_table "people", force: :cascade do |t|
    t.string "uuid", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "maiden_name"
    t.string "gender"
    t.string "birth_date"
    t.string "end_date"
    t.datetime "deleted_at"
    t.bigint "father_id"
    t.bigint "mother_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone"
    t.string "telegram_url"
    t.bigint "created_by_id"
    t.bigint "edited_by_id"
    t.boolean "adopted", default: false, null: false
    t.string "third_name"
    t.string "city"
    t.json "instagram_urls", default: [], null: false
    t.boolean "deceased", default: false, null: false
    t.json "facebook_urls", default: [], null: false
    t.string "birth_place"
    t.json "odnoklassniki_urls", default: [], null: false
    t.string "baptism_date"
    t.string "baptism_place"
    t.index ["father_id"], name: "index_people_on_father_id"
    t.index ["mother_id"], name: "index_people_on_mother_id"
    t.index ["uuid"], name: "index_people_on_uuid", unique: true
    t.check_constraint "father_id <> id AND mother_id <> id", name: "people_not_own_parent"
    t.check_constraint "father_id <> mother_id", name: "people_distinct_parents"
    t.check_constraint "gender IN ('male', 'female')", name: "people_gender_check"
  end

  create_table "person_faces", force: :cascade do |t|
    t.integer "person_id", null: false
    t.string "avatar_checksum", null: false
    t.json "descriptor"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["person_id"], name: "index_person_faces_on_person_id", unique: true
  end

  create_table "person_name_tokens", force: :cascade do |t|
    t.integer "person_id", null: false
    t.string "field", null: false
    t.string "key", null: false
    t.index ["key", "person_id", "field"], name: "index_person_name_tokens_on_key_and_person_id_and_field", unique: true
    t.index ["person_id"], name: "index_person_name_tokens_on_person_id"
    t.check_constraint "field IN ('first_name', 'last_name', 'maiden_name', 'third_name', 'alias')", name: "person_name_tokens_field_check"
  end

  create_table "photo_comments", force: :cascade do |t|
    t.integer "photo_id", null: false
    t.integer "author_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "facebook_comment_id"
    t.index ["author_id"], name: "index_photo_comments_on_author_id"
    t.index ["photo_id", "facebook_comment_id"], name: "index_photo_comments_on_photo_id_and_facebook_comment_id", unique: true
    t.index ["photo_id"], name: "index_photo_comments_on_photo_id"
  end

  create_table "photo_face_rejections", force: :cascade do |t|
    t.integer "photo_face_id", null: false
    t.integer "person_id"
    t.string "name"
    t.datetime "created_at", null: false
    t.index ["person_id"], name: "index_photo_face_rejections_on_person_id"
    t.index ["photo_face_id", "name"], name: "index_photo_face_rejections_on_photo_face_id_and_name", unique: true
    t.index ["photo_face_id", "person_id"], name: "index_photo_face_rejections_on_photo_face_id_and_person_id", unique: true
    t.check_constraint "(person_id IS NULL) <> (name IS NULL)", name: "photo_face_rejections_person_or_name_check"
  end

  create_table "photo_faces", force: :cascade do |t|
    t.integer "photo_id", null: false
    t.float "x", null: false
    t.float "y", null: false
    t.float "width", null: false
    t.float "height", null: false
    t.integer "pixels", null: false
    t.binary "descriptor"
    t.index ["photo_id"], name: "index_photo_faces_on_photo_id"
  end

  create_table "photo_likes", force: :cascade do |t|
    t.integer "photo_id", null: false
    t.integer "author_id", null: false
    t.string "network", null: false
    t.string "reaction", default: "like", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_id"], name: "index_photo_likes_on_author_id"
    t.index ["photo_id", "author_id", "network"], name: "index_photo_likes_on_photo_id_and_author_id_and_network", unique: true
  end

  create_table "photo_tags", force: :cascade do |t|
    t.integer "photo_id", null: false
    t.integer "person_id"
    t.float "x", null: false
    t.float "y", null: false
    t.float "width", null: false
    t.float "height", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.integer "photo_face_id"
    t.index ["name"], name: "index_photo_tags_on_name"
    t.index ["person_id"], name: "index_photo_tags_on_person_id"
    t.index ["photo_face_id"], name: "index_photo_tags_on_photo_face_id", unique: true
    t.index ["photo_id", "person_id"], name: "index_photo_tags_on_photo_id_and_person_id", unique: true
    t.check_constraint "(person_id IS NULL) <> (name IS NULL)", name: "photo_tags_person_or_name_check"
  end

  create_table "photos", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "person_id"
    t.integer "album_id"
    t.string "facebook_photo_id"
    t.text "description"
    t.integer "likes_count", default: 0, null: false
    t.integer "facebook_likes_count"
    t.integer "facebook_shares_count"
    t.datetime "faces_read_at"
    t.index ["album_id", "facebook_photo_id"], name: "index_photos_on_album_id_and_facebook_photo_id", unique: true
    t.index ["person_id", "facebook_photo_id"], name: "index_photos_on_person_id_and_facebook_photo_id", unique: true
    t.index ["person_id"], name: "index_photos_on_person_id"
    t.check_constraint "person_id IS NULL OR album_id IS NULL", name: "photos_single_owner"
  end

  create_table "possible_ancestors", force: :cascade do |t|
    t.integer "descendant_id", null: false
    t.integer "ancestor_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ancestor_id"], name: "index_possible_ancestors_on_ancestor_id"
    t.index ["descendant_id", "ancestor_id"], name: "index_possible_ancestors_on_descendant_id_and_ancestor_id", unique: true
    t.check_constraint "descendant_id <> ancestor_id", name: "possible_ancestors_distinct_people"
  end

  create_table "relative_suggestions", force: :cascade do |t|
    t.integer "person_id", null: false
    t.integer "candidate_id", null: false
    t.string "relation", null: false
    t.integer "score", null: false
    t.json "reasons", default: [], null: false
    t.string "status", default: "pending", null: false
    t.datetime "reviewed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["candidate_id"], name: "index_relative_suggestions_on_candidate_id"
    t.index ["person_id", "candidate_id", "relation"], name: "idx_on_person_id_candidate_id_relation_0363fcf385", unique: true
    t.index ["status"], name: "index_relative_suggestions_on_status"
    t.check_constraint "person_id <> candidate_id", name: "relative_suggestions_distinct_people"
    t.check_constraint "relation IN ('father', 'mother', 'sibling')", name: "relative_suggestions_relation_check"
    t.check_constraint "status IN ('pending', 'accepted', 'rejected')", name: "relative_suggestions_status_check"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "activities", "admin_users", on_delete: :nullify
  add_foreign_key "activities", "people", on_delete: :nullify
  add_foreign_key "albums", "people", on_delete: :nullify
  add_foreign_key "authors", "people", on_delete: :nullify
  add_foreign_key "couples", "admin_users", column: "created_by_id"
  add_foreign_key "couples", "admin_users", column: "edited_by_id"
  add_foreign_key "couples", "people", column: "man_id", on_delete: :nullify
  add_foreign_key "couples", "people", column: "woman_id", on_delete: :nullify
  add_foreign_key "document_groups", "couples", on_delete: :nullify
  add_foreign_key "document_groups", "people", on_delete: :nullify
  add_foreign_key "documents", "couples", on_delete: :nullify
  add_foreign_key "documents", "document_groups", on_delete: :nullify
  add_foreign_key "documents", "people", on_delete: :nullify
  add_foreign_key "godparent_links", "people", column: "godparent_id", on_delete: :nullify
  add_foreign_key "godparent_links", "people", on_delete: :cascade
  add_foreign_key "grandparent_links", "people", column: "grandchild_id", on_delete: :cascade
  add_foreign_key "grandparent_links", "people", column: "grandparent_id", on_delete: :cascade
  add_foreign_key "instagram_candidate_people", "instagram_candidate_projects"
  add_foreign_key "instagram_candidate_people", "people"
  add_foreign_key "instagram_candidate_people", "people", column: "matched_person_id"
  add_foreign_key "instagram_candidate_projects", "admin_users"
  add_foreign_key "job_run_events", "job_runs", on_delete: :cascade
  add_foreign_key "media_items", "people"
  add_foreign_key "merge_ambiguous_items", "merge_couple_requests", on_delete: :cascade
  add_foreign_key "merge_ambiguous_items", "people", column: "person_a_id", on_delete: :nullify
  add_foreign_key "merge_ambiguous_items", "people", column: "person_b_id", on_delete: :nullify
  add_foreign_key "merge_couple_requests", "couples", column: "couple_a_id", on_delete: :nullify
  add_foreign_key "merge_couple_requests", "couples", column: "couple_b_id", on_delete: :nullify
  add_foreign_key "merged_people", "merge_ambiguous_items", on_delete: :nullify
  add_foreign_key "merged_people", "people", column: "merged_into_id", on_delete: :nullify
  add_foreign_key "people", "admin_users", column: "created_by_id"
  add_foreign_key "people", "admin_users", column: "edited_by_id"
  add_foreign_key "people", "people", column: "father_id", on_delete: :nullify
  add_foreign_key "people", "people", column: "mother_id", on_delete: :nullify
  add_foreign_key "person_faces", "people", on_delete: :cascade
  add_foreign_key "person_name_tokens", "people", on_delete: :cascade
  add_foreign_key "photo_comments", "authors"
  add_foreign_key "photo_comments", "photos", on_delete: :cascade
  add_foreign_key "photo_face_rejections", "people", on_delete: :cascade
  add_foreign_key "photo_face_rejections", "photo_faces", on_delete: :cascade
  add_foreign_key "photo_faces", "photos", on_delete: :cascade
  add_foreign_key "photo_likes", "authors"
  add_foreign_key "photo_likes", "photos", on_delete: :cascade
  add_foreign_key "photo_tags", "people", on_delete: :cascade
  add_foreign_key "photo_tags", "photo_faces", on_delete: :nullify
  add_foreign_key "photo_tags", "photos", on_delete: :cascade
  add_foreign_key "photos", "albums", on_delete: :nullify
  add_foreign_key "photos", "people", on_delete: :nullify
  add_foreign_key "possible_ancestors", "people", column: "ancestor_id", on_delete: :cascade
  add_foreign_key "possible_ancestors", "people", column: "descendant_id", on_delete: :cascade
  add_foreign_key "relative_suggestions", "people", column: "candidate_id", on_delete: :cascade
  add_foreign_key "relative_suggestions", "people", on_delete: :cascade
end
