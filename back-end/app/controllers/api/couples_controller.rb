# frozen_string_literal: true

module Api
  class CouplesController < BaseController
    PERSON_FIELDS = %i[first_name last_name maiden_name birth_date end_date].freeze
    SEARCH_LIMIT = 50

    skip_before_action :verify_authenticity_token, only: %i[create update]
    before_action :find_record, only: %i[show update]

    def index
      people = { avatar_attachment: :blob }
      families = Couple.includes(man: people, woman: people)
      families = params.key?(:q) ? search(families, params[:q]) : families.order(:id)
      render json: families.map { |couple|
        { id: couple.uuid, name: couple.display_name, people: family_people(couple) }
      }
    end

    def show
      render json: Couple::Tree.new(@record).to_h
    end

    # A new couple of new people: a child couple of a parent couple's person, or the parents of a
    # child couple's person (parent_role picks the person).
    def create
      couple = Couple.transaction do
        people = people_params.to_h { |role, attributes| [role, Person.create!(attributes.merge(gender: Couple::GENDERS[role]))] }
        couple = Couple.create!(people)
        link_relationship(people)
        couple
      end
      render json: Couple::Tree.new(couple).to_h(include_partners: false)
    end

    # Fills in a person of the couple: the same Person is updated (and restored), or a new one added.
    def update
      Couple.transaction do
        people_params.each do |role, attributes|
          person = @record.public_send(role) || Person.new(gender: Couple::GENDERS[role])
          person.update!(attributes.merge(deleted_at: nil))
          @record.update!(role => person)
        end
      end
      render json: { id: @record.uuid }
    end

    private

    def search(families, query)
      families.name_search(query.to_s, prefix: true).order(:id).limit(SEARCH_LIMIT)
    end

    def family_people(couple)
      [couple.man, couple.woman].compact.reject(&:deleted?).map do |person|
        { name: person.display_name, avatar_url: person.decorate.avatar_url,
          **person.slice(:maiden_name, :birth_date, :end_date, :deceased).symbolize_keys }
      end
    end

    def link_relationship(people)
      role = params[:parent_role].to_s == 'woman' ? 'woman' : 'man'
      if params[:relationship_type] == 'parent'
        become_parents(people, Couple.find_by!(uuid: params[:child_id]).public_send(role))
      elsif params[:parent_id].present?
        become_child(people[role])
      end
    end

    # The child is the new person on the parent_role side; without them the couple would be unrelated.
    def become_child(child)
      parent = Couple.find_by!(uuid: params[:parent_id])
      unless child
        couple = Couple.new.tap { |record| record.errors.add(:base, 'Enter a name for the child.') }
        raise ActiveRecord::RecordInvalid, couple
      end

      child.update!(father_id: parent.man_id, mother_id: parent.woman_id)
    end

    def become_parents(people, child)
      raise ActiveRecord::RecordNotFound.new(nil, 'Person') unless child

      child.errors.add(:base, 'This person already has parents.') if child.father_id || child.mother_id
      raise ActiveRecord::RecordInvalid, child if child.errors.any?

      child.update!(father: people['man'], mother: people['woman'])
    end

    # { 'man' => {...}, 'woman' => {...} }, only the roles sent with a name; first names start upper case.
    def people_params
      people = params.require(:couple).permit(man: PERSON_FIELDS, woman: PERSON_FIELDS).to_h
      people.transform_values { |person| person.merge(first_name: person[:first_name]&.upcase_first) }
    end

    def find_record
      @record = Couple.find_by!(uuid: params[:id])
    end
  end
end
