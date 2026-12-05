# The rule set a user follows.
#
# "general" is for users who follow no specific school: contemporary IIFA
# resolutions, the majority (jumhur) view where the schools differ,
# al-Qaradawi's gold nisab and AAOIFI's debt rule.
#
# "hanafi" follows the Hanafi school where it differs: nisab of 20 mithqal of
# gold, checked only at the start and end of the year; worn jewelry is
# zakatable; a repaid doubtful debt joins the user's money instead of owing a
# year of zakat of its own; zakat still unpaid from an earlier zakat date is a
# debt and is subtracted. Sources: docs/zakat/research-notes.md §13.
#
# "maliki" follows the Maliki school: gold nisab of 85 g held all year, worn
# jewelry exempt, a debt subtracted only by what the user's belongings (home,
# car, personal items, rental property, money lent) can't cover (long-term loans
# by the next 12 months of instalments, as the user chose), unpaid zakat
# subtracted in full, and money lent owes one year of zakat once repaid instead
# of being counted every year. Sources: docs/zakat/research-notes.md §16.
#
# "shafii" follows the Shafi'i school: gold nisab of 85 g held all year (as the
# general method), worn jewelry exempt, debts the user owes don't reduce zakat,
# and a repaid doubtful debt owes zakat for every year it was owed. Sources:
# docs/zakat/research-notes.md §14.
#
# "hanbali" follows the Hanbali school: gold nisab of 85 g held all year (as the
# general method; the user chose gold over silver), worn jewelry exempt, debts
# subtracted (long-term loans by the next 12 months of instalments, as the user
# chose, where the school's texts subtract the whole debt), unpaid zakat from an
# earlier zakat date subtracted as a debt, and a repaid doubtful debt owes zakat
# for every year it was owed. Sources: docs/zakat/research-notes.md §15.
class Zakat::Methodology
  GOLD_NISAB_GRAMS = 85
  # 20 mithqal at the Hanafi weight of 4.374 g.
  HANAFI_GOLD_NISAB_GRAMS = BigDecimal("87.48")

  YEARS = {
    "lunar" => { days: 354, rate: BigDecimal("0.025") },
    "solar" => { days: 365, rate: BigDecimal("0.02577") }
  }.freeze

  SCHOOLS = {
    "general" => {
      nisab_grams: GOLD_NISAB_GRAMS,
      nisab_source: "qaradawi_nisab",
      # Resets the hawl on any day below nisab.
      hawl_continuity: :throughout,
      hawl_source: "jumhur_hawl",
      new_wealth_source: "tajil",
      debt_source: "aaoifi_35",
      deduct_debts: true,
      debts_offset_by_belongings: false,
      personal_jewelry_zakatable: false,
      # Money owed by a debtor who can pay is counted every year.
      receivables_counted_yearly: true,
      # A doubtful debt owes one year of zakat once it is repaid (IIFA Res. 1).
      debt_receipt_zakat: :one_year,
      # Zakat left unpaid from an earlier zakat date stays owed but isn't subtracted from wealth.
      deduct_unpaid_zakat: false,
      unpaid_zakat_source: nil,
      treatment_sources: {},
      treatment_rules: {}
    },
    "hanafi" => {
      nisab_grams: HANAFI_GOLD_NISAB_GRAMS,
      nisab_source: "hanafi_nisab",
      # Nisab is needed only on the first and last day; the hawl breaks only if wealth is lost entirely.
      hawl_continuity: :start_and_end,
      hawl_source: "hanafi_hawl",
      new_wealth_source: "hanafi_new_wealth",
      debt_source: "hanafi_debts",
      deduct_debts: true,
      debts_offset_by_belongings: false,
      personal_jewelry_zakatable: true,
      receivables_counted_yearly: true,
      # A repaid doubtful debt is zakated with the user's other money on the next zakat date.
      debt_receipt_zakat: :none,
      # Unpaid zakat from an earlier zakat date is a debt owed to the poor, so it is subtracted until paid.
      deduct_unpaid_zakat: true,
      unpaid_zakat_source: "hanafi_unpaid_zakat",
      treatment_sources: {
        "personal_jewelry" => "hanafi_jewelry",
        "gold_investment" => "hanafi_jewelry",
        "receivable" => "hanafi_receivables",
        "debt_current" => "hanafi_debts",
        "debt_long_term" => "hanafi_debts"
      },
      treatment_rules: {
        "personal_jewelry" => "personal_jewelry_zakatable",
        "receivable" => "receivable_hanafi"
      }
    },
    "maliki" => {
      nisab_grams: GOLD_NISAB_GRAMS,
      nisab_source: "maliki_nisab",
      hawl_continuity: :throughout,
      hawl_source: "jumhur_hawl",
      new_wealth_source: "maliki_new_wealth",
      debt_source: "maliki_debts",
      deduct_debts: true,
      # A debt is first set against belongings that would be sold to repay it; only the rest is subtracted.
      debts_offset_by_belongings: true,
      personal_jewelry_zakatable: false,
      # Money lent isn't counted each year; once repaid it owes one year of zakat, whether or not the debtor could pay.
      receivables_counted_yearly: false,
      debt_receipt_zakat: :one_year,
      # A debt of zakat is subtracted in full, even when belongings could pay it (Ibn al-Qasim).
      deduct_unpaid_zakat: true,
      unpaid_zakat_source: "maliki_unpaid_zakat",
      treatment_sources: {
        "personal_jewelry" => "maliki_jewelry",
        "receivable" => "maliki_receivables",
        "personal_use" => "maliki_debts",
        "rental_property" => "maliki_debts",
        "debt_current" => "maliki_debts"
      },
      treatment_rules: {
        "personal_jewelry" => "personal_jewelry_maliki",
        "receivable" => "receivable_maliki",
        "personal_use" => "personal_use_maliki",
        "rental_property" => "rental_property_maliki",
        "debt_current" => "debt_current_maliki",
        "debt_long_term" => "debt_long_term_maliki"
      }
    },
    "shafii" => {
      nisab_grams: GOLD_NISAB_GRAMS,
      nisab_source: "shafii_nisab",
      hawl_continuity: :throughout,
      hawl_source: "jumhur_hawl",
      new_wealth_source: "tajil",
      debt_source: "shafii_debts",
      # Debts don't cancel or reduce zakat (the strongest Shafi'i position, Mughni al-Muhtaj).
      deduct_debts: false,
      debts_offset_by_belongings: false,
      personal_jewelry_zakatable: false,
      receivables_counted_yearly: true,
      # Once repaid, a doubtful debt owes zakat for every full year it was owed.
      debt_receipt_zakat: :every_year,
      # Like other debts, unpaid zakat isn't subtracted; it stays owed.
      deduct_unpaid_zakat: false,
      unpaid_zakat_source: nil,
      treatment_sources: {
        "cash" => "shafii_paper_money",
        "personal_jewelry" => "shafii_jewelry",
        "receivable" => "shafii_receivables",
        "debt_current" => "shafii_debts",
        "debt_long_term" => "shafii_debts"
      },
      treatment_rules: {
        "personal_jewelry" => "personal_jewelry_shafii",
        "receivable" => "receivable_shafii",
        "debt_current" => "debt_not_deducted",
        "debt_long_term" => "debt_not_deducted"
      }
    },
    "hanbali" => {
      nisab_grams: GOLD_NISAB_GRAMS,
      nisab_source: "hanbali_nisab",
      hawl_continuity: :throughout,
      hawl_source: "jumhur_hawl",
      new_wealth_source: "tajil",
      debt_source: "hanbali_debts",
      deduct_debts: true,
      debts_offset_by_belongings: false,
      personal_jewelry_zakatable: false,
      receivables_counted_yearly: true,
      # Once repaid, a doubtful debt owes zakat for all the years it was owed.
      debt_receipt_zakat: :every_year,
      # Zakat owed to Allah is a debt like any other, so it is subtracted until paid.
      deduct_unpaid_zakat: true,
      unpaid_zakat_source: "hanbali_unpaid_zakat",
      treatment_sources: {
        "personal_jewelry" => "hanbali_jewelry",
        "receivable" => "hanbali_receivables",
        "debt_current" => "hanbali_debts"
      },
      treatment_rules: {
        "personal_jewelry" => "personal_jewelry_hanbali",
        "receivable" => "receivable_hanbali"
      }
    }
  }.freeze

  KEYS = SCHOOLS.keys.freeze

  attr_reader :key, :year_basis

  def self.for(key, year_basis: "lunar")
    raise ArgumentError, "Unknown zakat methodology #{key}" unless KEYS.include?(key.to_s)
    new(key.to_s, year_basis: year_basis.to_s)
  end

  def initialize(key, year_basis:)
    @key = key
    @year_basis = YEARS.key?(year_basis) ? year_basis : "lunar"
  end

  def nisab_grams = school[:nisab_grams]
  def nisab_grams_label = ActiveSupport::NumberHelper.number_to_rounded(nisab_grams, precision: 2, strip_insignificant_zeros: true)
  def nisab_metal = "gold"
  def nisab_source = school[:nisab_source]

  def rate = YEARS.dig(year_basis, :rate)
  def hawl_days = YEARS.dig(year_basis, :days)
  def rate_source = year_basis == "solar" ? "aaoifi_35" : "iifa_21"

  def hawl_continuity = school[:hawl_continuity]
  def hawl_source = school[:hawl_source]
  def new_wealth_source = school[:new_wealth_source]

  def deduct_debts? = school[:deduct_debts]
  def debts_offset_by_belongings? = school[:debts_offset_by_belongings]
  def personal_jewelry_zakatable? = school[:personal_jewelry_zakatable]
  def receivables_counted_yearly? = school[:receivables_counted_yearly]
  # The locale key for repayments that owe zakat: every repaid loan under a method that
  # doesn't count loans yearly, otherwise repaid doubtful debts by how many years they owe.
  def receipt_key = receivables_counted_yearly? ? debt_receipt_zakat.to_s : "on_repayment"
  # :one_year, :every_year or :none: the zakat a doubtful debt owes once repaid.
  def debt_receipt_zakat = school[:debt_receipt_zakat]
  def zakat_on_debt_receipts? = debt_receipt_zakat != :none
  def deduct_unpaid_zakat? = school[:deduct_unpaid_zakat]
  def unpaid_zakat_source = school[:unpaid_zakat_source]

  # Long-term debts reduce wealth by the instalments due in the next 12 months.
  def long_term_debt_months = 12
  def debt_source = school[:debt_source]

  def treatment_source(treatment)
    school[:treatment_sources].fetch(treatment) { Zakat::Treatment.source_for(treatment) }
  end

  # The zakat.treatments locale key that explains how this method counts the treatment.
  def treatment_rule_key(treatment)
    school[:treatment_rules].fetch(treatment, treatment)
  end

  private
    def school = SCHOOLS.fetch(key)
end
