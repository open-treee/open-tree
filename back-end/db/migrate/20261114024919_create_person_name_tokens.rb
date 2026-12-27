# frozen_string_literal: true

class CreatePersonNameTokens < ActiveRecord::Migration[7.1]
  class Person < ActiveRecord::Base
    self.table_name = :people
  end

  class NameToken < ActiveRecord::Base
    self.table_name = :person_name_tokens
  end

  def up
    create_table :person_name_tokens do |t|
      t.references :person, null: false, foreign_key: { on_delete: :cascade }
      t.string :field, null: false
      t.string :key, null: false
      t.check_constraint "field IN ('first_name', 'last_name', 'maiden_name', 'third_name')",
                         name: 'person_name_tokens_field_check'
    end
    add_index :person_name_tokens, %i[key person_id field], unique: true

    rows = Person.find_each.flat_map do |person|
      ::Person::NameToken.rows_for(person).map { |row| row.merge(person_id: person.id) }
    end
    NameToken.insert_all(rows) if rows.any?
  end

  def down
    drop_table :person_name_tokens
  end
end
