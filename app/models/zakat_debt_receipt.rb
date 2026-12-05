# A repayment received on a doubtful debt (money owed to the user that was not
# counted yearly). Per IIFA Resolution 1 (1/2) zakat for one year is due on it.
class ZakatDebtReceipt < ApplicationRecord
  belongs_to :user
  belongs_to :account

  validates :amount, numericality: { greater_than: 0 }
  validates :currency, :received_on, presence: true
end
