# A feed of what was added and changed. Existing records get the events their timestamps can tell:
# when they were added, when a person was last edited (what changed was not recorded then) or deleted.
class CreateActivities < ActiveRecord::Migration[7.1]
  ACTIONS = %w[created updated deleted restored].freeze
  SUBJECT_TYPES = %w[Person Couple Photo PhotoComment].freeze

  class Activity < ActiveRecord::Base
    self.table_name = :activities
  end

  def up
    create_table :activities do |t|
      t.string :subject_type, null: false
      t.bigint :subject_id, null: false
      t.string :subject_name, null: false
      t.references :person, foreign_key: { to_table: :people, on_delete: :nullify }
      t.references :admin_user, foreign_key: { on_delete: :nullify }
      t.string :action, null: false
      t.json :changeset, default: {}, null: false
      t.datetime :created_at, null: false

      t.index %i[subject_type subject_id]
      t.index :created_at
      t.check_constraint "action IN (#{ACTIONS.map { |action| "'#{action}'" }.join(', ')})", name: 'activities_action_check'
      t.check_constraint "subject_type IN (#{SUBJECT_TYPES.map { |type| "'#{type}'" }.join(', ')})",
                         name: 'activities_subject_type_check'
    end

    backfill
  end

  def down
    drop_table :activities
  end

  private

  def backfill
    rows = person_rows + couple_rows + photo_rows + comment_rows
    rows.each_slice(500) { |slice| Activity.insert_all!(slice) } if rows.any?
  end

  def event(type, id, name, action, at, person_id: nil, admin_user_id: nil)
    { subject_type: type, subject_id: id, subject_name: name.presence || "#{type} #{id}", person_id:,
      admin_user_id:, action:, changeset: {}, created_at: at }
  end

  def person_rows
    select_rows(<<~SQL.squish).flat_map do |id, first, last, created_by, edited_by, created_at, updated_at, deleted_at|
      SELECT id, first_name, last_name, created_by_id, edited_by_id, created_at, updated_at, deleted_at FROM people
    SQL
      name = [first, last].compact_blank.join(' ')
      events = [event('Person', id, name, 'created', created_at, person_id: id, admin_user_id: created_by)]
      if deleted_at
        events << event('Person', id, name, 'deleted', deleted_at, person_id: id, admin_user_id: edited_by)
      elsif Time.zone.parse(updated_at.to_s) > Time.zone.parse(created_at.to_s) + 1.second
        events << event('Person', id, name, 'updated', updated_at, person_id: id, admin_user_id: edited_by)
      end
      events
    end
  end

  # Only real pairs: the tree also makes a couple for every single person, which says nothing new.
  def couple_rows
    select_rows(<<~SQL.squish).map do |id, man_id, woman_id, created_by, created_at, man, woman|
      SELECT couples.id, man_id, woman_id, couples.created_by_id, couples.created_at,
             TRIM(COALESCE(men.first_name, '') || ' ' || COALESCE(men.last_name, '')),
             TRIM(COALESCE(women.first_name, '') || ' ' || COALESCE(women.last_name, ''))
      FROM couples
      JOIN people AS men ON men.id = couples.man_id
      JOIN people AS women ON women.id = couples.woman_id
    SQL
      event('Couple', id, "#{man} & #{woman}", 'created', created_at, person_id: man_id || woman_id,
                                                                       admin_user_id: created_by)
    end
  end

  def photo_rows
    select_rows(<<~SQL.squish).map do |id, description, person_id, created_at|
      SELECT photos.id, photos.description, COALESCE(photos.person_id, albums.person_id), photos.created_at
      FROM photos LEFT JOIN albums ON albums.id = photos.album_id
    SQL
      event('Photo', id, description.to_s.truncate(60), 'created', created_at, person_id:)
    end
  end

  def comment_rows
    select_rows(<<~SQL.squish).map do |id, body, person_id, created_at|
      SELECT photo_comments.id, photo_comments.body, COALESCE(photos.person_id, albums.person_id),
             photo_comments.created_at
      FROM photo_comments
      JOIN photos ON photos.id = photo_comments.photo_id
      LEFT JOIN albums ON albums.id = photos.album_id
    SQL
      event('PhotoComment', id, body.to_s.truncate(80), 'created', created_at, person_id:)
    end
  end
end
