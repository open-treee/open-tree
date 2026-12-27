# frozen_string_literal: true

module Api
  class FacesController < BaseController
    def index
      people = Person.all
      people = people.not_deleted unless ActiveModel::Type::Boolean.new.cast(params[:include_deleted])
      people = people.joins(:avatar_attachment)
                     .includes(:face, avatar_attachment: :blob).order(:id)
      render json: people.map { |person| { person_id: person.uuid, **person.decorate.face_attributes } }
    end
  end
end
