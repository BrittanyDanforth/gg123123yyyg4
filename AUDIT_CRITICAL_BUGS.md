# Critical Bug Audit Report — Screen Modules & Minigames

**Auditor:** AI Code Auditor  
**Date:** 2026-02-23  
**Files Reviewed:** Minigames (7K lines), ActivitiesScreen (11K lines), OccupationScreen (13K lines), StoryPathsScreen (4K lines), RelationshipsScreen (5K lines), MafiaScreen (3K lines), ProgressScreen (2K lines)

---

## BUG #1 — NIL INDEXING: `mobState.rankLevel` accessed without nil guard

**File:** `MafiaScreen`, line 1167  
**Severity:** CRITICAL (instant crash)

```lua
if mobState.rankLevel >= 3 then
```

**Why it crashes:** `buildMobDashboard(mobState)` is called when `mobState.inMob` is truthy, but there is no guarantee `mobState.rankLevel` exists. If the server ever sends a `MobState` with `inMob = true` but without a `rankLevel` field (e.g., during initial join before rank is initialized, or due to data corruption), this line performs `nil >= 3` which throws: `attempt to compare nil < number`.

**Fix:** Change to `if (mobState.rankLevel or 0) >= 3 then`

---

## BUG #2 — NIL INDEXING: `op.risk` accessed without nil guard in operation card

**File:** `MafiaScreen`, line 1343  
**Severity:** HIGH (crash when rendering operations)

```lua
local riskColor = op.risk > 60 and C.Red or (op.risk > 40 and C.Orange or C.Green)
```

**Why it crashes:** Operations are received from server state (`mobState.operations`). If any operation in the list lacks a `risk` field, this performs `nil > 60` which throws `attempt to compare nil < number`. The same `op.risk` is also used in the `string.format` on line 1349 and `op.respect` on line 1352.

**Fix:** Guard with `local risk = op.risk or 0` before the comparison.

---

## BUG #3 — NIL INDEXING: `mobState.familyColor` table indexing crash

**File:** `MafiaScreen`, line 1197  
**Severity:** HIGH (crash when rendering mob status card)

```lua
if mobState.familyColor then
    familyColor = Color3.new(mobState.familyColor[1], mobState.familyColor[2], mobState.familyColor[3])
end
```

**Why it crashes:** `Color3.new()` expects values in 0-1 range. If the server sends `familyColor` as an object/table with non-numeric keys instead of a numeric array (e.g., `{r=255, g=0, b=0}` or `{R=1, G=0, B=0}`), indexing `[1]`, `[2]`, `[3]` returns nil, and `Color3.new(nil, nil, nil)` crashes. Additionally, if values are in 0-255 range instead of 0-1, colors will be wildly wrong (white).

**Fix:** Add type checks: `if mobState.familyColor and type(mobState.familyColor) == "table" and mobState.familyColor[1] then`

---

## BUG #4 — UNDEFINED VARIABLE: `MarketplaceServiceModule` used before declaration

**File:** `MafiaScreen`, line 226  
**Severity:** CRITICAL (crash on gamepass prompt)

```lua
local function promptMafiaGamepassDirect()
    ...
    local success, err = pcall(function()
        MarketplaceServiceModule:PromptGamePassPurchase(localPlayer, MAFIA_GAMEPASS_ID)
    end)
```

`MarketplaceServiceModule` is declared on **line 253**, but `promptMafiaGamepassDirect` is defined on **line 220**. Since `promptMafiaGamepassDirect` is a local function (not a method), it captures variables at definition time. However, in Lua, closures capture the *upvalue* — but `MarketplaceServiceModule` is declared AFTER the function. When `promptMafiaGamepassDirect` is called, `MarketplaceServiceModule` is `nil`.

**Wait — correction:** Actually, Lua closures capture the variable *binding*, not the value. Since `MarketplaceServiceModule` is declared at module scope (line 253), by the time `promptMafiaGamepassDirect` is actually called (not defined), the variable will be initialized. This is safe due to Lua scoping rules. **Downgrade: NOT a bug** — the pcall protects it anyway.

---

## BUG #5 — MISSING PCALL: `InvokeServer` calls without timeout protection

**File:** `MafiaScreen`, lines 1781-1783  
**Severity:** HIGH (potential infinite hang)

```lua
local success, result = pcall(function()
    return JoinMob:InvokeServer(familyId)
end)
```

While wrapped in pcall, `InvokeServer` has no built-in timeout. If the server never responds (server crash, network issue), `InvokeServer` hangs **forever**. This freezes the client UI since the pcall never returns. The same pattern appears in `attemptLeaveFamily` (line 1825), `doOperation` (line 2187), and `show` (line 2487).

**Fix:** Use `task.spawn` with a timeout, or use a coroutine with `task.delay` to cancel after N seconds.

---

## BUG #6 — DEAD CODE / UNREACHABLE BRANCH: `needsGamepass` check after `success` already confirmed

**File:** `MafiaScreen`, line 2217  
**Severity:** MEDIUM (logical error, gamepass prompt never shows for standard operations)

```lua
if success and result then
    if result.success then
        ...
    else
        ...
    end
    ...
elseif success and result and result.needsGamepass then
    promptMafiaGamepassDirect()
```

**Why this is broken:** The `elseif` branch on line 2217 is **unreachable**. The `if success and result then` on line 2191 already matches when `success` is true and `result` is truthy. When `result.needsGamepass` is true, `result.success` would be falsy, so it enters the `else` branch on line 2208 instead. The gamepass prompt for standard operations **never fires**.

**Fix:** Move the `needsGamepass` check inside the `else` branch of the inner `if`.

---

## BUG #7 — NIL INDEXING: `op.name` accessed without guard in `createOperationCard`

**File:** `MafiaScreen`, line 1323  
**Severity:** MEDIUM (crash if server sends malformed operation)

```lua
name.Text = op.name
```

If an operation entry from the server has no `name` field, `op.name` is nil, and assigning nil to `Text` property crashes Roblox (`Unable to assign property Text`).

**Fix:** `name.Text = op.name or "Unknown Operation"`

---

## BUG #8 — MINIGAMES: `play()` callback can fire with wrong state if multiple games start

**File:** `Minigames`, line 4592  
**Severity:** HIGH (state corruption, wrong callback receives results)

```lua
function Minigames:play(gameType, callback, options)
    ...
    self.callback = callback
```

The module stores only ONE callback at `self.callback`. If `play()` is called twice rapidly (e.g., user taps two buttons fast, or mafia + activity both trigger minigames), the second call overwrites `self.callback`, and when the first game ends, it calls the **wrong callback** (the second one). The first callback is lost entirely.

**Fix:** Either prevent concurrent games (add a guard `if self.activeGame then return end` at the top of `play()`), or use a per-game callback storage keyed by game type.

Note: There IS a check `self.activeGame` in some end-functions, but `play()` itself does NOT check if a game is already active before overwriting state.

---

## BUG #9 — MINIGAMES: Purge auto-thread `while true` loop never cleaned up

**File:** `Minigames`, line 4785  
**Severity:** MEDIUM (resource leak, potential ghost game trigger)

```lua
self._purgeAutoThread = task.spawn(function()
    while true do
        task.wait(interval)
        ...
    end
end)
```

This `while true` loop runs forever. If the Minigames object is discarded/garbage collected (e.g., screen is destroyed and recreated), the thread keeps running because `task.spawn` creates an independent coroutine. There is no cancellation mechanism — `self._purgeAutoThread` stores the thread but nothing calls `task.cancel()` on it when the module is cleaned up.

**Fix:** Add a `self._destroyed` flag and check it in the loop, or cancel the thread in a `:destroy()` method.

---

## BUG #10 — MINIGAMES: Combat `combatCalculateAttack` can access nil `location.koChance`

**File:** `Minigames`, line 5576  
**Severity:** MEDIUM (crash during combat round processing)

```lua
local koChance = location.koChance + (attack.koBonus or 0)
```

While `location` is nil-guarded at the top of the function (line 5516), if a valid `location` table lacks `koChance`, this becomes `nil + number` which crashes. The `location.damage` and `location.accuracy` fields are guarded with `or` defaults (lines 5521-5524), but `koChance` is not.

**Fix:** `local koChance = (location.koChance or 5) + (attack.koBonus or 0)`

---

## BUG #11 — PROGRESSSCREEN: `refreshPastLives` crashes if `self.noLivesLabel` is nil

**File:** `ProgressScreen`, line 1347  
**Severity:** LOW (crash only when past lives tab is accessed after tab was removed)

```lua
self.noLivesLabel.Visible = #pastLives == 0
```

The past lives tab was removed per user request (line 350 comment), but `buildPastLivesTab()` still exists and `refreshPastLives()` still references `self.noLivesLabel` and `self.pastLivesScroll`. If `refreshPastLives` is called (it is not currently called from `switchTab` since the tab was removed), it would crash. The dead code remains as a landmine.

**Fix:** Remove the dead `buildPastLivesTab()` and `refreshPastLives()` methods entirely, or guard with `if not self.noLivesLabel then return end`.

---

## BUG #12 — ACTIVITIESSCREEN: `updateState` accesses `self.playerState.Flags` on stale reference

**File:** `ActivitiesScreen`, line 804  
**Severity:** LOW (race condition, could trigger false "continue as child" detection)

```lua
local oldFlags = self.playerState and self.playerState.Flags or {}
local newFlags = newState.Flags or {}
```

Then later on line 839:
```lua
self.playerState = newState  -- State is replaced HERE
```

But `oldFlags` was read from `self.playerState` (the OLD state) on line 804, which is correct. However, the code on line 821 reads `wasName` from `self.playerState` BEFORE `self.playerState = newState` executes. This is fine. **On second review this is actually correct order.** Not a bug.

---

## BUG #13 — ACTIVITIESSCREEN: `getActivityEffectiveness` and `getCrimeRiskModifier` can return `nan`

**File:** `ActivitiesScreen`, line 1026  
**Severity:** LOW (visual glitch, not crash)

```lua
smartsBonus = 0.8 + (smarts / 100) * 0.5
```

If `smarts` is somehow non-numeric (e.g., a string from malformed state), this produces `nan`. The `getSmarts()` helper defaults to `50` if nil, but doesn't validate type. Won't crash but could propagate `nan` through multiplications.

---

## BUG #14 — MAFIASCREEN: `buildMobDashboard` doesn't guard `mobState.operations` entries

**File:** `MafiaScreen`, line 1147  
**Severity:** MEDIUM (crash if any operation entry is malformed)

```lua
for i, op in ipairs(mobState.operations) do
    self:createOperationCard(op, 3 + i)
end
```

Inside `createOperationCard`, multiple fields are accessed without nil guards: `op.name` (line 1323), `op.risk` (line 1343), `op.id` (line 1300). If the server sends a partially-formed operation (missing name, risk, or id), the function crashes.

**Fix:** Add a validation check at the top of `createOperationCard`: `if not op or not op.id or not op.name then return end`

---

## BUG #15 — MAFIASCREEN: `showResult` finds `okBtn` by name traversal, fragile reference

**File:** `MafiaScreen`, line 2237  
**Severity:** LOW (potential nil, but has fallback)

```lua
local okBtn = self.resultCard:FindFirstChild("OKBtn")
```

The OK button is inside a nested `btnContainer` frame, not a direct child of `resultCard`. `FindFirstChild` does NOT search recursively by default. This means `okBtn` will be `nil`, and the `if okBtn then` guard prevents a crash, but the button text/color never updates for the retry prompt.

**Fix:** Use `self.resultCard:FindFirstChild("OKBtn", true)` (recursive search) or use the stored reference `self.resultOkBtn` which is set on line 965.

---

## BUG #16 — OCCUPATIONSCREEN: `self.playerState.Fame` accessed without nil guard

**File:** `OccupationScreen`, line 7897  
**Severity:** MEDIUM (crash when rendering fame stats)

```lua
createStatDisplay("⭐", "Fame", self.playerState.Fame or 0, 1)
```

If `self.playerState` is nil (can happen during initialization or after state reset), `self.playerState.Fame` throws `attempt to index nil`. The `or 0` only guards against `Fame` being nil, not `playerState`.

**Fix:** `createStatDisplay("⭐", "Fame", (self.playerState and self.playerState.Fame) or 0, 1)`

---

## Summary by Severity

| Severity | Count | Bug IDs |
|----------|-------|---------|
| CRITICAL | 1 | #1 |
| HIGH | 4 | #2, #5, #6, #8 |
| MEDIUM | 5 | #7, #9, #10, #14, #16 |
| LOW | 3 | #11, #13, #15 |

### Top 3 Most Urgent Fixes

1. **BUG #1** — `mobState.rankLevel` nil crash in MafiaScreen. Any player who joins the mob with malformed state data will see an instant crash every time they open the mafia dashboard. One-line fix.

2. **BUG #8** — Minigames callback overwrite. If two minigames trigger simultaneously (e.g., mafia combat op + activity), callbacks get crossed, potentially crediting the wrong operation or losing results entirely. Add `if self.activeGame then return end` guard.

3. **BUG #6** — Unreachable `needsGamepass` branch in `doOperation`. Players doing standard mafia operations who don't have the gamepass will NEVER see the purchase prompt — the code path is dead. Revenue impact.
