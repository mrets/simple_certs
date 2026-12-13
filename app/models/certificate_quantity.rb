class CertificateQuantity < ApplicationRecord
  belongs_to :certificate
  belongs_to :account
  belongs_to :to_organization, class_name: "Organization", foreign_key: "to_organization_id", optional: true

  validates :quantity, numericality: { only_integer: true, greater_than: 0 }

  # split quantities must always add up to the total quantity of the certificate
  def split(quantity)
    transaction do
      unless status == "active"
        errors.add(:status, "must be active to split")
        raise ActiveRecord::RecordInvalid, self
      end

      unless quantity.between?(1, self.quantity - 1)
        errors.add(:quantity, "split amount must be between 1 and #{self.quantity - 1}")
        raise ActiveRecord::RecordInvalid, self
      end

      self.class.create!(certificate: certificate, account: account, quantity: self.quantity - quantity, status: "active")
      update!(quantity: quantity)

      unless certificate.certificate_quantities.sum(:quantity) == certificate.quantity
        errors.add(:quantity, "split must conserve the certificate's total quantity")
        raise ActiveRecord::RecordInvalid, self
      end
    end
  end

  def retire
    update(status: "retired")
  end
end
