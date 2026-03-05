# Audit: feedText Construction in the Age-Up Flow

## 1. Age-Up Function: Location and Name

**Function:** `LifeBackend:handleAgeUp(player)`  
**File:** `/workspace/LifeBackend.lua`  
**Lines:** 23093–24716  

This is the single entry point for advancing a player's age by one year. It is invoked when the client fires the `RequestAgeUp` remote.

---

## 2. How feedText Is Constructed — Step by Step

### Phase A: Age Advancement & Yearly Tick (lines 23093–24087)

1. Age incremented: `state.Age = (state.Age or 0) + 1` (line 23167)
2. Temporary flags cleared (`just_quit`, `just_fired`, `just_promoted`, `just_hired`, etc.) — lines 23178–23184
3. Criminal heat decayed, parole/bail/trial systems ticked
4. Systems ticked: `advanceRelationships`, `tickCareer`, `collectPropertyIncome`, `applyLivingExpenses`, etc. (lines 23499–23524)
5. Several of these systems call `appendFeed(state, message)` to populate `state.PendingFeed`
6. Mob events, royal events, celebrity events, aging effects all use `appendFeed` to add messages
7. Natural death checked — if dead, feedText is built as `"💀 Age X: reason"` and `completeAgeCycle` is called immediately (lines 23792–23799)
8. Health/Happiness/Smarts drift applied (lines 24066–24086)

### Phase B: feedText Construction (lines 24088–24131) — THE KEY SECTION

```lua
local feedText
local yearLogText = ""

-- Step 1: Build yearLogText from YearLog entries (salary, expenses, income)
if state.YearLog and #state.YearLog > 0 then
    -- concatenate up to 3 YearLog entry texts
    yearLogText = table.concat(finalParts, ". ") .. "."
    state.YearLog = {}  -- clear after processing
end

-- Step 2: Combine PendingFeed + yearLogText
if state.PendingFeed and state.PendingFeed ~= "" then
    -- PendingFeed exists (from appendFeed calls in yearly tick systems)
    feedText = "Age X: <PendingFeed> <yearLogText>"
elseif yearLogText ~= "" then
    -- Only YearLog (normal year with just income/expenses)
    feedText = "📅 Age X: <yearLogText>"
else
    -- Nothing specific — generate generic age-based summary
    feedText = self:generateYearSummary(state)
end
state.PendingFeed = nil
```

**`generateYearSummary`** (lines 22736–23091) is the fallback. It checks:
1. `state.YearLog` entries (dead code — YearLog was already cleared at line 24113)
2. Situational flags: `parents_divorced`, `just_married`, `just_had_baby` (partly dead code — `just_promoted` was cleared at line 23181 before this runs)
3. Age-based generic lines — toddler, child, teen, young adult, adult, midlife, senior pools
4. Relationship status, job status, children, money, health, happiness, prison
5. Final fallback: `"Another year passes."` (line 23087)

**`generateYearSummary` ALWAYS returns a non-nil, non-empty string.** Therefore, `feedText` is **never nil** after Phase B.

### Phase C: Event Selection (lines 24291–24691)

A `queue` table is built with up to 1 event:
1. High school graduation injection (ages 18–19)
2. Life stage transition events
3. Prison events (if in jail)
4. `LifeEvents.buildYearQueue(state, { maxEvents = 1 })` — the main event selection engine
5. Career events via `buildCareerEvent`
6. Retry with `forceEvent = true` if last year was also quiet

### Phase D: Delivery — Two Paths Diverge

#### Path 1: NO events selected (`#queue == 0`, line 24693)
```lua
state.awaitingDecision = false
self:completeAgeCycle(player, state, feedText)
```
`completeAgeCycle` (line 25996) → `pushState(player, feedText, resultData)` (line 26340)  
→ Client receives `SyncState(state, feedText, resultData)`  
→ Client's SyncState handler adds feedText to feed at line 10439

**Result: feedText is delivered via SyncState. Debug log shows the actual text.**

#### Path 2: Events selected (`#queue > 0`, line 24699)
```lua
self.pendingEvents[player.UserId] = {
    queue = queue,
    cursor = 1,
    feedText = feedText,      -- stored for later
    timestamp = os.clock(),
}
state.awaitingDecision = true
self:presentEvent(player, queue[1], feedText)
```

Inside `presentEvent` (line 22341):
```lua
-- Line 22540: Send state update BEFORE showing the event
-- NOTE: Pass nil for feedText to avoid duplicate feed entry
self:pushState(player, nil)                                    -- ← nil feedText!

-- Line 22544: Then send the event WITH feedText
self.remotes.PresentEvent:FireClient(player, eventPayload, feedText)
```

**This is the critical split:** The server sends TWO messages:
1. `SyncState(state, nil, nil)` — state update with **nil** feedText
2. `PresentEvent(eventPayload, feedText)` — event popup with **actual** feedText

**Result: feedText is delivered via PresentEvent, NOT via SyncState. The SyncState debug log shows "none".**

---

## 3. Why ~50% of Ages Show "Feed Text: none" in Logs

### Root Cause: The Debug Log Captures the Wrong Message

The client's `SyncState` handler (line 9689 of `LifeClient`) logs:
```lua
print("║ Feed Text:", lastFeedText or "none")    -- line 9719
```

This log fires on **every** SyncState message. When an event is selected, `presentEvent` intentionally calls `pushState(player, nil)` (line 22540) to sync state **before** showing the event popup. This SyncState carries **nil** feedText — by design.

The actual feedText is delivered via the `PresentEvent` remote (line 22544), and the client adds it to the feed in the PresentEvent handler:
```lua
PresentEvent.OnClientEvent:Connect(function(eventData, ageFeedText)
    if ageFeedText then
        addFeedEntry(ageFeedText)   -- line 10493 — feed entry IS added
    end
    showEvent({...})
end)
```

### Why ~50%?

The "Feed Text: none" rate directly correlates with the **event firing rate**. Roughly half of all ages trigger an event (via `buildYearQueue`, career events, stage transitions, etc.). Every age that triggers an event will show "Feed Text: none" in the SyncState debug log because of the intentional nil-feedText pushState.

Ages WITHOUT events go through `completeAgeCycle` → `pushState(player, feedText)`, which sends feedText directly in SyncState. These log the actual text.

### Is It a Bug?

**The "Feed Text: none" in the debug log is NOT a visual bug — it is a logging artifact.** The player DOES see feed text for every age. The delivery mechanism is:

| Scenario | feedText delivered via | Debug log shows |
|----------|----------------------|-----------------|
| No event fires | `SyncState` (with feedText) | Actual text |
| Event fires | `PresentEvent` (with feedText) | "none" (because SyncState sends nil) |

The design comment at line 22538 confirms this is intentional:
> "Pass nil for feedText - PresentEvent will add it to feed (avoid duplicate!)"

---

## 4. Potential Issues Found

### Issue A: Misleading Debug Log (Low severity)
The debug log at line 9719 is misleading. It only logs feedText from the SyncState channel, not from PresentEvent. This makes it appear that half of ages have no feed text when they actually do.

### Issue B: Fragile Split Delivery (Medium severity)
feedText is split across two remotes:
- `SyncState` for no-event ages
- `PresentEvent` for event ages

If the `PresentEvent` remote message is lost (network hiccup, client error), the feedText for that age is permanently lost. There's no retry mechanism.

### Issue C: Dead Code in `generateYearSummary` (Low severity)
- `state.YearLog` is cleared at line 24113 BEFORE `generateYearSummary` is called (line 24129), so the YearLog check inside `generateYearSummary` (line 22745) is dead code.
- `state.Flags.just_promoted` is cleared at line 23181 in `handleAgeUp`, so the `just_promoted` check in `generateYearSummary` (line 22799) is dead code.

### Issue D: No feedText in Initial SyncState When Event Fires (Design concern)
When an event fires, the client receives a SyncState with nil feedText, then receives PresentEvent with feedText. Between these two messages, the client's feed has no entry for the current age. If there's any delay, the player briefly sees a gap.

---

## 5. Recommended Fixes

### Fix 1: Include feedText in the pre-event SyncState (eliminates the split delivery)

**File:** `LifeBackend.lua`, line 22540  
**Change:** Pass feedText instead of nil in the pre-event pushState, and have the client deduplicate.

```lua
-- BEFORE (line 22540):
self:pushState(player, nil)

-- AFTER:
self:pushState(player, feedText)
```

Then on the client side, prevent PresentEvent from adding a duplicate:

**File:** `LifeClient`, line 10492  
```lua
-- BEFORE:
if ageFeedText then
    addFeedEntry(ageFeedText)
end

-- AFTER:
-- feedText already added by SyncState; PresentEvent no longer needs to add it
-- (ageFeedText kept as fallback only if SyncState didn't include it)
```

**Alternatively** (simpler, less disruptive): keep the current split delivery but fix the debug log.

### Fix 2: Fix the misleading debug log (minimal change)

**File:** `LifeClient`, line 9719  
```lua
-- BEFORE:
print("║ Feed Text:", lastFeedText or "none")

-- AFTER:
print("║ Feed Text:", lastFeedText or "(pending via PresentEvent)")
```

This makes the log truthful — "none" implies a problem, but "(pending via PresentEvent)" correctly reflects the split delivery.

### Fix 3: Fix dead code in generateYearSummary

**File:** `LifeBackend.lua`

a) Move the `just_promoted` flag clear (line 23181) to AFTER feedText construction (after line 24131), or have `generateYearSummary` not rely on `just_promoted` (it currently does at line 22799, but this flag was already cleared).

b) Remove the dead `YearLog` check inside `generateYearSummary` (lines 22745–22767) since YearLog is always empty when this function is called.

### Fix 4: Ensure every event choice contributes feedText (defensive)

In `LifeServer/Modules/LifeEvents/init.lua`, line 8864, the event resolution already has a robust fallback:
```lua
feedText = safeGetString(choice.feedText or choice.feed or choice.text, state)
```

This means every choice already falls back to the choice's display text if no explicit feedText is set. This is correct and no change is needed here.

---

## Summary

| Question | Answer |
|----------|--------|
| **Age-up function** | `LifeBackend:handleAgeUp(player)` at lines 23093–24716 |
| **feedText construction** | Lines 24093–24130: PendingFeed → YearLog → generateYearSummary (always produces text) |
| **Why "Feed Text: none"?** | Debug log artifact. When events fire, feedText is sent via PresentEvent (not SyncState). The SyncState debug log shows "none" because it intentionally receives nil. |
| **Bug or intentional?** | **Intentional design** (comment at line 22538). The "none" in logs is misleading but the player experience is correct — feedText IS delivered via PresentEvent. |
| **Fix priority** | Fix 2 (debug log) is trivial. Fix 1 (eliminate split delivery) is the robust long-term solution. Fix 3 (dead code) is cleanup. |
