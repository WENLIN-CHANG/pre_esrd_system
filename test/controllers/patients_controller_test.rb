require "test_helper"

class PatientsControllerTest < ActionDispatch::IntegrationTest
  def setup
    @patient = patients(:one)
  end

  # ===== Index Action =====

  test "should get index" do
    get patients_path
    assert_response :success
  end

  # ===== New Action =====

  test "should get new" do
    get new_patient_path
    assert_response :success
  end

  # ===== Create Action =====

  test "should create patient with valid attributes including national_id and birth_date_roc" do
    # Given
    assert_difference('Patient.count', 1) do
      # When
      post patients_path, params: {
        patient: {
          name: "新病人",
          medical_record_number: "TEST999",
          national_id: "C123456789",
          birth_date_roc: "079/05/10"
        }
      }
    end

    # Then
    assert_redirected_to patients_path
    patient = Patient.find_by(medical_record_number: "TEST999")
    assert_equal "新病人", patient.name
    assert_equal "C123456789", patient.national_id
    assert_equal Date.new(1990, 5, 10), patient.birth_date
  end

  test "should not create patient without national_id" do
    # Given & When
    assert_no_difference('Patient.count') do
      post patients_path, params: {
        patient: {
          name: "新病人",
          medical_record_number: "TEST999",
          birth_date_roc: "079/05/10"
        }
      }
    end

    # Then
    assert_response :unprocessable_entity
  end

  test "should not create patient without birth_date_roc" do
    # Given & When
    assert_no_difference('Patient.count') do
      post patients_path, params: {
        patient: {
          name: "新病人",
          medical_record_number: "TEST999",
          national_id: "C123456789"
        }
      }
    end

    # Then
    assert_response :unprocessable_entity
  end

  # ===== Edit Action =====

  test "should get edit" do
    get edit_patient_path(@patient)
    assert_response :success
  end

  # ===== Update Action =====

  test "should update patient with valid attributes including national_id and birth_date_roc" do
    # Given & When
    patch patient_path(@patient), params: {
      patient: {
        name: "更新後的名字",
        national_id: "D987654321",
        birth_date_roc: "089/12/25"
      }
    }

    # Then
    assert_redirected_to patients_path
    @patient.reload
    assert_equal "更新後的名字", @patient.name
    assert_equal "D987654321", @patient.national_id
    assert_equal Date.new(2000, 12, 25), @patient.birth_date
  end

  test "should not update patient with blank national_id" do
    # Given
    original_national_id = @patient.national_id

    # When
    patch patient_path(@patient), params: {
      patient: {
        national_id: ""
      }
    }

    # Then
    assert_response :unprocessable_entity
    @patient.reload
    assert_equal original_national_id, @patient.national_id
  end

  test "should not update patient with blank birth_date_roc" do
    # Given
    original_birth_date = @patient.birth_date

    # When
    patch patient_path(@patient), params: {
      patient: {
        birth_date_roc: ""
      }
    }

    # Then
    assert_response :unprocessable_entity
    @patient.reload
    assert_equal original_birth_date, @patient.birth_date
  end

  # ===== Destroy Action =====

  test "should destroy patient" do
    # Given & When
    assert_difference('Patient.count', -1) do
      delete patient_path(@patient)
    end

    # Then
    assert_redirected_to patients_path
  end
end
