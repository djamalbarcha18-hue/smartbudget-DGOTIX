import {
  AI_QUOTA,
  aiAllowance,
  aiCostCeiling,
  allowanceFor,
  OCR_QUOTA,
  ocrAllowance,
  onTrial,
  quotaInfo,
  trustOf,
} from "./quota.ts";

function expect(v: unknown, want: unknown, m: string) {
  if (JSON.stringify(v) !== JSON.stringify(want)) {
    throw new Error(`${m}: got ${JSON.stringify(v)}, want ${JSON.stringify(want)}`);
  }
}

const now = new Date("2026-10-20T12:00:00Z");
const daysAgo = (d: number) => new Date(now.getTime() - d * 86_400_000).toISOString();

Deno.test("paying beats everything; age and confirmation decide the rest", () => {
  expect(trustOf("pro", { createdAt: daysAgo(0), emailConfirmed: false }, now), "paid", "paid");
  expect(trustOf("free", { createdAt: daysAgo(30), emailConfirmed: true }, now), "established", "old");
  expect(trustOf("free", { createdAt: daysAgo(6), emailConfirmed: true }, now), "new", "6 days");
  expect(trustOf("free", { createdAt: daysAgo(7), emailConfirmed: true }, now), "established", "7 days");
  expect(trustOf("free", { createdAt: daysAgo(90), emailConfirmed: false }, now), "new", "unconfirmed");
  expect(trustOf("free", { createdAt: null, emailConfirmed: true }, now), "new", "unknown age");
  expect(trustOf("free", { createdAt: "garbage", emailConfirmed: true }, now), "new", "bad date");
});

Deno.test("a new account gets at most the new-account allowance", () => {
  expect(allowanceFor(AI_QUOTA.pro, "ai", "new"), { limit: 10, window: "monthly" }, "pro ai");
  expect(allowanceFor(OCR_QUOTA.pro, "ocr", "new"), { limit: 5, window: "monthly" }, "pro ocr");
  // Cloud scans are PRO (and the trial's); FREE reads on the phone.
  expect(OCR_QUOTA.free, { limit: 0, window: "monthly" }, "free ocr");
  // The assistant is PRO too (and the trial's 5): no FREE answers by default.
  expect(AI_QUOTA.free, { limit: 0, window: "lifetime" }, "free ai");
  expect(allowanceFor(AI_QUOTA.free, "ai", "new"), AI_QUOTA.free, "free stays lower");
  expect(allowanceFor(AI_QUOTA.pro, "ai", "established"), AI_QUOTA.pro, "established");
  expect(allowanceFor(AI_QUOTA.pro, "ai", "paid"), AI_QUOTA.pro, "paid");
});

Deno.test("PRO gets 80 a month, none carried over", () => {
  expect(AI_QUOTA.pro, { limit: 80, window: "monthly" }, "pro ai");
});

Deno.test("what the app is told: left, and when a month starts over", () => {
  const info = quotaInfo(AI_QUOTA.pro, 30, now);
  expect(info.remaining, 50, "left");
  expect(info.resetsAt, "2026-11-01T00:00:00.000Z", "next month");
  expect(quotaInfo(AI_QUOTA.pro, 80, now).remaining, 0, "spent");
  expect(quotaInfo(AI_QUOTA.pro, 95, now).remaining, 0, "never negative");
  expect(quotaInfo(AI_QUOTA.free, 2, now).resetsAt, null, "one-time has no reset");
  expect(quotaInfo(AI_QUOTA.pro, 79, new Date("2026-12-31T23:59:00Z")).resetsAt,
    "2027-01-01T00:00:00.000Z", "year end");
});

Deno.test("a PRO trial gets 25 answers and 10 scans; a purchase gets the plan's", () => {
  // The trial puts the account above what it pays for: free paid, pro in force.
  expect(onTrial("pro", "free", false), true, "trial");
  expect(onTrial("pro", "pro", false), false, "bought");
  expect(onTrial("free", "free", false), false, "plain free");
  // The beta also shows "pro" in force, but it is not a trial.
  expect(onTrial("pro", "free", true), false, "beta");

  expect(aiAllowance("pro", "free", false), { limit: 5, window: "monthly" }, "trial ai");
  expect(ocrAllowance("pro", "free", false), { limit: 5, window: "monthly" }, "trial ocr");
  // Counted from the trial's start: 5 more than what was used before it.
  expect(aiAllowance("pro", "free", false, 2), { limit: 7, window: "lifetime", offset: 2 }, "trial ai from its start");
  expect(ocrAllowance("pro", "free", false, 0), { limit: 5, window: "lifetime", offset: 0 }, "trial ocr from its start");
  expect(aiAllowance("pro", "pro", false, 2), AI_QUOTA.pro, "a subscriber is not on the trial allowance");
  expect(aiAllowance("free", "free", false, 2), AI_QUOTA.free, "no trial, no trial allowance");
  expect(aiAllowance("pro", "free", false, -1), { limit: 5, window: "monthly" }, "a bad base is ignored");
  const t = aiAllowance("pro", "free", false, 40);
  expect(quotaInfo(t, 40).remaining, 5, "nothing of the trial used yet");
  expect(quotaInfo(t, 40).limit, 5, "shown as 5, not the all-time count");
  expect(quotaInfo(t, 43).used, 3, "three of the trial used");
  expect(quotaInfo(t, 45).remaining, 0, "trial allowance spent");
  expect(quotaInfo(t, 99).remaining, 0, "never negative");
  expect(quotaInfo(t, 41).resetsAt, null, "does not refill");
  expect(allowanceFor(t, "ai", "new"), t, "a new account keeps the trial's 5");
  expect(allowanceFor(ocrAllowance("pro", "free", false, 3), "ocr", "new"), { limit: 8, window: "lifetime", offset: 3 }, "new account trial ocr");
  expect(aiAllowance("pro", "pro", false), AI_QUOTA.pro, "bought ai");
  expect(ocrAllowance("pro", "pro", false), OCR_QUOTA.pro, "bought ocr");
  expect(aiAllowance("free", "free", false), AI_QUOTA.free, "free ai");
  expect(aiAllowance("pro", "free", true), AI_QUOTA.pro, "beta ai unchanged");
  expect(ocrAllowance("pro", "free", true), OCR_QUOTA.pro, "beta ocr unchanged");
});

Deno.test("a trial has a smaller monthly cost guard than PRO", () => {
  expect(aiCostCeiling("pro", "free", false) < aiCostCeiling("pro", "pro", false), true, "smaller");
  expect(aiCostCeiling("pro", "free", true), aiCostCeiling("pro", "pro", true), "beta unchanged");
});
