# frozen_string_literal: true

module Api
  class InstagramNetworkController < BaseController
    include InstagramCandidateSerialization

    skip_before_action :verify_authenticity_token

    rescue_from Instagram::Profile::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end
    rescue_from Instagram::NetworkSearch::Error do |error|
      render json: { error: error.message }, status: :bad_gateway
    end
    rescue_from Instagram::NetworkPhoto::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end
    rescue_from Person::InstagramNetworkImport::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def scan
      profile_url = params.require(:url)
      candidates = Instagram::NetworkSearch.call(profile_url)
      project = Instagram::CandidateProject::Create.call(current_admin_user, profile_url, candidates)
      response = {
        project: project_json(project),
        face_distance_limit: Person::InstagramNetworkImport::FACE_DISTANCE_LIMIT
      }
      render json: response, status: :created
    end

    def photo
      photo = Instagram::NetworkPhoto.call(params.require(:url))
      send_data photo.body, type: photo.content_type, disposition: :inline
    end

    def import
      render json: Person::InstagramNetworkImport.call(import_people, save_avatars: save_avatars?)
    end

    private

    def import_people
      people = params.require(:people)
      people = people.values if people.is_a?(ActionController::Parameters)
      unless people.is_a?(Array) && people.all?(ActionController::Parameters)
        raise Person::InstagramNetworkImport::Error, 'Instagram profiles must be a list.'
      end

      people.map do |person|
        person.permit(:username, :first_name, :last_name, :avatar, face_descriptor: []).to_h
      end
    end

    def save_avatars?
      ActiveModel::Type::Boolean.new.cast(params[:save_avatars])
    end
  end
end
