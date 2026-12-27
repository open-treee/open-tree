# frozen_string_literal: true

class AllowAliasPersonNameTokens < ActiveRecord::Migration[7.1]
  def change
    remove_check_constraint :person_name_tokens, "field IN ('first_name', 'last_name', 'maiden_name', 'third_name')",
                            name: 'person_name_tokens_field_check'
    add_check_constraint :person_name_tokens, "field IN ('first_name', 'last_name', 'maiden_name', 'third_name', 'alias')",
                         name: 'person_name_tokens_field_check'
  end
end
