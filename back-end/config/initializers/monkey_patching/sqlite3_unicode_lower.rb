# frozen_string_literal: true

# SQLite's own LOWER() only folds ASCII, so Cyrillic names would compare
# case-sensitively. Register a Ruby-backed function and use it for every
# case-insensitive name match instead of LOWER().
module Sqlite3UnicodeLower
  UNICODE_LOWER_ARITY = 1

  def configure_connection
    super

    @raw_connection.create_function('unicode_lower', UNICODE_LOWER_ARITY) do |func, value|
      func.result = value.dup.force_encoding(Encoding::UTF_8).downcase if value
    end
  end
end

ActiveSupport.on_load(:active_record) do
  ActiveSupport.on_load(:active_record_sqlite3adapter) { prepend Sqlite3UnicodeLower }
end
