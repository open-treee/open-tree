# frozen_string_literal: true

ActiveAdmin.register MergedPerson do
  menu parent: 'Merges', label: 'Merged people'
  actions :index, :show, :destroy
  includes :merged_into, merge_ambiguous_item: :merge_couple_request

  filter :original_person_id
  filter :created_at

  index do
    id_column
    column(:name, &:display_name)
    column :original_person_id
    column :merged_into
    column(:merge) { |merged| auto_link merged.merge_ambiguous_item&.merge_couple_request }
    column :created_at
    column :image do |record|
      image_tag url_for(record.avatar), width: 40, height: 40 if record.avatar.attached?
    end
    actions
  end

  show do
    attributes_table do
      row :original_person_id
      row :merged_into
      row(:merge) { |merged| auto_link merged.merge_ambiguous_item&.merge_couple_request }
      (MergeAmbiguousItem::MERGE_FIELDS - ['avatar']).each do |field|
        row(field) { |merged| merge_value(field, merged.person_attributes[field]) }
      end
      row(:avatar) { |merged| merge_value('avatar', merged.avatar.blob) }
      row :created_at
    end
  end
end
