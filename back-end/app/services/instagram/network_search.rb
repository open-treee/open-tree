require 'json'
require 'net/http'
require 'openssl'
require 'set'
require 'uri'

module Instagram
  class NetworkSearch < ApplicationService
    Error = Class.new(StandardError)

    ACTOR_PATH = 'acts/apify~instagram-followers-following-scraper'
    API_BASE_URL = 'https://api.apify.com/v2'
    DIRECTIONS = %w[followers following].freeze
    ACTOR_TIMEOUT_SECONDS = 270
    API_WAIT_SECONDS = 60
    REQUEST_TIMEOUT_SECONDS = 70
    OPEN_TIMEOUT_SECONDS = 15
    DATASET_PAGE_SIZE = 1000
    DATASET_FIRST_OFFSET = 0
    USERNAME_MAX_LENGTH = 30
    USERNAME_PATTERN = /\A[a-zA-Z0-9._]+\z/
    INSTAGRAM_HOSTS = %w[instagram.com www.instagram.com].freeze
    RUNNING_STATUSES = %w[READY RUNNING].freeze

    def initialize(profile_url)
      super()
      @username = Instagram::Profile.new(profile_url).username.downcase
      raise Instagram::Profile::Error, Instagram::Profile::INVALID_LINK unless valid_username?
    end

    def call
      raise Error, 'APIFY_API_TOKEN is not configured for the Rails server.' if api_token.blank?

      known_surnames = surname_keys
      return [] if known_surnames.empty?

      existing_usernames = instagram_usernames
      DIRECTIONS.flat_map { |direction| scrape(direction, known_surnames, existing_usernames) }
                 .uniq { |person| person[:username] }
    end

    private

    attr_reader :username

    def api_token
      ENV['APIFY_API_TOKEN']
    end

    def surname_keys
      Person.pluck(:last_name, :maiden_name).flatten
            .filter_map { |name| surname_key(name) }.to_set
    end

    def instagram_usernames
      Person.with_instagram.pluck(:instagram_urls).flatten.filter_map do |url|
        uri = URI.parse(url.to_s)
        next unless uri.is_a?(URI::HTTPS) && INSTAGRAM_HOSTS.include?(uri.host)

        uri.path.to_s.split('/').compact_blank.first&.downcase
      rescue URI::InvalidURIError
        nil
      end.to_set
    end

    def surname_key(name)
      Person::NameToken.keys_for(name).join(' ').presence
    end

    def valid_username?
      username.length <= USERNAME_MAX_LENGTH && username.match?(USERNAME_PATTERN)
    end

    def scrape(direction, known_surnames, existing_usernames)
      run = start_run(direction)
      unless run['status'] == 'SUCCEEDED'
        raise Error, 'Apify could not finish the Instagram scan. No people were added.'
      end

      dataset_items(run.fetch('defaultDatasetId')).filter_map do |item|
        raise Error, 'Apify could not read this Instagram profile. No people were added.' if item['error'].present?

        candidate(item, known_surnames, existing_usernames)
      end
    rescue KeyError, JSON::ParserError, Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError,
           OpenSSL::SSL::SSLError
      raise Error, 'Could not complete the Instagram scan through Apify. No people were added.'
    end

    def start_run(direction)
      query = URI.encode_www_form(waitForFinish: API_WAIT_SECONDS, timeout: ACTOR_TIMEOUT_SECONDS)
      uri = URI("#{API_BASE_URL}/#{ACTOR_PATH}/runs?#{query}")
      response = request(Net::HTTP::Post, uri, { usernames: [username], dataToScrape: direction })
      wait_for_run(JSON.parse(response.body).fetch('data'))
    end

    def wait_for_run(run)
      while RUNNING_STATUSES.include?(run['status'])
        query = URI.encode_www_form(waitForFinish: API_WAIT_SECONDS)
        uri = URI("#{API_BASE_URL}/actor-runs/#{URI.encode_www_form_component(run.fetch('id'))}?#{query}")
        run = JSON.parse(request(Net::HTTP::Get, uri).body).fetch('data')
      end
      run
    end

    def dataset_items(dataset_id)
      Enumerator.new do |items|
        offset = DATASET_FIRST_OFFSET
        loop do
          query = URI.encode_www_form(clean: true, limit: DATASET_PAGE_SIZE, offset:)
          uri = URI("#{API_BASE_URL}/datasets/#{URI.encode_www_form_component(dataset_id)}/items?#{query}")
          page = JSON.parse(request(Net::HTTP::Get, uri).body)
          raise Error, 'Apify returned an invalid Instagram result.' unless page.is_a?(Array)

          page.each { |item| items << item }
          break if page.length < DATASET_PAGE_SIZE

          offset += page.length
        end
      end
    end

    def candidate(item, known_surnames, existing_usernames)
      instagram_username = item['username'].to_s.downcase
      return if instagram_username.blank? || instagram_username == username || existing_usernames.include?(instagram_username)
      return unless instagram_username.match?(/\A[a-z0-9._]+\z/)

      name_parts = item['fullName'].to_s.squish.split
      first_name = name_parts.shift
      last_name = name_parts.join(' ')
      return if first_name.blank? || last_name.blank? || !known_surnames.include?(surname_key(last_name))

      {
        username: instagram_username,
        first_name:,
        last_name:,
        profile_pic_url: (item['profilePicUrl'] if Instagram::NetworkPhoto.valid_url?(item['profilePicUrl']))
      }
    end

    def request(request_class, uri, body = nil)
      request = request_class.new(uri)
      request['Authorization'] = "Bearer #{api_token}"
      request['Content-Type'] = 'application/json'
      request.body = JSON.generate(body) if body

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = OPEN_TIMEOUT_SECONDS
      http.read_timeout = REQUEST_TIMEOUT_SECONDS
      response = http.start { |connection| connection.request(request) }
      raise Error, 'Apify rejected the Instagram scan.' unless response.is_a?(Net::HTTPSuccess)

      response
    end
  end
end
