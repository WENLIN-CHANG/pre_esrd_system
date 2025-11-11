require "test_helper"

class PatientTest < ActiveSupport::TestCase
  # Use fixtures: false to avoid loading fixtures
  self.use_transactional_tests = true

  def setup
    # Create a fresh patient for each test with unique ID based on test name
    unique_id = "TEST_#{SecureRandom.hex(4)}"
    @patient = Patient.create!(
      name: "測試病人",
      medical_record_number: unique_id
    )
  end

  def teardown
    # Clean up
    @patient.destroy if @patient&.persisted?
  end

  # Test: New patient with no enrollments
  test "suggested_next_enrollment_type should return initial when patient has no enrollments" do
    # Given: Patient with no enrollments
    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :initial, result
  end

  # Test: Patient with only initial enrollment, less than 365 days
  test "suggested_next_enrollment_type should return followup when initial enrollment is less than 365 days ago" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 180.days.ago,
      enrollment_type: :initial
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :followup, result
  end

  # Test: Patient with initial enrollment >= 365 days but less than 3 followups
  test "suggested_next_enrollment_type should return followup when initial is old but followup count is less than 3" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 400.days.ago,
      enrollment_type: :initial
    )
    @patient.enrollments.create!(
      enrollment_date: 300.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 200.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :followup, result, "Should suggest followup when only 2 followups exist"
  end

  # Test: Patient qualifies for annual enrollment
  test "suggested_next_enrollment_type should return annual when >= 365 days and >= 3 followups since initial" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 400.days.ago,
      enrollment_type: :initial
    )
    @patient.enrollments.create!(
      enrollment_date: 300.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 200.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 100.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :annual, result
  end

  # Test: After annual enrollment, less than 365 days
  test "suggested_next_enrollment_type should return followup when annual enrollment is less than 365 days ago" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 180.days.ago,
      enrollment_type: :annual
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :followup, result
  end

  # Test: After annual enrollment >= 365 days but less than 3 followups
  test "suggested_next_enrollment_type should return followup when annual is old but followup count is less than 3" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 400.days.ago,
      enrollment_type: :annual
    )
    @patient.enrollments.create!(
      enrollment_date: 300.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 200.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :followup, result
  end

  # Test: Qualifies for next annual enrollment
  test "suggested_next_enrollment_type should return annual when >= 365 days and >= 3 followups since annual" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 400.days.ago,
      enrollment_type: :annual
    )
    @patient.enrollments.create!(
      enrollment_date: 300.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 200.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 100.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :annual, result
  end

  # Test: Last followup was less than 84 days ago
  test "suggested_next_enrollment_type should return nil when last followup was less than 84 days ago" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 200.days.ago,
      enrollment_type: :initial
    )
    @patient.enrollments.create!(
      enrollment_date: 50.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_nil result
  end

  # Test: Last followup >= 84 days ago but not qualifying for annual
  test "suggested_next_enrollment_type should return followup when last followup >= 84 days and not qualifying for annual" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 200.days.ago,
      enrollment_type: :initial
    )
    @patient.enrollments.create!(
      enrollment_date: 100.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :followup, result
  end

  # Test: Multiple annual enrollments (checking cycle)
  test "suggested_next_enrollment_type should correctly handle multiple cycles of annual enrollments" do
    # Given: First cycle
    @patient.enrollments.create!(
      enrollment_date: 800.days.ago,
      enrollment_type: :initial
    )
    @patient.enrollments.create!(
      enrollment_date: 700.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 600.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 500.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 400.days.ago,
      enrollment_type: :annual
    )

    # Second cycle
    @patient.enrollments.create!(
      enrollment_date: 300.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 200.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 100.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then: Should count from last annual (400 days ago), has 3 followups
    assert_equal :annual, result
  end

  # Test: Edge case - exactly 365 days
  test "suggested_next_enrollment_type should return annual when exactly 365 days and 3 followups" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 365.days.ago,
      enrollment_type: :initial
    )
    @patient.enrollments.create!(
      enrollment_date: 250.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 150.days.ago,
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 90.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :annual, result
  end

  # Test: Edge case - exactly 84 days since last followup
  test "suggested_next_enrollment_type should return followup when exactly 84 days since last followup" do
    # Given
    @patient.enrollments.create!(
      enrollment_date: 200.days.ago,
      enrollment_type: :initial
    )
    @patient.enrollments.create!(
      enrollment_date: 84.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :followup, result
  end

  # Test: Realistic scenario - patient on schedule
  test "suggested_next_enrollment_type realistic scenario with patient doing followups every 84 days" do
    # Given: Patient does followups every 84 days
    @patient.enrollments.create!(
      enrollment_date: 400.days.ago,
      enrollment_type: :initial
    )
    @patient.enrollments.create!(
      enrollment_date: 336.days.ago,  # 64 days after initial
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 252.days.ago,  # 84 days after first followup
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 168.days.ago,  # 84 days after second followup
      enrollment_type: :followup
    )
    @patient.enrollments.create!(
      enrollment_date: 84.days.ago,   # 84 days after third followup (4th followup)
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then: >= 365 days since initial AND >= 3 followups (actually 4)
    assert_equal :annual, result
  end

  # Test: Abnormal case - only followups without baseline
  test "suggested_next_enrollment_type should return initial when only followups exist without baseline" do
    # Given: Only followup enrollments (should not happen in practice)
    @patient.enrollments.create!(
      enrollment_date: 100.days.ago,
      enrollment_type: :followup
    )

    # When
    result = @patient.suggested_next_enrollment_type

    # Then
    assert_equal :initial, result
  end
end
