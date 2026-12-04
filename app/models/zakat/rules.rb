# What each account category means for Zakat, and the rule behind it. Rule IDs
# are the keys of config/zakat/sources.yml and of the zakat.rules locale entries.
module Zakat::Rules
  CATEGORIES = {
    "cash" => { kind: :included, rule_id: "asset-cash" },
    "gold_silver" => { kind: :included, rule_id: "gold-silver-savings", by_weight: true },
    "jewelry_excess" => { kind: :included, rule_id: "jewelry-excess-included", by_weight: true },
    "jewelry_worn" => { kind: :excluded, rule_id: "jewelry-worn-exempt", by_weight: true },
    "gems" => { kind: :excluded, rule_id: "gems-exempt" },
    "trade_goods" => { kind: :included, rule_id: "trade-goods" },
    "property_for_sale" => { kind: :included, rule_id: "property-for-sale" },
    "home" => { kind: :excluded, rule_id: "home-exempt" },
    "rental_property" => { kind: :excluded, rule_id: "rental-property-exempt" },
    "land_savings" => { kind: :excluded, rule_id: "land-savings-exempt" },
    "personal_use" => { kind: :excluded, rule_id: "personal-use-exempt" },
    "unsupported" => { kind: :unsupported, rule_id: "not-supported-yet" },
    "excluded" => { kind: :excluded, rule_id: "user-excluded" }
  }.freeze

  NISAB = "nisab-gold-85g"
  HAWL = "hawl-zakat-day"
  HAWL_CHECK = "hawl-history-check"
  RATE = "rate-2-5"
  COMBINE = "combine-and-convert"
  INTEREST = "interest-excluded"
  DEBTS = "debts-not-deducted"
  UNCLASSIFIED = "needs-classification"
  MISSING_RATE = "missing-exchange-rate"

  METALS = %w[gold silver].freeze

  class << self
    def for(category)
      CATEGORIES.fetch(category.to_s)
    end

    def categories
      CATEGORIES.keys
    end

    def by_weight?(category)
      CATEGORIES.dig(category.to_s, :by_weight) || false
    end

    def explanation(rule_id, **vars)
      I18n.t("zakat.rules.#{rule_id}", **vars)
    end
  end
end
