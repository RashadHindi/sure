class ZakatProfile < ApplicationRecord
  belongs_to :user

  validates :methodology, inclusion: { in: Zakat::Methodology::KEYS }
  validates :year_basis, inclusion: { in: Zakat::Methodology::YEARS.keys }

  def methodology_rules
    Zakat::Methodology.for(methodology, year_basis: year_basis)
  end
end
