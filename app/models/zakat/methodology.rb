# The rule set a user follows. "general" is for users who follow no specific
# school: contemporary IIFA resolutions, the majority (jumhur) view where the
# schools differ, al-Qaradawi's gold nisab and AAOIFI's debt rule.
class Zakat::Methodology
  GOLD_NISAB_GRAMS = 85

  YEARS = {
    "lunar" => { days: 354, rate: BigDecimal("0.025") },
    "solar" => { days: 365, rate: BigDecimal("0.02577") }
  }.freeze

  KEYS = %w[general].freeze

  attr_reader :key, :year_basis

  def self.for(key, year_basis: "lunar")
    raise ArgumentError, "Unknown zakat methodology #{key}" unless KEYS.include?(key.to_s)
    new(key.to_s, year_basis: year_basis.to_s)
  end

  def initialize(key, year_basis:)
    @key = key
    @year_basis = YEARS.key?(year_basis) ? year_basis : "lunar"
  end

  def nisab_grams = GOLD_NISAB_GRAMS
  def nisab_metal = "gold"
  def nisab_source = "qaradawi_nisab"

  def rate = YEARS.dig(year_basis, :rate)
  def hawl_days = YEARS.dig(year_basis, :days)
  def rate_source = year_basis == "solar" ? "aaoifi_35" : "iifa_21"

  # :throughout (majority) resets the hawl on any day below nisab.
  def hawl_continuity = :throughout
  def hawl_source = "jumhur_hawl"

  def personal_jewelry_zakatable? = false

  # Long-term debts reduce wealth by the instalments due in the next 12 months.
  def long_term_debt_months = 12
  def debt_source = "aaoifi_35"
end
