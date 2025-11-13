require "test_helper"

class EnrollmentTest < ActiveSupport::TestCase
  def setup
    @patient = patients(:one)
    @current_date = Date.new(2024, 6, 1)
  end

  test "should be valid with valid attributes" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_date: @current_date,
      enrollment_type: :initial
    )
    assert enrollment.valid?
  end

  test "should require enrollment_date" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_type: :initial
    )
    assert_not enrollment.valid?
    assert_includes enrollment.errors[:enrollment_date], "can't be blank"
  end

  test "should require enrollment_type" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_date: @current_date
    )
    assert_not enrollment.valid?
    assert_includes enrollment.errors[:enrollment_type], "can't be blank"
  end

  test "should not allow future enrollment_date" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_date: Date.today + 1.day,
      enrollment_type: :initial
    )
    assert_not enrollment.valid?
    assert_includes enrollment.errors[:enrollment_date], "cannot be in the future"
  end

  test "should allow today as enrollment_date" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_date: Date.today,
      enrollment_type: :initial
    )
    assert enrollment.valid?
  end

  test "should allow past enrollment_date" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_date: Date.today - 30.days,
      enrollment_type: :initial
    )
    assert enrollment.valid?
  end

  test "should belong to patient" do
    enrollment = Enrollment.new(
      enrollment_date: @current_date,
      enrollment_type: :initial
    )
    assert_not enrollment.valid?
    assert_includes enrollment.errors[:patient], "must exist"
  end

  test "should be associated with patient" do
    enrollment = @patient.enrollments.create!(
      enrollment_date: @current_date,
      enrollment_type: :initial
    )
    assert_equal @patient, enrollment.patient
  end

  test "should have annual enum value" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_date: @current_date,
      enrollment_type: :annual
    )
    assert enrollment.annual?
    assert_not enrollment.followup?
    assert_not enrollment.initial?
  end

  test "should have followup enum value" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_date: @current_date,
      enrollment_type: :followup
    )
    assert enrollment.followup?
    assert_not enrollment.annual?
    assert_not enrollment.initial?
  end

  test "should have initial enum value" do
    enrollment = Enrollment.new(
      patient: @patient,
      enrollment_date: @current_date,
      enrollment_type: :initial
    )
    assert enrollment.initial?
    assert_not enrollment.annual?
    assert_not enrollment.followup?
  end

  test "should allow changing enrollment_type" do
    enrollment = @patient.enrollments.create!(
      enrollment_date: @current_date,
      enrollment_type: :initial
    )

    enrollment.enrollment_type = :followup
    assert enrollment.save
    assert enrollment.followup?
  end

  test "should retrieve enrollments by type using enum scopes" do
    @patient.enrollments.destroy_all

    @patient.enrollments.create!(enrollment_date: @current_date, enrollment_type: :initial)
    @patient.enrollments.create!(enrollment_date: @current_date - 1.day, enrollment_type: :annual)
    @patient.enrollments.create!(enrollment_date: @current_date - 2.days, enrollment_type: :followup)

    assert_equal 1, @patient.enrollments.initial.count
    assert_equal 1, @patient.enrollments.annual.count
    assert_equal 1, @patient.enrollments.followup.count
  end

  test "recent scope should order by enrollment_date desc" do
    @patient.enrollments.destroy_all

    e1 = @patient.enrollments.create!(enrollment_date: @current_date - 10.days, enrollment_type: :initial)
    e2 = @patient.enrollments.create!(enrollment_date: @current_date - 5.days, enrollment_type: :followup)
    e3 = @patient.enrollments.create!(enrollment_date: @current_date - 1.day, enrollment_type: :annual)

    recent = @patient.enrollments.recent
    assert_equal e3.id, recent.first.id
    assert_equal e2.id, recent.second.id
    assert_equal e1.id, recent.third.id
  end
end
