# frozen_string_literal: true

module Api
  module Authors
    class PeopleController < BaseController
      include PhotoSerialization

      before_action { @author = Author.find(params[:author_id]) }
      before_action :require_free_profile, except: :new

      def new
        render json: @author.suggested_person
      end

      def create
        person = Person::Create.call(person_attributes)
        person.avatar.attach(@author.avatar.blob) if @author.avatar.attached?
        render json: author_json(@author, person), status: :created
      end

      def update
        person = Person.not_deleted.find_by!(uuid: params.require(:person)[:id])
        person.update!(link_list => [*person[link_list], @author.account.url])
        render json: author_json(@author, person)
      end

      private

      def person_attributes
        attributes = params.require(:person).permit(:first_name, :last_name, :gender)
                           .transform_values { |value| value.to_s.squish }
        gender = attributes[:gender].presence_in(Person::GENDERS)
        attributes.merge(gender:, link_list => [@author.account.url])
      end

      def link_list = :"#{@author.account.network}_urls"

      def require_free_profile
        return render_error('This author has no profile link.', :unprocessable_entity) unless @author.account

        owner = author_person(@author)
        render_error("This profile is already in the tree: #{owner.display_name}.", :conflict) if owner
      end

      def render_error(error, status) = render(json: { error: }, status:)
    end
  end
end
