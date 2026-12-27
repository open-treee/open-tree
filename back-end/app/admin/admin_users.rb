# frozen_string_literal: true

ActiveAdmin.register AdminUser do
  permit_params :email, :first_name, :last_name

  index do
    selectable_column
    id_column
    column :email
    column :current_sign_in_at
    column :first_name
    column :last_name
    column :sign_in_count
    column :created_at
    actions
  end

  # action_item :delete_tree, only: :show do
  #   link_to 'Delete Family Tree',
  #           delete_tree_admin_user_path(resource),
  #           method: :delete,
  #           data: { confirm: 'Are you sure you want to delete the entire family tree?' },
  #           class: 'danger'
  # end

  filter :email
  filter :current_sign_in_at
  filter :sign_in_count
  filter :created_at

  form do |f|
    f.inputs do
      f.input :email
      f.input :first_name
      f.input :last_name
      # f.input :password
      # f.input :password_confirmation
    end
    f.actions
  end

  # member_action :delete_tree, method: :delete do
  #   Couple.destroy_all
  #
  #   flash[:notice] = I18n.t('admin_users.delete_tree.success')
  #   redirect_to root_path
  # end
end
