# How one account counts toward zakat. Assets are counted (fully or by a
# percentage) or exempt; liabilities are deducted fully, by their next year of
# instalments, or not at all.
class Zakat::Treatment
  ASSET_TREATMENTS = {
    "cash" => { source: "iifa_21" },
    "crypto" => { source: "iifa_237" },
    "shares_trading" => { source: "iifa_28_121" },
    "shares_long_term" => { source: "iifa_28_121" },
    "trade_goods" => { source: "aaoifi_35" },
    "gold_investment" => { source: "jumhur_jewelry" },
    "personal_jewelry" => { source: "jumhur_jewelry" },
    "receivable" => { source: "iifa_1" },
    "retirement_locked" => { source: "iifa_143" },
    "rental_property" => { source: "iifa_2" },
    "personal_use" => { source: "personal_use" },
    "not_mine" => { source: nil }
  }.freeze

  LIABILITY_TREATMENTS = {
    "debt_current" => { source: "aaoifi_35" },
    "debt_long_term" => { source: "aaoifi_35" },
    "debt_ignored" => { source: nil }
  }.freeze

  ALL = ASSET_TREATMENTS.merge(LIABILITY_TREATMENTS).freeze

  RETIREMENT_SUBTYPES = %w[401k roth_401k 403b 457b tsp ira roth_ira sep_ira simple_ira pension rrsp lira sipp superannuation].freeze

  NAME_HINTS = [
    [ /jewel|necklace|ring|bracelet|حلي|ذهب للزينة/i, "personal_jewelry" ],
    [ /gold|silver|bullion|xau|ذهب|فضة/i, "gold_investment" ],
    [ /loan to|lent to|owed|owes me|iou|receivable|دين لي|سلفة/i, "receivable" ],
    [ /pension|retire|\b40[13]\s*\(?[kb]\)?|\b457\s*\(?b\)?|\b(roth|sep|simple)?\s*ira\b|\brrsp\b|\bsipp\b|superannuation|تقاعد/i, "retirement_locked" ],
    [ /rental|rent\b|إيجار/i, "rental_property" ],
    [ /for sale|flip|inventory|stock in trade|للبيع/i, "trade_goods" ]
  ].freeze

  def self.options_for(account)
    account.liability? ? LIABILITY_TREATMENTS.keys : ASSET_TREATMENTS.keys
  end

  def self.default_for(account)
    return default_liability_for(account) if account.liability?

    hinted = NAME_HINTS.find { |pattern, _| account.name.to_s.match?(pattern) }&.last

    case account.accountable_type
    when "Depository" then "cash"
    when "Crypto" then "crypto"
    when "Investment"
      account.subtype.to_s.in?(RETIREMENT_SUBTYPES) ? "retirement_locked" : (hinted || "shares_trading")
    when "Property" then hinted.in?(%w[rental_property trade_goods]) ? hinted : "personal_use"
    when "Vehicle" then hinted == "trade_goods" ? "trade_goods" : "personal_use"
    else hinted || "personal_use"
    end
  end

  def self.default_liability_for(account)
    account.accountable_type == "Loan" ? "debt_long_term" : "debt_current"
  end

  def self.source_for(treatment)
    ALL.dig(treatment, :source)
  end
end
