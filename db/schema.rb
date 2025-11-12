# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_11_12_010632) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "enrollments", force: :cascade do |t|
    t.bigint "patient_id", null: false
    t.date "enrollment_date", null: false
    t.integer "enrollment_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["patient_id", "enrollment_date"], name: "index_enrollments_on_patient_id_and_enrollment_date"
    t.index ["patient_id"], name: "index_enrollments_on_patient_id"
  end

  create_table "patients", force: :cascade do |t|
    t.string "medical_record_number", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "national_id", null: false
    t.date "birth_date", null: false
    t.index ["medical_record_number"], name: "index_patients_on_medical_record_number", unique: true
    t.index ["name"], name: "index_patients_on_name"
  end

  add_foreign_key "enrollments", "patients"
end
