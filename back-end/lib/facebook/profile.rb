# frozen_string_literal: true

require 'open-uri'

module Facebook
  module Profile
    Error = Class.new(StandardError)

    HOSTS = %w[facebook.com www.facebook.com m.facebook.com web.facebook.com].freeze
    USERNAME_MIN_LENGTH = 5
    USERNAME_MAX_LENGTH = 50
    USERNAME = /\A[a-z0-9.]{#{USERNAME_MIN_LENGTH},#{USERNAME_MAX_LENGTH}}\z/
    NUMERIC_ID = /\A\d+\z/
    OPAQUE_ID = /\A[a-z0-9_-]+\z/i
    NOT_PROFILES = %w[
      bookmarks events friends gaming groups hashtag marketplace memories messages notifications pages people
      photo photos reels saved search settings stories videos watch
    ].freeze
    USER_AGENT = 'facebookexternalhit/1.1'
    OPEN_TIMEOUT = 5
    READ_TIMEOUT = 10
    NETWORK_ERRORS = [OpenURI::HTTPError, SocketError, Timeout::Error, SystemCallError, OpenSSL::SSL::SSLError].freeze
    INVALID_LINK = 'Enter a Facebook profile link, like https://www.facebook.com/username.'
    HIDDEN_PROFILE = 'Facebook does not show this profile without signing in. Enter the name yourself.'
    PLACEHOLDER_PHOTO = '/t1.30497-1/'

    def self.id_for(link)
      parse(link)&.first
    end

    def self.url_for(link)
      parse(link)&.last
    end

    def self.load(link)
      _, url = parse(link) || raise(Error, INVALID_LINK)
      first_name, *last_names = meta(url, 'og:title').split
      raise Error, HIDDEN_PROFILE unless first_name

      { url:, first_name:, last_name: last_names.join(' ').presence }
    end

    def self.photo(link)
      profile_id, profile_url = parse(link) || raise(Error, INVALID_LINK)
      photo_url = meta(profile_url, 'og:image')
      if !photo_url.start_with?('https://') || photo_url.include?(PLACEHOLDER_PHOTO)
        raise Error, 'This Facebook profile has no public photo.'
      end

      { io: StringIO.new(read(photo_url)), filename: "facebook-#{profile_id}" }
    end

    def self.meta(url, property)
      Nokogiri::HTML(read(url)).at("meta[property=\"#{property}\"]")&.[]('content').to_s
    end

    def self.read(url)
      URI.parse(url).open('User-Agent' => USER_AGENT, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT, &:read)
    rescue *NETWORK_ERRORS, URI::InvalidURIError => e
      raise Error, "Could not load the Facebook profile: #{e.message}"
    end

    def self.parse(link)
      uri = URI.parse(link.to_s.strip)
      profile_from_path(uri) if uri.is_a?(URI::HTTP) && HOSTS.include?(uri.host.to_s.downcase)
    rescue URI::InvalidURIError
      nil
    end

    def self.profile_from_path(uri)
      first, second, third = uri.path.to_s.split('/').compact_blank
      case first
      when 'profile.php' then numeric_profile(Rack::Utils.parse_query(uri.query)['id'].to_s)
      when 'people' then people_profile(second, third.to_s)
      else username_profile(first.to_s)
      end
    end

    def self.numeric_profile(id)
      [id, "https://www.facebook.com/profile.php?id=#{id}"] if id.match?(NUMERIC_ID)
    end

    def self.people_profile(name, id)
      return numeric_profile(id) if id.match?(NUMERIC_ID)

      [id, "https://www.facebook.com/people/#{name}/#{id}"] if name && id.match?(OPAQUE_ID)
    end

    def self.username_profile(segment)
      username = segment.downcase
      return unless username.match?(USERNAME) && !username.end_with?('.php') && NOT_PROFILES.exclude?(username)

      [username, "https://www.facebook.com/#{username}"]
    end
    private_class_method :meta, :read, :parse, :profile_from_path, :numeric_profile, :people_profile,
                         :username_profile
  end
end
