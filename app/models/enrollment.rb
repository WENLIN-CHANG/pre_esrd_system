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

  private

  def enrollment_date_cannot_be_in_future
    return if enrollment_date.blank?

    if enrollment_date > Date.today
      errors.add(:enrollment_date, "cannot be in the future")
    end
  end
end
