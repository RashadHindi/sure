# The threshold: the value of 85 g of pure (24k) gold. `amount` is nil when
# no gold price is known. `price_source` is :manual for a price the user
# gave, else :market for a price stored by the exchange-rate provider.
Zakat::Nisab = Data.define(:amount, :grams, :price_per_gram, :price_date, :price_source, :rule_id) do
  def configured? = amount.present?
end
