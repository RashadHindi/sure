# Gold and silver prices per gram, read from Sure's exchange rates. Sure knows
# gold (XAU) and silver (XAG) as currencies quoted per troy ounce, so the
# configured exchange-rate provider downloads and stores them like any other
# pair, with a price for every day.
#
# `price_on` only reads stored rates, so pages never wait on a provider;
# `import` downloads them, from a job or a sync.
class Zakat::MetalPrices
  TROY_OUNCE_GRAMS = BigDecimal("31.1034768")
  CODES = { "gold" => "XAU", "silver" => "XAG" }.freeze

  # A price per gram of the pure metal, and where it came from.
  Price = Data.define(:per_gram, :currency, :date, :source) do
    def manual? = source == :manual
  end

  def initialize(currency)
    @currency = currency
  end

  # The latest stored price on or before the date, else the earliest after it.
  def price_on(metal, date)
    rate = ExchangeRate.find_stored_rate(from: code(metal), to: currency, date: date)
    return unless rate

    Price.new(per_gram: rate.rate / TROY_OUNCE_GRAMS, currency: currency, date: rate.date, source: :market)
  end

  # Price per gram for every day from start_date to end_date, each day taking
  # the latest stored price on or before it. Days before the first stored
  # price take the first one.
  def daily(metal, start_date:, end_date:)
    rates = ExchangeRate
      .where("exchange_rates.rate > 0")
      .where(from_currency: code(metal), to_currency: currency, date: ..end_date)
      .order(:date)
      .pluck(:date, :rate)
    return {} if rates.empty?

    index = 0
    current = rates.first.last
    (start_date..end_date).index_with do |day|
      while index < rates.size && rates[index].first <= day
        current = rates[index].last
        index += 1
      end
      current / TROY_OUNCE_GRAMS
    end
  end

  # Downloads and stores prices from the configured exchange-rate provider.
  # Returns the number of days stored.
  def import(metal, start_date:, end_date: Date.current)
    ExchangeRate.import_provider_rates(from: code(metal), to: currency, start_date: start_date, end_date: end_date)
  end

  private
    attr_reader :currency

    def code(metal)
      CODES.fetch(metal.to_s)
    end
end
