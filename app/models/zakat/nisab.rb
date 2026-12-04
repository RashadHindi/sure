# The threshold: the value of 85 g of pure (24k) gold. `amount` is nil when
# the gold price is unknown or cannot be converted.
Zakat::Nisab = Data.define(:amount, :grams, :price_per_gram, :rule_id) do
  def configured? = amount.present?
end
