class ZakatAccountSetting < ApplicationRecord
  belongs_to :user
  belongs_to :account

  validates :treatment, inclusion: { in: Zakat::Treatment::ALL.keys }
  validates :zakatable_percent, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }, allow_nil: true
  validates :annual_due_amount, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validate :account_visible_to_user
  validate :treatment_matches_classification

  private
    def account_visible_to_user
      return if user.nil? || account.nil?
      errors.add(:account, :invalid) unless user.finance_accounts.exists?(account.id)
    end

    def treatment_matches_classification
      return if account.nil?
      errors.add(:treatment, :inclusion) unless treatment.in?(Zakat::Treatment.options_for(account))
    end
end
