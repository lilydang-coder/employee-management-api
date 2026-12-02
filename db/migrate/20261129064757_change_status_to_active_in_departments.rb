class ChangeStatusToActiveInDepartments < ActiveRecord::Migration[7.0]
  def up
    remove_check_constraint :departments, name: "departments_status_check"
    rename_column :departments, :status, :active
    change_column :departments, :active, :boolean, null: false, default: true
  end

  def down
    change_column :deparments, :active, :integer, null: false, default: 1
    rename_column :deparments, :active, :status
     add_check_constraint :departments, "status IN (0, 1)",name: "departments_status_check"
  end
end
