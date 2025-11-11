class CreatePatients < ActiveRecord::Migration[8.0]
  def change
    create_table :patients do |t|
      t.string :medical_record_number, null: false
      t.string :name, null: false

      t.timestamps
    end
    add_index :patients, :medical_record_number, unique: true
    add_index :patients, :name
  end
end
