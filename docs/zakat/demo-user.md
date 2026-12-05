# Zakat demo user

A small household with round numbers that exercises every rule, so each figure
on the Zakat page can be checked by hand: **$20,000 of zakatable wealth, $500 of zakat.**

```bash
bin/rails zakat:demo
```

The task resets and rebuilds the user each time it runs. Sign in at
http://localhost:3000/zakat as `zakat.demo@example.com`, with the local-only
password in [`lib/tasks/zakat_demo.rake`](../../lib/tasks/zakat_demo.rake) (`ZakatDemo::PASSWORD`).
All dates are fixed, so the results below don't change, except the nisab and
gold price for *today*, which follow the live gold price.

Wealth stays above $14,342 for the whole current zakat year. That was the highest
nisab of the year (gold peaked in Feb 2026), so the only reset is the deliberate one.

## The story (Checking account)

| Date | Event | Checking | What the hawl does |
|---|---|---|---|
| 2024-06-01 | Account opened | $5,000 | Below nisab (≈ $6,400 then): no hawl |
| 2024-08-01 | Salary +$15,000 | $20,000 | Reaches nisab: **hawl 1 starts** |
| 2025-03-01 | Car repair and tuition −$17,000 | $3,000 | Below nisab ($7,784 that day): **hawl resets** (red dot) |
| 2025-03-10 | Bonus +$7,000; the other accounts open | $10,000 | Wealth $20,000, above nisab: **hawl 2 starts** |
| 2026-02-27 | 354 days later | $10,000 | **Zakat due: $500** (green dot); hawl 3 starts |
| 2026-03-05 | Zakat payment −$400 (category "Zakat") | $9,600 | **Partly paid, $100 still to pay** |
| 2026-10-01 | Omar repays $400 | $10,000 | One year of zakat on it: **$10** |
| 2027-02-16 | | | Next zakat date |

Hawl 1 never completed because of the reset on 2025-03-01. Under the majority
view, one day below nisab restarts the year.

## How each account counts (today)

| Account | Balance | Treatment | Counted | Rule |
|---|---|---|---|---|
| Checking | $10,000 | Cash | **+$10,000** | IIFA Res. 21 |
| Savings | $6,000 | Cash | **+$6,000** | IIFA Res. 21 |
| Brokerage | $2,000 | Shares held for trading | **+$2,000** | IIFA Res. 28 |
| Index fund (long term) | $4,000 | Shares held long term, 25% | **+$1,000** | IIFA Res. 28 and 121 |
| Bitcoin | $1,000 | Cryptocurrency | **+$1,000** | Assumption; IIFA Res. 237 gave no ruling |
| Gold bars | $1,000 | Gold held as savings | **+$1,000** | Agreed by all schools |
| Loan to Ahmad | $1,000 | Money owed to me, debtor can pay | **+$1,000** | IIFA Res. 1 |
| Loan to Omar | $600 left | Money owed to me, debtor **can't** pay | $0 | IIFA Res. 1 |
| Wedding jewelry | $2,000 | Personal jewelry | $0 | Majority view |
| Home | $100,000 | Personal use | $0 | Hadith |
| Rental apartment | $50,000 | Rental property | $0 | IIFA Res. 2 |
| Car | $10,000 | Personal use | $0 | Hadith |
| Vanguard 401(k) | $10,000 | Retirement, no access | $0 | IIFA Res. 143 |
| Credit card | $1,000 | Debt due now | **−$1,000** | AAOIFI SS 35 |
| Car loan | $6,000 | Long-term, $1,000 due in 12 months | **−$1,000** | AAOIFI SS 35 |

- Counted assets: 10,000 + 6,000 + 2,000 + 1,000 + 1,000 + 1,000 + 1,000 = **$22,000**
- Debts: 1,000 + 1,000 = **$2,000**
- **Zakatable wealth: $20,000**, above the nisab (85 g × today's gold price ≈ $10,400)

The defaults come from the account type and name, for example "Wedding jewelry",
"Gold bars", "Loan to…", "Rental…" and "401(k)". The demo only sets the index
fund's 25%, the car loan's $1,000 for the next 12 months and Omar's "can't pay".

## The zakat figures

| Figure | Calculation | Result |
|---|---|---|
| Zakat due on 2026-02-27 | 2.5% × $20,000 | **$500** |
| Paid | $400 payment in the "Zakat" category | Partly paid |
| Still to pay | 500 − 400 | **$100** |
| Next zakat on 2027-02-16 | 2.5% × $20,000 | $500 |
| + Omar's repayment | 2.5% × $400 | $10 |
| **Expected next zakat** | | **$510** |

## Things to try

1. **Pay the rest:** add a $100 expense in the "Zakat" category. 2026-02-27 turns **Paid**.
2. **Remove the reset:** edit the 2025-03-01 expense from $17,000 to $10,000 (Checking stays at $10,000, above that day's $7,784 nisab). The red dot disappears, the first hawl completes on 2025-07-21 ($675 on $27,000), and the latest zakat date becomes 2026-07-10 ($665 on $26,600). The $400 paid on 2026-03-05 now counts as paid early toward it.
3. **Change the zakat year** to Solar: the rate becomes 2.577%, the year is 365 days, and the dates and amounts move.
4. **Tick "The debtor can and will pay me back"** on Loan to Omar: +$600 is counted.
5. **Set Bitcoin to "Not mine"**: wealth drops to $19,000 and zakat to $475.
6. **Mark the Rental apartment "Held for sale"**: +$50,000 counted as trade goods.
7. **Switch the Method to Hanafi** (nisab 87.48 g of gold, about $10,744):
   - The wedding jewelry now counts: wealth is **$22,000**.
   - The dip to $3,000 on 2025-03-01 no longer restarts the year, so the first year runs from
     2024-08-01 and zakat was due on **2025-07-21: $550** (2.5% × $22,000). That date is before
     payments are tracked, so it shows as not tracked.
   - The next zakat date is **2026-07-10: $540** (2.5% × $21,600, after the $400 payment). The
     $400 paid on 2026-03-05 counts as paid early toward it, so **$140 is still to pay**.
   - Omar's repaid $400 has no zakat of its own; it is already in Checking.
   - The $140 still unpaid is a debt under Hanafi: the Debts group shows **Zakat still to pay
     −$140**, so wealth is **$21,860** ($24,000 − $2,000 debts − $140).
   - Next zakat: **2027-06-29, $546.50** (2.5% × $21,860). Paying the $140 first gives the same
     amount: cash drops by $140 and the debt disappears.
   - Hover the Nisab and Zakatable wealth info icons: they now say 87.48 g and that jewelry counts.
   - Open the assistant: the greeting says it answers by the Hanafi method.
8. **Switch the Method to Shafi'i** (nisab 85 g of gold, about $10,440, as the general method):
   - Debts aren't subtracted: the Credit card and Car loan move to "Not counted" and wealth is
     **$22,000** (the wedding jewelry is exempt again).
   - The dip on 2025-03-01 still restarts the year, so the zakat date stays **2026-02-27**:
     **$550** (2.5% × $22,000), $400 paid, **$150 still to pay**.
   - Omar's loan was recorded on 2025-03-10 and repaid on 2026-10-01 (570 days, one full year):
     **$10** for that year.
   - Next zakat: **2027-02-16, $560** ($550 + $10).
9. **Switch the Method to Hanbali** (nisab 85 g of gold, as the general method):
   - Debts are subtracted as under the general method, and the dip on 2025-03-01 still restarts
     the year, so the zakat date stays **2026-02-27: $500**, $400 paid, **$100 still to pay**.
   - The $100 still unpaid is a debt under Hanbali: the Debts group shows **Zakat still to pay
     −$100**, so wealth is **$19,900** ($22,000 − $2,000 debts − $100).
   - Omar's loan was recorded on 2025-03-10 and repaid on 2026-10-01 (570 days, one full year):
     **$10** for that year, as under Shafi'i.
   - Next zakat: **2027-02-16, $507.50** (2.5% × $19,900 = $497.50, plus $10).
   - The Rules tab lists the Hanbali texts' full-debt rule and the silver nisab as other views.
10. **Switch the Method to Maliki** (nisab 85 g of gold, as the general method):
    - The Home, Car and Rental apartment are worth far more than the $2,000 of debts, so both
      debt cards move to "Not counted" with the note that belongings can pay them.
    - Loan to Ahmad isn't counted each year (it shows the repayment form instead), so the
      zakat date **2026-02-27** owes **$525** on $21,000, $400 paid, **$125 still to pay**.
    - The $125 is subtracted in full: wealth is **$20,875** ($21,000 − $125).
    - Omar's $400 repayment owes **one year: $10**.
    - Next zakat: **2027-02-16, $531.88** (2.5% × $20,875 = $521.88, plus $10).
    - The Rules tab lists the Maliki texts' full-debt rule, Malik's ban on paying early and
      Sanad's report on unpaid zakat as other views.
11. **Ask the assistant** (with an AI key set): "How much zakat do I owe and why?"
