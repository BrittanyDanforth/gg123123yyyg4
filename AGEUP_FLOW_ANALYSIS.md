# Complete Age-Up Flow Analysis: `handleAgeUp` (LifeBackend.lua)

## Entry Point

- **Remote**: `RequestAgeUp` RemoteEvent (line 14398)
- **Handler connection**: line 14496-14503
- **Main function**: `LifeBackend:handleAgeUp(player)` at **line 22395**

---

## COMPLETE FLOW (in execution order)

### Phase 0: Guard Checks (lines 22396-22461)

1. **Get state** (line 22396) — bail if nil
2. **Softlock timeout check** (lines 22404-22453) — if `awaitingDecision` is true:
   - If stuck for 30+ seconds → force-clear and continue
   - Otherwise → **BLOCK the age up** (line 22451 `return`)
3. **Dead check** (line 22458) — if `Flags.dead` → return, no age up

### Phase 1: Increment Age (lines 22465-22471)

```
state.Age = (state.Age or 0) + 1
state.Year = (state.Year or 2025) + 1
```

### Phase 2: Clear Temporary Flags (lines 22478-22484)

Clears: `just_quit`, `just_fired`, `just_promoted`, `just_hired`, `worked_hard_this_year`, `noticed_by_boss`

### Phase 3: Criminal Heat Decay (lines 22491-22509)

- Heat decays 15/year (10 if in mob)
- Police investigation flags set at heat >= 40/60

### Phase 4: Career Repair (line 22519)

`repairCareerFlags(state, "age_up")` — auto-fixes broken career flag state

### Phase 5: Legal System Processing (lines 22529-22678)

1. **Bail court date check** (22529-22605): If on bail and court date reached → trial with conviction chance
2. **Parole tracking** (22613-22678): Decrement parole, check violations, complete parole

### Phase 6: Time Machine Snapshot (lines 22685-22693)

Saves state snapshots every 5 years / at key ages

### Phase 7: Core Yearly Tick Functions (lines 22695-22728) ★ THE HEART OF THE YEAR

Called in this EXACT order:

| Line | Function | What it does |
|------|----------|-------------|
| 22695 | `advanceRelationships(state)` | Relationship affinity ±change, family aging & death |
| 22696 | `updateEducationProgress(state)` | Education progress |
| 22697 | `tickCareer(state)` | **SALARY PAYMENT**, performance, promotions |
| 22698 | `collectPropertyIncome(state)` | Rental income from owned properties |
| 22699 | `collectPensionIncome(state)` | Retired athlete pension |
| 22700 | `collectSpouseIncome(state)` | Spouse salary contribution |
| 22701 | `tickVehicleDepreciation(state)` | Vehicle value decay |
| 22702 | `tickInvestments(state)` | Investment value changes |
| 22703 | `applyLivingExpenses(state)` | Annual cost of living |
| 22704 | `applyHabitEffects(state)` | Health effects from smoking/drinking/etc |
| 22705 | `tickFame(state)` | Fame decay |
| 22706 | `applyDebtInterest(state)` | Student loan interest |
| 22707 | `applyEducationCosts(state)` | Annual tuition |
| 22708 | `tickPetLifecycle(state)` | Pets age and can die |
| 22709 | `updateCareerSkills(state)` | Skill progression |
| 22710 | `applyRelationshipDecay(state)` | Unvisited relationships decay |
| 22711 | `tickPropertyValues(state)` | Property appreciation/depreciation |
| 22712 | `checkBankruptcy(state)` | Financial distress check |
| 22713 | `applyCreditCardInterest(state)` | Credit card debt interest |
| 22714 | `collectBusinessIncome(state)` | Business income/losses |
| 22715 | `applyMortgagePayments(state)` | Mortgage payments |
| 22716 | `applyChildSupport(state)` | Child support payments |
| 22717 | `ageRelationships(state)` | Partners and family age alongside player |
| 22718 | `applyHealthInsuranceCosts(state)` | Health insurance costs |
| 22719 | `applyCarLoanPayments(state)` | Car loan payments |
| 22720 | `processAddictions(state)` | Addiction consequences |
| 22721 | `MafiaSystem:onYearPass(state)` | Mafia operations/events |

### Phase 8: Mafia Heat Decay & Promotions (lines 22735-22790)

- Heat decays 5-15%/year
- Increment yearsInMob
- Promote based on respect thresholds: 0, 100, 300, 600, 1000
- Loyalty decay if inactive

### Phase 9: Gamepass Yearly Processing (lines 22796-22893) ★ GAMEPASS EVENT INJECTION

1. **Superhero** (lines 22797-22807): `SuperheroPremiumEvents.processYearlySuperheroUpdates(state)` 
   - Fires EVERY YEAR if `has_powers` AND superhero gamepass
   - Updates: sidekick skill growth, nemesis escalation, HQ maintenance, team morale
   - These produce **feed text only**, NOT card events (appended with `appendFeed`)
2. **Royalty** (lines 22809-22853): `RoyaltyEvents.processYearlyRoyalUpdates(state)`
   - Feed text updates + royal income (5M-20M monarch, 500K-2M prince)
3. **Celebrity/Fame** (lines 22859-22893): `CelebrityEvents.processYearlyFameUpdates(state)`
   - Fame career promotions, endorsement deals (15% chance if Fame >= 40)

### Phase 10: Natural Death Check (line 22895)

`self:checkNaturalDeath(state)` — see Death section below

### Phase 11: Death Bail-Out (lines 22903-22911)

If `Flags.dead` was set by checkNaturalDeath → immediately end year with death feed, return

### Phase 12: Retired Pension Payment (lines 22918-22973)

If `Flags.retired`:
- Pay stored pension (40% of last salary, minimum $15,000)
- Logged to YearLog

### Phase 13: Jail Sentence Processing (lines 22990-23234)

- Decrement `JailYearsLeft`
- If sentence complete → comprehensive cleanup, release, education resumption event
- If still serving → prison status feed ("📅 Prison: X years remaining.")

### Phase 14: Random Stat Drift (lines 23236-23242)

```lua
state.Stats.Health  = clamp(Health - RANDOM:NextInteger(0, 2))    -- ALWAYS loses 0-2
state.Stats.Happiness = clamp(Happiness + RANDOM:NextInteger(-1, 2))
state.Stats.Smarts = clamp(Smarts + RANDOM:NextInteger(-1, 2))
```

### Phase 15: Feed Text Assembly (lines 23249-23287) ★ WHAT THE PLAYER READS

Priority system:
1. **PendingFeed + YearLog**: If events set `state.PendingFeed` → combine with YearLog entries
2. **YearLog only**: If only salary/income/expenses → "📅 Age X: Earned $50,000..."
3. **generateYearSummary fallback**: Generic text (line 23285)

### Phase 16: Health Death Check (lines 23289-23293)

If Health <= 0 after stat drift → `completeAgeCycle` with death

### Phase 17: Life Stage Transitions (lines 23299-23385) ★ MILESTONE EVENTS

`LifeStageSystem.getTransitionEvent(oldAge, state.Age)` is checked — fires ONLY when crossing stage boundaries:

| Transition | Ages | Event ID | Notes |
|-----------|------|----------|-------|
| → Toddler | 2→3 | `stage_transition_toddler` | Choice event |
| → Child | 4→5 | `stage_transition_child` | "Starting School" choice event |
| → Teen | 12→13 | `stage_transition_teen` | "The Teenage Years" choice event |
| → Young Adult | 17→18 | `stage_transition_young_adult` | "Adulthood Begins" choice event |
| → Adult | 29→30 | `stage_transition_adult` | "The Big 3-0" choice event |
| → Middle-Aged | 49→50 | `stage_transition_middle_age` | "Entering Your 50s" choice event |
| → Senior | 64→65 | `stage_transition_senior` | "The Golden Years" choice + retirement |

**CRITICAL**: These are folded into feed text only (line 23302), NOT queued as card events. The text is prepended to feed.

Gamepass prompts fire at milestones:
- Age 18: Mafia gamepass
- Age 30: Celebrity gamepass (if poor & not famous)
- Age 50: God Mode gamepass (if health < 70)

### Phase 18: Priority Event Queue (lines 23387-23403)

**Prison release education event** gets top priority in the queue.

### Phase 19: Prison Events (lines 23410-23551)

If in jail and queue is empty → generate prison activity event (workout, study, fight, riot, appeal, etc.)

### Phase 20: Life Events Selection (lines 23554-23562) ★ MAIN EVENT SYSTEM

```lua
if #queue == 0 then
    yearlyEvents = LifeEvents.buildYearQueue(state, { maxEvents = 1 }) or {}
end
```

**Only 1 event is requested.** The event system (`buildYearQueue`) selects from age-appropriate categories, validates eligibility, and returns at most 1 event.

### Phase 21: Career Event Override (lines 23564-23571)

```lua
local careerEvent = self:buildCareerEvent(state)
if careerEvent then
    if #queue == 0 then
        table.insert(queue, careerEvent)          -- Fill empty slot
    elseif RANDOM:NextNumber() < 0.4 then
        queue[1] = careerEvent                     -- 40% chance to REPLACE life event
    end
end
```

### Phase 22: "Nothing Happened" Case (lines 23573-23577) ★ THE BORING TAP

```lua
if #queue == 0 then
    state.awaitingDecision = false
    self:completeAgeCycle(player, state, feedText)
    return
end
```

**If no event was generated**, the year completes immediately with only feed text. No card popup. Just the feed summary.

### Phase 23: Present Event (lines 23579-23596)

If an event exists → store in `pendingEvents`, set `awaitingDecision = true`, fire `presentEvent`

---

## SPECIFIC ISSUES FOUND

### Issue A: Salary Payment — Can It Be Skipped?

**YES, salary can be silently skipped** in several cases:

1. **Retired** (line 17630-17632): `tickCareer` returns immediately — BUT pension is paid later (line 22918)
2. **In Jail** (line 17638-17640): `tickCareer` returns — no salary while incarcerated
3. **No CurrentJob** (line 17643-17645): `tickCareer` returns — no job = no pay
4. **salary == 0** (line 18144): `if salary > 0 then` — zero-salary jobs get nothing

**When salary IS paid** (line 18160): `self:addMoney(state, salary)` inside `tickCareer`, plus logged to YearLog (line 18185-18190).

**ISSUE**: If `CurrentJob.salary` is nil/0 AND the job isn't in `JobCatalog`, salary is $0 silently. This can happen with event-created jobs.

### Issue B: Empty/Boring Years With No Event

**YES, this happens frequently.** The flow at line 23573:

```lua
if #queue == 0 then
    state.awaitingDecision = false
    self:completeAgeCycle(player, state, feedText)
    return
end
```

**When does queue stay empty?**
- Not in prison (no prison event)
- No pending education event from jail release
- `LifeEvents.buildYearQueue` returns empty (no eligible events for this age/state)
- `buildCareerEvent` returns nil (no job, or no career event pool for job category)

**Result**: Player taps Age, sees only feed text like "📅 Age 34: Life continues. Work at Acme Corp keeps you busy." — no choice card at all.

**This is the "boring tap" problem.** There's no guarantee ANY event fires per year.

### Issue C: Milestone Events

**Milestones exist but are LIMITED to stage transitions only** (every ~10-15 years):

| Age | What happens | Is it an event card? |
|-----|-------------|---------------------|
| 3 | Toddler transition | Feed text only (prepended) |
| 5 | Starting School | Feed text only |
| 13 | Teenage Years | Feed text only |
| 16 | **NOTHING SPECIFIC** | No driving milestone event |
| 18 | Adulthood Begins + graduation | Feed text only |
| 21 | **NOTHING SPECIFIC** | No drinking milestone event |
| 30 | The Big 3-0 | Feed text only |
| 50 | Entering Your 50s | Feed text only |
| 65 | The Golden Years + retirement | Feed text only |

**CRITICAL ISSUES**:
- **Age 16 (driving)**: NO dedicated driving event. The `MilestoneAges` table (LifeStageSystem.lua line 745) has "Sweet sixteen" text but `getTransitionEvent` only fires on STAGE boundaries (12→13, not 15→16).
- **Age 21 (drinking)**: NO dedicated drinking event. `MilestoneAges` has "Can drink legally" but it's never used by `handleAgeUp`.
- **Stage transitions are feed text, not popup cards**: Line 23302 folds them into feedText string only. The `TransitionEvents` in LifeStageSystem.lua (lines 64-381) have full `choices` arrays, but `handleAgeUp` only uses their `text` field for feed — the choices are NEVER presented!

**BUG**: LifeStageSystem defines rich milestone events with choices (e.g., "Starting School" with 4 options at line 95-129), but `handleAgeUp` line 23300-23302 only extracts the text:
```lua
local transitionEvent = LifeStageSystem.getTransitionEvent(oldAge, state.Age)
if transitionEvent then
    feedText = string.format("🎂 %s\n%s", transitionEvent.text or ..., feedText)
```
The choices, effects, and flags in the TransitionEvents are **dead code** — they're defined but never used.

### Issue D: Death Handling

**Two death systems run in parallel:**

1. **`checkNaturalDeath`** (LifeBackend.lua line 20474):
   - Health <= 0 → immediate death
   - Age-based mortality starts at **age 65 only**
   - Death curve: 65-70: 0.5%, 70-80: 2%, 80-90: 6%, 90-100: 15%, 100+: 30%
   - Modified by health (good health = 0.5x, poor health = 2x) and lifestyle (smoking = 1.5x, addicts = 2x)
   
2. **`LifeStageSystem.checkDeath`** (called in `completeAgeCycle` line 24880):
   - Runs AFTER `checkNaturalDeath`
   - **Under age 45**: Returns `died = false` unless life-threatening condition (cancer, substance abuse, etc.)
   - Age 100+: 50% death chance
   - Checks ~25 specific death causes with flag requirements

**Can players die at age 5?**
- From `checkNaturalDeath`: **NO** — age-based mortality only starts at 65, and health rarely hits 0 naturally
- From `LifeStageSystem.checkDeath`: **NO** — explicitly blocks under age 45 without conditions
- From random events: **POSSIBLY** — if a life event deals enough health damage to hit 0, the health check at line 23289 would trigger death. But this is extremely unlikely for young ages.

**In practice, death before 45 requires a specific diagnosed condition (cancer, etc.) or health dropping to 0 through events/addictions.**

### Issue E: Feed Text Variety

**`generateYearSummary`** (line 22141) has three layers:

1. **YearLog entries** (lines 22150-22171): Uses real events from the year (salary, endorsements, etc.)
2. **Flag-based situational** (lines 22180-22213): divorce, marriage, baby, promotion
3. **Generic age-based filler** (lines 22218-22278): 
   - Ages 0-4: 3 lines ("Another year of growing up." / "Learning new things every day." / "Time flies when you're little.")
   - Ages 5-12: 3 lines
   - Ages 13-17: 3 lines
   - Ages 18-25: 3 lines
   - Ages 26-40: 3 lines
   - Ages 41-60: 5 lines
   - Ages 61+: 5 lines

**TOTAL generic pool: ~25 lines.** With relationship, job, money, and health status additions (lines 22283-22370), there's some variety but it's still repetitive within age brackets.

**The "boring and repetitive" complaint is justified**: If nothing happens in a year, the player sees 1 of 3 age-bracket lines plus optionally 1 status comment. Over a 80-year life, the same lines repeat dozens of times.

### Issue F: Gamepass Event Injection

**Superhero events** (line 22798-22807):
- `processYearlySuperheroUpdates` fires **EVERY year** if `has_powers` AND superhero gamepass
- But it only produces **feed text** (`appendFeed`), not popup card events
- Updates: sidekick skill +2-6, nemesis intensity +1-8, HQ maintenance cost, team missions (5+2*teamSize% chance)
- **These are passive background updates, not interactive events**

**Superhero CARD events** come through `LifeEvents.buildYearQueue` if superhero event categories are in the pool — they compete with all other events for the single event slot.

**Royalty events** (line 22809-22817): Same pattern — yearly feed text, not popup cards.

**Celebrity events** (line 22859-22893): Same — yearly feed text + 15% endorsement deal chance.

### Issue G: "Nothing Happened This Year" Case

**Line 23573-23577**: If `#queue == 0`:

The player sees the `feedText` which was assembled at line 23249-23286. This is either:
- PendingFeed + YearLog entries (from salary, events that set PendingFeed)
- Just YearLog entries (salary text)
- `generateYearSummary` fallback (generic text)
- Worst case: `"Another year passes."` (line 22389 — literal fallback when summary is empty)

**There is NO mechanism to guarantee at least one event per year.** The event system tries once with `buildYearQueue`, once with `buildCareerEvent`, and if both return nothing, the year is a "nothing happened" tap.

---

## SUMMARY OF CRITICAL ISSUES

| # | Issue | Severity | Line(s) |
|---|-------|----------|---------|
| 1 | **Stage transition choice events are DEAD CODE** — full choice events defined in LifeStageSystem.lua but handleAgeUp only uses text field | HIGH | 23300-23302 vs LifeStageSystem.lua 64-381 |
| 2 | **No guaranteed event per year** — queue can be empty, player gets "boring tap" | HIGH | 23573-23577 |
| 3 | **Age 16 (driving) and 21 (drinking) have NO milestone events** | MEDIUM | MilestoneAges never used in handleAgeUp |
| 4 | **Generic feed text pool is only ~25 lines** for 80+ year lives | MEDIUM | 22218-22278 |
| 5 | **Superhero/Royalty/Celebrity yearly updates are feed-only**, not interactive | LOW | 22798-22893 |
| 6 | **Salary silently $0** for event-created jobs without salary field | MEDIUM | 18134-18142 |
| 7 | **Health always decreases** (0-2 per year, line 23237) — no natural recovery | LOW | 23237 |
| 8 | **Death impossible before 45** (without specific conditions) — makes early game low-stakes | LOW | LifeStageSystem.lua 649 |
