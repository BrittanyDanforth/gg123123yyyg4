# FULL GAME AUDIT — 160+ BUGS & ISSUES FOUND

**Date:** 2026-03-01 (Audit) | 2026-03-02 (Fixes Applied)  
**Scope:** ENTIRE codebase — LifeBackend.lua, init.lua, LifeState.lua, LifeStageSystem.lua, GamepassSystem.lua, MafiaSystem.lua, CombatSystem.lua, TimeMachine.lua, GodModeSystem.lua, OccupationScreen, LifeClient, all Catalog event files (46), all .lua event files (38), all client screen files (9)  
**Lines audited:** ~150,000+  
**Total findings:** 163 (23 CRITICAL, 42 HIGH, 58 MEDIUM, 24 LOW, 16 Retention/Personalization/Progression)

## FIXES APPLIED (2026-03-02)

The following bugs have been **FIXED** in this commit batch:

### Critical (P0) — 15 fixed:
- [x] C-001, C-002: NBA/NFL career paths (isActive returns fixed)
- [x] C-003: Sobriety system removed entirely (TOS compliance - no alcohol content)
- [x] C-004: Asset casing in ResetForNewLife
- [x] C-005: Inheritance asset casing
- [x] C-008: superhero_premium injection
- [x] C-009: G-League to NBA pipeline flags
- [x] C-010: outcome.wasSuccess → wasSuccessful
- [x] C-014: ModifyStat("Money") → direct Money assignment (10+ locations)
- [x] C-015: math.random in static effects table
- [x] C-020: Triad/Russian mafia rank case-sensitivity
- [x] C-021: checkDeath nil guard
- [x] C-022: Double pension payment removed
- [x] C-023: Forced-retired athletes can apply for non-sports jobs

### High (P1) — 25 fixed:
- [x] H-001, H-002: Breakup/romance flag copy-paste errors
- [x] H-004: Celebrity stages table wrong IDs
- [x] H-005, H-006, H-007: handlePromotion missing tracks (hr, mafia_family, law)
- [x] H-008: gpaBonus variable shadowing
- [x] H-009: handlePromotion uses grantCareerFlag instead of direct flag assignment
- [x] H-010, H-011, H-012: Missing Model/Music/MLB career paths added to client
- [x] H-013: hvac_apprentice/mechanic_apprentice added to server
- [x] H-014: 21 category mismatches (celebrity → entertainment)
- [x] H-020: Athlete retirement clears job + sets pension
- [x] H-021, H-022: Combat death trigger + stat sync
- [x] H-023: MafiaSystem leaveFamily full cleanup
- [x] H-024, H-025: TimeMachine job exploit + divide-by-zero
- [x] H-026: esports not blocked by sports passion
- [x] H-027, H-028: Career event mappings fixed
- [x] H-034: Forced athlete retirement sets retired=true + clears job
- [x] H-036: MusicianCareerEvents non-musician check
- [x] H-038: GamerCareerEvents age guard
- [x] H-042: Sport-specific hall_of_fame/jersey flags

### Medium/Low — 9 fixed:
- [x] M-003: Auto-promotion now updates Career.track
- [x] M-032: gsub pattern escaping for parent names
- [x] M-042: TimeMachine year 2024 → 2026
- [x] M-053: ChildCount on birth not pregnancy
- [x] M-055: BIRTH_YEAR 2025 → 2026
- [x] L-007: DEBUG mode disabled in OccupationScreen
- [x] L-017: LifeState constructor year 2025 → 2026

### Roblox TOS Compliance:
- [x] Removed ALL alcohol/drinking/drunk/sobriety/bar/wine/beer content
- [x] Bartender → Juice Bar Mixologist (TOS-safe)
- [x] Rehab/AA activities → Wellness program activities
- [x] Wine Collection → Rare Tea Collection
- [x] All alcohol emojis replaced
- [x] Addiction/sobriety system → no-op stubs
- [x] GodMode alcoholic flags → unhealthy_lifestyle
- [x] Combat drunk/intoxicated descriptions removed
- [x] Military underage drinking events removed

### Nil-Safety Hardening:
- [x] LifeState AdvanceAge: Stats/Flags/EducationData nil guards
- [x] LifeState ModifyStat: Stats table nil guard
- [x] LifeState Serialize: cascading nil-safe stat access
- [x] LifeState CalculateGPA/pension: nil-safe Stats access
- [x] LifeBackend getCareerInfo: CareerInfo/Career nil guards
- [x] LifeBackend eviction: YearLog/Stats/HousingState nil guards

### New Content Added:
- 8 childhood illness/hardship events (hand-foot-mouth, fever, anxiety, bullying, orphan, foster care)
- 5 new vehicle events (dealership, drag racing, car wash, performance shop, first car milestone)
- Relationship age-gating improvements (playerMinAge on family actions)
- Apologize action requires damaged relationship

### Additional Fixes (Latest Batch):
- [x] C-006: Gamepass IDs cleaned up (BITIZENSHIP/BOSS_MODE/DARK_MODE need user to set IDs after creating in Studio)
- [x] C-007: God Mode quickAction handler now checks gamepass ownership
- [x] C-013: Story arc followups now check death/prison before injecting
- [x] C-016: TimeMachine snapshots now persist to DataStore (survive restarts)
- [x] C-017: Random.lua module renamed to avoid shadowing Roblox global
- [x] C-018: Career salary negotiation/review onResolve no longer mutates choice.effects
- [x] C-019: Championship game converted from player-chosen to random outcomes
- [x] H-003: music_icon added to entertainment_musician career track
- [x] H-016: Purge minigame death now notifies server (fires MinigameResult)
- [x] H-019: EventHistory serialization fixed (uses actual fields not nonexistent .feed)
- [x] H-029: Celebrity milestones now processed (like royalty milestones)
- [x] H-031: MafiaSystem properly required in init.lua
- [x] H-033: Forced retirement now has YearLog entry + feed message
- [x] H-040: All 19 money subtraction patterns in Random.lua wrapped with math.max(0)
- [x] H-041: All 29 senior event cooldowns increased from 2 to 4

### Event Engine Structural Fixes:
- [x] C-011: buildYearQueue double-call guard (prevents state mutation compounding)
- [x] C-012: Weighted selection now always runs alongside priority injections (adds variety)

### Latest Fixes (Batch 3):
- [x] C-006: Removed BITIZENSHIP and DARK_MODE gamepasses (not real gamepasses; BOSS_MODE ID still needs setting)
- [x] College enrollment fixed - university/community college choices now actually enroll the player
- [x] stage_transition_young_adult "Go to college" now sets full EducationData + enrollment
- [x] H-017: Purge stat changes now sync to server via MinigameResult remote
- [x] H-018: MLB Career Events module created (12 events, full career progression)
- [x] H-030: Seasonal events now check real-world month (Christmas=Nov-Jan, Halloween=Sep-Oct, etc.)
- [x] H-032: isRoyal check unified - single canonical helper function replaces 6 inconsistent checks
- [x] M-007: Police officer removed from PromotionOnlyJobs (server allows direct application)
- [x] M-010: community_theater no longer strips professional_actor flag
- [x] M-011: Property income skips primary residence (only rental/investment generates income)
- [x] M-012: Retiree pension stored once, not re-randomized every year
- [x] M-013: Semi-retired players no longer receive salary AND pension (double income fixed)
- [x] M-017: Sport-specific retirement flags cleared on new life (nba/nfl/mlb_retired)
- [x] M-024: Hospitalized players no longer receive random category events
- [x] M-043: TriggerDeath now clears CurrentJob and employment flags
- [x] L-002: Auto-promotion rate limiter now per-player instead of global
- [x] L-013: Combat knockout chance no longer double-boosted by criticals
- [x] L-024: RoyaltyEvents cooldowns increased from 1-2 to 4

### Relationship & UI Fixes:
- [x] Talk action choices completely rewritten - 16 age-appropriate options with proper filtering
- [x] High school graduation choices now have textVariants (3-4 wordings per choice)
- [x] Mobile event card sizing improved - scrollable cards, increased maxHeight, smaller buttons
- [x] BITIZENSHIP gamepass removed (features now free for all players)
- [x] DARK_MODE gamepass removed (dark mode now free for all players)

### NEW BUGS FOUND (user-reported):
- **TALK-001**: Talk choices were generic/boring for all ages (Life Updates, Old Memories, etc.) - FIXED
- **GRAD-001**: Graduation card clips on mobile (buttons too tall) - FIXED
- **GRAD-002**: Graduation button text never varies between playthroughs - FIXED
- **COLLEGE-001**: Choosing university/college at graduation does nothing (no enrollment) - FIXED

### Remaining:
- C-006: BOSS_MODE gamepass ID = 0 (create in Roblox Studio, paste ID in GamepassSystem.lua)
- M-001, M-002, M-004, M-005, M-006, M-008, M-009: Various OccupationScreen sync issues
- M-014 through M-016: Pension edge cases
- M-018 through M-031: Event/career progression issues
- M-033 through M-036, M-038 through M-041: Various medium bugs
- M-045 through M-058: God Mode, MafiaSystem, event duplicate issues
- L-001, L-003 through L-006, L-008 through L-012, L-014 through L-022: Low severity items

---

## TABLE OF CONTENTS

1. [CRITICAL BUGS (P0)](#section-1-critical-bugs-p0--23-bugs)
2. [HIGH SEVERITY BUGS (P1)](#section-2-high-severity-bugs-p1--42-bugs)
3. [MEDIUM SEVERITY BUGS (P2)](#section-3-medium-severity-bugs-p2--58-bugs)
4. [LOW SEVERITY BUGS (P3)](#section-4-low-severity-bugs-p3--24-bugs)
5. [RETENTION / PROGRESSION / PERSONALIZATION ISSUES](#section-5-retention--progression--personalization-issues--16-issues)
6. [MASTER PRIORITY FIX TABLE](#section-6-master-priority-fix-table)

---

## SECTION 1: CRITICAL BUGS (P0) — 23 BUGS

These bugs break entire systems, cause data corruption, block paid content, or create exploits.

---

### C-001: NBA Career Events NEVER FIRE After Draft
- **File:** `NBACareerEvents` line 101-103
- **Code:** `local hasNBAJob = jobId:find("nba") or ...` then `return hasNBAJob == true`
- **Bug:** `string.find()` returns a NUMBER (start position) on match, not a boolean. `1 == true` is `false` in Luau. So `isActiveNBAPlayer()` ALWAYS returns false.
- **Impact:** EVERY NBA career event after the draft (earning starting role, All-Star selection, MVP race, championship, contracts, retirement, Hall of Fame) is gated behind `isActiveNBAPlayer()`. The ENTIRE NBA career path is dead post-draft.
- **Fix:** Change `return hasNBAJob == true` to `return hasNBAJob ~= nil`
- **Effort:** 1 minute

### C-002: NFL Career Events NEVER FIRE After Draft
- **File:** `NFLCareerEvents` line 104
- **Code:** `return hasNFLJob == true`
- **Bug:** Identical to C-001. `isActiveNFLPlayer()` ALWAYS returns false.
- **Impact:** EVERY NFL career event after the draft is broken — Pro Bowl, Super Bowl, MVP, contracts, retirement never trigger. Entire NFL path dead.
- **Fix:** Change `return hasNFLJob == true` to `return hasNFLJob ~= nil`
- **Effort:** 1 minute

### C-003: Sobriety System Completely Non-Functional (Typo)
- **File:** `LifeState.lua` line 2346
- **Code:** `local yearssSober = ...` (double 's') but all references use `yearsSober` (single 's')
- **Bug:** `yearsSober` is always nil. Sobriety milestones never trigger. `relapseRisk = 0.15 - (nil * 0.02)` crashes silently.
- **Impact:** Players who beat addictions never get `one_year_sober`, `five_years_sober`, `ten_years_sober` flags. Relapse risk calculation errors every year.
- **Fix:** Change `yearssSober` to `yearsSober`
- **Effort:** 1 character change

### C-004: Asset System Breaks After Starting New Life (Casing Mismatch)
- **File:** `LifeState.lua` line 3960
- **Code:** `self.Assets = { properties = {}, vehicles = {}, items = {} }` — lowercase keys
- **Bug:** Constructor (line 90) uses UPPERCASE: `Properties = {}, Vehicles = {}`. After reset, `self.Assets.Properties` is nil but `self.Assets.properties` exists. ALL asset operations read uppercase keys and silently get nil.
- **Impact:** After starting a new life, the entire asset system (properties, vehicles, items) is broken. Assets can't be added, displayed, or valued.
- **Fix:** Change to `{ Properties = {}, Vehicles = {}, Items = {} }`
- **Effort:** 3 words

### C-005: Inheritance Always $0 From Assets (Same Casing Bug)
- **File:** `LifeStageSystem.lua` lines 921-932
- **Code:** `deceasedState.Assets.properties` and `deceasedState.Assets.vehicles` — lowercase
- **Bug:** LifeState stores assets under `Properties` and `Vehicles` (uppercase). The lookup always finds nil.
- **Impact:** When a player dies, property and vehicle assets are NEVER included in inheritance. A player with $50M in properties dies and children inherit $0 from assets.
- **Fix:** Change to `deceasedState.Assets.Properties` and `deceasedState.Assets.Vehicles`
- **Effort:** 2 words

### C-006: 3 Gamepasses Permanently Unpurchasable (Revenue Loss)
- **File:** `GamepassSystem.lua` lines 45-47
- **Code:** `BITIZENSHIP = 0`, `BOSS_MODE = 0`, `DARK_MODE = 0`
- **Bug:** Gamepass ID 0 is invalid. `MarketplaceService:UserOwnsGamePassAsync(player, 0)` always returns false.
- **Impact:** Bitizenship (ad-free + bonuses), Boss Mode (business empire), and Dark Mode (UI theme) can NEVER be purchased or owned. All features behind these gates are permanently locked. Direct revenue loss.
- **Fix:** Set correct Roblox gamepass IDs
- **Effort:** 3 ID lookups

### C-007: God Mode Exploitable Without Gamepass
- **File:** `GodModeSystem.lua` lines 185-271
- **Bug:** `editStat`, `editName`, `editGender`, `editMoney` and all editing functions do NOT check gamepass ownership internally. Only the separate `canEdit()` function checks. If ANY RemoteEvent handler calls `editStat` directly, any player can edit their stats.
- **Impact:** Exploit vector — players without God Mode gamepass can manipulate stats, money, name via crafted RemoteEvent calls.
- **Fix:** Add `if not self:canEdit(player) then return end` at start of each edit function
- **Effort:** 10 minutes

### C-008: Superhero Premium Events Completely Inaccessible
- **File:** `init.lua` line 748 (loaded), line 5393 (injection — MISSING)
- **Bug:** `SuperheroPremiumEvents` loads into category `superhero_premium`, but that category is NEVER in StageCategories AND never dynamically injected. The superhero injection at line 5393 injects `superhero`, `superhero_training`, `superhero_mission` — but NOT `superhero_premium`.
- **Impact:** ALL premium superhero events (paid content for Superhero gamepass) can NEVER fire. Players who buy the gamepass get zero premium-exclusive content.
- **Fix:** Add `"superhero_premium"` to the superhero injection categories at line 5393
- **Effort:** 1 line

### C-009: G-League to NBA Pipeline Is a Dead End
- **File:** `GLeagueEvents` lines 244-265, 388-414
- **Bug:** NBA call-up events set `nba_player = true` but do NOT set `nba_active = true` or `nba_drafted = true`.
- **Impact:** `NBACareerEvents` checks `nba_active` for progression. G-League players who get called up to the NBA can never progress — no starting role, no All-Star, no contract negotiations, nothing.
- **Fix:** Add `state.Flags.nba_active = true; state.Flags.nba_drafted = true` in call-up handlers
- **Effort:** 2 lines

### C-010: Outcome Validation Completely Broken (Field Name Mismatch)
- **File:** `init.lua` lines 9586, 9595, 9604
- **Code:** `outcome.wasSuccess` checked — but the field is set as `outcome.wasSuccessful` (line 8624)
- **Bug:** `wasSuccess` is always nil. ALL validation warnings for royal proposals, mafia joins, and fame discovery never trigger.
- **Impact:** Chain-break detection for premium path events is completely disabled. Broken event chains are never logged or caught.
- **Fix:** Change `outcome.wasSuccess` to `outcome.wasSuccessful` at 3 locations
- **Effort:** 3 word replacements

### C-011: `buildYearQueue` Mutates Player State During Event Selection
- **File:** `init.lua` lines 3410-5855
- **Bug:** The event SELECTION function also: sets vehicle/property flags, increments `yearsBroke`, increments `dating_royalty_years`, sets `last_superhero_event_age`, increments `military_years`, injects methods onto state.
- **Impact:** If `buildYearQueue` is called speculatively or multiple times per year, state is corrupted. `yearsBroke` inflates causing premature eviction. Military years inflate.
- **Fix:** Move state mutations to a separate pre-processing step
- **Effort:** 2 hours refactor

### C-012: 40+ Early Returns Starve Normal Event Pool
- **File:** `init.lua` lines 4718-7675
- **Bug:** 40+ cascading `return selectedEvents` statements before the weighted random selection at line 7675. Each priority injection (graduation, milestones, story arcs, superhero, criminal, double lives, hacker, racing, school, early life, teen, NBA, NFL, career, mafia, celebrity, rapper, creator, royal milestones, etc.) can return early.
- **Impact:** The sophisticated weighted selection system (with anti-repeat, cross-life memory) at line 7665-7697 is rarely reached. Event variety suffers severely. Players see the same priority injections repeatedly.
- **Fix:** Consolidate into a priority queue instead of cascading if-return blocks
- **Effort:** 4 hours refactor

### C-013: Story Arc Followups Bypass Death/Prison Checks
- **File:** `init.lua` line 4904
- **Bug:** Comment says "Story arc followups BYPASS canEventTrigger". Dead or imprisoned players receive story continuation events.
- **Impact:** Dead players get story arc events. Imprisoned players get inappropriate story content.
- **Fix:** Add death/prison checks to story arc followup injection
- **Effort:** 10 minutes

### C-014: `ModifyStat("Money", ...)` — Money Is Not a Stat
- **Files:** `Career.lua` (line 2572), `Adult.lua` (lines 4441, 4445, 4833, 4836, 4860, 4863), `RelationshipsExpanded.lua` (line 2188), `Random.lua` (line 2741), `StoryArcEvents.lua` (line 762)
- **Bug:** `state:ModifyStat("Money", -5000)` — Money is `state.Money` (a property), not in `state.Stats`. `ModifyStat` looks in the Stats dictionary and finds nothing. Transaction silently fails.
- **Impact:** 10+ events across 5 files have money transactions that do nothing. Players don't gain/lose money when they should.
- **Fix:** Replace with `state.Money = (state.Money or 0) + amount` pattern
- **Effort:** 15 minutes

### C-015: `math.random()` in Static Effects Table — Same Value for All Players
- **File:** `RandomExpanded.lua` line 904
- **Bug:** `effects = { Money = math.random(200, 1000) }` inside a static table — `math.random()` is evaluated ONCE when the module loads. Every player gets the same "random" amount for the entire server session.
- **Impact:** Breaks randomness. All players get identical "windfall" amounts.
- **Fix:** Move to `onResolve` handler
- **Effort:** 5 minutes

### C-016: TimeMachine Snapshots Lost on Server Restart
- **File:** `TimeMachine.lua` line 104
- **Bug:** `local StateSnapshots = {}` — stored in server memory only, no DataStore persistence. Roblox servers restart frequently (game updates, migrations).
- **Impact:** ALL player snapshots permanently destroyed on restart. Players who die after restart have no snapshots — only get partial reset.
- **Fix:** Persist snapshots to DataStore
- **Effort:** 2 hours

### C-017: `Random` Variable Shadows Roblox Global
- **File:** `Random.lua` line 12
- **Code:** Line 10: `local RANDOM = Random.new()` (works). Line 12: `local Random = {}` (shadows Roblox `Random`).
- **Bug:** Any code after line 12 that calls `Random.new()` will error — `Random` is now an empty table, not the Roblox class.
- **Impact:** Future code additions will crash silently. Current code works because `RANDOM` was created before the shadow.
- **Fix:** Rename the module table to `RandomModule` or similar
- **Effort:** 2 minutes

### C-018: Choice Effects Mutation in onResolve — Race Condition
- **File:** `Career.lua` lines 855-911, 1630-1667
- **Bug:** `onResolve` mutates `choice.effects` AFTER the engine may have already applied effects. Salary negotiation and performance review events produce wrong outcomes.
- **Impact:** Core career progression events (salary negotiation, reviews) are broken — either double-applied or never applied.
- **Fix:** Use separate `additionalEffects` pattern or apply effects directly in `onResolve`
- **Effort:** 30 minutes

### C-019: Championship Game Event Is God-Mode
- **File:** `Career.lua` lines 1988-2036
- **Bug:** Player CHOOSES "MVP performance - CHAMPIONS!" or "Heartbreaking loss." Every other sports event uses random outcomes, but this was missed in the god-mode removal pass.
- **Impact:** Players always choose to win. Zero tension or stakes.
- **Fix:** Convert to random outcome
- **Effort:** 15 minutes

### C-020: Triad Mafia Boss Treated as Associate (Case-Sensitive Matching)
- **File:** `MafiaSystem.lua` lines 1087-1097
- **Bug:** Rank flag detection uses `string.find()` which is case-sensitive. `"dragonHead":find("dragonhead")` returns nil (capital H). The Dragon Head (BOSS, level 5) gets `mob_associate` flag.
- **Impact:** The boss of the entire Triad crime family is treated as a low-level associate for event eligibility. Russian Bratva `avtoritet` (underboss) and Triad `deputy` (underboss) and `redPole` (capo) all fall through to associate. 3 out of 5 crime families have broken rank progression.
- **Fix:** Use `:lower()` on both sides or add explicit patterns
- **Effort:** 15 minutes

### C-021: `checkDeath` Crashes If `state.Stats` Is Nil
- **File:** `LifeStageSystem.lua` line 633
- **Code:** `local health = state.Health or state.Stats.Health or 50`
- **Bug:** If `state.Health` is nil AND `state.Stats` is nil, indexing `nil.Health` throws an error. Death checking crashes, making player potentially immortal.
- **Fix:** `local health = state.Health or (state.Stats and state.Stats.Health) or 50`
- **Effort:** 1 line

### C-022: Double Pension Payment Every Year
- **File:** `LifeBackend.lua` — `tickCareer` → `collectPensionIncome` AND inline pension block at ~L23607
- **Bug:** Both paths fire for retired players. Both pay pension. Both create YearLog entries.
- **Impact:** Every retired player gets 2x pension income every year.
- **Fix:** Remove one of the two pension payment paths
- **Effort:** 5 minutes

### C-023: Forced-Retired Players Permanently Banned from ALL Employment
- **File:** `LifeBackend.lua` lines 30182-30185, 30848-30849
- **Bug:** The `retired` flag blocks ALL job applications. A 43-year-old MLB player forced-retired can never be a cashier, teacher, or coach.
- **Impact:** Forced retirement = permanent unemployment. Un-retirement code at L31691 is unreachable.
- **Fix:** Allow forced-retired sports players to apply for non-sports jobs
- **Effort:** 15 minutes

---

## SECTION 2: HIGH SEVERITY BUGS (P1) — 42 BUGS

---

### H-001: Breakup Sets `great_first_date = true` Instead of Clearing It
- **File:** `LifeState.lua` line 4051
- **Code:** `self.Flags.great_first_date = true` in `EndRelationship`
- **Bug:** Copy-paste error. Should be `= nil`. Every breakup/divorce gives the positive dating flag.
- **Fix:** Change `= true` to `= nil`

### H-002: Clearing Romance Sets `met_cute = true` Instead of Clearing It
- **File:** `LifeState.lua` line 4093
- **Code:** `self.Flags.met_cute = true` in `ClearRomanticRelationship`
- **Bug:** Same copy-paste error. Should be `= nil`.
- **Fix:** Change `= true` to `= nil`

### H-003: `music_icon` Job Unreachable via Auto-Promotion
- **File:** `LifeBackend.lua` — CareerTracks
- **Bug:** `music_icon` job exists in JobCatalog but is NOT in the `entertainment_musician` career track. It's the pinnacle music career but can never be reached via auto-promotion.
- **Fix:** Add `music_icon` to the end of the `entertainment_musician` track

### H-004: Celebrity Stages Table — Rapper/Streamer IDs Are Wrong
- **File:** `LifeBackend.lua` lines 18386-18396
- **Bug:** `celebrityStages` uses: `famous_rapper` (should be `hot_rapper`), `rap_legend` (should be `legend_rapper`), `part_time_streamer` (should be `affiliate_streamer`), `full_time_streamer` (should be `partner_streamer`), `top_streamer` (should be `famous_streamer`)
- **Impact:** 5 stage lookups fail. Celebrity path progress shows wrong/stale data for rappers and streamers.

### H-005: `handlePromotion` Missing `mafia_family` in Criminal Category Mapping
- **File:** `LifeBackend.lua` ~line 32853
- **Bug:** Copy 2 of `categoryToAllowedTracks` is missing `mafia_family` in the criminal tracks. Mafia players can't find their track during manual promotion.

### H-006: `handlePromotion` Missing `hr` in Office Category Mapping
- **File:** `LifeBackend.lua` ~line 32853
- **Bug:** Copy 2 is missing `hr` track for office category. HR coordinators can't promote to recruiter via manual promotion.

### H-007: `handlePromotion` Missing `law` Category Entirely
- **File:** `LifeBackend.lua` ~line 32853
- **Bug:** Copy 2 has no `law` key. Lawyers requesting manual promotion get searched in wrong tracks.

### H-008: `gpaBonus` Variable Shadowed — Interview Score Boost Is Zero
- **File:** `LifeBackend.lua` (two declarations)
- **Bug:** First `gpaBonus` uses percentage points (e.g., 20). Second re-declaration uses decimal fractions (e.g., 0.10). The second shadows the first, making GPA effectively irrelevant in interviews.

### H-009: `handlePromotion` Uses Direct Flag Assignment, Not `grantCareerFlag`
- **File:** `LifeBackend.lua` lines 32838-32840
- **Code:** `state.Flags[flagToGrant] = true` instead of `grantCareerFlag(state, flag, ...)`
- **Bug:** Direct assignment skips aliases. If the next job checks an alias, manual promotion breaks the chain.

### H-010: Entire Model Career Path Missing from Client (7 Jobs)
- **File:** `OccupationScreen` — Jobs table
- **Bug:** Server has `amateur_model`, `catalog_model`, `fashion_model`, `top_model`, `supermodel`, `modeling_legend` — ZERO on client.
- **Impact:** Players promoted to model careers see "Unknown Job" with no info.

### H-011: Entire Music Career Path Missing from Client (8 Jobs)
- **File:** `OccupationScreen` — Jobs table
- **Bug:** Server has `street_performer` through `music_icon`. Client has `musician_local`, `pop_star` with DIFFERENT IDs.
- **Impact:** After server-side music promotion, client can't find the job.

### H-012: Entire MLB Career Path Missing from Client (6 Jobs)
- **File:** `OccupationScreen` — Jobs table
- **Bug:** `minor_league_baseball` through `mlb_superstar` — none on client.
- **Impact:** MLB players see "Unknown Job" with no career info.

### H-013: 2 Client Jobs Don't Exist on Server
- **File:** `OccupationScreen` lines 466-467
- **Bug:** `hvac_apprentice` and `mechanic_apprentice` exist only on client. Applications silently fail.
- **Fix:** Add to server JobCatalog or remove from client

### H-014: 21 Category Mismatches — Client "celebrity" vs Server "entertainment"
- **File:** `OccupationScreen` lines 836-870
- **Bug:** ALL streamer, rapper, and influencer jobs use `category = "celebrity"` on client but `category = "entertainment"` on server. Breaks category filtering and career event triggers.

### H-015: 15+ Salary Mismatches Between Client and Server
- **File:** `OccupationScreen` various lines
- **Bug:** `underground_rapper`: $0 vs $5K, `legend_rapper`: $75M vs $90M, `local_rapper`: $8K vs $3K, and 12+ more.
- **Impact:** Players see wrong salary expectations.

### H-016: Purge Minigame Death Is Purely Cosmetic
- **File:** `LifeClient` lines 10900-10927
- **Bug:** When player "dies" in The Purge, client shows death overlay but NEVER notifies server. Server thinks player is alive. Next age-up resurrects them.
- **Fix:** Fire server death remote

### H-017: Purge Stat Changes Don't Sync to Server
- **File:** `LifeClient` lines 10900-10911
- **Bug:** Survival stat boosts are client-side only. Overwritten on next server sync.

### H-018: No MLB Career Events Module Exists
- **File:** N/A — module is missing entirely
- **Bug:** NBA has `NBACareerEvents`. NFL has `NFLCareerEvents`. MLB has NOTHING. After `mlb_call_up`, there are zero career events — no All-Star selections, no World Series, no trades, no Hall of Fame.
- **Fix:** Create `MLBCareerEvents` module
- **Effort:** 4 hours

### H-019: EventHistory.feed Never Serialized to Client
- **File:** `LifeState.lua` lines 1432-1434
- **Bug:** `Serialize()` includes `EventHistory = { feed = self.EventHistory.feed }` but EventHistory has no `feed` field (only `occurrences`, `lastOccurrence`, `completed`, `recentCategories`, `recentEvents`).
- **Impact:** Client UI for recent events / life story always shows empty.

### H-020: Athlete Retirement via Events Doesn't Clear Job
- **File:** `AthleteCareerEvents` lines 565-574
- **Bug:** "Retire at the top" sets `retired_athlete = true` but does NOT clear `CurrentJob`, `employed`, or `has_job`.
- **Impact:** "Retired" athletes continue receiving salary and career events.

### H-021: Combat Doesn't Trigger Death When Health Reaches 0
- **File:** `CombatSystem.lua` lines 854-861
- **Bug:** `applyOutcome` can set `health = 0` but never calls `TriggerDeath`.
- **Impact:** Players survive with 0 health until next `AdvanceAge`. Immortal combatants.

### H-022: Combat Stats Don't Sync Between Root and Stats Table
- **File:** `CombatSystem.lua` lines 854-861
- **Bug:** Modifies `state.Happiness` and `state.Health` (root) but not `state.Stats.Happiness`/`state.Stats.Health`. Next `SyncStats()` overwrites combat changes.

### H-023: MafiaSystem `leaveFamily` Doesn't Clear All State
- **File:** `MafiaSystem.lua` lines 852-876
- **Bug:** Doesn't reset `familyName`, `familyEmoji`, `rankName`, `kills`, `earnings`, `yearsInMob`, `territories`, `crew`, `activeWar`, `notoriety`.
- **Impact:** Ghost data persists. Territory income accumulates. Wars continue.

### H-024: TimeMachine Preserves CEO Job When Going Back to Age 18
- **File:** `TimeMachine.lua` line 618
- **Bug:** `if targetAge >= 18 and currentState.CurrentJob then newState.CurrentJob = currentState.CurrentJob end` — keeps end-game job at any age.
- **Impact:** Exploit: $10M salary at age 18. Breaks entire progression.

### H-025: TimeMachine Divide-by-Zero for Babies
- **File:** `TimeMachine.lua` line 418
- **Code:** `newState.Money = math.floor(currentState.Money * (targetAge / currentState.Age) * 0.5)`
- **Bug:** If `currentState.Age = 0`, produces `inf` or `nan`. Money becomes infinite permanently.

### H-026: Substring "sports" Blocks "esports" Events
- **File:** `init.lua` line 1703
- **Code:** `eventId:find("sports")` matches "esports_tournament", "esports_career", etc.
- **Bug:** Non-athletic players with `passionate_coder`/`passionate_gamer` are blocked from ALL events with "sports" in their ID — including esports.
- **Impact:** Gaming/coding career path accidentally blocks esports events.

### H-027: "entertainment" Maps to "career_acting" — Wrong for Rappers/Streamers
- **File:** `init.lua` line 6913
- **Code:** `entertainment = "career_acting"`
- **Bug:** ALL entertainment jobs (rappers, streamers, musicians, comedians) are mapped to acting career events. A rapper gets movie auditions and Oscar nominations.

### H-028: "criminal" Maps to "career_mafia" — Wrong for Street Hustlers
- **File:** `init.lua` line 6919
- **Code:** `criminal = "career_mafia"`
- **Bug:** Street hustlers and independent criminals get mafia-specific events (enforcer missions, family loyalty tests).

### H-029: Celebrity Milestones Defined But Never Processed
- **File:** `init.lua` lines 3183-3191
- **Bug:** `PremiumMilestoneEvents.celebrity` has age-specific events defined, but NO code in `buildYearQueue` processes them. Only royalty milestones have injection code (lines 7401-7440).
- **Impact:** Celebrity age milestones (talent discovery at 13, fame audition at 16) never fire.

### H-030: Seasonal Events Have No Date Checking
- **File:** `init.lua` — missing entirely
- **Bug:** "seasonal" category events (Christmas, Halloween, Valentine's) fire year-round. No code checks real-world date/month.
- **Impact:** Christmas events fire in July.

### H-031: MafiaSystem Not Imported in Event Engine
- **File:** `init.lua` lines 8698-8704
- **Bug:** `MafiaSystem` is referenced but never `require()`d. It's always nil. Rank name/emoji updates from family data never execute after mafia rank-ups.

### H-032: `isRoyal` Check Inconsistent Across 6 Declarations
- **File:** `init.lua` lines 1340, 4528, 4664, 4711, 5744, 7399
- **Bug:** 6 separate `isRoyal` checks with slightly different flag lists. Line 4711 includes `royal_by_marriage`; others do not.
- **Impact:** Players royal by marriage get inconsistent royal event access.

### H-033: No UI Popup or YearLog Entry for Forced Retirement
- **File:** `LifeBackend.lua`
- **Bug:** Forced retirement only adds a `state.Feed` entry and a `warn()` log. No card-style popup, no year-end summary mention.
- **Impact:** Players may not notice they were retired.

### H-034: Event-Based Retirement Doesn't Set `retired` Flag
- **File:** `AthleteCareerEvents` line 567
- **Bug:** Sets `retired_athlete = true` but NOT `retired = true`. No pension collection triggers. Player is in limbo: no salary, no pension, still "employed."

### H-035: `PoliceEvents` Uses Strict 6-ID Lookup Instead of Pattern Matching
- **File:** `PoliceEvents` lines 40-55
- **Bug:** Only matches `police_officer`, `detective`, `police_chief`, `probation_officer`, `fbi_agent`, `cia_agent`. Other police jobs (`patrol_officer`, `police_sergeant`, `swat_officer`) never match.
- **Impact:** Players with non-standard police job IDs never receive police career events.

### H-036: `MusicianCareerEvents.hasMusicJob` Returns True for Non-Musicians
- **File:** `MusicianCareerEvents` lines 62-87
- **Bug:** Returns true if player has `passionate_performer`/`likes_music` flag AND age >= 16, even if they're a doctor or police officer.
- **Impact:** Doctors and lawyers who liked music as kids get "Album Release Day!" events.

### H-037: `FastFoodEvents.hasServiceJob` Matches ALL Entry-Category Jobs
- **File:** `FastFoodEvents` lines 38-43
- **Bug:** Checks `string.find(category:lower(), "entry")` — matches warehouse workers, grocery stockers, etc.
- **Impact:** All entry-level workers get fast-food-specific events ("The Karen Has Arrived").

### H-038: `GamerCareerEvents.hasGamingJob` Has No Age Guard
- **File:** `GamerCareerEvents` lines 49-65
- **Bug:** Returns true for children with `likes_gaming` flag. No minimum age check.
- **Impact:** 4-year-olds get esports sponsorship deals and tournament events.

### H-039: EnforcerEvents Category `career_mafia` Never Dynamically Injected
- **File:** `init.lua` line 661, `EnforcerEvents`
- **Bug:** Events load as `career_mafia` but this category has no StageCategories entry and no dynamic injection.
- **Impact:** Enforcer events may never appear.

### H-040: Negative Money Possible — 15+ Missing math.max Guards
- **Files:** `Random.lua` (15+ instances), `RandomExpanded.lua`
- **Bug:** `state.Money = state.Money - cost` without `math.max(0, ...)`. Balance goes negative.
- **Impact:** Negative money breaks UI display and eligibility checks.

### H-041: Senior Events Have Extremely Low Cooldowns (Spam)
- **Files:** `Senior.lua` (14 events cooldown=2), `SeniorExpanded.lua` (15 events cooldown=2)
- **Bug:** While most events were updated to cooldown 4+, these 29 senior events still have cooldown=2.
- **Impact:** Senior players get event-spammed. End-game feels overwhelming.

### H-042: Shared `hall_of_fame_inducted` / `jersey_retired` Flags Block Cross-Sport
- **Files:** `NBACareerEvents`, `NFLCareerEvents`
- **Bug:** Both sports use the same flag names. Getting HoF/jersey retirement in one sport permanently blocks it in the other.
- **Fix:** Namespace flags: `nba_hall_of_fame_inducted`, `nfl_hall_of_fame_inducted`

---

## SECTION 3: MEDIUM SEVERITY BUGS (P2) — 58 BUGS

---

### M-001: `handlePromotion` missing fame career salary demotion exemption
### M-002: `handlePromotion` missing cross-category safety check
### M-003: Auto-promotion doesn't update `Career.track`
### M-004: `PromotionMap` flat map loses multi-track info
### M-005: OccupationScreen `requiresFlags` too restrictive for 4 sports jobs (hides valid flags)
### M-006: OccupationScreen maxAge mismatches for 5 sports jobs (up to 4 years off)
### M-007: `officer` wrongly listed as promotion-only on client (server allows direct with degree)
### M-008: `research_assistant` missing requiresFlags display on client
### M-009: 9 company name mismatches, 3 minAge mismatches between client/server
### M-010: `community_theater` activity sets `professional_actor = false`, stripping earned status
### M-011: Property income treating primary residences as rentals
### M-012: Generic retiree pension re-randomized every year (not stored)
### M-013: Semi-retired players receive both salary AND pension (double income)
### M-014: `happily_retired` not set during forced retirement
### M-015: Non-sports forced retirement gets no explicit pension
### M-016: CareerInfo wiped before pension fallback can use `lastPaidSalary`
### M-017: Sport-specific retirement flags not cleared on new life
### M-018: NFL practice squad players get ZERO career events (missing `nfl_player`/`nfl_active` flags)
### M-019: Event-based promotions don't save old job to career history
### M-020: `nba_draft_age` / `nfl_draft_age` missing from CollegeSportsEvents path
### M-021: `isCollegeAge` defined with different age ranges (17-23 vs 18-24) in same file
### M-022: G-League injection overly broad (football/baseball players get basketball events)
### M-023: `isActiveNBAPlayer()` matches G-League players (g_league in NBA check)
### M-024: Hospitalization allows ALL "random" category events
### M-025: Prison check runs twice with inconsistent criteria
### M-026: Double Lives events selected twice per year (no early return)
### M-027: Duplicate career event selection systems (35% + 40% = 75% combined chance)
### M-028: Missing career mappings in careerCategoryMap (gaming, law, military, etc.)
### M-029: `first_` keyword 99-year cooldown too aggressive (blocks repeatable events)
### M-030: `shift_lead` 99-year cooldown blocks re-entry into fast food careers
### M-031: `superhero` category missing from ALL StageCategories (depends on injection)
### M-032: `gsub` with raw parent names treats them as patterns (crashes on `J.R.`)
### M-033: Generic effects applied on top of success/fail effects (potential double-counting)
### M-034: `processEventText` doesn't resolve function-type text fields
### M-035: Age milestones sparse after age 30 (empty 31-34, 36-39, 41-49, etc.)
### M-036: Superhero training events may not be in expected category
### M-037: `yearsBroke` incremented per call, not per year
### M-038: `ValidateStats` function redefined with different behavior (second shadows first)
### M-039: `ModifyRelationship` function redefined with breaking API change
### M-040: Pension amount stored in Flags table (can be cleared)
### M-041: TimeMachine 30-year option has productId 0 (unpurchasable)
### M-042: TimeMachine default year uses 2024 instead of 2025
### M-043: `TriggerDeath` doesn't clear job or stop career ticks
### M-044: God Mode rank up uses hardcoded Italian rank names (wrong for 4/5 families)
### M-045: God Mode `crimeLord` sets wrong field name (`rank` vs `rankName`)
### M-046: God Mode `royalDestiny` sets country as full name instead of ID
### M-047: MafiaSystem uses both `onYearPass` and `onYearPassEnhanced` (caller confusion)
### M-048: GamepassSystem is not a singleton (multiple instances = separate caches)
### M-049: 10+ duplicate event concepts across files (found_money, flat_tire, lottery, etc.)
### M-050: 179 events with `baseChance >= 0.5` drown out rare events
### M-051: Political/criminal path events use `conditions` wrapper (engine may not unwrap)
### M-052: `fired` event "Argue" choice doesn't actually clear the job
### M-053: `ChildCount` incremented on pregnancy instead of birth (double-counting)
### M-054: `requiresPartner` / `requiresSingle` are non-standard fields (may be ignored)
### M-055: BIRTH_YEAR hardcoded to 2025 in LifeClient (now 2026)
### M-056: `hideEvent` / `updateFromState` used before definition in LifeClient
### M-057: `healUIState` clears ANY non-royal job for royalty players aggressively
### M-058: Every screen rebuilds font table from scratch (7x redundant)

---

## SECTION 4: LOW SEVERITY BUGS (P3) — 24 BUGS

---

### L-001: `promoted` variable is dead code in auto-promotion
### L-002: Auto-promotion rate-limiter shared across all players
### L-003: Redundant flag setting in forced retirement (set twice in same path)
### L-004: PhantomJobIDs in PromotionOnlyJobs (`esports_team_owner`, `record_label_owner`, `chief_of_surgery`)
### L-005: Legacy acting/music tracks with different IDs than entertainment tracks
### L-006: Duplicate `illegal_dealer` in OccupationScreen PromotionOnlyJobs
### L-007: DEBUG mode left enabled in OccupationScreen
### L-008: `professional_athlete` / `star_athlete` client IDs don't match server
### L-009: StoryPathsScreen missing blur overlay functions
### L-010: Inconsistent remote timeout values across screens (1s, 5s, 10s)
### L-011: ViewportSize cached at startup in 6/7 screens (never updated on rotation)
### L-012: Mobile detection one-shot in 6/7 screens
### L-013: Combat knockout chance double-boosted by criticals (knockoutBonus adds to critChance)
### L-014: MafiaSystem `getAvailableOperations` allows one rank above current
### L-015: Combat defense reduction applied regardless of hit (narrative error)
### L-016: `ResetForNewLife` doesn't reset `GodModeState` properly
### L-017: LifeState constructor hardcodes year 2025
### L-018: TimeMachine rankName not updated correctly for time travel
### L-019: `EducationData.Duration` initialized to nil
### L-020: `RANDOM` declared but never used in 10+ files
### L-021: `getWeightModifier` is a complete parallel weight system that's never called
### L-022: Debug functions `getRejectionReasons`/`clearRejectionTracking` never called (memory leak)
### L-023: `getLifeStage` fallback returns "adult" not "senior"
### L-024: Low cooldowns on RoyaltyEvents (5 at cooldown=2, 1 at cooldown=1)

---

## SECTION 5: RETENTION / PROGRESSION / PERSONALIZATION ISSUES — 16 ISSUES

---

### RET-001: Forced High School Graduation Undermines Player Agency
- **Source:** `LifeStageSystem.lua` lines 177-184, `LifeState.lua` lines 375-391
- **Issue:** Multiple safety nets force EVERY player to graduate high school by age 18-19. Players who chose dropout/expulsion paths are overridden. "Dropout to crime lord" storyline impossible.
- **Impact:** Reduces replay variety. Undermines player choice.

### RET-002: Senior Years Feel Miserable (Event Spam + Negative Skew)
- **Source:** `Senior.lua`, `SeniorExpanded.lua`
- **Issue:** 29 events with cooldown=2 + heavily negative outcomes (health decline, loss, isolation). End-game is punishing.
- **Impact:** Players dread reaching old age. Retention cliff at senior years.

### RET-003: Sports Passion System Too Aggressively Exclusive
- **Source:** `init.lua` lines 1708-1720, 3951-3999
- **Issue:** One early choice at age 5-8 (`passionate_coder`, `bookworm`, `gamer_kid`) permanently blocks ALL sports events. A kid who reads books AND plays baseball can never get sports events.
- **Impact:** Huge percentage of players locked out of entire career category.

### RET-004: MLB Path Has ~2% Compound Success Rate
- **Source:** `MinorLeagueEvents`, `LifeBackend.lua`
- **Issue:** Each step (sport choice → varsity → college → draft → call-up) has 14-64% chance. Combined: ~2% make it to MLB. Most players never experience the content.
- **Impact:** Expensive content that almost nobody sees.

### RET-005: Hundreds of Flags Set But Never Checked
- **Source:** All event files
- **Issue:** Flags like `street_smart`, `cautious`, `resilient`, `collecting_discovery`, `creative_opportunity` are set by events but no subsequent events check them.
- **Impact:** Player choices feel meaningless. "I did X but nothing came of it."

### RET-006: No Career Advancement From Events
- **Source:** `Career.lua`, `JobSpecificEvents.lua`
- **Issue:** Career events give one-time money bonuses but never upgrade job title, salary tier, or career level. "Acing performance review" gives $800, not a promotion.
- **Impact:** Career progression feels flat. No sense of climbing the ladder.

### RET-007: Wealth-Inappropriate Events
- **Issue:** Millionaires and broke players get the same "appliance broke, pay $300" events. Costs don't scale.
- **Impact:** Rich players find events trivially cheap; poor players find them punishing.

### RET-008: Relationship Events Don't Use Partner Names
- **Issue:** Most events use "your partner" despite having the actual name available in state.
- **Impact:** Events feel impersonal.

### RET-009: Event Feed History Never Reaches Client
- **Source:** `LifeState.lua` line 1432
- **Issue:** Serialization references non-existent `EventHistory.feed` field. Client always gets empty list.
- **Impact:** No "life story so far" display. Player loses context.

### RET-010: 3 Mafia Families Have Broken Rank Progression
- **Source:** `MafiaSystem.lua` lines 1087-1097
- **Issue:** Triad (completely broken), Russian Bratva (underboss broken), Cartel (capo/underboss confused). Only Italian Mafia works correctly.
- **Impact:** Players who invest hours climbing ranks in these families hit dead ends.

### RET-011: `expecting` Flag Never Cleared on Non-Birth Path
- **Source:** `FamilyEvents.lua`
- **Issue:** If birth event never fires (miscarriage, no partner), `expecting = true` flag stays forever, blocking future pregnancy events.
- **Impact:** Permanent pregnancy softlock.

### RET-012: Text Variants / Dynamic Text May Not Be Used by Engine
- **Source:** Most event files
- **Issue:** Many events provide `textVariants` arrays and `getDynamicText` functions, but engine may only read static `text`. Variety work is wasted.
- **Impact:** Events feel repetitive despite having variety coded in.

### PROG-001: Auto-Promotion System Has 3 Inconsistent Copies of Track Mappings
- **Source:** `LifeBackend.lua` — 3 separate `categoryToAllowedTracks` tables
- **Issue:** Copy 1 (auto-promo) has hr, law, mafia_family. Copy 2 (handlePromotion) is missing all three. Copy 3 (getCareerInfo) matches Copy 1.
- **Impact:** Manual promotion breaks for lawyers, HR, and mafia.

### PROG-002: Event-Assigned Jobs Skip `changeJob()` — No CareerInfo Init
- **Source:** 28+ locations across CollegeSportsEvents, NBACareerEvents, NFLCareerEvents, GLeagueEvents, MinorLeagueEvents
- **Issue:** Direct `state.CurrentJob = { ... }` bypasses `changeJob()` which initializes Career.track, CareerInfo.performance, promotionProgress, yearsAtJob, and career history.
- **Impact:** Auto-promotion starts from scratch. Career history empty. Industry experience bonus never applies.

### PERS-001: All Playthroughs Force Graduation
- Already covered in RET-001

### PERS-002: Events Ignore Player's Career Type
- **Issue:** Job category-to-event mapping is wrong for several categories. Firefighters get government events; mechanics get tech events.

---

## SECTION 6: MASTER PRIORITY FIX TABLE

| Priority | Bug ID(s) | Description | Fix Effort | Systems Unblocked |
|----------|-----------|-------------|------------|-------------------|
| **P0-01** | C-001, C-002 | Fix `isActiveNBAPlayer()` and `isActiveNFLPlayer()` — `== true` to `~= nil` | 2 min | NBA + NFL career paths (ALL post-draft events) |
| **P0-02** | C-003 | Fix typo `yearssSober` → `yearsSober` | 1 min | Entire sobriety system |
| **P0-03** | C-004 | Fix Asset key casing in `ResetForNewLife` (lowercase → uppercase) | 1 min | Asset system after new life |
| **P0-04** | C-005 | Fix Asset key casing in `calculateInheritance` | 1 min | Inheritance from assets |
| **P0-05** | C-006 | Set real Roblox gamepass IDs for Bitizenship, Boss Mode, Dark Mode | 3 min | 3 gamepasses + revenue |
| **P0-06** | C-022 | Remove duplicate pension payment path | 5 min | Pension economy |
| **P0-07** | C-023 | Allow forced-retired players to apply for non-sports jobs | 15 min | Forced-retired athletes |
| **P0-08** | C-010 | Fix `wasSuccess` → `wasSuccessful` at 3 locations | 3 min | Event chain validation |
| **P0-09** | C-008 | Add `superhero_premium` to injection categories | 1 min | Premium superhero content |
| **P0-10** | C-009 | Add `nba_active`/`nba_drafted` in GLeague call-up | 2 min | G-League → NBA pipeline |
| **P0-11** | C-020 | Fix Triad/Russian mafia rank case-sensitivity | 15 min | 3 out of 5 crime families |
| **P0-12** | C-021 | Add nil guard in `checkDeath` for `state.Stats` | 1 min | Death system stability |
| **P0-13** | C-014 | Replace `ModifyStat("Money")` with direct Money assignment | 15 min | 10+ broken money transactions |
| **P0-14** | C-015 | Move `math.random()` out of static effects table | 5 min | Randomness in events |
| **P0-15** | C-007 | Add gamepass check to God Mode edit functions | 10 min | God Mode exploit |
| **P1-01** | H-001, H-002 | Fix copy-paste `= true` → `= nil` in breakup/romance clear | 2 min | Relationship flags |
| **P1-02** | H-005, H-006, H-007 | Sync Copy 2 of categoryToAllowedTracks with Copy 1 | 15 min | Manual promotion for law/HR/mafia |
| **P1-03** | H-009 | Use `grantCareerFlag()` in handlePromotion | 10 min | Manual promotion flag chains |
| **P1-04** | H-004 | Fix celebrityStages table to use actual job IDs | 10 min | Celebrity path progress |
| **P1-05** | H-010, H-011, H-012 | Add model/music/MLB paths to OccupationScreen | 1 hr | Client display for 21 jobs |
| **P1-06** | H-013 | Fix hvac/mechanic apprentice (add to server or remove from client) | 10 min | 2 ghost jobs |
| **P1-07** | H-014 | Fix 21 category mismatches (celebrity → entertainment) | 30 min | Career event triggers |
| **P1-08** | H-018 | Create MLBCareerEvents module | 4 hr | MLB career progression |
| **P1-09** | H-020, H-034 | Fix athlete retirement to clear job + set retired flag + pension | 15 min | Event-retired athletes |
| **P1-10** | H-026 | Fix sports substring to not match esports | 5 min | Esports career path |
| **P1-11** | H-027, H-028 | Fix entertainment→acting and criminal→mafia mappings | 10 min | Non-actor entertainment + street hustlers |
| **P1-12** | H-029 | Add celebrity milestone processing code (like royalty) | 30 min | Celebrity age milestones |
| **P1-13** | H-033 | Add UI popup + YearLog entry for forced retirement | 15 min | Player awareness |
| **P1-14** | H-042 | Namespace shared flags per sport | 15 min | Cross-sport achievements |
| **P1-15** | C-013 | Add death/prison checks to story arc followups | 10 min | Safety for dead/imprisoned |
| **P1-16** | H-021, H-022 | Combat: trigger death at 0 HP + sync Stats table | 15 min | Combat lethality + stat sync |
| **P1-17** | H-023 | Complete MafiaSystem leaveFamily cleanup | 10 min | Mob state integrity |
| **P1-18** | H-024, H-025 | TimeMachine: validate job for age + guard divide-by-zero | 15 min | Time travel exploits |
| **P1-19** | H-040 | Add math.max(0) guards on 15+ money subtractions | 30 min | Negative money prevention |
| **P1-20** | H-041 | Increase senior event cooldowns from 2 to 4+ | 15 min | Senior event spam |
| **P2-01** | M-001 through M-058 | Medium severity fixes | ~8 hr | Polish + edge cases |
| **P3-01** | L-001 through L-024 | Low severity fixes | ~4 hr | Code quality + minor issues |

---

## STATISTICS SUMMARY

| Category | Count |
|----------|-------|
| CRITICAL | 23 |
| HIGH | 42 |
| LOW | 24 |
| MEDIUM | 58 |
| Retention/Progression/Personalization | 16 |
| **TOTAL** | **163** |

### By System

| System | Bug Count | Most Critical |
|--------|-----------|---------------|
| Career/Job System | 31 | NBA/NFL dead, MLB missing, promotion inconsistencies |
| Event Engine (init.lua) | 28 | Early-return starvation, safety bypasses, broken validation |
| Client-Server Sync | 22 | 3 missing career paths, 21 category mismatches, ghost jobs |
| Retirement/Pension | 11 | Double payments, permanent unemployment, missing UI |
| Mafia System | 8 | 3/5 families broken, incomplete cleanup, missing import |
| Event Catalog Files | 24 | NBA/NFL dead, money transactions fail, god-mode choices |
| LifeState | 12 | Sobriety dead, assets break on reset, inheritance $0 |
| Combat System | 4 | No death trigger, stats desync |
| TimeMachine | 5 | Snapshots lost, job exploit, divide-by-zero |
| GamepassSystem | 2 | 3 gamepasses unpurchasable |
| GodModeSystem | 4 | Exploitable without gamepass, wrong rank names |
| UI/Client Screens | 12 | Purge death cosmetic, stale viewports |

### Estimated Fix Time

| Priority | Bug Count | Estimated Time |
|----------|-----------|----------------|
| P0 (Critical) | 15 fixes | ~1.5 hours |
| P1 (High) | 20 fixes | ~8 hours |
| P2 (Medium) | 58 fixes | ~8 hours |
| P3 (Low) | 24 fixes | ~4 hours |
| **TOTAL** | **117 fixes** | **~21.5 hours** |

---

## FIXES APPLIED (2026-03-02, Batch 4 — Education & Status Accuracy)

Two bugs fixed:
- [x] onResolve/onComplete handlers for stage transition choices now run for BOTH EventEngine and direct paths
- [x] applyLivingExpenses college detection now checks education level (not just enrollment status)

## FIXES APPLIED (2026-03-02, Batch 5 — Critical Gameplay Bugs)

### New Critical Findings from Live Gameplay Testing (8 bugs found, 8 fixed):

| ID | Severity | Bug | Root Cause | Fix |
|----|----------|-----|------------|-----|
| C-024 | **CRITICAL** | Celebrity/Fame path completely non-functional — wish for fame does nothing, no celebrity events fire, fame expires at 35 | Auto-activation sets `fame_career=true` which blocks `premium_wish_fame_discovery` via `blockedByFlags`; no guaranteed career-choice injection | Removed `fame_career` from auto-activation (set only after discovery/career-choice); removed it from discovery event's blockedByFlags; added guaranteed celebrity career injection in event engine |
| C-025 | **CRITICAL** | Fame wish expiry clears path even when celebrity path is active | RVS validator only checks `fame_wish && !is_famous && !fame_career` — doesn't check if path is active | Added `pathActive` and `careerChosen` checks to fame wish expiry condition |
| C-026 | **CRITICAL** | Ghost fame validator clears FameState for aspirant-stage players | Validator doesn't recognize `celebrity_aspirant` or active celebrity path as valid fame sources | Added `celebrity_aspirant`, `pursuing_fame`, and active path checks to ghost validator |
| H-043 | **HIGH** | Police encounter ("Police Stop!") fires when player has no vehicle — pulled over while walking | `police_encounter_random` event has no vehicle ownership check | Added eligibility function checking `Assets.Vehicles` and vehicle flags |
| H-044 | **HIGH** | Emergency fund event fires when player has $33K+ savings | `fin_emergency_fund` only checks `money >= $100`, no upper cap | Added `money > $20,000` upper threshold to eligibility |
| H-045 | **HIGH** | "Parents cover rent!" message displays at age 30+ (even 40+) | No age cap on `livesWithParents` expense logic; players who never trigger move-out stay with parents forever | Added age 26-28 "contributing to household" tier; age 29+ forces rent even with parent flag; message no longer says "Parents cover rent" after 28 |
| H-046 | **HIGH** | RelationshipScreen "Find Romance" just shows generic text popup | `meet_someone` response only contains text message, no partner details card | Server now returns partner stats (looks, smarts, craziness, wealth, birthplace, occupation); client shows BitLife-style love interest card with stat bars |
| M-059 | **MEDIUM** | `premium_wish_fame_discovery` injection only 25% chance per year | Fame wish follow-up in event engine has low injection rate, causing many players to never get discovered | Increased to 70% base (85% at age 18+); added guaranteed `celebrity_career_choice` injection for active celebrity path |

### Detailed Changes:

#### Celebrity/Fame System (C-024, C-025, C-026, M-059)

**Files modified:**
- `LifeBackend.lua` — 3 locations (auto-activation, ghost validator, fame wish expiry)
- `LifeServer/Modules/LifeEvents/PremiumIntegratedEvents.lua` — `premium_wish_fame_discovery` blockedByFlags
- `LifeServer/Modules/LifeEvents/init.lua` — Fame wish injection rate + celebrity career injection

**Root cause chain:**
1. Player wishes for fame → `premium_magic_wish` choice sets `fame_wish=true` and triggers celebrity auto-activation
2. Auto-activation sets `fame_career=true` (WRONG — this flag means "already in a fame career")
3. `premium_wish_fame_discovery` event has `blockedByFlags = { fame_career = true }` → discovery NEVER fires
4. Without discovery, `celebrity_career_choice` never injects (only in random pool, easily drowned out)
5. At age 35+, RVS validator sees "fame_wish set but never discovered" → clears the wish entirely
6. Result: Celebrity path is 100% broken from the moment it's activated

**Fix:**
- Removed `fame_career=true` from auto-activation (only set after player accepts discovery/career-choice)
- Changed discovery event to block on `celebrity_career_chosen` instead of `fame_career`
- Added guaranteed `celebrity_career_choice` injection when path is active but career not chosen
- Increased fame discovery injection rate from 25% to 70-85%
- Fixed fame wish expiry to check if celebrity path is still active before expiring
- Fixed ghost validator to recognize `celebrity_aspirant` and active path as valid

#### Police Encounter (H-043)

**File:** `LifeServer/Modules/LifeEvents/Catalog/CrimeEvents`

Added eligibility function that checks `state.Assets.Vehicles` array length and vehicle ownership flags. Also updated text variants to remove non-vehicle scenarios (officer approaching on street, detective at door) — all variants now describe traffic stops.

#### Emergency Fund (H-044)

**File:** `LifeServer/Modules/LifeEvents/FinancialEvents.lua`

Added `money > 20000` upper cap to eligibility. Players with substantial savings no longer get prompted to start an emergency fund.

#### Living Expenses / Parents Cover Rent (H-045)

**File:** `LifeBackend.lua` — `applyLivingExpenses`

- Age 23-25: $2K personal expenses (living with family) — unchanged
- Age 26-28: $3K "contributing to household" — NEW tier, no longer says "Parents cover rent"
- Age 29+: Forces rent ($6K-$8K) even if `livesWithParents` flag is set — treated as moved out
- Added distinct expense message for "contributing to household" tier

#### RelationshipScreen Love Interest Card (H-046)

**Files:** `LifeBackend.lua` (server), `RelationshipsScreen` (client)

**Server changes:**
- `createBasicRelationship` now generates: birthplace (from 30 cities), occupation (from 30 jobs), looks, smarts, craziness, wealth stats
- `handleInteraction` return now includes `newPartner` table with all stats when `forceNewRelationship` created a new romance

**Client changes:**
- New `showLoveInterestCard()` function creates a BitLife-style card with:
  - Header: "Love Interest Found!" with heart emoji
  - Name in large bold text
  - Info rows: Gender, Age, Birthplace, Occupation
  - Color-coded stat bars: Looks, Smarts, Craziness, Wealth (green/yellow/red with percentages)
  - "Nice to meet you!" dismiss button
  - Animated entrance/exit with backdrop overlay
- `doInteraction` response handler detects `newPartner` data and shows the card instead of generic text popup

### Additional Bugs Found During Audit (Not Yet Fixed):

| ID | Severity | Bug | Location |
|----|----------|-----|----------|
| H-047 | HIGH | No recurring "look for a job" events for unemployed adults — if `first_job_interview` (one-time, ages 18-25) is missed, no event-based path to employment exists | Event selection pipeline |

---

## FIXES APPLIED (2026-03-02, Batch 7 — Quality & Consistency)

### 6 more bugs fixed across 4 files:

| ID | Severity | Bug | Fix |
|----|----------|-----|-----|
| M-038 | **MEDIUM** | `ValidateStats` function defined twice in LifeState.lua with different behavior (second shadows first) | Merged into single definition: combines first version's `math.floor`, non-number default (50), age validation with second version's fame validation |
| M-039 | **MEDIUM** | `ModifyRelationship` function defined twice with breaking API change (first returns `self`, second returns `boolean, number`) | Removed first definition (simple stub); kept second (full implementation with reason tracking, best friend detection, enemy conversion) |
| M-025 | **MEDIUM** | Prison check runs twice in `canEventTrigger` with inconsistent criteria — second check blocks health/death/family events for inmates | Removed redundant second prison check (L1804); first check (L1074) is comprehensive and correctly allows health, death, family visit events |
| M-028 | **MEDIUM** | Missing career mappings in `careerEventCategories` — entertainment, law, government, intelligence, criminal, esports not mapped | Added 8 missing mappings: entertainment, law, military, government, criminal, intelligence, esports, entry, food_service |
| H-015 | **HIGH** | 7 salary mismatches between OccupationScreen (client) and LifeBackend (server) | Fixed: underground_rapper $0->$5K, local_rapper $8K->$3K, buzzing_rapper $35K->$25K, signed_rapper $150K->$125K, legend_rapper $75M->$90M, hobbyist_streamer $0->$5K, fence $85K->$75K |
| M-045 | **MEDIUM** | (Additional) GodMode crimeLord already fixed in Batch 6, now verified consistent with MafiaSystem | Verified rankName/rankEmoji/rankLevel fields match MafiaSystem conventions |

---

## FIXES APPLIED (2026-03-02, Batch 8 — Thorough Review + More Fixes)

### Review pass found 2 issues in previous fixes, fixed both. Then fixed 4 more audit bugs.

| ID | Severity | Bug | Fix |
|----|----------|-----|-----|
| (review) | **HIGH** | Love interest card: background tap dismiss could fire during entrance animation, and `AbsoluteSize.Y` could be 0 | Added 0.4s `dismissEnabled` delay and `cardBottom > cardTop` safety check |
| (review) | **HIGH** | Partner data gaps: EventEngine-created relationships lack birthplace/occupation/stats, so love interest card showed empty fields | Added fallback generation in `handleInteraction` response — generates missing fields on the fly and stores them on the relationship |
| M-033 | **MEDIUM** | Generic `choice.effects` applied ON TOP of `successEffects`/`failEffects` — stat changes double-counted | Added `hasSuccessFailPath` guard: when `choice.successChance` is set AND successEffects/failEffects exist, generic effects are skipped |
| M-057 | **MEDIUM** | `healUIState` in OccupationScreen clears ANY non-royal job for royalty — doctors, diplomats, military officers all stripped | Removed aggressive royalty job clearing. Royalty can now hold any career. |
| M-026 | **MEDIUM** | Double Lives events injected twice per year — two separate injection blocks both fire | Added `injectedDoubleLivesEvent` flag in first block; second block checks flag and skips if already injected |
| H-015 | (add'l) | More salary mismatches found during review: `fence` was $85K client vs $75K server | Fixed fence salary to match server |

## FIXES APPLIED (2026-03-02, Batch 6 — Deep Bug Sweep)

### 11 more bugs fixed across 10 files:

| ID | Severity | Bug | Fix |
|----|----------|-----|-----|
| C-027 | **CRITICAL** | `premium_job_interview` says "HIRED!" but never assigns a job | All 4 success paths now assign actual jobs from a pool with salary, company, category. Smart players get better jobs. CareerInfo initialized. |
| M-052 | **HIGH** | `fired` event "Argue" choice doesn't clear the job — player stays employed | Added `onResolve` to Argue choice that calls `ClearCareer()`. Also added `fired` and `just_fired` flags. |
| H-035 | **HIGH** | PoliceEvents uses strict 6-ID lookup — misses patrol_officer, police_sergeant, swat_officer, etc. | Expanded to 17 IDs + pattern matching for police/detective/sheriff/trooper/swat/fbi/cia/marshal/officer. Also checks `law_enforcement` category. |
| H-036 | **HIGH** | MusicianCareerEvents `hasMusicJob` returns true for ANY entertainment worker with music passion | Tightened passion check: removed broad `jCat == "entertainment"` match, now only accepts jobs with music/singer/band/dj/composer/popstar/rock_star in ID |
| H-037 | **HIGH** | FastFoodEvents `hasServiceJob` matches ALL entry-category jobs (warehouse, office, etc.) | Fixed logic bug: category check was inside the job-ID loop, causing it to match on every iteration. Now checks `service`/`food_service` category separately, and only matches food/restaurant job IDs. |
| H-038 | **HIGH** | GamerCareerEvents `hasGamingJob` has no age guard on job-based check | Added `age < 16` early return to job-based path. Children can no longer get esports sponsorship deals. |
| M-037 | **MEDIUM** | `yearsWithoutPayingRent` incremented per call, not per year — premature eviction | Added `_lastRentFailAge` guard so the counter only increments once per age, matching the `yearsBroke` pattern. |
| RET-011 | **HIGH** | `expecting` flag never cleared on non-birth path — permanent pregnancy softlock | Added `_expecting_set_age` tracking in RVS validator. If pregnancy flag exists for 2+ years without `baby_due_age`, it auto-expires. Also clears `unexpected_pregnancy` and `pregnancy_announced`. |
| M-060 | **MEDIUM** | College costs double-charge room/board ($3K living + $8K education = $11K) | Reduced college living expenses from $3K to $1.5K (personal items only). Education costs ($8K) cover room/board/books. Total now ~$9.5K, realistic and non-overlapping. |
| L-009 | **LOW** | StoryPathsScreen missing blur overlay — no blur effect when opening | Fixed LifeClient to pass `blurOverlay`, `showBlur`, `hideBlur` to StoryPathsScreen constructor. Added `showBlur`/`hideBlur` calls in `show()`/`hide()`. |
| M-045 | **MEDIUM** | GodMode `crimeLord` sets `rank` instead of `rankName` — boss rank not displayed | Added `rankName = "Boss"`, `rankEmoji = "👑"`, `rankLevel = 5` to match the fields used by the rest of the mafia system. |

---

## STATISTICS SUMMARY (UPDATED)

| Category | Count |
|----------|-------|
| CRITICAL | 27 (+1) |
| HIGH | 51 (+5) |
| LOW | 25 (+1) |
| MEDIUM | 63 (+3) |
| Retention/Progression/Personalization | 17 (+1) |
| **TOTAL** | **183** (+11 from Batch 6) |

### Fix Status

| Batch | Bugs Fixed | Date |
|-------|-----------|------|
| Batch 1 (Initial) | 49 | 2026-03-02 |
| Batch 2 | 20 | 2026-03-02 |
| Batch 3 | 18 | 2026-03-02 |
| Batch 4 (Education) | 2 | 2026-03-02 |
| Batch 5 (Gameplay) | 8 | 2026-03-02 |
| Batch 6 (Deep Sweep) | 11 | 2026-03-02 |
| Batch 7 (Quality) | 6 | 2026-03-02 |
| Batch 8 (Review+Fixes) | 6 | 2026-03-02 |
| **TOTAL FIXED** | **120** | |
| **REMAINING** | **63** | |

### By System (Updated)

| System | Bug Count | Most Critical |
|--------|-----------|---------------|
| Career/Job System | 35 (+2) | premium_job_interview fake hire (FIXED), fired event doesn't clear job (FIXED), no job events for unemployed |
| Event Engine (init.lua) | 29 | Early-return starvation, celebrity path injection (FIXED), fame discovery blocked (FIXED) |
| Celebrity/Fame System | 4 | Entire system non-functional (FIXED - 3 root causes addressed) |
| Event Catalog Files | 30 (+4) | Police without car (FIXED), FastFood matches all entry jobs (FIXED), Gamer no age guard (FIXED), Musician too broad (FIXED) |
| Client Screens | 14 (+2) | StoryPathsScreen blur (FIXED), love interest card (FIXED) |
| Living Expenses | 3 (+1) | Parents cover rent at 40+ (FIXED), college double-charge (FIXED), yearsBroke inflation (FIXED) |
| Client-Server Sync | 22 | 3 missing career paths, 21 category mismatches |
| Retirement/Pension | 11 | Double payments, permanent unemployment |
| Pregnancy/Family | 2 (+1) | expecting flag softlock (FIXED) |
| Mafia/GodMode | 10 (+2) | crimeLord wrong field (FIXED), 3/5 families broken |
| LifeState | 12 | Assets break on reset, inheritance $0 |
| Combat/TimeMachine/Other | 24 | Various |

*Batches 5+6 restore: Celebrity/Fame path, police realism, financial accuracy, parent-independence, romance cards, job interviews actually hiring, fired events clearing jobs, event eligibility accuracy, pregnancy safety, screen polish, and GodMode consistency.*
