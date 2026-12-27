# frozen_string_literal: true

ActiveAdmin.register Person::NameToken, as: 'Name Token' do
  menu false
  config.batch_actions = false
  actions :new, :create, :destroy
  permit_params :person_id, :key, :shared, :shared_field

  breadcrumb do
    person = resource.person
    [link_to('People', people_path), (link_to(person.display_name, person_path(person)) if person)].compact
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :person_id, as: :searchable_select, ajax: { resource: Person }
      f.input :key, as: :text, label: 'Names', hint: 'Enter several words separated by spaces, commas or new lines'
      f.input :shared, as: :boolean, label: 'Shared: also add it to everyone with the same name'
      f.input :shared_field, as: :select, label: 'Same', include_blank: false,
                             collection: Person::NameToken::SHARED_FIELDS
    end
    f.actions do
      f.action :submit
      f.cancel_link(f.object.person ? person_path(f.object.person) : people_path)
    end
  end

  controller do
    def scoped_collection
      super.manual
    end

    def create
      token_params = params[:person_name_token]
      keys = Person::NameToken.keys_for(token_params[:key]).uniq
      existing_keys = Person::NameToken.manual.where(person_id: token_params[:person_id], key: keys).pluck(:key)
      keys -= existing_keys
      token_params[:key] = keys.shift if keys.any?

      Person::NameToken.transaction do
        create! do |success, _failure|
          success.html do
            additional_tokens = keys.map do |key|
              resource.person.name_tokens.manual.find_or_create_by!(key:)
            end
            redirect_to person_path(resource.person), notice: created_notice([resource, *additional_tokens])
          end
        end
      end
    end

    def destroy
      destroy! { person_path(resource.person) }
    end

    private

    def created_notice(tokens)
      return t('name_tokens.created') unless resource.shared

      count = tokens.sum { |token| Person::NameToken::Share.call(token, resource.shared_field) }
      t('name_tokens.shared', count:)
    end
  end
end
