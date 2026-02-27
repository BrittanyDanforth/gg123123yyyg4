# LifeBackend.lua — Confirmed Bug Audit Report

**Scope:** Remote handler system, game loop (`safeHandler`, `OnServerInvoke`/`OnServerEvent` handlers, `handleAgeUp`, `resolvePendingEvent`), input validation, nil safety.

---

## CRITICAL Bugs

### 1. `handleAgeUp` — Variable `age` used before definition (CRASH / SOFTLOCK)

**Lines:** 22957, 22959, 22962 (defined at 23145)

In `handleAgeUp` (line 22733), the local variable `age` is declared at **line 23145** (`local age = state.Age or 0`), but is referenced **~190 lines earlier** inside the trial-processing block:

```lua
-- Line 22957
local arrestAge = pendingDeal.arrestAge or (age - 1)   -- age is nil here

-- Line 22959
if state.Flags.court_date_scheduled and age >= (state.Flags.court_date_age or age) then

-- Line 22962
elseif (age - arrestAge) >= 2 then
```

`age` is `nil` at this point. Lua arithmetic on `nil` (`nil - 1`, `nil >= number`) throws a runtime error: *"attempt to perform arithmetic on a nil value"*.

**Impact:** Any player who is in jail (`state.InJail`), awaiting trial (`state.Flags.awaiting_trial`), not on bail, AND has a pending plea deal (`state.Flags._pending_plea_deal`) will crash on every age-up. The pcall wrapper (line 14583) catches the error but the entire age-up is aborted — jail sentences are never decremented, life events never fire. **The player is permanently softlocked.**

**Fix:** Move `local age = state.Age or 0` to immediately after the age increment (after line 22809), or replace `age` with `(state.Age or 0)` in the trial block.

---

### 2. Client can fake crime minigame results — guaranteed crime success

**Lines:** 14671–14672, 28837–28856

The `CommitCrime.OnServerInvoke` handler passes the client-sent `minigameBonus` directly to `handleCrime`:

```lua
-- Line 14671
self.remotes.CommitCrime.OnServerInvoke = safeHandler(function(self, player, crimeId, minigameBonus)
    return self:handleCrime(player, crimeId, minigameBonus)
end)
```

Inside `handleCrime` (line 28837):

```lua
if minigameBonus == true then
    minigameWon = true
```

And then (line 28855):

```lua
if minigameWon then
    -- GUARANTEED success, NO risk of arrest!
```

**Impact:** A malicious client can send `minigameBonus = true` for every crime invocation, guaranteeing success with zero arrest risk. This completely bypasses the risk/arrest system. The same vulnerability exists at **lines 27965–27974** for mob-activity crimes.

**Fix:** The server must track which player has an active minigame in progress (e.g. via `self.pendingMinigameEvents`) and only accept a minigame result through the dedicated `MinigameResult` remote event — never as a direct parameter on the crime invocation.

---

### 3. Client can fake `MinigameResult` event outcomes

**Lines:** 14638–14641, 39626–39654

`MinigameResult` is a `RemoteEvent` that accepts client-sent `won` (boolean) and `payload`:

```lua
self.remotes.MinigameResult.OnServerEvent:Connect(function(player, won, payload)
    self:handleMinigameResult(player, won, payload)
end)
```

The handler trusts `won` entirely:

```lua
local minigameResult = {
    success = won,
    won = won,
    payload = payload or {},
}
```

**Impact:** A malicious client can fire `MinigameResult:FireServer(true, {})` at any time to win any pending minigame (event-based combat, heist, etc.) without actually playing it.

**Fix:** Minigame validation should happen server-side. At minimum, add a nonce/token system: when the server sends a minigame to the client, generate a unique token and store it. Only accept results bearing a valid, unspent token.

---

### 4. Client can fake mob operation minigame results

**Lines:** 14972, 39925–39948

`DoMobOperation.OnServerInvoke` accepts a `modifiers` table from the client:

```lua
self.remotes.DoMobOperation.OnServerInvoke = safeHandler(function(self, player, operationId, modifiers)
```

The handler directly reads `modifiers.combatWon`, `modifiers.heistSuccess`, `modifiers.intimidationWon` to force the operation outcome:

```lua
if modifiers.combatCompleted then
    forcedSuccess = modifiers.combatWon  -- Client controls this!
```

**Impact:** A malicious client can send `{ combatCompleted = true, combatWon = true }` to guarantee success on any mob operation.

**Fix:** Same as #2/#3 — never accept success/failure outcomes as client parameters. Route all minigame results through a single validated channel.

---

## MODERATE Bugs

### 5. Client can inflate activity stat gains by 50%

**Lines:** 14668, 27539–27542

The `DoActivity.OnServerInvoke` handler passes the client-sent `bonus` parameter through to `handleActivity`:

```lua
self.remotes.DoActivity.OnServerInvoke = safeHandler(function(self, player, activityId, bonus)
    return self:handleActivity(player, activityId, bonus)
end)
```

Inside `handleActivity` (line 27539):

```lua
if bonus and not choiceId then
    for stat, delta in pairs(deltas) do
        deltas[stat] = delta + math.ceil(delta * 0.5)  -- +50% to all stats
    end
end
```

**Impact:** A malicious client can always send `bonus = true` to get 50% more stat gains from every activity (gym, meditate, etc.), bypassing diminishing returns and activity limits.

**Fix:** Remove the `bonus` parameter or validate it server-side (e.g., check if player actually has a bonus-granting item/buff).

---

### 6. Client can fake interview scores for guaranteed job hiring

**Lines:** 14681–14690, 31320–31329

The `ApplyForJob.OnServerInvoke` handler accepts `clientInterviewScore` from the client:

```lua
self.remotes.ApplyForJob.OnServerInvoke = safeHandler(function(self, player, jobId, interviewScoreOrOptions)
    local interviewScore = nil
    if type(interviewScoreOrOptions) == "number" then
        interviewScore = interviewScoreOrOptions
    end
    return self:handleJobApplication(player, jobId, interviewScore, options)
end)
```

Inside `handleJobApplication` (line 31328):

```lua
if clientInterviewScore >= 50 then
    -- PASSED INTERVIEW = HIRED! No additional roll needed
```

**Impact:** A malicious client can send any number ≥50 as the interview score to get hired for any job (NBA, CEO, etc.) regardless of qualifications.

**Fix:** The interview score must be generated or validated server-side. If the interview happens client-side, the server should independently evaluate acceptance using its own RNG and the player's stats.

---

### 7. Client can fake engagement bonus for +25% income

**Lines:** 14603–14627

`SetEngagementBonus.OnServerEvent` trusts the client's `bonusType` without verification:

```lua
self.remotes.SetEngagementBonus.OnServerEvent:Connect(function(player, bonusType)
    ...
    if bonusType == "both" then
        state.Flags.joined_group = true
        state.Flags.liked_game = true
        state.Flags.engagement_bonus = true
    end
end)
```

No server-side call to `player:IsInGroup()` or any like-verification API.

**Impact:** A client can fire `SetEngagementBonus:FireServer("both")` to activate the +25% income bonus without joining the group or liking the game.

**Fix:** Verify group membership server-side via `player:IsInGroup(groupId)` before granting the bonus. (Note: Roblox has no server API to check "likes," so that specific check is impossible — but group membership is verifiable.)

---

## MINOR Bugs

### 8. Memory leak — rate-limit tables not cleaned on player removal

**Lines:** 16978–16993 (cleanup handler), 26848, 37154, 39885

The `PlayerRemoving` cleanup handler (line 16978) cleans up `_crimeRateLimits` but does **not** clean up:

- `self._activityRateLimits[player.UserId]` (created at line 26848)
- `self._interactionRateLimits[player.UserId]` (created at line 37154)
- `self._mobOpRateLimits[player.UserId]` (created at line 39885)

**Impact:** Each player who performs activities, interactions, or mob operations leaves behind rate-limit tables that persist for the server's lifetime. On long-running servers with thousands of player joins, this is a slow memory leak.

**Fix:** Add cleanup lines to the `PlayerRemoving` handler:

```lua
if self._activityRateLimits then self._activityRateLimits[player.UserId] = nil end
if self._interactionRateLimits then self._interactionRateLimits[player.UserId] = nil end
if self._mobOpRateLimits then self._mobOpRateLimits[player.UserId] = nil end
```

---

### 9. `GiveUp` handler uses direct table access instead of `getState()`

**Line:** 14794

```lua
local state = self.playerStates[player]  -- Direct table access
```

All other handlers use `self:getState(player)`, which may include nil-safety, logging, or lazy-initialization logic.

**Impact:** If `getState()` has any special handling (e.g., creating default state for new players), the GiveUp handler bypasses it. If `playerStates` is keyed by `player.UserId` rather than the player instance, this lookup would always return `nil`, silently making GiveUp a no-op.

**Fix:** Use `self:getState(player)` for consistency.

---

## Non-Issues (Verified Clean)

| Check | Result |
|-------|--------|
| `safeHandler` captures correct `self` | ✅ Correctly closes over the `LifeBackend` instance from `setupRemotes()` scope |
| `player.Character` used without nil checks | ✅ No uses of `player.Character` found in the file |
| `player:FindFirstChild` without nil checks | ✅ Only 3 uses, all with proper fallback (`or`, `assert`, nil-create pattern) |
| `OnServerEvent` vs `OnServerInvoke` mismatch | ✅ Fire-and-forget operations use `Event`, request-response use `Invoke` — appropriate throughout |
| `resolvePendingEvent` race conditions | ✅ Has `clearAwaitingOnError()` on all early returns, `_unavailableChoices` tracking, and gamepass re-check logic |
| `resolvePendingEvent` choice validation | ✅ Validates `choiceIndex` against `choices` table; invalid indices return early with cleanup |
| `GodModeEdit` input validation | ✅ Requires gamepass ownership check, clamps stats to 0–100, validates types |
| `handleTimeMachine` input validation | ✅ Validates `yearsBack` type, checks gamepass/free rewind availability |
| `handleContinueAsKid` race condition | ✅ Has mutex flag (`_continuing_as_child`) to prevent concurrent requests |
| Division by zero in `handleAgeUp` | ✅ No division operations found in the function |
| Infinite loops in `handleAgeUp` | ✅ No unbounded loops; all `for` loops iterate over finite tables |
| Off-by-one in jail sentence | ✅ `JailYearsLeft - 1` with `<= 0` check at line 23496–23498 is correct |

---

## Summary

| Severity | Count | Key Theme |
|----------|-------|-----------|
| **CRITICAL** | 4 | Undefined variable crash/softlock; client-forged minigame results bypass all risk systems |
| **MODERATE** | 3 | Client can inflate stats, fake interviews, fake engagement bonuses |
| **MINOR** | 2 | Memory leak in rate-limit tables; inconsistent state access pattern |

The most impactful bug is **#1** (undefined `age` variable) because it causes a silent, permanent softlock for players in a specific jail state — and unlike the input-trust bugs, no exploit client is needed to trigger it.

The input-trust bugs (**#2–#6**) share a common root cause: the server treats client-sent parameters as authoritative for outcomes that should be server-determined. A unified fix would be to route all minigame/interview results through a server-tracked session system rather than accepting outcomes as remote call arguments.
