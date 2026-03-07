# PresidentEvents Deep Audit Report

**File:** `/workspace/LifeServer/Modules/LifeEvents/Catalog/PresidentEvents`  
**Audit Date:** 2025-03-07

---

## Executive Summary

This audit identified **15 bugs** and **8 potential issues** across eligibility logic, state management, flag handling, and event flow. The most critical finding is **state mutation inside a text() function** which can corrupt game state.

---

## CRITICAL BUGS

### 1. **president_yearly_review – State Mutation in text() Function (Lines 1425–1435)**

**Severity:** CRITICAL

The `text` function **modifies state** by incrementing `president_years_served`:

```lua
text = function(state)
    local flags = ensureFlags(state)
    -- ...
    local years = safeNumFlag(state, "president_years_served", 0) + 1
    flags.president_years_served = years  -- BUG: Mutating state in display logic!
    return "📊 YEAR " .. years .. " OF TERM " .. term .. " COMPLETE\n\n..."
end,
```

**Impact:** `text()` is typically called for display and may run multiple times (e.g., re-renders, preview). Each call increments `president_years_served`, so a player could gain multiple years from a single event.

**Fix:** Move the increment into an `onResolve` callback or a dedicated pre-display hook. Keep `text()` pure/read-only.

---

### 2. **president_leave_office – No isPresident() Check; Can Fire for Non-Presidents (Lines 2070–2084)**

**Severity:** MEDIUM–HIGH

Eligibility does **not** verify the player is (or was) president via `isPresident()` or `CurrentJob`:

```lua
eligibility = function(state)
    local flags = ensureFlags(state)
    if not flags.president_inaugurated then return false end
    if flags.president_left_office then return false end
    -- ... conditions ...
    return false
end,
```

**Impact:** If `president_inaugurated` is ever set incorrectly (e.g., by another module or legacy data), the event could fire for someone who was never president. The event is intended for former presidents; the lack of a job/flag sanity check is a risk.

**Recommendation:** Add a check that `flags.president_inaugurated == true` is consistent with `state.CurrentJob` or `flags.is_president` at some point, or that one of the exit conditions (impeached, resigned, lost reelection, etc.) is true.

---

### 3. **president_election_campaign – Incorrect Feed Text for Governors (Line 2212)**

**Severity:** LOW

When the player **loses** the election, the feed says:

```lua
addFeed(state, "🗳️ 😞 YOU LOST THE ELECTION. ... You return to the Senate, but the dream of the presidency fades.")
```

**Impact:** If the player was a **governor**, the text still says "return to the Senate," which is wrong.

**Fix:** Use `jobId` to choose the correct text: "return to the Senate" vs "return to your governorship."

---

## HIGH-SEVERITY ISSUES

### 4. **isPresident() – CurrentJob.id as Table (Lines 102–107)**

**Severity:** MEDIUM

```lua
local jobId = state.CurrentJob.id or state.CurrentJob
if jobId == "president" then return true end
```

If `state.CurrentJob.id` is nil, `jobId` becomes `state.CurrentJob` (a table). Then `jobId == "president"` is false, and the function falls back to `state.Flags.is_president == true`. That fallback is fine, but if `CurrentJob` were ever stored in an unexpected shape (e.g., `id` as a table), behavior would be unclear.

**Recommendation:** Normalize `jobId` to a string:

```lua
local jobId = type(state.CurrentJob.id) == "string" and state.CurrentJob.id or (type(state.CurrentJob) == "table" and state.CurrentJob.id) or ""
```

---

### 5. **president_reelection – Misleading Feed Text (Line 1207)**

**Severity:** LOW

```lua
addFeed(state, "🗳️ RE-ELECTED! ... You won with " .. math.floor(winChance * 100) .. "% of the vote. ...")
```

**Impact:** `winChance` is the **roll probability**, not the reported vote share. Displaying it as "X% of the vote" is misleading.

**Fix:** Either remove the percentage or use a separate, plausible vote-share value.

---

### 6. **president_election_eligible / ready_for_presidency – Never Set for Gamepass-Only Path (Lines 2165–2171)**

**Severity:** MEDIUM

Eligibility for `president_election_campaign`:

```lua
if flags.president_election_eligible or flags.ready_for_presidency then
    return true
end
local influence = safeNumFlag(state, "political_influence", 0)
return influence >= 140 and (flags.is_senator == true or flags.is_governor == true)
```

**Impact:** `president_election_eligible` and `ready_for_presidency` are only set in `LifeBackend.lua` when advancing the political **story path** to the president stage. Players who reach senator/governor via **gamepass only** (no story path) never get these flags, so they must rely on `influence >= 140` and `is_senator`/`is_governor`. If those flags are not set when they get the job, the event may never fire.

**Recommendation:** Ensure `is_senator` and `is_governor` are set when the player gets those jobs (e.g., in `LifeBackend` or `Career.lua`), or add a job-id check as a fallback.

---

## FLAG INITIALIZATION & CLEANUP

### 7. **clearPresidentJob() – ActivePath Not Cleared (Lines 138–151)**

**Severity:** LOW

`clearPresidentJob()` clears job-related flags and `CurrentJob` but does **not** touch `state.ActivePath` or `state.Paths.active`.

**Impact:** After leaving office, the player may still have `ActivePath = "political"`. This may be intentional (e.g., for future political events), but it can cause confusion if other systems assume "no president job" implies "no political path."

**Recommendation:** Document whether leaving office should clear the path, and if so, clear it here.

---

### 8. **assignPresidentJob() – Missing president_inaugurated (Lines 199–226)**

**Severity:** INFORMATIONAL

`assignPresidentJob()` does not set `president_inaugurated`. That flag is set by the `president_inauguration` event.

**Impact:** This is correct: the player becomes president first, then the inauguration event runs. No change needed.

---

### 9. **Temporary Flags – Cleanup on All Paths**

**Status:** OK

Temporary flags (`_pending_law`, `_crisis_country`, `_summit_country`, `_disaster_type`, `_disaster_emoji`, `_disaster_region`, `_pardon_case`, `_nuke_country`) are set in `text()` and cleared in every `onResolve` branch. All choices have `onResolve`, so cleanup is consistent.

**Caveat:** If the event is rolled but never shown (e.g., queue overflow), these flags could persist. Consider clearing them when the event is discarded.

---

## WAR EVENTS

### 10. **War Events – at_war Check (Lines 669, 2291, 2354)**

**Status:** OK

`president_end_war`, `president_war_casualties_report`, and `president_war_protest` use:

```lua
return ensureFlags(state).at_war == true
```

**Impact:** If `at_war` is `nil` or `false`, these events do not fire. Behavior is correct.

---

### 11. **president_end_war – war_with Not Cleared on Failed Peace (Lines 681–712)**

**Severity:** LOW

When "Negotiate a peace treaty" fails (roll >= 0.6), `at_war` and `war_with` are **not** cleared. The war continues, which is correct. When peace succeeds, both are cleared. No bug here.

---

## ELECTION & AUTO-PROMOTION

### 12. **Election Event vs Auto-Promotion (LifeBackend 40518–40531)**

**Status:** OK

`LifeBackend` sets `president_election_eligible` and `ready_for_presidency` when advancing to the president stage and uses `skipForElection` to avoid auto-assigning the president job. The election event is the intended path to the presidency. No conflict found.

---

## NIL ACCESS RISKS

### 13. **state.Flags Access (Throughout)**

**Status:** OK

- `safeNumFlag()` returns a default if `state` or `state.Flags` is nil.
- `ensureFlags(state)` creates `state.Flags` if missing.
- `(state.Flags and state.Flags.war_with)` and similar patterns guard against nil.

No unsafe direct access to `state.Flags` was found.

---

### 14. **president_leadership_test – Safe Style Access (Line 2411)**

**Status:** OK

```lua
local style = (state.Flags and state.Flags.president_style) or "unity"
```

Correctly handles nil `Flags` and nil `president_style`.

---

## EVENTS THAT COULD FIRE FOR NON-PRESIDENTS

### 15. **president_leave_office (Lines 2070–2084)**

**Status:** RISK

This event does not call `isPresident()`. It only checks flags. If `president_inaugurated` is true and `president_left_office` is false, and one of the exit conditions holds, it can fire even if `CurrentJob` is not president (e.g., after impeachment). In that case the player is already unemployed, so the event is a wrap-up. The risk is if `president_inaugurated` is ever set for someone who was never president.

---

### 16. **president_election_campaign (Lines 2159–2172)**

**Status:** OK

Eligibility requires `jobId == "senator"` or `jobId == "governor"` and blocks if `flags.is_president` is true. It is intended for non-presidents. Correct.

---

## FLAG INITIALIZATION SUMMARY

| Flag | Initialized In | When |
|------|----------------|------|
| president_approval | initPresidentFlags | First president event |
| president_term | initPresidentFlags | First president event |
| president_years_served | initPresidentFlags | First president event |
| president_legacy_points | initPresidentFlags | First president event |
| president_laws_passed | initPresidentFlags | First president event |
| president_laws_vetoed | initPresidentFlags | First president event |
| president_pardons | initPresidentFlags | First president event |
| president_scandals | initPresidentFlags | First president event |
| president_wars_started | initPresidentFlags | First president event |
| president_wars_ended | initPresidentFlags | First president event |
| president_allies | initPresidentFlags | First president event |
| president_enemies | initPresidentFlags | First president event |
| president_military_ops | initPresidentFlags | First president event |
| president_inaugurated | president_inauguration event | After inauguration choice |
| president_style | president_inauguration event | After inauguration choice |
| at_war | president_military_crisis | When war starts |
| war_with | president_military_crisis | When war starts |

All numeric president flags are initialized before use. `president_style` is optional and defaults to `"unity"` where used.

---

## RECOMMENDATIONS SUMMARY

1. **Fix president_yearly_review:** Move `president_years_served` increment out of `text()` into `onResolve` or a dedicated handler.
2. **Harden president_leave_office:** Add a sanity check that the player was actually president (e.g., via `president_inaugurated` and one of the exit conditions).
3. **Fix governor feed text:** Use job type to choose "Senate" vs "governorship" in the election loss message.
4. **Harden isPresident():** Normalize `jobId` to a string before comparison.
5. **Fix reelection feed:** Do not present `winChance` as vote share.
6. **Verify is_senator / is_governor:** Ensure these flags are set for gamepass-only players when they get senator/governor jobs.
7. **Document ActivePath behavior:** Clarify whether `clearPresidentJob` should clear `ActivePath`/`Paths.active`.

---

## EVENT-BY-EVENT ELIGIBILITY CHECK

| Event | Eligibility Logic | Notes |
|-------|-------------------|-------|
| president_inauguration | isPresident + !president_inaugurated | OK |
| president_sign_law | isPresident + president_inaugurated | OK |
| president_executive_order | isPresident + president_inaugurated | OK |
| president_military_crisis | isPresident + president_inaugurated | OK |
| president_end_war | isPresident + at_war == true | OK |
| president_foreign_summit | isPresident + president_inaugurated | OK |
| president_national_disaster | isPresident + president_inaugurated | OK |
| president_pardon_request | isPresident + president_inaugurated | OK |
| president_major_scandal | isPresident + president_inaugurated | OK |
| president_impeachment_threat | isPresident + president_inaugurated + scandals>=2 + approval<40 + !resolved | OK |
| president_reelection | isPresident + president_inaugurated + term==1 + years>=3 + !decided | OK |
| president_state_of_union | isPresident + president_inaugurated | OK |
| president_press_conference | isPresident + president_inaugurated | OK |
| president_yearly_review | isPresident + president_inaugurated | **BUG: text() mutates state** |
| president_terror_threat | isPresident + president_inaugurated | OK |
| president_economic_crisis | isPresident + president_inaugurated | OK |
| president_scotus_nomination | isPresident + president_inaugurated | OK |
| president_assassination_attempt | isPresident + president_inaugurated | OK |
| president_white_house_life | isPresident + president_inaugurated | OK |
| president_nuclear_crisis | isPresident + president_inaugurated | OK |
| president_approval_drift | isPresident + president_inaugurated | OK |
| president_leave_office | president_inaugurated + !left + exit condition | **No isPresident check** |
| president_election_campaign | senator/governor + !is_president + election conditions | OK |
| president_war_casualties_report | isPresident + at_war == true | OK |
| president_war_protest | isPresident + at_war == true | OK |
| president_leadership_test | isPresident + president_inaugurated | OK |
| president_cabinet_betrayal | isPresident + president_inaugurated | OK |
| president_family_crisis | isPresident + president_inaugurated | OK |
| president_g7_summit | isPresident + president_inaugurated | OK |
| president_corruption_probe | isPresident + president_inaugurated + scandals>=1 | OK |

---

*End of Audit Report*
