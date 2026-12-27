require 'ipaddr'
require 'net/http'
require 'openssl'
require 'resolv'
require 'uri'

module Instagram
  class NetworkPhoto < ApplicationService
    Error = Class.new(StandardError)

    CDN_HOST_SUFFIX = '.cdninstagram.com'
    META_CDN_HOST = /\Ainstagram\.[a-z0-9-]+\.fna\.fbcdn\.net\z/
    ALLOWED_CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
    PHOTO_EXTENSIONS = { 'image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp' }.freeze
    OPEN_TIMEOUT_SECONDS = 10
    READ_TIMEOUT_SECONDS = 20
    MAX_PHOTO_BYTES = 5_242_880
    HTTP_OK = 200
    HTTPS_PORT = 443
    UNSPECIFIED_IP_VALUE = 0
    IPV4_MULTICAST_RANGE = IPAddr.new('224.0.0.0/4')
    IPV6_MULTICAST_RANGE = IPAddr.new('ff00::/8')
    USER_AGENT = 'Open Tree Instagram photo proxy'

    Result = Data.define(:body, :content_type, :extension)

    def self.valid_url?(url)
      uri = URI.parse(url.to_s)
      return false unless uri.is_a?(URI::HTTPS) && uri.port == HTTPS_PORT && uri.userinfo.nil?

      host = uri.host.to_s.downcase
      host.end_with?(CDN_HOST_SUFFIX) || META_CDN_HOST.match?(host)
    rescue URI::InvalidURIError
      false
    end

    def initialize(url)
      super()
      @uri = URI.parse(url.to_s)
      raise Error, 'Instagram profile photo URL is invalid.' unless self.class.valid_url?(@uri)
    rescue URI::InvalidURIError
      raise Error, 'Instagram profile photo URL is invalid.'
    end

    def call
      addresses = Resolv.getaddresses(uri.host)
      raise Error, 'Instagram profile photo is unavailable.' if addresses.empty? || addresses.any? { |ip| blocked_ip?(ip) }

      response, body = http_request(addresses.first)
      content_type = response['content-type'].to_s.split(';').first
      raise Error, 'Instagram profile photo is not an image.' unless ALLOWED_CONTENT_TYPES.include?(content_type)

      Result.new(body, content_type, PHOTO_EXTENSIONS.fetch(content_type))
    rescue Resolv::ResolvError, Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError, OpenSSL::SSL::SSLError
      raise Error, 'Instagram profile photo is unavailable.'
    end

    private

    attr_reader :uri

    def blocked_ip?(value)
      address = IPAddr.new(value)
      address.private? || address.loopback? || address.link_local? ||
        address.to_i == UNSPECIFIED_IP_VALUE || multicast_address?(address)
    end

    def multicast_address?(address)
      range = address.ipv4? ? IPV4_MULTICAST_RANGE : IPV6_MULTICAST_RANGE
      range.include?(address)
    end

    def http_request(address)
      http = Net::HTTP.new(uri.host, uri.port)
      http.ipaddr = address
      http.use_ssl = true
      http.open_timeout = OPEN_TIMEOUT_SECONDS
      http.read_timeout = READ_TIMEOUT_SECONDS
      request = Net::HTTP::Get.new(uri.request_uri)
      request['User-Agent'] = USER_AGENT

      body = String.new(encoding: Encoding::BINARY)
      response = http.start do |connection|
        connection.request(request) do |response|
          raise Error, 'Instagram profile photo is unavailable.' unless response.code.to_i == HTTP_OK
          content_type = response['content-type'].to_s.split(';').first
          raise Error, 'Instagram profile photo is not an image.' unless ALLOWED_CONTENT_TYPES.include?(content_type)
          raise Error, 'Instagram profile photo is too large.' if response['content-length'].to_i > MAX_PHOTO_BYTES

          response.read_body do |chunk|
            body << chunk
            raise Error, 'Instagram profile photo is too large.' if body.bytesize > MAX_PHOTO_BYTES
          end
        end
      end
      [response, body]
    end
  end
end
