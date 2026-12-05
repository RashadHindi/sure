# Zakat

Sure calculates each user's expected zakat from the records already in the app,
explains every amount with the rule and source behind it, and keeps the result
current as records change.

- Page: **Zakat** in the sidebar (`/zakat`), in five tabs: **Overview** (the answer and the totals), **Accounts** (searchable, filtered by counted / debts / not counted), **Calculation**, **History** (chart, zakat dates and payments, monthly breakdown) and **Rules**. On this page the assistant sidebar becomes a zakat-only AI assistant (on phones, **Ask AI** in the header; see [ai-assistant.md](ai-assistant.md)). `?tab=` opens a tab directly, and saving a change returns to the same tab.
- Assistant: ask the chat "How much zakat do I owe, and why?" (`get_zakat` tool).
- Detailed research notes with every citation: [research-notes.md](research-notes.md).
- A demo user with round numbers and every expected figure: [demo-user.md](demo-user.md) (`bin/rails zakat:demo`).

## Methods

The user picks a method next to the zakat year at the top of the page (**Method**,
saved on `ZakatProfile#methodology`). **General** is the default; **Hanafi**,
**Maliki**, **Shafi'i** and **Hanbali** are the four schools. Each method is a set of settings in `Zakat::Methodology::SCHOOLS`, and
the calculator, the Rules tab, every account's explanation and source, and the AI
assistant's rule book all read the chosen one.

### General

For people who follow no specific school and want to pay their zakat with
confidence. It takes:

1. **The International Islamic Fiqh Academy (IIFA, مجمع الفقه الإسلامي الدولي)**
   resolutions wherever one exists.
2. **The majority view (الجمهور: Maliki, Shafi'i, Hanbali)** where the schools differ
   and IIFA has not ruled.
3. **Yusuf al-Qaradawi** (*Fiqh al-Zakah*) for the nisab of money: gold.
4. **AAOIFI Shari'ah Standard 35** for deducting debts and for the solar-year rate.

### Hanafi

Follows the Hanafi school where it differs from the general method. Everything not
listed here is the same as the general method.

| Rule | General | Hanafi | Hanafi source |
|---|---|---|---|
| Nisab | 85 g of gold | **87.48 g of gold** (20 mithqal at 4.374 g) | Askimam (Mufti Ebrahim Desai) |
| Dips below nisab | Any day below nisab restarts the year | **Only the start and end of the year count.** A dip in between is ignored unless wealth falls to zero. Below nisab on the zakat date: no zakat that year, and a new year starts when nisab is reached again | Darul Iftaa Birmingham |
| Jewelry worn for personal use | Exempt | **Counted.** Zakat is due from the owner: jewelry that belongs to a wife or anyone else is marked "Not mine" | Hanafi school (dorar.net) |
| Money owed to you that the debtor can't pay | When repaid, one year of zakat on it | **No zakat of its own:** the repaid money joins the user's other money and counts on the next zakat date | Mufti Online; Askimam |
| Money gained during the year | Counted on the zakat date as paying early | Counted on the zakat date because it joins the wealth already held (al-mal al-mustafad) | SeekersGuidance |
| Long-term loans | Next 12 months of instalments (AAOIFI) | Same, from contemporary Hanafi fatwas | Kifayat al-Mufti; Fatwaa.com |
| Zakat still unpaid from an earlier zakat date | Stays owed; not subtracted | **Subtracted as a debt** until paid, on each later zakat date and in today's wealth (shown as "Zakat still to pay" in the Debts group). Only tracked zakat dates count | al-Durr al-Mukhtar with Radd al-Muhtar (Qibla.com); MuftiOnline disagrees and is shown as the other view |

Every tab follows the picked method: tooltips (nisab grams, the hawl rule, what zakatable
wealth includes), the overview message, the reason a zakat year restarted, the Rules tab
steps and limits, and each account's explanation and source. Under Hanafi, a doubtful debt
has no repayment form (repaid money is already in the user's accounts), and when wealth is
below nisab today but the zakat year is still running, the page says so and gives the date
nisab is checked again instead of a $0 zakat.
The user chose the gold nisab for the Hanafi method. Many Hanafi muftis measure money
against the silver nisab (612.36 g) instead; the Rules tab and the assistant show that
as the other view. Classical Hanafi texts use the gold nisab only when someone's
zakatable wealth is all gold; the app uses 87.48 g of gold for everyone.

### Shafi'i

Follows the Shafi'i school. Everything not listed here is the same as the general
method (the 85 g gold nisab held for the whole year, worn jewelry exempt, shares,
pensions, rental property and crypto).

| Rule | General | Shafi'i | Shafi'i source |
|---|---|---|---|
| Nisab | 85 g of gold | **85 g of gold** (20 mithqal), chosen by the user; silver (595 g), used by some contemporary Shafi'i jurists, is the other view | SeekersGuidance (Dr. Badhib) |
| Debts you owe | Subtracted (debts due now in full, next 12 months of long-term loans) | **Not subtracted at all**, overdrawn accounts included. The strongest Shafi'i position: debt doesn't cancel or reduce zakat | Darul Iftaa Jordan (Mughni al-Muhtaj); Qibla (Shaykh Hamza Karamali) |
| Money owed to you that the debtor can't pay | When repaid, one year of zakat | **When repaid, zakat for every full year it was owed** (counted from the loan's first record in Sure), each year's zakat taken off the amount before the next | SeekersGuidance (al-Umm; al-Hawi; al-Mawsu'a); Qibla (Shaykh Amjad Rasheed) |
| Money gained during the year | Counted on the zakat date as paying early | Same calculation; the Shafi'i school gives it its own year and allows paying early | dorar.net |
| Unpaid zakat from earlier years | Stays owed | Stays owed (inferred: debts aren't subtracted in the school; no direct fatwa found) | — |

Under Shafi'i, debt cards sit in "Not counted" with the reason, the long-term loan
instalment field is hidden, and the repayment card says how many years were counted.

### Hanbali

Follows the Hanbali school (Zad al-Mustaqni', Ibn Qudama's al-Mughni). Everything not
listed here is the same as the general method (the 85 g gold nisab held for the whole
year, worn jewelry exempt, shares, pensions, rental property and crypto).

| Rule | General | Hanbali | Hanbali source |
|---|---|---|---|
| Nisab | 85 g of gold | **85 g of gold** (20 mithqal), chosen by the user; the Saudi Permanent Committee and Ibn Baz use whichever of gold and silver is lower (today silver, 595 g), shown as the other view | al-Mughni; IslamQA 370380 |
| Debts you owe | Subtracted (debts due now in full, next 12 months of long-term loans) | Same calculation. The school subtracts debts by their amount (Zad al-Mustaqni'); its texts subtract the **whole** long-term debt, but the user chose the next 12 months (AAOIFI), so the full-debt rule is the other view | Zad al-Mustaqni' (Sharh, al-Mushayqih, Islamweb); al-Mughni |
| Zakat still unpaid from an earlier zakat date | Stays owed; not subtracted | **Subtracted as a debt** until paid, as under Hanafi. Ahmad: pay 25 on 1,000 for the first year, "then each year on what remains". Ibn Aqil's contrary view is the other view | al-Mughni |
| Money owed to you that the debtor can't pay | When repaid, one year of zakat | **When repaid, zakat for every full year it was owed** (as under Shafi'i): Zad al-Mustaqni' makes no difference between a solvent debtor and any other | Zad al-Mustaqni'; al-Mughni |
| Money gained during the year | Counted on the zakat date as paying early | Same calculation; the Hanbali school gives it its own year and allows paying early once nisab is held | al-Mughni; dorar.net |
| Jewelry worn for personal use | Exempt | Exempt (the dominant Hanbali view); Ibn Baz's view that it is zakatable is the other view | al-Mughni (Islamweb 286222) |

Under Hanbali, unpaid zakat appears as "Zakat still to pay" in the Debts group, the long-term
loan keeps its instalment field, and the repayment card says how many years were counted.

### Maliki

Follows the Maliki school (Malik's al-Muwatta, Ibn Rushd's Bidayat al-Mujtahid,
al-Qarafi's al-Dhakhira). Everything not listed here is the same as the general
method (the 85 g gold nisab held for the whole year, worn jewelry exempt, shares,
pensions and crypto).

| Rule | General | Maliki | Maliki source |
|---|---|---|---|
| Nisab | 85 g of gold | **85 g of gold** (20 dinars). The school adds gold and silver together; the app adds all zakatable wealth together | al-Muwatta |
| Debts you owe | Subtracted (debts due now in full, next 12 months of long-term loans) | **First set against belongings** that could be sold to pay them (home, car, personal items, rental property, jewelry that isn't counted, money lent to someone who can pay); only what they don't cover is subtracted. Malik: "he pays the zakat on the ready money" when his goods can pay the debt. Long-term loans count by the next 12 months (the user's choice; the texts count the whole debt, shown as the other view) | al-Muwatta; al-Dhakhira |
| Zakat still unpaid from an earlier zakat date | Stays owed; not subtracted | **Subtracted in full** until paid, without being set against belongings (Ibn al-Qasim, via al-Dhakhira). Ibn Qudama gives Malik the same rule as Ahmad for unpaid years. Sanad's report that it is set against belongings is the other view | al-Dhakhira; al-Mughni |
| Money you lent | Counted every year if the debtor can pay; a doubtful debt owes one year once repaid | **Never counted each year.** Every repayment owes **one year** of zakat, whether or not the borrower could pay ("he only has to pay zakat on it once"). A loan the borrower can repay still counts as a belonging that covers your debts | al-Muwatta |
| Money gained during the year | Counted on the zakat date as paying early | Same calculation, but the wording says the school gives it its own year and allows paying only about a month early (Malik didn't allow it at all; shown as the other view). Profit follows the year of the money that earned it | Bidayat al-Mujtahid |
| Jewelry worn for personal use | Exempt | Exempt (A'isha and Ibn Umar took no zakat from it), and it counts as a belonging that covers debts | al-Muwatta |

The offset runs on every day of the series the zakat year is tracked on, not just
today: `Zakat::Calculator#wealth_series` subtracts only the debts that exceed that
day's belongings, and `#lines_on` reduces the largest debts first, with a note on
each covered debt. A debt fully covered shows in "Not counted". Each "Money owed to
me" card shows the repayment form, and repayments appear as "One year of zakat on
repaid loans".

A school is one entry in `Zakat::Methodology::SCHOOLS`, plus its sources in
`Zakat::SOURCES` and its other views in `Zakat::RuleBook`.

## Rules implemented

| Rule | What the app does | Source |
|---|---|---|
| Money is zakatable | Cash, bank balances and paper money take the ruling of gold and silver. | IIFA Res. 21 (9/3), Amman 1986 |
| Nisab | Value of **85 g of gold**, priced **for each day** from Yahoo Finance (COMEX gold futures, `GC=F`, ÷ 31.1035 g per troy ounce), converted with Sure's exchange rates. | al-Qaradawi, *Fiqh al-Zakah*; AAOIFI SS 35 (85 g) |
| Rate | 2.5% per lunar year (354 days). Users who prefer a Gregorian year choose 2.577% over 365 days. | IIFA Res. 21; AAOIFI SS 35 |
| Hawl (zakat year) | Starts on the first day net zakatable wealth reaches that day's nisab. **Resets on any day it falls below nisab**, including when a rise in the gold price lifts the nisab above your wealth. | Majority view (Maliki, Shafi'i, Hanbali) |
| One zakat date | When a hawl completes, zakat is due on **all** zakatable wealth held that day, including money gained during the year. The next hawl starts that day. | Paying early (ta'jil) once nisab is reached is allowed by the Hanafi, Shafi'i and Hanbali schools |
| Shares for trading | Full market value. | IIFA Res. 28 (3/4), 1988 |
| Shares held long term | Only the user's share of the companies' zakatable assets (a percentage the user enters). Until it's entered, the full value is counted as a precaution. | IIFA Res. 28 (3/4) and 121 (3/13), 2001 |
| Gold and silver savings | Full value. | Agreed by all schools |
| Jewelry for personal use | Exempt. | Majority view |
| Home, car, belongings | Exempt. | Hadith (Bukhari, Muslim) |
| Rental property | Property value exempt. Rent counts once it sits in cash accounts. | IIFA Res. 2 (2/2), 1985 |
| Property or goods held for sale | Full market value (trade goods). | AAOIFI SS 35 |
| Money owed to you | If the debtor can and will pay: counted every year. If not: not counted, and when repaid the user records the repayment and one year of zakat (2.5%) is added. | IIFA Res. 1 (1/2), 1985 |
| Retirement or pension you can't access | Exempt until paid out. | IIFA Res. 143 (1/16), 2005 |
| Cryptocurrency | Counted like cash at market value, clearly marked as an **assumption**. | IIFA Res. 237 (8/24), 2019 postponed a ruling |
| Debts due now (credit cards, other liabilities) | Deducted in full. | AAOIFI SS 35 |
| Long-term loans | Only the **next 12 months of instalments** are deducted: the loan's monthly payment × 12 when Sure knows it, or an amount the user enters. | AAOIFI SS 35 |

## Finding the hawl

The app does not ask for a start date. It reads the user's daily balances **from
their first record in Sure** (as far back as gold prices exist, Sept 2000) and
walks forward one day at a time:

1. On each day it compares net zakatable wealth with that day's nisab (85 g × that day's gold price).
2. The first day wealth reaches nisab starts a hawl.
3. Under the general method any day below nisab cancels it (majority view), and the next day at nisab starts a new one. Under the Hanafi method a dip only cancels it when wealth falls to zero, or when wealth is below nisab on the zakat date.
4. After 354 days (365 for a solar year), zakat is due on the wealth held that day, and the next hawl starts the same day.

Each hawl starts where the previous one ended, so the zakat date is anchored at
the **last day wealth fell below nisab**, which may be many years back. That is
why the whole history is read rather than a fixed window. Paying zakat is an
ordinary outflow, so if a payment takes wealth below nisab the next hawl
correctly restarts.

## Zakat paid

Payments are transactions in a category whose name contains "Zakat", "Zakah" or
"زكا", from accounts in the user's finances. They are applied to the oldest
unpaid zakat date first. Paying before a due date counts toward it (ta'jil), and
any surplus shows as paid in advance toward the next zakat. By default only the
most recent zakat date is tracked, so older years computed from history aren't
reported as unpaid. Users move "Track payments from" earlier to include them.

## How users use it

1. Open **Zakat**. No setup is needed: every account gets a default treatment
   from its type, subtype and name. For example: depository → cash, 401(k)/IRA → retirement,
   property → personal use, an "Other asset" named "Wedding jewelry" → personal jewelry,
   "Loan to Ahmad" → money owed to you.
2. Read the summary: zakatable wealth today against the nisab, the running hawl
   (start date, due date, days left), the expected zakat, and the last time zakat became due.
3. The chart shows the last two zakat years: wealth against the nisab line, the current
   hawl shaded, a red dot where the hawl restarted and a green dot where zakat became due.
4. The monthly breakdown estimates what zakat would be if the zakat date fell at each
   month end.
5. "How each account counts" shows each account's treatment, the amount counted or
   deducted, the rule in plain language and a link to its source. Changing a
   treatment saves on its own and recalculates.
6. "How we calculated this" lists the five steps with their sources and the
   limits below.

## Staying correct when records change

Nothing about the calculation is stored. Every visit computes it from the
**daily balances** Sure already maintains (`balances` table). When a user adds,
edits, deletes or imports transactions or valuations, including in earlier
months, Sure's sync re-materializes those balances, and the next calculation
uses them. `test/models/zakat/calculator_test.rb` covers this: inserting a
withdrawal 200 days ago resets the hawl, and deleting it restores the original
zakat date. `test/models/zakat/worked_example_test.rb` checks that every method
updates when an account, an expense, a back-dated income, a debt or an
account's treatment changes. Once the sync finishes, an open Zakat page
refreshes itself.

## Architecture

| Piece | Role |
|---|---|
| `Zakat::Methodology` | The rule set of each method (`SCHOOLS`: general, hanafi, shafii): nisab grams and metal, rate and hawl length per year type, hawl continuity, jewelry, zakat on repaid doubtful debts, debt deduction, and the source and explanation of each account treatment. |
| `Zakat::Treatment` | Per-account treatments, defaults from account type, subtype and name, and their sources. |
| `Zakat::HawlTracker` | Pure engine: walks daily wealth against daily nisab and emits `due` and `reset` events. Unit-tested on its own. |
| `Zakat::Calculator` | Builds the daily series from balances (forward-filled, converted at month-end rates), applies treatments, runs the tracker and returns a `Result`. |
| `GoldPrice` | Daily USD-per-gram cache. Fetched from Yahoo Finance (history) with a gold-api.com spot fallback; refreshed daily by `GoldPriceSyncJob`. Page loads retry a failing provider at most hourly. |
| `ZakatProfile` | Per-user settings (methodology, lunar or solar year, and the date payments are tracked from). |
| `ZakatAccountSetting` | Per-user, per-account treatment, plus the long-term share percentage, yearly loan instalments, and whether a debtor can pay. |
| `ZakatDebtReceipt` | Repayments on doubtful debts (one year of zakat each). |
| `Assistant::Function::GetZakat` | Exposes the same result to the AI assistant and MCP clients. |

**Permissions.** Zakat is a personal obligation, so profiles and treatments
belong to the **user**, not the family. The calculation only reads
`user.finance_accounts` (accounts the user owns, or that are shared with them
and included in their finances). Treatments and receipts can only be saved for
those accounts. No existing data or permission is changed.

## Assumptions

- Daily balances in Sure are the user's real holdings. Investment accounts use
  market value (cash + holdings).
- Foreign-currency balances and the gold price are converted at the month-end
  rate (today's rate for the current month), to keep rate lookups bounded.
- COMEX gold futures (`GC=F`) are used as the gold price. They usually sit slightly
  above spot, which makes the nisab slightly higher.
- Pure gold (24k) is assumed for the 85 g (Hanafi: 87.48 g) nisab.
- Accounts that Sure has not materialized balances for yet are treated as holding
  their current balance since they were created.
- A hawl that begins on the first day of the user's records may have begun
  earlier. The page warns when this happens.

## Not supported (known limits)

- The silver nisab.
- Under Maliki: an occasional seller's goods zakated once when sold (the app values goods held for sale every year), profit joining the year of a principal that was below the nisab, the one-month limit on paying early (payments made earlier still count toward the next zakat date), a loan whose collection was delayed to avoid zakat owing every past year, and long-term loans counted in full (the user chose the next 12 months).
- Under Shafi'i: trade goods valued only at the end of the year, and gold and silver not combined to reach the nisab.
- Under Hanbali: trade goods valued against whichever of gold and silver is better for the poor, and long-term loans subtracted in full (the user chose the next 12 months).
- Under Hanafi, Maliki and Hanbali, unpaid zakat is subtracted on zakat dates and from today's wealth, but a dip below nisab it causes in the middle of a year doesn't restart that year.
- Livestock, crops and fruit, minerals (rikaz), and zakat al-fitr.
- Business (company) zakat. Inventory and receivables can be approximated by
  marking accounts as trade goods or money owed to you.
- Gold by karat or weight. Gold is counted at the value recorded in Sure.
- Hijri-calendar dates in the UI, and entering a known zakat date by hand.
- Under the general method, unpaid zakat from earlier years is not deducted as a debt from later years' wealth (the Hanafi method deducts it).
- The exception that the Maliki and preferred Shafi'i views make for trade goods
  (nisab checked only at year end) is not applied separately.
- Wealth before the first record in Sure.

*This feature produces an estimate to help users prepare. It is not a fatwa.*
