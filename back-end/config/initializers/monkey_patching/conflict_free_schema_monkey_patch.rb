# frozen_string_literal: true

# conflict_free_schema only patches the structure.sql code paths, so it is a no-op
# for the :ruby schema format. The `version:` argument in db/schema.rb is the same
# merge conflict magnet as the version list at the bottom of structure.sql, so give
# it the same treatment: drop it from the dump and keep the versions as one file per
# migration under db/schema_migrations.
#
# The gem also calls SchemaMigration#all_versions, which only exists on Rails >= 7.2,
# so its own structure.sql dump is fixed here too.
module ConflictFreeSchema
  module SchemaVersions
    def self.of(connection)
      schema_migration = connection.schema_migration
      return schema_migration.all_versions if schema_migration.respond_to?(:all_versions)

      schema_migration.versions
    end
  end

  module BothSchemaFormats
    module PostgresqlAdapterMixin
      def dump_schema_information
        versions = ConflictFreeSchema::SchemaVersions.of(self)
        # rubocop:disable-next Rails/SkipsModelValidations
        ConflictFreeSchema::Database::SchemaVersionFiles.touch_all(versions) if versions.any?

        nil
      end
    end

    module SchemaDumperMixin
      def dump(stream)
        versions = ConflictFreeSchema::SchemaVersions.of(@connection)

        if versions.any?
          # rubocop:disable-next Rails/SkipsModelValidations
          ConflictFreeSchema::Database::SchemaVersionFiles.touch_all(versions)
          @version = nil
        end

        super
      end
    end

    module SchemaDefinitionMixin
      def define(info, &)
        super

        ConflictFreeSchema::Database::SchemaVersionFiles.load_all if info[:version].blank?
      end
    end
  end
end

ActiveSupport.on_load(:active_record) do
  ActiveSupport.on_load(:active_record_postgresqladapter) { prepend ConflictFreeSchema::BothSchemaFormats::PostgresqlAdapterMixin }
  ActiveRecord::SchemaDumper.prepend(ConflictFreeSchema::BothSchemaFormats::SchemaDumperMixin)
  ActiveRecord::Schema::Definition.prepend(ConflictFreeSchema::BothSchemaFormats::SchemaDefinitionMixin)
end
