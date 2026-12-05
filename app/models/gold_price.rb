# Daily gold price per gram in USD, used to value the gold nisab on each day of
# a hawl. Prices come from Yahoo Finance (COMEX gold futures, GC=F) with a
# spot-price fallback for today, and are cached here so history is fetched once.
class GoldPrice < ApplicationRecord
  GRAMS_PER_TROY_OUNCE = BigDecimal("31.1034768")
  YAHOO_SYMBOL = "GC=F".freeze
  SPOT_URL = "https://api.gold-api.com/price/XAU".freeze
  PUBLIC_CHART_URL = "https://query1.finance.yahoo.com/v8/finance/chart/GC=F".freeze

  validates :date, presence: true, uniqueness: true
  validates :price_per_gram_usd, numericality: { greater_than: 0 }

  class << self
    # { date => USD per gram } for every day in the range, carrying the last
    # known price over weekends, holidays and days the providers miss.
    def daily_usd_series(start_date:, end_date:)
      ensure_fetched(start_date: start_date, end_date: end_date)

      known = where(date: start_date..end_date).order(:date).pluck(:date, :price_per_gram_usd).to_h
      last = where(date: ...start_date).order(date: :desc).pick(:price_per_gram_usd)
      last ||= known.values.first

      (start_date..end_date).each_with_object({}) do |date, series|
        last = known[date] if known.key?(date)
        series[date] = last if last
      end
    end

    def latest
      order(date: :desc).first
    end

    def ensure_fetched(start_date:, end_date:)
      earliest, latest_date = pick(Arel.sql("MIN(date)"), Arel.sql("MAX(date)"))
      history_missing = earliest.nil? || earliest > start_date + 5
      recent_missing = latest_date.nil? || latest_date < end_date - 3

      return unless history_missing || recent_missing

      # Page loads call this too, so a failing provider is retried at most hourly.
      Rails.cache.fetch([ "gold_price_fetch", start_date, end_date ], expires_in: 1.hour) do
        fetch_history(start_date: start_date, end_date: end_date)
        fetch_spot if (maximum(:date) || Date.new(0)) < end_date - 3
        true
      end
    end

    def fetch_history(start_date:, end_date:)
      end_date = [ end_date, Date.current ].min
      rows = history_from_provider(start_date, end_date).presence || history_from_public_chart(start_date, end_date)
      upsert_all(rows, unique_by: :date) if rows.present?
    end

    def history_from_provider(start_date, end_date)
      provider = Provider::Registry.get_provider(:yahoo_finance)
      response = provider&.fetch_security_prices(symbol: YAHOO_SYMBOL, start_date: start_date, end_date: end_date)
      return log_failure("yahoo_finance", response&.error) unless response&.success?

      response.data.filter_map do |price|
        next unless price.currency.to_s.upcase == "USD" && price.price.to_d.positive?
        row(price.date, price.price.to_d / GRAMS_PER_TROY_OUNCE, "yahoo_finance")
      end
    rescue StandardError => e
      log_failure("yahoo_finance", e)
    end

    # Yahoo's public chart endpoint serves daily closes without the session
    # crumb the securities provider uses, so gold history survives when that
    # provider is rate limited or unauthenticated.
    def history_from_public_chart(start_date, end_date)
      response = Faraday.new(request: { timeout: 15, open_timeout: 5 }, headers: { "User-Agent" => "Mozilla/5.0" })
                        .get(PUBLIC_CHART_URL, period1: start_date.to_time.to_i, period2: (end_date + 1).to_time.to_i, interval: "1d")
      return log_failure("yahoo_public_chart", "HTTP #{response.status}") unless response.success?

      chart = JSON.parse(response.body).dig("chart", "result", 0) || {}
      return log_failure("yahoo_public_chart", "unexpected currency") unless chart.dig("meta", "currency") == "USD"

      closes = chart.dig("indicators", "quote", 0, "close") || []
      zone = ActiveSupport::TimeZone[chart.dig("meta", "exchangeTimezoneName").to_s] || Time.zone
      (chart["timestamp"] || []).each_with_index.filter_map do |timestamp, index|
        close = closes[index]
        next unless close&.positive?
        row(zone.at(timestamp).to_date, close.to_d / GRAMS_PER_TROY_OUNCE, "yahoo_finance")
      end
    rescue StandardError => e
      log_failure("yahoo_public_chart", e)
    end

    def fetch_spot
      response = Faraday.new(request: { timeout: 10, open_timeout: 5 }).get(SPOT_URL)
      return log_failure("gold_api", "HTTP #{response.status}") unless response.success?

      ounce_price = JSON.parse(response.body)["price"].to_d
      return unless ounce_price.positive?

      upsert_all([ row(Date.current, ounce_price / GRAMS_PER_TROY_OUNCE, "gold_api") ], unique_by: :date)
    rescue StandardError => e
      log_failure("gold_api", e)
    end

    private
      def row(date, per_gram, source)
        now = Time.current
        { date: date, price_per_gram_usd: per_gram.round(6), source: source, created_at: now, updated_at: now }
      end

      def log_failure(source, error)
        Rails.logger.warn("[GoldPrice] #{source} fetch failed: #{error}")
        nil
      end
  end
end
