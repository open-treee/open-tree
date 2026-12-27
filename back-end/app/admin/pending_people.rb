ActiveAdmin.register PendingPerson do
  menu label: 'Pending People'
  actions :index, :show, :edit, :update
  includes avatar_attachment: :blob
  permit_params :first_name, :last_name, :gender

  config.filters = false
  scope :awaiting_review, default: true
  batch_action :destroy, false

  action_item :discover, only: :index do
    button_to t('pending_people.discover'), discover_pending_people_path
  end

  action_item :approve, only: :show, if: -> { resource.rejected_at.nil? } do
    button_to t('pending_people.approve'), approve_pending_person_path(resource)
  end

  action_item :reject, only: :show, if: -> { resource.rejected_at.nil? } do
    button_to t('pending_people.reject'), reject_pending_person_path(resource), method: :delete
  end

  collection_action :discover, method: :post do
    Instagram::FollowGraph.profile_directory!
    if Instagram::DiscoverPeopleJob.perform_later
      redirect_to collection_path, notice: t('pending_people.enqueued')
    else
      redirect_to collection_path, alert: t('pending_people.enqueue_failed')
    end
  rescue Instagram::FollowGraph::Error => e
    redirect_to collection_path, alert: e.message
  end

  member_action :approve, method: :post do
    review_candidates([resource], :approve, error_path: resource_path)
  end

  member_action :reject, method: :delete do
    review_candidates([resource], :reject, error_path: resource_path)
  end

  batch_action :approve do |ids|
    review_candidates(batch_action_collection.where(id: ids).find_each, :approve, selected: ids.uniq.size)
  end

  batch_action :reject do |ids|
    review_candidates(batch_action_collection.where(id: ids).find_each, :reject, selected: ids.uniq.size)
  end

  controller do
    private

    def review_candidates(candidates, action, selected: candidates.size, error_path: collection_path)
      errors = []
      reviewed = candidates.count do |candidate|
        candidate.public_send("#{action}!").present?
      rescue ActiveRecord::RecordInvalid => e
        errors << "#{candidate.instagram_url} — #{e.record.errors.full_messages.to_sentence}"
        false
      end

      set_review_flash(action, reviewed:, skipped: selected - reviewed - errors.size, errors:)
      redirect_to(errors.any? ? error_path : collection_path)
    end

    def set_review_flash(action, reviewed:, skipped:, errors:)
      flash[:notice] = t("pending_people.reviewed.#{action}", count: reviewed)
      flash[:notice] += " #{t('pending_people.skipped', count: skipped)}" if skipped.positive?
      flash[:alert] = t('pending_people.failed', count: errors.size, error: errors.first) if errors.any?
    end
  end

  index do
    selectable_column
    column :avatar, sortable: false do |candidate|
      image_tag url_for(candidate.avatar), size: '48x48', alt: '' if candidate.avatar.attached?
    end
    column :first_name
    column :last_name
    column :gender
    column(:instagram_url) { |candidate| link_to candidate.instagram_url, candidate.instagram_url }
    actions
  end

  show do
    attributes_table do
      row :first_name
      row :last_name
      row :gender
      row(:instagram_url) { |candidate| link_to candidate.instagram_url, candidate.instagram_url }
      row :avatar do |candidate|
        image_tag url_for(candidate.avatar), alt: '' if candidate.avatar.attached?
      end
      row :rejected_at if resource.rejected_at.present?
    end
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :first_name, required: false
      f.input :last_name
      f.input :gender, as: :select, collection: Person::GENDERS, required: false
    end
    f.actions
  end
end
