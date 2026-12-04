# Zakat on a family's wealth under one default rule set built from agreed or
# majority rulings. See docs/zakat.md for the rules, sources and limits.
module Zakat
  NISAB_GOLD_GRAMS = 85
  RATE = BigDecimal("0.025")
  HAWL_DAYS = 354

  # How far back the hawl check reads balance history before the Zakat day.
  HAWL_LOOKBACK_DAYS = HAWL_DAYS + 46

  # The inputs only the user can give. ZakatProfile answers the same methods.
  # Gold and silver prices are optional: without them the market prices
  # stored by Sure's exchange-rate provider are used.
  Settings = Data.define(
    :zakat_date,
    :gold_price_per_gram,
    :silver_price_per_gram,
    :metal_price_currency,
    :metal_price_date,
    :interest_category_id
  ) do
    def initialize(zakat_date: nil, gold_price_per_gram: nil, silver_price_per_gram: nil,
                   metal_price_currency: nil, metal_price_date: nil, interest_category_id: nil)
      super
    end
  end

  # The purpose of one account, which Sure does not know. ZakatAccountSetting
  # answers the same methods.
  AccountSetting = Data.define(:category, :metal, :weight_grams, :purity) do
    def initialize(category:, metal: nil, weight_grams: nil, purity: nil)
      super
    end
  end
end
