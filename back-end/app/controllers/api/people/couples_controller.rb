# frozen_string_literal: true

module Api
  module People
    # Couples seen from one person: pair them with a new or an existing partner, then edit the
    # relationship dates and where it sits among this person's own relationships.
    class CouplesController < BaseController
      def create
        couple = Couple.transaction do
          pair(params[:partner_id].present? ? Person.find_by!(uuid: params[:partner_id]) : new_partner)
        end
        render json: couple_json(couple)
      end

      def update
        couple = @person.couples.find { |record| record.uuid == params[:id] }
        raise ActiveRecord::RecordNotFound.new(nil, 'Couple') unless couple

        couple.update!(couple_params(couple.man_id == @person.id ? 'man' : 'woman'))
        render json: couple_json(couple)
      end

      private

      def pair(partner)
        man, woman = roles(@person, partner)
        Couple.pair!(@person, partner, couple_params(man == @person ? 'man' : 'woman').merge(man:, woman:))
      end

      def new_partner
        Person::Create.call(params.require(:partner).permit(*Api::PeopleController::PERSON_FIELDS))
      end

      # ponytail: the woman slot goes to whoever is female; with no woman, the person keeps the man slot.
      def roles(person, partner)
        person.gender == 'female' && partner.gender != 'female' ? [partner, person] : [person, partner]
      end

      # position is where this relationship sits among @person's own ones; the partner's order is theirs.
      def couple_params(role)
        attributes = params.fetch(:couple, {}).permit(:start_date, :end_date, :position)
        position = attributes.delete(:position)
        attributes[:"#{role}_position"] = position if position
        attributes
      end

      def couple_json(couple)
        { id: couple.uuid, man_id: couple.man&.uuid, woman_id: couple.woman&.uuid,
          start_date: couple.start_date, end_date: couple.end_date,
          position: couple.position_for(@person) }
      end
    end
  end
end
