# frozen_string_literal: true

module Api
  module Couples
    class RelativesController < Api::BaseController
      skip_before_action :verify_authenticity_token, only: :create

      rescue_from Couple::RelativeCreator::InvalidRelationship, Couple::RelativeCreator::OccupiedRole do |error|
        render json: { error: error.message }, status: :unprocessable_entity
      end

      def create
        params[:existing_family_id].present? ? link_existing_parent : create_relative
      end

      private

      def existing_relative_uuid
        case params[:relationship]
        when *Couple::RelativeCreator::ANCESTOR_RELATIONSHIPS then params[:existing_ancestor_id]
        when *Couple::RelativeCreator::GRANDCHILD_RELATIONSHIPS then params[:existing_grandchild_id]
        end
      end

      def create_relative
        relative_uuid = existing_relative_uuid
        creator = Couple::RelativeCreator.new(
          Couple.find_by!(uuid: params[:couple_id]),
          person_role: params[:person_role],
          relationship: params[:relationship],
          attributes: relative_uuid.present? ? {} : person_params,
          relative_uuid:
        )
        relative = creator.create!
        render json: { relative_id: relative.uuid }
      end

      # The family's people become the person's parents; Person rejects a cycle.
      def link_existing_parent
        couple = Couple.find_by!(uuid: params[:couple_id])
        parent = Couple.find_by!(uuid: params[:existing_family_id])
        role_person(couple).update!(father_id: parent.man_id, mother_id: parent.woman_id)
        render json: { relative_id: parent.uuid }
      end

      def role_person(couple)
        role = params[:person_role].to_s
        person = couple.public_send(role) if Couple::PERSON_ROLES.include?(role)
        person || raise(Couple::RelativeCreator::InvalidRelationship, 'Invalid person role.')
      end

      def person_params
        params.require(:person).permit(:first_name, :last_name, :maiden_name, :birth_date, :end_date, :adopted,
                                       :baptism_date, :baptism_place, godparents: %i[person_id name])
      end
    end
  end
end
