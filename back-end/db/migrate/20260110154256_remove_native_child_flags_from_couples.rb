class RemoveNativeChildFlagsFromCouples < ActiveRecord::Migration[7.1]
  def change
    remove_column :couples, :is_man_native_child, :boolean
    remove_column :couples, :is_woman_native_child, :boolean
  end
end
