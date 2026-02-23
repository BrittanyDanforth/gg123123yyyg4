# LifeBackend.lua Crash Bug Audit Report

**File:** `/workspace/LifeBackend.lua` (40,259 lines)  
**Date:** 2026-02-23  
**Auditor:** Claude (automated deep audit)

---

## Summary

The codebase is **well-defended overall** — the authors clearly knew about nil/boolean crash patterns and proactively added many guards (`safeNumFlag`, `clamp` with `tonumber`, `or 0` patterns, pcall wrappers). However, **16 unprotected `OnServerInvoke` handlers** bypass the `safeHandler` pcall wrapper, meaning any unhandled error in those code paths will **crash the entire Roblox server** (disconnecting all players). Several concrete crash bugs exist in those unprotected paths.

---

## BUG #1 — `handleTimeMachine`: Nil `yearsBack` from client crashes server

**Line:** 39778  
**Severity:** CRITICAL  
**Code:**
```lua
-- Line 39777-39784
local currentAge = state.Age
local targetAge = yearsBack == -1 and 0 or (currentAge - yearsBack)

if targetAge < 0 then
    targetAge = 0
end

local yearsRewound = currentAge - targetAge
```

**Why it crashes:** `handleTimeMachine` is an **unprotected** `OnServerInvoke` handler (line 14954). The `yearsBack` parameter comes directly from the client with **no validation**. If a client sends `nil` (or any non-number), then:
- `currentAge - yearsBack` → `number - nil` → **"attempt to perform arithmetic (sub) on number and nil"**
- Even if `currentAge` is also nil: `nil < 0` → **"attempt to compare two nil values"**

Additionally, line 39799: `state.Year - yearsRewound` will crash if `state.Year` is nil.

**Fix:** Add at the top of the function:
```lua
if not yearsBack or type(yearsBack) ~= "number" then
    return { success = false, message = "Invalid time travel request." }
end
if not state or not state.Age or type(state.Age) ~= "number" then
    return { success = false, message = "State not ready." }
end
```

---

## BUG #2 — `handleTimeMachine`: Boolean `free_rewinds` flag crashes server

**Line:** 39710  
**Severity:** CRITICAL  
**Code:**
```lua
-- Line 39710
if state and state.Flags and state.Flags.free_rewinds and state.Flags.free_rewinds > 0 then
```

**Why it crashes:** If `state.Flags.free_rewinds` is boolean `true` (which can happen if any event definition accidentally uses `setFlags = { free_rewinds = true }`), then `true > 0` crashes with **"attempt to compare boolean and number"**. This is in an **unprotected** handler.

Also line 39764: `state.Flags.free_rewinds - 1` would crash with `true - 1` = **"attempt to perform arithmetic (sub) on boolean and number"**.

And line 15292 (in `ClaimDailyReward`, also unprotected):
```lua
local currentFreeRewinds = state.Flags.free_rewinds or 0
```
If `free_rewinds` is `true`, then `true or 0` = `true`, then `true + 2` on line 15296 crashes.

**Fix:** Use `safeNumFlag` consistently:
```lua
local freeRewinds = safeNumFlag(state, "free_rewinds", 0)
if state and freeRewinds > 0 then
```

---

## BUG #3 — 16 unprotected `OnServerInvoke` handlers can crash the server

**Lines:** 14872, 14876, 14880, 14884, 14954, 14960, 14976, 14986, 14991, 14996, 15000, 15004, 15013, 15059, 15128, 15349  
**Severity:** CRITICAL  

**Code (examples):**
```lua
-- Line 14872 - NOT wrapped in safeHandler
self.remotes.JoinMob.OnServerInvoke = function(player, familyId)
    return self:handleJoinMob(player, familyId)
end

-- Line 14880 - NOT wrapped in safeHandler
self.remotes.DoMobOperation.OnServerInvoke = function(player, operationId, modifiers)
    return self:handleMobOperation(player, operationId, modifiers)
end

-- Line 14954 - NOT wrapped in safeHandler
self.remotes.UseTimeMachine.OnServerInvoke = function(player, yearsBack)
    return self:handleTimeMachine(player, yearsBack)
end
```

**Why it crashes:** In Roblox, an unhandled error in an `OnServerInvoke` callback **crashes the server thread**. The other handlers (DoActivity, CommitCrime, ApplyForJob, etc.) are properly wrapped in `safeHandler` which uses pcall. These 16 handlers are NOT wrapped, so any error (nil access, type mismatch, external module failure) will crash the server.

Affected handlers:
1. `JoinMob` (14872)
2. `LeaveMob` (14876)
3. `DoMobOperation` (14880)
4. `CheckGamepass` (14884)
5. `UseTimeMachine` (14954)
6. `UseExtraLife` (14960)
7. `ContinueAsKid` (14976)
8. `GodModeEdit` (14986)
9. `GetGodModeInfo` (14991)
10. `DoRoyalDuty` (14996)
11. `Abdicate` (15000)
12. `GetRoyalInfo` (15004)
13. `GetGlobalLeaderboard` (15013)
14. `GetDailyRewards` (15059)
15. `ClaimDailyReward` (15128)
16. `NameBaby` (15349)

**Fix:** Wrap all 16 in `safeHandler`:
```lua
self.remotes.JoinMob.OnServerInvoke = safeHandler(function(self, player, familyId)
    return self:handleJoinMob(player, familyId)
end)
```

---

## BUG #4 — `handleGodModeEdit`: Calls undefined methods on state object

**Line:** 39231, 39237  
**Severity:** HIGH  
**Code:**
```lua
-- Line 39229-39237
if payload.clearCareer then
    if state.CurrentJob then
        state:ClearCareer()   -- Line 39231
        table.insert(summaries, "Career cleared")
    end
elseif payload.careerId and type(payload.careerId) == "string" and payload.careerId ~= "" then
    local jobData = self:findJobByInput(payload.careerId)
    if jobData then
        state:SetCareer(jobData)  -- Line 39237
```

**Why it crashes:** `state:ClearCareer()` and `state:SetCareer()` call methods that must exist on the state object (defined externally, presumably in LifeState module). Unlike `state:SetFlag` (which is guarded with `if state.SetFlag then` at line 24897), these are called without checking if the method exists. If the state was loaded from a save and the metatable isn't set up, or the LifeState module changed, the server crashes. And `handleGodModeEdit` is an **unprotected** handler.

**Fix:**
```lua
if state.ClearCareer then
    state:ClearCareer()
else
    state.CurrentJob = nil
    state.Flags.employed = nil
    state.Flags.has_job = nil
end
```

---

## BUG #5 — `formatEducation`: Crashes on non-string `state.Education`

**Line:** 6715  
**Severity:** HIGH  
**Code:**
```lua
-- Line 6711-6715
local function formatEducation(educationLevel)
    if not educationLevel or educationLevel == "" then
        return "No Formal Education"
    end
    return EducationDisplayNames[educationLevel:lower()] or educationLevel:gsub(...)
end
```

**Why it crashes:** If `state.Education` is boolean `true` or a number (from data corruption or a `setFlags` directive), the nil check at line 6712 passes (`not true` = false, `true == ""` = false), then `:lower()` crashes with **"attempt to call method 'lower' (a nil value)"** since booleans/numbers don't have string methods.

Called from:
- `generateObituary` (line 7230) — during death processing
- `buildDeathMeta` (line 7420) — during death processing  
- `enrollEducation` (line 32227) — in a `safeHandler`-wrapped handler

The first two are called from `completeAgeCycle` which is called from `handleAgeUp` which IS pcall-wrapped. So this won't crash the server, but it will silently break the death flow, potentially causing a softlock (player dies but never sees death screen).

**Fix:**
```lua
local function formatEducation(educationLevel)
    if not educationLevel or type(educationLevel) ~= "string" or educationLevel == "" then
        return "No Formal Education"
    end
```

---

## BUG #6 — `bail_violations` read uses `or 0` instead of `safeNumFlag`

**Line:** 22531  
**Severity:** MEDIUM  
**Code:**
```lua
-- Line 22531
local hadIncidents = state.Flags.bail_violations or 0
-- Line 22536
if hadIncidents > 0 then convictionChance = convictionChance + (hadIncidents * 15) end
```

**Why it crashes:** While `bail_violations` is consistently SET via `safeNumFlag` (lines 27166, 27892, 34116, 34893, 35371), it is READ here with `or 0`. If any event definition or external code sets `setFlags = { bail_violations = true }`, then `true or 0` = `true`, and `true > 0` crashes with **"attempt to compare boolean and number"**. This code runs during `handleAgeUp` which IS pcall-protected, so it won't crash the server, but it will break the court date processing silently.

**Fix:**
```lua
local hadIncidents = safeNumFlag(state, "bail_violations", 0)
```

---

## BUG #7 — `resetLife` doesn't clear `HousingState`

**Line:** 23595–24051  
**Severity:** MEDIUM  
**Code:**
```lua
function LifeBackend:resetLife(player)
    -- ... extensive flag clearing ...
    -- MISSING: No HousingState reset!
end
```

**Why it's a bug:** The `resetLife` function meticulously clears career, education, prison, crime, fame, mob, royal, death, assets, and path flags. But it never resets `state.HousingState`. This means a new baby could inherit housing status like `"renter"`, `"homeless"`, or have a non-zero `rent` from the previous life. The `applyLivingExpenses` function (line 18632) checks `state.HousingState` and would charge rent to a baby.

The function creates a fresh state via `createInitialState` (line 23635), which may or may not initialize `HousingState` — but then the explicit flag clearing afterwards doesn't touch it.

**Fix:** Add after line 23930:
```lua
newState.HousingState = {
    status = "with_parents",
    type = "family_home",
    rent = 0,
    moveInYear = nil,
    yearsWithoutPayingRent = 0,
}
newState.Flags.living_with_parents = true
newState.Flags.homeless = nil
newState.Flags.renter = nil
newState.Flags.moved_out = nil
newState.Flags.has_apartment = nil
newState.Flags.has_own_place = nil
```

---

## BUG #8 — `resetLife` doesn't clear addiction state

**Line:** 23595–24051  
**Severity:** MEDIUM  
**Code:** The `resetLife` function doesn't clear addiction-related state fields.

**Why it's a bug:** The `processAddictions` function is called every year during `handleAgeUp` (line 22717). If `state.Addictions` or addiction-related flags persist from a previous life, a newborn baby could have addiction effects applied. The reset function clears crime flags, education flags, career flags, etc., but doesn't explicitly reset `state.Addictions` or addiction flags like `addicted_to_*`, `in_rehab`, `substance_use`, etc.

**Fix:** Add to `resetLife`:
```lua
newState.Addictions = {}
newState.Flags.addicted = nil
newState.Flags.in_rehab = nil
newState.Flags.substance_use = nil
newState.Flags.recovering_addict = nil
```

---

## NON-ISSUES (Verified Safe)

The following areas were audited and found to be properly guarded:

1. **`handleAgeUp` arithmetic** (lines 22462-22467): `state.Age = (state.Age or 0) + 1` — properly nil-guarded.

2. **`resolvePendingEvent` choice handling** (lines 25139-25194): Properly handles nil choices (line 25188), out-of-bounds choice index (line 25191), and clears `awaitingDecision` on all error paths.

3. **`EventEngine.completeEvent`** (line 25337-25339): Wrapped in pcall. Result checked for nil/failed.

4. **`onResolve` callbacks** (lines 25664-25668): All pcall-protected.

5. **`onComplete` callbacks** (lines 25657-25661): All pcall-protected.

6. **`OnServerEvent` handlers** (AgeUp, SubmitChoice, MinigameResult, etc.): All pcall-wrapped.

7. **`addMoney`** (line 16211): Validates type before arithmetic.

8. **`clamp`** (line 5527): Uses `tonumber()` with fallback — nil-safe.

9. **`formatMoney`** (line 5615): Checks `type(amount) ~= "number"` — nil-safe.

10. **`safeNumFlag`** (line 293): Properly handles boolean flags in arithmetic.

11. **`string.format` with `%s`**: Lua's `%s` calls `tostring()` implicitly — nil prints as "nil", no crash.

12. **`FireClient` calls**: Don't crash if player has disconnected.

13. **No `InvokeClient` calls**: The file only uses `OnServerInvoke` (server responds to client), never `InvokeClient` (server calls client and waits). No hang risk.

14. **`resetLife` covers most state**: Career, education, prison, crime, death, assets, events, paths, fame, mob, royal state all properly reset.

---

## Priority Fix Order

1. **BUG #3** — Wrap 16 unprotected `OnServerInvoke` handlers in `safeHandler` (5 min, prevents ALL server crashes from those paths)
2. **BUG #1** — Validate `yearsBack` parameter in `handleTimeMachine` (1 min)
3. **BUG #2** — Use `safeNumFlag` for `free_rewinds` reads (1 min)
4. **BUG #4** — Guard `ClearCareer`/`SetCareer` method calls (2 min)
5. **BUG #5** — Add type check in `formatEducation` (1 min)
6. **BUG #6** — Use `safeNumFlag` for `bail_violations` read (1 min)
7. **BUG #7** — Reset `HousingState` in `resetLife` (2 min)
8. **BUG #8** — Reset addiction state in `resetLife` (1 min)
