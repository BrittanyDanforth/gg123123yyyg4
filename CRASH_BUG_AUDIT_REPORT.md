# LifeClient Crash Bug Audit Report

**Date:** 2026-02-23
**Scope:** Patterns 1-6 as specified (boolean arithmetic, stale closures, Relationships iteration, InvokeServer safety, division by zero, tostring safety)
**File:** `/workspace/LifeClient` (~11K lines)

---

## CRITICAL Severity (Crashes with realistic server data)

### BUG-1: Boolean arithmetic on `currentState.Health` / `currentState.Happiness` in Purge handler

**Lines 10891-10892**

```lua
currentState.Health = math.clamp((currentState.Health or 50) + 10, 0, 100)
currentState.Happiness = math.clamp((currentState.Happiness or 50) + 15, 0, 100)
```

If `currentState.Health` is boolean `true` (server data corruption), `(true or 50)` evaluates to `true`, then `true + 10` throws `attempt to perform arithmetic (add) on boolean and number`.

**Fix:** `tonumber(currentState.Health) or 50`

---

### BUG-2: Boolean stat values concatenated with `"%"` in death screen

**Lines 5562-5565** (stat extraction):
```lua
local happiness = stats.Happiness or currentState.Happiness or 50
local health = stats.Health or currentState.Health or 0
local smarts = stats.Smarts or currentState.Smarts or 50
local looks = stats.Looks or currentState.Looks or 50
```

**Lines 5703-5706** (concatenation crash site):
```lua
{ icon = "😀", label = "Final Happiness", value = happiness .. "%", ... }
{ icon = "❤️", label = "Final Health",    value = health .. "%", ... }
{ icon = "🧠", label = "Intelligence",    value = smarts .. "%", ... }
{ icon = "✨", label = "Looks",           value = looks .. "%", ... }
```

If any stat field is boolean `true`, the `or` chain evaluates to `true`, then `true .. "%"` throws `attempt to concatenate a boolean value`.

**Fix:** `tonumber(stats.Happiness) or tonumber(currentState.Happiness) or 50` for each stat.

---

### BUG-3: `formatMoney()` crashes on boolean input

**Lines 970-974** (function definition):
```lua
local function formatMoney(n)
    if not n then return "$0" end
    if n >= 1_000_000_000 then  -- CRASH: boolean >= number
```

The `if not n` guard only catches `nil` and `false`. Boolean `true` passes this guard, then `true >= 1_000_000_000` throws `attempt to compare boolean < number`.

**Called at:**
- **Line 9581:** `formatMoney(currentState.Money or 0)`
- **Line 9981:** `formatMoney(state.Money or 0)`
- **Line 10057:** `formatMoney(state.Money or 0)`
- **Line 10118:** `formatMoney(state.Money or 0)`

If `currentState.Money` or `state.Money` is boolean `true`, `(true or 0)` = `true`, crash in `formatMoney`.

**Fix:** Add `n = tonumber(n)` at top of formatMoney, or `if type(n) ~= "number" then return "$0" end`.

Same issue in `sharedUI.formatMoney` at **lines 892-893**.

---

### BUG-4: `string.format("%d", ...)` crashes on boolean Age

**Line 9576-9579:**
```lua
ageYearLabel.Text = string.format(
    "Age %d • %d",
    currentState.Age or 0,
    getCurrentYear(currentState.Age)
)
```

**Line 9980:**
```lua
ageYearLabel.Text = string.format("Age %d • %d", state.Age or 0, getCurrentYear(state.Age))
```

**Line 10056:**
```lua
ageYearLabel.Text = string.format("Age %d • %d", state.Age or 18, getCurrentYear(state.Age))
```

**Line 10117:**
```lua
ageYearLabel.Text = string.format("Age %d • %d", state.Age or 0, getCurrentYear(state.Age))
```

If `state.Age` is boolean `true`, `(true or 0)` = `true`, and `string.format("%d", true)` throws `bad argument to 'format' (number expected, got boolean)`.

Additionally, `getCurrentYear(true)` at **line 716** does `BIRTH_YEAR + (true or 0)` = `BIRTH_YEAR + true`, which also crashes.

**Fix:** `tonumber(currentState.Age) or 0` at each call site, and `tonumber(age) or 0` in `getCurrentYear`.

---

### BUG-5: `child.age` boolean crashes `string.format("%d", ...)`

**Line 5528:**
```lua
DeathUI.continueAsKidBtn.Text = string.format(
    "👶 Continue as %s (Age %d)",
    child.name or "Your Child",
    child.age or 18
)
```

If `child.age` is boolean `true`, `(true or 18)` = `true`, and `string.format("...%d", true)` crashes.

**Fix:** `tonumber(child.age) or 18`

---

## HIGH Severity

### BUG-6: Missing `type(rel) == "table"` check before `rel.gender` access

**Lines 10325-10327:**
```lua
for id, rel in pairs(state.Relationships) do
    if id == babyId or (type(rel) == "table" and rel.pendingName) then
        babyGender = rel.gender  -- CRASH if id==babyId and rel is boolean/number
        break
    end
end
```

The `type(rel) == "table"` check is only on the second branch (`rel.pendingName`). When `id == babyId` matches, the code accesses `rel.gender` without verifying `rel` is a table. If `rel` is a boolean or number (e.g., `ex_partners = true`), indexing it throws `attempt to index a boolean/number value`.

**Fix:** `if (id == babyId or (type(rel) == "table" and rel.pendingName)) and type(rel) == "table" then`

---

### BUG-7: `stats.completed` boolean concatenation in Purge death message

**Line 10909-10910:**
```lua
if stats and stats.completed then
    deathCause = "Killed during The Purge (Survived " .. stats.completed .. " scenarios)"
end
```

The truthiness check `stats.completed` passes for boolean `true`. Then `true .. " scenarios"` throws `attempt to concatenate a boolean value`.

**Fix:** `tostring(stats.completed)` or `tonumber(stats.completed) or 0`

---

### BUG-8: Boolean in net worth asset calculation

**Lines 5684, 5689, 5694:**
```lua
netWorth = netWorth + (prop.value or prop.price or 0)     -- line 5684
netWorth = netWorth + (vehicle.value or vehicle.price or 0) -- line 5689
netWorth = netWorth + (item.value or item.price or 0)       -- line 5694
```

If `prop.value` is boolean `true` (server data), `(true or prop.price or 0)` = `true`, then `netWorth + true` crashes.

**Fix:** `(tonumber(prop.value) or tonumber(prop.price) or 0)` for each.

---

## MEDIUM Severity

### BUG-9: Daily rewards `r.totalCash` and `r.newStreak` concatenation without tostring

**Lines 7421-7434** (inside `if ok and r and r.success` block):
```lua
txt = "🏠 +$" .. r.totalCash .. " (already own home!)"     -- line 7421
txt = r.isInGroup and "🏰 Mega Mansion + $"..r.totalCash.."!" or ... -- line 7423
txt = rewindTxt .. " + $" .. r.totalCash .. "!"             -- line 7427
txt = "🚀 $" .. r.totalCash .. "! + 🏆 Achievement!"       -- line 7429
txt = "💵 +$" .. r.totalCash                                -- line 7431
DR.streak.Text = "🔥 Streak: " .. r.newStreak .. " days"    -- line 7434
```

If the server response has `totalCash = nil` or `newStreak = nil` (malformed response), these all crash with `attempt to concatenate a nil value`. No `or 0` fallback is present.

**Fix:** `tostring(r.totalCash or 0)` and `tostring(r.newStreak or 0)`

---

### BUG-10: Daily rewards `d.currentStreak` boolean concatenation

**Line 7391:**
```lua
DR.streak.Text = "🔥 Streak: " .. (d.currentStreak or 0) .. " days"
```

If `d.currentStreak` is boolean `true`, `(true or 0)` = `true`, then `"Streak: " .. true` crashes.

**Fix:** `tostring(tonumber(d.currentStreak) or 0)`

---

## CLEAN Results (No bugs found)

### Pattern 4: pcall-unprotected InvokeServer calls
All 17 `InvokeServer()` calls in the codebase are properly wrapped in `pcall`. No issues found.

### Pattern 5: Division by zero
All division operations use constant divisors (100, 1000, 1000000, 7, 2, 3600, 60) or have upstream guards that prevent zero divisors. Luau division by zero produces `inf`/`-inf`/`nan` rather than crashing, so even unguarded cases are not crash risks.

### Pattern 2: Stale closures in task.delay/task.spawn
All `task.delay` callbacks that access UI elements either (a) check for nil before access, (b) access persistent UI objects that aren't destroyed during the client's lifetime, or (c) access Roblox Instances where property assignment on destroyed objects is a silent no-op. No confirmed crash bugs from stale closures.

### Pattern 3: Missing `type(rel) == "table"` on Relationships iteration
The main iteration at **line 5645** correctly has `if type(rel) == "table" then`. Only the baby naming loop at line 10325 is missing the check (reported as BUG-6 above).

---

## Summary

| ID | Severity | Line(s) | Pattern | Description |
|----|----------|---------|---------|-------------|
| BUG-1 | CRITICAL | 10891-10892 | `or N` + arithmetic | Boolean Health/Happiness + arithmetic in Purge |
| BUG-2 | CRITICAL | 5562-5565, 5703-5706 | `or N` + concat | Boolean stats .. "%" in death screen |
| BUG-3 | CRITICAL | 970-974, 892-893 | `or 0` + comparison | formatMoney boolean >= number crash |
| BUG-4 | CRITICAL | 9576-9579, 9980, 10056, 10117, 716 | `or 0` + format/arith | Boolean Age in string.format %d and getCurrentYear |
| BUG-5 | CRITICAL | 5528 | `or N` + format | Boolean child.age in string.format %d |
| BUG-6 | HIGH | 10325-10327 | Missing type check | rel.gender access without table check |
| BUG-7 | HIGH | 10909-10910 | Boolean concat | stats.completed boolean .. string |
| BUG-8 | HIGH | 5684, 5689, 5694 | `or 0` + arithmetic | Boolean asset value in net worth sum |
| BUG-9 | MEDIUM | 7421-7434 | Missing tostring | r.totalCash/r.newStreak nil concatenation |
| BUG-10 | MEDIUM | 7391 | `or 0` + concat | d.currentStreak boolean concatenation |

**Total: 5 CRITICAL, 3 HIGH, 2 MEDIUM**
