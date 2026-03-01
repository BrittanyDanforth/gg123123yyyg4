# Comprehensive Bug Audit: Event .lua Files

**Auditor:** AI Code Auditor  
**Date:** 2026-03-01  
**Scope:** All 57 .lua event files under `/workspace/LifeServer/Modules/LifeEvents/`  
**Files Audited:** Career.lua, Random.lua, RandomExpanded.lua, Adult.lua, AdultExpanded.lua, Teen.lua, TeenExpanded.lua, Childhood.lua, ChildhoodExpanded.lua, Senior.lua, SeniorExpanded.lua, Relationships.lua, RelationshipsExpanded.lua, HealthEvents.lua, FamilyEvents.lua, FinancialEvents.lua, CelebrityEvents.lua, MafiaEvents.lua, RoyaltyEvents.lua, RoyalActivityEvents.lua, SuperheroPremiumEvents.lua, PropertyEvents.lua, VehicleEvents.lua, PetEvents.lua, LegalEvents.lua, PleaDealEvents.lua, HomelessEvents.lua, CrimeActivityEvents.lua, PrisonActivityEvents.lua, HobbyEvents.lua, HobbyActivityEvents.lua, SocialMediaEvents.lua, SocialActivityEvents.lua, MedicalActivityEvents.lua, SchoolActivityEvents.lua, SchoolExpanded.lua, CareerActivityEvents.lua, DailyLifeEvents.lua, TravelEvents.lua, VacationActivityEvents.lua, FriendshipDecayEvents.lua, ReputationEvents.lua, SeasonalEvents.lua, LuckEvents.lua, CommunityEvents.lua, Milestones.lua, SpecialMoments.lua, LifeChallenges.lua, LifeExperiences.lua, JobSpecificEvents.lua, MiscEvents.lua, PremiumIntegratedEvents.lua, ToddlerPreschoolEvents.lua, ActivityEvents.lua, RomanceActivityEvents.lua, init.lua, Catalog/StoryArcEvents.lua

---

## CRITICAL SEVERITY BUGS

### BUG #1: Variable Shadowing — `Random` module overwrites Roblox `Random` global
- **File:** `Random.lua`, lines 10–12
- **What's broken:** Line 10 declares `local RANDOM = Random.new()` using the Roblox global `Random`. Then line 12 declares `local Random = {}` which shadows the Roblox global `Random` for the rest of the file. If any code below line 12 tries to use `Random.new()`, it will fail because `Random` is now the empty table `{}`, not the Roblox class.
- **Why:** The module variable name collides with Roblox's built-in `Random` class.
- **Impact:** Any call to `Random.new()` after line 12 inside this file would error at runtime. The existing `RANDOM` variable created on line 10 works because it was created before the shadowing, but future code additions would hit this silently.
- **Severity:** CRITICAL — potential runtime error, naming footgun

### BUG #2: `math.random()` in static `effects` table (evaluated once at module load)
- **File:** `RandomExpanded.lua`, line 904
- **What's broken:** `effects = { Happiness = 8, Money = math.random(200, 1000) }` — `math.random(200, 1000)` is called **once** when the module is loaded, not each time the event fires. Every player who picks this choice gets the exact same dollar amount for the entire server session.
- **Why:** Table literals in Lua are evaluated at definition time. `math.random()` in a static table is a constant after first load.
- **Impact:** All players get identical "random" windfall. Breaks immersion and fairness.
- **Severity:** CRITICAL — deterministic outcome masquerading as random

### BUG #3: `ModifyStat("Money", ...)` — "Money" is not a stat, it's a property
- **Files:** `Career.lua` (line 2572), `Adult.lua` (lines 4441, 4445, 4833, 4836, 4860, 4863), `RelationshipsExpanded.lua` (line 2188), `Random.lua` (line 2741), `Catalog/StoryArcEvents.lua` (line 762)
- **What's broken:** `state:ModifyStat("Money", -5000)` etc. Money is stored as `state.Money`, a direct property. `ModifyStat` is designed for the stats dictionary (`Health`, `Happiness`, `Smarts`, `Looks`). Calling `ModifyStat("Money", X)` likely does nothing (stat not found in Stats table) or sets `state.Stats.Money` which is never read by the money system.
- **Why:** Money is a top-level property (`state.Money`), not inside `state.Stats`. The correct pattern is `state.Money = (state.Money or 0) + amount`.
- **Impact:** Silent money loss/gain failure. Players don't gain/lose money when they should. Across 10+ events totaling potentially $20K+ in missed transactions.
- **Severity:** CRITICAL — money transactions silently fail

### BUG #4: `choice.effects` mutation in `onResolve` is a race condition
- **File:** `Career.lua`, lines 855–911, 1630–1667
- **What's broken:** In salary negotiation and performance review events, `onResolve` mutates `choice.effects` and `choice.feedText` AFTER the choice object is passed. e.g. `choice.effects = { Money = 800, Smarts = 2, Happiness = 5 }`. The problem is that `onResolve` runs after the event engine has likely already applied the initial `effects`. Mutating `choice.effects` inside `onResolve` either: (a) has no effect because effects were already applied, or (b) causes double-application if the engine reads effects after onResolve.
- **Why:** The event engine's processing order determines whether this works. If effects are applied before onResolve, the mutation is dead code. If after, the initial effects are ignored.
- **Impact:** Salary negotiation outcomes are either always zero (initial `effects = { Smarts = 1 }` or `{}`) or unpredictable. Affects ~6 career events.
- **Severity:** CRITICAL — core career progression mechanism may be broken

### BUG #5: Championship game event has god-mode choices
- **File:** `Career.lua`, lines 1988–2036
- **What's broken:** The `championship_game` event lets the player CHOOSE "MVP performance - CHAMPIONS!" or "Heartbreaking loss in finals." This is god-mode — the player decides the outcome. Every other sports event was fixed to use random outcomes, but this one was missed.
- **Why:** Inconsistency in the god-mode removal pass.
- **Impact:** Players always choose to win the championship. No tension, no stakes. Undermines the entire sports career path.
- **Severity:** CRITICAL — game design / god-mode exploit

---

## HIGH SEVERITY BUGS

### BUG #6: Missing `math.max(0, ...)` on money subtraction — negative money possible
- **Files:** `Random.lua` (15+ instances at lines 3937, 3968, 4028, 4094, 4164, 4246, 4301, 4327, 4345, 4380, 4401, 4540, 4577, 4593, 4610), `RandomExpanded.lua` (line 1478)
- **What's broken:** `state.Money = state.Money - cost` without `math.max(0, ...)` guard. If the player doesn't have enough money, their balance goes negative.
- **Why:** These are in later-added vehicle ownership events that didn't follow the nil-check/floor pattern used elsewhere.
- **Impact:** Players can have negative money, breaking UI display, eligibility checks, and potentially causing cascading logic errors.
- **Severity:** HIGH — game state corruption

### BUG #7: Low cooldowns in Senior.lua and SeniorExpanded.lua cause event spam
- **Files:** `Senior.lua` (14 events with `cooldown = 2`), `SeniorExpanded.lua` (15 events with `cooldown = 2`)
- **Lines:** Senior.lua: 214, 286, 517, 562, 637, 678, 737, 795, 842, 1071, 1379, 1511, 1556, 1694. SeniorExpanded.lua: 142, 164, 273, 398, 450, 471, 510, 635, 702, 776, 797, 819, 897, 949, 970
- **What's broken:** While most files had cooldowns increased to 4+ to reduce spam, Senior and SeniorExpanded still have `cooldown = 2` on 29 events. Senior players will be bombarded with events every 2 years.
- **Why:** The cooldown fix pass missed these two files.
- **Impact:** Senior players (65+) get spammed with events. Retention killer — players in late game feel overwhelmed.
- **Severity:** HIGH — retention issue, event spam

### BUG #8: RoyaltyEvents.lua low cooldowns
- **File:** `RoyaltyEvents.lua`, lines 3188, 6859, 6911, 7029, 7100 (cooldown=2), line 7513 (cooldown=1)
- **What's broken:** Several royalty events have cooldowns of 1–2, far below the 4+ standard elsewhere.
- **Impact:** Royal players get event-spammed. One event with cooldown=1 could fire every single year.
- **Severity:** HIGH — retention issue for royalty path players

### BUG #9: `state.Money = state.Money - X` without nil check
- **Files:** `Random.lua` (15 instances), `RandomExpanded.lua` (1 instance)
- **What's broken:** `state.Money = state.Money - cost` assumes `state.Money` is not nil. If it is nil, this produces `nil - number` which is a Lua runtime error.
- **Why:** These vehicle events don't use the `(state.Money or 0)` nil-safety pattern.
- **Impact:** Potential runtime crash if `state.Money` is nil. Rare but possible on new characters.
- **Severity:** HIGH — potential runtime crash

### BUG #10: `requiresFlags` combined with `eligibility` on `car_trouble` creates impossible state
- **File:** `Random.lua`, line 304
- **What's broken:** Event `car_trouble` has `requiresFlags = { has_car = true }` AND an `eligibility` function that checks for `has_car`, `has_vehicle`, `car_owner`, OR `has_license`. The `requiresFlags` filter runs first and is strict — it requires exactly `has_car = true`. A player who has `has_vehicle = true` but not `has_car = true` would be blocked by `requiresFlags` even though they pass `eligibility`.
- **Why:** Double-gating with different logic creates inconsistency.
- **Impact:** Players with vehicles tracked via `has_vehicle` flag (not `has_car`) never see car trouble events. Reduces event variety.
- **Severity:** HIGH — events silently never fire for some players

### BUG #11: `onComplete` used without engine guarantee
- **File:** `Career.lua`, line 1000
- **What's broken:** The `fired` event uses `onComplete` callback. This is different from `onResolve` (which is on choices). If the event engine doesn't support `onComplete` at the event level, the career-clearing code never runs.
- **Why:** `onComplete` is not documented as a standard event-level callback in the event engine.
- **Impact:** When fired, the player's `CurrentJob` and career flags may not be cleared, leaving them in an impossible "fired but still employed" state.
- **Severity:** HIGH — potential softlock / impossible game state

---

## MEDIUM SEVERITY BUGS

### BUG #12: Duplicate/near-duplicate events across files
- **Files:** Multiple
- **What's broken:** Several event concepts appear in multiple files:
  - "Found money" — `RandomExpanded.lua` (`random_found_money`), `Random.lua` (`found_money`), `RandomExpanded.lua` (`rand_small_victory` choice 1)
  - "Flat tire" — `RandomExpanded.lua` (`random_tire_blowout`), `VehicleEvents.lua` (similar event)
  - "Traffic ticket" — `RandomExpanded.lua` (`random_traffic_ticket`), `VehicleEvents.lua` (similar)
  - "Lottery scratch" — `RandomExpanded.lua` (`random_lottery_scratch`), `Random.lua` (`lottery_scratch`)
  - "Creative block" — `Career.lua` has THREE: `creative_block`, `creative_deadline_crisis`, `creative_creative_block`
  - "Mentorship" — `Career.lua` has `mentorship`, `mentorship_opportunity`, `career_mentor_opportunity`
  - "Celebrity encounter" — `RandomExpanded.lua` (`random_celebrity_encounter`), `Random.lua` (`encounter_celebrity`)
  - "Food poisoning" — `RandomExpanded.lua` (`random_bad_meal`), `HealthEvents.lua` (similar)
  - "Weather event" — `RandomExpanded.lua` (`random_weather_event`), `Random.lua` (`weather_event`)
  - "Side hustle" — `Career.lua` (`side_hustle_idea`), `FinancialEvents.lua` (`fin_side_hustle_opportunity`)
- **Impact:** Players see essentially the same event multiple times per game. Feels repetitive. Some duplicates compete for the same event slots.
- **Severity:** MEDIUM — retention / variety issue

### BUG #13: `baseChance` values above 0.5 make events too frequent
- **Files:** Multiple (179 events with `baseChance >= 0.5`)
- **What's broken:** Many events have `baseChance = 0.555`, `0.6`, or even `0.65`. Combined with the large total number of events, high base chances mean common events drown out rare interesting ones.
- **Examples:** `ToddlerPreschoolEvents.lua` (18 events with high chances), `HomelessEvents.lua` (10 events), `Senior.lua` (11 events), `SchoolExpanded.lua` (13 events)
- **Impact:** Game feels monotonous; rare events almost never appear because common events always win the probability lottery.
- **Severity:** MEDIUM — game balance / variety issue

### BUG #14: `RANDOM` variable declared but never used
- **Files:** `Adult.lua`, `Childhood.lua`, `HealthEvents.lua`, `Random.lua`, `Senior.lua`, `SuperheroPremiumEvents.lua`, `Teen.lua`, `init.lua`, `Milestones.lua`, `Catalog/StoryArcEvents.lua`
- **What's broken:** `local RANDOM = Random.new()` is declared at file top but all events use `math.random()` instead. The `RANDOM` instance is allocated but never called.
- **Why:** A migration to `Random.new()` was started (with comments saying "new events should use RANDOM") but never completed.
- **Impact:** Wasted memory per server. More importantly, `math.random()` is shared across all scripts, so results are less isolated than intended. Minor issue.
- **Severity:** MEDIUM — code quality / dead code

### BUG #15: Missing `stage` field on many events
- **Files:** `Career.lua` (political/criminal path events lack `stage`), `RandomExpanded.lua` (some events), various other files
- **What's broken:** Events like `political_path_local_politics`, `criminal_path_first_job`, etc. in Career.lua don't have a `stage` field. The event engine may require this for filtering.
- **Impact:** Events may not fire correctly if the engine filters by stage. Political and criminal career paths may feel empty.
- **Severity:** MEDIUM — events potentially never fire

### BUG #16: `conditions` wrapper vs top-level `requiresFlags` inconsistency
- **File:** `Career.lua`, lines 3566–3707
- **What's broken:** Political and criminal path events use `conditions = { requiresFlags = { pursuing_politics = true } }` (nested in a `conditions` table) while all other events use top-level `requiresFlags = { ... }`. If the event engine doesn't unwrap `conditions`, these events never fire.
- **Why:** Different coding style applied to story path events vs. main events.
- **Impact:** All political path events (4 events) and criminal path events (4 events) may never trigger because the engine doesn't look inside `conditions`.
- **Severity:** MEDIUM — entire story paths potentially broken

### BUG #17: `fired` event doesn't actually clear the job
- **File:** `Career.lua`, line 997
- **What's broken:** The "Argue and make a scene" choice for the `fired` event only sets `setFlags = { burned_bridges = true, between_jobs = true }` but does NOT call `ClearCareer()` or set `CurrentJob = nil`. The player is "fired" but still has their job in the system.
- **Why:** The flag-only approach doesn't actually remove the job.
- **Impact:** Players who "argue" when fired keep getting workplace events for a job they were "fired" from.
- **Severity:** MEDIUM — inconsistent game state

### BUG #18: FamilyEvents.lua pregnancy increments `ChildCount` before birth
- **File:** `FamilyEvents.lua`, lines 55, 62, 76
- **What's broken:** In the `family_pregnancy_news` event, `state.ChildCount` is incremented immediately when pregnancy is announced (`ChildCount = (state.ChildCount or 0) + 1`). If the player later has a miscarriage event, or if `family_birth` also increments the count, children are double-counted.
- **Why:** Child count should only increment on actual birth, not on pregnancy announcement.
- **Impact:** Child count inflation. Player might show 5 children but only have 3 in relationships.
- **Severity:** MEDIUM — data inconsistency

### BUG #19: `requiresPartner = true` but no partner-tracking in many events
- **File:** `FamilyEvents.lua`, lines 38, 104
- **What's broken:** Events use `requiresPartner = true` as a filter, but this is not a standard event engine field. If the engine doesn't support this, the filter is ignored and single players get pregnancy events.
- **Impact:** Single players without partners could get pregnancy notifications.
- **Severity:** MEDIUM — immersion breaking

### BUG #20: `requiresSingle = true` not a standard field
- **File:** `Career.lua`, line 1103
- **What's broken:** `workplace_romance` event uses `requiresSingle = true` which may not be recognized by the event engine. If not, married players can start office romances without consequence.
- **Impact:** Married players start new romances without any penalty or story acknowledgment.
- **Severity:** MEDIUM — immersion breaking

---

## LOW SEVERITY BUGS

### BUG #21: `choices` as function not supported by all code paths
- **Files:** `AdultExpanded.lua` (line 289), `HealthEvents.lua` (line 81)
- **What's broken:** Some events use `choices = function(state)` to dynamically generate choices based on state (e.g., royalty vs commoner). If the event engine doesn't support callable choices, these events will error or show no choices.
- **Impact:** Royal players or players with specific states may see empty event popups.
- **Severity:** LOW-MEDIUM — depends on engine support

### BUG #22: `title` and `text` as functions not universally supported
- **Files:** `HealthEvents.lua` (lines 20–49), `AdultExpanded.lua` (lines 249–278), `Adult.lua` (line 74)
- **What's broken:** Some events use `title = function(state)` and `text = function(state)` for dynamic text. If the event engine doesn't check for callable titles/text, players see `function: 0x...` as the event title.
- **Impact:** UI displays "function: 0x..." instead of actual text. Rare but critical when it happens.
- **Severity:** LOW-MEDIUM — depends on engine support

### BUG #23: `promptBabyName = true` may not be handled by client
- **File:** `FamilyEvents.lua`, line 115
- **What's broken:** The birth event sets `promptBabyName = true` on the choice, expecting the client to show a name input dialog. If the client doesn't handle this custom field, babies never get named by the player.
- **Impact:** Babies get random names instead of player-chosen names, reducing personalization.
- **Severity:** LOW — personalization issue

### BUG #24: `triggerMinigame` field may not be supported
- **Files:** `Random.lua` (lines 1293, 1429)
- **What's broken:** Attack and road rage events reference `triggerMinigame = "fight"` and `triggerMinigame = "combat"`. If the client doesn't handle these, the fight always resolves as a loss (minigameResult would be nil, and `won` defaults to false/nil).
- **Impact:** Players who choose to fight always lose because the minigame never runs. Unfair mechanic.
- **Severity:** LOW-MEDIUM — gameplay fairness

### BUG #25: `getWeight` function may not be processed by engine
- **Files:** `HealthEvents.lua` (lines 63, 183)
- **What's broken:** Events use `getWeight = function(state)` to dynamically adjust probability based on player health. If the engine only reads static `weight` or `baseChance`, this dynamic weighting is ignored.
- **Impact:** Health stat has no effect on illness frequency, despite the code intending it to.
- **Severity:** LOW — feature not working as intended

### BUG #26: `textVariants` and `getDynamicText` may not be consumed
- **Files:** Most event files
- **What's broken:** Many events provide `textVariants` arrays and `getDynamicText` functions, but if the event engine only reads `text`, players see the same text every time.
- **Impact:** Events feel repetitive. The extensive variety work is wasted.
- **Severity:** LOW — retention / variety issue

### BUG #27: `maxOccurrences` may not be enforced
- **File:** `Career.lua`, lines 82, 126
- **What's broken:** Events like `workplace_conflict` and `promotion_opportunity` set `maxOccurrences = 3` to limit repeats per career. If the engine doesn't track occurrence counts, these events fire unlimited times.
- **Impact:** Players see the same career events repeatedly instead of progressing to new content.
- **Severity:** LOW — event variety

### BUG #28: Missing `ageBand` on newer events
- **Files:** `Career.lua` (lines 1682–1885+), various expanded files
- **What's broken:** Events added in the "EXPANDED CAREER CONTENT" section often omit `ageBand`, while original events always include it. If the engine filters by ageBand, these events may not appear.
- **Impact:** Newer, more interesting events never fire.
- **Severity:** LOW — content not reaching players

---

## PROGRESSION & RETENTION ISSUES

### ISSUE #P1: No career advancement from events
- **Files:** `Career.lua`, `JobSpecificEvents.lua`
- **What's broken:** Career events offer `Money` bonuses and flag changes but never actually upgrade the player's job title, salary tier, or career level. A player who "aces their performance review" gets a one-time $800 but their `CurrentJob.salary` usually isn't updated (except in a few raise negotiation events).
- **Impact:** Career progression feels flat. No sense of climbing the ladder over decades.
- **Severity:** HIGH — progression stagnation

### ISSUE #P2: Flags are set but never checked
- **What's broken:** Hundreds of flags are set (`has_mentor`, `big_achiever`, `problem_solver`, `street_smart`, `cautious`, `resilient`, etc.) but very few events check for them as prerequisites. These flags create the illusion of branching paths without actual branching.
- **Examples:** `street_smart`, `cautious`, `believes_in_kindness`, `resilient`, `collecting_discovery`, `creative_opportunity`, `potential_date` — none trigger follow-up events.
- **Impact:** Player choices feel meaningless. "I set the flag but nothing ever came of it."
- **Severity:** HIGH — player agency / personalization

### ISSUE #P3: Senior events lack positive outcomes
- **Files:** `Senior.lua`, `SeniorExpanded.lua`
- **What's broken:** Senior events with low cooldowns (2) skew heavily negative (health decline, loss, isolation). Positive senior events exist but are outnumbered. Combined with spam from low cooldowns, the senior years feel miserable.
- **Impact:** Players dread reaching old age. End-game is unpleasant rather than rewarding a long life.
- **Severity:** MEDIUM — retention issue

### ISSUE #P4: `expecting` flag never cleared on non-birth path
- **File:** `FamilyEvents.lua`
- **What's broken:** When `family_pregnancy_news` sets `expecting = true`, the flag is only cleared in the `family_birth` event (`state.Flags.expecting = nil` on line 183). If the player never triggers `family_birth` (e.g., miscarriage event fires, or no partner event), the `expecting` flag stays forever, blocking future pregnancy events.
- **Impact:** Players can get permanently stuck in an "expecting" state with no baby arriving.
- **Severity:** MEDIUM — softlock potential

---

## PERSONALIZATION ISSUES

### ISSUE #X1: Events ignore player's career type
- **What's broken:** Despite extensive `isEntertainmentCareer()` checks in `Career.lua`, many career events in `JobSpecificEvents.lua` only check `requiresJobCategory` which relies on the engine mapping job IDs to categories correctly. If a job's category doesn't match (e.g., a "firefighter" categorized as "government" instead of "emergency_services"), they get wrong events.
- **Impact:** Firefighters get government whistleblower events; mechanics get tech events.
- **Severity:** MEDIUM

### ISSUE #X2: Relationship events don't use partner names consistently  
- **What's broken:** While `RandomExpanded.lua` (doorbell visitor event, line 487) shows excellent personalization by looking up actual partner/ex names, most relationship events in `RelationshipsExpanded.lua` and `Relationships.lua` use generic text like "your partner" instead of the actual partner's name stored in `state.Relationships.partner.name`.
- **Impact:** Events feel impersonal despite having the data available.
- **Severity:** LOW

### ISSUE #X3: Wealth-appropriate events are limited
- **What's broken:** A multi-millionaire player and a broke player get the same "appliance broke, pay $300" events. Only `FinancialEvents.lua` does some wealth-gating (blocking side hustles for rich players). Most events don't scale costs or scenarios to wealth level.
- **Impact:** Rich players find events trivially cheap; poor players find events punishing.
- **Severity:** MEDIUM

---

## SUMMARY TABLE

| # | Severity | File(s) | Bug | Impact |
|---|----------|---------|-----|--------|
| 1 | CRITICAL | Random.lua:10-12 | `Random` variable shadows Roblox global | Future code will crash |
| 2 | CRITICAL | RandomExpanded.lua:904 | `math.random()` in static effects table | Same value for all players |
| 3 | CRITICAL | Career.lua, Adult.lua, +3 files | `ModifyStat("Money")` — Money isn't a stat | Money transactions silently fail |
| 4 | CRITICAL | Career.lua:855-911, 1630-1667 | `choice.effects` mutation in onResolve | Salary/review outcomes broken |
| 5 | CRITICAL | Career.lua:1988-2036 | Championship game is god-mode | Players always win |
| 6 | HIGH | Random.lua (15+ lines) | Missing `math.max(0)` on money sub | Negative money possible |
| 7 | HIGH | Senior.lua, SeniorExpanded.lua | 29 events with cooldown=2 | Senior event spam |
| 8 | HIGH | RoyaltyEvents.lua | 5 events cooldown=2, 1 cooldown=1 | Royal event spam |
| 9 | HIGH | Random.lua (15 lines) | `state.Money - X` without nil check | Potential nil arithmetic crash |
| 10 | HIGH | Random.lua:304 | `requiresFlags` + `eligibility` conflict | Events never fire for some |
| 11 | HIGH | Career.lua:1000 | `onComplete` may not be supported | Job not cleared on firing |
| 12 | MEDIUM | Multiple files | 10+ duplicate event concepts | Repetitive gameplay |
| 13 | MEDIUM | Multiple files | 179 events with baseChance >= 0.5 | Common events dominate |
| 14 | MEDIUM | 10 files | `RANDOM` declared but never used | Dead code, wasted memory |
| 15 | MEDIUM | Career.lua | Missing `stage` on story path events | Events may not fire |
| 16 | MEDIUM | Career.lua:3566-3707 | `conditions` wrapper inconsistency | 8 story events may never fire |
| 17 | MEDIUM | Career.lua:997 | "Argue" fired choice doesn't clear job | Impossible state |
| 18 | MEDIUM | FamilyEvents.lua:55,62,76 | ChildCount incremented on pregnancy | Double-counted children |
| 19 | MEDIUM | FamilyEvents.lua | `requiresPartner` non-standard field | Singles get pregnancy events |
| 20 | MEDIUM | Career.lua:1103 | `requiresSingle` non-standard field | Married can start romances |
| 21 | LOW-MED | AdultExpanded, HealthEvents | `choices` as function | May error on some paths |
| 22 | LOW-MED | HealthEvents, Adult, AdultExpanded | `title`/`text` as function | May show raw function ref |
| 23 | LOW | FamilyEvents.lua:115 | `promptBabyName` custom field | Baby naming may not work |
| 24 | LOW-MED | Random.lua:1293,1429 | `triggerMinigame` custom field | Fights always resolve as loss |
| 25 | LOW | HealthEvents.lua:63,183 | `getWeight` function | Health stat doesn't affect illness |
| 26 | LOW | Most files | `textVariants`/`getDynamicText` | Variety text may be ignored |
| 27 | LOW | Career.lua:82,126 | `maxOccurrences` | May not be enforced |
| 28 | LOW | Career.lua (expanded section) | Missing `ageBand` | Events may not appear |

**Total bugs found: 28 discrete bugs + 4 progression issues + 3 personalization issues = 35 findings**

### Fix Priority Recommendation:
1. **Immediate:** Bugs #1, #2, #3, #5 (game-breaking or data corruption)
2. **Next sprint:** Bugs #4, #6, #7, #8, #9, #16, #17 (gameplay quality)  
3. **Backlog:** Bugs #10–15, #18–28, Issues P1–P4, X1–X3 (polish)
