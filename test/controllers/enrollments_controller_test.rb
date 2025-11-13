require "test_helper"

class EnrollmentsControllerTest < ActionDispatch::IntegrationTest
  def setup
    @patient = patients(:one)
  end

  test "should get new" do
    get new_patient_enrollment_path(@patient)
    assert_response :success
  end

  test "should create enrollment with valid params" do
    assert_difference("@patient.enrollments.count", 1) do
      post patient_enrollments_path(@patient), params: {
        enrollment: {
          enrollment_date: Date.today,
          enrollment_type: "initial"
        }
      }
    end

    assert_redirected_to patients_path
    assert_equal "收案記錄已成功建立。", flash[:notice]
  end

  test "should not create enrollment with invalid params" do
    assert_no_difference("@patient.enrollments.count") do
      post patient_enrollments_path(@patient), params: {
        enrollment: {
          enrollment_date: nil,
          enrollment_type: "initial"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "should not create enrollment with future date" do
    assert_no_difference("@patient.enrollments.count") do
      post patient_enrollments_path(@patient), params: {
        enrollment: {
          enrollment_date: Date.today + 1.day,
          enrollment_type: "initial"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "should destroy enrollment" do
    enrollment = @patient.enrollments.create!(
      enrollment_date: Date.today,
      enrollment_type: :initial
    )

    assert_difference("@patient.enrollments.count", -1) do
      delete patient_enrollment_path(@patient, enrollment)
    end

    assert_redirected_to patients_path
    assert_equal "收案記錄已成功刪除。", flash[:notice]
  end
end
