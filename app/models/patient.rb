class Patient < ApplicationRecord
  # Associations
  has_many :enrollments, dependent: :destroy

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
    latest = latest_enrollment
    return :initial if latest.nil?

    # Find last initial or annual enrollment (baseline)
    last_baseline = enrollments.where(enrollment_type: [:initial, :annual])
                               .order(enrollment_date: :desc)
                               .first

    # If no baseline exists, suggest initial
    return :initial if last_baseline.nil?

    days_since_baseline = (Date.today - last_baseline.enrollment_date).to_i

    # Count followups since last baseline
    followup_count = enrollments.where(enrollment_type: :followup)
                                .where('enrollment_date > ?', last_baseline.enrollment_date)
                                .count

    # Check if patient qualifies for annual enrollment
    # Requirements: >= 365 days AND >= 3 followups since last baseline
    if days_since_baseline >= 365 && followup_count >= 3
      return :annual
    end

    # Check if patient can do followup
    # Requirement: >= 84 days since last followup
    last_followup = enrollments.where(enrollment_type: :followup)
                               .order(enrollment_date: :desc)
                               .first

    if last_followup.nil?
      # No followup yet, can do followup anytime
      return :followup
    end

    days_since_last_followup = (Date.today - last_followup.enrollment_date).to_i
    return :followup if days_since_last_followup >= 84

    # Too early for any enrollment
    nil
  end
end
