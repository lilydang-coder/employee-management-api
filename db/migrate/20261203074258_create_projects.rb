class CreateProjects < ActiveRecord::Migration[7.0]
  def change
    create_table :projects do |t|
      t.string :name, null: false, limit: 255
      t.text :description
      t.date :start_date, null:false
      t.date :end_date
      t.integer :status, null: false, default: 0, limit: 1
      t.timestamps
    end
  end
end
