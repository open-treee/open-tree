# frozen_string_literal: true

# T7 of docs/epics/multiple-spouses.md: people live only in Person, parents only on Person.
# Release order, backup and restore: docs/releases/multiple-spouses.md.
class RemovePeopleColumnsFromCouples < ActiveRecord::Migration[7.1]
  PERSON_COLUMNS = %w[first_name last_name birth_date end_date deleted_at].freeze

  def up
    unmoved = select_value(<<~SQL.squish).to_i
      SELECT COUNT(*) FROM couples
      WHERE (man_id IS NULL AND (CONCAT(man_first_name, man_last_name, man_birth_date, man_end_date) ~ '\\S'
                                 OR id IN (#{avatar_owners('man_avatar')})))
         OR (woman_id IS NULL AND (CONCAT(woman_first_name, woman_last_name, woman_maiden_name,
                                          woman_birth_date, woman_end_date) ~ '\\S'
                                   OR id IN (#{avatar_owners('woman_avatar')})))
    SQL
    if unmoved.positive?
      raise "#{unmoved} couples hold people that are not in Person yet. " \
            'Run bin/rails people:move_from_couples on the previous release first.'
    end

    # The photos already belong to Person (same blobs), so only the couple attachments go.
    execute "DELETE FROM active_storage_attachments WHERE record_type = 'Couple' " \
            "AND name IN ('man_avatar', 'woman_avatar')"
    # Empty parent placeholders: unknown parents are now simply no father_id/mother_id.
    execute 'DELETE FROM couples WHERE man_id IS NULL AND woman_id IS NULL'
    remove_columns :couples, *%w[man woman].flat_map { |role| PERSON_COLUMNS.map { |column| "#{role}_#{column}" } },
                   :woman_maiden_name, :man_parent_id, :woman_parent_id
  end

  def down
    raise ActiveRecord::IrreversibleMigration, 'Restore the backup: docs/releases/multiple-spouses.md'
  end

  private

  def avatar_owners(name)
    "SELECT record_id FROM active_storage_attachments WHERE record_type = 'Couple' AND name = '#{name}'"
  end
end
