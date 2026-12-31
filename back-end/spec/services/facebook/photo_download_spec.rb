require 'rails_helper'

RSpec.describe Facebook::PhotoDownload do
  let(:photo_data) { Rails.root.join('spec/fixtures/avatar.jpg').binread }
  let(:photo_url) { 'https://scontent.xx.fbcdn.net/family.jpg' }
  let(:page_url) { 'https://www.facebook.com/photo/?fbid=12345' }
  let(:public_address) { '203.0.113.10' }

  def stub_addresses(host, *addresses)
    port = URI::HTTPS::DEFAULT_PORT
    resolved = addresses.map { |address| Addrinfo.tcp(address, port) }
    allow(Addrinfo).to receive(:getaddrinfo).with(host, port, nil, :STREAM).and_return(resolved)
  end

  def stub_download(url, response, body = '')
    uri = URI(url)
    http = instance_double(Net::HTTP)
    stub_addresses(uri.host, public_address)
    allow(Net::HTTP).to receive(:new).with(uri.host, uri.port, nil).and_return(http)
    expect(http).to receive(:ipaddr=).with(public_address)
    allow(http).to receive(:use_ssl=).with(true)
    allow(http).to receive(:open_timeout=)
    allow(http).to receive(:read_timeout=)
    allow(http).to receive(:start).and_yield(http)
    allow(http).to receive(:request).with(have_attributes(path: uri.request_uri)).and_yield(response)
    allow(response).to receive(:read_body).and_yield(body)
  end

  def success(content_type)
    Net::HTTPOK.new('1.1', '200', 'OK').tap { |response| response['content-type'] = content_type }
  end

  it 'downloads a direct Facebook image' do
    stub_download(photo_url, success('image/jpeg'), photo_data)

    expect(described_class.call(photo_url).read).to eq(photo_data)
  end

  it 'follows a Facebook share redirect and downloads the public photo from the page metadata' do
    share_url = 'https://facebook.com/share/p/abc/'
    redirect = Net::HTTPFound.new('1.1', '302', 'Found')
    redirect['location'] = page_url
    stub_download(share_url, redirect)
    stub_download(page_url, success('text/html; charset=UTF-8'), <<~HTML)
      <meta property="og:image" content="https://static.xx.fbcdn.net/facebook-logo.png">
      <meta property="og:image:secure_url" content="#{photo_url}">
    HTML
    stub_download(photo_url, success('image/jpeg'), photo_data)

    expect(described_class.call(share_url).read).to eq(photo_data)
  end

  it 'rejects an unrelated destination before resolving a redirect' do
    redirect = Net::HTTPFound.new('1.1', '302', 'Found')
    redirect['location'] = 'https://facebook.com.example.test/photo'
    stub_download(page_url, redirect)
    expect(Addrinfo).not_to receive(:getaddrinfo).with('facebook.com.example.test', any_args)

    expect { described_class.call(page_url) }.to raise_error(described_class::Error, /Enter a Facebook photo link/)
  end

  it 'rejects a Facebook hostname resolving to a loopback address' do
    stub_addresses(URI(photo_url).host, '::ffff:127.0.0.1')
    expect(Net::HTTP).not_to receive(:new)

    expect { described_class.call(photo_url) }.to raise_error(described_class::Error, /Could not load/)
  end

  it 'limits the streamed response even without a content-length header' do
    stub_const('Facebook::PhotoDownload::MAX_BYTES', photo_data.bytesize.pred)
    stub_download(photo_url, success('image/jpeg'), photo_data)

    expect { described_class.call(photo_url) }.to raise_error(described_class::Error, /too large/)
  end
end
