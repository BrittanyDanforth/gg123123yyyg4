# CRASH BUG AUDIT REPORT

**Files Audited:** Minigames, StoryPathsScreen, ProgressScreen, RelationshipsScreen  
**Date:** 2026-02-23  
**Severity:** CRITICAL confirmed bugs only

---

## BUG #1 — Minigames `play()` Double-Play Crash (CRITICAL)

**File:** `Minigames`  
**Line:** 4592  
**Severity:** CRITICAL — Game-breaking crash / ghost loops / callback leak

### The Bug

`play()` does NOT check if a game is already active before starting a new one. There is no `self.activeGame` guard and no call to `self:cancel()`.

```lua
-- Line 4592
function Minigames:play(gameType, callback, options)
    options = options or {}
    -- BUG: No check for self.activeGame ~= nil
    -- BUG: No call to self:cancel() to clean up previous game
    print("[Minigames] Starting minigame:", gameType)
    local success, err = pcall(function()
        if gameType == "debate" then
            self:startDebate(callback, options)   -- blindly overwrites self.callback
        ...
```

Every `startXXX` function (lines 1240, 1794, 2227, 2520, 2734, 3276, 3645, 4278, 6103, 7154) blindly overwrites `self.activeGame` and `self.callback` without cleanup.

### What Happens

If `play()` is called while a game is already running:

1. **Callback leak:** `self.callback` is overwritten — the old game's callback will NEVER fire. Callers waiting for a result hang forever.
2. **Ghost timer threads:** Old game's `task.spawn` threads (debate timer, mash timer, cop chase, prison guard, hack timer) continue running with stale references.
3. **Ghost input connections:** Old game's `MouseButton1Click`/`InputBegan` connections remain active, processing input meant for the new game.
4. **UI state corruption:** Two overlay frames visible simultaneously; both games fighting over shared state variables like `self.activeGame`.
5. **Thread crashes:** Old timer threads check `self.activeGame == "debate"` but it now says `"combat"`, causing early termination or undefined behavior.

### Fix

Add a guard at the top of `play()`:

```lua
function Minigames:play(gameType, callback, options)
    if self.activeGame then
        warn("[Minigames] Game already active:", self.activeGame, "- cancelling before starting", gameType)
        self:cancel()
    end
    ...
```

---

## BUG #2 — StoryPathsScreen Boolean Corruption Crash (CRITICAL)

**File:** `StoryPathsScreen`  
**Lines:** 860, 864, 867, 870, 873, 883, 886, 891 (source); crash at 908/913, 1299, 1300, 1354, 1430 (impact)  
**Severity:** CRITICAL — Crashes the entire Story Paths screen

### The Bug

`getPathProgress()` returns flag values using `flags.xxx or 0`. If a flag is accidentally set to `true` (boolean) instead of a number — common in Roblox when a system does `flags.mafia_progress = true` instead of `flags.mafia_progress = 1` — the `or 0` does NOT catch it because `true or 0 == true`.

**Vulnerable lines (all return boolean `true` if flag is corrupted):**

```lua
-- Line 860 - mafia
return mobState.respect or flags.mafia_progress or 0

-- Line 864 - celebrity
return flags.celebrity_progress or state.Fame or 0

-- Line 867 - criminal
return flags.crime_reputation or flags.criminal_progress or 0

-- Line 870 - political
return flags.political_influence or flags.political_progress or 0

-- Line 873 - royal
return flags.royal_favor or flags.royal_progress or 0

-- Line 883 - double_lives
return flags.mission_xp or flags.double_lives_progress or 0

-- Line 886 - hacker
return flags.hacker_progress or 0

-- Line 891 - default fallback
return flags[progressKey] or 0
```

**Only `superhero` (lines 876-880) is safe** because it has explicit type checking:

```lua
-- Lines 876-880 - superhero (SAFE)
local pp = flags.power_progress
if type(pp) == "number" then return pp end
local sp = flags.superhero_progress
if type(sp) == "number" then return sp end
return 0
```

### Crash Sites

The boolean value returned from `getPathProgress()` crashes at:

| Line | Code | Error |
|------|------|-------|
| 913 | `if progress >= threshold.threshold then` | `attempt to compare boolean and number` |
| 1299 | `progressToNext = actualProgress - currentMin` | `attempt to perform arithmetic (sub) on boolean and number` |
| 1300 | `progressToNext / neededForNext` | `attempt to perform arithmetic (div) on boolean and number` |
| 1354 | `math.floor(actualProgress)` | `invalid argument #1 to 'floor' (number expected, got boolean)` |
| 1430 | `math.floor(actualProgress)` | `invalid argument #1 to 'floor' (number expected, got boolean)` |

### Fix

Apply the same pattern used for `superhero` to all paths:

```lua
if pathId == "mafia" then
    local mobState = state.MobState or {}
    local val = mobState.respect or flags.mafia_progress
    if type(val) == "number" then return val end
    return 0
```

Or add a single type-safe wrapper at the end of `getPathProgress()`:

```lua
-- At the bottom of getPathProgress, before each return:
local result = flags[progressKey] or 0
return type(result) == "number" and result or 0
```

---

## BUG #3 — ProgressScreen Boolean Corruption Crash (MODERATE)

**File:** `ProgressScreen`  
**Lines:** 206, 216, 223  
**Severity:** MODERATE — Crashes individual award checks (pcall'd in some contexts but not all)

### The Bug

Same boolean corruption pattern as Bug #2, but in award check functions:

```lua
-- Line 206: missions_completed could be boolean
return state.Flags.has_secret_identity and (state.Flags.missions_completed or 0) >= 10
-- If missions_completed == true: (true or 0) >= 10 → true >= 10 → CRASH

-- Line 216: scandals could be boolean
return (royalState.scandals or 0) >= 5
-- If scandals == true: (true or 0) >= 5 → true >= 5 → CRASH

-- Line 223: popularity could be boolean
return (royalState.popularity or 0) >= 90
-- If popularity == true: (true or 0) >= 90 → true >= 90 → CRASH
```

### Fix

```lua
-- Line 206
return state.Flags.has_secret_identity and (tonumber(state.Flags.missions_completed) or 0) >= 10

-- Line 216
return (tonumber(royalState.scandals) or 0) >= 5

-- Line 223
return (tonumber(royalState.popularity) or 0) >= 90
```

---

## BUG #4 — StoryPathsScreen Division by Zero (LATENT)

**File:** `StoryPathsScreen`  
**Line:** 1300  
**Severity:** LATENT — Not triggered with current hardcoded data but exploitable

### The Bug

```lua
-- Line 1296-1300
local currentMin = currentThreshold and currentThreshold.threshold or 0
local nextMin = nextThreshold.threshold
neededForNext = nextMin - currentMin
progressToNext = actualProgress - currentMin
progressPct = math.clamp(progressToNext / neededForNext, 0, 1)
```

If two consecutive thresholds share the same value (e.g., both 0), `neededForNext = 0` and the division produces `inf` or `nan`. While `math.clamp` handles `inf` (clamping to 1), `0/0 = nan` and `math.clamp(nan, 0, 1) = nan`, which poisons all subsequent UI calculations.

With the current hardcoded `StageThresholds`, all values are strictly increasing so this cannot trigger today. But any future threshold data or dynamic data with duplicates would hit this.

### Fix

```lua
if neededForNext > 0 then
    progressPct = math.clamp(progressToNext / neededForNext, 0, 1)
else
    progressPct = 1
end
```

---

## NOT BUGS — Confirmed Safe Patterns

### Minigames — `while true` loop (line 4785)
The `enableRareAutoPurge()` loop at line 4785 is properly managed:
- Thread stored in `self._purgeAutoThread` (line 4784)
- Cancelled in `cancel()` (line 4734)
- Cancelled in `disableRareAutoPurge()` (line 4810)
- Re-entry protected: existing thread cancelled before spawning new one (line 4777)

### Minigames — Completion callbacks
All `self.callback()` invocations are guarded with `if self.callback then` (lines 1568, 2096, 2396, 2591, 2848, 3156, 3922, 4510, 4532, 6083, 7135). The `won` parameter is always a concrete boolean value (never nil). The `data` parameter is always a table literal. No nil callback crashes possible from internal flow.

### Minigames — Division by zero in score calculations
- Line 3316: `self.mashTaps / self.mashTarget` — if `mashTarget = 0`, result is `inf`, and `math.min(1, inf) = 1`. Not a crash, just max progress immediately. Target defaults to 20 (line 3286).
- Line 4336: `hp / self.purgeMaxHp` — `purgeMaxHp` is hardcoded to 100 (line 4286). Safe.
- Line 5474: `oppHealth / oppMaxHealth` — `oppMaxHealth` comes from `100 * opponent.healthMod` where all built-in opponents have healthMod >= 0.5 (lines 4908-4914). Safe with built-in data; custom opponents with healthMod=0 would cause inf (not crash, but visual glitch).

### RelationshipsScreen — No critical bugs found
- `getRelationships()` returns `{}` on nil state (line 1194) — safe for `pairs()`
- All `for id, rel in pairs(rels)` loops have `type(rel) == "table"` guards (lines 1155, 1746, 2301, 2495, 2660)
- `createPersonCard()` validates person at entry (line 2756) and adds field defaults (lines 2762-2766)
- Click handlers check `interactBtn and interactBtn.Parent` before accessing destroyed UI (line 3193)
- `getFamily()` returns a constructed array — safe for `ipairs()` (line 1728+)
- No unguarded `rel.name`, `rel.age` access found — all go through table-typed loops

### ProgressScreen — Mostly safe
- Award checks properly guard nil state with `state and state.Flags and ...` pattern
- `(state.Age or 0)`, `(state.Money or 0)` on direct state fields (not flags) are safe — these are always numbers from the backend
- Leaderboard fetching has proper debounce and timeout recovery (lines 1361-1455)
- Only the 3 flag-comparison lines noted in Bug #3 are vulnerable

---

## Summary

| # | File | Line(s) | Bug | Severity |
|---|------|---------|-----|----------|
| 1 | Minigames | 4592 | `play()` no active-game guard — double-play crash, ghost loops, callback leak | CRITICAL |
| 2 | StoryPathsScreen | 860,864,867,870,873,883,886,891 | Boolean flag corruption → arithmetic crash in progress calculations | CRITICAL |
| 3 | ProgressScreen | 206, 216, 223 | Boolean flag corruption → comparison crash in award checks | MODERATE |
| 4 | StoryPathsScreen | 1300 | Division by zero if consecutive thresholds equal (latent with current data) | LATENT |
