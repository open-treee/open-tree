# frozen_string_literal: true

require 'rspec-benchmark'

RSpec.configure do |config|
  config.define_derived_metadata(file_path: %r{/spec/performance/}) do |metadata|
    metadata[:type] = :performance
  end

  config.include RSpec::Benchmark::Matchers, type: :performance
  # RequestExampleGroup is a superset of RailsExampleGroup: transactions plus
  # `get`/`response`, so page renders can be benchmarked without a browser.
  config.include RSpec::Rails::RequestExampleGroup, type: :performance
  config.include Devise::Test::IntegrationHelpers, type: :performance
end
