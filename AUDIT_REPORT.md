# LifeClient Critical Bug Audit Report

**File:** `/workspace/LifeClient` (10,984 lines)
**Date:** 2026-02-23
**Focus:** Game-breaking crashes (nil errors, missing pcall, unsafe remote calls)

---

## BUG #1 — CRITICAL: `SubmitChoice:FireServer()` called without nil-check or pcall (line 6920)

**Line:** 6920
**Code:**
```lua
SubmitChoice:FireServer(pendingMinigameEventId, pendingMinigameChoiceIndex)
```

**Context:** Inside the minigame completion callback (`minigamesInstance:play` callback at line 6917). This fires **asynchronously** after a minigame finishes — the game state can change between when the minigame starts and when it completes.

**Why it crashes:**
1. `SubmitChoice` is obtained via `getRemote("SubmitChoice")` at line 157, which uses `WaitForChild` with a 5-second timeout. If the server was slow to create remotes, `SubmitChoice` is **nil**, and `:FireServer()` on nil yields: `"attempt to index nil with 'FireServer'"`.
2. `pendingMinigameEventId` can be nil if a new-life reset (line 9897) clears it before the callback runs: `pendingMinigameEventId = nil`. Sending nil to the server may cause the server to error.
3. No pcall wrapping means any network error crashes the client.

**Severity:** **GAME-BREAKING** — Crashes the client when a minigame finishes if remotes loaded slowly, or if the player died/reset during the minigame.

---

## BUG #2 — CRITICAL: `SubmitChoice:FireServer()` called without nil-check or pcall (line 6929)

**Line:** 6929
**Code:**
```lua
SubmitChoice:FireServer(EventUI.currentEventId, choiceIndex)
```

**Context:** Inside the `handleChoice` function, which runs when a player clicks a choice button in an event card.

**Why it crashes:** Same root cause as Bug #1 — `SubmitChoice` could be nil. While line 6759 guards against `EventUI.currentEventId` being nil (returns early), there is **no guard** for `SubmitChoice` itself being nil, and no pcall to catch network errors.

**Severity:** **GAME-BREAKING** — Crashes the client every time a player makes a choice if `SubmitChoice` remote failed to load.

---

## BUG #3 — CRITICAL: `RequestAgeUp:FireServer()` called without nil-check or pcall (line 10606)

**Line:** 10606
**Code:**
```lua
RequestAgeUp:FireServer()
```

**Context:** Inside the age button click handler (line 10573). This is the **most frequently called remote** — fired every time the player taps the "Age" button.

**Why it crashes:** `RequestAgeUp` is obtained via `getRemote("RequestAgeUp")` at line 155. If the server hasn't created the remote within the 5-second timeout, this is nil. Every single tap of the age button would crash: `"attempt to index nil with 'FireServer'"`.

**Severity:** **GAME-BREAKING** — The age button is the core game mechanic. If this remote fails to load, the entire game is unplayable and crashes on every tap.

---

## BUG #4 — CRITICAL: `SetLifeInfo:FireServer()` called without nil-check or pcall (lines 8299, 8509)

**Line 8299:**
```lua
SetLifeInfo:FireServer(cName, GodModeCreateData.gender)
```

**Line 8509:**
```lua
SetLifeInfo:FireServer(chosenName, selectedGender, selectedCountry)
```

**Context:** Line 8299 fires when the player starts a God Mode custom life. Line 8509 fires when the player picks a name during normal intro flow. Both are inside `MouseButton1Click` handlers.

**Why it crashes:** `SetLifeInfo` is obtained via `getRemote("SetLifeInfo")` at line 159. If nil, both lines crash with `"attempt to index nil with 'FireServer'"`. No pcall wrapper either.

**Severity:** **GAME-BREAKING** — The player cannot start a new life. The game crashes on the intro screen when they click to confirm their name.

---

## BUG #5 — HIGH: `SetEngagementBonus:FireServer()` without pcall (line 7590)

**Line:** 7590
**Code:**
```lua
SetEngagementBonus:FireServer("group")
```

**Context:** Inside a `task.spawn` block (line 7573) that runs automatically 0.5 seconds after the script loads. The local `SetEngagementBonus` variable IS nil-checked on line 7575-7576 (`if not SetEngagementBonus then return end`), so it won't crash from nil.

**Why it's risky:** The FireServer call is **not wrapped in pcall**. If there's a network error, the entire `task.spawn` coroutine crashes. Since this runs during startup, the error could appear in the console but is non-fatal for gameplay.

**Severity:** **HIGH (but not game-breaking)** — Won't crash from nil since it has a guard, but network errors are unhandled. The `task.spawn` isolation limits the blast radius.

---

## BUG #6 — HIGH: `ResetLife:FireServer()` without pcall (line 5385)

**Line:** 5385
**Code:**
```lua
ResetLife:FireServer()
```

**Context:** Inside the death screen's "Start New Life" button click handler (line 5382). There IS a nil-check on line 5383 (`if ResetLife then`), so it won't crash from nil.

**Why it's risky:** No pcall wrapping. A network error during `FireServer` would crash the click handler, leaving the player stuck on the death screen with no way to restart.

**Severity:** **HIGH** — Player gets stuck on death screen if network hiccups during the restart click. Not a nil crash, but a reliability issue.

---

## BUG #7 — HIGH: `MinigameResult:FireServer()` without pcall (line 6922)

**Line:** 6922
**Code:**
```lua
MinigameResult:FireServer(won, data)
```

**Context:** Inside the minigame completion callback, right after the unguarded `SubmitChoice:FireServer` (Bug #1). There IS a nil-check on line 6921 (`if MinigameResult then`), but no pcall.

**Why it's risky:** Network errors crash the callback. Combined with Bug #1, any issue in this callback means the player's choice is lost and the game may hang waiting for a response that never comes.

**Severity:** **HIGH** — Minigame results lost, game state desyncs.

---

## BUG #8 — MEDIUM: `stats.completed` concatenation may crash if value is boolean (line 10900)

**Line:** 10900
**Code:**
```lua
deathCause = "Killed during The Purge (Survived " .. stats.completed .. " scenarios)"
```

**Context:** Inside the Purge event's `onComplete` callback. Line 10899 checks `if stats and stats.completed then`, so `stats.completed` is truthy, but it could be `true` (boolean) instead of a number.

**Why it crashes:** In Lua, `"string" .. true` throws `"attempt to concatenate a boolean value"`. If the minigame module returns `{completed = true}` instead of `{completed = 5}`, this crashes.

**Severity:** **MEDIUM** — Only affects the Purge death message. The Purge is a rare event, and the minigame module likely returns a number, but there's no `tostring()` safety net.

---

## BUG #9 — MEDIUM: `val .. "%"` may crash if stat value is boolean (line 9979)

**Line:** 9979
**Code:**
```lua
card.percentLabel.Text = val .. "%"
```

**Context:** Inside the new-life reset path of `SyncState` handler. `val` is computed as:
```lua
local val = state[key] or (state.Stats and state.Stats[key]) or 50
```

**Why it could crash:** If the server sends `state["Happiness"] = true` (boolean) or `state.Stats.Happiness = true`, then `val` is `true`, and `true .. "%"` crashes with `"attempt to concatenate a boolean value"`. The regular `updateFromState()` function at line 9650 uses `math.floor(val)` which would also crash on boolean, but it has a nil-check fallback to 50 on line 9647-9648.

**Severity:** **MEDIUM** — Would only happen if server sends malformed stat data. The similar code at line 9650 has proper fallback; this reset path doesn't have the same `math.floor` protection but does have `or 50`.

---

## BUG #10 — MEDIUM: Race condition in `pendingMinigameEventId` / `pendingMinigameChoiceIndex` (line 6920)

**Lines:** 6907-6925
**Code:**
```lua
pendingMinigameEventId     = EventUI.currentEventId   -- line 6907
pendingMinigameChoiceIndex = choiceIndex               -- line 6908
-- ... async minigame plays ...
minigamesInstance:play(minigameType, function(won, data)
    SubmitChoice:FireServer(pendingMinigameEventId, pendingMinigameChoiceIndex) -- line 6920
    -- ...
    pendingMinigameEventId     = nil  -- line 6924
    pendingMinigameChoiceIndex = nil  -- line 6925
end, choiceMinigameOptions)
```

**Context:** The values are set before the minigame starts, but can be cleared by a new-life reset (line 9897) or by another minigame start overwriting them.

**Why it crashes/desyncs:** If the player dies during a minigame, `SyncState` fires with a new-life state at line 9897 which sets `pendingMinigameEventId = nil`. When the minigame callback fires later, `SubmitChoice:FireServer(nil, nil)` sends garbage to the server — at best the server ignores it, at worst it crashes server-side or desyncs state.

**Severity:** **MEDIUM** — Causes state desync rather than client crash (the `FireServer` call itself won't error from nil arguments, but the server may process garbage data).

---

## Summary

| # | Line(s) | Category | Severity | Description |
|---|---------|----------|----------|-------------|
| 1 | 6920 | Missing nil-check + pcall | **GAME-BREAKING** | `SubmitChoice:FireServer()` in minigame callback — no nil guard |
| 2 | 6929 | Missing nil-check + pcall | **GAME-BREAKING** | `SubmitChoice:FireServer()` in choice handler — no nil guard |
| 3 | 10606 | Missing nil-check + pcall | **GAME-BREAKING** | `RequestAgeUp:FireServer()` — core game loop, no nil guard |
| 4 | 8299, 8509 | Missing nil-check + pcall | **GAME-BREAKING** | `SetLifeInfo:FireServer()` — intro flow, no nil guard |
| 5 | 7590 | Missing pcall | HIGH | `SetEngagementBonus:FireServer()` — has nil guard but no pcall |
| 6 | 5385 | Missing pcall | HIGH | `ResetLife:FireServer()` — has nil guard but no pcall |
| 7 | 6922 | Missing pcall | HIGH | `MinigameResult:FireServer()` — has nil guard but no pcall |
| 8 | 10900 | Concat with potential boolean | MEDIUM | `stats.completed` could be boolean in string concat |
| 9 | 9979 | Concat with potential boolean | MEDIUM | Stat value could be boolean in `val .. "%"` |
| 10 | 6907-6925 | Race condition | MEDIUM | Pending minigame IDs can be nil'd by reset during async play |

### What's Done Well

The codebase shows significant defensive programming in many areas:
- `GamepassCache._s()` safe-string helper wraps most dynamic text
- `InvokeServer` calls are consistently wrapped in pcall
- Forward-declared variables (`showEvent`, `hideEvent`, etc.) are properly checked before use in callbacks
- `state.Flags` is consistently guarded with `state.Flags and state.Flags.xyz` pattern
- `currentState` fields use `or` fallbacks extensively (e.g., `currentState.Health or 50`)
- Screen instances are nil-checked before calling methods
- The `safeRequire` pattern prevents module loading from crashing the script

### Root Cause Pattern

The 4 game-breaking bugs all share the same root cause: **`FireServer` calls on remotes obtained via `getRemote()` without nil-checks**. The `getRemote()` function (line 141) uses `WaitForChild` with a 5-second timeout and returns nil if the remote isn't found. The code correctly handles this for some remotes (e.g., `MinigameResult` at line 6921, `ResetLife` at line 5383) but misses it for the three most critical ones: `SubmitChoice`, `RequestAgeUp`, and `SetLifeInfo`.
