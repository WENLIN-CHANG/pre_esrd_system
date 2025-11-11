class Patient < ApplicationRecord
  # Associations
  has_many :enrollments, dependent: :restrict_with_error

  # Validations
  validates :medical_record_number, presence: true, uniqueness: true
  validates :name, presence: true

  # Scopes
  scope :search, ->(query) {
    return all if query.blank?

    where("name ILIKE ? OR medical_record_number ILIKE ?", "%#{query}%", "%#{query}%")
  }

  # Instance methods
  def latest_enrollment
    enrollments.order(enrollment_date: :desc).first
  end

  def suggested_next_enrollment_type
    # Find most recent annual enrollment
    last_annual = enrollments.where(enrollment_type: :annual).order(enrollment_date: :desc).first
    return :annual if last_annual.nil?

    # Calculate days since last annual enrollment
    days_since_annual = (Date.today - last_annual.enrollment_date).to_i
    days_since_annual < 365 ? :followup : :annual
  end
end
