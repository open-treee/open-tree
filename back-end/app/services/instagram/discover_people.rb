module Instagram
  class DiscoverPeople < ApplicationService
    def call
      seeds = seed_usernames
      return if seeds.empty?

      @seen = Person.instagram_usernames.merge(pending_usernames)
      @name_finder = DiscoveryName.new
      Rails.logger.info("Instagram discovery is scanning #{seeds.size} linked profiles.")

      FollowGraph.open do |graph|
        seeds.each { |username| scan_connections(graph, username) }
      end
    end

    private

    def seed_usernames
      Person.with_instagram.not_deleted.pluck(:instagram_urls).flatten
            .filter_map { |url| FollowGraph.username_for(url) }.uniq
    end

    def pending_usernames
      PendingPerson.pluck(:instagram_url).filter_map { |url| Profile.username_for(url) }
    end

    def scan_connections(graph, username)
      graph.following_and_followers(Profile.url_for(username)).each do |connection|
        scan_profile(graph, connection) if @seen.add?(connection)
      end
    rescue FollowGraph::Unavailable
      Rails.logger.info('Instagram discovery skipped an unavailable connection list.')
    end

    def scan_profile(graph, username)
      profile = graph.profile(username)
      names = @name_finder.call(username:, display_name: profile.fetch(:display_name))
      return unless names

      save_candidate(username, names, profile[:photo_url])
    rescue FollowGraph::Unavailable
      Rails.logger.info('Instagram discovery skipped an unavailable profile.')
    end

    def save_candidate(username, names, photo_url)
      url = Profile.url_for(username)
      blob = upload_avatar(username, photo_url)
      candidate = PendingPerson.transaction do
        next if PendingPerson.exists?(instagram_url: url) || Person.instagram_usernames.include?(username)

        PendingPerson.create!(**names, instagram_url: url, avatar: blob)
      end
    rescue ActiveRecord::RecordNotUnique
      nil
    ensure
      blob&.purge unless candidate
    end

    def upload_avatar(username, photo_url)
      return unless NetworkPhoto.valid_url?(photo_url)

      photo = NetworkPhoto.call(photo_url)
      ActiveStorage::Blob.create_and_upload!(io: StringIO.new(photo.body),
                                             filename: "instagram-#{username}.#{photo.extension}",
                                             content_type: photo.content_type)
    rescue NetworkPhoto::Error
      Rails.logger.info('Instagram discovery could not download a profile photo.')
      nil
    end
  end
end
