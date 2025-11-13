class Enrollment < ApplicationRecord
  # Associations
  belongs_to :patient

  # Enums
  enum :enrollment_type, { annual: 0, followup: 1, initial: 2 }

  # Validations
  validates :enrollment_date, presence: true
  validates :enrollment_type, presence: true
  validate :enrollment_date_cannot_be_in_future

  # Scopes
  scope :recent, -> { order(enrollment_date: :desc) }

  def self.type_to_chinese(type)
    {
      'initial' => '新收案',
      'annual' => '年度',
      'followup' => '複診'
    }[type.to_s] || '無'
  end

  def type_chinese
    self.class.type_to_chinese(enrollment_type)
  end

  private

  def enrollment_date_cannot_be_in_future
    return if enrollment_date.blank?

    if enrollment_date > Date.today
      errors.add(:enrollment_date, "cannot be in the future")
    end
  end
end
