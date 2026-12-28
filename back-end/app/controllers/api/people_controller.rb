# frozen_string_literal: true

module Api
  class PeopleController < BaseController
    PERSON_FIELDS = [
      :first_name, :last_name, :third_name, :maiden_name, :gender, :birth_date, :birth_place, :end_date, :deceased,
      :adopted, :city, :phone, :telegram_url, :avatar, :baptism_date, :baptism_place,
      { instagram_urls: [], facebook_urls: [], odnoklassniki_urls: [], godparents: %i[person_id name] }
    ].freeze
    SEARCH_LIMIT = 10
    UUID_FORMAT = /\A[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\z/i

    skip_before_action :verify_authenticity_token
    before_action :find_person, except: %i[index create]

    # With q, a name search for pickers: every word must match a first, last or maiden name.
    # Without it, everyone, deleted people included (flagged), so a client can pick a tree or restore someone.
    def index
      searching = params.key?(:q)
      people = searching ? search(Person.all, params[:q]).with_relatives : Person.order(:last_name, :first_name, :id)
      people = people.includes(:father, :mother, :godparent_links, avatar_attachment: :blob)
      render json: people.map { |person| searching ? person.decorate.search_attributes : person.decorate.attributes }
    end

    def show
      render json: @person.decorate.attributes.merge(couples: @person.decorate.couple_summaries)
    end

    # A child is created by naming its parents explicitly; nothing picks a spouse for it.
    # The tree shows people through couples, so each new person gets one.
    def create
      name_token_params = params.require(:person).permit(:name_tokens, :share_name_tokens)
      uuid = client_uuid
      person = (Person.find_by(uuid:) if uuid) ||
               Person::Create.call(person_params.merge(name_token_params).merge(uuid ? { uuid: } : {}))
      render json: person.decorate.attributes
    end

    def update
      attributes = person_params
      godparents = attributes.delete(:godparents) if godparents_given?
      Person.transaction do
        @person.update!(attributes)
        @person.replace_godparents!(godparents) if godparents_given?
      end
      render json: @person.decorate.attributes
    end

    # Soft delete: couples, children and parents stay linked, so #restore brings everything back.
    def destroy
      @person.update!(deleted_at: Time.current)
      head :no_content
    end

    def hard_delete
      Person::HardDelete.call(@person)
      head :no_content
    end

    def restore
      @person.update!(deleted_at: nil)
      render json: @person.decorate.attributes
    end

    def tree
      render json: @person.decorate.tree
    end

    def descendants
      query = params[:q].to_s.strip
      descendants = @person.descendants
      people = if UUID_FORMAT.match?(query)
                 descendants.not_deleted.where(uuid: query.downcase)
               else
                 search(descendants, query)
               end
      people = people.includes(:father, :mother, avatar_attachment: :blob)
      render json: people.map { |person| person.decorate.attributes }
    end

    private

    def search(people, query)
      people.not_deleted.name_search(query.to_s, prefix: true)
            .order(:first_name, :last_name).limit(SEARCH_LIMIT)
    end

    def client_uuid
      uuid = params.dig(:person, :id).to_s.downcase
      uuid if UUID_FORMAT.match?(uuid)
    end

    def find_person
      @person = Person.find_by!(uuid: params[:id])
    end

    # father_id/mother_id arrive as public ids; blank clears a parent.
    def godparents_given?
      params[:person]&.key?(:godparents)
    end

    def person_params
      attributes = params.require(:person).permit(*PERSON_FIELDS, :father_id, :mother_id, :created_by_id, :edited_by_id)
      %i[father_id mother_id].each do |key|
        next unless attributes.key?(key)

        attributes[key] = (Person.find_by!(uuid: attributes[key]).id if attributes[key].present?)
      end
      attributes
    end
  end
end
