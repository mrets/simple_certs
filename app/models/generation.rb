class Generation < ApplicationRecord
  belongs_to :generator
  has_one :certificate

  scope :for_organization, ->(org) { joins(:generator).where(generators: { organization_id: org.id }) }

  after_create :issue_certificate

  validates :start_date, presence: true
  validates :end_date, presence: true
  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }

  validate :start_date_is_less_than_end_date
  validate :start_date_is_not_in_the_future
  validate :end_date_is_not_in_the_future
  validate :dates_are_contiguous_with_previous_generation, on: :create

  def issue_certificate
    # generations can only have one certificate, never replace an existing one
    return if certificate.present?

    self.certificate = Certificate.new(
      quantity: self.quantity,
      generator: self.generator
    )
  end

  def start_date_is_less_than_end_date
    return if start_date.nil? || end_date.nil?

    if start_date > end_date
      errors.add(:base, "start date #{start_date} is not less the than end date #{end_date}")
    end
  end

  def start_date_is_not_in_the_future
    return if start_date.nil?

    if start_date > Date.today
      errors.add(:base, "start date #{start_date} is in the future")
    end
  end

  def end_date_is_not_in_the_future
    return if end_date.nil?

    if end_date > Date.today
      errors.add(:base, "end date #{end_date} is in the future")
    end
  end

  # there can be no gaps or overlap between generations from the same generator
  def dates_are_contiguous_with_previous_generation
    return if start_date.nil? || generator.nil?

    latest_end_date = generator.generations.maximum(:end_date)
    return if latest_end_date.nil?

    expected_start_date = latest_end_date + 1.day
    return if start_date == expected_start_date

    errors.add(:start_date, "must be #{expected_start_date} (the day after this generator's latest generation ended on #{latest_end_date})")
  end
end
