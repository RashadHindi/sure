# Zakat assistant (AI)

On the Zakat page the assistant sidebar switches to the *zakat assistant*: the app's
existing AI assistant, limited to zakat. Its greeting lists suggested zakat questions, and
the sidebar's own message box is the only place to type; the first message starts a
*zakat chat*, which keeps its history like any chat and shows a green **Zakat** label.
Arriving on the page always starts at that greeting; earlier zakat chats are in their own
list (`/chats?kind=zakat`, **All chats** in a zakat chat), whose menu starts new zakat
chats. Leaving the page always puts the general assistant back, with its own last chat and
a list without zakat chats. The page is kept out of Turbo's cache so its assistant links
are never stale (a deleted chat is never asked for again). The **Ask AI** button in the page header opens
the sidebar (on phones, which have no sidebar, the zakat chat page).

The AI never calculates. Every figure comes from `Zakat::Calculator`, the same
calculation the page shows; the assistant only reads it and explains it.

## What it does

1. **Answers from the app's rules.** It looks up the rule book (`get_zakat_rules`) and
   names the source of each rule, for example "IIFA Resolution 1".
2. **Explains the user's own result.** It reads the calculation (`get_zakat`) and walks
   through it with the real figures: each account counted, subtracted or not counted and
   why, counted − debts = zakatable wealth, the nisab, the zakat year's dates, the rate,
   the zakat due, what was paid and what is still to pay.
3. **Compares views.** When the rule book lists other views, the user asks what others say,
   or the question is about zakat but the app has no rule for it, it answers with a table:
   *Question | This app | Other view (who holds it) | Source*, and ends with the rule the
   app applies.
4. **Searches the web for what the rule book doesn't cover**, when the model supports it,
   and marks each result "From the web, please verify" with its link.
5. **Follows the user's method.** The instructions name the method picked on the Zakat
   page (General, Hanafi, Maliki, Shafi'i or Hanbali) on every message, and the rule book and result are for that
   method, including each account's rule. Other methods' rules appear only as other views.
   If the user switches method mid-chat, the next answer uses the new one. The zakat
   greeting names the method and reloads when it changes.
6. **Only zakat.** Anything else gets one sentence pointing to the main assistant.
7. Replies in the user's language (Arabic or English, for example) and never gives fatwas;
   personal cases are referred to a qualified scholar.

## The rule book

`Zakat::RuleBook` lists every rule the calculator applies, built from the same
`Zakat::Methodology` and `Zakat::Treatment` definitions (and the treatment rule texts the
page shows), so the assistant can't describe a rule the app doesn't use. Each rule carries
its source from `Zakat::SOURCES` and the other recognised views on the same question from
[research-notes.md](research-notes.md): Hanafi, Maliki, Shafi'i and Hanbali positions, the
Muslim World League's lower-of-two-nisabs view, Dar al-Ifta al-Misriyya, AAOIFI and IIFA.

| Topic | Other views stored |
|---|---|
| Nisab | Lower of gold and silver (MWL, Saudi Permanent Committee, Ibn Baz); 21-karat gold (Dar al-Ifta) |
| Rate and year | Consensus 2.5% lunar; AAOIFI 2.577% solar |
| Hawl continuity | Hanafi: only the start and end of the year; trade goods at year end (Maliki, Shafi'i) |
| Money gained during the year | Own year per gain (Shafi'i, Hanbali); no early payment (Maliki) |
| Debts you owe | Hanafi, Shafi'i, Hanbali and Maliki positions |
| Money owed to you | Maliki, Hanbali and Hanafi positions |
| Jewelry | Hanafi: zakatable; investment gold zakatable by consensus |
| Shares | IIFA Res. 28 dividends-only fallback |
| Retirement | IIFA Res. 143 for savings the employee controls |
| Rental property | al-Qaradawi's 5–10% on rent (minority) |
| Crypto | IIFA Res. 237 postponed a ruling |

Tests (`test/models/zakat/rule_book_test.rb`) fail if a treatment is missing from the rule
book, a rule names an unknown source, or the stated rate or nisab drifts from the methodology.

## How it is built

| Piece | File |
|---|---|
| Chat kind (`general` or `zakat`) | migration `20261205110000_add_kind_to_chats`, `Chat` enum |
| Instructions and tools for a zakat chat | `app/models/zakat/assistant_prompt.rb`, used by `Assistant::Configurable.config_for` |
| Rule book and its tool | `app/models/zakat/rule_book.rb`, `Assistant::Function::GetZakatRules` |
| Web search | `Assistant::Function::WebSearch`, a provider-hosted tool (`hosted: "web_search"`) |
| Zakat mode of the sidebar | `zakat_assistant_controller.js` on the Zakat page, `chats/new?kind=zakat`, `chats?kind=zakat`, `chats/_zakat_greeting.html.erb`; the general assistant skips zakat chats (`ApplicationController#set_default_chat`, `ChatsController`) |

- A zakat chat gets **only** `get_zakat`, `get_zakat_rules` and web search. It can't read
  transactions or change anything.
- Zakat chats always use the built-in assistant, even when the family uses an external
  agent, because an external agent wouldn't follow the zakat-only instructions.
- The general assistant also gets `get_zakat_rules`, so both give the same answers.
- Web search is OpenAI's Responses API `web_search` tool, sent only for models that run it
  (`Provider::Openai::WEB_SEARCH_MODEL_PATTERN`). OpenAI-compatible endpoints without the
  Responses API, and Anthropic, leave it out; the assistant then says the app has no rule
  for an uncovered case instead of searching.

## Setup and consent

- Needs an AI provider (`OPENAI_ACCESS_TOKEN`, or Anthropic) and the user's AI switch, like
  any chat. Without them the sidebar asks for them and the rest of the Zakat page works as before.
- What is sent: the chat messages, the user's zakat result and the rule book. With web
  search, OpenAI also runs searches based on the question.

## Limits

- "Zakat only" is enforced by the instructions. A determined user might get an off-topic
  reply, but the chat still has no tools beyond zakat.
- Web results are the model's summary of pages it found. They are labelled for the user to
  verify and are never used in the calculation.
- The assistant explains; it doesn't rule. Figures always come from the calculator.
