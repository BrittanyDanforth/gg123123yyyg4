# LifeBackend.lua Logic Bug Audit

Comprehensive scan of `/workspace/LifeBackend.lua` (~41,208 lines) for gameplay-affecting logic bugs.

---

## BUG #1 — Event-based deaths skip `processDeathCleanup` (CRITICAL)

**Lines:** 25744–25751 in `completeAgeCycle`

When `LifeStageSystem.checkDeath(state)` returns a death (cancer, car accident, prison fight, etc.), the code sets `Flags.dead = true` and `CauseOfDeath`, but **never calls `processDeathCleanup`**.

```lua
-- Line 25744-25751
if deathInfo and deathInfo.died then
    state.Flags = state.Flags or {}
    if state.SetFlag then
        state:SetFlag("dead", true)
    else
        state.Flags.dead = true
    end
    state.CauseOfDeath = deathInfo.cause
    -- ... continues to build death UI ...
    -- processDeathCleanup is NEVER called
end
```

**Impact:** For deaths originating from `LifeStageSystem.checkDeath` (random events like cancer, car accidents, old age events, prison fights, drowning, etc.):
- `state.Health` is NOT set to 0 (dead player has positive health)
- `state.Stats.Health` is NOT set to 0
- `state.CurrentJob` is NOT cleared (dead player "employed")
- `state.Flags.employed` / `state.Flags.has_job` are NOT cleared
- `state.Flags.is_dead` is NOT set, `state.Flags.is_alive` is NOT cleared
- `state.InJail` is NOT cleared (dead prisoner stays "in jail")
- `state.CareerInfo` is NOT cleared
- `state.EducationData` is NOT updated to "deceased"
- Relationships are NOT updated (partner not widowed)
- **PastLives entry is NOT created** — this death is invisible to the leaderboard system
- Global leaderboard is explicitly skipped at line 25978 for dead players, and the `processDeathCleanup` path (which does update leaderboards) was never called

**Compare with:** Lines 14849, 20844, 21028 where `processDeathCleanup` IS called for give-up, health=0, and age-based deaths.

---

## BUG #2 — Forced retirement doesn't clear employment flags

**Lines:** 18023–18024

When a player exceeds a job's `maxAge` (e.g., NBA player aging past 38), the forced retirement code clears the job but **does not clear employment flags**.

```lua
-- Line 18022-18025
-- Clear job
state.CurrentJob = nil
state.CareerInfo = {}
return
-- MISSING: state.Flags.employed = nil
-- MISSING: state.Flags.has_job = nil
```

**Impact:** After forced retirement, `state.Flags.employed = true` and `state.Flags.has_job = true` persist even though `state.CurrentJob` is nil. This causes:
- UI may still show player as "employed"
- Reconciliation code in `reconcileVitalSigns` may try to "fix" the desync by re-assigning jobs
- Activities/events gated on `employed` flag still trigger
- The player is simultaneously `retired = true` AND `employed = true`

**Compare with:** Every other job-clearing path (lines 3036, 3066, 3104, 28010, 32521, etc.) properly clears both `employed` and `has_job`.

---

## BUG #3 — Court conviction and parole violation don't clear `has_job` flag

**Lines:** 23003–23005 and 23161–23163

When a player is convicted at trial or violates parole, the code clears `state.Flags.employed` but **forgets `state.Flags.has_job`**.

```lua
-- Line 23000-23005 (conviction path)
if state.CurrentJob then
    state.Flags.was_employed_before_jail = true
    state.Flags.previous_job_name = state.CurrentJob.name
    state.CurrentJob = nil
    state.Flags.employed = nil
    -- MISSING: state.Flags.has_job = nil
end
```

Same pattern at lines 23158–23163 (parole violation path).

**Impact:** `has_job = true` persists after conviction/parole violation even though `CurrentJob` is nil and `employed` is nil. UI elements gated on `has_job` (work button, salary displays) could still appear. The reconciliation code checks both `employed` and `has_job` separately, so this half-cleared state could cause inconsistent behavior.

**Compare with:** Every other jail-entry path (lines 29097, 29195, 29367, 35051, 35828, 36300) properly clears both.

---

## BUG #4 — Hitman arrest skips education suspension, job clearing, and parole tracking

**Lines:** 36935–36960

When a player is caught attempting to eliminate an enemy (hitman system), the code sets `InJail = true` but is missing several critical cleanup steps that ALL other jail paths include.

```lua
-- Line 36944-36947
state.InJail = true
state.JailYearsLeft = RANDOM:NextInteger(25, 99)
state.Flags.in_prison = true
state.Flags.incarcerated = true
-- MISSING: suspendEducationForJail(state, "[HITMAN_CAUGHT]")
-- MISSING: state.Flags.original_sentence = state.JailYearsLeft
-- MISSING: state.Flags.good_behavior_count = 0
-- MISSING: state.Flags.prison_incidents = 0
-- MISSING: state.Flags.criminal_record = true
-- MISSING: Job clearing logic
```

**Impact:**
- Player keeps their job while in prison for 25-99 years (career keeps ticking)
- Education continues progressing while incarcerated
- No `original_sentence` means parole eligibility calculation breaks
- No `good_behavior_count`/`prison_incidents` reset means stale data from previous sentence affects this one
- No `criminal_record` flag set means future background checks may not detect this conviction

**Compare with:** Lines 29072–29098, 29170–29197, 29288–29376 which all include education suspension, job clearing, and parole tracking.

---

## BUG #5 — Underwater mortgage forgiven when selling property

**Lines:** 34469–34477

When selling the last property with a mortgage, if the sale payout is less than the mortgage owed, the mortgage is silently cleared without deducting anything.

```lua
-- Line 34428 (earlier): payout already added to money
self:addMoney(state, payout)

-- Line 34469-34477
if state.Flags.mortgage_debt then
    local mortgageOwed = state.Flags.mortgage_debt or 0
    if payout > mortgageOwed then
        -- Sale covers mortgage, player keeps difference
        state.Money = (state.Money or 0) - mortgageOwed
    end
    -- BUG: When payout <= mortgageOwed, NOTHING is deducted but...
    state.Flags.mortgage_debt = nil  -- ...mortgage is STILL cleared!
    state.Flags.mortgage_trouble = nil
end
```

**Impact:** When a player sells a property for less than the mortgage (underwater):
- Before: Money = M, Mortgage = D
- After `addMoney(payout)`: Money = M + payout
- Since payout <= D: No deduction happens
- Mortgage cleared to nil
- **Result: Player gains free money.** They keep the sale payout AND the mortgage disappears.
- Correct behavior: The payout should be applied against the mortgage, with the player keeping nothing (and possibly still owing the difference).

---

## BUG #6 — Housing status ternary is always `"with_parents"` for adults

**Line:** 16291

```lua
-- Line 16291
status = age < 18 and "with_parents" or "with_parents", -- Default to with parents
```

The comment says "Default to with parents" but this is logically identical to just `"with_parents"`. The ternary `age < 18 and X or X` always evaluates to `X` regardless of age. This was likely intended to be:

```lua
status = age < 18 and "with_parents" or "renter",
```

**Impact:** Any adult player (18+) who doesn't have an explicit `HousingState` gets defaulted to "with_parents" instead of an age-appropriate status like "renter". This affects the serialized state sent to the client for display, potentially showing 40-year-olds as living with parents.

---

## BUG #7 — `checkNaturalDeath` age-based death path doesn't set Health = 0

**Lines:** 21011–21028

When `checkNaturalDeath` triggers an age-based death (player is very old), it sets `Flags.dead = true` and calls `processDeathCleanup`, but neither path sets `Health = 0`.

```lua
-- Line 21011-21028
state.Flags.dead = true
state.DeathAge = age
state.DeathYear = state.Year
-- ... gamepass prompting ...
self:processDeathCleanup(state, player)
-- MISSING: state.Health = 0
-- MISSING: state.Stats.Health = 0
```

The `processDeathCleanup` function (line 21037) also does NOT set `Health = 0` or `Stats.Health = 0`.

**Partial mitigation:** There's a catch-all at line 23509 in `handleAgeUp` that checks `Flags.dead` and sets `Health = 0`. But this only works when `checkNaturalDeath` is called from `handleAgeUp`. If `checkNaturalDeath` is ever called from another context, the dead player would have positive health.

**Same issue exists for:** Line 20839 (health-based death path) — `Flags.dead` is set but `state.Health` is not explicitly zeroed (it was already <=0 from the condition, but `state.Stats.Health` could still be positive if they differ).

---

## BUG #8 — Direct money subtractions that can go negative

Several places subtract money directly (bypassing `addMoney`'s floor protection) without `math.max(0, ...)`:

### 8a. Royal duty cost (Line 15755)
```lua
state.Money = (state.Money or 0) - dutyCost
```
There IS a check on line 15750 (`if (state.Money or 0) < dutyCost`), but the subtraction itself has no floor. If a race condition or state mutation happens between check and subtraction, money goes negative.

### 8b. Wedding cost (Line 35299)
```lua
state.Money = (state.Money or 0) - weddingCost
```
Same pattern — check exists at line 35294 but no floor on the subtraction.

### 8c. Hitman hire cost (Line 36925)
```lua
state.Money = (state.Money or 0) - 10000
```
Check at line 36920, but no floor protection.

### 8d. Mortgage deduction on property sale (Line 34474)
```lua
state.Money = (state.Money or 0) - mortgageOwed
```
The check only verifies `payout > mortgageOwed` (not that money >= mortgageOwed). If the player spent money between receiving the payout and this line, money could go negative.

### 8e. Child support (Line 20426)
```lua
local canPay = math.min(currentPayment, state.Money or 0)
state.Money = (state.Money or 0) - canPay
```
If `state.Money` is already negative (from bugs above), `canPay` would be negative, and `state.Money = negative - negative = less negative`, effectively giving money. Not a crash, but a logic inversion.

**Severity:** Low-medium. The reconciliation system caps negative money at -1,000,000 (line 2283-2284), but negative money shouldn't be possible in the first place.

---

## BUG #9 — Pet feeding uses `state.Money` without nil guard

**Line:** 37214

```lua
state.Money = state.Money - cost  -- should be (state.Money or 0) - cost
```

While there's an affordability check at line 37210 that uses `(state.Money or 0)`, the actual subtraction doesn't use the `or 0` guard. If `state.Money` were nil (which shouldn't happen if the check passes, but is a pattern inconsistency), this would error.

**Severity:** Very low — effectively unreachable due to the guard, but inconsistent with every other subtraction pattern in the file.

---

## NON-BUGS (areas checked and found correct)

### While loops — No infinite loop risks
- **Line 24242:** `while not prisonEvent and tries < 5 do` — bounded by `tries < 5`, always terminates.
- **Line 41186:** `while true do task.wait(300)` — intentional auto-save loop with `task.wait`, not a CPU spin.

### Age checks — No off-by-one errors found
- Age 18 transitions consistently use `age < 18` (child) or `age >= 18` (adult) throughout.
- Retirement checks use `age > catalogJob.maxAge` (line 17989) which correctly means "exceeded" not "at".
- HS graduation fallback uses `age >= 19` (line 3956) — intentionally one year after 18 to give the graduation event time to fire first.
- Death checks use `age >= 65` for mortality scaling (line 20922) — standard onset.

### InJail = true synchronization — Mostly correct
Of 12 places that set `state.InJail = true`, 11 also set `state.Flags.in_prison = true` synchronously. The exception is noted in Bug #4 above which does set it but is missing other cleanup.

### InJail = false cleanup — Mostly correct
Of 17 places that set `state.InJail = false`, most properly clear `in_prison`, `incarcerated`, and `JailYearsLeft = 0`. The comprehensive release at line 23604 is particularly thorough.
