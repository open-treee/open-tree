# frozen_string_literal: true

require 'open-uri'

module Odnoklassniki
  class Profile
    Error = Class.new(StandardError)

    HOSTS = %w[ok.ru www.ok.ru m.ok.ru odnoklassniki.ru www.odnoklassniki.ru m.odnoklassniki.ru].freeze
    PROFILE_SEGMENT = 'profile'
    NUMERIC_ID = /\A\d+\z/
    USERNAME = /\A[a-z0-9][a-z0-9._-]*\z/
    NOT_PROFILES = %w[
      about app apps discussions dk events feed friends game games gifts group groups guests help live mall marks
      messages music photo photos promo search settings shop topic video
    ].freeze
    USER_AGENT = 'facebookexternalhit/1.1'
    OPEN_TIMEOUT = 5
    READ_TIMEOUT = 10
    UNREACHABLE_ERRORS = [SocketError, Timeout::Error, SystemCallError, OpenSSL::SSL::SSLError].freeze
    INVALID_LINK = 'Enter an Odnoklassniki profile link, like https://ok.ru/profile/123456789.'
    UNREACHABLE = 'Odnoklassniki does not answer. Check that ok.ru opens on the computer where Open Tree runs.'
    NO_PHOTO = 'This Odnoklassniki profile has no public photo.'
    PLACEHOLDER_PHOTO = '/res/'
    TITLE_SUFFIX = /\s*\|.*\z/m
    SITE_NAME = /\A(?:ok(?:\.ru)?|ок|одноклассники)\z/i

    def self.load(link) = new(link).load

    def self.id_for(link)
      uri = URI.parse(link.to_s.strip)
      return unless uri.is_a?(URI::HTTP) && HOSTS.include?(uri.host.to_s.downcase)

      first, second = uri.path.to_s.downcase.split('/').compact_blank
      return second if first == PROFILE_SEGMENT && second.to_s.match?(NUMERIC_ID)

      first if first.to_s.match?(USERNAME) && [PROFILE_SEGMENT, *NOT_PROFILES].exclude?(first)
    rescue URI::InvalidURIError
      nil
    end

    def initialize(link)
      @id = self.class.id_for(link) || raise(Error, INVALID_LINK)
    end

    def load
      @page = Nokogiri::HTML(read(url))
      self
    end

    def url
      @id.match?(NUMERIC_ID) ? "https://ok.ru/#{PROFILE_SEGMENT}/#{@id}" : "https://ok.ru/#{@id}"
    end

    def first_name
      full_name.split.first
    end

    def last_name
      full_name.split.drop(1).join(' ').presence
    end

    def photo
      photo_url = meta('og:image').to_s
      raise Error, NO_PHOTO if !photo_url.start_with?('https://') || photo_url.include?(PLACEHOLDER_PHOTO)

      { io: StringIO.new(read(photo_url)), filename: "odnoklassniki-#{@id}" }
    end

    private

    def full_name
      name = (meta('og:title').presence || @page.title).to_s.sub(TITLE_SUFFIX, '').squish
      name.match?(SITE_NAME) ? '' : name
    end

    def meta(property)
      @page.at("meta[property=\"#{property}\"]")&.[]('content')
    end

    def read(url)
      URI.parse(url).open('User-Agent' => USER_AGENT, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT, &:read)
    rescue *UNREACHABLE_ERRORS
      raise Error, UNREACHABLE
    rescue OpenURI::HTTPError, URI::InvalidURIError => e
      raise Error, "Could not load the Odnoklassniki profile: #{e.message}"
    end
  end
end
