# frozen_string_literal: true

ActiveAdmin.register Couple, as: 'couple' do
  config.create_another = true
  includes :created_by, :edited_by, man: { avatar_attachment: :blob }, woman: { avatar_attachment: :blob }
  permit_params :man_id, :woman_id, :man_position, :woman_position, :start_date, :end_date

  filter :created_at
  filter :woman_first_name, as: :string # the woman's Person
  filter :full_name_eq, as: :string, label: 'Full Name'
  filter :man_uuid_or_woman_uuid_eq, label: 'UUID'

  action_item :previous_couple, only: :show do
    previous_couple = Couple.where(id: ...resource.id).order(id: :desc).first
    link_to '← Previous couple', couple_path(previous_couple) if previous_couple
  end

  action_item :merge_duplicate, only: :show do
    link_to 'Merge a duplicate', new_merge_couple_request_path(merge_couple_request: { couple_a_id: resource.id })
  end

  action_item :next_couple, only: :show do
    next_couple = Couple.where('id > ?', resource.id).order(:id).first
    link_to 'Next couple →', couple_path(next_couple) if next_couple
  end

  index do
    id_column
    column :man do |record|
      result = []
      result.push(link_to(record.man.display_name, person_path(record.man))) if record.man.present?
      result.push('') if record.man.nil?
      result.push(image_tag(url_for(record.man.avatar), width: 40, height: 40)) if record.man.present? && record.man.avatar.present?
      result
    end
    column :woman do |record|
      result = []
      result.push(link_to(record.woman.display_name, person_path(record.woman))) if record.woman.present?
      result.push('') if record.woman.nil?
      result.push(image_tag(url_for(record.woman.avatar), width: 40, height: 40)) if record.woman.present? && record.woman.avatar.present?
      result
    end
    column :man_position
    column :woman_position
    column :start_date
    column :end_date
    column :created_by
    column :edited_by
    column :created_at
    column :updated_at
    actions
  end

  # The people this couple links; their names, photos and parents are edited in People.
  # Unlinking a person keeps them and their children.
  form do |f|
    f.inputs do
      f.input :man_id, as: :searchable_select, ajax: { resource: Person }
      f.input :woman_id, as: :searchable_select, ajax: { resource: Person }
      f.input :man_position
      f.input :woman_position
      f.input :start_date
      f.input :end_date
    end
    f.actions
  end

  show do
    attributes_table do
      row :man
      row :woman
      row :man_position
      row :woman_position
      row :start_date
      row :end_date
      row :created_by
      row :edited_by
    end

    panel 'Children' do
      table_for(resource.children.order(:id)) do
        column(:person) { |person| auto_link person }
      end
    end
  end
end
