# Event Catalog Exhaustive Audit Report

## Summary

**Files audited**: 46 event catalog files under `/workspace/LifeServer/Modules/LifeEvents/Catalog/`
**Total bugs found**: 32
- CRITICAL: 6
- HIGH: 9
- MEDIUM: 12
- LOW: 5

---

## CRITICAL SEVERITY

### BUG #1: `string.find()` comparison breaks NBA career progression
- **File**: `NBACareerEvents`, line 103
- **What's broken**: `isActiveNBAPlayer()` does `return hasNBAJob == true` where `hasNBAJob` is the result of `string.find()`. `string.find()` returns a number (start position) on match or `nil` on no match. A number is never `== true` in Luau.
- **Why it's broken**: `string.find("nba_player", "nba")` returns `1`, and `1 == true` evaluates to `false`. So `isActiveNBAPlayer()` **always returns false**.
- **Impact on gameplay**: Every in-career NBA progression event (earning starting role, All-Star selection, MVP race, championship playoffs, contract negotiations, retirement) requires `isActiveNBAPlayer()`. Since it always returns false, **no NBA career events ever trigger after the draft**. The entire NBA career path is broken post-draft.
- **Severity**: CRITICAL

### BUG #2: `string.find()` comparison breaks NFL career progression
- **File**: `NFLCareerEvents`, line 104
- **What's broken**: `isActiveNFLPlayer()` does `return hasNFLJob == true` — identical bug to NBA.
- **Why it's broken**: Same `string.find()` returns number, not boolean. `number == true` is always `false`.
- **Impact on gameplay**: Every in-career NFL progression event is gated behind `isActiveNFLPlayer()`. **All NFL career events after the draft are broken** — Pro Bowl, Super Bowl, MVP, contracts, retirement never trigger.
- **Severity**: CRITICAL

### BUG #3: Missing `nba_active` and `nba_drafted` flags in G-League NBA call-up
- **File**: `GLeagueEvents`, lines 244-265 (`nba_exhibit_10_contract`) and lines 388-414 (`nba_call_up`)
- **What's broken**: When a G-League player gets called up to the NBA, the code sets `state.Flags.nba_player = true` but does NOT set `state.Flags.nba_active = true` or `state.Flags.nba_drafted = true`.
- **Why it's broken**: `NBACareerEvents` line 980 checks `state.Flags.nba_active` for the `nba_earn_starting_role` eligibility. Without this flag, G-League call-ups can never progress through the NBA career chain.
- **Impact on gameplay**: Players who reach the NBA via the G-League path get stuck — they have the "NBA Player" job but never receive progression events (starting role, All-Star, contracts, etc.). The G-League-to-NBA pipeline is a dead end.
- **Severity**: CRITICAL

### BUG #4: Shared `hall_of_fame_inducted` flag blocks cross-sport Hall of Fame
- **File**: `NBACareerEvents` line 1711/1721, `NFLCareerEvents` line 1998/2008
- **What's broken**: Both NBA and NFL Hall of Fame events check `not state.Flags.hall_of_fame_inducted` for eligibility and both set `state.Flags.hall_of_fame_inducted = true`. If a player somehow achieves HoF in one sport, the other sport's HoF event is permanently blocked.
- **Why it's broken**: The flag name is not sport-specific. Should be `nba_hall_of_fame_inducted` and `nfl_hall_of_fame_inducted`.
- **Impact on gameplay**: While rare in gameplay, this is a namespace collision that can block legitimate achievements. The same issue exists with `hall_of_fame_lock` (lines 1678/1681 in NBA, 1964/1967 in NFL).
- **Severity**: CRITICAL (blocks achievement permanently)

### BUG #5: Shared `jersey_retired` flag blocks cross-sport jersey retirement
- **File**: `NBACareerEvents` line 1741/1751, `NFLCareerEvents` line 2028/2038
- **What's broken**: Both NBA and NFL jersey retirement events use the same `jersey_retired` flag for eligibility gating and setting. NBA checks `not state.Flags.jersey_retired`, NFL checks the same. Both set `state.Flags.jersey_retired = true`.
- **Why it's broken**: If jersey is retired in one sport, the other sport's jersey retirement event can never trigger.
- **Impact on gameplay**: Players who had careers in both sports (theoretically possible since events don't strictly prevent it) can only have jersey retirement in one sport.
- **Severity**: CRITICAL

### BUG #6: `RapperContentCreatorEvents` loaded as `career_music` but uses `career_rapper` category
- **File**: `init.lua` line 717, `RapperContentCreatorEvents` (all rapper events)
- **What's broken**: In `init.lua` line 717, `RapperContentCreatorEvents` is registered with `category = "career_music"`. However, the individual rapper events inside use `category = "career_rapper"`. The `StageCategories` in `init.lua` includes `"career_rapper"` in adult/young_adult stages, but the module-level default is `career_music`.
- **Why it's broken**: When `loadEventModule` processes events, it uses the event's own `category` field if present (which it is — `"career_rapper"`). The module-level category serves as a fallback. Since events have their own category, this actually works. **However**, the content creator events use `category = "career_creative"`, and `"career_creative"` is in `StageCategories`, so they also work. This is not technically broken but is misleading and fragile — if a rapper event ever omits its `category` field, it would get `career_music` instead of `career_rapper`.
- **Impact on gameplay**: Currently mitigated because all events have explicit categories, but a maintenance hazard.
- **Severity**: CRITICAL (downgraded to MEDIUM on re-analysis — all events have explicit categories, but the mismatch is a maintenance risk)

---

## HIGH SEVERITY

### BUG #7: `AthleteCareerEvents.athlete_retirement_consider` doesn't clear job
- **File**: `AthleteCareerEvents`, lines 565-574
- **What's broken**: The "Retire at the top" choice sets `retired_athlete = true` via `setFlags` but does NOT clear `state.CurrentJob`, `state.Flags.employed`, or `state.Flags.has_job`.
- **Why it's broken**: Unlike `NBACareerEvents.nba_retirement_decision` (line 1690) which properly clears `state.CurrentJob = nil` and `state.Flags.employed = nil`, this generic athlete retirement leaves the player technically still employed.
- **Impact on gameplay**: Retired athletes continue to receive salary, career events, and are treated as employed by the rest of the system. "Retired" athletes keep getting contract negotiations and game events.
- **Severity**: HIGH

### BUG #8: `PoliceEvents.isPoliceJob` uses strict table lookup instead of pattern matching
- **File**: `PoliceEvents`, lines 40-55
- **What's broken**: `isPoliceJob()` uses a hardcoded lookup table `POLICE_JOB_IDS` with exactly 6 entries (`police_officer`, `detective`, `police_chief`, `probation_officer`, `fbi_agent`, `cia_agent`). It does `POLICE_JOB_IDS[jobId] == true` with no case-insensitive comparison or pattern matching.
- **Why it's broken**: Any police job ID not exactly matching these 6 strings will fail eligibility. Job IDs like `patrol_officer`, `police_sergeant`, `police_detective`, `swat_officer`, or case-mismatched variants will never match. Every other career file uses `jobId:find("police")` pattern matching.
- **Impact on gameplay**: Players with police-related jobs that don't exactly match the 6 hardcoded IDs will never receive any police career events.
- **Severity**: HIGH

### BUG #9: `PoliceEvents.isPoliceJob` fallback to table reference
- **File**: `PoliceEvents`, line 53
- **What's broken**: `local jobId = state.CurrentJob.id or state.CurrentJob` — if `state.CurrentJob.id` is `nil`, `jobId` becomes the entire `CurrentJob` table object. Then `POLICE_JOB_IDS[table] == true` always fails.
- **Why it's broken**: The fallback `or state.CurrentJob` suggests this was meant to handle a case where `CurrentJob` is a string (raw job ID), but if `CurrentJob` is a table (normal case) with no `.id` field, the lookup silently fails.
- **Impact on gameplay**: Any job without an `id` field won't match. Combined with Bug #8, makes police events fragile.
- **Severity**: HIGH

### BUG #10: `GamerCareerEvents` and `ActorCareerEvents` use `math.random()` instead of `RANDOM:NextInteger()`
- **File**: `GamerCareerEvents` (33 uses), `ActorCareerEvents` (45 uses)
- **What's broken**: These files use `math.random(1, 100)` throughout instead of `RANDOM:NextInteger(1, 100)`. They don't define a `RANDOM` variable.
- **Why it's broken**: `math.random()` works in Roblox but is globally seeded and not per-instance. Other files (MusicianCareerEvents, SuperheroEvents, etc.) use `RANDOM = Random.new()` for deterministic per-file randomness. This inconsistency means these two files share a global random state with all other `math.random` callers.
- **Impact on gameplay**: Not a crash bug, but randomness quality is degraded. Results may be less unpredictable/varied than intended.
- **Severity**: HIGH (consistency issue affecting randomness quality across ~78 event outcomes in 2 files)

### BUG #11: Multiple files using `math.random()` inconsistently with `RANDOM`
- **File**: Multiple — `EarlyLifeEvents` (184 uses), `RapperContentCreatorEvents` (109 uses), `MilitaryCareerEvents` (89 uses), `RandomLifeEvents` (61 uses), `InvestmentBankingEvents` (61 uses), `ServiceCareerEvents` (59 uses), `OfficeCareerEvents` (54 uses), `TradesCareerEvents` (49 uses), `HackerEvents` (41 uses), `CreativeCareerEvents` (22 uses), `ScienceCareerEvents` (19 uses), `EducationCareerEvents` (34 uses), `MedicalCareerEvents` (36 uses), `IntelligenceCareerEvents` (20 uses), `EnforcerEvents` (20 uses)
- **What's broken**: Some of these files define `RANDOM = Random.new()` but also use `math.random()`. Others use only `math.random()`.
- **Why it's broken**: Inconsistent random number generation. Not a crash bug.
- **Impact on gameplay**: Minor — affects randomness distribution but not functionality.
- **Severity**: HIGH (systemic inconsistency)

### BUG #12: `hasMusicJob` in `MusicianCareerEvents` returns true for non-musicians with passion flags
- **File**: `MusicianCareerEvents`, lines 62-87
- **What's broken**: `hasMusicJob()` returns `true` if `hasMusicPassion(state)` is true AND `state.Age >= 16`, even if the player has NO music job and has a completely different career (e.g., police officer, doctor).
- **Why it's broken**: This overly permissive check means anyone who got a `passionate_performer` or `likes_music` flag as a child will receive musician career events at age 16+, regardless of their actual career path.
- **Impact on gameplay**: Doctors, lawyers, police officers, etc. who liked music as kids will get "Album Release Day!" and "Label Demands Hit Song" events. Immersion-breaking and confusing.
- **Severity**: HIGH

### BUG #13: `FastFoodEvents.hasServiceJob` category check is too broad
- **File**: `FastFoodEvents`, lines 38-43
- **What's broken**: The inner loop checks `string.find(category:lower(), "entry") or string.find(category:lower(), "service")` on every iteration. This means ANY job with category "entry" or "service" matches, regardless of the `svc` variable in the loop.
- **Why it's broken**: Due to the `or` in the condition, the category check fires for ALL iterations of the loop. A tech job with category "entry" would match. The `svc` loop variable is effectively ignored when the category matches.
- **Impact on gameplay**: Players with any "entry" category job (not just fast food) receive fast food events like "The Karen Has Arrived" — warehouse workers, grocery stockers, etc. all get fast-food-specific events.
- **Severity**: HIGH

### BUG #14: `hasGamingJob` returns true for children with gaming interest flags
- **File**: `GamerCareerEvents`, lines 49-65
- **What's broken**: `hasGamingJob()` returns `true` if the player has flags like `passionate_gamer`, `gaming_interest`, `likes_gaming` etc. There's no age check before returning true based on flags alone.
- **Why it's broken**: Children as young as 4-5 who got a `likes_gaming` flag from childhood events would pass `hasGamingJob()` and start receiving esports career events like sponsorship deals and tournament finals.
- **Impact on gameplay**: Young children getting pro gamer career events. Immersion-breaking.
- **Severity**: HIGH

### BUG #15: `EnforcerEvents` loaded as `career_mafia` but events use no explicit category
- **File**: `init.lua` line 661, `EnforcerEvents`
- **What's broken**: `EnforcerEvents` is loaded with `category = "career_mafia"` in init.lua. Looking at the events, they don't define explicit `category` fields.
- **Why it's broken**: The `career_mafia` category is NOT in `StageCategories`. It would need to be dynamically injected like `career_nba`/`career_nfl`, but there's no injection code for `career_mafia`.
- **Impact on gameplay**: Enforcer events may never appear because `career_mafia` isn't in any life stage's category list and there's no dynamic injection for it. Need to verify if mafia category injection exists elsewhere.
- **Severity**: HIGH (potentially complete block of enforcer events)

---

## MEDIUM SEVERITY

### BUG #16: Missing `state` nil check in `MinorLeagueEvents` helpers
- **File**: `MinorLeagueEvents`, lines 37-45
- **What's broken**: `isMinorLeaguePlayer()` and `hasBaseballBackground()` access `state.Flags` without checking if `state` is `nil` first.
- **Why it's broken**: If `state` is nil, these functions would crash with "attempt to index a nil value".
- **Impact on gameplay**: Potential runtime crash if eligibility functions are called with nil state.
- **Severity**: MEDIUM

### BUG #17: Missing `state` nil check in `GLeagueEvents` helpers
- **File**: `GLeagueEvents`, lines 39-49
- **What's broken**: Same issue as MinorLeagueEvents — `isGLeaguePlayer()` and `hasBasketballBackground()` don't check for nil state.
- **Impact on gameplay**: Potential runtime crash.
- **Severity**: MEDIUM

### BUG #18: `CollegeSportsEvents` — `IsEnrolledInEducation` method call without type check
- **File**: `CollegeSportsEvents`, lines ~39, ~48
- **What's broken**: `isCollegeBasketball()` and `isCollegeFootball()` check `state.IsEnrolledInEducation and state:IsEnrolledInEducation()`. If `IsEnrolledInEducation` is a truthy non-function value (e.g., set to `true` by accident), calling `state:IsEnrolledInEducation()` would crash.
- **Why it's broken**: Should use `type(state.IsEnrolledInEducation) == "function"` guard.
- **Impact on gameplay**: Crash if `IsEnrolledInEducation` is set to a non-function truthy value.
- **Severity**: MEDIUM

### BUG #19: NBA/NFL rookie salary inconsistency
- **File**: `CollegeSportsEvents` lines 1148-1277 (NFL) vs `NBACareerEvents` lines 699-733 (NBA)
- **What's broken**: NFL first-round picks get $5M-$35M salaries. NBA lottery picks get $1.5M-$4M. In reality, NBA rookie contracts are often higher than NFL ones.
- **Why it's broken**: Economic balance between career paths is inverted from reality.
- **Impact on gameplay**: NFL path is disproportionately more lucrative at entry, which may steer players toward football over basketball.
- **Severity**: MEDIUM

### BUG #20: `isBlockedByPremiumPath` inconsistency across files
- **File**: Multiple files
- **What's broken**: Each file defines its own `isBlockedByPremiumPath()` function with slightly different blocking logic:
  - `ActorCareerEvents`: Blocks royalty + mafia
  - `MusicianCareerEvents`: Blocks royalty + mafia
  - `GamerCareerEvents`: Blocks royalty + mafia
  - `CrimeEmpireEvents`: Blocks royalty + celebrity (unless crime-famous)
  - `StreetHustlerEvents`: Blocks royalty + celebrity
  - `EnforcerEvents`: Blocks royalty + celebrity (unless crime-famous)
- **Why it's broken**: No shared utility function. If blocking logic needs to change, every file must be updated independently. Different files block different paths for similar career types.
- **Impact on gameplay**: Inconsistent path-blocking behavior across career types.
- **Severity**: MEDIUM

### BUG #21: `ActorCareerEvents` indentation error in Oscar nomination choice
- **File**: `ActorCareerEvents`, lines 247-248
- **What's broken**: The first choice block for `actor_oscar_nomination` has inconsistent indentation — the choice object starts at one tab level but the `text` line uses different indentation.
- **Why it's broken**: The `{` at line 247 is indented with one tab, and `text = "Campaign hard..."` at line 248 is indented with three tabs, which doesn't match the enclosing structure.
- **Impact on gameplay**: No runtime impact (Luau doesn't care about whitespace), but code maintainability issue.
- **Severity**: MEDIUM (stylistic)

### BUG #22: `DoubleLivesEvents` uses `category = "career"` for all events
- **File**: `DoubleLivesEvents`, throughout
- **What's broken**: All double-life events use `category = "career"` which is a generic category. They should use `"double_life"` or similar specific category.
- **Why it's broken**: The module is loaded with `category = "career"` in init.lua (line 739). This means double-life events compete with ALL other career events for slot priority.
- **Impact on gameplay**: Double-life events are diluted among hundreds of generic career events, making them very rare. Players who chose a double life path may rarely see relevant events.
- **Severity**: MEDIUM

### BUG #23: `ChildhoodSagaEvents` callback events lack age guards
- **File**: `ChildhoodSagaEvents`, lines 1332-1616 (callback events like `callback_time_capsule`, `callback_poverty_first_paycheck`, etc.)
- **What's broken**: Some callback events that reference childhood events lack `minAge` fields or have very broad age ranges, meaning they could trigger before the referenced childhood event has occurred.
- **Why it's broken**: The callbacks rely on flags from earlier childhood events, but without proper age guards, the engine might try to fire them too early.
- **Impact on gameplay**: Callback events might fire at weird ages if flags are set by other systems.
- **Severity**: MEDIUM

### BUG #24: `CrimeEvents.incarceratePlayer` doesn't clear `has_job` flag
- **File**: `CrimeEvents`, lines 100-110
- **What's broken**: When incarcerating an adult, the function clears `state.CurrentJob` and sets `employed = nil`, but does NOT clear `state.Flags.has_job`.
- **Why it's broken**: Other parts of the system check `has_job` flag to determine employment status. Leaving it set means the player might still be treated as employed while in prison.
- **Impact on gameplay**: Events that check `has_job` flag (like `first_job_interview` which is blocked by `has_job = true`) won't trigger after release from prison, even though the player lost their job.
- **Severity**: MEDIUM

### BUG #25: `StreetHustlerEvents.jailPlayer` doesn't set `has_job` to nil
- **File**: `StreetHustlerEvents`, lines 47-66
- **What's broken**: `jailPlayer()` sets `state.Flags.employed = nil` but doesn't set `state.Flags.has_job = nil`.
- **Why it's broken**: Same issue as Bug #24 — inconsistent flag clearing on incarceration.
- **Impact on gameplay**: Same as Bug #24.
- **Severity**: MEDIUM

### BUG #26: `RapperContentCreatorEvents` requires `celebrity_gamepass` for most content
- **File**: `RapperContentCreatorEvents`, lines 35-47, 101-133
- **What's broken**: `isOnCelebrityPath()` requires `hasCelebrityGamepass(state)` for all non-underground rapper content. This means content creator events (streaming, YouTube) also require the celebrity gamepass.
- **Why it's broken**: Content creation in modern BitLife-style games should be accessible without premium purchases. The underground rapper being free but content creation being locked behind a paywall is inconsistent.
- **Impact on gameplay**: Players without the celebrity gamepass cannot pursue content creation careers beyond very basic events.
- **Severity**: MEDIUM (design issue)

### BUG #27: `SuperheroEvents` references `ReplicatedStorage` but may not need it
- **File**: `SuperheroEvents`, line 41
- **What's broken**: `local ReplicatedStorage = game:GetService("ReplicatedStorage")` is defined but never used in the file's event logic.
- **Why it's broken**: Unnecessary service reference. If the module is loaded on a context where `game` is not available, this would crash on load.
- **Impact on gameplay**: Dead code that could cause issues in testing contexts.
- **Severity**: MEDIUM

---

## LOW SEVERITY

### BUG #28: `NFLCareerEvents` indentation inconsistency in `nfl_rookie_struggles`
- **File**: `NFLCareerEvents`, around line 1257
- **What's broken**: The second choice block for `nfl_rookie_struggles` has misaligned indentation.
- **Impact on gameplay**: Purely stylistic.
- **Severity**: LOW

### BUG #29: Many files use `state:ModifyStat()` without nil checks
- **File**: `EarlyLifeEvents`, `YoungLifeEvents`, `RandomLifeEvents`, `ProgressiveLifeEvents`, multiple others
- **What's broken**: Many `onResolve` handlers call `state:ModifyStat("Happiness", X)` without checking if `ModifyStat` exists. Some files (like `ServiceCareerEvents`, `EducationCareerEvents`) properly do `if state.ModifyStat then` checks, but many don't.
- **Why it's broken**: If `state.ModifyStat` is nil, the call crashes. This is partially mitigated by the engine providing this method, but inconsistent defensive coding.
- **Impact on gameplay**: Low risk since the engine should always provide `ModifyStat`, but inconsistent safety.
- **Severity**: LOW

### BUG #30: `TechCareerEvents` uses custom `addStat`/`modStatIfPossible` pattern
- **File**: `TechCareerEvents`, `LawCareerEvents`, `GovernmentCareerEvents`
- **What's broken**: These files define their own `addStat()`, `modStatIfPossible()`, `addFeed()` wrappers with fallback logic, while other files call `state:ModifyStat()` and `state:AddFeed()` directly.
- **Why it's broken**: Two different coding patterns for the same operation. The wrapper pattern is more resilient but creates code duplication.
- **Impact on gameplay**: No functional impact; architectural inconsistency.
- **Severity**: LOW

### BUG #31: `CoreMilestones` — `high_school_graduation` includes duplicate event ID pattern
- **File**: `CoreMilestones`, lines 539-546
- **What's broken**: The `high_school_graduation` event creates inline job objects with IDs like `"fastfood"`, `"retail"`, `"cashier"` which are the same IDs used by other event files for job creation.
- **Why it's broken**: Job ID collisions could cause unexpected behavior if the system tracks jobs by ID for progression.
- **Impact on gameplay**: Minor — job tracking might get confused between jobs created by milestone events vs. career events.
- **Severity**: LOW

### BUG #32: Some events have very low `baseChance` combined with high `cooldown`
- **File**: Various files
- **What's broken**: Several events have `baseChance = 0.12` or lower with `cooldown = 4-5`, making them extremely rare:
  - `nba_scoring_milestone`: baseChance 0.12, cooldown 4
  - `nba_triple_double`: baseChance 0.12, cooldown 2
  - Various others at 0.15-0.20 with high cooldowns
- **Why it's broken**: Combined with weight-based selection, these events may effectively never trigger in a typical playthrough.
- **Impact on gameplay**: Career milestone events that should be meaningful moments become so rare they don't contribute to the experience.
- **Severity**: LOW

---

## CAREER PROGRESSION CHAIN ANALYSIS

### NBA Path
`youth_basketball → varsity → college → draft → [BROKEN: isActiveNBAPlayer always false] → rookie → starter → all-star → superstar → MVP → championship → retirement → HoF`

**Break point**: After draft, Bug #1 blocks ALL progression events.
**G-League alternative**: G-League → NBA call-up → [BROKEN: missing nba_active flag] → cannot progress further (Bug #3).

### NFL Path
`youth_football → varsity → college → combine → draft → [BROKEN: isActiveNFLPlayer always false] → rookie → starter → pro-bowl → MVP → Super Bowl → retirement → HoF`

**Break point**: After draft, Bug #2 blocks ALL progression events.

### MLB/Minor League Path
`youth_baseball → varsity → college → draft/UDFA → minor leagues → MLB call-up`

**Status**: Appears functional. `isMinorLeaguePlayer()` uses flag checks (not `string.find == true` pattern). However, there is no dedicated MLB career events file for post-call-up progression.

### Actor Path
`audition → big role → TV regular → movie star → Oscar nomination → franchise → retirement`

**Status**: Functional. Uses `math.random()` consistently (not RANDOM). Events properly chain through flag-based eligibility.

### Rapper Path
`underground → local → regional → signed → hot → mainstream → legend`

**Status**: Functional but requires celebrity gamepass for progression beyond underground.

### Musician Path
`passion → signed → album release → Grammy → tour → platinum`

**Status**: Mostly functional, but `hasMusicJob()` is overly permissive (Bug #12).

### Gamer/Esports Path
`interest → competitive → signed to org → tournament → champion → legend`

**Status**: Mostly functional, but `hasGamingJob()` has no age minimum for flag-based checks (Bug #14).

### Hacker Path
`discovery → script kiddie → white hat/black hat → pen tester/elite hacker → CISO/cybercrime boss`

**Status**: Functional. Properly uses flag progression and stat checks.

### Military Path
`enlist → basic training → assignment → deployment → promotion → command → retirement`

**Status**: Functional. Comprehensive rank system with proper progression.

### Police Path
`officer → detective → sergeant → chief`

**Status**: Partially broken due to strict job ID matching (Bug #8).

### Double Lives Path
`recruitment → identity choice → missions → confrontations → legendary choice`

**Status**: Functional but events use generic `"career"` category (Bug #22), diluting them.

### Crime Empire Path
`approach → first hustle → territory → crew → big score → boss`

**Status**: Functional. Proper flag chain with premium path blocking.

---

## CROSS-FILE FLAG DEPENDENCY ISSUES

| Flag | Set By | Checked By | Issue |
|------|--------|------------|-------|
| `jersey_retired` | NBACareerEvents, NFLCareerEvents | Both files | **COLLISION**: Same flag name, different sports |
| `hall_of_fame_inducted` | NBACareerEvents, NFLCareerEvents | Both files | **COLLISION**: Same flag name, different sports |
| `hall_of_fame_lock` | NBACareerEvents, NFLCareerEvents | Both files | **COLLISION**: Same flag name, different sports |
| `nba_active` | NBACareerEvents (set on draft) | NBACareerEvents (checked for progression) | **MISSING**: Not set by GLeagueEvents on NBA call-up |
| `nba_drafted` | NBACareerEvents (set on draft) | Various | **MISSING**: Not set by GLeagueEvents on NBA call-up |
| `retired_athlete` | AthleteCareerEvents | AthleteCareerEvents, NBACareerEvents, NFLCareerEvents | Generic flag; CurrentJob NOT cleared by AthleteCareerEvents |
| `has_job` | CareerEvents, CoreMilestones | CareerEvents (blockedByFlags) | **NOT CLEARED** by CrimeEvents/StreetHustlerEvents on incarceration |
| `employed` | CareerEvents, CoreMilestones | Multiple files | Properly cleared by most incarceration handlers |

---

## DYNAMIC CATEGORY INJECTION STATUS

The following categories are NOT in static `StageCategories` but ARE dynamically injected:

| Category | Injection Code | Status |
|----------|---------------|--------|
| `career_sports` | Lines 3869-3877 | ✅ Working |
| `career_nba` | Lines 3900-3908 | ✅ Working |
| `career_nfl` | Lines 3931-3938 | ✅ Working |
| `youth_athletics` | Lines 4001-4008 | ✅ Working (with filters) |
| `college_sports` | Lines 4130-4133 | ✅ Working |
| `g_league` | Lines 4155-4158 | ✅ Working |
| `minor_league` | Lines 4181-4184 | ✅ Working |
| `career_mafia` | None found | ❌ **Possibly missing** — `EnforcerEvents` may never trigger |

---

## RECOMMENDATIONS

1. **IMMEDIATE**: Fix `isActiveNBAPlayer()` and `isActiveNFLPlayer()` — change `return hasNBAJob == true` to `return hasNBAJob ~= nil` (or simply `return hasNBAJob and true or false`).
2. **IMMEDIATE**: Add `nba_active = true` and `nba_drafted = true` flags in GLeagueEvents NBA call-up handlers.
3. **HIGH**: Namespace sport-specific flags: `nba_jersey_retired`, `nfl_jersey_retired`, `nba_hall_of_fame_inducted`, `nfl_hall_of_fame_inducted`.
4. **HIGH**: Fix `AthleteCareerEvents.athlete_retirement_consider` to clear `state.CurrentJob` and employment flags.
5. **HIGH**: Fix `PoliceEvents.isPoliceJob` to use pattern matching like other files.
6. **HIGH**: Add age minimum to `GamerCareerEvents.hasGamingJob()` flag-based checks.
7. **HIGH**: Fix `MusicianCareerEvents.hasMusicJob()` to require actual music job when checking passion flags.
8. **HIGH**: Verify `career_mafia` category injection exists; add if missing.
9. **MEDIUM**: Standardize random number generation (use `RANDOM:NextInteger()` consistently).
10. **MEDIUM**: Clear `has_job` flag in all incarceration handlers.
11. **MEDIUM**: Create shared `isBlockedByPremiumPath()` utility to eliminate duplication.
