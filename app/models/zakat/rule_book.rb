# Every rule the calculator applies, in words, with its source, next to the
# other recognised scholarly views on the same question. The zakat assistant
# answers from this, so the app's rules are read from the same methodology and
# treatment definitions the calculator uses rather than restated by hand.
# Other views come from docs/zakat/research-notes.md.
class Zakat::RuleBook
  View = Data.define(:held_by, :view, :source)
  Rule = Data.define(:key, :topic, :app_rule, :source_key, :other_views)

  OTHER_VIEWS = {
    "nisab" => [
      View.new(held_by: "Muslim World League Fiqh Council (Res. 6, 5th session); Saudi Permanent Committee; Ibn Baz",
               view: "Use the lower of the gold and silver nisabs (595 g of silver), as it is more beneficial to the poor. Today that is the silver nisab, a much lower threshold.",
               source: "https://dorar.net/feqhia/2162"),
      View.new(held_by: "Dar al-Ifta al-Misriyya (Fatwa 8426)",
               view: "Gold nisab of 85 g, measured in 21-karat gold, which is customary in Egypt (a slightly higher threshold than pure gold).",
               source: "https://www.dar-alifta.org/ar/fatwa/details/21692/")
    ],
    "rate_and_year" => [
      View.new(held_by: "Consensus of the schools",
               view: "2.5% (a quarter of a tenth) per lunar year on money and trade goods.",
               source: "https://iifa-aifi.org/en/32294.html"),
      View.new(held_by: "AAOIFI Shari'ah Standard 35",
               view: "Lunar year by default; 2.577% if a solar year is used.",
               source: "https://islamicmarkets.com/publications/zakah-scope-of-standard")
    ],
    "hawl_continuity" => [
      View.new(held_by: "Hanafi school",
               view: "Nisab is checked only at the start and end of the year. A dip below nisab during the year does not restart it, unless the wealth is lost entirely.",
               source: "https://fiqh.islamonline.net/%D8%A7%D9%84%D9%86%D8%B5%D8%A7%D8%A8-%D8%A3%D8%AB%D9%86%D8%A7%D8%A1-%D8%A7%D9%84%D8%AD%D9%88%D9%84/"),
      View.new(held_by: "Maliki school and the preferred Shafi'i view, for trade goods only",
               view: "Trade goods are valued only at the end of the year.",
               source: "https://fiqh.islamonline.net/%D8%A7%D9%84%D9%86%D8%B5%D8%A7%D8%A8-%D8%A3%D8%AB%D9%86%D8%A7%D8%A1-%D8%A7%D9%84%D8%AD%D9%88%D9%84/")
    ],
    "new_wealth_and_paying_early" => [
      View.new(held_by: "Shafi'i and Hanbali schools",
               view: "Money gained during the year (salary, gift, inheritance) has its own year from the day it was received. Paying it on the main zakat date counts as paying early, which they allow.",
               source: "https://dorar.net/feqhia/2432"),
      View.new(held_by: "Maliki school",
               view: "Paying zakat before its year is complete is not valid.",
               source: "https://dorar.net/feqhia/2432")
    ],
    "debts_you_owe" => [
      View.new(held_by: "Hanafi school (adopted by Dar al-Ifta al-Misriyya)",
               view: "Debts owed to people are subtracted in full from zakatable wealth (except crops).",
               source: "https://www.dar-alifta.org/ar/fatwa/details/15928/"),
      View.new(held_by: "Shafi'i school (new view)",
               view: "Debts do not reduce zakat at all.",
               source: "https://www.dar-alifta.org/ar/fatwa/details/15928/"),
      View.new(held_by: "Hanbali school",
               view: "A debt reduces zakat by its amount, long-term debts included; zakat is paid on what remains if it still reaches the nisab.",
               source: "https://www.dar-alifta.org/ar/fatwa/details/15928/"),
      View.new(held_by: "Maliki school",
               view: "Debts reduce zakat on money unless you own other non-zakatable assets that could pay them.",
               source: "https://www.dar-alifta.org/ar/fatwa/details/15928/")
    ],
    "unpaid_zakat" => [
      View.new(held_by: "Hanafi school (al-Durr al-Mukhtar with Radd al-Muhtar; Qibla.com, Darul Iftaa Mahmudiyyah Zambia)",
               view: "Zakat owed from earlier years and not yet paid is a debt, so it is subtracted before working out this year's zakat.",
               source: "https://islamqa.org/hanafi/qibla-hanafi/36185/is-unpaid-zakat-from-previous-years-treated-as-a-liability/")
    ],
    "debts_owed_to_you" => [
      View.new(held_by: "Maliki school",
               view: "Zakat for one year only, once a loan is repaid (a trader who sells continuously pays on good debts every year).",
               source: "https://iifa-aifi.org/en/32192.html"),
      View.new(held_by: "Hanbali school",
               view: "A recoverable debt owes zakat for every year, but it is paid when the money is received.",
               source: "https://iifa-aifi.org/en/32192.html"),
      View.new(held_by: "Hanafi school",
               view: "Debts fall into strong, medium and weak tiers, each with its own timing.",
               source: "https://iifa-aifi.org/en/32192.html")
    ],
    "jewelry" => [
      View.new(held_by: "Hanafi school (also one Shafi'i view and one narration from Ahmad)",
               view: "Gold and silver jewelry is zakatable even when worn.",
               source: "https://dorar.net/feqhia/2134"),
      View.new(held_by: "Consensus",
               view: "Gold held for investment or saving, and jewelry that is impermissible to wear, are zakatable.",
               source: "https://dorar.net/feqhia/2136")
    ],
    "shares" => [
      View.new(held_by: "IIFA Resolution 28 (before Res. 121)",
               view: "If the company's zakatable assets can't be known, a long-term holder pays 2.5% on dividends only.",
               source: "https://iifa-aifi.org/en/32294.html")
    ],
    "retirement" => [
      View.new(held_by: "IIFA Resolution 143, for savings the employee controls",
               view: "Money in an account in your name that you can withdraw is zakatable every year.",
               source: "https://iifa-aifi.org/en/32897.html")
    ],
    "rental_property" => [
      View.new(held_by: "Yusuf al-Qaradawi (minority view, not adopted)",
               view: "Net rent owes 5% to 10%, by analogy with crops.",
               source: nil)
    ],
    "crypto" => [
      View.new(held_by: "IIFA Resolution 237 (2019)",
               view: "The Academy postponed a ruling on cryptocurrencies, so no binding ruling on their zakat exists.",
               source: "https://iifa-aifi.org/en/5980.html")
    ]
  }.freeze

  # Where the Hanafi method follows the Hanafi view, the majority view becomes
  # the other view; topics where both methods agree keep the same other views.
  HANAFI_OTHER_VIEWS = OTHER_VIEWS.merge(
    "nisab" => [
      View.new(held_by: "Many Hanafi muftis (e.g. Mufti Taqi Usmani, Fiqhi Maqalat 1/31)",
               view: "Money and trade goods are measured against the silver nisab, 612.36 g (200 dirhams), because it is more beneficial to the poor. Today that is a much lower threshold.",
               source: "https://islamqa.org/hanafi/askimam/11190/which-nisaab-of-zakaat-to-use/"),
      View.new(held_by: "Maliki, Shafi'i and Hanbali schools; AAOIFI Shari'ah Standard 35",
               view: "Gold nisab of 85 g (a mithqal of 4.25 g).",
               source: "https://islamicmarkets.com/publications/zakah-scope-of-standard")
    ],
    "hawl_continuity" => [
      View.new(held_by: "Majority (Maliki, Shafi'i, Hanbali; Zufar among the Hanafis)",
               view: "The nisab must stay complete for the whole year. One day below it restarts the year.",
               source: "https://fiqh.islamonline.net/%D8%A7%D9%84%D9%86%D8%B5%D8%A7%D8%A8-%D8%A3%D8%AB%D9%86%D8%A7%D8%A1-%D8%A7%D9%84%D8%AD%D9%88%D9%84/")
    ],
    "debts_you_owe" => [
      View.new(held_by: "Some Hanafi muftis (e.g. Darul Iftaa Leicester)",
               view: "Long-term loans are not deducted at all; only debts due now are.",
               source: "https://islamqa.org/hanafi/daruliftaa/8395/zakat-on-long-and-short-term-loans/"),
      *OTHER_VIEWS["debts_you_owe"]
    ],
    "unpaid_zakat" => [
      View.new(held_by: "Some Hanafi muftis (MuftiOnline, Mufti Zakaria Makada)",
               view: "Zakat outstanding from earlier years is not counted among this year's debts; it is paid separately.",
               source: "https://islamqa.org/hanafi/muftionline/97392/discharging-the-zakaat-of-previous-years/")
    ],
    "debts_owed_to_you" => [
      View.new(held_by: "IIFA Resolution 1 (1/2)",
               view: "A debt owed by an insolvent or procrastinating debtor owes one year of zakat once it is received.",
               source: "https://iifa-aifi.org/en/32192.html"),
      *OTHER_VIEWS["debts_owed_to_you"].reject { |v| v.held_by.start_with?("Hanafi") }
    ],
    "jewelry" => [
      View.new(held_by: "Majority (Maliki, Shafi'i, Hanbali)",
               view: "Permissible jewelry worn for personal use is exempt.",
               source: "https://dorar.net/feqhia/2134"),
      *OTHER_VIEWS["jewelry"].reject { |v| v.held_by.start_with?("Hanafi") }
    ]
  ).freeze

  # The Shafi'i method keeps the general method's nisab, hawl and jewelry rules, so those
  # topics keep the general other views; where it follows the Shafi'i view, the
  # general method's rule becomes the other view.
  SHAFII_OTHER_VIEWS = OTHER_VIEWS.merge(
    "nisab" => [
      View.new(held_by: "Some contemporary Shafi'i jurists (e.g. Qadi Abd al-Rahman Bakir al-Hadrami)",
               view: "Paper money is measured against the silver nisab, 595 g (200 dirhams), as it is more cautious for the poor. Today that is a much lower threshold.",
               source: "https://seekersguidance.org/answers/shafii-fiqh/how-is-zakat-on-wealth-calculated-shaykh-dr-muhammad-abu-bakr-badhib/"),
      *OTHER_VIEWS["nisab"]
    ],
    "new_wealth_and_paying_early" => [
      View.new(held_by: "Hanafi school",
               view: "Money gained during the year joins the nisab already held and is zakated with it on the same date, with no year of its own.",
               source: "https://seekersguidance.org/answers/zakat/must-i-pay-zakat-on-assets-that-i-acquired-at-the-end-of-the-year"),
      *OTHER_VIEWS["new_wealth_and_paying_early"].reject { |v| v.held_by.start_with?("Shafi'i") }
    ],
    "debts_you_owe" => [
      View.new(held_by: "AAOIFI Shari'ah Standard 35 (the general method)",
               view: "Debts due now are subtracted in full; for long-term loans only the instalments due in the next 12 months.",
               source: "https://aaoifi.com/shariaa-standards-3/?lang=en"),
      *OTHER_VIEWS["debts_you_owe"].reject { |v| v.held_by.start_with?("Shafi'i") }
    ],
    "debts_owed_to_you" => [
      View.new(held_by: "IIFA Resolution 1 (1/2) (the general method)",
               view: "A debt owed by an insolvent or procrastinating debtor owes one year of zakat once it is received.",
               source: "https://iifa-aifi.org/en/32192.html"),
      *OTHER_VIEWS["debts_owed_to_you"]
    ]
  ).freeze

  # The Hanbali method keeps the general method's gold nisab, hawl and long-term loan
  # rule by the user's choice, so the school's own positions on those become other views.
  HANBALI_OTHER_VIEWS = OTHER_VIEWS.merge(
    "nisab" => [
      View.new(held_by: "Saudi Permanent Committee, Council of Senior Scholars and Ibn Baz (via IslamQA)",
               view: "Paper money is measured against whichever of the gold and silver nisabs is lower, which today is silver: 595 g (200 dirhams), a much lower threshold.",
               source: "https://islamqa.info/en/answers/370380"),
      *OTHER_VIEWS["nisab"].reject { |v| v.held_by.start_with?("Muslim World League") }
    ],
    "new_wealth_and_paying_early" => [
      View.new(held_by: "Hanafi school",
               view: "Money gained during the year joins the nisab already held and is zakated with it on the same date, with no year of its own.",
               source: "https://seekersguidance.org/answers/zakat/must-i-pay-zakat-on-assets-that-i-acquired-at-the-end-of-the-year"),
      *OTHER_VIEWS["new_wealth_and_paying_early"].reject { |v| v.held_by.include?("Hanbali") }
    ],
    "debts_you_owe" => [
      View.new(held_by: "The Hanbali school's own texts (Zad al-Mustaqni'; al-Mughni)",
               view: "The whole debt is subtracted, long-term loans included; the texts don't limit it to what falls due in the coming year.",
               source: "https://audio.islamweb.net/audio/lectures/fullcontent/347087"),
      View.new(held_by: "A narration from Ahmad chosen by al-Qadi Abu Ya'la (al-Mardawi, al-Insaf)",
               view: "A debt is first set against belongings that would be sold if you went bankrupt; only what they don't cover reduces zakat.",
               source: "https://www.alukah.net/alaqeel/1/69778/"),
      View.new(held_by: "Shaykh Khalid al-Mushayqih (contemporary Hanbali, Sharh Zad al-Mustaqni')",
               view: "A debt reduces zakat only if it is due now and was taken on for basic needs.",
               source: "https://audio.islamweb.net/audio/lectures/fullcontent/347087"),
      *OTHER_VIEWS["debts_you_owe"].reject { |v| v.held_by.start_with?("Hanbali") }
    ],
    "unpaid_zakat" => [
      View.new(held_by: "Ibn Aqil (Hanbali, quoted in al-Mughni)",
               view: "Zakat owed from earlier years doesn't reduce the zakat due later: a debt of zakat doesn't cancel zakat.",
               source: "https://ar.wikisource.org/wiki/%D8%A7%D9%84%D9%85%D8%BA%D9%86%D9%8A_-_%D9%83%D8%AA%D8%A7%D8%A8_%D8%A7%D9%84%D8%B2%D9%83%D8%A7%D8%A9"),
      *HANAFI_OTHER_VIEWS["unpaid_zakat"]
    ],
    "debts_owed_to_you" => [
      View.new(held_by: "IIFA Resolution 1 (1/2) (the general method)",
               view: "A debt owed by an insolvent or procrastinating debtor owes one year of zakat once it is received.",
               source: "https://iifa-aifi.org/en/32192.html"),
      *OTHER_VIEWS["debts_owed_to_you"].reject { |v| v.held_by.start_with?("Hanbali") }
    ],
    "jewelry" => [
      View.new(held_by: "Ibn Baz (also a narration from Ahmad)",
               view: "Gold and silver jewelry is zakatable even when worn.",
               source: "https://abdurrahman.org/2015/06/13/obligation-of-paying-zakah-on-jewelry-that-is-worn-intended-to-be-worn-or-borrowed/"),
      *OTHER_VIEWS["jewelry"]
    ]
  ).freeze

  # The Maliki method keeps the gold nisab and the 12-month rule for long-term loans by the
  # user's choice; the school's own texts on those, and other Maliki reports, become other views.
  MALIKI_OTHER_VIEWS = OTHER_VIEWS.merge(
    "hawl_continuity" => [
      View.new(held_by: "Malik, for profit (Ibn Rushd, Bidayat al-Mujtahid)",
               view: "Profit follows the year of the money that earned it, even if that money was below the nisab: zakat is due when the two together reach it at the year's end.",
               source: "https://ar.wikisource.org/wiki/%D8%A8%D8%AF%D8%A7%D9%8A%D8%A9_%D8%A7%D9%84%D9%85%D8%AC%D8%AA%D9%87%D8%AF_-_%D9%83%D8%AA%D8%A7%D8%A8_%D8%A7%D9%84%D8%B2%D9%83%D8%A7%D8%A9"),
      *OTHER_VIEWS["hawl_continuity"]
    ],
    "new_wealth_and_paying_early" => [
      View.new(held_by: "Malik (Ibn Rushd, Bidayat al-Mujtahid)",
               view: "Zakat paid before its year is complete is not valid at all.",
               source: "https://ar.wikisource.org/wiki/%D8%A8%D8%AF%D8%A7%D9%8A%D8%A9_%D8%A7%D9%84%D9%85%D8%AC%D8%AA%D9%87%D8%AF_-_%D9%83%D8%AA%D8%A7%D8%A8_%D8%A7%D9%84%D8%B2%D9%83%D8%A7%D8%A9"),
      View.new(held_by: "Hanafi school",
               view: "Money gained during the year joins the nisab already held and is zakated with it on the same date, with no year of its own.",
               source: "https://seekersguidance.org/answers/zakat/must-i-pay-zakat-on-assets-that-i-acquired-at-the-end-of-the-year"),
      *OTHER_VIEWS["new_wealth_and_paying_early"].reject { |v| v.held_by.start_with?("Maliki") }
    ],
    "debts_you_owe" => [
      View.new(held_by: "The Maliki texts (al-Qarafi, al-Dhakhira)",
               view: "Debts due later count in full, like debts due now; the texts don't limit a long-term loan to what falls due in the coming year.",
               source: "https://islamweb.net/ar/library/content/92/302/"),
      View.new(held_by: "Some Maliki scholars (reported in al-Qarafi, al-Dhakhira)",
               view: "Every debt cancels zakat on the money it matches, even when other belongings could pay it.",
               source: "https://islamweb.net/ar/library/content/92/302/"),
      *OTHER_VIEWS["debts_you_owe"].reject { |v| v.held_by.start_with?("Maliki") }
    ],
    "unpaid_zakat" => [
      View.new(held_by: "Sanad (Maliki, quoted in al-Qarafi, al-Dhakhira)",
               view: "The well-known position among Ibn al-Qasim's followers sets unpaid zakat against belongings first, like any other debt.",
               source: "https://islamweb.net/ar/library/content/92/302/"),
      *HANBALI_OTHER_VIEWS["unpaid_zakat"]
    ],
    "debts_owed_to_you" => [
      View.new(held_by: "IIFA Resolution 1 (1/2) (the general method)",
               view: "A debt the debtor can pay is zakated every year; one owed by an insolvent or procrastinating debtor owes one year of zakat once received.",
               source: "https://iifa-aifi.org/en/32192.html"),
      *OTHER_VIEWS["debts_owed_to_you"].reject { |v| v.held_by.start_with?("Maliki") }
    ]
  ).freeze

  OTHER_VIEWS_BY_METHOD = {
    "general" => OTHER_VIEWS, "hanafi" => HANAFI_OTHER_VIEWS, "shafii" => SHAFII_OTHER_VIEWS,
    "hanbali" => HANBALI_OTHER_VIEWS, "maliki" => MALIKI_OTHER_VIEWS
  }.freeze

  LIMITS = [
    "This is an estimate from the user's records, not a fatwa. Personal cases should go to a qualified scholar.",
    "The gold price is the daily COMEX gold futures close (Yahoo Finance), carried over weekends and holidays.",
    "Wealth before the first record in the app is unknown, so the first zakat year may have started earlier.",
    "Agricultural produce, livestock, minerals and zakat al-fitr are not calculated by the app."
  ].freeze

  attr_reader :methodology

  def initialize(methodology)
    @methodology = methodology
  end

  def rules
    m = methodology
    rate = (m.rate * 100).to_f
    [
      rule("nisab", "Nisab (the minimum wealth)",
           "#{m.nisab_grams_label} g of #{m.nisab_metal}, valued with that day's gold price. Zakat applies only when net zakatable wealth is at or above it.",
           m.nisab_source),
      rule("rate_and_year", "Rate and zakat year",
           "#{rate}% of net zakatable wealth after a #{m.year_basis} year of #{m.hawl_days} days. " \
           "The user can switch between lunar (#{rate_for("lunar")}%, #{days_for("lunar")} days) and solar (#{rate_for("solar")}%, #{days_for("solar")} days).",
           m.rate_source),
      rule("hawl_continuity", "Zakat year (hawl) continuity", hawl_rule_text, m.hawl_source),
      rule("new_wealth_and_paying_early", "Money gained during the year", new_wealth_rule_text, m.new_wealth_source),
      rule("debts_you_owe", "Debts you owe",
           if m.debts_offset_by_belongings?
             "A debt is first set against belongings that could be sold to pay it: home, car, personal items, rental property, " \
             "jewelry that isn't counted and money lent to someone who can repay. Only the part they don't cover is subtracted. " \
             "Debts due now count in full; for long-term loans only the instalments due in the next #{m.long_term_debt_months} months count."
           elsif m.deduct_debts?
             "Debts due now are subtracted in full. For long-term loans only the instalments due in the next #{m.long_term_debt_months} months are subtracted."
           else
             "Debts are not subtracted: what the user owes doesn't reduce zakat on what they hold, even when debts exceed their assets. Overdrawn accounts count as nothing."
           end,
           m.debt_source),
      rule("unpaid_zakat", "Zakat you haven't paid yet",
           if m.deduct_unpaid_zakat?
             "Zakat from an earlier zakat date that is still unpaid is a debt: it is subtracted from zakatable wealth until it is paid" \
             "#{", in full, without being set against belongings first" if m.debts_offset_by_belongings?}. " \
             "Only zakat dates from when payments are tracked count; earlier ones are assumed paid."
           else
             "Zakat from an earlier zakat date that is still unpaid is not subtracted from wealth. It stays owed and is shown as still to pay."
           end,
           m.unpaid_zakat_source),
      treatment_rule("debts_owed_to_you", "Money owed to you", "receivable"),
      rule("jewelry", "Jewelry",
           if m.personal_jewelry_zakatable?
             "Gold and silver jewelry is counted in full, even when worn, as are gold and silver held as savings. " \
             "Zakat is due from the owner: jewelry that belongs to a wife or anyone else is their zakat, and the user marks it \"Not mine\"."
           else
             "Personal jewelry worn within normal limits is exempt. Gold and silver held as savings or investment are counted in full."
           end,
           m.treatment_source("personal_jewelry")),
      rule("shares", "Shares and funds",
           "Held for trading: #{treatment_text("shares_trading")} Held long term: #{treatment_text("shares_long_term")}",
           "iifa_28_121"),
      treatment_rule("retirement", "Retirement and pensions", "retirement_locked"),
      treatment_rule("rental_property", "Rental property", "rental_property"),
      rule("personal_use_and_trade", "Home, car and goods for sale",
           "Home, car and personal items: #{treatment_text("personal_use")} Goods or property held for sale: #{treatment_text("trade_goods")}",
           "personal_use"),
      treatment_rule("crypto", "Cryptocurrency", "crypto")
    ]
  end

  def treatments
    Zakat::Treatment::ALL.keys.map do |key|
      { key: key, label: I18n.t("zakat.treatments.#{key}.label"), rule: treatment_text(key), source: source_hash(methodology.treatment_source(key)) }
    end
  end

  def to_h
    {
      methodology: {
        key: methodology.key,
        name: I18n.t("zakat.methodologies.#{methodology.key}.short"),
        description: I18n.t("zakat.methodologies.#{methodology.key}.description")
      },
      rules: rules.map do |r|
        {
          topic: r.topic,
          app_rule: r.app_rule,
          source: source_hash(r.source_key),
          other_views: r.other_views.map(&:to_h)
        }
      end,
      account_treatments: treatments,
      limits: LIMITS
    }
  end

  private
    def rule(key, topic, app_rule, source_key)
      Rule.new(key: key, topic: topic, app_rule: app_rule, source_key: source_key,
               other_views: OTHER_VIEWS_BY_METHOD.fetch(methodology.key).fetch(key, []))
    end

    def treatment_rule(key, topic, treatment)
      rule(key, topic, treatment_text(treatment), methodology.treatment_source(treatment))
    end

    def treatment_text(treatment)
      I18n.t("zakat.treatments.#{methodology.treatment_rule_key(treatment)}.rule")
    end

    def new_wealth_rule_text
      case methodology.key
      when "hanafi"
        "One zakat date: money gained during the year joins the wealth already held and is zakated with it on that date, even if it was held for less than a year."
      when "shafii"
        "One zakat date: zakat is paid on all wealth held that day. Money gained during the year has its own year in the Shafi'i school, so paying it on that date counts as paying early, which the school allows."
      when "hanbali"
        "One zakat date: zakat is paid on all wealth held that day. Money gained during the year has its own year in the Hanbali school, so paying it on that date counts as paying early, which the school allows once the nisab is held."
      when "maliki"
        "One zakat date: zakat is shown on all wealth held that day. In the Maliki school profit follows the year of the money that earned it, " \
        "but other money gained during the year has its own year, and zakat may be paid only about a month early. " \
        "Money received during the year may be zakated when its own year ends instead."
      else
        "One zakat date: zakat is paid on all wealth held that day, including money gained during the year. For money held less than a year this counts as paying early."
      end
    end

    def hawl_rule_text
      case methodology.hawl_continuity
      when :throughout
        "Net zakatable wealth must stay at or above nisab every day for a full year. One day below nisab restarts the year; it starts again the next day wealth reaches nisab. After each zakat date a new year begins."
      else
        "Nisab is checked only at the start and end of the year. A dip below nisab during the year doesn't matter unless wealth falls to zero. " \
        "If wealth is below nisab on the zakat date, no zakat is due that year, and a new year starts when it reaches nisab again."
      end
    end

    def rate_for(basis) = (Zakat::Methodology::YEARS.dig(basis, :rate) * 100).to_f
    def days_for(basis) = Zakat::Methodology::YEARS.dig(basis, :days)

    def source_hash(key)
      return nil if key.nil?

      Zakat.source(key).slice(:title, :summary, :url)
    end
end
