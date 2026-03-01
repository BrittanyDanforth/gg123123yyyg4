# Comprehensive Bug Audit Report: Support Modules

**Audited files:**
1. `LifeServer/Modules/LifeState.lua` (4,411 lines)
2. `LifeServer/Modules/LifeStageSystem.lua` (1,075 lines)
3. `LifeServer/Modules/GamepassSystem.lua` (~2,739 lines)
4. `LifeServer/Modules/MafiaSystem.lua` (2,302 lines)
5. `LifeServer/Modules/CombatSystem.lua` (884 lines)
6. `LifeServer/Modules/TimeMachine.lua` (727 lines)
7. `LifeServer/Modules/GodModeSystem.lua` (1,889 lines)

**Date:** 2026-03-01

---

## CRITICAL SEVERITY

### BUG-001: Typo causes sobriety milestones to NEVER trigger (LifeState.lua:2346-2356)
- **What's broken:** Variable name `yearssSober` (double s) is defined on line 2346, but lines 2349-2356 reference `yearsSober` (single s), which is an undeclared variable (nil in Luau).
- **Why:** Typo. `local yearssSober = ...` vs `if yearsSober >= 1`.
- **Impact:** The sobriety tracking system is completely broken. Players who beat addictions never get `one_year_sober`, `five_years_sober`, or `ten_years_sober` flags. Relapse risk calculation at line 2360 also uses the nil value, making `relapseRisk` always equal to `0.15 - (nil * 0.02)` which will ERROR at runtime, potentially crashing the `TickSobriety` function silently every year.
- **Severity:** CRITICAL

### BUG-002: ResetForNewLife uses wrong Asset key casing (LifeState.lua:3960)
- **What's broken:** `self.Assets = { properties = {}, vehicles = {}, items = {} }` uses lowercase keys, but the constructor (line 90-97) and ALL other code uses uppercase `Properties`, `Vehicles`, `Items`.
- **Why:** Inconsistent casing in the reset function.
- **Impact:** After starting a new life, all asset operations (AddAsset, TickAssets, GetNetWorth, serialization) create NEW uppercase-key tables while the lowercase ones sit empty. Assets may appear to work but are stored in different keys than expected. The `TickAssets` method checks `self.Assets.Vehicles` (uppercase), and after reset it will be nil, skipping all asset tick logic silently.
- **Severity:** CRITICAL

### BUG-003: Inheritance calculation uses wrong Asset key casing (LifeStageSystem.lua:921-942)
- **What's broken:** `calculateInheritance` accesses `deceasedState.Assets.properties` and `deceasedState.Assets.vehicles` (lowercase), but LifeState stores assets under `Properties` and `Vehicles` (uppercase).
- **Why:** Casing mismatch between modules.
- **Impact:** When a player dies, their property and vehicle assets are NEVER included in the inheritance calculation. Heirs always receive $0 from assets, only cash minus funeral costs. A player with $50M in properties dies, and their children inherit nothing from those properties.
- **Severity:** CRITICAL

### BUG-004: checkDeath crashes if state.Stats is nil (LifeStageSystem.lua:633)
- **What's broken:** `local health = state.Health or state.Stats.Health or 50` — if `state.Health` is nil AND `state.Stats` is nil, this will throw "attempt to index nil with 'Health'".
- **Why:** Missing nil guard on `state.Stats`.
- **Impact:** Server error crash during death checks if state is partially initialized. This could prevent death from ever being checked, making players immortal by accident.
- **Severity:** CRITICAL

### BUG-005: Three gamepasses permanently unpurchasable (GamepassSystem.lua:45-48)
- **What's broken:** `BITIZENSHIP = 0`, `BOSS_MODE = 0`, `DARK_MODE = 0` — these gamepasses have ID 0 and can never be purchased or owned.
- **Why:** IDs were never populated with real Roblox gamepass IDs.
- **Impact:** All features gated behind Bitizenship, Boss Mode, or Dark Mode are permanently locked for ALL players. `hasBitizenship()` always returns false. This affects ad-free experience, business features, and dark theme. Players who see these features advertised cannot buy them, causing frustration and lost revenue.
- **Severity:** CRITICAL (revenue loss)

### BUG-006: GodMode stat editing has no server-side gamepass validation (GodModeSystem.lua:185-271)
- **What's broken:** `editStat`, `editName`, `editGender`, `editMoney`, and all other editing functions do NOT check gamepass ownership. Only `canEdit` checks it, but that's a separate function the caller must remember to call first.
- **Why:** Validation is separated from execution with no enforcement.
- **Impact:** If any RemoteEvent handler calls `editStat` directly without first calling `canEdit`, ANY player can edit their stats, money, name, etc. This is a potential exploit vector — players without the God Mode gamepass could manipulate stats by crafting RemoteEvent calls.
- **Severity:** CRITICAL (exploit)

### BUG-007: TimeMachine snapshots lost on server restart (TimeMachine.lua:104)
- **What's broken:** `local StateSnapshots = {}` is a module-local table stored in server memory only. There is no DataStore persistence.
- **Why:** Snapshots were designed as in-memory cache with no persistence layer.
- **Impact:** When the Roblox server restarts (which happens frequently — every time the game updates, or on server migration), ALL player snapshots are permanently lost. Players who die after a restart have no snapshots and get only the "partial reset" path, which loses much of their state.
- **Severity:** CRITICAL

---

## HIGH SEVERITY

### BUG-008: EndRelationship sets `great_first_date = true` on breakup (LifeState.lua:4051)
- **What's broken:** In `EndRelationship`, when clearing romantic flags, line 4051 sets `self.Flags.great_first_date = true` instead of clearing it.
- **Why:** Copy-paste error; should be `= nil`.
- **Impact:** Every breakup/divorce sets the `great_first_date` flag, which could affect future dating events. Players who break up will always have this positive dating flag set.
- **Severity:** HIGH

### BUG-009: ClearRomanticRelationship sets `met_cute = true` on breakup (LifeState.lua:4093)
- **What's broken:** `self.Flags.met_cute = true` is set when clearing a romantic relationship.
- **Why:** Copy-paste error; should be `= nil`.
- **Impact:** Similar to BUG-008 — inappropriate flag set during breakup.
- **Severity:** HIGH

### BUG-010: Young adult transition forces graduation for all players (LifeStageSystem.lua:177-184)
- **What's broken:** The `young_adult` transition event's `onComplete` function unconditionally sets `state.Education = "high_school"` and `state.Flags.graduated_high_school = true` for every player turning 18.
- **Why:** Intended as a safety net, but runs unconditionally.
- **Impact:** Players who were expelled, dropped out, or chose alternative paths are forced to have a high school diploma. A player who role-played dropping out of school at 16 to pursue crime will suddenly have a diploma at 18. This undermines player agency and personalization.
- **Severity:** HIGH (personalization issue)

### BUG-011: TimeMachine divide-by-zero when baby time-travels (TimeMachine.lua:418)
- **What's broken:** `newState.Money = math.floor((currentState.Money or 0) * (targetAge / currentState.Age) * 0.5)` — if `currentState.Age` is 0 (e.g., baby starting a new life), this divides by zero.
- **Why:** Missing guard for age=0.
- **Impact:** Lua/Luau division by zero produces `inf` or `nan`, which when passed to `math.floor` produces unusual results. Money could become `inf`, breaking all financial operations for that player permanently.
- **Severity:** HIGH

### BUG-012: TimeMachine preserves CEO job when going back to age 18 (TimeMachine.lua:618)
- **What's broken:** `if targetAge >= 18 and currentState.CurrentJob then newState.CurrentJob = currentState.CurrentJob end` — a 65-year-old CEO who time travels back to age 18 keeps their CEO position and salary.
- **Why:** No age-appropriate job validation.
- **Impact:** Players can exploit this to have a $10M/year CEO salary at age 18. This completely breaks the progression system and economy.
- **Severity:** HIGH (exploit)

### BUG-013: God Mode rank up uses hardcoded Italian rank names (GodModeSystem.lua:1428-1431)
- **What's broken:** When using God Mode to rank up in the mob, `rankNames` is hardcoded to `{"Associate", "Soldier", "Caporegime", "Underboss", "Boss"}`. These are Italian Mafia names only.
- **Why:** No lookup of the player's actual crime family.
- **Impact:** A Yakuza player using God Mode rank up will see "Caporegime" instead of "Shateigashira". Breaks immersion for 4 out of 5 crime families.
- **Severity:** HIGH

### BUG-014: CombatSystem doesn't sync Stats table (CombatSystem.lua:854-861)
- **What's broken:** `applyOutcome` modifies `state.Happiness` and `state.Health` (root properties) but never updates `state.Stats.Happiness` and `state.Stats.Health`.
- **Why:** CombatSystem doesn't know about the dual-storage pattern.
- **Impact:** After combat, root-level stats and Stats table stats diverge. The next `SyncStats()` call will overwrite the combat changes with stale values from Stats, or vice versa. Players may not see health/happiness changes from combat, or changes may appear and then vanish.
- **Severity:** HIGH

### BUG-015: Combat doesn't trigger death when health reaches 0 (CombatSystem.lua:854-861)
- **What's broken:** `applyOutcome` can set `state.Health` to 0 via `math.clamp(... + healthChange, 0, 100)`, but never calls `TriggerDeath` or sets any death flags.
- **Why:** CombatSystem has no reference to the death system.
- **Impact:** A player can be knocked out in combat with 0 health and continue playing normally. The -50 health loss from a knockout KO could kill a player, but the death is never registered. They continue with 0 health until the next `AdvanceAge` or `checkDeath` call.
- **Severity:** HIGH

### BUG-016: MafiaSystem leaveFamily doesn't clear all mob state fields (MafiaSystem.lua:852-876)
- **What's broken:** `leaveFamily` clears `inMob`, `familyId`, `rankIndex`, `respect`, `loyalty` but doesn't reset `familyName`, `familyEmoji`, `rankName`, `rankEmoji`, `kills`, `earnings`, `yearsInMob`, `operationsCompleted`, `operationsFailed`, `territories`, `crew`, `activeWar`, `notoriety`.
- **Why:** Incomplete cleanup.
- **Impact:** After leaving the mob: (1) serialization could show stale family name/emoji, (2) territory income might still accumulate via stale territories, (3) war events could still fire. If the player rejoins a different family, old stats (kills, earnings) would persist, contaminating the new family's data.
- **Severity:** HIGH

### BUG-017: MafiaSystem rank flag detection misses several rank IDs — including a BOSS (MafiaSystem.lua:1087-1097)
- **What's broken:** The rank-to-flag mapping uses `rankId:find(...)` but `string.find` is **case-sensitive** in Luau. Multiple rank IDs fail to match:
  - **Triad `dragonHead` (BOSS, level 5)** — `"dragonHead":find("dragonhead")` returns nil due to capital H. **The boss of the entire Triad is treated as an associate.**
  - **Russian `avtoritet` (Underboss, level 4)** — doesn't match "underboss", "wakagashira", "brigadier", "incense", or "segundo". Falls to `mob_associate`.
  - **Triad `deputy` (Underboss, level 4)** — doesn't match any underboss pattern. Falls to `mob_associate`.
  - **Triad `redPole` (Capo, level 3)** — doesn't match "capo" (different word), "shateigashira", "authority", "vanguard", or "teniente". Falls to `mob_associate`.
  - **Cartel `capo` (level 4, underboss equivalent)** — matches the capo check at line 1091 instead of the underboss check at line 1089, getting `mob_capo` instead of `mob_underboss`.
  - Note: Cartel `lugarteniente` DOES match — `"lugarteniente":find("teniente")` succeeds as a substring match.
- **Why:** (1) Case-sensitive matching with inconsistent casing in rank IDs, (2) pattern lists incomplete for non-Italian families, (3) Cartel level 4 reuses "capo" ID creating ambiguity.
- **Impact:** The Triad family is almost entirely broken — **even the Dragon Head boss gets associate-level event eligibility**. Russian Bratva underbosses are treated as associates. 3 out of 5 families have rank-specific events that never trigger properly. This is a major progression and retention issue — players who invest hours climbing the ranks of these families discover they can't access boss/underboss/capo-exclusive content.
- **Severity:** HIGH → **Upgraded to CRITICAL** (progression issue)

### BUG-018: EventHistory serialization references non-existent field (LifeState.lua:1432-1434)
- **What's broken:** `Serialize()` includes `EventHistory = { feed = self.EventHistory.feed or {} }`, but EventHistory is initialized (line 263-268) with fields `occurrences`, `lastOccurrence`, `completed`, `recentCategories`, `recentEvents` — there is no `feed` field.
- **Why:** The serialize format expects a field that was never added to the constructor.
- **Impact:** The client never receives event feed data. Any client UI that tries to display recent events from serialized state will always show an empty list.
- **Severity:** HIGH (retention issue)

---

## MEDIUM SEVERITY

### BUG-019: ValidateStats function redefined with different behavior (LifeState.lua:510 vs 4357)
- **What's broken:** `ValidateStats` is defined at line 510 with detailed type-checking, `math.floor`, money validation, and age validation. It's then redefined at line 4357 with simpler logic that omits type checking and flooring.
- **Why:** Second definition overrides first; likely accidental.
- **Impact:** The first, more thorough version is shadowed. Stats could have non-integer values (e.g., 73.5) that the simpler validator doesn't floor.
- **Severity:** MEDIUM

### BUG-020: ModifyRelationship function redefined with breaking API change (LifeState.lua:703 vs 3623)
- **What's broken:** `ModifyRelationship` is first defined at line 703 returning `self` (for method chaining), then redefined at line 3623 returning `(boolean, number)`.
- **Why:** Second definition overrides first with different return type.
- **Impact:** Any code using `state:ModifyRelationship(id, delta):SomeOtherMethod()` chain pattern will crash, as the boolean return can't be indexed.
- **Severity:** MEDIUM

### BUG-021: Pension amount stored as Flags, which can be cleared (LifeStageSystem.lua:306)
- **What's broken:** `state.Flags.pension_amount = pensionBase` stores critical financial data in the Flags table.
- **Why:** No dedicated pension field exists.
- **Impact:** If ANY system clears the Flags table (e.g., `self.Flags = {}` in ResetForNewLife, or a bug clearing flags), the pension amount is permanently lost. The fallback in AdvanceAge (line 427-431) recalculates a basic social security amount, but this could be much lower than the actual pension. A retired CEO with $200K/year pension could suddenly drop to $17K/year if flags get reset.
- **Severity:** MEDIUM

### BUG-022: TimeMachine 30-year option has productId 0 (TimeMachine.lua:63-65)
- **What's broken:** The 30-year time travel option has `productId = 0`, making it unpurchasable.
- **Why:** Product ID was never set up in Roblox Developer Portal.
- **Impact:** Players see a "Go Back 30 Years" option in the death screen but can never purchase it. Frustrating UX.
- **Severity:** MEDIUM

### BUG-023: TimeMachine default year uses 2024 instead of 2025 (TimeMachine.lua:402)
- **What's broken:** `newState.Year = (currentState.Year or 2024) - yearsBack` uses 2024 as default, but the game starts in year 2025 (LifeState constructor line 28).
- **Why:** Hardcoded wrong default year.
- **Impact:** If currentState.Year is nil (shouldn't happen but defensive coding), the calculated year is off by 1. Minor but could cause display issues.
- **Severity:** MEDIUM

### BUG-024: TriggerDeath doesn't clear job or stop career ticks (LifeState.lua:490-504)
- **What's broken:** When `TriggerDeath` is called, it sets `IsDead = true` and death flags, but doesn't clear `CurrentJob`, `CareerInfo`, or job-related flags like `employed`.
- **Why:** Incomplete death cleanup.
- **Impact:** Dead players may still receive salary ticks if the career system doesn't check `IsDead` before paying. This could also show confusing state in the death screen (showing their job title while dead).
- **Severity:** MEDIUM

### BUG-025: GodMode crimeLord sets wrong field name (GodModeSystem.lua:1768)
- **What's broken:** `lifeState.MobState.rank = "Boss"` sets field `rank` instead of `rankName`.
- **Why:** Typo — should be `rankName`.
- **Impact:** The mob rank display won't update properly when using God Mode's Crime Lord ability. The `serialize` method in MafiaSystem reads `mobState.rankName`, not `mobState.rank`.
- **Severity:** MEDIUM

### BUG-026: GodMode royalDestiny sets country as full name instead of ID (GodModeSystem.lua:1786)
- **What's broken:** `lifeState.RoyalState.country = "United Kingdom"` uses the full name, but the system expects country IDs like "uk".
- **Why:** Inconsistent with InitializeRoyalty which uses `countryData.id`.
- **Impact:** Country-specific features (monarch titles, currency) won't work because `monarchTitles["United Kingdom"]` doesn't exist in the title lookup table. BecomeMonarch would fall back to default "King"/"Queen" instead of the expected localized title.
- **Severity:** MEDIUM

### BUG-027: GodMode presets don't check if Stats table exists (GodModeSystem.lua:862-872)
- **What's broken:** Presets like "perfect" do `lifeState.Stats.Happiness = 100` without checking if `lifeState.Stats` exists.
- **Why:** Assumes Stats table is always initialized.
- **Impact:** If a LifeState object somehow has a nil Stats table (e.g., after faulty deserialization), preset application will crash.
- **Severity:** MEDIUM

### BUG-028: AdvanceAge pension message shows raw number (LifeState.lua:439)
- **What's broken:** `self.PendingFeed = string.format("You received $%s in pension income.", pensionAmount)` — `pensionAmount` is a raw number like 17000, displayed without comma formatting.
- **Why:** No money formatting function used.
- **Impact:** Players see "You received $17000 in pension income" instead of "You received $17,000". Minor UX issue but affects polish.
- **Severity:** MEDIUM

### BUG-029: MafiaSystem uses both onYearPass and onYearPassEnhanced (MafiaSystem.lua:1176 vs 1855)
- **What's broken:** Two yearly update methods exist with different functionality. `onYearPassEnhanced` includes territory income, war ticks, and crew management that `onYearPass` lacks.
- **Why:** Enhanced version was added but original wasn't removed.
- **Impact:** If the caller uses `onYearPass` instead of `onYearPassEnhanced`, mafia members miss territory income, war events, and crew management. Revenue loss for mob players.
- **Severity:** MEDIUM

### BUG-030: GamepassSystem is not a singleton (GamepassSystem.lua)
- **What's broken:** Unlike MafiaSystem and GodModeSystem which return `instance` (singleton), GamepassSystem returns the class. Each `require` gets the class table, but `new()` must be called to get an instance with ownership caches.
- **Why:** Different architectural pattern.
- **Impact:** If multiple modules call `GamepassSystem.new()`, they get separate instances with separate ownership caches. A gamepass verified in one instance won't be cached in another, causing redundant MarketplaceService API calls and potential rate limiting.
- **Severity:** MEDIUM

---

## LOW SEVERITY

### BUG-031: EducationData.Duration initialized to nil (LifeState.lua:52)
- **What's broken:** `Duration = nil` with comment "to prevent divide-by-zero". But nil in a division causes an error, not a graceful fallback.
- **Why:** Comment suggests defensive coding but the defense is incorrect.
- **Impact:** Any code calculating `Progress / Duration` when Duration is nil will error. The Duration IS set before any progress calculation occurs (line 316 sets it to 6), so this is unlikely to trigger but is technically a latent bug.
- **Severity:** LOW

### BUG-032: Inconsistent RNG usage (MafiaSystem.lua throughout)
- **What's broken:** Module declares `local RANDOM = Random.new()` but uses `math.random()` throughout instead (lines 846, 939, 984, etc.).
- **Why:** Forgot to use the module-level Random object.
- **Impact:** `math.random()` uses a shared global seed, while `Random.new()` creates an independent sequence. No gameplay impact but inconsistent seeding behavior.
- **Severity:** LOW

### BUG-033: Combat knockout chance double-boosted by criticals (CombatSystem.lua:596-604)
- **What's broken:** Critical hit bonus is added to knockout chance at line 596 (`critChance = location.critChance + (attack.knockoutBonus or 0)`), and then if a critical hits, knockout chance is multiplied by 1.5x at line 603.
- **Why:** knockoutBonus is applied to critChance (wrong variable) and then critical amplifies knockout. Effectively, knockoutBonus increases crit rate rather than KO rate.
- **Impact:** Attacks with `knockoutBonus` (uppercut, haymaker) get inflated critical rates instead of inflated knockout rates. Uppercut gets +15 crit chance instead of +15 KO chance.
- **Severity:** LOW (balance issue)

### BUG-034: MafiaSystem getAvailableOperations allows one rank above current (MafiaSystem.lua:898)
- **What's broken:** `local rankGate = mobState.rankIndex + 1` allows access to operations one rank above the player's current rank.
- **Why:** Possibly intentional "preview" of next rank operations, but undocumented.
- **Impact:** Associates can access Soldier-level operations, Soldiers can access Capo operations, etc. This makes rank progression feel less meaningful.
- **Severity:** LOW (balance issue)

### BUG-035: CombatSystem defense reduction applied regardless of hit (CombatSystem.lua:786-789)
- **What's broken:** When the player chooses to defend, `oppResult.damage` is reduced by 0.4x at line 787. But this reduction happens before the hit check at line 791. If the opponent misses, the reduction was unnecessary (no damage anyway). If they hit, the reduction is applied correctly.
- **Why:** Code ordering — reduction before hit check.
- **Impact:** No gameplay impact since missed attacks deal 0 damage regardless. But the narrative at line 788 ("Your block absorbed most of the damage") could fire even if the opponent missed, which is narratively incorrect.
- **Severity:** LOW

### BUG-036: ResetForNewLife doesn't reset GodModeState properly (LifeState.lua:3986)
- **What's broken:** `self.FameState = {}`, `self.MobState = {}`, `self.RoyalState = {}` are set to empty tables, losing the initialized defaults from the constructor (lines 131-249). `GodModeState` is not reset at all.
- **Why:** Reset doesn't mirror constructor initialization.
- **Impact:** After a new life, `MobState.inMob` is nil instead of false, `RoyalState.isRoyal` is nil instead of false, etc. Code checking `state.MobState.inMob == false` would get nil, which is falsy but not technically false. GodModeState retains editsThisLife count from previous life.
- **Severity:** LOW

### BUG-037: LifeState constructor uses hardcoded year 2025 (LifeState.lua:28)
- **What's broken:** `self.Year = 2025` is hardcoded.
- **Why:** No dynamic year calculation.
- **Impact:** All new characters start in 2025 regardless of actual date. After years of the game being live, characters will still start in 2025. Minor immersion issue.
- **Severity:** LOW

### BUG-038: TimeMachine rankName not updated correctly for time travel (TimeMachine.lua:469)
- **What's broken:** When time traveling back with 5+ years in mob, `rankName` keeps the current rank name even though `rankIndex` is capped at 2.
- **Why:** Conditional logic only sets "Associate" for <5 years, otherwise keeps current name.
- **Impact:** Display shows "Boss" while mechanical rank is 2 (Soldier level). Confusing but functional since actual rank calculations use rankIndex.
- **Severity:** LOW

---

## RETENTION / PERSONALIZATION / PROGRESSION ISSUES

### RET-001: All playthroughs force high school graduation
- **Source:** LifeStageSystem.lua:177-184, LifeState.lua:375-391
- **Issue:** Multiple redundant safety nets ensure every player gets a high school diploma by age 19 at the latest. There is no way to truly be a dropout, even if the player made choices to drop out or was expelled.
- **Impact:** Undermines player agency. Players who want a "dropout to crime lord" storyline are forced into graduation. Reduces replay variety.

### RET-002: Sobriety system completely non-functional
- **Source:** LifeState.lua:2346-2370 (BUG-001)
- **Issue:** The typo in the sobriety tracking means players who overcome addictions never get sobriety milestones, and the relapse risk calculation errors silently.
- **Impact:** Players who engage with the addiction/recovery gameplay get no feedback or milestones. This is a lost opportunity for meaningful progression.

### RET-003: Inheritance from assets always $0
- **Source:** LifeStageSystem.lua:921-942 (BUG-003)
- **Issue:** Property and vehicle inheritance is always zero due to key casing mismatch.
- **Impact:** Players who build up significant real estate portfolios find that their children inherit nothing. This makes asset accumulation feel pointless for legacy/generational gameplay.

### RET-004: Time travel too generous — preserves end-game jobs at early ages
- **Source:** TimeMachine.lua:618 (BUG-012)
- **Issue:** Going back to age 18 keeps your CEO job and million-dollar salary.
- **Impact:** Removes all challenge from replaying. Players can just time travel back and keep all progression. No reason to actually make good choices since you can rewind with everything.

### RET-005: 3 out of 5 mafia families have broken rank progression (Triad completely broken)
- **Source:** MafiaSystem.lua:1087-1097 (BUG-017)
- **Issue:** Russian and Triad underboss/captain/boss ranks map to "associate" for event eligibility due to case-sensitivity and missing patterns. The Triad Dragon Head (the BOSS) is treated as an associate. Cartel's underboss gets the wrong flag level.
- **Impact:** Players in these families miss out on rank-specific events. Triad is the worst — even reaching the top rank gives you associate-level events. Italian Mafia is the only family with fully working progression, destroying variety and wasting player investment.

### RET-006: Mob state not fully cleaned up on leaving family
- **Source:** MafiaSystem.lua:852-876 (BUG-016)
- **Issue:** Stale data persists after leaving the mob.
- **Impact:** Players may see ghost data from their old family. If they rejoin a different family, old kills/earnings could persist.

### RET-007: Boss Mode gamepass can never be purchased
- **Source:** GamepassSystem.lua:47 (BUG-005)
- **Issue:** Boss Mode has ID 0.
- **Impact:** The entire business empire feature (restaurants, retail, tech startups, etc.) is permanently locked. This is a significant content gate and revenue loss.

### RET-008: Event feed history never serialized to client
- **Source:** LifeState.lua:1432-1434 (BUG-018)
- **Issue:** EventHistory.feed doesn't exist, so client always gets empty event history.
- **Impact:** Any client UI showing "recent events" or "life story so far" will always be empty. Players lose context on what happened in their life.

### PROG-001: God Mode exploit allows unlimited stat manipulation
- **Source:** GodModeSystem.lua (BUG-006)
- **Issue:** No server-side gamepass check on individual edit functions.
- **Impact:** Savvy players can bypass the gamepass requirement. This devalues the God Mode gamepass for legitimate purchasers and breaks competitive aspects.

### PROG-002: Dead players not cleaned up properly
- **Source:** LifeState.lua:490-504 (BUG-024)
- **Issue:** TriggerDeath doesn't clear career state.
- **Impact:** Dead players may continue receiving salary, showing as "employed" on death screen, etc. Confusing state for what should be a clean transition.

---

## SUMMARY

| Severity | Count |
|----------|-------|
| CRITICAL | 8 |
| HIGH | 10 |
| MEDIUM | 12 |
| LOW | 8 |
| **Total** | **38** |

### Top 5 Most Impactful Bugs (by player impact)

1. **BUG-005** — 3 gamepasses permanently unpurchasable (lost revenue + locked content)
2. **BUG-002** — Asset system breaks after new life (core gameplay loop broken)
3. **BUG-001** — Sobriety system completely non-functional (entire feature dead)
4. **BUG-003** — Inheritance always $0 from assets (generational gameplay broken)
5. **BUG-006** — God Mode exploitable without gamepass (economy exploit)

### Top 5 Easiest Fixes

1. **BUG-001** — Fix typo: `yearssSober` → `yearsSober` (1 character)
2. **BUG-002** — Fix casing: `properties` → `Properties`, etc. (3 words)
3. **BUG-008/009** — Remove erroneous `= true` assignments (2 lines)
4. **BUG-003** — Fix casing in calculateInheritance (2 words)
5. **BUG-025** — Fix field name: `rank` → `rankName` (1 word)
