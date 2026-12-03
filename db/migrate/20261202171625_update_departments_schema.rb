class UpdateDepartmentsSchema < ActiveRecord::Migration[7.0]
  def up
    change_column :departments, :name, :string, limit: 100, null: false
    change_column :departments, :description, :string, limit: 500
  end

  def down
    change_column :departments, :name, :string, limit: 255, null: false
    change_column :departments, :description, :text
  end
end
