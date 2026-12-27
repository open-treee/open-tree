# frozen_string_literal: true

module Api
  class ChromeExtensionController < BaseController
    skip_before_action :verify_authenticity_token, :require_admin_user!
    before_action :authenticate_extension!, except: :session

    rescue_from Person::ChromeExtensionLookup::Error, Person::ChromeExtensionCreate::Error,
                Person::ChromeExtensionAvatar::Error, Person::AssignInstagram::Error do |error|
      render json: { error: error.message }, status: :unprocessable_entity
    end
    rescue_from Person::ChromeExtensionCreate::AlreadyExists, Person::AssignInstagram::AlreadyAssigned do |error|
      render json: { error: error.message }, status: :conflict
    end
    rescue_from Person::ChromeExtensionCreate::NameRequired do |error|
      render json: { error: error.message, code: 'name_required' }, status: :unprocessable_entity
    end
    rescue_from Person::ChromeExtensionCreate::GenderRequired do |error|
      render json: { error: error.message, code: 'gender_required', signals: error.signals },
             status: :unprocessable_entity
    end

    def session
      result = ChromeExtension::Session.create(email: params[:email].to_s, password: params[:password].to_s)
      return render json: { error: 'Invalid email or password.' }, status: :unauthorized unless result

      render json: { token: result.token, name: result.admin_user.display_name }
    end

    def lookup
      profiles = params.permit(profiles: %i[username display_name])[:profiles]
      people = Person::ChromeExtensionLookup.call(usernames: params.require(:usernames), profiles:)
      render json: { people: }
    end

    def create_person
      attributes = params.require(:person).permit(:username, :first_name, :last_name, :avatar, :gender, :photo_gender,
                                                  :photo_gender_probability)
      person = Person::ChromeExtensionCreate.call(attributes)
      render json: person.decorate.chrome_extension_attributes, status: :created
    end

    def update_person
      person = Person.not_deleted.find_by!(uuid: params[:uuid])
      person.update!(params.require(:person).permit(:first_name, :last_name))
      render json: person.decorate.chrome_extension_attributes
    end

    def destroy_person
      Person::HardDelete.call(Person.find_by!(uuid: params[:uuid]))
      head :no_content
    end

    def faces
      people = Person.not_deleted.joins(:avatar_attachment)
                     .includes(:face, avatar_attachment: :blob).order(:id)
      render json: people.map { |person|
        { uuid: person.uuid, **person.decorate.face_attributes, assignable: person.instagram_urls.empty? }
      }
    end

    def assign_person
      person = Person.not_deleted.find_by!(uuid: params[:uuid])
      attributes = params.require(:person).permit(:username)
      person = Person::AssignInstagram.call(person:, username: attributes[:username])
      render json: person.decorate.chrome_extension_attributes
    end

    def update_avatar
      person = Person.not_deleted.find_by!(uuid: params[:uuid])
      Person::ChromeExtensionAvatar.call(person:, avatar: params.require(:person).permit(:avatar)[:avatar])
      render json: person.decorate.chrome_extension_attributes
    end

    def update_face
      person = Person.not_deleted.find_by!(uuid: params[:uuid])
      attributes = params.require(:face).permit(:avatar_checksum, descriptor: [])
      recorded = person.record_face!(checksum: attributes[:avatar_checksum], descriptor: attributes[:descriptor])
      head(recorded ? :no_content : :conflict)
    end

    private

    def authenticate_extension!
      token = request.authorization.to_s.delete_prefix('Bearer ')
      admin_user = ChromeExtension::Session.admin_user(token)
      return render(json: { error: 'Sign in to the Chrome extension again.' }, status: :unauthorized) unless admin_user

      Current.admin_user = admin_user
    end
  end
end
