# frozen_string_literal: true

ActiveAdmin.register MergeCoupleRequest do
  menu parent: 'Merges', label: 'Couple merges'
  includes :couple_a, :couple_b

  permit_params do
    if %w[new create].include?(params[:action])
      %i[couple_a_id couple_b_id]
    else
      [{ choices: MergeCoupleRequest::MERGE_FIELDS },
       { merge_ambiguous_items_attributes: [:id, { choices: MergeAmbiguousItem::MERGE_FIELDS }] }]
    end
  end

  config.remove_action_item(:edit)
  config.remove_action_item(:destroy)

  filter :status, as: :select, collection: MergeCoupleRequest::STATUSES
  filter :created_at
  filter :applied_at

  choices_table = proc do |record, prefix|
    table_for record.class::MERGE_FIELDS do
      column(:field, &:humanize)
      column('A') { |field| merge_value(field, record.merge_values(field).first) }
      column('B') { |field| merge_value(field, record.merge_values(field).last) }
      column(:keep) do |field|
        prefix ? merge_choice_radios("#{prefix}[#{field}]", record, field) : record.choice(field).upcase
      end
    end
  end

  couple_b_link = ->(merge) { merge.couple_b ? auto_link(merge.couple_b) : merge.merged_couple&.dig('id') }

  controller do
    def create
      create! { edit_resource_path }
    end
  end

  action_item :edit_choices, only: :show, if: -> { resource.draft? } do
    link_to 'Edit choices', edit_resource_path
  end

  action_item :apply, only: :show, if: -> { resource.draft? } do
    link_to 'Apply merge', apply_merge_couple_request_path(resource),
            method: :delete, data: { confirm: t('merge_couple_requests.apply_confirm') }
  end

  action_item :discard, only: :show, if: -> { resource.draft? } do
    link_to 'Discard', resource_path, method: :delete, data: { confirm: 'Discard this merge draft?' }
  end

  member_action :apply, method: :delete do
    MergeCoupleRequest::Merger.new(resource).merge!
    redirect_to resource_path, notice: t('merge_couple_requests.applied')
  rescue MergeCoupleRequest::Merger::Error, ActiveRecord::ActiveRecordError => e
    redirect_to resource_path, alert: t('merge_couple_requests.failed', error: e.message)
  end

  member_action :pair_children, method: :post do
    item = resource.merge_ambiguous_items.create(person_a_id: params[:person_a_id], person_b_id: params[:person_b_id])
    if item.persisted?
      redirect_to resource_path, notice: t('merge_couple_requests.paired')
    else
      redirect_to resource_path, alert: item.errors.full_messages.to_sentence
    end
  end

  member_action :unpair_children, method: :delete do
    item = resource.merge_ambiguous_items.find(params[:item_id])
    if resource.draft? && item.child?
      item.destroy!
      redirect_to resource_path, notice: t('merge_couple_requests.unpaired')
    else
      redirect_to resource_path, alert: t('merge_couple_requests.unpair_refused')
    end
  end

  index do
    id_column
    column :couple_a do |record|
      next if record.couple_a.nil?

      result = []
      result.push(link_to(record.couple_a.man.display_name, person_path(record.couple_a.man))) if record.couple_a.man.present?
      result.push('') if record.couple_a.man.nil?
      result.push(image_tag(url_for(record.couple_a.man.avatar), width: 40, height: 40)) if record.couple_a.man.present? && record.couple_a.man.avatar.present?
      result.push(link_to(record.couple_a.woman.display_name, person_path(record.couple_a.woman))) if record.couple_a.woman.present?
      result.push('') if record.couple_a.woman.nil?
      result.push(image_tag(url_for(record.couple_a.woman.avatar), width: 40, height: 40)) if record.couple_a.woman.present? && record.couple_a.woman.avatar.present?
      result
    end
    column(:couple_b) { |merge| instance_exec(merge, &couple_b_link) }
    tag_column :status
    column :applied_at
    column :created_at
    actions defaults: false do |merge|
      link_to 'View', resource_path(merge), class: 'member_link'
    end
  end

  form do |f|
    f.semantic_errors(*f.object.errors.attribute_names)
    if f.object.new_record?
      couples = Couple.includes(:man, :woman).order(:id)
                      .map { |couple| ["##{couple.id} #{couple.man&.birth_date} #{couple.display_name}", couple.id] }
      f.inputs 'Couple A stays, couple B is merged into it' do
        f.input :couple_a_id, as: :searchable_select, collection: couples
        f.input :couple_b_id, as: :searchable_select, collection: couples
      end
    else
      panel('Couple') { instance_exec(f.object, 'merge_couple_request[choices]', &choices_table) }
      f.object.merge_ambiguous_items.includes(:person_a, :person_b).order(:id).each_with_index do |item, index|
        prefix = "merge_couple_request[merge_ambiguous_items_attributes][#{index}]"
        panel merge_item_title(item) do
          text_node hidden_field_tag("#{prefix}[id]", item.id)
          instance_exec(item, "#{prefix}[choices]", &choices_table)
        end
      end
    end
    f.actions
  end

  show do
    attributes_table do
      row :couple_a
      row(:couple_b) { |merge| instance_exec(merge, &couple_b_link) }
      row :status
      row :applied_at
    end

    panel('Couple') { instance_exec(resource, nil, &choices_table) }

    resource.merge_ambiguous_items.includes(:person_a, :person_b, :merged_person).order(:id).each do |item|
      panel merge_item_title(item) do
        instance_exec(item, nil, &choices_table)
        para { auto_link item.merged_person } if item.merged_person
        if resource.draft? && item.child?
          para do
            link_to 'Unpair', unpair_children_merge_couple_request_path(resource, item_id: item.id),
                    method: :delete, data: { confirm: 'Unpair these children?' }
          end
        end
      end
    end

    if resource.draft?
      panel 'Children of couple B not paired yet' do
        children_a = resource.unpaired_children(:a).to_a
        resource.unpaired_children(:b).each do |child|
          next para("#{child.display_name} (B)") if children_a.empty?

          form action: pair_children_merge_couple_request_path(resource), method: :post do
            input type: :hidden, name: :authenticity_token, value: form_authenticity_token
            input type: :hidden, name: :person_b_id, value: child.id
            span "#{child.display_name} (B) is the same person as "
            select name: :person_a_id do
              children_a.each { |child_a| option "#{child_a.display_name} (A)", value: child_a.id }
            end
            input type: :submit, value: 'Pair'
          end
        end
        para 'Unpaired children of couple B move to couple A as they are.'
      end
    end
  end
end
