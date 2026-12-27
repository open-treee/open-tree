require 'ferrum'

module Instagram
  class FollowGraph
    Error = Class.new(StandardError)
    Unavailable = Class.new(Error)

    PROFILE_DIRECTORY_ENV = 'INSTAGRAM_DISCOVERY_CHROME_PROFILE'.freeze
    PROFILE_IN_USE = 'Chrome is already running with the Instagram profile. Quit the Chrome window opened with it, ' \
                     'or wait for the running scan to finish, then start discovery again.'.freeze
    RESERVED_PATHS = %w[about accounts api challenge checkpoint developer direct
                        explore legal p reels stories tv].freeze
    DIRECTIONS = {
      'followers' => %w[followers follower подписчики подписчик подписчика подписчиков
                        підписники підписник підписника підписників],
      'following' => %w[following подписки підписки відстежуються]
    }.freeze
    AUTH_URL = %r{\Ahttps://(?:www\.)?instagram\.com/(?:accounts/(?:login|suspended|disabled)|challenge|checkpoint)(?:[/?]|\z)}i
    TITLE_NAME = /\A(?<name>.*?)\s*\(@(?<username>[^)]+)\)/
    ZERO_COUNT = /\A0(?:\s|\z)/
    PAGE_WAIT = 10
    SCROLL_WAIT = 3
    POLL_INTERVAL = 0.2
    AUTH_STATUSES = [401, 403, 429].freeze
    PROFILE_NOT_FOUND = 404

    PROFILE_DETAILS = <<~JS.freeze
      (() => {
        const header = document.querySelector('main header');
        if (!header) return null;
        const avatar = header.querySelector('img');

        return {
          titles: [document.querySelector('meta[property="og:title"]')?.content, document.title],
          photos: [avatar?.currentSrc || avatar?.src, document.querySelector('meta[property="og:image"]')?.content]
        };
      })()
    JS

    LIST_STATE = <<~'JS'.freeze
      ((path, headings, advance) => {
        const currentPath = location.pathname.replace(/\/$/, '').toLowerCase();
        const dialogs = [...document.querySelectorAll('[role="dialog"]')].filter(element => element.getClientRects().length);
        const labelledDialog = dialogs.find(element => {
          const heading = element.querySelector('h1, h2, h3, [role="heading"]');
          return headings.includes(heading?.textContent.trim().toLowerCase());
        });
        const dialog = labelledDialog || (currentPath === path && dialogs.at(-1));
        const root = dialog || (currentPath === path && document.querySelector('main'));
        if (!root) return null;

        const links = [...root.querySelectorAll('a[href]')].filter(link => {
          const username = link.pathname.replace(/^\//, '').replace(/\/$/, '').toLowerCase();
          return link.getClientRects().length && link.innerText.trim().replace(/^@/, '').toLowerCase() === username;
        });
        let scroller = links.at(-1)?.parentElement;
        while (scroller && !(scroller.scrollHeight > scroller.clientHeight && /auto|scroll/.test(getComputedStyle(scroller).overflowY))) {
          scroller = scroller.parentElement;
        }
        if (!scroller && !dialog) scroller = document.scrollingElement;
        if (advance && scroller) scroller.scrollTop += scroller.clientHeight;

        return {
          links: links.map(link => link.href),
          at_end: !scroller || Math.ceil(scroller.scrollTop + scroller.clientHeight) >= scroller.scrollHeight,
          busy: root.matches('[aria-busy="true"]') || Boolean(root.querySelector('[role="progressbar"], [aria-busy="true"]'))
        };
      })(...arguments)
    JS

    def self.open
      directory = profile_directory!
      File.open(directory) do |lock|
        unless lock.flock(File::LOCK_EX | File::LOCK_NB)
          raise Error, 'An Instagram scan is already using the configured Chrome profile.'
        end

        open_chrome(directory) { |page| yield new(page) }
      end
    end

    def self.profile_directory!
      directory = ENV.fetch(PROFILE_DIRECTORY_ENV, nil)
      unless directory.present? && File.directory?(directory)
        raise Error, "Set #{PROFILE_DIRECTORY_ENV} to a dedicated Chrome user data directory signed into Instagram."
      end
      if File.file?(File.join(directory, 'Preferences'))
        raise Error, "Set #{PROFILE_DIRECTORY_ENV} to the directory passed to --user-data-dir. " \
                     'The configured path is an individual Chrome profile.'
      end
      raise Error, PROFILE_IN_USE if chrome_running?(directory)

      File.expand_path(directory)
    end

    def self.chrome_running?(directory)
      pid = File.readlink(File.join(directory, 'SingletonLock'))[/-(\d+)\z/, 1]
      return false unless pid

      Process.kill(0, Integer(pid))
      true
    rescue Errno::ENOENT, Errno::EINVAL, Errno::ESRCH
      false
    rescue Errno::EPERM
      true
    end
    private_class_method :chrome_running?

    def self.open_chrome(directory)
      browser = Ferrum::Browser.new(
        timeout: PAGE_WAIT,
        ignore_default_browser_options: true,
        browser_options: { 'headless' => nil, 'no-first-run' => nil, 'user-data-dir' => directory }
      )
      yield browser.create_page
    rescue Ferrum::ProcessTimeoutError
      raise Error, 'Chrome timed out starting. If the profile is open, quit that Chrome instance and retry.'
    rescue Ferrum::Error => e
      raise Error, "The Instagram browser could not complete the scan (#{e.class.name})."
    ensure
      browser&.quit
    end
    private_class_method :open_chrome

    def self.username_for(url)
      username = Profile.username_for(url)
      username unless RESERVED_PATHS.include?(username)
    end

    def initialize(page)
      @page = page
    end

    def following_and_followers(profile_url)
      username = self.class.username_for(profile_url)
      raise Unavailable, 'This is not an Instagram profile URL.' unless username

      lists = DIRECTIONS.filter_map do |direction, headings|
        visit_profile(username)
        follow_list(username, direction, headings)
      rescue Unavailable
        nil
      end
      raise Unavailable, 'Instagram did not make the follow lists available.' if lists.empty?

      lists.flatten.uniq - [username]
    end

    def profile(username)
      canonical = self.class.username_for(Profile.url_for(username))
      raise Unavailable, 'This is not an Instagram username.' unless canonical && canonical == username

      visit_profile(username)
      details = wait_for { @page.evaluate(PROFILE_DETAILS) }
      raise Unavailable, 'Instagram did not show this profile.' unless details

      photo_url = details.fetch('photos').find { |url| NetworkPhoto.valid_url?(url) }
      { display_name: display_name(details.fetch('titles'), username), photo_url: }
    end

    private

    def display_name(titles, username)
      titles.each do |title|
        match = title.to_s.match(TITLE_NAME)
        next unless match && match[:username].casecmp?(username)

        name = match[:name].squish
        return name if name.present? && !name.casecmp?(username)
      end
      nil
    end

    def visit_profile(username)
      @page.network.clear(:traffic)
      @page.go_to(Profile.url_for(username))
      ensure_access
      return if self.class.username_for(@page.current_url) == username

      raise Unavailable, 'Instagram did not show this profile.'
    end

    def follow_list(username, direction, headings)
      path = "/#{username}/#{direction}"
      control = wait_for { follow_control(path, headings) }
      raise Unavailable, 'Instagram did not show this follow list.' unless control
      return [] if control.text.strip.match?(ZERO_COUNT)

      control.click
      state = wait_for { snapshot(path, headings) }
      raise Unavailable, 'Instagram did not open this follow list.' unless state

      collect_usernames(path, headings, state)
    end

    def follow_control(path, headings)
      @page.at_css("main a[href$='#{path}/'], main a[href$='#{path}']") ||
        @page.css('main header a, main header button, main header [role="button"]').find do |element|
          label = element.text.squish.downcase
          label.match?(/\A[[:digit:]]/) && headings.any? { |heading| label.end_with?(" #{heading}") }
        end
    end

    def collect_usernames(path, headings, state)
      usernames = Set.new
      while state
        usernames.merge(state.fetch('links').filter_map { |link| self.class.username_for(link) })
        state = next_page(path, headings, state)
      end
      raise Unavailable, 'Instagram did not show any accounts in this follow list.' if usernames.empty?

      usernames.to_a
    end

    def next_page(path, headings, previous)
      state = snapshot(path, headings, advance: true)
      raise Unavailable, 'Instagram closed the follow list.' unless state
      return state unless list_ended?(state, previous)

      updated = wait_for(SCROLL_WAIT) do
        state = snapshot(path, headings)
        raise Unavailable, 'Instagram closed the follow list.' unless state

        state unless list_ended?(state, previous)
      end
      raise Unavailable, 'Instagram did not finish loading the follow list.' if !updated && state.fetch('busy')

      updated
    end

    def list_ended?(state, previous)
      state.fetch('at_end') && state.fetch('links') == previous.fetch('links')
    end

    def snapshot(path, headings, advance: false)
      @page.evaluate(LIST_STATE, path, headings, advance)
    end

    def ensure_access
      if @page.current_url.to_s.match?(AUTH_URL) || AUTH_STATUSES.include?(@page.network.status)
        raise Error, 'Instagram stopped the browser session. Check access in the configured Chrome profile.'
      end
      raise Unavailable, 'Instagram did not show this profile.' if @page.network.status == PROFILE_NOT_FOUND
    end

    def wait_for(seconds = PAGE_WAIT)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds
      loop do
        ensure_access
        result = yield
        return result if result
        return if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline

        sleep(POLL_INTERVAL)
      end
    end
  end
end
