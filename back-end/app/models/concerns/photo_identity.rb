# frozen_string_literal: true

module PhotoIdentity
  extend ActiveSupport::Concern

  included do
    belongs_to :person, optional: true

    scope :of, ->(identity) { where(identity) }
  end

  def identity = { person_id:, name: }
end
