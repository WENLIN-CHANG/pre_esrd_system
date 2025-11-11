class CreateEnrollments < ActiveRecord::Migration[8.0]
  def change
    create_table :enrollments do |t|
      t.references :patient, null: false, foreign_key: true
      t.date :enrollment_date, null: false
      t.integer :enrollment_type, null: false

      t.timestamps
    end
    add_index :enrollments, [:patient_id, :enrollment_date]
  end
end
