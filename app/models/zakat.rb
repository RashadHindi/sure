module Zakat
  # Where each rule comes from. Keys are referenced by methodologies and
  # treatments so every line on the Zakat page can name its source.
  SOURCES = {
    "iifa_21" => {
      title: "IIFA Resolution 21 (9/3), 3rd session, Amman, 1986",
      summary: "Paper money is real money and carries the zakat rulings of gold and silver.",
      url: "https://iifa-aifi.org/en/32270.html"
    },
    "qaradawi_nisab" => {
      title: "Yusuf al-Qaradawi, Fiqh al-Zakah (nisab of money)",
      summary: "The nisab of money is valued in gold: 85 grams.",
      url: nil
    },
    "aaoifi_35" => {
      title: "AAOIFI Shari'ah Standard No. 35 (Zakah)",
      summary: "Nisab 85 g gold; 2.5% per lunar year or 2.577% per solar year; deduct current liabilities and only the long-term instalments due in the coming year.",
      url: "https://aaoifi.com/shariaa-standards-3/?lang=en"
    },
    "jumhur_hawl" => {
      title: "Majority view (Maliki, Shafi'i, Hanbali) on the hawl (al-Nawawi, al-Majmu'; al-Mawsu'a al-Fiqhiyya)",
      summary: "The nisab must remain complete for the whole lunar year; if wealth falls below it, the year restarts.",
      url: "https://fiqh.islamonline.net/%D8%A7%D9%84%D9%86%D8%B5%D8%A7%D8%A8-%D8%A3%D8%AB%D9%86%D8%A7%D8%A1-%D8%A7%D9%84%D8%AD%D9%88%D9%84/"
    },
    "tajil" => {
      title: "Paying zakat early (ta'jil al-zakat)",
      summary: "Hanafi, Shafi'i and Hanbali scholars allow paying early once the nisab is reached, so paying on all wealth held on one zakat date is valid.",
      url: "https://dorar.net/feqhia/2432"
    },
    "iifa_28_121" => {
      title: "IIFA Resolutions 28 (3/4), Jeddah 1988 and 121 (3/13), Kuwait 2001",
      summary: "Shares held for trading: 2.5% of market value. Shares held for income: zakat on your share of the company's zakatable assets.",
      url: "https://iifa-aifi.org/en/32294.html"
    },
    "iifa_2" => {
      title: "IIFA Resolution 2 (2/2), Jeddah 1985",
      summary: "No zakat on the value of rented property; zakat is due on the rent once held for a year.",
      url: "https://iifa-aifi.org/en/32196.html"
    },
    "iifa_1" => {
      title: "IIFA Resolution 1 (1/2), Jeddah 1985",
      summary: "Debts owed to you by a solvent, willing debtor are zakatable every year; otherwise zakat is paid for one year once received.",
      url: "https://iifa-aifi.org/en/32192.html"
    },
    "iifa_143" => {
      title: "IIFA Resolution 143 (1/16), Dubai 2005",
      summary: "No zakat on pension and end-of-service amounts the employee cannot access; they join zakatable wealth once received.",
      url: "https://iifa-aifi.org/en/32897.html"
    },
    "jumhur_jewelry" => {
      title: "Majority view (Maliki, Shafi'i, Hanbali) on jewelry",
      summary: "Permissible jewelry worn for personal use is exempt. Gold held as investment is zakatable.",
      url: "https://dorar.net/feqhia/2134"
    },
    "personal_use" => {
      title: "Hadith: no zakat on a Muslim's horse or slave (Bukhari, Muslim)",
      summary: "Items kept for personal use, such as a home or car, are exempt.",
      url: nil
    },
    "iifa_237" => {
      title: "IIFA Resolution 237 (8/24), Dubai 2019",
      summary: "The Academy postponed a ruling on cryptocurrencies. No binding ruling exists; treating them like cash at market value is an assumption.",
      url: "https://iifa-aifi.org/en/5980.html"
    },
    "hanafi_nisab" => {
      title: "Hanafi school: nisab of 20 mithqal of gold (Askimam, Mufti Ebrahim Desai)",
      summary: "20 mithqal at the Hanafi weight of 4.374 g is 87.48 g of gold. Many Hanafi muftis measure money against the silver nisab instead.",
      url: "https://islamqa.org/hanafi/askimam/2324/1-my-first-question-is-which-measure-of-weight-would-be-correct-as-per-the-hanafi-fiqh-2-if-the-gold-or-silver-possessed-is-not-pure-what-is-the-method-for-determining-the-nisaab-eg-if-any-orname/"
    },
    "hanafi_hawl" => {
      title: "Hanafi school on the hawl (Darul Iftaa Birmingham)",
      summary: "Nisab is needed at the start and end of the year. Dips in between don't matter unless wealth falls to zero.",
      url: "https://daruliftabirmingham.co.uk/wealth-drops-below-the-nisab-amount/"
    },
    "hanafi_new_wealth" => {
      title: "Hanafi school on wealth gained during the year (al-mal al-mustafad)",
      summary: "Money gained during the year joins the nisab already held and is zakated with it on the same zakat date.",
      url: "https://seekersguidance.org/answers/zakat/must-i-pay-zakat-on-assets-that-i-acquired-at-the-end-of-the-year"
    },
    "hanafi_debts" => {
      title: "Hanafi school on debts you owe (Kifayat al-Mufti; Fatwaa.com, Mufti Ismail Moosa)",
      summary: "Debts owed to people reduce zakatable wealth. For long-term loans only the current year's instalments are deducted.",
      url: "https://islamqa.org/hanafi/fatwaa-dot-com/157675/how-to-deduct-debts-when-calculating-zakat/"
    },
    "hanafi_receivables" => {
      title: "Hanafi school on money owed to you (strong, medium and weak debts)",
      summary: "A loan or sale price the debtor acknowledges owes zakat every year. A bad debt owes nothing; once recovered it is zakated with your other money.",
      url: "https://islamqa.org/hanafi/muftionline/46427/do-you-have-to-pay-zakat-on-owed-debts/"
    },
    "hanafi_unpaid_zakat" => {
      title: "Hanafi school on unpaid zakat (al-Durr al-Mukhtar with Radd al-Muhtar 2/282; Qibla.com, Shaykh Abu Usamah)",
      summary: "Zakat owed from earlier years and not yet paid is a debt, so it is subtracted from zakatable wealth until it is paid.",
      url: "https://islamqa.org/hanafi/qibla-hanafi/36185/is-unpaid-zakat-from-previous-years-treated-as-a-liability/"
    },
    "shafii_nisab" => {
      title: "Shafi'i school: nisab of 20 mithqal of gold, 85 g (SeekersGuidance, Shaykh Dr. Muhammad Abu Bakr Badhib)",
      summary: "20 mithqal is 85 g of pure gold and 200 dirhams is 595 g of silver. Contemporary scholars differ on which measures paper money; some Shafi'i jurists use silver.",
      url: "https://seekersguidance.org/answers/shafii-fiqh/how-is-zakat-on-wealth-calculated-shaykh-dr-muhammad-abu-bakr-badhib/"
    },
    "shafii_paper_money" => {
      title: "Zakat on paper money in the Shafi'i school (SeekersGuidance, Shaykh Farid Dingle)",
      summary: "Paying zakat on paper money is obligatory in the Shafi'i school: it has taken the place of gold and silver.",
      url: "https://seekersguidance.org/answers/shafii-fiqh/proof-zakat-fiat-currency-shafii-fiqh/"
    },
    "shafii_debts" => {
      title: "Shafi'i school on debts you owe (Mughni al-Muhtaj; Darul Iftaa Jordan)",
      summary: "In the strongest Shafi'i position, debts don't cancel or reduce zakat, even when they exceed what you own.",
      url: "https://islamqa.org/shafii/darul-iftaa-jordan/226013/"
    },
    "shafii_receivables" => {
      title: "Shafi'i school on money owed to you (al-Umm; al-Hawi al-Kabir; al-Mawsu'a al-Fiqhiyya, via SeekersGuidance)",
      summary: "A debt owed by a solvent, willing debtor is zakatable whether collected or not. A debt that can't be collected owes nothing until repaid, then zakat for the years it was owed.",
      url: "https://seekersguidance.org/answers/shafii-fiqh/is-zakat-obligatory-on-debts-that-are-not-expected-to-be-repaid/"
    },
    "shafii_jewelry" => {
      title: "Shafi'i school on jewelry (Darul Iftaa Jordan)",
      summary: "A woman's jewelry kept for wearing isn't zakatable unless it is hoarded. Gold kept as savings is zakatable.",
      url: "https://islamqa.org/shafii/darul-iftaa-jordan/226236/womans-jewelry-isnt-liable-for-zakah-unless-hoarded/"
    },
    "hanafi_jewelry" => {
      title: "Hanafi school on gold and silver jewelry",
      summary: "Gold and silver are zakatable whether worn as jewelry or kept as savings.",
      url: "https://dorar.net/feqhia/2134"
    }
  }.freeze

  def self.source(key)
    SOURCES.fetch(key.to_s)
  end
end
