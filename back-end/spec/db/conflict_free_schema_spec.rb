# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'conflict free schema versions' do
  let(:migration_versions) do
    Rails.root.join('db/migrate').children.map { |file| file.basename.to_s.split('_').first }.sort
  end

  let(:version_files) { Rails.root.join('db/schema_migrations').children.sort.map { |x| x.basename.to_s } }

  it 'stores one version file per migration' do
    expect(version_files).to eq migration_versions
  end

  it 'dumps schema.rb without a version' do
    stream = StringIO.new
    ActiveRecord::SchemaDumper.dump(ActiveRecord::Base.connection, stream)

    expect(stream.string).to include("ActiveRecord::Schema[#{ActiveRecord::Migration.current_version}].define() do")
    expect(version_files).to eq migration_versions
  end

  it 'loads the versions from the files when schema.rb carries none' do
    ActiveRecord::Base.connection.execute('DELETE FROM schema_migrations')

    ActiveRecord::Schema[ActiveRecord::Migration.current_version].define({}) { nil }

    expect(ActiveRecord::Base.connection.select_values('SELECT version FROM schema_migrations').sort)
      .to eq migration_versions
  end
end
