# One account's part in the result. `kind` is :included, :excluded,
# :unsupported or :info; `included_amount` is what counts toward Zakat.
Zakat::LineItem = Data.define(
  :account_id,
  :account_name,
  :kind,
  :category,
  :value,
  :included_amount,
  :rule_id,
  :explanation
) do
  def included? = kind == :included
end
