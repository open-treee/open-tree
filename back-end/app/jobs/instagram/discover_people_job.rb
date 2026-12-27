module Instagram
  class DiscoverPeopleJob < ApplicationJob
    queue_as :default

    def perform
      DiscoverPeople.call
    end
  end
end
