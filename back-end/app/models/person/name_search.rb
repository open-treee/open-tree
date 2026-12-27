# frozen_string_literal: true

class Person < ApplicationRecord
  class NameSearch
    WHOLE_WORD_SCORE = 100
    WORD_START_SCORE = 60
    FULL_NAME_WEIGHT = 1.0
    FIELD_WEIGHTS = { NameToken::ALIAS_FIELD => 0.95, 'maiden_name' => 0.9, 'third_name' => 0.8 }.freeze
    FAMILY_NAME_FIELDS = %w[last_name maiden_name].freeze
    STOP_WORDS = %w[family семья сімя].freeze
    LAST_CHARACTER = "\u{10FFFF}"

    def initialize(query, prefix: false, include_deleted: false)
      @keys = (NameToken.keys_for(query) - STOP_WORDS).uniq
      @prefix = prefix
      @include_deleted = include_deleted
    end

    def people(scope)
      return scope if keys.empty?

      scope.joins("INNER JOIN (#{people_sql}) AS name_matches ON name_matches.person_id = people.id")
           .order(Arel.sql('name_matches.score DESC'))
    end

    def couples(scope)
      return scope if keys.empty?

      scope.joins("INNER JOIN (#{couples_sql}) AS name_matches ON name_matches.couple_id = couples.id")
           .order(Arel.sql('name_matches.score DESC'))
    end

    private

    attr_reader :keys, :prefix, :include_deleted

    def people_sql
      <<~SQL.squish
        SELECT hits.person_id, SUM(hits.score) AS score
        FROM (#{hits_sql}) AS hits
        GROUP BY hits.person_id
        HAVING COUNT(*) = #{keys.size}
      SQL
    end

    def couples_sql
      <<~SQL.squish
        SELECT partner_hits.couple_id, SUM(partner_hits.score) AS score
        FROM (
          SELECT name_couples.id AS couple_id, hits.word, MAX(hits.score) AS score
          FROM (#{hits_sql}) AS hits
          CROSS JOIN couples AS name_couples
            ON name_couples.man_id = hits.person_id OR name_couples.woman_id = hits.person_id
          GROUP BY name_couples.id, hits.word
        ) AS partner_hits
        GROUP BY partner_hits.couple_id
        HAVING COUNT(*) = #{keys.size}
      SQL
    end

    def hits_sql
      <<~SQL.squish
        SELECT words.word, tokens.person_id,
               MAX(CASE WHEN tokens.key = words.key THEN #{WHOLE_WORD_SCORE} ELSE #{WORD_START_SCORE} END
                   * CASE tokens.field #{field_weights_sql} ELSE #{FULL_NAME_WEIGHT} END) AS score
        FROM (#{words_sql}) AS words
        CROSS JOIN person_name_tokens AS tokens ON #{key_condition}
        #{deleted_people_condition}
        GROUP BY words.word, tokens.person_id
      SQL
    end

    def words_sql
      keys.each_with_index.map do |key, word|
        ActiveRecord::Base.sanitize_sql_array(
          ['SELECT ? AS word, ? AS key, ? AS upper_key, ? AS male_form',
           word, key, key + LAST_CHARACTER, Surname.stem(key)]
        )
      end.join(' UNION ALL ')
    end

    def key_condition
      return 'tokens.key = words.key' unless prefix

      <<~SQL.squish
        ((tokens.key >= words.key AND tokens.key < words.upper_key)
          OR (tokens.key = words.male_form AND tokens.field IN (#{family_name_fields_sql})))
      SQL
    end

    def family_name_fields_sql
      FAMILY_NAME_FIELDS.map { |field| "'#{field}'" }.join(', ')
    end

    def field_weights_sql
      FIELD_WEIGHTS.map { |field, weight| "WHEN '#{field}' THEN #{weight}" }.join(' ')
    end

    def deleted_people_condition
      return '' if include_deleted

      'CROSS JOIN people AS token_people ON token_people.id = tokens.person_id AND token_people.deleted_at IS NULL'
    end
  end
end
