module Api
  module People
    class GrandchildrenController < Api::BaseController
      before_action :find_link

      rescue_from ActiveRecord::RecordNotFound do
        render json: { error: 'This link is no longer pending. Reload the tree.' }, status: :not_found
      end

      def show
        no_store
        parents = @link.parent_choices.map do |parent|
          { id: parent.uuid, name: parent.display_name, avatar_url: parent.decorate.avatar_url,
            role: GrandparentLink::PARENT_ROLES.fetch(parent.gender), birth_date: parent.birth_date }
        end
        render json: { parents:, csrf_token: form_authenticity_token }
      end

      def assign_parent
        @link.assign_parent!(params.require(:parent_id))
        head :no_content
      end

      def destroy
        @link.destroy!
        head :no_content
      end

      private

      def find_link
        @link = GrandparentLink.unresolved.find_by!(
          grandparent: Person.where(uuid: params[:person_id]), grandchild: Person.where(uuid: params[:id])
        )
      end
    end
  end
end
