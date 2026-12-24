# Invite friends & unlock rewards

**The first friend opens the monthly comparison** (the twelve months side by
side on the Performance tab) by itself, nothing to choose (owner, 2026-12-25,
`ReferralRewards.milestones`; read from the activated count the server keeps,
no SQL). PRO opens it too. The curve of the month (`Feature.monthChart`) is PRO
only; the daily spending calendar is free.

Then every three people who join through a member's link, confirm their mailbox and
start using the app earn the member **one reward of their choice**, kept for
good: at 3 friends the first pick, at 6 the second, at 9 the last (there are
three rewards). The Settings card is a small journey: a ladder of the four
steps (1, 3, 6, 9), the progress to the next, the pick, a one-tap share and the link; a
short celebration shows when a pick is made, and a note over the app when
another friend joins (the count is read again every five minutes and when the
app comes back to the screen).

**A gift for the invited person too.** Whoever signs up through an invite link
and starts using the app (mailbox confirmed) gets the smart salary split free
for 30 days, given by `complete_referral` as its own reward id
(`welcome_salary_split`, never a pick, so it cannot use up the picks that three
friends of their own would earn). The sign-up page mentions it while an invite
code waits on the device, the Settings card shows when it ends, and a note over
the app says it once. It is local arithmetic like every reward, so it costs
nothing to give.

Since 2026-12-16 (owner's decision): the 30 days start once a month of entries
is on record (the oldest entry's date + 30 days, or the day it was given if
later), since the split has nothing to work with before; and an invited member
who brings **one** friend of their own who activates keeps the gift for good
(`welcome_salary_split_kept`, granted by `complete_referral`, never a pick;
`referrals.sql` also grants it to members who had already brought one).
The Settings card says how to keep it, then that it is kept.

**The title, and good moments to share.** At nine friends the member becomes a
**DGOTIX Ambassador**: a badge on the journey card, and an ambassador card on
the share sheet's "progress" tab (the friend count, with the member's link and
QR). Two gentle prompts, both opened with one tap on the share sheet: when a
goal is reached (at most once a week, never for goals already done when the
device first sees the count) and when the title is earned (once). Nothing here
costs the server anything, and only a count ever leaves the app on the card.

The pick is decided on the server (`choose_reward`, `referral_picks_for`): one
pick per three activated friends, never repeated, counted there and not in the
app. `complete_referral` only counts now; it grants nothing by itself.

## Why these rewards and not others

Everything a referral unlocks is **arithmetic the device already does on data
it already holds**. Nothing here spends an AI credit, an OCR scan, storage,
transfer or a sync. That is the design, not a coincidence: a determined person
can confirm three mailboxes of their own, and when they do, what they gain
costs DGOTIX nothing. The checks below raise the effort; the choice of reward
is what caps the damage.

| Unlocked | Was | Costs the server |
|---|---|---|
| Smart salary split | PRO | nothing (local maths) |
| Financial-health breakdown and advice | PRO | nothing (local maths) |
| Monthly comparison (first friend) | PRO | nothing (local maths) |
| Category budgets | 3 | 10 — nothing |
| Goals | 1 | 4 — nothing |
| Debts | 1 | 5 — nothing |
| Wallets | 2 | 4 — nothing |
| Recurring rules | 3 | 10 — nothing |
| Darets · seasons | 1 each | 3 each — nothing |
| Subscriptions (renewal reminders) | 1 | 4 — nothing |

When someone reaches a counted free limit (recurring items, goals, debts,
wallets, budgets, darets, seasons) the upgrade sheet also offers "Invite 3
friends" (once they join, the member can pick the reward that raises it, with
the number it would rise to), and a button to the invite card in
Settings. It is not shown once the reward is earned, nor for locked features
(`PlanLimits.allowAdd`, `UpgradeSheet.inviteLimit`).

The "Invite 3 friends" button is **one tap**: it opens the system share sheet
with the app's ready-made message and the member's own invite link
(`shareInviteLink`), or copies them where there is no share sheet (most
desktops). Whoever signs up through that link counts toward the reward. With no
invite code yet (signed out, still loading) it opens Settings instead.

The two sections a reward opens outright (smart salary split, financial-health
details) offer both choices too: their locked card and the salary-split button
show "Invite 3 friends" next to "See plans" until the reward is earned. A
locked feature that invitations do not open (reports, markets, sync...) shows
the upgrade only.

**Never granted this way:** the assistant and cloud receipt scanning (money per
call), cloud sync (storage and transfer), parallel rates and multi-currency
(our own function), PDF and advanced reports and smart alerts (what PRO sells),
priority support (the owner's time). `test/referral_rewards_test.dart` fails if
any of them is ever added.

## What counts as a referral

All five are decided on the server (`supabase/referrals.sql`):

1. the account is new — created within 7 days of the claim;
2. it signed up through the link, carrying `?ref=CODE`;
3. its **mailbox is confirmed** — read from `auth.users.email_confirmed_at`,
   which only Supabase Auth writes;
4. it is not the inviter;
5. it was never counted before — `referrals.invitee_id` is the primary key, so
   an account is attributed once and cannot be re-attributed later.

## What the client cannot do

It has **no insert, update or delete** on any referral table — only `execute`
on four functions. It cannot set its own count, pick a referrer afterwards, or
grant itself a reward. RLS lets a member read their own code and their own
grants; `referrals` is never readable from the client at all, and
`my_referral_progress()` returns counts only, so an inviter learns that someone
joined, never who.

Two invitees finishing at the same moment are serialised on a per-inviter
advisory lock, so they cannot both read "2" and leave the inviter short.

## Honest limits

A person with three real mailboxes they control can invite themselves. Stopping
that needs a phone number or identity check, which this app will not ask for.
This is why every reward is free to serve.

## Setting it up

`supabase/referrals.sql` is part of `setup_all.sql`; running that is enough.
`supabase/tests/referrals_test.sql` checks the rules against a real Postgres.

## Cost

Three small rows per referral chain and a handful of RPC calls in a member's
lifetime. Nothing recurring, nothing per-request.
