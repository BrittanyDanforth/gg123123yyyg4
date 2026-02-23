# Superhero Event Engine & Catalog Bug Audit Report

**Audit Date**: 2026-02-23  
**Files Audited**:
- `LifeServer/Modules/LifeEvents/init.lua` (Event Engine, ~10K lines)
- `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents` (~8K lines)
- `LifeServer/Modules/LifeEvents/SuperheroPremiumEvents.lua` (~1.2K lines)

---

## BUG CATEGORY 1: ARITHMETIC ON BOOLEAN FLAGS (CRASH)

These are the most critical bugs. When a flag like `power_level` is set to boolean `true` instead of a number (which the code comments confirm has happened via LifeBackend bugs), the `or` fallback pattern FAILS:

```
(state.Flags.power_level or 1)  -- if power_level == true, result is true (not 1!)
true + 1  --> CRASH: "attempt to perform arithmetic (add) on boolean and number"
true * 5  --> CRASH: "attempt to perform arithmetic (mul) on boolean and number"
```

### BUG 1.1 — `state.Flags.power_level or 1` used in arithmetic (CRASH)
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Line 4731**: `local powerLevel = state.Flags.power_level or 1`
- **Line 4732**: `if roll <= 40 + (powerLevel * 5) then`
- **Context**: `nemesis_appears_2` event, "Fight them NOW!" choice onResolve
- **Why it crashes**: If `power_level` was set to `true` by LifeBackend (confirmed in code comments at line 66-67), then `(true or 1) = true`, and `40 + (true * 5)` crashes.
- **Severity**: **CRITICAL** — Crashes during nemesis battle, a key gameplay moment
- **Fix**: Replace with `local powerLevel = safeNumFlag(state, "power_level", 1)`

### BUG 1.2 — Same pattern, different event
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Line 5380**: `local powerLevel = state.Flags.power_level or 1`
- **Line 5381**: `if roll <= 40 + (powerLevel * 7) then`
- **Context**: `villain_hero_confrontation_2` event, "Fight them!" choice onResolve
- **Why it crashes**: Same boolean corruption issue as Bug 1.1
- **Severity**: **CRITICAL** — Crashes during villain combat encounter
- **Fix**: Replace with `local powerLevel = safeNumFlag(state, "power_level", 1)`

### BUG 1.3 — Same pattern in world_threat event
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Line 4967**: `local powerLevel = s.Flags.power_level or 1`
- **Line 4968**: `if roll <= 30 + (powerLevel * 10) then`
- **Context**: `world_threat` event, "Lead the defense" choice onResolve
- **Why it crashes**: If `power_level` is boolean `true`, `30 + (true * 10)` crashes
- **Severity**: **CRITICAL** — Crashes during the rarest, most climactic event in the game
- **Fix**: Replace with `local powerLevel = safeNumFlag(s, "power_level", 1)`

### BUG 1.4 — Direct arithmetic on `s.Flags.power_progress`
- **File**: `LifeServer/Modules/LifeEvents/SuperheroPremiumEvents.lua`
- **Line 190**: `s.Flags.power_progress = math.min(100, s.Flags.power_progress + 3)`
- **Context**: `premium_training_montage` event, "Push your power to the MAX!" choice, inside the 20% breakthrough branch
- **Why it crashes**: Line 184 correctly sets `s.Flags.power_progress` via `safeNumFlag`, so `s.Flags.power_progress` is numeric at line 185. BUT if there's a code path where the earlier assignment didn't execute (unlikely but possible with Lua error handling), or if `power_progress` was boolean before and the earlier `math.min(100, progress + 5)` itself crashed, then line 190 would crash. More importantly, this is an inconsistent pattern: line 183-184 use `safeNumFlag` properly, but line 190 does direct arithmetic on the flag — a maintenance hazard.
- **Severity**: **LOW** (likely safe due to line 184, but inconsistent pattern)
- **Fix**: Replace with `s.Flags.power_progress = math.min(100, safeNumFlag(s, "power_progress", 0) + 3)`

### BUG 1.5 — `(state.Flags.suspicious_powers or 0)` in comparison
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Line 1408**: `if (state.Flags.suspicious_powers or 0) >= 3 then`
- **Line 2864**: `if (state.Flags.suspicious_powers or 0) >= 3 then`
- **Context**: Identity close call events, checking if enough suspicious incidents trigger exposure
- **Why it could crash**: If `suspicious_powers` is boolean `true`, then `(true or 0) = true`, then `true >= 3` crashes with "attempt to compare boolean and number"
- **Severity**: **MEDIUM** — `suspicious_powers` is always set via `safeNumFlag` in the same file, so boolean corruption is unlikely but possible if set from another module
- **Fix**: Replace with `if safeNumFlag(state, "suspicious_powers", 0) >= 3 then`

---

## BUG CATEGORY 2: `(flags.xxx or 0)` PATTERN IN ELIGIBILITY FUNCTIONS

These use the `local flags = state.Flags or {}` pattern and then `flags.xxx or 0`. While `flags` is safe, the individual flag values can be boolean `true` instead of numbers.

### BUG 2.1 — `flags.superhero_stage or 0` used in arithmetic/comparison
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Lines**: 3823, 4876, 4946, 6508, 6746 (in various `eligibility` functions)
- **Pattern**: `local stage = flags.superhero_stage or 0`
- **Context**: Multiple eligibility functions across crisis, world threat, mission chain events
- **Why it could crash**: If `superhero_stage` is boolean `true`, then `(true or 0) = true`, and `true >= 4` crashes
- **Severity**: **MEDIUM** — `superhero_stage` is set to numeric values by `triggerAwakening`, `confirmPowerType`, etc., but could be corrupted from external code
- **Fix**: Use `safeNumFlag(state, "superhero_stage", 0)` or inline type check

### BUG 2.2 — `flags.power_progress or 0` used in comparison
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`  
- **Lines**: 3824, 4875, 4368, 4327, 5170, 5249, 5491, 5538, 5591, 5636, 5688, 5796, 5844, 5895, 5947, 5989, 6041, 6094, 6155, 6747 (in numerous eligibility functions)
- **Pattern**: `local progress = flags.power_progress or 0` then `progress >= 35`
- **Severity**: **MEDIUM** — Same boolean corruption risk
- **Fix**: Use `safeNumFlag(state, "power_progress", 0)` consistently

### BUG 2.3 — `flags.training_sessions or 0` used in comparison
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Lines**: 3826, 4877, 4949, 6748
- **Pattern**: `local trainingSessions = flags.training_sessions or 0`
- **Severity**: **MEDIUM** — Could crash if flag is boolean

---

## BUG CATEGORY 3: `requiresStage` FUNCTION — MISSING TYPE SAFETY

### BUG 3.1 — `requiresStage` in SuperheroEvents uses `or` not `safeNumFlag`
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Lines 480-481**:
  ```lua
  local currentStage = state.Flags and state.Flags.superhero_stage or 0
  local progress = state.Flags and state.Flags.power_progress or 0
  ```
- **Context**: Called by ~15 eligibility functions throughout the file
- **Why it could crash**: If either flag is boolean `true`, the `or 0` doesn't protect, and subsequent `math.max(currentStage, progressBasedStage)` crashes
- **Severity**: **HIGH** — This function is a gateway for dozens of events
- **Fix**: Use type checks like in `getPowerControl`:
  ```lua
  if type(currentStage) ~= "number" then currentStage = 0 end
  if type(progress) ~= "number" then progress = 0 end
  ```
- **Note**: The SAME function in `SuperheroPremiumEvents.lua` (lines 99-113) uses `state.Flags.superhero_stage or 0` and `state.Flags.power_progress or 0` BUT it adds explicit type guards (`if type(currentStage) ~= "number" then currentStage = 0 end`), so the Premium version is SAFE. The SuperheroEvents version is NOT safe.

### BUG 3.2 — `requiresPublicStage` has the same issue
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Lines 503-504**:
  ```lua
  local progress = state.Flags and state.Flags.power_progress or 0
  local stage = state.Flags and state.Flags.superhero_stage or 0
  ```
- **Severity**: **MEDIUM**

---

## BUG CATEGORY 4: `confirmPowerType` — UNSAFE `math.max` ON POTENTIALLY BOOLEAN VALUES

### BUG 4.1 — `math.max` with `or 0` fallback
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Line 428**: `state.Flags.superhero_progress = math.max(state.Flags.superhero_progress or 0, 5)`
- **Line 429**: `state.Flags.power_progress = math.max(state.Flags.power_progress or 0, 5)`
- **Context**: `confirmPowerType` function, called when player selects their power type
- **Why it could crash**: If either flag was previously set to boolean `true`, `math.max(true, 5)` crashes
- **Severity**: **MEDIUM** — Only occurs if flags were corrupted before power selection (unlikely but possible on power re-selection)
- **Also at lines 444-445** (`advanceToTraining`) and **458-459** (`advanceToExposure`)

---

## BUG CATEGORY 5: BROADER CODEBASE — `(state.Flags.xxx or 0) + n` PATTERN

These exist throughout the event system (not just superhero files) and are susceptible to the boolean flag corruption issue:

| File | Line | Code | Severity |
|------|------|------|----------|
| `CrimeEvents` | 1780 | `(state.Flags.successful_lies or 0) + 1` | MEDIUM |
| `CrimeEvents` | 1789 | `(state.Flags.cop_suspicion_level or 0) + 1` | MEDIUM |
| `CrimeEvents` | 2173 | `(state.Flags.criminal_reputation or 0) + 20` | MEDIUM |
| `CrimeEvents` | 2326 | `(state.Flags.close_calls or 0) + 1` | MEDIUM |
| `CelebrityEvents.lua` | 4839 | `(state.Flags.celebrity_progress or 0) + 20` | MEDIUM |
| `CelebrityEvents.lua` | 4918 | `(state.Flags.celebrity_progress or 0) + 20` | MEDIUM |
| `CelebrityEvents.lua` | 4985 | `(state.Flags.celebrity_progress or 0) + 15` | MEDIUM |
| `RomanceEvents` | 1859-1924 | `(s.Flags.enemies_defeated or 0) + 1` (×5) | MEDIUM |
| `RomanceEvents` | 1860 | `(s.Flags.street_cred or 0) + 15` | MEDIUM |
| `PropertyEvents.lua` | 1295 | `(s.Flags.renovations_done or 0) + 1` | LOW |
| `SchoolExpanded.lua` | 971 | `(state.Flags.study_streak or 0) + 1` | LOW |
| `SchoolExpanded.lua` | 1217 | `(s.Flags.college_fund or 0) + 20000` | MEDIUM |
| `SchoolExpanded.lua` | 1477 | `(s.Flags.promotions or 0) + 1` | LOW |
| `VehicleEvents.lua` | 1487 | `(state.Flags.car_upgrades or 0) + 1` | LOW |
| `VehicleEvents.lua` | 1513 | `(state.Flags.car_upgrades or 0) + 1` | LOW |
| `FinancialEvents.lua` | 923 | `(state.Flags.student_loan_amount or 20000) * 1.05` | MEDIUM |
| `FinancialEvents.lua` | 925 | `(state.Flags.credit_card_debt or 2000) * 1.05` | MEDIUM |
| `init.lua` | 8528 | `(state.Flags.celebrity_progress or 0) + choice.successFame` | MEDIUM |
| `init.lua` | 8607 | `(state.Flags.celebrity_progress or 0) + choice.failFame` | MEDIUM |
| `init.lua` | 8996 | `(state.Flags.celebrity_progress or 0) + fameChange` | MEDIUM |
| `init.lua` | 9004 | `(state.Flags.celebrity_progress or 0) + choice.fameGain` | MEDIUM |
| `EventEngine` | 345 | `(state.Flags.celebrity_progress or 0) + fameChange` | MEDIUM |
| `EventEngine` | 552 | `(state.Flags.celebrity_progress or 0) + choice.fameGain` | MEDIUM |

---

## BUG CATEGORY 6: NIL CHOICE HANDLERS (state.Flags access without nil-check)

### Analysis
Most `onResolve` handlers in SuperheroEvents DO properly guard with `s.Flags = s.Flags or {}` or the event already requires flags via `requiresFlags`. However, several costume-related handlers in `SuperheroPremiumEvents.lua` skip this guard:

### BUG 6.1 — Missing `s.Flags = s.Flags or {}` in costume onResolve
- **File**: `LifeServer/Modules/LifeEvents/SuperheroPremiumEvents.lua`
- **Lines 454-456**: Classic hero costume onResolve accesses `s.Fame` directly without `s.Flags` guard
  ```lua
  onResolve = function(s)
      s.Fame = math.min(100, (s.Fame or 0) + 5)  -- OK (Fame, not Flags)
      safeAddFeed(s, ...)
  end,
  ```
- **Severity**: **NONE** — These handlers only access `s.Fame`, not `s.Flags`, and `setFlags` on the choice handles flag setting. False alarm on closer inspection.

### Overall Assessment
The superhero event handlers are well-guarded for `state.Flags` nil checks. The `eligibility` functions that call helpers like `hasPowers(state)` properly check `state and state.Flags` first. The `onResolve` handlers consistently use `s.Flags = s.Flags or {}` at the top.

---

## BUG CATEGORY 7: MISSING RETURN VALUES IN onResolve

### Analysis
The event engine wraps `onResolve` in `pcall` (confirmed at `EventEngine` lines 975, 1079, 2187). The engine does NOT rely on the return value of `onResolve` — it uses the `choice` table for effects, setFlags, feedText, etc. The `onResolve` is purely a side-effect callback.

**No bugs found** — `onResolve` functions are not expected to return values.

---

## BUG CATEGORY 8: EVENT ELIGIBILITY CRASHES

### BUG 8.1 — `requiresStage` called without nil-checking state.Flags
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Line 479-481**: `requiresStage` accesses `state.Flags.superhero_stage` with `and` guard but NOT `state` itself
  ```lua
  local function requiresStage(state, minStage)
      local currentStage = state.Flags and state.Flags.superhero_stage or 0
      local progress = state.Flags and state.Flags.power_progress or 0
  ```
- **Why it could crash**: If `state` is nil, `state.Flags` crashes. All callers do pass state from eligibility functions, but the function itself doesn't guard.
- **Severity**: **LOW** — The callers always have a valid state, and the engine nil-checks state before calling eligibility

### BUG 8.2 — `training_government_notice` eligibility accesses state.Flags.powers_on_video without safety
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Lines 2583-2584**:
  ```lua
  eligibility = function(state)
      local incidents = state.Flags and state.Flags.suspicious_incidents or 0
      return incidents >= 2 or state.Flags.powers_on_video or state.Flags.witnessed_powers
  ```
- **Why it could crash**: If `state.Flags` is nil, the short-circuit `state.Flags and state.Flags.suspicious_incidents` returns `nil`, so `incidents = nil or 0 = 0`. Then `0 >= 2` is false. BUT then `state.Flags.powers_on_video` would index nil and crash!
- **Severity**: **LOW** — This event requires `has_powers = true` via `requiresFlags`, which means `state.Flags` must exist
- **Fix**: Add `if not state.Flags then return false end` at the top

### BUG 8.3 — `training_government_notice` text function accesses state.Flags without guard
- **File**: `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents`
- **Lines 2566-2567**:
  ```lua
  text = function(state)
      local incidents = state.Flags and state.Flags.suspicious_incidents or 0
      if incidents > 2 or state.Flags.powers_on_video then
  ```
- **Why it could crash**: Same as BUG 8.2 — if `state.Flags` is nil, `state.Flags.powers_on_video` crashes. However, `text` is resolved via `safeGetString` which wraps in `pcall`, so the crash is caught.
- **Severity**: **LOW** — The pcall wrapper catches it, but the event text degrades to empty string

---

## BUG CATEGORY 9: DYNAMIC FUNCTION FIELDS AND pcall COVERAGE

### Analysis
The event engine properly wraps dynamic function fields:
- `safeGetString(value, state)` at line 78 — wraps `pcall(value, state)` for string fields (title, text, question)
- `safeGetTable(value, state)` at line 96 — wraps `pcall(value, state)` for table fields (choices)
- Both log errors via `warn()` (CRITICAL FIX #SILENT-1 and #SILENT-2)
- `onResolve` is called via `pcall(choice.onResolve, state, ...)` in EventEngine

**Dynamic function fields in SuperheroEvents are covered by pcall.** If a `title`, `text`, `question`, or `choices` function crashes internally, the engine catches it and returns a fallback (empty string or empty table).

### Potential Issue
If `choices` returns `{}` (empty table due to crash), the engine logs a warning and returns nil from `completeEvent` (line 8306-8308). This could cause upstream code to receive nil where it expects a result table, but this is handled by the engine, not the event catalog.

---

## SUMMARY OF CRITICAL BUGS

| # | File | Line(s) | Bug | Severity |
|---|------|---------|-----|----------|
| 1.1 | SuperheroEvents | 4731-4732 | `power_level or 1` used in multiplication — crashes if boolean | **CRITICAL** |
| 1.2 | SuperheroEvents | 5380-5381 | `power_level or 1` used in multiplication — crashes if boolean | **CRITICAL** |
| 1.3 | SuperheroEvents | 4967-4968 | `power_level or 1` used in multiplication — crashes if boolean | **CRITICAL** |
| 3.1 | SuperheroEvents | 480-481 | `requiresStage` lacks type safety — affects 15+ events | **HIGH** |
| 3.1b | SuperheroPremiumEvents | 101-102 | `requiresStage` — SAFE (has type guards) | **N/A** |
| 4.1 | SuperheroEvents | 428-429, 444-445, 458-459 | `math.max` with `or 0` in stage transitions | **MEDIUM** |
| 2.1-2.3 | SuperheroEvents | Multiple | `flags.xxx or 0` in 20+ eligibility functions | **MEDIUM** |
| 1.5 | SuperheroEvents | 1408, 2864 | `suspicious_powers or 0` in comparison | **MEDIUM** |
| 5.* | Multiple files | Multiple | ~25 instances of `(Flags.xxx or 0) + n` across codebase | **MEDIUM** |

### Total: 3 CRITICAL, 2 HIGH, ~30 MEDIUM, ~5 LOW bugs found

---

## RECOMMENDED FIX STRATEGY

1. **Immediate**: Fix the 3 CRITICAL `power_level or 1` bugs in SuperheroEvents by replacing with `safeNumFlag(state, "power_level", 1)`
2. **High Priority**: Add type safety to both `requiresStage` functions (SuperheroEvents and SuperheroPremiumEvents)
3. **Medium Priority**: Create a codemod to replace all `(state.Flags.xxx or 0) + n` patterns with `safeNumFlag(state, "xxx", 0) + n`
4. **Low Priority**: Add defensive nil-checks in text functions that access state.Flags without guards (already pcall-protected)
