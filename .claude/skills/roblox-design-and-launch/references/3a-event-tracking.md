## 3a. Event tracking (AnalyticsService)

Docs `production/analytics/event-types` and its economy, funnel, journey, custom-events and custom-fields pages, plus the `AnalyticsService` reference, read 2026-11-06. Each type unlocks its own Creator Hub page; all are free.

| Type | Call (server) | Answers |
|---|---|---|
| Economy | `LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source or .Sink, currency, amount, balanceAfter, transactionType, itemSku?, customFields?)` | Where each currency is earned and spent, average wallet |
| Funnel, one-time | `LogOnboardingFunnelStepEvent(player, step, stepName?, customFields?)` | Where new players drop off |
| Funnel, recurring | `LogFunnelStepEvent(player, funnelName, funnelSessionId, step, stepName?, customFields?)` | Where a repeatable flow (shop, upgrade) is abandoned |
| Journey | `LogJourneyEvent(player, journeyName, nodeName, journeySessionId?, customFields?)` | Which branch players take when steps can come in any order (onboarding choices, quests, several routes to checkout) |
| Custom | `LogCustomEvent(player, eventName, value?, customFields?)` | Anything else: button use, ability use, mission time |

**Rules:**
- Events arrive only from the server of a published game, never from the client or Studio. Test in a published test place and check the near real-time **View Events** list on the Economy, Funnel or Custom page; charts take about 24 h. Tracking errors show in the error report.
- Log after the action succeeded (the purchase went through, not the attempt). When the client reports a step through a remote, check it on the server before logging (`roblox-engine-2026` section 4).
- Economy: the amount is always positive (the dashboard shows sinks as negative), and the balance is the one after the transaction. Start with the default transaction types (`IAP`, `TimedReward`, `Onboarding`, `Shop`, `Gameplay`, `ContextualPurchase`, as `Enum.AnalyticsEconomyTransactionType.X.Name`).
- Funnels:
  - A step counts once per user; repeats are ignored but still use up the rate limit.
  - Logging a later step completes the skipped ones.
  - Filters and the date cohort come from the first step. To start at join, log step 1 in `PlayerAdded`.
  - A recurring funnel takes a new `funnelSessionId` (`HttpService:GenerateGUID()`) per attempt; only the 10 most recent ids per user and funnel are kept.
  - After changing steps, start the dashboard date range on the change day.
- Journeys: configure the journey first (Creator Hub > Analytics > Journeys, or a `JourneysConfig` Creator Config through Open Cloud with `universe:write`). Names must match the published config exactly. 2-10 stages of 1-10 nodes. Node names have no commas, quotes or line breaks and do not start with `__`.
- Funnel and journey progress expires after 180 days without events.
- Prefer custom fields to more names: one currency `XP` with the class in a field, one event `PlantSeed` with `Plant - Cabbage` in a field. Up to 3 fields, keyed `Enum.AnalyticsCustomFieldKeys.CustomField01.Name` to `03`, string values only.
- `LogProgressionEvent` and its Start, Complete and Fail variants show in no Roblox chart yet; use a funnel or a custom event for level progress. The `Fire*` methods are deprecated.
- `GetPlayerSegmentsAsync(player)` (server, may yield) returns coarse buckets for personalizing at runtime: payer status, new, active, lapsed or reactivated, days played in the last 7, acquisition source. With no data it returns `HasData = false` instead of throwing.

**Limits (docs):**

| Limit | Value |
|---|---|
| Requests | 120 + 20 x CCU per minute, all `AnalyticsService` calls together |
| Custom fields | 3; past 8,000 value combinations, values group as "Other" |
| Currencies | 5 on the economy page, 10 in the limits table (the docs disagree; plan for 5) |
| Transaction types, item SKUs | past 20 types or 100 SKUs, values group as "Other" |
| Funnels | 10, up to 100 steps each |
| Custom event names | 100 |

Limits reset daily, and an event's data rolls off 90 days after it was last received.

**Minimum set before launch (judgment):**
1. An onboarding funnel: join (in `PlayerAdded`), first core action, first reward, first upgrade, then each tutorial step.
2. Economy source and sink events for every currency, with the item SKU on purchases.
3. A shop funnel (open, view item, prompt, bought) or a shop journey when there are several routes.
4. Custom events for the core action and each HUD button, with the variant (map, item, class) in a custom field.
5. A session-end event with the furthest funnel step reached and the session length, and one milestone per session minute mark (1, 2, 3, 5, 8, 10, 15, 20, 30). In one game they showed where first sessions end (7 exit steps, n = 483 in a day, average session from 43 s to 46 min by exit depth) and the exit rate per minute (21% leave in minutes 1-2, 22% in 2-3, 16% in 3-5, 11% in 5-8, 7-8% a minute after 10). Players who left after the first loop reset came back 4-5 times as often as those who left earlier (56-64% against 11-13% of next-day sessions): a correlation, and the count includes same-day rejoins, so read the ratio, not the level (field note, 2026-11-13).

When most sessions end inside the first minute, log three client facts before guessing at ads, load time or devices: seconds from the loading screen's close to the first input and its kind (touch, mouse, key, gamepad, walk), what the first tap landed on (the target, a HUD button, the thumbstick area, empty world), and the session's last activity; add a bounce event for sessions under 60 s that says whether the loading screen closed and whether any input came. Send the client reports through remotes the server checks. In one game 82% of 1,000 new sessions ended within 60 s, 94% of those after an input, and 63% tapped within 2 s of loading, with loads under 3 s for 67% and no crashes: players acted at once and nothing answered, so the "ad misclicks" guess was wrong. Make the first input of any kind (tap, key, stick, a tap on passive HUD) do the first tutorial action, and keep the funnel step names unchanged so before and after compare (field note, 2026-11-16; the fix's effect on retention not measured yet).

The Studio skill `rbx-instrument-analytics` can place the calls. Read the dashboards weekly (section 3).
