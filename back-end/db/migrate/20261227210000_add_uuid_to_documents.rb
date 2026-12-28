# frozen_string_literal: true

class AddUuidToDocuments < ActiveRecord::Migration[7.1]
  class MigrationDocument < ActiveRecord::Base
    self.table_name = 'documents'
  end

  def change
    add_column :documents, :uuid, :string
    up_only do
      MigrationDocument.reset_column_information
      MigrationDocument.find_each { |document| document.update_columns(uuid: SecureRandom.uuid) }
    end
    change_column_null :documents, :uuid, false
    add_index :documents, :uuid, unique: true
  end
end
