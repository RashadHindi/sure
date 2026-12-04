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
    }
  }.freeze

  def self.source(key)
    SOURCES.fetch(key.to_s)
  end
end
