class Patient < ApplicationRecord
  # Associations
  has_many :enrollments, dependent: :destroy

  # Validations
  validates :medical_record_number, presence: true, uniqueness: true
  validates :name, presence: true
  validates :national_id, presence: true
  validates :birth_date, presence: true

  # Scopes
  scope :search, ->(query) {
    return all if query.blank?

    where("name ILIKE ? OR medical_record_number ILIKE ?", "%#{query}%", "%#{query}%")
  }

  # Instance methods
  def birth_date_roc
    return nil if birth_date.nil?
    roc_year = birth_date.year - 1911
    format("%03d/%02d/%02d", roc_year, birth_date.month, birth_date.day)
  end

  def birth_date_roc=(roc_string)
    if roc_string.blank?
      self.birth_date = nil
      return
    end

    # Check if input contains slashes
    if roc_string.include?('/')
      # Parse slash-separated format (supports 73/9/2, 073/09/02, etc.)
      parts = roc_string.split('/')
      if parts.length != 3
        self.birth_date = nil
        return
      end
      roc_year = parts[0].to_i
      month = parts[1].to_i
      day = parts[2].to_i
    else
      # Parse pure digit format (supports 730902, 0730902)
      digits = roc_string.gsub(/\D/, '')
      roc_year, month, day = case digits.length
      when 6  # YYMMDD: 730902
        [digits[0, 2].to_i, digits[2, 2].to_i, digits[4, 2].to_i]
      when 7  # YYYMMDD: 0730902
        [digits[0, 3].to_i, digits[3, 2].to_i, digits[5, 2].to_i]
      else
        # Invalid length
        self.birth_date = nil
        return
      end
    end

    # Pad year to 3 digits: 73 → 073
    roc_year = format("%03d", roc_year).to_i

    # Convert to AD
    ad_year = roc_year + 1911
    self.birth_date = Date.new(ad_year, month, day)
  rescue ArgumentError
    # Invalid date, let validation handle it
    self.birth_date = nil
  end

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
