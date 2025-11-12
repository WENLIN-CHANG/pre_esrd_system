require "test_helper"

class PatientTest < ActiveSupport::TestCase
  # Use fixtures: false to avoid loading fixtures
  self.use_transactional_tests = true

  def setup
    # Create a fresh patient for each test with unique ID based on test name
    unique_id = "TEST_#{SecureRandom.hex(4)}"
    @patient = Patient.create!(
      name: "測試病人",
      medical_record_number: unique_id,
      national_id: "A123456789",
      birth_date: Date.new(1990, 1, 15)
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

  # ===== Validation Tests =====

  # Test: national_id presence validation
  test "should not be valid without national_id" do
    # Given
    patient = Patient.new(
      name: "測試病人",
      medical_record_number: "TEST123",
      birth_date: Date.new(1990, 1, 15)
    )

    # When & Then
    assert_not patient.valid?
    assert_includes patient.errors[:national_id], "can't be blank"
  end

  # Test: birth_date presence validation
  test "should not be valid without birth_date" do
    # Given
    patient = Patient.new(
      name: "測試病人",
      medical_record_number: "TEST123",
      national_id: "A123456789"
    )

    # When & Then
    assert_not patient.valid?
    assert_includes patient.errors[:birth_date], "can't be blank"
  end

  # ===== ROC Date Conversion Tests =====

  # Test: birth_date_roc getter converts to ROC format
  test "birth_date_roc should return formatted ROC date string" do
    # Given: Patient with birth_date 1990-01-15 (AD)
    @patient.birth_date = Date.new(1990, 1, 15)

    # When
    result = @patient.birth_date_roc

    # Then: 1990 - 1911 = 79 (ROC year)
    assert_equal "079/01/15", result
  end

  # Test: birth_date_roc getter with different date
  test "birth_date_roc should correctly convert year 2000" do
    # Given: Patient with birth_date 2000-12-31 (AD)
    @patient.birth_date = Date.new(2000, 12, 31)

    # When
    result = @patient.birth_date_roc

    # Then: 2000 - 1911 = 89 (ROC year)
    assert_equal "089/12/31", result
  end

  # Test: birth_date_roc getter returns nil when birth_date is nil
  test "birth_date_roc should return nil when birth_date is nil" do
    # Given
    @patient.birth_date = nil

    # When
    result = @patient.birth_date_roc

    # Then
    assert_nil result
  end

  # Test: birth_date_roc= setter converts ROC to AD
  test "birth_date_roc= should convert ROC string to AD date" do
    # Given: ROC date string 079/01/15
    @patient.birth_date_roc = "079/01/15"

    # When & Then: 79 + 1911 = 1990 (AD year)
    assert_equal Date.new(1990, 1, 15), @patient.birth_date
  end

  # Test: birth_date_roc= setter with different date
  test "birth_date_roc= should correctly convert year 89 ROC" do
    # Given: ROC date string 089/12/31
    @patient.birth_date_roc = "089/12/31"

    # When & Then: 89 + 1911 = 2000 (AD year)
    assert_equal Date.new(2000, 12, 31), @patient.birth_date
  end

  # Test: birth_date_roc= setter with leap year
  test "birth_date_roc= should handle leap year correctly" do
    # Given: ROC date string 089/02/29 (year 2000 is a leap year)
    @patient.birth_date_roc = "089/02/29"

    # When & Then
    assert_equal Date.new(2000, 2, 29), @patient.birth_date
  end

  # Test: birth_date_roc= setter with invalid date
  test "birth_date_roc= should set nil for invalid date" do
    # Given: Invalid date string (Feb 30 doesn't exist)
    @patient.birth_date_roc = "089/02/30"

    # When & Then
    assert_nil @patient.birth_date
  end

  # Test: birth_date_roc= setter with blank string
  test "birth_date_roc= should set nil for blank string" do
    # Given
    @patient.birth_date_roc = ""

    # When & Then: Should set nil
    assert_nil @patient.birth_date
  end

  # Test: birth_date_roc= setter with invalid format
  test "birth_date_roc= should return early for invalid format" do
    # Given
    original_date = @patient.birth_date
    @patient.birth_date_roc = "79-01-15"  # Wrong separator

    # When & Then: Should keep original date (returns early because split('/').length != 3)
    assert_equal original_date, @patient.birth_date
  end

  # Test: Round-trip conversion
  test "birth_date_roc round-trip conversion should be consistent" do
    # Given: Set via ROC format
    @patient.birth_date_roc = "079/01/15"

    # When: Get via ROC format
    result = @patient.birth_date_roc

    # Then: Should return the same string
    assert_equal "079/01/15", result
  end

  # Test: Three-digit ROC year formatting
  test "birth_date_roc should format single-digit ROC year with leading zeros" do
    # Given: Patient with birth_date 1915-05-20 (AD) = ROC year 4
    @patient.birth_date = Date.new(1915, 5, 20)

    # When
    result = @patient.birth_date_roc

    # Then: Should format as 004/05/20
    assert_equal "004/05/20", result
  end

  # Test: Edge case - year 1911 (ROC year 0)
  test "birth_date_roc should handle year 1911 as ROC year 0" do
    # Given: Patient with birth_date 1911-01-01 (AD) = ROC year 0
    @patient.birth_date = Date.new(1911, 1, 1)

    # When
    result = @patient.birth_date_roc

    # Then: Should format as 000/01/01
    assert_equal "000/01/01", result
  end

  # ===== Flexible Input Format Tests =====

  # Test: 6-digit pure number (YYMMDD: 730902)
  test "birth_date_roc= should parse 6-digit number as YYMMDD" do
    # Given: Pure 6-digit string 730902 = 73/09/02
    @patient.birth_date_roc = "730902"

    # When & Then: 73 + 1911 = 1984 (AD year)
    assert_equal Date.new(1984, 9, 2), @patient.birth_date
  end

  # Test: 7-digit pure number (YYYMMDD: 0730902)
  test "birth_date_roc= should parse 7-digit number as YYYMMDD" do
    # Given: Pure 7-digit string 0730902 = 073/09/02
    @patient.birth_date_roc = "0730902"

    # When & Then: 073 + 1911 = 1984 (AD year)
    assert_equal Date.new(1984, 9, 2), @patient.birth_date
  end

  # Test: Flexible format without leading zeros (73/9/2)
  test "birth_date_roc= should parse flexible format without leading zeros" do
    # Given: Flexible format 73/9/2
    @patient.birth_date_roc = "73/9/2"

    # When & Then: Normalize to 730902 → 1984-09-02
    assert_equal Date.new(1984, 9, 2), @patient.birth_date
  end

  # Test: Mixed format (73/09/02)
  test "birth_date_roc= should parse mixed format" do
    # Given: Mixed format 73/09/02 (2-digit year with padded month/day)
    @patient.birth_date_roc = "73/09/02"

    # When & Then: Normalize to 730902 → 1984-09-02
    assert_equal Date.new(1984, 9, 2), @patient.birth_date
  end

  # Test: Different date with 6-digit format
  test "birth_date_roc= should correctly parse 6-digit number 891225" do
    # Given: 891225 = 89/12/25 → ROC year 89 = AD year 2000
    @patient.birth_date_roc = "891225"

    # When & Then
    assert_equal Date.new(2000, 12, 25), @patient.birth_date
  end

  # Test: Different date with flexible format
  test "birth_date_roc= should correctly parse flexible format 89/1/1" do
    # Given: 89/1/1
    @patient.birth_date_roc = "89/1/1"

    # When & Then
    assert_equal Date.new(2000, 1, 1), @patient.birth_date
  end

  # Test: Invalid length (5 digits)
  test "birth_date_roc= should set nil for invalid length (5 digits)" do
    # Given: 5-digit string
    @patient.birth_date_roc = "73092"

    # When & Then
    assert_nil @patient.birth_date
  end

  # Test: Invalid length (8 digits)
  test "birth_date_roc= should set nil for invalid length (8 digits)" do
    # Given: 8-digit string
    @patient.birth_date_roc = "07309022"

    # When & Then
    assert_nil @patient.birth_date
  end

  # Test: Invalid date in 6-digit format
  test "birth_date_roc= should set nil for invalid date in 6-digit format" do
    # Given: 730230 = 73/02/30 (Feb 30 doesn't exist)
    @patient.birth_date_roc = "730230"

    # When & Then
    assert_nil @patient.birth_date
  end

  # Test: Single-digit year with 6-digit format
  test "birth_date_roc= should pad single-digit year in 6-digit format" do
    # Given: 030902 = 03/09/02 → ROC year 3 → should pad to 003
    @patient.birth_date_roc = "030902"

    # When & Then: 003 + 1911 = 1914
    assert_equal Date.new(1914, 9, 2), @patient.birth_date
  end

  # Test: Verify round-trip with new format
  test "birth_date_roc round-trip with 6-digit input should be consistent" do
    # Given: Set via 6-digit format
    @patient.birth_date_roc = "730902"

    # When: Get via ROC format
    result = @patient.birth_date_roc

    # Then: Should return standard format
    assert_equal "073/09/02", result
  end
end
