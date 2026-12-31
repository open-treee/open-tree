require 'ipaddr'
require 'net/http'
require 'socket'
require 'stringio'
require 'timeout'

module Facebook
  class PhotoDownload < ApplicationService
    Error = Class.new(StandardError)

    HTTPS_PORT = 443
    MAX_REQUESTS = 4
    MAX_BYTES = 10.megabytes
    OPEN_TIMEOUT_SECONDS = 5
    READ_TIMEOUT_SECONDS = 10
    TOTAL_TIMEOUT_SECONDS = 25
    CDN_HOST = /\A(?:[a-z0-9-]+\.)+fbcdn\.net\z/
    PHOTO_HOST = /\Ascontent(?:[.-][a-z0-9-]+)+\.fbcdn\.net\z/
    BLOCKED_RANGES = %w[0.0.0.0/8 100.64.0.0/10 198.18.0.0/15 224.0.0.0/3 ::/128 ff00::/8]
                     .map { |range| IPAddr.new(range) }.freeze
    INVALID_URL = 'Enter a Facebook photo link or a direct address for the Facebook image.'
    UNAVAILABLE = 'Could not load this Facebook photo. Try copying the address of the image itself.'

    Resource = Data.define(:uri, :content_type, :body, :location)

    def self.cdn_photo_url?(url)
      uri = URI.parse(url.to_s.strip)
      uri.is_a?(URI::HTTPS) && uri.port == HTTPS_PORT && uri.userinfo.nil? && PHOTO_HOST.match?(uri.host.to_s.downcase)
    rescue URI::InvalidURIError
      false
    end

    def initialize(url)
      @uri = URI.parse(url.to_s.strip)
    rescue URI::InvalidURIError
      raise Error, INVALID_URL
    end

    def call
      image = Timeout.timeout(TOTAL_TIMEOUT_SECONDS) { fetch_image }
      StringIO.new(image.body)
    rescue Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError,
           Net::HTTPBadResponse, URI::InvalidURIError
      raise Error, UNAVAILABLE
    end

    private

    def fetch_image
      if Profile::HOSTS.include?(@uri.host.to_s.downcase) && @uri.path.chomp('/') == AlbumImport::ALBUM_PATH
        raise Error, 'Use Add album to import a Facebook album.'
      end

      resource = fetch(@uri)
      return resource if image?(resource)

      if resource.content_type == 'text/html' && Profile::HOSTS.include?(resource.uri.host.downcase)
        image_url = page_image_url(resource.body)
        resource = fetch(image_url) if image_url
        return resource if image?(resource)
      end

      raise Error, UNAVAILABLE
    end

    def image?(resource)
      ImageUpload::CONTENT_TYPES.include?(resource.content_type) || resource.content_type == 'application/octet-stream'
    end

    def page_image_url(body)
      Nokogiri::HTML(body).css('meta[property="og:image"], meta[property="og:image:secure_url"]').each do |tag|
        url = URI.parse(tag['content'].to_s.strip)
        return url if valid_url?(url) && PHOTO_HOST.match?(url.host.downcase)
      rescue URI::InvalidURIError
        next
      end
      nil
    end

    def fetch(uri)
      MAX_REQUESTS.times do
        raise Error, INVALID_URL unless valid_url?(uri)

        resource = download(uri)
        return resource unless resource.location

        uri = URI.join(uri.to_s, resource.location)
      end
      raise Error, UNAVAILABLE
    end

    def valid_url?(uri)
      return false unless uri.is_a?(URI::HTTPS) && uri.port == HTTPS_PORT && uri.userinfo.nil?

      host = uri.host.to_s.downcase
      Profile::HOSTS.include?(host) || CDN_HOST.match?(host)
    end

    def public_address?(value)
      address = IPAddr.new(value).native
      !address.private? && !address.loopback? && !address.link_local? &&
        BLOCKED_RANGES.none? { |range| range.include?(address) }
    end

    def addresses_of(uri) = Addrinfo.getaddrinfo(uri.host, uri.port, nil, :STREAM).map(&:ip_address)

    def download(uri)
      addresses = addresses_of(uri)
      raise Error, UNAVAILABLE if addresses.empty? || !addresses.all? { |address| public_address?(address) }

      http = Net::HTTP.new(uri.host, uri.port, nil)
      http.ipaddr = addresses.first
      http.use_ssl = true
      http.open_timeout = OPEN_TIMEOUT_SECONDS
      http.read_timeout = READ_TIMEOUT_SECONDS
      request = Net::HTTP::Get.new(uri.request_uri, 'User-Agent' => 'Open Tree photo importer')

      http.start do |connection|
        connection.request(request) do |response|
          if response.is_a?(Net::HTTPRedirection) && response['location'].present?
            return Resource.new(uri:, content_type: nil, body: nil, location: response['location'])
          end
          raise Error, UNAVAILABLE unless response.is_a?(Net::HTTPOK)

          content_type = response['content-type'].to_s.split(';').first.to_s.strip.downcase
          return Resource.new(uri:, content_type:, body: read_body(response), location: nil)
        end
      end
    end

    def read_body(response)
      too_large = 'This Facebook photo is too large to import.'
      raise Error, too_large if response['content-length'].to_i > MAX_BYTES

      body = ''.b
      response.read_body do |chunk|
        raise Error, too_large if body.bytesize + chunk.bytesize > MAX_BYTES

        body << chunk
      end
      body
    end
  end
end
