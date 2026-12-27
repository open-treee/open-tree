# frozen_string_literal: true

module Api
  module People
    # A person's nested resources (/api/people/:person_id/...), deleted people included, like Api::PeopleController.
    class BaseController < Api::BaseController
      skip_before_action :verify_authenticity_token
      before_action { @person = Person.find_by!(uuid: params[:person_id]) }
    end
  end
end
