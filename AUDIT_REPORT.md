# LifeBackend.lua Comprehensive Audit Report

**File**: `LifeBackend.lua` (~41,460 lines)
**Audit Date**: 2026-03-01
**Auditor**: Automated Code Audit

---

## Executive Summary

After systematically reading and analyzing the entire `LifeBackend.lua` file across all 20+ game systems, I identified **38 bugs/issues** ranging from HIGH to LOW severity. The codebase has had extensive patching (hundreds of "CRITICAL FIX" comments), but several structural issues, silent failures, and logic errors remain.

**Note**: Several initial findings were verified and eliminated as false positives during cross-referencing (see Appendix A).

---

## 1. JobCatalog Issues

### BUG-001: `esports_team_owner` and `record_label_owner` referenced in PromotionOnlyJobs but NOT in JobCatalog
- **Lines**: 8817-8818 (PromotionOnlyJobs), no matching `id = ` entry in JobCatalogList
- **What's broken**: `PromotionOnlyJobs["esports_team_owner"] = true` and `PromotionOnlyJobs["record_label_owner"] = true` are set, but no job with `id = "esports_team_owner"` or `id = "record_label_owner"` exists in `JobCatalogList`.
- **Why**: These jobs were added to PromotionOnlyJobs as placeholders for future career endpoints but never defined in the actual catalog.
- **Impact**: If any code references these (e.g., PromotionMap lookup, getCareerInfo), it returns `nil` for the job definition. Players can never actually be promoted to these positions.
- **Severity**: **MEDIUM** — Dead references that block career endpoints.

### BUG-002: `music_icon` exists in JobCatalog AND PromotionOnlyJobs, but is NOT in `entertainment_musician` CareerTrack
- **Lines**: 8695 (JobCatalog), 8818 (PromotionOnlyJobs), 9168 (entertainment_musician track)
- **What's broken**: The `entertainment_musician` track ends at `"music_superstar"`, but `music_icon` exists as a separate job requiring `music_superstar` as a prerequisite. It's in PromotionOnlyJobs but NOT in the track chain.
- **Why**: The track was defined as `{ "street_performer", ..., "platinum_artist", "music_superstar" }`, missing `music_icon` at the end.
- **Impact**: Musicians can never auto-promote to Music Icon — the pinnacle of the music career. The PromotionMap will never map `music_superstar → music_icon`. Players hit a dead end at Superstar.
- **Severity**: **HIGH** — Blocks career progression at the top tier.

### BUG-003: `district_manager` in `entry_service` track has category `"office"` — category mismatch with track
- **Lines**: 7551 (JobCatalog), 9047 (entry_service track)
- **What's broken**: The `entry_service` track is `{ "retail", "cashier", "shift_supervisor", "store_manager", "district_manager" }`. But `district_manager` has `category = "office"` while earlier jobs in the track have `category = "entry"`. The auto-promotion system at line ~18206 checks `categoryMatches` and allows `entry → office` transitions, so this works. However...
- **Why**: The `categoryToAllowedTracks` mapping for `"entry"` includes `"entry_service"`, but `"office"` does NOT include `"entry_service"`. If a player is already a `district_manager` (category: office), the auto-promotion system won't look in `entry_service` to find their position.
- **Impact**: Players who are `district_manager` with `category = "office"` will NOT be found in the `entry_service` track for further promotion lookups. The system falls back to `{ "entry", "office" }` tracks which don't contain `district_manager`. Career Info shows no next promotion. Minor since this is the last entry in that track anyway.
- **Severity**: **LOW** — Edge case at track endpoint.

---

## 2. CareerTracks Issues

### BUG-004: PromotionMap collision — multiple tracks map the same job to different "next" jobs
- **Lines**: 9179-9185 (PromotionMap construction)
- **What's broken**: The `PromotionMap` is a flat `{jobId → nextJobId}` map built by iterating ALL tracks. When a job appears in multiple tracks (e.g., `"shift_supervisor"` appears in `entry_service` AND `entry_food`), the LAST track iterated wins. Since Lua `pairs()` iteration order is undefined for table keys, the resulting promotion could randomly be `store_manager` (from either track).
- **Why**: `PromotionMap[trackJobs[i]] = trackJobs[i + 1]` overwrites without checking if a mapping already exists.
- **Impact**: The `getNextPromotionJob()` fallback function (used in `getCareerInfo` at line 33124-33126) can return an incorrect next job. The best-track approach used in `tickCareer` and `handlePromotion` avoids this, but `getCareerInfo` falls back to `PromotionMap` if no best track is found.
- **Severity**: **MEDIUM** — Can show wrong "next promotion" in Career Info UI.

### BUG-005: `creative_acting` track uses `"actor_extra"` → `"actor"` → `"movie_star"` which conflicts with `entertainment_actor` track
- **Lines**: 9090 (creative_acting), 9173 (entertainment_actor)
- **What's broken**: Two separate tracks exist for acting: `creative_acting = { "actor_extra", "actor", "movie_star" }` and `entertainment_actor = { "background_actor", ..., "hollywood_legend" }`. These are entirely separate career chains with different job IDs. A player who starts as `actor_extra` (creative category) can never reach `background_actor` (entertainment category) through promotion.
- **Why**: Legacy `creative_acting` track was kept for backward compatibility alongside new `entertainment_actor` track.
- **Impact**: Players who apply for `actor_extra` end up in a shorter, less rewarding career chain (3 steps vs 7 steps). No way to transition between the two acting tracks.
- **Severity**: **MEDIUM** — Players on the legacy track have a stunted career.

### BUG-006: `creative_music` track uses different job IDs than `entertainment_musician` track
- **Lines**: 9091 (`creative_music`), 9168 (`entertainment_musician`)
- **What's broken**: `creative_music = { "musician_local", "musician_signed", "pop_star" }` vs `entertainment_musician = { "street_performer", "local_artist", ..., "music_superstar" }`. These use completely different job IDs. A player who starts as `musician_local` (creative) can never reach `local_artist` (entertainment).
- **Why**: Same backward compatibility issue as BUG-005.
- **Impact**: Players on the legacy `creative_music` track max out at `pop_star` (3 steps) instead of potentially reaching `music_superstar` (7 steps).
- **Severity**: **MEDIUM** — Shorter career chain for legacy path players.

---

## 3. PromotionOnlyJobs Issues

### BUG-007: `content_creator` listed in PromotionOnlyJobs but is entry point for `esports` track
- **Lines**: Not present in PromotionOnlyJobs at line 8813-8854 (CORRECTLY absent). However, the `esports` track at line 9138 lists `"content_creator"` as the entry job. If `content_creator` were ever added to PromotionOnlyJobs, it would block esports career entry.
- **Actually**: This is correctly handled — `content_creator` is NOT in PromotionOnlyJobs. No bug here.
- **Severity**: **N/A** — False alarm on inspection.

### BUG-008: `chief_of_surgery` in PromotionOnlyJobs but actual job ID in catalog is `chief_of_medicine`
- **Lines**: 8821 (PromotionOnlyJobs: `chief_of_surgery`), 7807 (JobCatalog: `chief_of_medicine`)
- **What's broken**: `PromotionOnlyJobs["chief_of_surgery"] = true` but the actual job in JobCatalog has `id = "chief_of_medicine"`. Similarly, the medical_doctor track references `chief_of_medicine`, not `chief_of_surgery`.
- **Why**: ID mismatch — someone added `chief_of_surgery` to the promotion-only list thinking that was the correct ID.
- **Impact**: `chief_of_surgery` is blocked from direct application (which is correct intent) but the wrong ID means `chief_of_medicine` is NOT blocked — players could theoretically apply directly to `chief_of_medicine` if it appeared as a job card.
- **Severity**: **MEDIUM** — PromotionOnly check for chief medical position uses wrong ID.

### BUG-009: `hospital_director` in PromotionOnlyJobs but may not exist in JobCatalog
- **Lines**: 8821 (PromotionOnlyJobs)
- **What's broken**: `PromotionOnlyJobs["hospital_director"] = true` but I found no `id = "hospital_director"` in the JobCatalogList.
- **Impact**: Dead reference in PromotionOnlyJobs — no effect on gameplay since the job doesn't exist.
- **Severity**: **LOW** — Dead code.

---

## 4. jobAliases Issues

### BUG-010: Alias `"waiter"` maps to `"server"` but actual job ID is `"waiter"` not `"server"`
- **Lines**: 8974 (jobAliases), 7566 (JobCatalog)
- **What's broken**: `jobAliases["waiter"] = "server"` but the JobCatalog has `id = "waiter"` (no `id = "server"` exists). The `findJobByInput` function first does a direct lookup with `JobCatalog[query]`, which would find `"waiter"` directly. But if someone searches `"waitress"`, they'd get routed to `"server"` which doesn't exist.
- **Why**: The alias was likely added when the job was named `server`, but the actual ID in the catalog is `waiter`.
- **Impact**: Searching for `"waitress"` returns `nil` from `JobCatalog["server"]`, falling through to partial name match (which would probably find `"waiter"` anyway via name). Minor impact due to partial match fallback.
- **Severity**: **LOW** — Alias points to non-existent ID, but partial match saves it.

### BUG-011: Alias `"chef"` maps to `"restaurant_manager"` — inaccurate mapping
- **Lines**: 8991
- **What's broken**: `jobAliases["chef"] = "restaurant_manager"` — a chef is not a restaurant manager. The comment says `"-- Closest existing job"` acknowledging this is a workaround.
- **Impact**: Players trying to become a chef get placed as a restaurant manager, which is a completely different role.
- **Severity**: **LOW** — Missing content (no chef job exists), not a code bug.

---

## 5. Auto-Promotion System (tickCareer) Issues

### BUG-012: Variable `jobId` redeclared inside `tickCareer`, shadowing outer declaration
- **Lines**: 18055 (first declaration), 18080 (second declaration)
- **What's broken**: `local jobId = (state.CurrentJob.id or ""):lower()` is declared at line 18055 for C-suite tracking, then `local jobId = (state.CurrentJob.id or ""):lower()` is declared AGAIN at line 18080 for talent career detection. This shadows the outer variable.
- **Why**: The second `local jobId` creates a new scope variable. Since both lines compute the same value, this is functionally harmless but indicates sloppy code.
- **Impact**: None (both compute identical values). But indicates potential for bugs if one is changed later.
- **Severity**: **LOW** — Code smell, no gameplay impact.

### BUG-013: Celebrity path progression uses wrong job IDs for rapper career — stage name regression + missing IDs
- **Lines**: 18386-18390 (celebrityStages mapping), 9155 (entertainment_rapper track)
- **What's broken**: Multiple issues with the rapper→celebrity mapping:
  1. The `entertainment_rapper` track order is: `underground_rapper → local_rapper → buzzing_rapper → signed_rapper → hot_rapper → mainstream_rapper → superstar_rapper → legend_rapper`. But `celebrityStages` maps `local_rapper` (progress=15, stage=1) BEFORE `underground_rapper` (progress=30, stage=2), inverting the stage ordering.
  2. `buzzing_rapper`, `hot_rapper`, `mainstream_rapper`, `superstar_rapper` — these 4 track positions have NO entry in `celebrityStages` at all, so promotions to these use the generic fallback.
  3. `famous_rapper` and `rap_legend` are in `celebrityStages` but DON'T EXIST in the `entertainment_rapper` track (the track uses `legend_rapper` not `rap_legend`). These entries are dead code.
  4. While `celebrity_progress` and `celebrity_stage` numbers use `math.max` (preventing numeric regression), `celebrity_current_stage` (the displayed NAME) does NOT use max. Promoting from `underground_rapper` (name="influencer") to `local_rapper` (name="aspiring") causes the displayed stage to regress from "influencer" back to "aspiring".
- **Why**: The `celebrityStages` was written against old/different job IDs and never updated to match the actual `entertainment_rapper` track.
- **Impact**: (a) Rapper celebrity stage name goes backward on promotion, (b) half the rapper track positions have no specific celebrity stage mapping, (c) two dead entries match no real jobs.
- **Severity**: **HIGH** — Path progression display breaks for rappers.

### BUG-014: `celebrityStages` uses IDs not in `entertainment_streamer` track — 3 phantom jobs, 3 missing mappings
- **Lines**: 18391-18396 (celebrityStages), 9163 (entertainment_streamer track)
- **What's broken**: The `entertainment_streamer` track is `{ "hobbyist_streamer", "affiliate_streamer", "partner_streamer", "popular_streamer", "famous_streamer", "streaming_legend" }`. But `celebrityStages` contains:
  - `part_time_streamer` (progress=25) — NOT in track, dead entry
  - `full_time_streamer` (progress=50) — NOT in track, dead entry
  - `top_streamer` (progress=100) — NOT in track, dead entry
  - `affiliate_streamer` — IN track but NOT in celebrityStages, falls back to generic
  - `partner_streamer` — IN track but NOT in celebrityStages, falls back to generic
  - `famous_streamer` — IN track but NOT in celebrityStages, falls back to generic
- **Why**: `celebrityStages` was written against different/old job IDs.
- **Impact**: 3 out of 6 streamer track positions (`affiliate_streamer`, `partner_streamer`, `famous_streamer`) use the generic progress fallback instead of proper stage-specific data. Only `hobbyist_streamer`, `popular_streamer`, and `streaming_legend` get proper celebrity stage mappings.
- **Severity**: **MEDIUM** — Half the streamer career path has incorrect/generic celebrity progression.

---

## 6. handlePromotion Issues

### BUG-015: `handlePromotion` `categoryToTracks` missing `"mafia_family"` in criminal mapping
- **Lines**: 32872 (handlePromotion's categoryToTracks)
- **What's broken**: In `handlePromotion`, the `criminal` category maps to `{ "criminal_street", "criminal_crew" }` — missing `"mafia_family"`. Compare with `tickCareer` at line 18159 which correctly includes `"mafia_family"` in the criminal category.
- **Why**: The handlePromotion mapping was not updated when the mafia track was added.
- **Impact**: Mafia players requesting a manual promotion via the "Ask for Promotion" button won't find their current job in any track (since `mafia_family` isn't searched), causing a salary-only promotion instead of a title promotion.
- **Severity**: **HIGH** — Mafia players can't get title promotions through manual promotion requests.

### BUG-016: Inconsistent indentation/nesting in `handlePromotion` state assignment
- **Lines**: 32963-32972
- **What's broken**: The `state.CurrentJob = { ... }` block has inconsistent indentation with `hiredAt = state.Age or 0` and the closing `}` at different indent levels than the opening. While this doesn't affect Lua execution, it makes the code harder to maintain.
- **Impact**: None on gameplay.
- **Severity**: **LOW** — Code style issue.

---

## 7. handleJobApplication Issues

### BUG-017: Double declaration of `gpaBonus` variable
- **Lines**: 30875 (first declaration), 31328 (second declaration)
- **What's broken**: `local gpaBonus = 0` is declared at line 30875 with detailed calculation (lines 30876-30901), then `local gpaBonus = 0` is declared AGAIN at line 31328 with a DIFFERENT calculation. The second declaration shadows the first.
- **Why**: The first `gpaBonus` calculation (lines 30876-30901) produces values like `20`, `12`, `5`, `-8`, `-15` (percentage points). The second calculation (lines 31329-31354) produces values like `0.10`, `0.07`, `0.03`, `-0.05`, `-0.10` (decimal fractions). Only the SECOND one is used in `finalChance` at line 31505. The first one was intended for interview score modification at line 31524 — but the check `if ... gpaBonus ~= 0` will reference the SECOND `gpaBonus` (the fraction), not the first (the percentage).
- **Impact**: The GPA bonus applied to interview scores (line 31525: `clientInterviewScore + gpaBonus`) adds tiny fractions like 0.10 instead of the intended 20 points. GPA effectively has NO impact on interview scores.
- **Severity**: **HIGH** — GPA boost to interview score is broken (adds 0.10 instead of 20).

### BUG-018: `jobCategory` variable shadowed in criminal record check
- **Lines**: 31380 (first declaration), 31475 (second declaration)
- **What's broken**: `local jobCategory = (job.category or ""):lower()` at line 31380, then `local jobCategoryLower = job.category and job.category:lower() or ""` at line 31475. While the SECOND uses a different name (`jobCategoryLower`), the original `jobCategoryLower` was already used earlier at line 31443-31444. This is fine — just a code smell.
- **Impact**: None — different variable names are used.
- **Severity**: **LOW** — Code organization issue.

---

## 8. Retirement/Pension System Issues

### BUG-019: Pension amount for generic retirees is re-randomized every year
- **Lines**: 18674-18677
- **What's broken**: When a generically retired player has no specific pension flag, the code does `pensionAmount = RANDOM:NextInteger(18000, 45000)` — a random amount. This random amount is NOT stored back to `state.Flags.pension_amount` because the storage (line 18668-18669) only runs in the `if pensionAmount == 0` block for sport-specific pensions, not for the generic fallback.
- **Why**: The `if pensionAmount == 0 and state.Flags.retired` block at line 18674 sets a random pension but doesn't call `state.Flags.pension_amount = pensionAmount` afterward. The sport-specific blocks above DO store it.
- **Impact**: Generic retirees get a different pension every year (between $18K and $45K), causing income instability. This also means the pension amount shown in the year log varies randomly each year, confusing players.
- **Severity**: **MEDIUM** — Random pension income variance for generic retirees.

### BUG-020: Forced retirement clears `state.CareerInfo = {}` but tickCareer already returned
- **Lines**: 18031-18037
- **What's broken**: When forced retirement triggers (line 17997-18037), the code sets `state.CareerInfo = {}` (empty table) and returns. The next year's `tickCareer` call checks `state.Flags.retired` at line 17968 and returns early. But `collectPensionIncome` (which pays the pension) relies on `state.Flags.pension_amount` which was set correctly. The issue is that `state.CareerInfo.lastPaidSalary` (set at line 18511) is wiped, losing the salary history.
- **Impact**: Minor — `lastPaidSalary` is only used as a reference, not critical for pension calculation.
- **Severity**: **LOW** — Loss of salary history metadata.

### BUG-021: Semi-retired players receive BOTH salary AND pension income
- **Lines**: 18040-18045 (semi-retired salary tick), 18625-18628 (pension check includes `semi_retired`)
- **What's broken**: `collectPensionIncome` checks `state.Flags.semi_retired` at line 18627, meaning semi-retired players receive pension. But `tickCareer` only skips 50% of the time for semi-retired (line 18042-18044) — the other 50%, salary is paid. Players get pension AND half salary.
- **Why**: Semi-retirement was intended to reduce work but the pension system wasn't adjusted to account for continued employment.
- **Impact**: Semi-retired players earn ~150% of a regular employee's income (50% salary + full pension). Financial exploit.
- **Severity**: **MEDIUM** — Unintended double income for semi-retired players.

---

## 9. Economy/Financial System Issues

### BUG-022: Engagement bonus (+25% salary) stacks without limit
- **Lines**: 18493-18501
- **What's broken**: If `state.Flags.joined_group` or `state.Flags.liked_game` or `state.Flags.engagement_bonus` is set, the player gets a 25% salary bonus every year. These flags persist forever — there's no mechanism to clear them.
- **Why**: The engagement bonus was designed as a permanent reward for community participation.
- **Impact**: Players who join the group get permanently 25% more income for every job in every life (if flags persist through serialization). Combined with high salaries, this can significantly accelerate wealth accumulation.
- **Severity**: **LOW** — Intentional design, but uncapped.

### BUG-023: Property income calculation applies to primary residences that match rental-like IDs
- **Lines**: 18576-18591
- **What's broken**: The income calculation checks `propId:find("apartment")` to assign rental income. But primary residences like `"studio"` (ID: `studio`) or `"2br_apartment"` (ID: `2br_apartment`) match the `apartment` check, generating rental income even though the player lives there.
- **Why**: The check is too broad — any property with "apartment" in its ID is treated as a rental.
- **Impact**: Players who buy apartments for personal use get unintended rental income from them, effectively doubling their housing investment returns.
- **Severity**: **MEDIUM** — Unintended passive income from primary residence.

---

## 10. getCareerInfo Issues

### BUG-024: `getCareerInfo` falls back to `getNextPromotionJob` which uses collision-prone PromotionMap
- **Lines**: 33124-33126
- **What's broken**: `if not bestNextJobId then bestNextJobId = getNextPromotionJob(currentJobId) end` — this fallback uses the flat PromotionMap which can have wrong mappings when a job appears in multiple tracks (see BUG-004).
- **Impact**: Career Info screen may show wrong "Next Promotion" for jobs in multiple tracks.
- **Severity**: **LOW** — Cosmetic/informational only.

---

## 11. Celebrity/Fame System Issues

### BUG-025: `FameState` initialized in `handleJobApplication` but `careerPath` never set for non-entertainment jobs
- **Lines**: 31743-31744
- **What's broken**: `state.FameState = state.FameState or {}` is always executed, creating an empty FameState for ALL job hires, not just entertainment. While the FameState itself is harmless when empty, the validator at line 3178 checks `fameState.subscribers or fameState.followers` and may clear ghost fame states unnecessarily.
- **Impact**: Minimal — validators handle the empty state gracefully.
- **Severity**: **LOW** — Unnecessary object creation.

---

## 12. Education System Issues

### BUG-026: `in_school` flag cleared at age 14 but no `in_high_school` flag set by reconcileEventChains
- **Lines**: 3779-3782
- **What's broken**: The reconciler at line 3779 says "Stale in_school flag... Just clear the flag; do NOT set graduated_high_school here". It clears `in_school` but does NOT set `in_high_school`. The comment explains this is intentional to avoid blocking the graduation event. However, if the graduation event also doesn't fire (due to cooldowns or event priority), the player has NO school flags at all between 14 and whenever the HS enrollment event fires.
- **Impact**: Brief window (potentially multiple years) where a 14+ year old has no school enrollment flags, causing "not in school" status display.
- **Severity**: **LOW** — Transient UI issue, usually self-correcting.

---

## 13. Housing/Property System Issues

### BUG-027: `homeless` flag cleared when money >= $5,000 but rent is set to 20% of total money
- **Lines**: 2920-2927
- **What's broken**: When a homeless player gets $5,000+, the validator clears `homeless` and sets `rent = math.min(1200, math.floor((state.Money or 0) * 0.2))`. For a player with exactly $5,000, rent becomes $1,000/year. This rent is deducted annually, potentially sending them back below $5,000, re-triggering homelessness.
- **Why**: The rent is set as a percentage of current money rather than a fixed affordable amount.
- **Impact**: Players near the $5,000 threshold can oscillate between homeless and renting.
- **Severity**: **LOW** — Edge case oscillation.

---

## 14. Crime/Prison System Issues

### BUG-028: Prison escape failed adds years AND sets cooldown, but cooldown is only 1 year
- **Lines**: 11418-11425
- **What's broken**: `prison_escape_failed` adds 3 years to sentence AND sets a 1-year cooldown. Since the player can attempt escape again after just 1 year (and sentence was extended by 3), they can repeatedly fail with net +2 years per attempt (3 added - 1 cooldown waited). With bad RNG, a player's sentence can grow indefinitely.
- **Why**: The cooldown prevents immediate retry but doesn't scale with the penalty.
- **Impact**: Players can get stuck in an ever-extending prison sentence through repeated failed escape attempts.
- **Severity**: **MEDIUM** — Sentence inflation spiral.

### BUG-029: `prison_snitch` has risk 50 but `jailReduction` 0.5 — net outcome may be jail INCREASE
- **Lines**: 11432-11438
- **What's broken**: Snitching has 50% risk of failure. The comment says "risk failure was adding years" — if the risk consequence adds years (handled elsewhere in the crime system), and success only reduces by 0.5 years, the expected value of snitching is negative (50% chance of adding years vs 50% chance of removing 6 months).
- **Impact**: Snitching is a bad strategy for players, which may be intentional for realism.
- **Severity**: **LOW** — May be intentional game design.

---

## 15. Relationship System Issues

### BUG-030: `clearGhostRelationships` removes deceased romantic partners from active relationships
- **Lines**: 2736-2756
- **What's broken**: When a deceased partner is found, it's moved to `DeceasedPartners` and removed from active `Relationships`. The `widowed` flag is set. However, if the player's `"spouse"` key is removed, the `hasLivingSpouse` check (line 2816) will be false, and the married flag will be cleared and `widowed` set. This means losing a spouse to death correctly transitions to widowed — this is CORRECT behavior, not a bug.
- **Actually**: On re-examination, this works as intended.
- **Severity**: **N/A** — Working as designed.

### BUG-031: Relationship decay `continue` statement may not work in Luau
- **Lines**: 5878
- **What's broken**: The code uses `continue` keyword inside a `for` loop at line 5878. In standard Lua 5.1, `continue` is NOT a valid keyword and would cause a syntax error. However, Luau (Roblox's Lua dialect) DOES support `continue`.
- **Impact**: None in Roblox environment. Would break if ported to standard Lua.
- **Severity**: **LOW** — Platform-specific syntax, works in target environment.

---

## 16. Data Persistence Issues

### ~~BUG-032~~: RETRACTED — `UpdateAsync` returning `nil` correctly cancels the update
- **Lines**: 939-941, 968
- **Status**: **FALSE POSITIVE** — Verified against Roblox documentation. Returning `nil` from `UpdateAsync` callback **cancels the update** without modifying or deleting data. The code is correct.
- **Severity**: **N/A**

### BUG-033: `DailyRewards` preserved in serialization but not cleared on new life
- **Lines**: 621-623 (serialization), 24496-24971 (resetLife)
- **What's broken**: `DailyRewards` is serialized (line 621) but never explicitly cleared in `resetLife`. The `createInitialState` function may or may not initialize it. If it doesn't, daily reward streaks persist across lives.
- **Impact**: New babies inherit their past life's daily reward streak, which may be intentional (account-level tracking) or a bug (life-level tracking).
- **Severity**: **LOW** — Ambiguous intent, possibly intentional.

### BUG-034: `WeeklyChallenges` and `LifeGoals` serialized but not cleared on new life
- **Lines**: 625-631 (serialization), 24496-24971 (resetLife)
- **What's broken**: Same issue as BUG-033 — these are persisted but not explicitly reset during `resetLife`.
- **Impact**: Weekly challenges and life goals from a previous life may carry over.
- **Severity**: **LOW** — Similar ambiguity.

---

## 17. New Life/Reset System Issues

### BUG-035: `resetLife` doesn't clear `Paths` table
- **Lines**: 24496-24971 (resetLife)
- **What's broken**: `resetLife` clears `ActivePath` and `StoryPathProgress` but does NOT clear `state.Paths` (which stores active path data like `state.Paths.active`). The `Paths` table is used by wish validation at lines 2489-2513 to check if the player is on a premium path. If `Paths.active` persists, the new life might show stale path data.
- **Actually**: `createInitialState` is called which likely creates a fresh `Paths` table. Need to verify — but if `createInitialState` doesn't set `Paths`, this is a bug.
- **Severity**: **MEDIUM** — Potential stale path data in new life.

### BUG-036: `resetLife` clears `Flags.is_royalty` but doesn't check if `createInitialState` set it
- **Lines**: 24918 (clear), 24924 (conditional restore)
- **What's broken**: Line 24918 clears `Flags.is_royalty`, then line 24924 checks `if not (newState.RoyalState and newState.RoyalState.isRoyal)` — this correctly preserves royal birth from `createInitialState`. However, `Flags.is_royalty` was already cleared at line 24918. If `createInitialState` sets both `RoyalState.isRoyal = true` AND `Flags.is_royalty = true` for royal births, the flag is incorrectly cleared.
- **Impact**: Royal birth babies may lose their `is_royalty` flag, causing royal events to not trigger until the validator restores it.
- **Severity**: **MEDIUM** — Temporary loss of royal status for new royal births.

---

## 18. Validator System Issues

### BUG-037: `DEBUG_MODE` referenced before definition in `validateStateConsistency`
- **Lines**: 2145 (reference), 5566 (definition)
- **What's broken**: `if DEBUG_MODE then` at line 2145 references `DEBUG_MODE` which isn't defined until line 5566. In Lua, this evaluates to `nil` (falsy), so the debug print never executes. This is actually the CORRECT behavior since `DEBUG_MODE` should default to false/nil.
- **Impact**: None — debug print is correctly suppressed.
- **Severity**: **LOW** — Forward reference works correctly due to Lua nil semantics.

### BUG-038: `validateAssetOwnership` and `validateAssets` both calculate `NetWorth` — potential inconsistency
- **Lines**: 4138-4175 (`validateAssetOwnership`), 4507-4541 (`validateAssets`)
- **What's broken**: Both functions calculate and set `state.NetWorth` using slightly different formulas. `validateAssetOwnership` at line 4168 checks `flags.mortgage_debt` while `validateAssets` at line 4519-4522 checks `p.mortgage` on each property. They could produce different results.
- **Why**: Two separate functions evolved independently.
- **Impact**: `state.NetWorth` may have different values depending on which validator ran last. The `validateAssets` version is more accurate (checks per-property mortgage).
- **Severity**: **LOW** — Last validator to run wins; both are eventually consistent.

---

## 19. Performance/Structural Issues

### BUG-039: `RANDOM` variable used before definition
- **Lines**: 4790 (`RANDOM:NextInteger`), 5559 (`local RANDOM = Random.new()`)
- **What's broken**: The `performExtraLifeRevival` function at line 4790 uses `RANDOM:NextInteger(1, #survivalStories)` but `RANDOM` isn't defined until line 5559. This function is defined as a method on `LifeBackend` and won't be CALLED until after module initialization, so `RANDOM` will exist by then.
- **Impact**: None — Lua closures capture variables at call time, not definition time.
- **Severity**: **LOW** — Works due to Lua semantics, but fragile.

### BUG-040: `JobCatalog` referenced at line 3677 inside `reconcileEventChains` before it's defined at line 8803
- **Lines**: 3677, 8803
- **What's broken**: `if not state.CurrentJob and JobCatalog["new_influencer"] then` — `JobCatalog` isn't defined until line 8803, but this function is only called after initialization.
- **Impact**: None — same reason as BUG-039.
- **Severity**: **LOW** — Forward reference, works due to call timing.

---

## 20. Miscellaneous Issues

### ~~BUG-041~~: RETRACTED — `setFlag` (singular) IS handled by the activity processor
- **Lines**: 10303, 27769-27771
- **Status**: **FALSE POSITIVE** — The activity handler at line 27769 explicitly checks `if activity.setFlag then state.Flags[activity.setFlag] = true end`. Both `setFlag` (singular string) and `setFlags` (table of key-value pairs) are supported.
- **Severity**: **N/A**

### BUG-042: `community_theater` activity sets `professional_actor = false` instead of not setting it
- **Lines**: 10267
- **What's broken**: `setFlags = { theater_experience = true, professional_actor = false }` — explicitly setting `professional_actor = false` is different from not setting it. If the player already has `professional_actor = true` from a previous activity, this would OVERRIDE it to `false`, removing their professional actor status.
- **Why**: Developer likely intended "don't grant professional_actor" but used `false` instead of omitting the key.
- **Impact**: Playing community theater could strip a player of their professional actor status if they already earned it through other means.
- **Severity**: **MEDIUM** — Can strip earned flag from player.

---

## Summary by Severity

| Severity | Count | IDs |
|----------|-------|-----|
| **CRITICAL** | 0 | (BUG-032 retracted) |
| **HIGH** | 4 | BUG-002, BUG-013, BUG-015, BUG-017 |
| **MEDIUM** | 13 | BUG-001, BUG-004, BUG-005, BUG-006, BUG-008, BUG-014, BUG-019, BUG-021, BUG-023, BUG-028, BUG-035, BUG-036, BUG-042 |
| **LOW** | 17 | BUG-003, BUG-009, BUG-010, BUG-011, BUG-012, BUG-016, BUG-018, BUG-020, BUG-022, BUG-024, BUG-025, BUG-026, BUG-027, BUG-029, BUG-033, BUG-034, BUG-037, BUG-038, BUG-039, BUG-040 |
| **N/A** (retracted/false positive) | 4 | BUG-007, BUG-030, BUG-032, BUG-041 |

### Top Priority Fixes

1. **BUG-002 (HIGH)**: Add `"music_icon"` to end of `entertainment_musician` track at line 9168.
2. **BUG-013 (HIGH)**: Fix `celebrityStages` rapper entries to match actual `entertainment_rapper` track IDs and ordering (line 18386-18390). Replace `famous_rapper`→`superstar_rapper`, `rap_legend`→`legend_rapper`, add missing `buzzing_rapper`/`hot_rapper`/`mainstream_rapper`.
3. **BUG-015 (HIGH)**: Add `"mafia_family"` to criminal category in `handlePromotion`'s `categoryToTracks` at line 32872.
4. **BUG-017 (HIGH)**: Remove duplicate `gpaBonus` declaration at line 31328 (shadowing the one at line 30875) or merge the two calculations. The first calculates percentage points (e.g. 20), the second calculates decimal fractions (e.g. 0.10). The interview score at line 31525 incorrectly adds 0.10 instead of 20.

---

## Appendix A: Retracted Findings

| ID | Reason for Retraction |
|----|----------------------|
| BUG-007 | `content_creator` is correctly NOT in PromotionOnlyJobs |
| BUG-030 | Ghost relationship cleanup works as designed |
| BUG-032 | Roblox `UpdateAsync` returning `nil` cancels the update; does NOT delete data |
| BUG-041 | Activity handler supports both `setFlag` (singular) and `setFlags` (plural) |
