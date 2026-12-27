# frozen_string_literal: true

module Api
  class ChromeExtensionRelativesController < ChromeExtensionController
    SEARCH_LIMIT = 10
    SEARCH_INCLUDES = [
      :father, :mother, { avatar_attachment: :blob, couples_as_man: :woman, couples_as_woman: :man }
    ].freeze

    rescue_from Person::AssignRelative::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end

    def people
      people = Person.not_deleted.name_search(params[:q].to_s, prefix: true)
                     .includes(*SEARCH_INCLUDES)
                     .order(:first_name, :last_name).limit(SEARCH_LIMIT)
      render json: people.map { |person| search_attributes(person) }
    end

    def couples
      couples = Couple.includes(:man, :woman).name_search(params[:q].to_s, prefix: true).order(:id).limit(SEARCH_LIMIT)
      render json: couples.map { |couple| { uuid: couple.uuid, name: couple.display_name } }
    end

    def name_guess
      guess = Person::NameFromUsername.call(params[:display_name].to_s) ||
              Person::NameFromUsername.call(params[:username].to_s)
      render json: guess || {}
    end

    def create
      person = Person.not_deleted.find_by!(uuid: params[:uuid])
      relative = params.require(:relative).permit(:relationship, :uuid)
      Person::AssignRelative.call(person:, relationship: relative[:relationship], relative_uuid: relative[:uuid])
      render json: person.decorate.chrome_extension_attributes
    end

    private

    def search_attributes(person)
      decorated = person.decorate
      decorated.chrome_extension_attributes.merge(
        person.slice(:birth_date, :gender),
        avatar_url: decorated.avatar_url, father: person.father&.display_name, mother: person.mother&.display_name,
        partners: partner_names(person)
      )
    end

    def partner_names(person)
      person.couples.filter_map { |couple| couple.man_id == person.id ? couple.woman : couple.man }.map(&:display_name)
    end
  end
end
