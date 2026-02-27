# Serialization/Deserialization Bug Audit — LifeBackend.lua

## Scope

- `serializeState()` — lines 317–606
- `onPlayerAdded()` — lines 16448–16950 (state restoration)
- Time Machine baby reset — lines 5200–5290
- Death / new-life reset — lines 16522–16712 (inside `onPlayerAdded`)
- Time Machine rewind reset — lines 40680–40858

---

## CONFIRMED BUG 1 — Death-reset fields overwritten by subsequent restore (SEVERE)

**Location:** `onPlayerAdded`, lines 16650–16678 (clear) vs 16803–16921 (restore)

**Root cause:** When a player rejoins after dying, the death-reset block (16522–16712) clears many fields to fresh values and then sets three skip flags: `_skipRelationshipRestore`, `_skipCareerRestore`, `_skipPremiumRestore`. After the death-reset block, the function continues to unconditionally restore ALL other fields from `savedData` (the old life's persisted state). The skip flags only protect **Relationships**, **Career**, and **Premium states** — every other field that was explicitly cleared in the death-reset gets immediately overwritten.

The developer recognized this pattern for Relationships (comment at line 16703: *"This was happening because we cleared Relationships but then restored savedData below"*) and added skip flags for Relationships, Career, and Premium states. But the identical problem was not addressed for the remaining 17 fields.

**Affected fields (cleared then overwritten):**

| Field | Cleared at | Overwritten at | Effect |
|-------|-----------|---------------|--------|
| `Assets` | 16657 | 16805 | Baby starts with old life's houses, cars, investments |
| `ChildCount` | 16663 | 16841 | Baby shows children from past life |
| `DegreesEarned` | 16664 | 16846 | Baby has college degrees |
| `Skills` | 16665 | 16851 | Baby has old skills |
| `PetData` | 16666 | 16908 | Baby has old pets |
| `Hobbies` | 16667 | 16854 | Baby has old hobbies |
| `PathActionCooldowns` | 16668 | 16821 | Old cooldowns carry over |
| `Milestones` | 16669 | 16860 | Old milestones persist |
| `EventHistory` | 16670 | 16876 | Event cooldowns/one-time locks carry from old life |
| `Paths` | 16671 | 16815 | Old story paths persist |
| `ActivePath` | 16672 | 16818 | Old active path persists |
| `StoryPathProgress` | 16673 | 16824 | Old story progress persists |
| `FormerFriends` | 16674 | 16866 | Old former friends list persists |
| `DeceasedPartners` | 16675 | 16870 | Old deceased partners persist |
| `FinancialState` | 16676 | 16881 | Old broke-year tracking persists |
| `InteractionCooldowns` | 16677 | 16914 | Old interaction cooldowns persist |
| `ActivityCooldowns` | 16678 | 16921 | Old activity cooldowns persist |

**Additional fields NOT cleared in death-reset but restored from old life:**

| Field | Restored at | Effect |
|-------|------------|--------|
| `InJail` / `JailYearsLeft` | 16765–16766 | **Newborn baby is in jail** from past life |
| `EducationData` | 16790 | Baby has old education enrollment/progress |
| `HousingState` | 16799 | Overrides the `with_parents` set at 16570 |
| `PendingStoryArcs` | 16832 | Old multi-step story arcs carry over |
| `OpportunityType` | 16836 | Old opportunity type carries over |

**Reproduction:** Player accumulates assets/skills/jail time → dies → disconnects → rejoins. All old-life state is present on the new baby.

---

## CONFIRMED BUG 2 — `DailyRewards` serialized but never restored

**Location:** Serialized at line 598; no corresponding restore in `onPlayerAdded` (lines 16448–16929)

**Evidence:**
- Line 598: `serialized.DailyRewards = state.DailyRewards`
- Grep for `savedData.DailyRewards` or `DailyRewards.*restore` returns zero matches in the entire restore block.
- `DailyRewards` includes `loginStreak`, `lastClaimTimestamp`, `totalDaysClaimed`, `day7PathUnlocked`, `achievements` (see lines 15152–15208).

**Effect:** Every time a player rejoins, their daily login streak, total days claimed, and day-7 path unlock status reset to defaults. The data is saved to DataStore but never read back. This directly undermines the retention feature (comments at lines 594–596 note *"day 7 retention was only 0.8%!"*).

---

## CONFIRMED BUG 3 — `WeeklyChallenges` restored but never serialized

**Location:** Restored at line 16903; absent from `serializeState()` (lines 317–606)

**Evidence:**
- Line 16903: `state.WeeklyChallenges = savedData.WeeklyChallenges or {}`
- Grep for `serialized.WeeklyChallenges` returns zero matches.
- `WeeklyChallenges` is used at lines 15458–15493, 23817–23818, 26814–26815.

**Effect:** `savedData.WeeklyChallenges` is always `nil` (never persisted), so the restore always falls back to `{}`. Weekly challenge progress resets every session.

---

## CONFIRMED BUG 4 — `LifeGoals` restored but never serialized

**Location:** Restored at line 16904; absent from `serializeState()` (lines 317–606)

**Evidence:**
- Line 16904: `state.LifeGoals = savedData.LifeGoals or {}`
- Grep for `serialized.LifeGoals` returns zero matches.
- `LifeGoals` is used at lines 15525–15559, 23850–23851.

**Effect:** `savedData.LifeGoals` is always `nil`, so life goals reset every session.

---

## CONFIRMED BUG 5 — `PendingStoryArcs` and `OpportunityType` never cleared on any reset

**Location:** All three reset paths (death, TM baby, TM rewind)

**Evidence:**
- Grep for `PendingStoryArcs = nil` and `PendingStoryArcs = {` returns zero matches.
- Grep for `OpportunityType = nil` returns zero matches.
- Compare to `StoryPathProgress`, `Paths`, `ActivePath` which ARE cleared in all three resets.

**Affected resets:**

| Reset path | Clears StoryPathProgress? | Clears PendingStoryArcs? | Clears OpportunityType? |
|------------|--------------------------|--------------------------|------------------------|
| Death (16650–16700) | Yes (16673) | **NO** | **NO** |
| TM baby (5200–5290) | Yes (5276) | **NO** | **NO** |
| TM rewind (40730–40858) | Yes (40791) | **NO** | **NO** |

**Effect:** Multi-step story arcs from a previous life persist into a new life / baby reset. Since `PendingStoryArcs` contains age-triggered events (line 5433: arcs with `triggerAtAge`), a baby could receive story arc events intended for the previous adult character.

---

## CONFIRMED BUG 6 — Death-reset missing `EducationData` clear

**Location:** Death-reset block, lines 16522–16700

**Evidence:**
- The Time Machine baby reset explicitly clears `EducationData` to a fresh struct (line 5232–5244).
- The Time Machine rewind also clears it (line 40694–40706).
- The death-reset only sets `state.Education = "none"` (line 16567) but does NOT reset `state.EducationData`.
- Even if it did, it would be overwritten by `savedData.EducationData` restore at line 16790 (see Bug 1).
- Comment at line 16660: *"Same fields as Time Machine baby reset - new life = fresh start!"* — but `EducationData` is missing from the death-reset, contradicting this comment.

**Effect:** New baby after death has old education enrollment, GPA, debt, credits, etc.

---

## Summary Matrix

| Field | Serialized? | Restored? | Cleared on death? | Cleared on TM baby? | Cleared on TM rewind? | Bug? |
|-------|:-----------:|:---------:|:-----------------:|:--------------------:|:---------------------:|:----:|
| `DailyRewards` | ✅ (598) | ❌ | N/A | N/A | N/A | **YES — Bug 2** |
| `WeeklyChallenges` | ❌ | ✅ (16903) | N/A | N/A | N/A | **YES — Bug 3** |
| `LifeGoals` | ❌ | ✅ (16904) | N/A | N/A | N/A | **YES — Bug 4** |
| `PendingStoryArcs` | ✅ (518) | ✅ (16832) | ❌ | ❌ | ❌ | **YES — Bug 5** |
| `OpportunityType` | ✅ (523) | ✅ (16836) | ❌ | ❌ | ❌ | **YES — Bug 5** |
| `EducationData` | ✅ (502) | ✅ (16790) | ❌ | ✅ (5232) | ✅ (40694) | **YES — Bug 6** |
| `InJail`/`JailYearsLeft` | ✅ (446) | ✅ (16765) | ❌ | ✅ (5220) | ✅ (40688) | **YES — Bug 1** |
| `Assets` (+ 16 more fields) | ✅ | ✅ | Cleared then overwritten | ✅ | ✅ | **YES — Bug 1** |

**Total confirmed bugs: 6** (Bug 1 alone affects 22 fields)
