# frozen_string_literal: true

require 'fileutils'

namespace :android do
  desc 'Put every person, couple and avatar into the Android app, so a fresh install opens the tree offline'
  task seed: :environment do
    app = Rails.root.join('../../android/app')
    abort "The Android app is not at #{app.cleanpath}. Clone it next to this project." unless app.directory?

    seed = app.join('src/main/assets/seed')
    avatars = seed.join('avatars')
    FileUtils.rm_rf(seed)
    FileUtils.mkdir_p(avatars)
    snapshot = Snapshot.new
    File.write(seed.join('snapshot.json'), snapshot.to_json)
    blobs = snapshot.people.filter_map { |person| person.avatar.blob if person.avatar.attached? }.uniq(&:checksum)
    blobs.each { |blob| File.binwrite(avatars.join(blob.checksum.tr('+/', '-_').delete('=')), blob.download) }
    puts "#{snapshot.people.size} people, #{blobs.size} avatars in #{seed}"
  end
end
