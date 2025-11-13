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
    self.birth_date = self.class.parse_roc_date(roc_string)
  end

  def self.parse_roc_date(roc_string)
    return nil if roc_string.blank?

    roc_year, month, day = if roc_string.include?('/')
      parse_roc_slash_format(roc_string)
    else
      parse_roc_digit_format(roc_string)
    end

    return nil if roc_year.nil?

    convert_roc_to_ad(roc_year, month, day)
  end

  def self.parse_roc_slash_format(string)
    parts = string.split('/')
    return [nil, nil, nil] if parts.length != 3

    [parts[0].to_i, parts[1].to_i, parts[2].to_i]
  end

  def self.parse_roc_digit_format(string)
    digits = string.gsub(/\D/, '')

    case digits.length
    when 6
      [digits[0, 2].to_i, digits[2, 2].to_i, digits[4, 2].to_i]
    when 7
      [digits[0, 3].to_i, digits[3, 2].to_i, digits[5, 2].to_i]
    else
      [nil, nil, nil]
    end
  end

  def self.convert_roc_to_ad(roc_year, month, day)
    roc_year = format("%03d", roc_year).to_i
    ad_year = roc_year + 1911
    Date.new(ad_year, month, day)
  rescue ArgumentError
    nil
  end

  def latest_enrollment
    enrollments.order(enrollment_date: :desc).first
  end

  def latest_enrollment_type_chinese
    latest = latest_enrollment
    return '無' if latest.nil?
    latest.type_chinese
  end

  def suggested_type_chinese
    suggested = suggested_next_enrollment_type
    return '太早' if suggested.nil?
    Enrollment.type_to_chinese(suggested)
  end

  def suggested_next_enrollment_type(current_date = Date.today)
    enrollments_array = enrollments.to_a
    self.class.calculate_next_enrollment_type(enrollments_array, current_date)
  end

  def self.calculate_next_enrollment_type(enrollments_array, current_date)
    return :initial if enrollments_array.empty?

    valid_enrollments = enrollments_array.select { |e| e.enrollment_date.present? }
    return :initial if valid_enrollments.empty?

    baseline_enrollments = valid_enrollments.select { |e| e.initial? || e.annual? }
                                           .sort_by(&:enrollment_date)
                                           .reverse

    last_baseline = baseline_enrollments.first
    return :initial if last_baseline.nil?

    followups_after_baseline = valid_enrollments.select do |e|
      e.followup? && e.enrollment_date > last_baseline.enrollment_date
    end

    if qualifies_for_annual?(last_baseline, followups_after_baseline.size, current_date)
      return :annual
    end

    if can_do_followup?(valid_enrollments, current_date)
      return :followup
    end

    nil
  end

  def self.qualifies_for_annual?(last_baseline, followup_count, current_date)
    days_since_baseline = days_between(last_baseline.enrollment_date, current_date)
    days_since_baseline >= 365 && followup_count >= 3
  end

  def self.can_do_followup?(enrollments_array, current_date)
    followup_enrollments = enrollments_array.select(&:followup?)
                                           .sort_by(&:enrollment_date)
                                           .reverse

    last_followup = followup_enrollments.first
    return true if last_followup.nil?

    days_since_last_followup = days_between(last_followup.enrollment_date, current_date)
    days_since_last_followup >= 84
  end

  def self.days_between(start_date, end_date)
    (end_date - start_date).to_i
  end
end
