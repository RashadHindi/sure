require "test_helper"

class GoldPriceTest < ActiveSupport::TestCase
  test "daily series carries the last price over days without a quote" do
    GoldPrice.stubs(:ensure_fetched)
    GoldPrice.create!(date: Date.new(2026, 1, 2), price_per_gram_usd: 100)
    GoldPrice.create!(date: Date.new(2026, 1, 5), price_per_gram_usd: 110)

    series = GoldPrice.daily_usd_series(start_date: Date.new(2026, 1, 3), end_date: Date.new(2026, 1, 6))

    assert_equal [ 100, 100, 110, 110 ], series.values
  end

  test "falls back to Yahoo's public chart when the securities provider fails" do
    provider = mock
    provider.stubs(:fetch_security_prices).returns(Provider::Response.new(success?: false, data: nil, error: StandardError.new("rate limited")))
    Provider::Registry.stubs(:get_provider).with(:yahoo_finance).returns(provider)
    body = {
      chart: { result: [ {
        meta: { currency: "USD", exchangeTimezoneName: "America/New_York" },
        timestamp: [ Time.utc(2026, 1, 5, 15).to_i ],
        indicators: { quote: [ { close: [ 3110.34768 ] } ] }
      } ] }
    }.to_json
    Faraday::Connection.any_instance.stubs(:get).returns(stub(success?: true, status: 200, body: body))

    GoldPrice.fetch_history(start_date: Date.new(2026, 1, 1), end_date: Date.new(2026, 1, 6))

    assert_in_delta 100, GoldPrice.find_by!(date: Date.new(2026, 1, 5)).price_per_gram_usd, 0.001
  end
end
