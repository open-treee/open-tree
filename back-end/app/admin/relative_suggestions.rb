# frozen_string_literal: true

ActiveAdmin.register RelativeSuggestion do
  menu label: 'Possible relatives', priority: 3
  actions :index, :show
  includes person: %i[father mother], candidate: %i[father mother]
  config.sort_order = 'score_desc'

  scope :pending, default: true
  scope :accepted
  scope :rejected
  scope :all

  filter :relation, as: :select, collection: RelativeSuggestion::RELATIONS
  filter :score
  filter :person_last_name, as: :string, label: 'Person last name'
  filter :candidate_last_name, as: :string, label: 'Candidate last name'
  filter :created_at

  action_item :recompute, only: :index do
    button_to 'Recompute all suggestions', recompute_relative_suggestions_path
  end

  collection_action :recompute, method: :post do
    run = JobRun.find_by(active_job_id: RecomputeRelativeSuggestionsJob.perform_later(params[:surname].presence).job_id)
    redirect_to run ? background_job_path(run) : collection_path, notice: t('relative_suggestions.enqueued')
  end

  member_action :accept, method: :put do
    review([resource], :accept!)
  end

  member_action :reject, method: :put do
    review([resource], :reject!)
  end

  batch_action :accept do |ids|
    review(batch_action_collection.where(id: ids), :accept!)
  end

  batch_action :reject do |ids|
    review(batch_action_collection.where(id: ids), :reject!)
  end

  batch_action :destroy, false

  controller do
    private

    def review(suggestions, action)
      errors = []
      reviewed = suggestions.count do |suggestion|
        suggestion.public_send(action)
        true
      rescue RelativeSuggestion::InvalidSuggestion, ActiveRecord::RecordInvalid => e
        errors << e.message
        false
      end
      flash[:notice] = t("relative_suggestions.reviewed.#{action.to_s.delete_suffix('!')}", count: reviewed)
      flash[:alert] = errors.uniq.to_sentence if errors.any?
      redirect_back_or_to(collection_path)
    end
  end

  index do
    selectable_column
    column(:person) { |suggestion| person_cell(suggestion.person) }
    column(:relation) { |suggestion| status_tag(suggestion.relation) }
    column(:candidate) { |suggestion| person_cell(suggestion.candidate) }
    column :score
    column(:reasons) { |suggestion| safe_join(suggestion.reasons, tag.br) }
    column(:review) { |suggestion| review_buttons(suggestion) }
    column('') { |suggestion| link_to 'Compare', relative_suggestion_path(suggestion) }
  end

  show title: proc { |suggestion|
    "#{suggestion.candidate.display_name} as #{suggestion.relation} of #{suggestion.person.display_name}"
  } do
    attributes_table do
      row :relation
      row :score
      row(:reasons) { |suggestion| safe_join(suggestion.reasons, tag.br) }
      row :status
      row :reviewed_at
      row(:review) { |suggestion| review_buttons(suggestion) }
    end

    panel 'Side by side' do
      people = { 'Person' => resource.person, resource.relation.capitalize => resource.candidate }
      table_for %i[first_name last_name maiden_name third_name gender birth_date end_date city father mother] do
        column(:field) { |field| field.to_s.humanize }
        people.each do |label, person|
          column(label) do |field|
            value = person.public_send(field)
            value.is_a?(Person) ? person_cell(value) : value
          end
        end
      end
    end
  end
end
