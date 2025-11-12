class AddNationalIdAndBirthDateToPatients < ActiveRecord::Migration[8.0]
  def change
    add_column :patients, :national_id, :string, null: false
    add_column :patients, :birth_date, :date, null: false
  end
end
