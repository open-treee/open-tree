# frozen_string_literal: true

module Api
  class SnapshotsController < BaseController
    def show
      render json: Snapshot.new
    end
  end
end
