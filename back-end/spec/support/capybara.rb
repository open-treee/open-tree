# frozen_string_literal: true

require 'capybara/rspec'
require 'capybara-screenshot/rspec'
require 'capybara/cuprite'
require 'capybara/active_admin/rspec'

chrome_log = ENV['CHROME_LOG_FILE'] ? File.open(ENV['CHROME_LOG_FILE'], 'w') : nil
build_cuprite_driver = lambda do |app, headless:|
  Capybara::Cuprite::Driver.new(
    app,
    headless: headless,
    # Ferrum passes --no-startup-window unless incognito is explicitly false,
    # which keeps the headful window invisible.
    incognito: headless,
    logger: chrome_log,
    js_errors: true,
    inspector: ENV.fetch('CUPRITE_INSPECTOR', nil),
    window_size: [1920, 1200],
    process_timeout: 10,
    timeout: 20,
    url_allowlist: %w[http://127.0.0.1:* http://localhost:* http://lvh.me:*],
    browser_options: {
      'no-sandbox' => nil,
      'disable-setuid-sandbox' => nil
    }.merge(headless ? { 'disable-gpu' => nil } : { 'start-maximized' => nil })
  )
end

Capybara.register_driver :cuprite_headless do |app|
  build_cuprite_driver.call(app, headless: true)
end

Capybara.register_driver :cuprite do |app|
  build_cuprite_driver.call(app, headless: false)
end

Capybara::Screenshot.register_driver(:cuprite_headless) do |driver, path|
  driver.render(path, full: true)
end

Capybara::Screenshot.register_driver(:cuprite) do |driver, path|
  driver.render(path, full: true)
end

Capybara.add_selector(:parent_by_label) do
  xpath do |label, exact: true|
    if exact
      XPath.descendant[
        XPath.attr(:id) == XPath.anywhere(:label)[XPath.string.n.is(label)].attr(:for)
      ].parent
    else
      XPath.descendant[
        XPath.attr(:id) == XPath.anywhere(:label)[XPath.string.n.contains(label)].attr(:for)
      ].parent
    end
  end
end

Capybara.raise_server_errors = true
Capybara::Screenshot.prune_strategy = :keep_last_run
Capybara.server = :webrick
Capybara.server_host = '127.0.0.1'
Capybara.server_port = 9887 + ENV['TEST_ENV_NUMBER'].to_i if ENV['TEST_ENV_NUMBER']
Capybara.default_driver = :rack_test
Capybara.javascript_driver = ENV['JS_DRIVER'].presence&.to_sym || :cuprite_headless
Capybara.default_max_wait_time = 5

module SystemResponseHelpers
  def expect_no_server_errors
    page.driver.wait_for_network_idle if page.driver.respond_to?(:wait_for_network_idle)

    errors = server_errors
    expect(errors).to be_empty, "Server errors detected:\n#{errors.join("\n")}"
  end

  def server_errors
    return network_errors if page.driver.respond_to?(:network_traffic)
    return ["#{page.status_code} #{page.current_url}"] if page.status_code && page.status_code >= 500

    []
  end

  def network_errors
    page.driver.network_traffic.filter_map do |exchange|
      response = exchange.response
      "#{response.status.to_i} #{exchange.request&.url}" if response && response.status.to_i >= 500
    end
  end
end

RSpec.configure do |config|
  config.include SystemResponseHelpers, type: :system

  config.after(:each, type: :system) do
    expect_no_server_errors
  end

  config.before(:each, type: :system) do |example|
    # Use :cuprite by default for JS tests (non-headless for debugging)
    # Set JS_DRIVER=cuprite_headless env var to use headless in CI
    driver = example.metadata[:js] ? Capybara.javascript_driver : :rack_test
    driven_by(driver)
  end
end
