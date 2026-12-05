# Zakat Calculator — Research Notes (verified brief)

Compiled 2026-12-05. Scope: individual zakat on wealth (زكاة المال) for a personal-finance app.

**How to read this file**

- **Verified (primary)**: checked against the issuing body's own website (mostly IIFA, iifa-aifi.org, English text).
- **Verified (secondary)**: the text is quoted by a reputable secondary source, such as Dar al-Ifta (Egypt), dorar.net or islamonline. I could not open the primary text.
- **(unverified)**: from general fiqh knowledge or a single weak source. Confirm before you present it to users as a citation.
- IIFA = International Islamic Fiqh Academy (مجمع الفقه الإسلامي الدولي), part of the OIC. MWL = Islamic Fiqh Council of the Muslim World League (المجمع الفقهي الإسلامي برابطة العالم الإسلامي), Makkah. AAOIFI SS35 = AAOIFI Shari'ah Standard No. 35, Zakah.
- **Not obtained:** the Kuwait Zakat House PDFs are image or compressed text and could not be extracted. They are listed in §12. I also could not open the official full text of AAOIFI SS35, which is behind a members-only page. Every claim below that relies on Kuwait Zakat House (KZH) or on SS35 clause numbers is therefore marked.

---

## 1. Nisab (النصاب)

| Item | Value | Source |
|---|---|---|
| Gold nisab | 20 mithqal ≈ **85 g pure gold** (mithqal ≈ 4.25 g) | AAOIFI SS35 (secondary quote: "85 grams of pure gold or its equivalent in currency", also applied to trade goods). Dar al-Ifta Egypt Fatwa 8426 (Shawqi Allam): https://www.dar-alifta.org/ar/fatwa/details/21692/ |
| Silver nisab | 200 dirham ≈ **595 g pure silver** (dirham ≈ 2.975 g) | AAOIFI SS35 (secondary). Computation also in islamonline, citing Qaradawi |
| Karat note | Dar al-Ifta Egypt uses 85 g of **21-karat** gold, which is customary in Egypt. On the pure-gold view, 85 g at 24k ≈ 97.14 g at 21k ≈ 113.33 g at 18k | Dar al-Ifta Fatwa 8426, URL above |
| Other figures | UK National Zakat Foundation uses 87.48 g / 612.36 g | secondary (calculator sites). Do not mix with 85/595 |

**Paper money is zakatable (النقود الورقية):**
- **IIFA Resolution 21 (9/3)**, 3rd session, Amman, 8–13 Safar 1407 / 11–16 Oct 1986. Clause First says paper currencies are "a legal form of money" and "are subject to the rulings prescribed by Shariah for gold and silver with regard to ribā, Zakāh…". **It does NOT specify a nisab, and it does not choose gold or silver.** Verified (primary): https://iifa-aifi.org/en/32270.html
- **MWL Islamic Fiqh Council, Resolution 6, 5th session (Makkah, 1402 AH/1982; year unverified)**, clause Third. Zakat is due on paper money "إذا بلغت قيمتها **أدنى النصابين** من ذهب أو فضة", or if it completes a nisab with other cash or trade goods. Verified (secondary): quoted by islamonline and dorar.net (https://dorar.net/feqhia/2162).

**Gold vs silver for cash, by body:**
- **Lower of the two nisabs (أدنى النصابين), which today is in practice silver:** MWL Fiqh Council (above). The Saudi Permanent Committee (اللجنة الدائمة), Fatawa al-Lajna al-Da'ima vol. 9 p. 254/257, uses the measure "أحظ للفقراء" (most beneficial to the poor). Ibn Baz holds the same. Verified (secondary, islamqa only): https://islamqa.info/ar/answers/370380 and https://islamqa.info/ar/2795
- **Gold:** Yusuf al-Qaradawi, *Fiqh al-Zakah*, in the chapter on zakat of money (زكاة النقود). His argument is that the Prophet ﷺ set one nisab expressed in two currencies, and that the silver nisab is now too low to indicate wealth. Verified (secondary, islamonline). The exact chapter and page are (unverified). Dar al-Ifta Egypt also uses gold, 85 g at 21k (Fatwa 6203/1991 and Fatwa 8426).
- AAOIFI SS35 states both nisabs. A rule from SS35 for choosing between them for cash is (unverified).
- **App implication:** make the nisab basis configurable: `GOLD` (Qaradawi, Dar al-Ifta) or `SILVER/LOWER` (MWL, Saudi Lajna). No IIFA resolution settles this.

## 2. Rate (مقدار الواجب) and solar year

- **2.5% (ربع العشر)** per lunar year (حول قمري, about 354 days) on cash and trade goods. This is consensus. IIFA states "one-fourth of the one-tenth (2.5%)" in Res. 2 (2/2) and Res. 28 (3/4).
- **Solar-year adjustment:** AAOIFI SS35, under the Hawl clause (reported as clause **3/2/4**), says the lunar year is the default, but "in case of adopting the solar year … the Zakah rate becomes **2.577%**." A footnote gives **2.5775%** "in a leap year". Verified (secondary): text reproduced on islamicmarkets.com. NZF UK also cites AAOIFI for 2.577%. The clause number and footnote are (unverified) against an official copy.
- Arithmetic: 2.5% × 365.25/354.37 ≈ 2.577%.
- Kuwait Zakat House using 2.577%: widely reported, but I could not open a KZH document confirming it. Treat as (unverified).

## 3. Hawl continuity (الحول / بقاء النصاب)

- **Hanafi:** nisab is required only at **both ends of the year (طرفي الحول)**. A dip during the year does not matter, unless the wealth is lost entirely.
- **Jumhur (Maliki, Shafi'i, Hanbali, and Zufar among the Hanafis):** nisab must be **complete for the whole year**. A dip below nisab breaks the hawl, and a new hawl starts when nisab is reached again. **Confirmed as the jumhur view.**
- **Exception for trade goods (عروض التجارة):** Maliki and the preferred (أظهر) Shafi'i view look **only at the end of the year** because valuation is continuous. The Hanbali view breaks the hawl here too.
- Source, verified (secondary): islamonline, citing al-Nawawi, *al-Majmu'*, and al-Mawsu'a al-Fiqhiyya al-Kuwaitiyya: https://fiqh.islamonline.net/النصاب-أثناء-الحول/ . islamqa 99381 is consistent with this.

## 4. Wealth acquired during the year (المال المستفاد) and paying early (تعجيل الزكاة)

- **Growth of the original (نماء الأصل), such as trade profit or livestock offspring:** added to the original amount and follows its hawl. This is agreed among the schools.
- **Independent acquisitions (salary, gift, inheritance):**
  - **Hanafi:** added to the existing nisab of the same type and zakated on the original zakat date.
  - **Shafi'i and Hanbali:** each acquisition has **its own hawl** from the date it was acquired.
  - **Maliki:** not added for cash.
  - Verified (secondary): islamonline, citing al-Mawsu'a al-Fiqhiyya. The Hanbali attribution is (unverified) in that fetch, though it is standard in Hanbali texts.
- **Contemporary practice:** set one annual zakat date and pay on everything held on that date, including recent acquisitions. This is the Hanafi result. Under the other schools it is valid as **early payment** of zakat on recent money. This framing is standard in contemporary fatwas, but I have no primary citation, so it is (unverified).
- **Paying early (تعجيل الزكاة)** after nisab is owned and before the hawl ends: **permitted by Hanafi, Shafi'i and Hanbali (jumhur)**. **Maliki do not permit it** (attributed to Malik, Rabi'a and Dawud). Paying before owning nisab is invalid **by consensus**, as transmitted by al-Baghawi, Ibn Qudama, al-Nawawi and al-Qarafi. Verified (secondary): dorar.net/feqhia/2432. Also see Dar al-Ifta Egypt Fatwa "حكم تعجيل زكاة المال": https://www.dar-alifta.org/ar/fatwa/details/13922

## 5. Debts owed by the payer (الدين على المزكي)

Classical positions, from Dar al-Ifta Egypt Fatwa 5341 (Sh. Hassan Ma'mun, 8 Sep 1955), "مذاهب الفقهاء في خصم الدين عند حساب الزكاة". Verified (secondary, Dar al-Ifta): https://www.dar-alifta.org/ar/fatwa/details/15928/

- **Hanafi:** debt owed to people **prevents and reduces** zakat on all wealth **except crops and fruits**. Debts owed purely to God, such as vows and kaffarat, do not.
- **Maliki:** debt reduces zakat on **cash (gold and silver)** unless the owner has other non-zakatable assets to set against it. It does not reduce zakat on crops, livestock or minerals. Verified in §16 (al-Muwatta; Bidayat al-Mujtahid; al-Dhakhira).
- **Shafi'i (azhar/new view):** debt **does not** prevent zakat at all.
- **Hanbali:** a debt reduces zakat by its amount, and prevents it when what remains is below nisab. Dar al-Ifta's text applies this to hidden wealth (cash, trade goods) and also to apparent wealth. Al-Mughni has one narration for hidden wealth and reports Ahmad applying it to apparent wealth too. Verified in §15 (Zad al-Mustaqni'; al-Mughni).
- Dar al-Ifta Egypt adopts the Hanafi view.

**Long-term debt, contemporary:**
- **AAOIFI SS35 (net-assets method):** deduct liabilities payable during the year as at the balance-sheet date, **plus only the instalments of long-term liabilities falling due in the coming financial period**. The full long-term balance is not deducted. Verified (secondary: transcriptions in a student paper and an IFI review, scitepress 2019). The clause number is (unverified).
- **Kuwait Zakat House symposia:** the commonly reported view is to deduct only the annual instalment of investment or housing debts (الديون الاستثمارية/الإسكانية) that finance fixed or non-trading assets. **(unverified)**: I could not find or open the symposium recommendation text.
- **IIFA:** I found no IIFA resolution specifically on deducting debts owed by the payer. (unverified negative)
- **App implication:** default deduction = debts currently due + the next 12 months of instalments on long-term loans (mortgage, car). Offer a `SHAFII_NO_DEDUCTION` option.

## 6. Shares and stocks (زكاة الأسهم)

**IIFA Resolution 28 (3/4)**, 4th session, Jeddah, 18–23 Jumada al-Akhira 1408 / 6–11 Feb 1988. Verified (primary): https://iifa-aifi.org/en/32294.html

1. Zakat on shares is an obligation of the shareholders. The company pays on their behalf if its statutes provide for it, the General Assembly resolves it, the law requires it, or the shareholder authorizes it.
2. A company that pays calculates as if all shareholders' capital were one person's wealth, excluding non-zakatable holders.
3. If the company does not pay, the shareholder pays. If the shareholder can determine their share of the company's zakatable amount from its accounts, they pay that.
   - **Not knowable, and held for annual returns (not trading):** zakat **on dividends only** at 2.5%, after a year from actual receipt. No zakat on the share's value. This cross-refers to Res. 2 (2/2).
   - **Held for trading (بقصد المتاجرة):** treated as trade goods. Zakat on **market value** at the hawl, or on expert valuation if there is no market, **plus dividends**.
4. If shares are sold mid-year, the seller adds the price to their wealth and zakats it at year-end.

**IIFA Resolution 121 (3/13)**, 13th session, Kuwait, 7–12 Shawwal 1422 / 22–27 Dec 2001, "Zakāh on Shares Owned to Earn their Income". Verified (primary): https://iifa-aifi.org/en/32840.html
- If the company does not pay but holds zakatable assets (cash, trade goods, receivables from solvent debtors), the shareholder should investigate as far as possible and pay on their **proportional share of the zakatable assets**. This does not apply if the company's debts exhaust its assets.
- If the company has **no** zakatable assets, Res. 28 (3/4) applies: zakat on income only.
- This amends the "dividends only" fallback. The intended method is a best-effort estimate of zakatable assets per share.

**AAOIFI SS35:** trading assets (including shares) are valued at selling market value. For shares held otherwise, look through to the company's zakatable assets. Verified only as secondary summaries; clause numbers (unverified).

**4th Kuwait Contemporary Zakat Issues Symposium (Bahrain, 1994):** I confirmed the symposium took place, but **not its recommendation text on shares. (unverified)**

**App implication:**
- Trading intent: 2.5% × market value.
- Long-term hold: 2.5% × (zakatable assets per share × shares). If that is unknown, use a user-supplied ratio or 2.5% × dividends received.

## 7. Jewelry (الحلي)

- **Women's personal-use, permissible jewelry (الحلي المعد للاستعمال المباح):** **not zakatable** according to the **jumhur (Maliki, Shafi'i, Hanbali)**. It is **zakatable according to the Hanafis**, which is also one Shafi'i view and one narration from Ahmad. Verified (secondary): dorar.net/feqhia/2134. Dorar presents the obligation view as stronger; the jumhur attribution comes from Ibn Baz's Fatawa Nur 'ala al-Darb (zakat 020). islamqa 221758 is consistent.
- **Prohibited-use jewelry (for example, men's gold)** and gold **held for investment, saving or trade:** zakatable **by consensus**. The consensus is reported by al-Nawawi and al-Rafi'i (dorar.net/feqhia/2136). The investment-gold consensus is standard; no single source citation (unverified).
- **App implication:** jewelry toggle `HANAFI_INCLUDE_JEWELRY`. Always include investment gold by weight × price.

## 8. Residence, vehicles, personal items, and real estate

- **Personal residence, vehicle, furniture, tools and personal-use items:** exempt. The basis is the hadith "ليس على المسلم في عبده ولا فرسه صدقة" (Bukhari 1464, Muslim 982; hadith numbers unverified against an edition). AAOIFI SS35 §4/1 exempts operational fixed assets but taxes the unspent income they generate (secondary quote).
- **Real estate held for sale:** trade goods (عروض التجارة) at **market value** on the zakat date. AAOIFI SS35 includes "real estate held for trade" (secondary); the jumhur agree.
- **Rental property: IIFA Resolution 2 (2/2)**, 2nd session, Jeddah, 10–16 Rabi' al-Awwal 1406 / 22–28 Dec 1985, "Zakāh on Real Estates and Leased Non-Agricultural Lands". Verified (primary): https://iifa-aifi.org/en/32196.html
  - The property itself is **not** zakatable.
  - The **yield (rent)** is zakatable at 2.5% "after the elapsing of the one-year period from the date of its actual receipt", if other conditions are met.
  - In practice, the rent still held on the zakat date is added to cash. The resolution number in your question was correct: **2 (2/2)**.
  - A minority view, not adopted, applies 5–10% on rent by analogy with crops (Qaradawi). (unverified chapter)

## 9. Receivables (الديون التي للمزكي)

**IIFA Resolution 1 (1/2)**, "Zakāh on Debts", 2nd session, Jeddah, 22–28 Dec 1985. Verified (primary, English): https://iifa-aifi.org/en/32192.html . The Arabic wording of clause 2 is verified (secondary).
1. Zakat on a debt is due on the creditor **every year** if the debtor is **solvent and willing to pay** (مليئاً باذلاً).
2. If the debtor is **insolvent or procrastinating** (معسراً أو مماطلاً), zakat is due **after a year from the day of receipt**. The English page truncates this clause; the Arabic text says it is not owed for the past years.

Note that the correct number is **1 (1/2)**, not "1 (2/1)".

**Schools (unverified detail, standard fiqh summaries):**
- **Hanafi:** three tiers of debt, strong, medium and weak (قوي/متوسط/ضعيف), with different timing.
- **Maliki:** zakat for **one year** on receipt of a loan or trade-debt. A trader who sells continuously (مدير) zakats good debts every year.
- **Shafi'i and Hanbali:** a debt that is hoped to be recovered (مرجو) is zakated for every year. The Hanbali view defers payment until receipt.
- islamqa and the Qassim University summary agree that the stronger view is annual zakat on a collectible debt (مرجو). AAOIFI SS35 includes receivables **net of doubtful debts** (secondary).
- **App implication:** include `good` receivables every year. Exclude `doubtful` ones and zakat them for one year when received.

## 10. Cryptocurrency

- **IIFA Resolution 237 (8/24)** on Electronic Currencies, 24th session, Dubai, 4–6 Nov 2019. **No ruling:** it says the issues "require more research and discussions" and recommends further study. **Zakat is not addressed.** Verified (primary): https://iifa-aifi.org/en/5980.html
- **AAOIFI:** I found no issued Shari'ah standard on crypto or its zakat as of 2026. Claims online that "Standard 59/62 covers crypto" appear to be false; SS62 is Sukuk. (Verified negative via secondary; not exhaustive.)
- **There is no binding resolution from IIFA or AAOIFI.** Common practice treats crypto held as an asset like cash or trade goods (2.5% of market value), but this is **(unverified)** as an institutional ruling. Label it as such in the UI.

## 11. Retirement, pensions, end-of-service (مكافأة نهاية الخدمة / الراتب التقاعدي)

**IIFA Resolution 143 (1/16)**, 16th session, Dubai, 9–14 Apr 2005, "Zakāh on Restricted Accounts, Islamic Insurance Companies, Security Deposits, and End-of-Service Benefits", clause Sixth. Verified (primary): https://iifa-aifi.org/en/32897.html
- **End-of-service award, pension and retirement lump sum:** no zakat on the employee during service, because they lack full ownership (الملك التام). Once a decision to pay is made, the employee becomes the full owner and adds it to zakatable assets.
- **Saving award (employee contributions):**
  - In an account in the employee's name that they **control**: zakatable annually.
  - If they have **no right to control** it: no zakat until receipt, then zakat for **one year** only.
- The same reasoning applies by analogy to locked pensions (for example 401k or IRA with penalties). That analogy is **not** in the resolution; it is (unverified) as a ruling.

## 12. Kuwait Zakat House and AAOIFI materials (not extracted)

- KZH "أحكام وفتاوى الزكاة والصدقات والنذور والكفارات" (2019): https://webapps.zakathouse.org.kw/pdf/ahkam2019.pdf
- KZH "دليل الإرشادات لمحاسبة زكاة الشركات": https://webapps.zakathouse.org.kw/pdf/zakatc2020.pdf
- KZH calculator: https://www.zakathouse.org.kw/calculate.aspx ; shares calculator: https://www.zakathouse.org.kw/calculat.aspx
- The "Fatawa wa Tawsiyat Nadawat Qadaya al-Zakat al-Mu'asira" compilation was not found online in text form. (unverified)
- AAOIFI SS35 official text (members area): https://cis.aaoifi.com ; secondary reproduction: https://islamicmarkets.com/publications/zakah-scope-of-standard
- IIFA resolutions e-book (sessions 1–25): https://iifa-aifi.org/wp-content/uploads/2024/07/IIFA-Resolutions-Ebook-2024.pdf

## Corrections to the question's assumptions

- Res. 21 (9/3) is correct, but it **sets no nisab**. The "lower of the two nisabs" (أدنى النصابين) rule comes from the **MWL** Fiqh Council, not IIFA.
- The debts resolution is **1 (1/2)** and the rental resolution is **2 (2/2)**. Both are from the 2nd session.
- The crypto resolution 237 (8/24) is correct, but it **postponed** the ruling.
- Res. 28 (3/4) is refined by **Res. 121 (3/13)** of 2001.
- The pensions resolution is **143 (1/16)** of 2005.

## 13. The Hanafi method as built (checked 2026-12-05)

Hanafi fatwa sources, used by `Zakat::Methodology::SCHOOLS["hanafi"]`. They are fatwa-site answers
(verified secondary); the classical references they cite were not opened.

| Rule | Hanafi position | Source |
|---|---|---|
| Gold nisab | 20 mithqal = **87.48 g** (mithqal 4.374 g); silver 200 dirhams = 612.36 g. Other schools: 85 g / 595 g | Askimam: https://islamqa.org/hanafi/askimam/2324/ ; Mufti Online: https://islamqa.org/hanafi/muftionline/45676/calculation-of-nisaab-of-silver/ |
| Nisab for money | Many Hanafi muftis use the nisab **more beneficial to the poor**, which today is silver (citing Mufti Taqi Usmani, *Fiqhi Maqalat* 1/31). **The app uses gold, at the user's choice**, and shows silver as the other view | https://islamqa.org/hanafi/askimam/11190/which-nisaab-of-zakaat-to-use/ |
| Hawl | Nisab is needed at the **start and end** of the year; dips in between are ignored unless net wealth reaches **zero**, which cancels the anniversary | Darul Iftaa Birmingham: https://daruliftabirmingham.co.uk/wealth-drops-below-the-nisab-amount/ ; https://islamqa.org/hanafi/muftionline/97748/wealth-decreasing-below-the-amount-of-nisaab/ |
| Below nisab on the zakat date | No zakat for that year; a new year starts when nisab is reached again | Darul Iftaa Birmingham: https://daruliftabirmingham.co.uk/?p=27919 |
| Money gained during the year | Joins the nisab already held and is zakated on the same date | SeekersGuidance: https://seekersguidance.org/answers/zakat/must-i-pay-zakat-on-assets-that-i-acquired-at-the-end-of-the-year |
| Jewelry | Gold and silver jewelry is zakatable even when worn | dorar.net/feqhia/2134 (see §7) |
| Debts you owe | Debts owed to people reduce zakatable wealth; for long-term loans only the **current year's instalments** (Kifayat al-Mufti; Mufti Ismail Moosa). A minority (e.g. Darul Iftaa Leicester) deducts no long-term loans | https://islamqa.org/hanafi/fatwaa-dot-com/157675/how-to-deduct-debts-when-calculating-zakat/ ; https://islamqa.org/hanafi/daruliftaa/8395/zakat-on-long-and-short-term-loans/ |
| Money owed to you | **Strong** debt (loan, sale price) the debtor acknowledges: zakat every year (payable annually or for all years on receipt). **Medium/weak** (price of personal items, mahr, wages): only once received. **Bad debt**: none; once recovered, zakat only from that year, i.e. it joins the user's money | Mufti Online: https://islamqa.org/hanafi/muftionline/46427/do-you-have-to-pay-zakat-on-owed-debts/ ; Askimam: https://islamqa.org/hanafi/askimam/102373/zakat-on-strong-debts/ |

| Unpaid zakat from earlier years | A debt: subtracted from zakatable wealth until paid (Shaykh Abu Usamah, citing al-Durr al-Mukhtar with Radd al-Muhtar 2/282; Darul Iftaa Mahmudiyyah, Zambia: set the unpaid amount aside and calculate on the remainder). **Other view:** MuftiOnline (Mufti Zakaria Makada) does not count it among the year's debts | https://islamqa.org/hanafi/qibla-hanafi/36185/is-unpaid-zakat-from-previous-years-treated-as-a-liability/ ; https://islamqa.org/hanafi/daruliftaazambia/134555/is-previously-unpaid-zakaat-a-liability-when-calculating-zakaat/ ; https://islamqa.org/hanafi/muftionline/97392/discharging-the-zakaat-of-previous-years/ |
| Whose jewelry | Zakat is due from the owner; a wife's jewelry is her zakat (the user marks it "Not mine") | general principle of ownership (milk tamm) |

**Not modelled:** the Hanafi rule that someone whose zakatable wealth is all gold uses the gold nisab
while mixed wealth uses the lower nisab; and the separate medium/weak debt tiers (the user unticks
"can pay" for those, which the account's explanation says).

## 14. The Shafi'i method as built (checked 2026-12-05)

Shafi'i fatwa sources, used by `Zakat::Methodology::SCHOOLS["shafii"]`. Fatwa-site answers (verified
secondary); the classical references they cite were not opened.

| Rule | Shafi'i position | Source |
|---|---|---|
| Nisab | Gold 20 mithqal = **85 g**; silver 200 dirhams = 595 g. For paper money contemporary scholars differ: gold (al-Azhar, al-Qaradawi), silver (Qadi Abd al-Rahman Bakir al-Hadrami, a contemporary Shafi'i jurist; Sa'id Sabiq), or the lower of the two. **The app uses gold, at the user's choice** | SeekersGuidance, Dr. Muhammad Abu Bakr Badhib: https://seekersguidance.org/answers/shafii-fiqh/how-is-zakat-on-wealth-calculated-shaykh-dr-muhammad-abu-bakr-badhib/ |
| Paper money | Zakatable in the Shafi'i school (al-Nawawi's wording against non-gold/silver coins predates paper money as currency) | SeekersGuidance, Shaykh Farid Dingle: https://seekersguidance.org/answers/shafii-fiqh/proof-zakat-fiat-currency-shafii-fiqh/ |
| Hawl | Nisab must last the whole year; any drop restarts it (as the majority) | §3 |
| Money gained during the year | Its own year; paying it early with the main zakat is allowed | dorar.net/feqhia/2432 (§4) |
| Debts you owe | **Not subtracted.** The strongest (adh-har) Shafi'i position: debt doesn't exempt from or reduce zakat, even when debts exceed assets (Mughni al-Muhtaj; al-Minhaj al-Qawim) | Darul Iftaa Jordan: https://islamqa.org/shafii/darul-iftaa-jordan/226013/ ; Qibla, Shaykh Hamza Karamali: https://islamqa.org/shafii/qibla-shafii/33932/zakat-debts-zakat-and-sadaqa/ |
| Money owed to you | Solvent, willing debtor: zakat due whether collected or not (al-Mawardi, al-Hawi). Insolvent or procrastinating debtor: nothing until repaid, then zakat **for the years it was owed** ("the more correct opinion of Shafi'i", al-Mawsu'a al-Fiqhiyya; al-Umm). Each year's zakat is taken off before the next (250, then 243.75 on 10,000) | SeekersGuidance, Dr. Badhib: https://seekersguidance.org/answers/shafii-fiqh/is-zakat-obligatory-on-debts-that-are-not-expected-to-be-repaid/ ; Qibla, Shaykh Amjad Rasheed (no school named on the page): https://islamqa.org/shafii/qibla-shafii/33536/on-repaid-debt-am-i-obliged-to-pay-zakat-on-it-how-do-i-calculate-the-amount/ |
| Jewelry | A woman's jewelry kept for wearing isn't zakatable unless hoarded | Darul Iftaa Jordan: https://islamqa.org/shafii/darul-iftaa-jordan/226236/womans-jewelry-isnt-liable-for-zakah-unless-hoarded/ (title read; body not opened) |
| Unpaid zakat from earlier years | No direct Shafi'i answer found (Qibla 33540 doesn't address it). The app keeps it owed and doesn't subtract it, inferred from debts not reducing zakat | — |

**Not modelled:** trade goods valued only at the end of the year; gold and silver not combined to
reach the nisab; the years of a repaid doubtful debt are counted from the loan's first record in Sure,
not the day it was lent.

## 15. The Hanbali method as built (checked 2026-12-05)

Hanbali sources, used by `Zakat::Methodology::SCHOOLS["hanbali"]`. Al-Mughni was read on Arabic
Wikisource and Zad al-Mustaqni' in Shaykh Khalid al-Mushayqih's commentary on Islamweb (primary text
quoted on the page); the rest are fatwa-site answers.

| Rule | Hanbali position | Source |
|---|---|---|
| Nisab | Gold 20 mithqal ("ليس عليكم في الذهب شيء حتى يبلغ عشرين مثقالا") = 85 g. For paper money the Council of Senior Scholars, the Permanent Committee and Ibn Baz use the lower of the gold and silver nisabs, which today is silver (595 g); IslamQA concludes silver. **The app uses gold, at the user's choice** | al-Mughni: https://ar.wikisource.org/wiki/المغني_-_كتاب_الزكاة ; IslamQA: https://islamqa.info/en/answers/370380 |
| Hawl | "وإن نقص النصاب في بعض الحول ... انقطع الحول": a drop below nisab during the year breaks it (as the majority) | Zad al-Mustaqni': https://audio.islamweb.net/audio/lectures/fullcontent/347087 |
| Money gained during the year | Its own year; paying zakat early once nisab is held is allowed (al-Mughni, "جواز تقديم الزكاة"; two narrations on paying for more than one year) | al-Mughni; dorar.net/feqhia/2432 (§4) |
| Debts you owe | "ولا زكاة في مال من عليه دين ينقص النصاب ولو كان المال ظاهراً، وكفارة كدين". The well-known (mashhur) position: with 100,000 and a debt of 90,000, zakat on 10,000. Debts owed to Allah count like debts to people. The relied-upon narration does **not** first set the debt against belongings you could sell (al-Qadi's narration does). No "due now" limit in the texts, so long-term debts count in full; **the user chose the next 12 months (AAOIFI)** | Zad al-Mustaqni' (al-Mushayqih); al-Mughni ("لا زكاة على من كان معه مائتا درهم وعليه دين"); Alukah, Dr. Ahmad al-Khalil, "شروط الدين المانعة للزكاة": https://www.alukah.net/alaqeel/1/69778/ |
| Unpaid zakat from earlier years | **Subtracted.** Ahmad on 1,000 dirhams unpaid for years: "يزكى في أول سنة خمسة وعشرين ثم في كل سنة بحساب ما بقي". Ibn Aqil held that a debt of zakat doesn't cancel zakat (al-Mughni prefers the first) | al-Mughni |
| Money owed to you | "ومن كان له دين ... على مليء أو غيره أدى زكاته إذا قبضه لما مضى": zakat for all past years once received, whether the debtor was solvent or not. A solvent debtor's debt is counted every year in the app (paying before receipt is allowed); a doubtful one owes every year once repaid, each year's zakat taken off before the next | Zad al-Mustaqni'; SeekersGuidance, Dr. Muhammad Fayez Awad: https://seekersguidance.org/answers/hanafi-fiqh/which-debts-affect-zakat-for-both-debtor-and-creditor/ |
| Jewelry | No zakat on jewelry a woman wears or lends out: the dominant Hanbali view (Ibn Qudama). Ibn Baz held worn jewelry zakatable | Islamweb 286222: https://www.islamweb.net/en/fatwa/286222/ ; Ibn Baz: https://abdurrahman.org/2015/06/13/obligation-of-paying-zakah-on-jewelry-that-is-worn-intended-to-be-worn-or-borrowed/ |

**Not modelled:** trade goods valued against whichever of gold and silver is better for the poor;
long-term debts in full (the user chose the next 12 months); the years of a repaid doubtful debt
are counted from the loan's first record in Sure.

## 16. The Maliki method as built (checked 2026-12-05)

Maliki sources, used by `Zakat::Methodology::SCHOOLS["maliki"]`. Malik's al-Muwatta was read on
sunnah.com (Book 17, Arabic and English), Ibn Rushd's Bidayat al-Mujtahid on Arabic Wikisource,
al-Qarafi's al-Dhakhira (which quotes Ibn al-Qasim, Sanad and Ibn Rushd's al-Muqaddimat) in the
Islamweb library, and Ibn Qudama's al-Mughni on Arabic Wikisource.

| Rule | Maliki position | Source |
|---|---|---|
| Nisab | Twenty dinars of gold or two hundred dirhams of silver (= 85 g of gold). Gold and silver are added together to reach the nisab (Malik and Abu Hanifa; al-Shafi'i doesn't) | al-Muwatta 17 (hadith 11); Bidayat al-Mujtahid: https://ar.wikisource.org/wiki/بداية_المجتهد_-_كتاب_الزكاة |
| Hawl | The nisab must last the year (as the majority). Profit follows the year of the money that earned it, "سواء كان الأصل نصابا أو أقل من نصاب"; other money gained (gifts, salary) has its own year | Bidayat al-Mujtahid (المسألة الثانية والثالثة) |
| Paying early | "وأما ... جواز إخراج الزكاة قبل الحول، فإن مالكا منع ذلك". Later Maliki scholars allow it about a month before (with dislike); al-Qarafi: "لا ينبغي إخراج زكاة عين ولا ماشية قبل الحول إلا بيسير" | Bidayat al-Mujtahid; dorar.net/feqhia/2432 |
| Debts you owe | Malik: "the man who owes a debt, and has goods which are worth enough to pay off the debt, and also has ready money which is zakatable ... pays the zakat on the ready money". Ibn Rushd: "الدين يمنع الزكاة الناض فقط إلا أن يكون له عروض فيها وفاء من دينه". Al-Dhakhira: the debt is set against "كل ما يباع عليه في دين الفلس", including debts owed to him that he expects to collect; debts due now or later ("حالة أو مؤجلة") both count. **The user chose the next 12 months for long-term loans (AAOIFI)** | al-Muwatta 17 (hadith 19): https://sunnah.com/malik/17 ; al-Dhakhira: https://islamweb.net/ar/library/content/92/302/ |
| Unpaid zakat from earlier years | Ibn al-Qasim (via Ibn Rushd's al-Muqaddimat, quoted in al-Dhakhira): "دين يسقطها وإن كان له عروض تفي به، وهو دين الزكاة": a debt of zakat cancels zakat even when goods could pay it. Sanad reports the well-known position among Ibn al-Qasim's followers as setting it against goods like other debts (the other view). Ibn Qudama gives Ahmad's 1,000-dirham rule ("ثم في كل سنة بحساب ما بقي") and adds "وهذا قول مالك والشافعي" | al-Dhakhira; al-Mughni |
| Money owed to you | Malik: "the lender of it does not pay zakat on it until he gets it back. Even if it stays with the borrower for a number of years ... the lender only has to pay zakat on it once." Ibn Rushd: "يزكيه لحول واحد وإن أقام عند المديان سنين إذا كان أصله عن عوض"; an inheritance owed to you starts a new year. Dar al-Ifta (citing al-Dasuqi): one year whether the debt was hoped for or not; if collection was delayed to avoid zakat, Ibn al-Qasim has it owe every past year | al-Muwatta 17 (hadith 19); Bidayat al-Mujtahid; Dar al-Ifta 23878: https://www.dar-alifta.org/ar/fatwa/details/23878 |
| Jewelry | A'isha and Ibn Umar took no zakat from the jewelry the girls in their care wore. Malik: unminted gold and silver, and jewelry "not used for wearing", owe zakat every year | al-Muwatta 17 (hadith 10, 11) |

**Not modelled:** an occasional seller (محتكر) paying on goods once when sold; profit joining the
year of a principal below the nisab; the one-month limit on paying early; a loan whose collection was
delayed to avoid zakat; long-term debts in full (the user chose the next 12 months); which belongings
count is decided by the account's treatment (home, car, personal items, rental property, exempt jewelry,
money lent to someone who can pay), not by what a court would sell.
