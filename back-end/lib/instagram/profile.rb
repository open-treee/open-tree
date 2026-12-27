# frozen_string_literal: true

require 'open-uri'

module Instagram
  class Profile
    Error = Class.new(StandardError)

    PROFILE_HOSTS = %w[instagram.com www.instagram.com].freeze
    USER_AGENT = 'facebookexternalhit/1.1'
    OPEN_TIMEOUT = 5
    READ_TIMEOUT = 10
    USERNAME_MAX_LENGTH = 30
    NETWORK_ERRORS = [OpenURI::HTTPError, SocketError, Timeout::Error, SystemCallError, OpenSSL::SSL::SSLError].freeze
    INVALID_LINK = 'Enter an Instagram profile link, like https://www.instagram.com/username.'
    TITLE_NAME = /\A(?<name>.*?)\s*\(@[^)]+\)/
    BIO = /on Instagram: "(?<bio>.*)"\z/m
    CITY = /📍[^\p{L}\p{N}\n]*(?<city>\p{L}[\p{L}\p{M}'’ .-]*)/
    CITY_TRAILING_PUNCTUATION = /[\s.'’-]+\z/
    MAX_CITY_WORDS = 3
    USERNAME_PATTERN = /\A[a-zA-Z0-9._]+\z/

    def self.load(profile_url) = new(profile_url).load

    def self.username_for(profile_url)
      new(profile_url.to_s.strip.sub(/\Ahttp:/i, 'https:')).username.downcase
    rescue Error
      nil
    end

    def self.url_for(username)
      "https://www.instagram.com/#{username}/" if username
    end

    attr_reader :username

    def initialize(profile_url)
      uri = parse_profile(profile_url)
      @username = path_segments(uri).first
      @profile_uri = uri
    end

    def load
      @page = Nokogiri::HTML(read(@profile_uri))
      self
    end

    def url
      self.class.url_for(username)
    end

    def first_name
      full_name.split.first
    end

    def last_name
      full_name.split.drop(1).join(' ').presence
    end

    def city
      name = bio[CITY, :city].to_s.sub(CITY_TRAILING_PUNCTUATION, '').squish
      name if name.present? && name.split.size <= MAX_CITY_WORDS
    end

    def bio
      @page.at('meta[name="description"]')&.[]('content').to_s[BIO, :bio].to_s
    end

    def photo
      { io: StringIO.new(read(photo_uri)), filename: "instagram-#{username}.jpg", content_type: 'image/jpeg' }
    end

    private

    def full_name
      meta('og:title').to_s[TITLE_NAME, :name].to_s.squish
    end

    def photo_uri
      uri = URI.parse(meta('og:image').to_s)
      return uri if uri.is_a?(URI::HTTPS)

      raise Error, 'This Instagram profile has no public photo.'
    end

    def meta(property)
      @page.at("meta[property=\"#{property}\"]")&.[]('content')
    end

    def parse_profile(profile_url)
      uri = URI.parse(profile_url.to_s.strip)
      segments = path_segments(uri)
      if uri.is_a?(URI::HTTPS) && PROFILE_HOSTS.include?(uri.host.to_s.downcase) &&
         segments.one? && valid_username?(segments.first)
        return uri
      end

      raise Error, INVALID_LINK
    rescue URI::InvalidURIError
      raise Error, INVALID_LINK
    end

    def valid_username?(username)
      username.length <= USERNAME_MAX_LENGTH && username.match?(USERNAME_PATTERN)
    end

    def path_segments(uri)
      uri.path.to_s.split('/').compact_blank
    end

    def read(uri)
      uri.open('User-Agent' => USER_AGENT, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT, &:read)
    rescue *NETWORK_ERRORS => e
      raise Error, "Could not load the Instagram profile: #{e.message}"
    end
  end
end
