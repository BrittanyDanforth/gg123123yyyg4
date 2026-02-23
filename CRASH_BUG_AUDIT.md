# Critical Crash Bug Audit Report

**Files audited:**
- `OccupationScreen` (13,414 lines)
- `ActivitiesScreen` (11,373 lines)

**Date:** 2026-02-23

---

## CRASH BUGS (will error and halt execution)

### BUG-1: Arithmetic on nil `job.salary` — CRITICAL

**File:** OccupationScreen, line 10076

```lua
if job.salary >= 100000 then difficulty = math.min(10, math.floor(job.salary / 50000)) end
```

**Why it crashes:** If `job.salary` is `nil`, then `nil >= 100000` throws `"attempt to compare nil with number"`. This function (`createJobCard`) is called for every job rendered. While catalog jobs have `salary` defaulted to 0 at line 889, server-sourced jobs or dynamically constructed job objects (lines 6607-6616, 9254-9261) may have `salary = nil` when the server omits the field. The `job.difficulty` nil check on line 10074 means this only fires for jobs without a difficulty field, making it an intermittent crash that's hard to reproduce.

**Fix:** `if (job.salary or 0) >= 100000 then difficulty = math.min(10, math.floor((job.salary or 0) / 50000)) end`

**Severity:** CRITICAL — crashes the entire job list rendering

---

### BUG-2: `UI.formatMoney(job.salary)` with nil salary — HIGH

**File:** OccupationScreen, line 10043

```lua
salaryLabel.Text = "💵 " .. UI.formatMoney(job.salary)
```

**Why it crashes:** If `job.salary` is nil and `UI.formatMoney` doesn't handle nil internally, this will throw an arithmetic error inside `formatMoney` or a `"attempt to concatenate nil"` error. Other call sites guard with `or 0` (lines 8238, 9675) but this one does not.

**Fix:** `UI.formatMoney(job.salary or 0)`

**Severity:** HIGH — crashes during job card rendering

---

### BUG-3: `UI.formatMoney(job.salary)` with nil salary (current job card) — HIGH

**File:** OccupationScreen, line 7675

```lua
salaryLabel.Text = "💵 " .. UI.formatMoney(job.salary) .. (IS_TINY_PHONE and "" or "/yr")
```

**Why it crashes:** Same as BUG-2. This is in `createCurrentJobCard`, which renders the player's active job. If server returns a job with no salary field, this crashes.

**Fix:** `UI.formatMoney(job.salary or 0)`

**Severity:** HIGH — crashes when viewing your current job

---

### BUG-4: String concat with nil `interviewScore` — HIGH

**File:** OccupationScreen, line 9206

```lua
log("Finalizing job application for: " .. tostring(jobId) .. " with score: " .. interviewScore)
```

**Why it crashes:** `.. interviewScore` where `interviewScore` could be nil causes `"attempt to concatenate a nil value"`. The `tostring()` wrapper is used for `jobId` but not for `interviewScore`. If called from a code path that bypasses the interview (e.g. direct hire), `interviewScore` could be nil.

**Fix:** `.. " with score: " .. tostring(interviewScore)`

**Severity:** HIGH — crashes during job application

---

### BUG-5: `item.effect` nil → concat crash and `#nil` crash — CRITICAL

**File:** ActivitiesScreen, line 4618-4626

```lua
local effectText = item.effect        -- could be nil
local displayEffect = effectText
if cost > 0 then
    displayEffect = effectText .. " 💵$" .. cost  -- line 4621: nil concat crash
end
-- ...
effectBadge.Size = UDim2.new(0, math.min(..., #displayEffect * ...), ...)  -- line 4626: #nil crash
```

**Why it crashes:** `item.effect` is not guarded with `or ""`. If any activity item lacks an `effect` field: (1) line 4621 crashes with `"attempt to concatenate a nil value"` when cost > 0, and (2) line 4626 crashes with `"attempt to get length of a nil value"` via `#displayEffect`. Other call sites handle this (line 4021: `item.effect or ""`), but `createActivityCard` does not.

**Fix:** `local effectText = item.effect or ""`

**Severity:** CRITICAL — crashes every time an activity without an `effect` field is rendered

---

### BUG-6: `item.effect` nil in crime card `#badgeText` — HIGH

**File:** ActivitiesScreen, lines 5117-5122

```lua
local badgeText = item.risk and ("Risk: " .. item.risk .. "%") or item.effect
-- ...
effectBadge.Size = UDim2.new(0, math.min(140, #badgeText * 7 + 16), 0, 24)
```

**Why it crashes:** If `item.risk` is nil/false AND `item.effect` is nil, then `badgeText` is nil, and `#badgeText` crashes with `"attempt to get length of a nil value"`. This affects `createCrimeCard`.

**Fix:** `local badgeText = item.risk and ("Risk: " .. item.risk .. "%") or item.effect or ""`

**Severity:** HIGH — crashes when rendering crime cards without risk or effect

---

### BUG-7: `activity.effect` nil assigned to TextLabel.Text — MEDIUM

**File:** ActivitiesScreen, line 9390

```lua
effectLabel.Text = activity.effect
```

**Why it crashes:** Roblox's `TextLabel.Text` property does not accept nil — it throws `"Unable to assign property Text. string expected, got nil"`. This is in `createStoryPathActivityCard`. Line 9371 guards with `activity.desc or activity.effect` but that can still be nil if both are nil.

**Fix:** `effectLabel.Text = activity.effect or ""`

**Severity:** MEDIUM — crashes when rendering story path activities without an effect

---

### BUG-8: `activity.desc or activity.effect` both nil → TextLabel.Text = nil — MEDIUM

**File:** ActivitiesScreen, line 9371

```lua
descLabel.Text = self:getGenderAwareTitle(activity.desc or activity.effect)
```

**Why it crashes:** If both `activity.desc` and `activity.effect` are nil, this passes nil to `getGenderAwareTitle`. If that function doesn't handle nil (likely string operations on the argument), it will crash.

**Fix:** `self:getGenderAwareTitle(activity.desc or activity.effect or "")`

**Severity:** MEDIUM — crashes when rendering story path activities

---

## LOGIC BUGS (won't crash but cause incorrect behavior)

### BUG-9: `self.playerState` already overwritten before "old state" comparisons — HIGH LOGIC

**File:** OccupationScreen, lines 4517 → 4544, 4561-4562

```lua
self.playerState = deepCopy(newState)  -- line 4517: overwrites old state
-- ... 27 lines later ...
local oldFlags = self.playerState and self.playerState.Flags or {}  -- line 4544: reads NEW state
local wasAge = self.playerState and self.playerState.Age or 0       -- line 4561: reads NEW state
local wasName = self.playerState and self.playerState.Name or ""    -- line 4562: reads NEW state
```

**Why it's broken:** The code intends to compare old flags/age/name against new values to detect "continue as child" or "time machine to baby". But `self.playerState` was already replaced with the new state at line 4517. So `oldFlags == newFlags`, `wasAge == newAge`, and `wasName == newName` — always. The continue-as-child detection by flag comparison at lines 4548-4556 will never trigger (old always equals new). The name-change detection at line 4565 will never trigger (wasName always equals newName). Only the `isNewLife` check (age <= 1) still works because it uses `newState.Age` directly.

**Fix:** Capture `wasAge`, `wasName`, and `oldFlags` *before* line 4517.

**Severity:** HIGH — continue-as-child detection is completely broken in OccupationScreen. Players who "Continue as Child" will see stale job data from their parent's life.

---

### BUG-10: Same old-state-after-overwrite bug in ActivitiesScreen — HIGH LOGIC

**File:** ActivitiesScreen, lines 782 → 804, 821

```lua
self.playerState = newState  -- line 782: overwrites old state
-- ... 22 lines later ...
local oldFlags = self.playerState and self.playerState.Flags or {}  -- line 804: reads NEW state
local wasName = self.playerState and self.playerState.Name or ""    -- line 821: reads NEW state
```

**Why it's broken:** Same as BUG-9. After line 782, `self.playerState` IS `newState`. So `oldFlags` and `wasName` are from the new state, not the old. The continue-as-child flag detection (lines 808-817) and name-change detection (line 823) will never trigger because they compare new values against themselves. Note: `wasAge` (line 770) and `wasInJail` (lines 767-778) are captured BEFORE the overwrite, so those still work correctly.

**Fix:** Capture `oldFlags` and `wasName` before line 782.

**Severity:** HIGH — continue-as-child detection is broken for flags/name comparison

---

### BUG-11: `self.state` never initialized in ActivitiesScreen — MEDIUM LOGIC

**File:** ActivitiesScreen — constructor (line 567-583) never sets `self.state`

Affected lines: 3328-3331, 3497-3500, 3509-3514, 3544-3547, 3557-3562, 3583-3584, 3587, 6936-6944, 7501

```lua
-- All of these are dead code because self.state is always nil:
if self.state then                          -- line 3328: always false
    self.state.MobState = ...               -- never executes
if self.state and self.state.MobState then  -- line 3497: always false
    self.state.MobState.respect = ...       -- never executes
if result.arrested and self.state then      -- line 3509: always false
    self.state.InJail = true                -- never executes
```

**Why it's broken:** The constructor initializes `self.playerState` (line 571) but there is no `self.state` property ever set. Every `self.state` reference is guarded with nil checks so it won't crash, but it means:
- Mob respect/rank is never updated locally after operations (lines 3497-3500, 3544-3547)
- Jail status is never updated locally after arrest (lines 3509-3514, 3557-3562)
- Prison escape doesn't update local state (lines 6936-6944)
- `getMobState()` (line 3583) never finds state via the `self.state` fallback

The `self.playerState` paths partially compensate, but the dual-state system is inconsistent.

**Severity:** MEDIUM — mob operations and arrests don't update local state, causing UI desync until next age-up sync

---

### BUG-12: `formatNumber` returns number 0 instead of string on unreachable path

**File:** OccupationScreen, line 5013

```lua
function OccupationScreen:formatNumber(num)
    if not num or num < 1000 then
        return tostring(num or 0)
    elseif num < 1000000 then
        return string.format("%.1fK", num / 1000)
    else
        return string.format("%.1fM", num / 1000000)
    end
    return 0  -- unreachable, and wrong type (number instead of string)
end
```

**Why it's broken:** Dead code — the if/elseif/else is exhaustive so line 5013 is unreachable. But if it were somehow reached, returning `0` (number) instead of `"0"` (string) would cause a type error when concatenated into a Text property. Low risk since it's unreachable.

**Severity:** LOW — dead code, but indicates sloppy maintenance

---

## POTENTIAL CRASH PATTERNS (context-dependent)

### PATTERN-1: `(x or 0) > 0 and x or fallback` — subtle but safe

**File:** OccupationScreen, lines 7884, 7893

```lua
local subs = (fameState.subscribers or 0) > 0 and fameState.subscribers or getBestFollowerCount()
local posts = (fameState.totalPosts or 0) > 0 and fameState.totalPosts or (fameState.totalVideos or 0)
```

These are actually safe. The `or 0` converts nil to 0 for the comparison, and the subsequent access returns the original value. In Lua, `0` is truthy so `(0 > 0 and x or y)` correctly returns `y`. No crash risk here.

### PATTERN-2: `pairs()` and `ipairs()` on potentially nil tables — SAFE

All `pairs()`/`ipairs()` calls on state-derived tables are guarded, e.g.:
- `state.Flags or {}` before iteration
- `self.Jobs or {}` (OccupationScreen line 9212)
- `mobState.operations` checked before `#mobState.operations` (ActivitiesScreen line 3101)

### PATTERN-3: `#table` on potentially nil — SAFE in most cases

Most `#table` usages are either on locally constructed tables or guarded with prior nil checks (e.g., `assets.Vehicles and #assets.Vehicles > 0`). The exceptions are BUG-5 and BUG-6 above.

### PATTERN-4: InvokeServer without pcall — SAFE

All `InvokeServer` calls in both files are wrapped in `pcall`. This is well-handled.

---

## SUMMARY TABLE

| # | File | Line | Severity | Type | Description |
|---|------|------|----------|------|-------------|
| 1 | OccupationScreen | 10076 | **CRITICAL** | Crash | `job.salary >= 100000` — nil arithmetic |
| 2 | OccupationScreen | 10043 | **HIGH** | Crash | `UI.formatMoney(job.salary)` — nil arg |
| 3 | OccupationScreen | 7675 | **HIGH** | Crash | `UI.formatMoney(job.salary)` — nil arg |
| 4 | OccupationScreen | 9206 | **HIGH** | Crash | `.. interviewScore` — nil concat |
| 5 | ActivitiesScreen | 4618-4626 | **CRITICAL** | Crash | `item.effect` nil → concat + #nil |
| 6 | ActivitiesScreen | 5117-5122 | **HIGH** | Crash | `item.effect` nil in crime card → #nil |
| 7 | ActivitiesScreen | 9390 | **MEDIUM** | Crash | `activity.effect` nil → TextLabel.Text |
| 8 | ActivitiesScreen | 9371 | **MEDIUM** | Crash | `desc or effect` both nil → TextLabel |
| 9 | OccupationScreen | 4517→4544 | **HIGH** | Logic | Old state read after overwrite |
| 10 | ActivitiesScreen | 782→804 | **HIGH** | Logic | Old state read after overwrite |
| 11 | ActivitiesScreen | constructor | **MEDIUM** | Logic | `self.state` never initialized (dead code) |
| 12 | OccupationScreen | 5013 | **LOW** | Logic | Dead return of wrong type |

**Total: 8 crash bugs, 4 logic bugs**
**Critical: 2, High: 6, Medium: 3, Low: 1**
