# Zakat demo user

A small household with round numbers that exercises every rule, so each figure
on the Zakat page can be checked by hand.

```bash
bin/rails zakat:demo
```

The task resets and rebuilds the user each time it runs. It signs in as
`zakat.demo@example.com` with the local-only password in
[`lib/tasks/zakat_demo.rake`](../../lib/tasks/zakat_demo.rake) (`ZakatDemo::PASSWORD`).
All dates are fixed, so the results below don't change, except the nisab and
gold price for *today*, which follow the live gold price.

## The story (Checking account)

| Date | Event | Checking | What the hawl does |
|---|---|---|---|
| 2024-06-01 | Account opened | $5,000 | Below nisab (≈ $6,400 then): no hawl |
| 2024-08-01 | Salary +$15,000 | $20,000 | Reaches nisab: **hawl 1 starts** |
| 2025-03-01 | Car repair and tuition −$17,000 | $3,000 | Below nisab ($7,784 that day): **hawl resets** (red dot) |
| 2025-03-10 | Bonus +$27,000; the other accounts open | $30,000 | Back above nisab: **hawl 2 starts** |
| 2026-02-27 | 354 days later | $30,000 | **Zakat due: $1,135** (green dot); hawl 3 starts |
| 2026-03-05 | Zakat payment −$1,000 (category "Zakat") | $29,000 | Due is **partly paid**, $135 still to pay |
| 2026-10-01 | Omar repays $1,000 | $30,000 | One year of zakat on it: **$25** |
| 2027-02-16 | | | Next zakat date |

Hawl 1 never completed because of the reset on 2025-03-01. Under the majority
view, one day below nisab restarts the year.

## How each account counts (today)

| Account | Balance | Treatment | Counted | Rule |
|---|---|---|---|---|
| Checking | $30,000 | Cash | **+$30,000** | IIFA Res. 21 |
| Savings | $10,000 | Cash | **+$10,000** | IIFA Res. 21 |
| Brokerage | $8,000 | Shares held for trading | **+$8,000** | IIFA Res. 28 |
| Index fund (long term) | $20,000 | Shares held long term, 25% | **+$5,000** | IIFA Res. 28 and 121 |
| Bitcoin | $2,000 | Cryptocurrency | **+$2,000** | Assumption; IIFA Res. 237 gave no ruling |
| Gold bars | $4,000 | Gold held as savings | **+$4,000** | Agreed by all schools |
| Loan to Ahmad | $3,000 | Money owed to me, debtor can pay | **+$3,000** | IIFA Res. 1 |
| Loan to Omar | $1,000 | Money owed to me, debtor **can't** pay | $0 | IIFA Res. 1 |
| Wedding jewelry | $6,000 | Personal jewelry | $0 | Majority view |
| Home | $300,000 | Personal use | $0 | Hadith |
| Rental apartment | $150,000 | Rental property | $0 | IIFA Res. 2 |
| Car | $20,000 | Personal use | $0 | Hadith |
| Vanguard 401(k) | $50,000 | Retirement, no access | $0 | IIFA Res. 143 |
| Credit card | $1,000 | Debt due now | **−$1,000** | AAOIFI SS 35 |
| Car loan | $12,000 | Long-term, $3,600 due in 12 months | **−$3,600** | AAOIFI SS 35 |
| Mortgage | $200,000 | Long-term, $12,000 due in 12 months | **−$12,000** | AAOIFI SS 35 |

- Counted assets: 30,000 + 10,000 + 8,000 + 5,000 + 2,000 + 4,000 + 3,000 = **$62,000**
- Deductions: 1,000 + 3,600 + 12,000 = **$16,600**
- **Zakatable wealth: $45,400**, well above the nisab (85 g × today's gold price ≈ $10,400)

The defaults come from the account type and name, for example "Wedding jewelry",
"Gold bars", "Loan to…", "Rental…" and "401(k)". The demo only sets the
long-term percentage, the two loans' yearly instalments and Omar's "can't pay".

## The zakat figures

| Figure | Calculation | Result |
|---|---|---|
| Zakat due on 2026-02-27 | 2.5% × $45,400 (same accounts that day) | **$1,135.00** |
| Paid | $1,000 payment in the "Zakat" category | Partly paid |
| Still to pay | 1,135 − 1,000 | **$135.00** |
| Expected on 2027-02-16 | 2.5% × $45,400 | $1,135.00 |
| + Omar's repayment | 2.5% × $1,000 | $25.00 |
| **Expected next zakat** | | **$1,160.00** |

## Things to try

1. **Change the zakat year** to Solar: the rate becomes 2.577%, the year is 365 days, and every date and amount moves.
2. **Remove the reset:** edit the 2025-03-01 expense to $10,000 (Checking stays at $10,000, above that day's $7,784 nisab). The red dot disappears, the first hawl completes on 2025-07-21 ($1,310), and the latest zakat date becomes 2026-07-10 ($1,285). The $1,000 paid on 2026-03-05 now counts as paid early toward it.
3. **Pay the rest:** add a $135 expense in the "Zakat" category. 2026-02-27 turns **Paid**.
4. **Tick "The debtor can and will pay me back"** on Loan to Omar: +$1,000 counted, and the one-year $25 line is replaced by yearly counting.
5. **Set Bitcoin to "Not mine"**: wealth drops by $2,000.
6. **Mark the Rental apartment "Held for sale"**: +$150,000 counted as trade goods.
7. **Ask the assistant** (with an AI key set): "How much zakat do I owe and why?"
