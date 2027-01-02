# frozen_string_literal: true

ActiveAdmin.register Person do
  includes :father, :mother
  actions :all, except: :destroy
  permit_params :first_name, :last_name, :third_name, :maiden_name, :gender, :birth_date, :birth_place, :end_date,
                :deceased, :city, :phone, :telegram_url, :avatar, :father_id, :mother_id,
                :baptism_date, :baptism_place,
                instagram_urls: [], facebook_urls: [], odnoklassniki_urls: []

  scope :all, default: true
  scope(:without_parents) { |people| people.where(father_id: nil, mother_id: nil) }
  scope(:without_father) { |people| people.where(father_id: nil) }
  scope(:without_mother) { |people| people.where(mother_id: nil) }
  scope(:without_gender) { |people| people.where(gender: nil) }
  scope(:without_last_name) { |people| people.where(last_name: [nil, '']) }
  scope(:unknown_first_name) { |people| people.where(first_name: Person::UNKNOWN_FIRST_NAME) }
  scope(:without_birth_date) { |people| people.where(birth_date: [nil, '']) }

  filter :first_name
  filter :last_name
  filter :maiden_name
  filter :third_name, label: 'Patronymic'
  filter :gender, as: :select, collection: Person::GENDERS
  filter :city
  filter :birth_place
  filter :birth_date
  filter :instagram_urls_cont, as: :string, label: 'Instagram username or profile link'
  filter :deleted_at
  filter :full_name_eq, as: :string, label: 'Full Name'
  filter :uuid_eq, label: 'UUID'

  controller do
    before_action only: %i[create update] do
      Person::LINK_LISTS.each do |field|
        links = params.dig(:person, field)
        params[:person][field] = links.split(/[\s,]+/) if links.is_a?(String)
      end
    end

    def create
      @person = Person::Create.call(permitted_params[:person])
      redirect_to resource_path(@person), notice: t('people.created')
    rescue ActiveRecord::RecordInvalid => e
      @person = e.record
      render :new, status: :unprocessable_entity
    end
  end

  # Soft delete: the person stays in their couples and stays a parent, as in the API.
  member_action :toggle_deleted, method: :put do
    resource.update!(deleted_at: resource.deleted? ? nil : Time.current)
    redirect_to resource_path, notice: resource.deleted? ? 'Person was deleted.' : 'Person was restored.'
  end

  member_action :hard_delete, method: :delete do
    Person::HardDelete.call(resource)
    redirect_to collection_path
  end

  action_item :surname, only: :show, if: -> { Person::Surname.birth_stem(resource) } do
    link_to 'Explore the family name', surnames_path(name: Person::Surname.birth_stem(resource))
  end

  action_item :add_name_token, only: :show do
    link_to 'Add name token', new_name_token_path(person_name_token: { person_id: resource.id })
  end

  action_item :toggle_deleted, only: :show do
    link_to resource.deleted? ? 'Restore' : 'Delete', toggle_deleted_person_path(resource), method: :put
  end

  action_item :hard_delete, only: :show do
    link_to 'Hard delete', hard_delete_person_path(resource),
            method: :delete,
            data: { confirm: 'Permanently delete this person? This cannot be undone.' }
  end

  index do
    id_column
    column :first_name
    column(:last_name, sortable: :last_name) { |person| surname_link(person.last_name) }
    column(:maiden_name, sortable: :maiden_name) { |person| surname_link(person.maiden_name) }
    column('Patronymic', :third_name)
    column :gender
    column :birth_date
    column :father
    column :mother
    column :created_by
    column :edited_by
    column :deleted_at
    column :image do |record|
      image_tag url_for(record.avatar), width: 40, height: 40 if record.avatar.attached?
    end
    actions
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :first_name
      f.input :last_name
      f.input :third_name, label: 'Third name (patronymic)'
      f.input :maiden_name
      f.input :gender, as: :select, collection: Person::GENDERS
      f.input :birth_date
      f.input :birth_place
      f.input :baptism_date
      f.input :baptism_place
      f.input :end_date
      f.input :deceased, label: 'Deceased (date unknown)'
      f.input :city
      f.input :phone
      f.input :instagram_urls, as: :string, label: 'Instagram links',
                               input_html: { value: f.object.instagram_urls.join(', ') },
                               hint: 'Separate several links with commas.'
      f.input :facebook_urls, as: :string, label: 'Facebook links',
                              input_html: { value: f.object.facebook_urls.join(', ') },
                              hint: 'Separate several links with commas.'
      f.input :odnoklassniki_urls, as: :string, label: 'Odnoklassniki links',
                                   input_html: { value: f.object.odnoklassniki_urls.join(', ') },
                                   hint: 'Separate several links with commas.'
      f.input :telegram_url
      f.input :father_id, as: :searchable_select, ajax: { resource: Person }
      f.input :mother_id, as: :searchable_select, ajax: { resource: Person }
      f.input :avatar, as: :file
    end
    f.actions
  end

  show do
    attributes_table do
      row :uuid
      row :first_name
      row :last_name
      row('Third name (patronymic)', &:third_name)
      row :maiden_name
      row :gender
      row :birth_date
      row :birth_place
      row :baptism_date
      row :baptism_place
      row('Godparents') { |person| person.godparent_links.includes(:godparent).order(:id).map(&:display_name).join(', ').presence }
      row :end_date
      row :deceased
      row :city
      row :phone
      row(:instagram_links) { |person| safe_join(person.instagram_urls, tag.br) }
      row(:facebook_links) { |person| safe_join(person.facebook_urls, tag.br) }
      row(:odnoklassniki_links) { |person| safe_join(person.odnoklassniki_urls, tag.br) }
      row :telegram_url
      row :father
      row :mother
      row :deleted_at
      row :created_by
      row :edited_by
      row :avatar do |person|
        image_tag url_for(person.avatar), width: 400, height: 400 if person.avatar.attached?
      end
    end

    panel 'Couples' do
      table_for(resource.couples) do
        column(:couple) { |couple| auto_link couple }
        column(:partner) { |couple| auto_link(couple.man_id == resource.id ? couple.woman : couple.man) }
        column :start_date
        column :end_date
        column(:position) { |couple| couple.position_for(resource) }
      end
    end

    suggestions = resource.relative_suggestions.pending.includes(:candidate).order(score: :desc)
    if suggestions.any?
      panel "Possible relatives (#{suggestions.size})" do
        table_for suggestions do
          column(:relation) { |suggestion| status_tag(suggestion.relation) }
          column(:candidate) { |suggestion| person_cell(suggestion.candidate) }
          column :score
          column(:reasons) { |suggestion| safe_join(suggestion.reasons, tag.br) }
          column(:review) { |suggestion| review_buttons(suggestion) }
          column('') { |suggestion| link_to 'Compare', relative_suggestion_path(suggestion) }
        end
      end
    end

    if resource.father_id || resource.mother_id
      panel 'Siblings' do
        parents = { father_id: resource.father_id, mother_id: resource.mother_id }.compact
        siblings = parents.map { |field, id| Person.where(field => id) }.reduce(:or)
                          .where.not(id: resource.id).not_deleted
        table_for siblings.order(:birth_date, :id) do
          column(:sibling) { |sibling| person_cell(sibling) }
          column(:parents) { |sibling| parents_cell(sibling) }
        end
      end
    end

    panel 'Children' do
      table_for(Person.where(father_id: resource.id).or(Person.where(mother_id: resource.id))) do
        column(:child) { |child| auto_link child }
        column :father
        column :mother
      end
    end

    panel 'tokens' do
      table_for(Person::NameToken.where(person_id: resource.id)) do
        column :field
        column :key
        column(:delete) do |token|
          if token.manual?
            link_to 'Delete', name_token_path(token), method: :delete, data: { confirm: 'Delete this name token?' }
          end
        end
      end
    end
  end

  searchable_select_options(
    scope: Person.all,
    text_attribute: :display_name,
    filter: ->(term, scope) { scope.name_search(term, prefix: true, include_deleted: true) }
  )
end
