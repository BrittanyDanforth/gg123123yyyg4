# Screen Modules & Minigames - Critical Bug Audit Report

Audited files:
- `OccupationScreen` (13K lines)
- `ActivitiesScreen` (11K lines)
- `Minigames` (7K lines)
- `RelationshipsScreen` (5K lines)
- `StoryPathsScreen` (4K lines)
- `ProgressScreen` (2K lines)

---

## BUG #1 — Minigames `cancel()` missing beam_clash and court overlay cleanup

**File:** `Minigames`, line 4674  
**Severity:** CRITICAL (permanently stuck screen)

```lua
function Minigames:cancel()
    self.activeGame = nil

    if self.debateOverlay then self.debateOverlay.Visible = false end
    if self.heistOverlay then self.heistOverlay.Visible = false end
    if self.getawayOverlay then self.getawayOverlay.Visible = false end
    if self.qteOverlay then self.qteOverlay.Visible = false end
    if self.prisonOverlay then self.prisonOverlay.Visible = false end
    if self.mashOverlay then self.mashOverlay.Visible = false end
    if self.hackOverlay then self.hackOverlay.Visible = false end
    -- ...purge and combat overlays handled further down...

    -- MISSING: self.beamOverlay is NEVER hidden!
    -- MISSING: self.courtOverlay is NEVER hidden!
    -- MISSING: self._beamThread is NEVER cancelled!
    -- MISSING: self._beamTapConn is NEVER disconnected!
    -- MISSING: self._courtConnections are NEVER disconnected!
```

**Why it crashes:** If `cancel()` is called while a beam_clash or court minigame is active (e.g., the player opens a new screen, the game transitions, or a server event interrupts), the overlay remains visible at ZIndex 200, covering the entire screen. The player cannot interact with anything behind it. The only fix is to rejoin the server.

**Fix:** Add these lines to `cancel()`:
```lua
if self.beamOverlay then self.beamOverlay.Visible = false end
if self._beamThread then pcall(function() task.cancel(self._beamThread) end) end
self._beamThread = nil
disconnect(self._beamTapConn)
self._beamTapConn = nil

if self.courtOverlay then self.courtOverlay.Visible = false end
for _, conn in pairs(self._courtConnections or {}) do
    if typeof(conn) == "RBXScriptConnection" then conn:Disconnect() end
end
self._courtConnections = {}
```

---

## BUG #2 — Minigames `endBeamClash` does not nil out callback after calling it

**File:** `Minigames`, line 3152-3159  
**Severity:** CRITICAL (callback corruption / wrong game result)

```lua
function Minigames:endBeamClash(won)
    -- ...animation code...
    task.delay(1.8, function()
        self.beamOverlay.Visible = false
        self.activeGame = nil
        if self.callback then
            self.callback(won, { score = won and 100 or 0 })
        end
        -- BUG: self.callback is NEVER set to nil here!
    end)
end
```

**Every other minigame type** nils the callback after calling it:
- `endDebate` (line 1570): `self.callback = nil`
- `endHeist` (line 2101): `self.callback = nil`
- `endGetaway` (line 2398): `self.callback = nil`
- `endQTE` (line 2593): `self.callback = nil`
- `endPrisonEscape` (line 2850): `self.callback = nil`
- `endMash` (line 3413): `self.callback = nil`
- `endHacking` (line 3930): `self.callback = nil`
- `combatEnd` (line 6099): `self.callback = nil`
- `courtEnd` (line 7144): `self.callback = nil`

**Why it crashes:** The 1.8-second `task.delay` creates a race condition window. If any code calls `play()` with a new minigame during that 1.8s window:
1. The new `play()` sets `self.callback = newCallback`
2. The old `task.delay` fires after 1.8s and calls `self.callback` (which is now `newCallback`) with the OLD beam clash result
3. The new game finishes later but its callback was already consumed — the actual caller never gets their result

This corrupts activity/crime result processing. The player may see the wrong outcome for their action.

**Fix:** Add `self.callback = nil` after the callback call inside `endBeamClash`'s task.delay.

---

## BUG #3 — Minigames `play()` has no re-entrancy guard

**File:** `Minigames`, line 4592  
**Severity:** HIGH (callback corruption, stuck overlays)

```lua
function Minigames:play(gameType, callback, options)
    options = options or {}
    -- NO CHECK: if self.activeGame ~= nil then ... end
    -- Immediately starts new game, clobbering old state
```

**Why it crashes:** If a second minigame is triggered while one is already active (e.g., server fires `MinigameStart` while the client is already in a minigame from a choice action, or the Purge auto-trigger fires during an active game), the new `play()` call:
1. Overwrites `self.callback` — the old game's callback is lost forever
2. Sets `self.activeGame` to the new type — the old game's threads that check `self.activeGame` silently stop, but the old overlay stays visible
3. Two overlays are now visible simultaneously at ZIndex 200

The old game's caller never gets a callback, which can leave activity/crime processing in a hung state waiting for a response that never comes.

**Fix:** Add a guard at the top of `play()`:
```lua
if self.activeGame ~= nil then
    warn("[Minigames] Already in game:", self.activeGame, "- cancelling before starting:", gameType)
    self:cancel()
end
```

---

## BUG #4 — ActivitiesScreen `updateState` overwrites playerState BEFORE reading "old" flags

**File:** `ActivitiesScreen`, lines 782-814  
**Severity:** HIGH (continue-as-child UI reset never triggers)

```lua
function ActivitiesScreen:updateState(newState)
    -- ...
    if newState then
        self.playerState = newState              -- LINE 782: Old state is GONE

        -- ... healUIState runs ...

        local isContinuedAsChild = false
        local oldFlags = self.playerState and self.playerState.Flags or {}  -- LINE 804: reads NEW state
        local newFlags = newState.Flags or {}                              -- LINE 805: also NEW state

        local newHasContinueFlag = newFlags.continued_as_child == true or ...
        local oldHadContinueFlag = oldFlags.continued_as_child == true or ...

        if newHasContinueFlag and not oldHadContinueFlag then  -- ALWAYS FALSE: old == new
            isContinuedAsChild = true
        end
```

**Why it crashes:** `self.playerState` is replaced with `newState` at line 782 **before** the code reads "old" flags at line 804. Since `self.playerState` IS `newState` at that point, `oldFlags` and `newFlags` contain identical data. The condition `newHasContinueFlag and not oldHadContinueFlag` is always `false`.

**Effect:** When a player uses "Continue as Child", the ActivitiesScreen never detects it. The UI doesn't reset — stale activities, crime tabs, mob operations, and prison state from the previous life remain visible. The player sees their dead parent's crime career in their new child's activity screen.

The same-name detection at line 821-825 is also broken for the same reason (`wasName` reads from the already-overwritten `self.playerState`).

**Fix:** Save old state before overwriting:
```lua
local oldState = self.playerState
if newState then
    self.playerState = newState
    -- ...
    local oldFlags = oldState and oldState.Flags or {}
```

---

## BUG #5 — OccupationScreen `updateState` has the same old-state-overwrite bug

**File:** `OccupationScreen`, lines 4517-4555  
**Severity:** HIGH (continue-as-child detection broken)

```lua
function OccupationScreen:updateState(newState)
    if newState then
        self.playerState = deepCopy(newState)    -- LINE 4517: Old state overwritten

        -- ... healUIState runs ...

        local oldFlags = self.playerState and self.playerState.Flags or {}  -- LINE 4544: reads NEW (copied)
        local newFlags = newState.Flags or {}                              -- LINE 4545: also NEW
```

Same bug as BUG #4. `deepCopy(newState)` creates a copy of `newState`, but it's still the NEW data. Both `oldFlags` and `newFlags` have the same content, so continue-as-child detection never fires.

**Effect:** When continuing as a child, the OccupationScreen doesn't reset. The old job, career info, and education data from the previous life persists in the UI. The player may see "You work as a Doctor" when they're actually a newborn child.

**Fix:** Same as BUG #4 — save old state before overwriting.

---

## BUG #6 — OccupationScreen: nil comparison crash in `createExpandedJobCard`

**File:** `OccupationScreen`, line 10076  
**Severity:** HIGH (crash on specific job cards)

```lua
if not job.difficulty then
    -- Fallback estimation based on requirements
    if job.salary >= 100000 then difficulty = math.min(10, math.floor(job.salary / 50000)) end
```

**Why it crashes:** If `job.salary` is `nil`, the comparison `nil >= 100000` throws: **"attempt to compare nil with number"**. This crashes the entire `populateJobs` render pass, leaving the jobs tab empty or partially rendered.

While catalog jobs go through `normalizeJob()` (which sets salary to 0), this function can receive jobs constructed from server data in edge cases (e.g., jobs created by mods, jobs from career paths not in the client catalog, or corrupted state). Server-sourced job objects may not always include a `salary` field.

**Fix:**
```lua
if (job.salary or 0) >= 100000 then difficulty = math.min(10, math.floor((job.salary or 0) / 50000)) end
```

---

## BUG #7 — OccupationScreen: `UI.formatMoney(job.salary)` without nil guard

**File:** `OccupationScreen`, lines 7675 and 10043  
**Severity:** MEDIUM (crash if UI.formatMoney doesn't handle nil)

```lua
-- Line 7675 (createCurrentJobCard):
salaryLabel.Text = "💵 " .. UI.formatMoney(job.salary) .. (IS_TINY_PHONE and "" or "/yr")

-- Line 10043 (createExpandedJobCard):
salaryLabel.Text = "💵 " .. UI.formatMoney(job.salary)
```

Other places in the same file correctly guard with `or 0`:
```lua
-- Line 8238:
self.jobInfoSalary.Text = "💵 " .. UI.formatMoney(job.salary or 0) .. "/year"
-- Line 9675:
salaryLabel.Text = UI.formatMoney(job.salary or 0)
```

**Why it crashes:** If `job.salary` is nil and the shared `UI.formatMoney` function doesn't internally handle nil input, this passes nil to `formatMoney`, which will throw when it tries to do arithmetic on nil. The inconsistency (some places guard, some don't) suggests the authors were aware of the risk but missed these two spots.

**Fix:** Add `or 0` to both calls: `UI.formatMoney(job.salary or 0)`

---

## BUG #8 — Minigames Purge auto-thread: `while true do` with no lifecycle guard

**File:** `Minigames`, line 4784  
**Severity:** MEDIUM (zombie thread, potential errors on destroyed objects)

```lua
self._purgeAutoThread = task.spawn(function()
    while true do
        task.wait(interval)
        if self.activeGame == nil then
            local roll = math.random()
            if roll <= chance then
                self:startPurge(onComplete, {
                    totalScenarios = totalScenarios,
                    introCps = introCps,
                })
            end
        end
    end
end)
```

**Why it crashes:** This thread runs forever with no exit condition beyond `task.cancel`. If:
1. The ScreenGui is destroyed (player dies, resets, or the screen is rebuilt)
2. The Minigames object is replaced with a new instance
3. `cancel()` is called but `enableRareAutoPurge` is called again

...the old thread continues running, potentially accessing destroyed GUI elements. While `cancel()` does handle this specific thread, there's no guarantee `cancel()` is always called on lifecycle transitions. The thread also has no guard against `self.screenGui` being destroyed.

**Fix:** Add a break condition:
```lua
while true do
    task.wait(interval)
    if not self.screenGui or not self.screenGui.Parent then break end
    -- ...
end
```

---

## BUG #9 — Minigames `endMash`: delayed callback fires even after cancel

**File:** `Minigames`, lines 3411-3426  
**Severity:** MEDIUM (ghost callback, UI overlay on wrong screen)

```lua
function Minigames:endMash(success)
    self.activeGame = nil
    -- ...
    local storedCallback = self.callback
    self.callback = nil

    task.delay(1.5, function()
        self.mashOverlay.Visible = false
        -- ... animation ...
        if storedCallback then
            storedCallback(success, resultData)
        end
    end)
end
```

**Why it crashes:** The callback is captured in a local closure and fires 1.5 seconds later regardless of what happens in between. If `cancel()` is called during that 1.5s window (e.g., the player opens a different screen), the stored callback still fires. This callback typically calls back into `ActivitiesScreen:showActivityResult()`, which creates UI elements on a screen that may no longer be visible or may have been rebuilt.

More critically, if a NEW minigame is started and completed during the 1.5s window, the old mash callback fires afterward, showing a duplicate/stale result overlay on top of the current game.

**Fix:** Add a generation counter or cancelled flag:
```lua
local gen = self._callbackGen or 0
self._callbackGen = gen + 1
task.delay(1.5, function()
    if self._callbackGen ~= gen + 1 then return end  -- cancelled or new game started
    -- ...fire callback...
end)
```

---

## Summary Table

| # | File | Line | Bug | Severity |
|---|------|------|-----|----------|
| 1 | Minigames | 4674 | `cancel()` doesn't hide beamOverlay or courtOverlay — screen permanently stuck | CRITICAL |
| 2 | Minigames | 3152 | `endBeamClash` doesn't nil callback — next game's callback gets stolen | CRITICAL |
| 3 | Minigames | 4592 | `play()` has no re-entrancy guard — concurrent games corrupt state | HIGH |
| 4 | ActivitiesScreen | 782 | Old state overwritten before reading old flags — continue-as-child never detected | HIGH |
| 5 | OccupationScreen | 4517 | Same old-state-overwrite bug — continue-as-child never detected | HIGH |
| 6 | OccupationScreen | 10076 | `job.salary >= 100000` crashes when salary is nil | HIGH |
| 7 | OccupationScreen | 7675, 10043 | `UI.formatMoney(job.salary)` without `or 0` — crashes if formatMoney doesn't handle nil | MEDIUM |
| 8 | Minigames | 4784 | Purge auto-thread `while true do` with no lifecycle guard | MEDIUM |
| 9 | Minigames | 3411 | Mash callback fires from closure after cancel/new game | MEDIUM |

---

## Notes on What Was NOT Found

The following patterns were searched for but did NOT yield crash bugs in these specific files:

- **InvokeServer without pcall:** All `InvokeServer` calls across all 6 files are wrapped in pcall. This is solid.
- **Arithmetic on boolean true:** No instances of `(something or true) + N` pattern found in these files.
- **Deep nil indexing on state.Relationships.partner.name:** RelationshipsScreen safely iterates relationships with `for id, rel in pairs(rels)` and uses `rel.name or "Unknown"`. No deep chain access without guards.
- **Infinite loops without break:** All `while condition do` loops in the screen files have proper exit conditions (checking `self.activeGame`, bounded counters, etc.). The only true `while true do` is the Purge auto-thread (BUG #8).
- **ProgressScreen:** Clean implementation with proper nil guards on all state access. Award checks all use `state and state.Flags and state.Flags.xyz` pattern.
- **StoryPathsScreen:** All remote calls properly pcall'd. State access properly guarded. No crash bugs found.
