# Reports (PDF)

Four reporting periods — monthly, quarterly, half-yearly and yearly. The PDF
is built on the device from data already there; nothing is sent anywhere to
make one.

## What is free and what is PRO

| | Free | PRO |
|---|---|---|
| The document, with every section below | this month and last | every period |
| Quarter, half-year, year | — | ✅ |
| The written analysis | — | ✅ |

A report you cannot take with you is not a report, so the export itself is
everyone's (`Feature.reportPdf`, free). What PRO sells is the longer periods
— the screen already forces a free plan to the current or previous month
through `Feature.advancedReports` — and the analysis, which is gated on the
same feature plus an assistant request to spend.

## What the page holds

The report is written for someone with no financial training: plain words,
the important numbers first, nothing on the page without a purpose. What it
holds depends on its length — a month stays short; the longer the period, the
more there is to compare and to assess. Each section still appears only when
the account has something to put in it.

| | Month | Quarter | Half-year | Year |
|---|:-:|:-:|:-:|:-:|
| Header: DGOTIX logo, the period as the headline, the date made | ✅ | ✅ | ✅ | ✅ |
| Four figures — income (green), expenses (red), left over and savings rate (blue) | ✅ | ✅ | ✅ | ✅ |
| Against the period before, with both periods named over the columns | ✅ | ✅ | ✅ | ✅ |
| Chart: this month beside the last one | ✅ | | | |
| Month by month: income, expenses, saved | | ✅ | ✅ | ✅ |
| … and saved so far (running total) | | | ✅ | ✅ |
| Chart of the period's own months | | ✅ | ✅ | ✅ |
| Best month for saving (needs two active months) | | | | ✅ |
| Largest expense categories with their share; the rest on one "other" line | top 3 | top 5 | top 5 | top 6 |
| Budget: planned, spent, left | ✅ | ✅ | ✅ | ✅ |
| Debts (only with open debts) | | brief | ✅ | ✅ |
| Health score (only when the engine has enough data to score) | | | ✅ | ✅ |
| Health risks (only with a score) | | | | ✅ |
| Financial goals: saved against target | | | | ✅ |
| Income by source | ✅ | ✅ | ✅ | ✅ |
| Full expense list | | | | ✅ |
| DGOTIX AI reading (PRO, when asked for) — **on a page of its own, after the figures** | ✅ | ✅ | ✅ | ✅ |

The AI reading answers five plain questions — what happened to the money,
which category deserves attention, whether spending rose unusually, where to
save, and three practical steps — from the totals already printed, never
from transactions. Re-exporting the same figures reads it back from the
device without a new request (`ReportInsightCache`, keyed with the prompt's
version).

Everything is computed by `ReportFigures` and turned into the page by
`ReportDocument` — neither touches Flutter or the network, so the whole
document is built in tests for all twenty-three languages
(`test/report_pdf_languages_test.dart`, `test/report_document_test.dart`).

### The three colours

Green is income, red is expenses, blue is what is left over, everywhere on
the page. A month that spent more than it took in has no upward bar to draw,
so its left-over bar hangs **below the line** instead of vanishing — all
three bars share one scale, so the heights can be read against each other.

Colour is never the only carrier: the legend names each one in the report's
own language, and every figure is also in the tables for a reader printing
in black and white.

The budget meter keeps blue, turning red only when the plan is overspent —
there it is a progress bar with a warning state, not a breakdown of money.

### Drawn, not charted

The bars are drawn from rows and containers rather than the library's chart
widgets, which place their own axes and do not mirror for a right-to-left
page. The library does mirror a row, so one list gives January at the right
in Arabic and at the left in English, with no special case and no reversing
(reversing it ourselves flipped it back — that bug is why this note exists).

### The comparison crosses the year

January's previous period is last December, Q1's is Q4, the first half's is
the second half of the year before. `ReportRange.previous` carries its own
year for exactly this, and the figures are built from every transaction the
account has rather than the selected year's, so the comparison does not
quietly vanish each January.

A move too small to print is not a direction: anything that would round to
0.0 is shown as flat and uncoloured, so a month that gained 0.004 points
never reads "-0.0" in red.

## Accounting accuracy

The figures are checked by `test/report_accuracy_test.dart`, which covers
the fourteen ways a period total can go wrong. What it establishes:

| | |
|---|---|
| Boundaries | the last instant of a month stays in it; the first of the next does not; December and January are different years |
| Dates | stored and read as wall-clock days, so a record made at 23:59 does not slide into the next month on a device in another zone |
| Internal transfers | moving money between your own wallets is a `WalletMove`, never a transaction — the engine cannot see one, and a source test keeps it that way |
| Opening balances | a wallet's `opening` lives on the wallet, so starting with money in the bank is not income |
| Duplicates | each id counts once, whatever the list contains |
| Currencies | counted at the rate recorded with the record, never today's |
| Periods agree | twelve months add up to the year, three to the quarter, six to the half — exactly, to the minor unit |
| Tables agree | the category tables and the month chart each add up to the headline totals |

### Money the totals cannot include

An amount in another currency counts through the base value recorded with
it. One recorded without a rate has no value in the base currency, and
guessing today's rate would restate last January — so it is left out.

Left out, but **not left unsaid**: `ReportFigures` counts those records and
names their currencies, the page prints a line under the headline figures,
and the brief tells the assistant so its commentary never calls a total
complete when it is not. A report that drops money silently lies by
omission.

### Where the money is, and what it is called

- **Net cash flow** is income minus expenses for the period. The page calls
  it "left over", never "savings" — they are not the same thing.
- **Savings rate** is that figure over income. It is a cash-flow rate, not
  a measure of net worth.
- **Refunds** are an income category in SmartBudget, not a contra-entry
  against the expense. A refund therefore raises both income and expenses
  for the period rather than reducing the expense. The report states the
  ledger as the user keeps it rather than restating their records.
- **A negative amount** reduces its own side, so a cancellation entered as
  a negative expense nets out correctly.

### Financial risks

The health engine already works out the standing risks — spending above
income, a debt load too heavy, no buffer. The report prints them in the same
words the health screen uses, from the same `RiskKind`, so the two can never
give a different account of the same finding. A test fails if either side
stops covering a kind.

## The written commentary

A PRO reader can ask DGOTIX AI to write the report's commentary. It is off by
default and switched on per export, because it spends one of the account's
assistant requests.

### The register

An analyst's note, not prose. Two sentences and three steps, no more:

| | |
|---|---|
| Reading | two sentences, each carrying a ratio or an amount and naming its category |
| Next | exactly three steps, one line each, under twelve words, each with a target figure and what it frees |
| Length | 80 words at most |

Motivation comes from arithmetic — the figure the next period could reach and
what it is worth — not from praise. Congratulating, scolding and any
encouragement without a number are ruled out, as are metaphor, imagery,
adjectives of mood and narrative.

Two things make that hold rather than hope it does:

- **The shares are computed here, not by the model.** The brief carries the
  expense ratio and every category's share of its side, already worked out.
  A language model is a poor calculator, and a commentary that disagrees with
  the table beside it is worse than no commentary. These are derived from the
  figures the report already prints — nothing new leaves the device.
- **Length is enforced, not requested.** A word cap in a prompt is a request.
  `clean()` keeps the first `kInsightMaxLines` (6) lines and drops the rest,
  so an overrun loses whole lines and never a half sentence.

### What leaves the device

Only the figures the report already prints: the four totals and the biggest
eight category lines. **No transaction, note, merchant, date, wallet or
account.** That is enforced by shape — `ReportInsight.brief` takes the
computed summary and the category totals, and neither file so much as imports
the transaction model. `test/report_insight_test.dart` fails if either ever
does.

### What it costs

At most one request per export, through the same gateway as everything else,
so the server's existing quota, daily limit and monthly cost ceiling apply
unchanged — there is no second allowance to keep in step. A page of figures
in, eighty words out: on the cheapest model in the registry that is a
fraction of a cent, and a PRO account's ceiling is $2 a month.

Often no request at all. `ReportInsightCache` keys an analysis by a digest of
exactly what the assistant was given — account, language, period and the
whole brief — so re-exporting the same report reads the text back from the
device and spends nothing. One new transaction, a changed budget or another
language changes the digest and a fresh analysis is written: a cached
sentence about figures that have moved would be worse than no sentence. The
twelve most recent are kept, on the device, in the app's own preferences.

### When it is not there

A refused request, an exhausted quota or no network all give null, and the
report is produced exactly as it is without one — same layout, no error, no
empty block. `ReportPdfData.hasInsight` requires both the heading and the
text, so a half-filled answer is treated as none.

## The letters Tajawal was missing (history)

Reports are now set in IBM Plex Sans Arabic, which carries every
presentation form; the patch described here is no longer needed. Kept for
the record:

The `pdf` package shapes Arabic itself: rather than hand the font the letters
and let OpenType choose the joined shapes, it rewrites the text into Unicode's
Arabic Presentation Forms-B block (U+FE70-U+FEFF) and looks each form up in
the font's cmap.

Tajawal carries the initial, medial and final forms but **not the isolated
ones**. Where the package asked for an isolated form the lookup failed:

| should print | printed |
|---|---|
| شهري | شهر |
| سنوي | سنو |
| ربع سنوي | ربع سنو |
| أخرى | أخري |
| جاري | جار |

It hit any word whose last letter follows a non-joining letter (ا د ذ ر ز و),
**including all four report period names** and the category أخرى. Urdu and
Persian reports are set in Noto Naskh Arabic, whose cmap is complete, so they
were never affected; neither were the app's own screens, which use the system
shaper.

`tool/patch_arabic_pdf_fonts.py` adds the 36 missing mappings to the bundled
Tajawal Regular and Bold, each to the glyph of the letter it decomposes to —
what a complete font already does. It adds cmap entries and nothing else:
outlines, metrics, names, GSUB and GPOS come out byte for byte identical, and
each file grows by a few hundred bytes. Run it after replacing a font file
with a fresh download; `test/pdf_arabic_forms_test.dart` fails if it was not
run.

## The Arabic word gap

The `pdf` package shapes Arabic itself, and for some words it emits the
letters unshaped. Where it does, the space after the word collapses and two
words print as one:

| should print | printed |
|---|---|
| دار السلام | دارالسلام |
| الادخار والاستثمار | الادخاروالاستثمار |
| إيجار السكن | إيجارالسكن |

It only ever affected the PDF; the app's own screens were always correct. The
package is at its newest release (3.13.1) and still has it, so there was no
version to upgrade to.

### What was tried

| | |
|---|---|
| non-breaking space | no change |
| zero-width space | prints a missing-glyph box |
| ZWNJ | prints a missing-glyph box |
| **a second space** | **works** |

The two zero-width characters fail for the same reason: the bundled fonts
(Tajawal, Noto Naskh Arabic) have no glyph for them.

### What we do, and what it costs

`pdfSafe()` doubles every single space in text that contains Arabic-script
characters. Latin, Cyrillic and CJK reports are untouched.

The cost is that gaps between words the package sets correctly — most of them
— come out a little wide. That is a deliberate trade: an airy line is a
blemish, two words run together is an error.

### Why not only the words that need it

Three ways of telling them apart were tried and none was dependable:

- `pdftotext` reports a space that is not visible on the page;
- word bounding boxes split Persian and Urdu lines at the wrong places;
- comparing shaped widths with and without the spaces also compares different
  letter forms, so the difference is not only the space.

The only reliable judge was a rendered page read by eye, which cannot drive a
rule in code. Rather than ship a rule that is wrong in cases nobody checked,
every gap is widened. If a later version of the package fixes the shaping,
delete the second half of `pdfSafe` and the tests in
`test/pdf_arabic_spacing_test.dart` will say whether it is still needed.
