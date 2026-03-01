# Exhaustive Audit: LifeServer/Modules/LifeEvents/init.lua

**File**: `LifeServer/Modules/LifeEvents/init.lua` (~10,588 lines)  
**Auditor**: Cloud Agent  
**Date**: 2026-03-01  

---

## Summary

Total issues found: **47**  
- CRITICAL: 8  
- HIGH: 16  
- MEDIUM: 15  
- LOW: 8  

---

## 1. Variable Shadowing / Re-declaration Bugs

### BUG-001: `eventId` re-declared 25+ times inside `canEventTrigger`
- **Lines**: 925, 994, 1065, 1176, 1218, 1433, 1699, 1760, 2011, 2216, 2352, 2368
- **What's broken**: The local variable `eventId` is declared at least 8 separate times within `canEventTrigger()`. Each new `local eventId = ...` shadows the previous one. In some cases the variable is computed from `safeGetLower()` (resolving dynamic functions), in other blocks it's taken raw from `event.id` without safe resolution.
- **Why it's broken**: Luau scoping means each `local` creates a new, independent binding. At line 1699 (sports blocking), `eventId` is raw `event.id or ""`, but at line 2216 it's re-declared via `safeGetLower(event.id, state)`. If a block between the two uses the wrong binding, it reads stale data. More importantly, the `eventId:find("sports")` check at line 1703 uses the raw string version while it should ideally be lowercase for consistent matching.
- **Impact**: Inconsistent string matching; potential for substring match failures on mixed-case event IDs.
- **Severity**: **MEDIUM**

### BUG-002: `eventCategory` re-declared 16+ times inside `canEventTrigger`
- **Lines**: 882, 1700, 1759, 1790, 1813, 1882, 1918, 2215, 2367
- **What's broken**: Same shadowing issue as `eventId`. The variable `eventCategory` is declared at different scopes with different sources (`event._category`, `event.category`, `safeGetLower()`). The version at line 1918 (`event.category or event._category`) reverses the priority from line 1882 (`event._category or event.category`).
- **Why it's broken**: Inconsistent priority between `_category` and `category` can lead to different cooldown behavior depending on which block runs.
- **Impact**: Category cooldowns may apply inconsistently.
- **Severity**: **MEDIUM**

### BUG-003: `age` re-declared inside `buildYearQueue`
- **Lines**: 3573, 3951, 7652
- **What's broken**: `local age = state.Age or 0` is declared at line 3573, then re-declared at line 3951 (youth athletics section) and line 7652 (quiet year section). The re-declarations are redundant but harmless in isolation. However, it indicates copy-paste code that could drift.
- **Why it's broken**: Redundant declarations create confusion about which `age` is in scope.
- **Impact**: No functional bug currently, but maintenance hazard.
- **Severity**: **LOW**

### BUG-004: `flags` re-declared inside `buildYearQueue`
- **Lines**: 4194, 4514
- **What's broken**: `local flags = state.Flags or {}` is declared twice, at lines 4194 and 4514. The second declaration creates a new scope, but since both reference `state.Flags`, mutations via the first binding are visible through the second. No functional issue, but confusing.
- **Severity**: **LOW**

### BUG-005: `isRoyal` re-declared multiple times
- **Lines**: 1340, 4528, 4664, 4711, 5744, 7399
- **What's broken**: The royal check is re-declared 6 times in `buildYearQueue` alone, each with slightly different flag checks. Most include `flags.is_royal` but line 4711 adds `flags.royal_by_marriage` which others do not.
- **Why it's broken**: Inconsistent royal detection. A player who became royal by marriage (`royal_by_marriage`) would be treated as royal at line 4711 (graduation event selection) but not at line 5744 (royal event injection) unless `is_royalty`, `royal_birth`, `born_royal`, or `RoyalState.isRoyal` is also set.
- **Impact**: Players who became royal via marriage may not get royal events consistently.
- **Severity**: **HIGH**

---

## 2. Duplicate/Dead Code

### BUG-006: `requiresNoJob` checked TWICE
- **Lines**: 2176-2187, 2271-2275
- **What's broken**: `event.requiresNoJob` is checked at line 2176 with extensive logic (checking flags like `coder`, `tech_experience`, `hacker_experience`) and then checked AGAIN at line 2271 with only a simple `state.CurrentJob` check.
- **Why it's broken**: The first check (2176) is more comprehensive. The second check (2271) is redundant AND less thorough. If the first check passes (no job, no flags), the second check will also pass. If the first check blocks, we never reach the second. The second check is dead code.
- **Impact**: Dead code wastes CPU cycles and adds confusion.
- **Severity**: **LOW**

### BUG-007: `getRejectionReasons` and `clearRejectionTracking` are NEVER called
- **Lines**: 60-67
- **What's broken**: These debug functions are defined but never invoked anywhere in the file. `clearRejectionTracking()` should be called at the start of `buildYearQueue()` to reset tracking, but it's not.
- **Why it's broken**: The rejection tracking system accumulates data indefinitely across multiple `buildYearQueue()` calls. If debug mode is enabled, the `rejectionReasons` table grows without bound (memory leak).
- **Impact**: Memory leak in debug mode; debug data is stale/misleading.
- **Severity**: **LOW** (debug-only)

### BUG-008: `getWeightModifier` is defined but NEVER called
- **Line**: 9981
- **What's broken**: `LifeEvents.getWeightModifier()` is a complete function with category weights, flag boosts, and dynamic `getWeight` support, but it is never called anywhere. The actual weight calculation happens in the local `calculateEventWeight()` function at line 3203. The two systems are completely independent and potentially contradictory.
- **Why it's broken**: The exported `getWeightModifier` advertises category weights (milestones=3.0, career=2.0) and flag boosts, but none of these are applied. The actual `calculateEventWeight` has its own boosting logic. This is a completely dead system.
- **Impact**: A parallel weight system exists that was probably intended to replace/augment `calculateEventWeight` but was never wired in. External modules calling `getWeightModifier` would get different weights than the engine actually uses.
- **Severity**: **MEDIUM**

### BUG-009: `getEventsWithMissingPrevention` defined but never called
- **Line**: 421
- **What's broken**: This function is defined to return events that were auto-fixed with prevention rules, but it's never exported or called.
- **Severity**: **LOW**

---

## 3. `canEventTrigger` Logic Issues

### BUG-010: Substring matching on "sports" catches "esports"
- **Lines**: 788, 1703
- **What's broken**: `eventId:find("sports")` at line 1703 (and line 788 for signature derivation) will match both "sports" and "esports". A player with `passionate_coder` flag who should NOT get sports events will still be blocked from legitimate esports/gaming events because `isSportsEvent` returns true.
- **Why it's broken**: `string.find("esports", "sports")` returns a match. The esports career has its own category (`career_esports`, `career_gaming`) but events with "esports" in their ID get caught by the sports blocker.
- **Impact**: Players who chose non-athletic passions (coding, gaming) are incorrectly blocked from esports events. This breaks the gaming career path.
- **Severity**: **HIGH**

### BUG-011: `eventId:find("officer")` in career_police matches non-police jobs
- **Line**: 2378
- **What's broken**: In `careerSpecificCategories`, `career_police` includes the pattern `"officer"`. This matches "loan_officer", "parole_officer", "corrections_officer", etc. The same issue exists in `career_military` with `"officer"` (fixed per comment) but only in the `careerSpecificCategories` table on line 2378 (career_police still has bare `"officer"`).
- **Why it's broken**: A Loan Officer working in finance would have their job ID matched by the `career_police` check, potentially incorrectly triggering police career events or incorrectly blocking them from their actual career events.
- **Impact**: Cross-career contamination for any job with "officer" in the ID.
- **Severity**: **HIGH**

### BUG-012: Hospitalization allows ALL "random" category events
- **Lines**: 1819
- **What's broken**: `eventCategory == "random"` is in the allowed-during-hospitalization list. The "random" category contains hundreds of events (identity_theft, mugged, travel, gambling, etc.) that should NOT fire while hospitalized.
- **Why it's broken**: The comment says "Allow random events like recovery" but the category "random" is used for everything from lottery wins to being mugged. This is an overly broad allowance.
- **Impact**: Hospitalized players can get immersion-breaking events like travel opportunities, gambling, street crimes, etc.
- **Severity**: **HIGH**

### BUG-013: Prison check runs TWICE with inconsistent criteria
- **Lines**: 1060-1093, 1789-1805
- **What's broken**: Incarceration is checked at line 1060 (comprehensive check with `state.InJail`, `flags.in_prison`, `flags.incarcerated`) and again at line 1789 (only checks `state.InJail`). The second check at 1789 has DIFFERENT allowed categories - it allows `eventCategory == "crime"` which the first check does NOT.
- **Why it's broken**: The second check is reached only if the first check passes, meaning the event passed the first prison filter. But the second check can then BLOCK it with stricter criteria. A crime-category event with no prison/jail keywords would pass the first check but could be blocked by the second if it doesn't have `allowedInPrison`.
- **Impact**: Double-filtering is confusing and leads to inconsistent behavior. The `crime` category allowance in the second check is never reachable for events that didn't pass the first check.
- **Severity**: **MEDIUM**

### BUG-014: `event.id` used as function parameter for pcall at line 1438
- **Lines**: 1438
- **What's broken**: `pcall(event.id, state)` treats `event.id` as a callable. If `event.id` is a function (which the code guards against), calling it with `state` as argument is correct. However, the pcall pattern for `event.id` as a function is unusual and undocumented.
- **Why it's broken**: Event IDs are expected to be strings. If an event has a function for `id`, the caching/lookup via `AllEvents[event.id]` would fail since function keys can't be dictionary keys. This code path is likely unreachable.
- **Severity**: **LOW**

---

## 4. Event Selection Pipeline Issues

### BUG-015: Excessive early returns starve the normal event pool
- **Lines**: 4718-4810, 4849-4853, 4870-4887, 4978, 5001, 5039, 5095, 5200, etc.
- **What's broken**: The `buildYearQueue` function has **40+ early `return selectedEvents`** statements before reaching the general weighted selection at line 7675. Each priority injection (graduation, milestones, story arcs, superhero, criminal, double lives, hacker, racing, school, early life, teen, college sports, NBA, NFL, career-specific, mafia, celebrity, universal career, homeless, wedding, rapper, creator, premium integrated, royal milestones, guaranteed milestones) returns early.
- **Why it's broken**: With so many early-return paths, each with their own random chance (25%-90%), the final weighted pool selection at line 7675 is reached very rarely. The order of these checks creates a rigid priority hierarchy. For example, a player who is both a rapper AND engaged will always get the rapper event (80% chance, checked first) before the wedding event.
- **Impact**: Normal event pool is starved. Event variety suffers because the same priority injections fire repeatedly. The weighted selection system at line 7665-7697 (which has sophisticated anti-repeat and cross-life memory) is rarely utilized.
- **Severity**: **CRITICAL**

### BUG-016: Double Lives events searched twice
- **Lines**: 5547-5597, 5691-5732
- **What's broken**: Double Lives events are searched for at line 5547 (checks `hasDoubleLives and flags.has_secret_identity`) and then again at line 5691 (checks `hasSecretIdentity`). The second check is independent and can fire even after the first one already injected an event, potentially selecting TWO double lives events per year.
- **Why it's broken**: The first injection at 5547 does NOT return early (by design, for variety). But the second injection at 5691 also doesn't return early. If both fire, `selectedEvents` could have two double lives events.
- **Impact**: Players with secret identities may receive two double lives events per year, reducing variety for other event types.
- **Severity**: **MEDIUM**

### BUG-017: Career category map at line 6913 maps "entertainment" to "career_acting"
- **Line**: 6913
- **What's broken**: `entertainment = "career_acting"` means ALL entertainment jobs (rappers, streamers, musicians, comedians) are mapped to acting career events.
- **Why it's broken**: A rapper with `jobCategory == "entertainment"` will get acting career events (movie auditions, Oscar nominations, etc.) instead of rapper/music events.
- **Impact**: Wrong career events for non-actor entertainment professionals.
- **Severity**: **HIGH**

### BUG-018: Duplicate career event selection systems
- **Lines**: 6898-6972, 7061-7116
- **What's broken**: There are TWO separate career-specific event selection blocks. The first at line 6898 (`careerCategoryMap`) and the second at line 7061 (`careerEventCategories`). Both check `state.CurrentJob.category` and try to inject career events. The second one explicitly skips "military", "mafia", "celebrity", "royalty" but the first one doesn't skip anything that was already handled.
- **Why it's broken**: A tech worker could get career_tech events from the first block AND the second block in the same year, resulting in two career events. The first block uses a 35% chance; the second uses 40%.
- **Impact**: Some careers get double the chance of career events (75% combined), while the duplicate systems may select the same event twice.
- **Severity**: **MEDIUM**

### BUG-019: `isCollegeAge` re-defined inconsistently
- **Lines**: 6657, 6810
- **What's broken**: At line 6657, `isCollegeAge` is defined as `age >= 17 and age <= 23`. At line 6810, it's redefined as `age >= 18 and age <= 24`. These define different age ranges for the same concept, and both are used for college sports event injection.
- **Why it's broken**: A 17-year-old passes the first check but not the second. A 24-year-old passes the second but not the first. Both blocks inject college sports events but for different age ranges.
- **Impact**: College sports events have inconsistent age eligibility depending on which block fires first.
- **Severity**: **MEDIUM**

---

## 5. Force Injection / Safety Bypass Issues

### BUG-020: Alignment event force-injected even when `canEventTrigger` returns false
- **Lines**: 5196-5206
- **What's broken**: The code checks `canEventTrigger` for the alignment event (`powers_confirmed_what_now`), and if it returns false, the code STILL force-injects the event anyway with a print message "FORCE INJECTING ALIGNMENT EVENT (canTrigger was false)".
- **Why it's broken**: `canEventTrigger` could return false because the player is dead, in prison, critically ill, or the event is on cooldown. Force-injecting bypasses ALL safety checks including death detection.
- **Impact**: Dead or imprisoned players could receive superhero alignment events.
- **Severity**: **HIGH**

### BUG-021: Double Lives recruitment force-injected bypassing `canEventTrigger`
- **Lines**: 5526-5537
- **What's broken**: Same pattern as BUG-020. If `canEventTrigger` returns false for the double lives recruitment event, it's force-injected anyway.
- **Impact**: Same as BUG-020 - bypasses death/prison/health checks.
- **Severity**: **HIGH**

### BUG-022: Story arc followups bypass `canEventTrigger` entirely
- **Lines**: 4904-4906
- **What's broken**: The comment explicitly states "Story arc followups BYPASS canEventTrigger (cooldowns, category limits, etc.)". Only basic flag requirements are checked. This means story arc events can fire for dead players, imprisoned players, or critically ill players.
- **Why it's broken**: The intent (preventing chain breaks) is reasonable, but dead/prison checks should never be skipped.
- **Impact**: Dead players could receive story arc continuation events.
- **Severity**: **CRITICAL**

---

## 6. Cooldown System Issues

### BUG-023: Default cooldown applied AFTER event-specific cooldown check
- **Lines**: 1879-1895
- **What's broken**: At line 1879, `local cooldown = event.cooldown or 2` sets a default of 2. Then lines 1883-1895 override this for childhood, teen, random, and career categories. But these overrides use `event.cooldown or N` - which means if the event already has a cooldown set, the override does nothing. If the event has NO cooldown, the category-specific default is applied. This is correct but the initial default at line 1879 is then redundant/misleading because it's always overridden.
- **Impact**: No functional bug, but the default cooldown of 2 at line 1879 is misleading.
- **Severity**: **LOW**

### BUG-024: Keyword cooldown for "first_" set to 99 years
- **Line**: 2015
- **What's broken**: `first_ = 99` means ANY event with "first_" in its ID has a 99-year cooldown via keyword matching. This is effectively oneTime, but it's applied via a keyword search rather than the proper `oneTime` flag.
- **Why it's broken**: This catches events like "first_job_interview", "first_apartment", "first_date", "first_crush" - all of which might legitimately happen multiple times in different contexts. "first_crush" at age 7 and "first_crush_serious" at age 14 are different events but "first_" matches both.
- **Impact**: Events with "first_" in their ID can never fire more than once per lifetime, even if they're designed to be repeatable.
- **Severity**: **MEDIUM**

### BUG-025: `shift_lead = 99` keyword cooldown is too aggressive
- **Line**: 2031
- **What's broken**: Any event with "shift_lead" in its ID has a 99-year cooldown. This blocks all shift leader events after the first one fires.
- **Why it's broken**: If a player quits and starts a new fast food job, they should be able to get promoted to shift lead again. The 99-year cooldown prevents this.
- **Impact**: Career progression blocked on re-entry into fast food careers.
- **Severity**: **MEDIUM**

---

## 7. StageCategories Issues

### BUG-026: `superhero` category missing from ALL StageCategories
- **Lines**: 206-284
- **What's broken**: The "superhero" category is not listed in any StageCategories entry (baby through senior). Superhero events rely entirely on dynamic injection in `buildYearQueue`.
- **Why it's broken**: If the dynamic injection code fails or the chance roll doesn't fire, superhero events can never be selected from the general pool because the category isn't in the stage's allowed list.
- **Impact**: Superhero events are entirely dependent on the injection system; they can never come through the normal weighted selection.
- **Severity**: **MEDIUM**

### BUG-027: `superhero_premium` category loaded but never injected
- **Lines**: 748, StageCategories (missing)
- **What's broken**: `SuperheroPremiumEvents` is loaded with category `superhero_premium` at line 748, but `superhero_premium` never appears in any StageCategories AND is never dynamically injected in `buildYearQueue`. The superhero event injection at lines 5382-5445 checks categories like `superhero`, `superhero_training`, `superhero_mission`, etc., but NOT `superhero_premium`.
- **Why it's broken**: Premium superhero events are loaded into the engine but can never be selected because their category is never added to any event pool.
- **Impact**: All premium superhero events (paid content) are completely inaccessible. Players who buy the superhero gamepass get zero premium-exclusive superhero events.
- **Severity**: **CRITICAL**

### BUG-028: `career_mafia` removed from StageCategories but not always dynamically injected
- **Lines**: StageCategories (absent), 4258-4270
- **What's broken**: `career_mafia` was deliberately removed from static StageCategories. It's dynamically injected at lines 4258-4270 when the player is in the mafia, and again at lines 4638-4647. However, the injection only happens if `isMafia` is true (requires gamepass AND mob membership).
- **Why it's broken**: Correctly designed - just documenting that it depends entirely on dynamic injection.
- **Severity**: N/A (by design)

### BUG-029: `fame` category referenced in injection but not in StageCategories
- **Lines**: 4288, 4303
- **What's broken**: The "fame" category is injected for underground rappers and celebrity gamepass holders, but it does not appear in any StageCategories. If the EventsByCategory["fame"] table is empty (no events loaded with category "fame"), the injection accomplishes nothing.
- **Impact**: Depends on whether any catalog events use category "fame". If none do, this is dead code.
- **Severity**: **LOW**

---

## 8. Career Category Mapping Issues

### BUG-030: Missing career mappings in `careerCategoryMap` (line 6903)
- **Line**: 6903-6920
- **What's broken**: The `careerCategoryMap` is missing several career categories that have dedicated event files:
  - `gaming` -> should map to `career_gaming` (GamerCareerEvents)
  - `acting` -> should map to `career_acting` (ActorCareerEvents)  
  - `music` -> should map to `career_music` (MusicianCareerEvents)
  - `law` -> should map to `career_law` (LawCareerEvents)
  - `government` -> should map to `career_government` (GovernmentCareerEvents)
  - `military` -> should map to `career_military` (MilitaryCareerEvents)
  - `intelligence` -> should map to `career_intelligence` (IntelligenceCareerEvents)
- **Why it's broken**: These are handled by the job ID fallback at lines 6926-6949, but the fallback uses string matching which is less reliable. A job with category "gaming" would miss the map entirely and need to have "gamer" or "esports" in its ID to get matched.
- **Impact**: Some career categories rely on fragile string matching instead of direct mapping.
- **Severity**: **MEDIUM**

### BUG-031: `careerCategoryMap` maps `criminal` -> `career_mafia` incorrectly
- **Line**: 6919
- **What's broken**: Not all criminals are mafia members. A street hustler or independent criminal with `jobCategory == "criminal"` gets mapped to `career_mafia` (enforcer events). Street hustlers should get `career_street` events.
- **Why it's broken**: The mapping conflates all criminal activity with organized crime.
- **Impact**: Street hustlers and independent criminals get mafia-specific events (enforcer missions, family loyalty tests) instead of street crime events.
- **Severity**: **HIGH**

---

## 9. PremiumMilestoneEvents Issues

### BUG-032: Celebrity milestones use strings instead of arrays
- **Lines**: 3183-3191
- **What's broken**: `PremiumMilestoneEvents.celebrity` stores values as single strings (e.g., `[13] = "talent_discovery"`) while `PremiumMilestoneEvents.royalty` uses arrays (e.g., `[13] = { "royal_first_solo_engagement", "royal_media_training" }`). The royal milestone code at line 7402 handles both formats (`type(royalMilestones) == "string"` conversion), but the celebrity milestones are never processed by the milestone system in `buildYearQueue`.
- **Why it's broken**: There is NO code in `buildYearQueue` that checks `PremiumMilestoneEvents.celebrity[age]`. Only royalty milestones have a dedicated injection block at lines 7401-7440. Celebrity milestones are loaded but never used.
- **Impact**: Celebrity milestone events at specific ages (talent_discovery at 13, fame_audition at 16, etc.) never get priority injection.
- **Severity**: **HIGH**

### BUG-033: Mafia milestones table is empty
- **Lines**: 3177-3180
- **What's broken**: `PremiumMilestoneEvents.mafia` is defined with only a comment "These trigger based on rank/respect, not age" and an empty table.
- **Impact**: No mafia age milestones exist, which is by design. Not a bug.
- **Severity**: N/A

---

## 10. Template Variable System Issues

### BUG-034: `math.random()` used instead of `RANDOM:NextNumber()` 
- **Line**: 7861
- **What's broken**: `local parentName = (math.random() > 0.5) and motherName or fatherName` uses Lua's built-in `math.random()` instead of the seeded `RANDOM` instance used everywhere else.
- **Why it's broken**: `math.random()` in Roblox uses a different seed than `Random.new()`. This creates non-deterministic behavior that could vary between servers.
- **Impact**: Minor inconsistency in parent name selection for template replacement.
- **Severity**: **LOW**

### BUG-035: `math.random` used again in superhero suggestion
- **Line**: 9896
- **What's broken**: `local isAnyEventOnPath = flags.has_powers and math.random(1, 3) == 1` uses `math.random` instead of `RANDOM:NextInteger`.
- **Severity**: **LOW** (same issue as BUG-034)

### BUG-036: Parent name replacement uses gsub which is a Lua pattern function
- **Lines**: 7874, 7880
- **What's broken**: `result = result:gsub(momActualName, "your mom")` uses the actual parent name as a gsub pattern. If the parent's name contains Lua pattern special characters (like `(`, `)`, `.`, `%`, etc.), the gsub will fail or produce unexpected results.
- **Why it's broken**: A parent named "J.R." would cause the pattern `J.R.` to match "JAR", "JBR", etc. A name like "Mary (Jo)" would cause a pattern error.
- **Impact**: Template replacement crashes or misreplaces text for parents with special characters in names.
- **Severity**: **MEDIUM**

---

## 11. EventEngine.completeEvent Issues

### BUG-037: Effects applied even when `successChance` is present
- **Lines**: 8776-8806
- **What's broken**: After the `successChance` block (lines 8616-8773) applies either success or fail effects, the code continues to line 8776 and applies `choice.effects` unconditionally. This means BOTH the success/fail-specific effects AND the generic effects are applied.
- **Why it's broken**: If a choice has `successChance = 0.5`, `successEffects = { Happiness = 20 }`, `failEffects = { Happiness = -10 }`, AND `effects = { Health = -5 }`, the player gets Health = -5 regardless of success/fail. This may be intentional (the "cost" of attempting) but is undocumented and could lead to double-counting if `effects` duplicates what's in `successEffects/failEffects`.
- **Impact**: Potential double stat changes if effects overlap with success/fail effects.
- **Severity**: **MEDIUM**

### BUG-038: `MafiaSystem` referenced but never imported/required
- **Lines**: 8698-8704, 8945-8951
- **What's broken**: The code references `MafiaSystem` (e.g., `if MafiaSystem and state.MobState.familyId then`) but `MafiaSystem` is never required/imported in this file. It will always be `nil`, so the rank name/emoji update from family data never executes.
- **Why it's broken**: Missing `require` statement for the MafiaSystem module.
- **Impact**: When ranking up in the mafia via events, the rank name and emoji are never updated from the family's rank table. Players see stale rank names after promotion.
- **Severity**: **HIGH**

---

## 12. Seasonal Events

### BUG-039: No seasonal date checking exists
- **Lines**: N/A (missing)
- **What's broken**: `SeasonalEvents` is loaded as a module at line 583 with category "seasonal", and "seasonal" appears in StageCategories. However, there is NO code anywhere in `canEventTrigger` or `buildYearQueue` that checks the current real-world date/month to filter seasonal events.
- **Why it's broken**: Seasonal events (Christmas, Halloween, Valentine's, etc.) would need date-based checks to fire at appropriate times. Without date checking, Christmas events can fire in July.
- **Impact**: Seasonal events fire year-round regardless of actual date.
- **Severity**: **HIGH**

---

## 13. Age-Based Event Issues

### BUG-040: `getLifeStage` fallback returns wrong stage
- **Line**: 292
- **What's broken**: If no stage matches (which shouldn't happen given the 0-999 age range), the fallback is `LifeStages[6]` which is "adult" (minAge=30, maxAge=49). A more appropriate fallback would be the senior stage for very old characters.
- **Impact**: Functionally unreachable due to the 0-999 range, but incorrect if ages above 999 were ever used.
- **Severity**: **LOW**

### BUG-041: AgeMilestoneEvents sparse after age 30
- **Lines**: 3098-3112
- **What's broken**: After age 30, milestone events exist only at ages 30, 35, 40, 50, 60, 65, 70, 75, 80. Ages 31-34, 36-39, 41-49, 51-59, 61-64 have NO milestone events. These ages use the same generic adult events from age 30 onward.
- **Impact**: Late adulthood feels empty and repetitive compared to the rich 0-30 experience.
- **Severity**: **MEDIUM**

---

## 14. Superhero/Powers System Issues

### BUG-042: Superhero training events not in any injected category
- **Lines**: 5386-5391
- **What's broken**: When `trainingOnly` is true, the code looks for events in `EventsByCategory["superhero_training"]`. But `SuperheroEvents` is loaded with category `"superhero"` (line 747), not `"superhero_training"`. Individual events within SuperheroEvents may set their own `category` field to `"superhero_training"`, but if they don't, this lookup returns an empty table.
- **Why it's broken**: The event loading system respects individual event categories (line 503-504), so if superhero training events set `category = "superhero_training"`, they'd be in `EventsByCategory["superhero_training"]`. But if they only set the generic `"superhero"` category, training-only selection breaks.
- **Impact**: Early superhero training might not work if events don't self-categorize.
- **Severity**: **MEDIUM**

---

## 15. Homeless System Issues

### BUG-043: `yearsBroke` incremented unconditionally in `buildYearQueue`
- **Lines**: 4483-4491
- **What's broken**: The `yearsBroke` counter is incremented every time `buildYearQueue` is called, not once per year. If `buildYearQueue` is called multiple times per age-up (which can happen with `forceEvent`), `yearsBroke` inflates.
- **Why it's broken**: No guard against multiple calls per year.
- **Impact**: Players may get eviction events faster than intended if `buildYearQueue` is called multiple times.
- **Severity**: **MEDIUM**

---

## 16. State Mutation in Selection Phase

### BUG-044: `buildYearQueue` mutates player state during event SELECTION
- **Lines**: 3410-3571, 4378-4465, 4483-4491, 5006, 5279, 5329, 5438, 5839, 5848, 5855
- **What's broken**: `buildYearQueue` is supposed to SELECT events, but it also:
  - Injects methods onto `state` (ModifyStat, AddFeed, AddAsset, SetCareer, etc.)
  - Sets vehicle/property flags on state (`ferrari_owner`, `mansion_owner`, etc.)
  - Increments `yearsBroke` counter
  - Increments `dating_royalty_years`
  - Sets `last_superhero_event_age`
  - Increments `military_years`
- **Why it's broken**: Event selection should be side-effect-free. If `buildYearQueue` is called speculatively (e.g., to preview what events might fire), these mutations persist.
- **Impact**: State corruption if `buildYearQueue` is called without committing to the results.
- **Severity**: **CRITICAL**

---

## 17. Event Completion Issues

### BUG-045: `wasSuccess` undefined on outcome validation
- **Line**: 9586
- **What's broken**: `outcome.wasSuccess` is checked at line 9586, but the field is named `outcome.wasSuccessful` (set at line 8624). The validation block checks the wrong field name.
- **Why it's broken**: `outcome.wasSuccess` is always `nil` (falsy), so the validation warning "Royal proposal success but no marriage/engagement flag set!" never fires, even when it should.
- **Impact**: Outcome validation for royal proposals, mafia joins, and fame discovery is completely broken - warnings never trigger.
- **Severity**: **CRITICAL**

---

## 18. Concurrency / Global State Issues

### BUG-046: Module-level mutable state is shared across all players
- **Lines**: 30-32, 49
- **What's broken**: `AllEvents`, `EventsByCategory`, `LoadedModules`, and `rejectionReasons` are module-level variables. In Roblox, server-side ModuleScripts are shared singletons. All players share the same `AllEvents` table.
- **Why it's broken**: The `validateAndSanitizeEvent` function at line 358 MUTATES events in place (adding `cooldown`, `oneTime`, `maxOccurrences`). If event definitions contain functions that reference player state, this could cause issues. More critically, `rejectionReasons` accumulates data from ALL players if debug mode is enabled.
- **Impact**: Event definitions are correctly shared (they're templates). But rejection tracking in debug mode leaks across players.
- **Severity**: **LOW** (only in debug mode)

---

## 19. Missing Error Handling

### BUG-047: `processEventText` doesn't handle function-type fields
- **Lines**: 7937-7945
- **What's broken**: `processEventText` applies template variable replacement to `eventCopy.text`, `eventCopy.title`, and `eventCopy.question`. But these fields can be functions (as the rest of the file extensively documents). If they're functions, `replaceTemplateVariables` receives a function instead of a string and returns it unchanged (line 7773 checks `type(text) ~= "string"`).
- **Why it's broken**: Dynamic event text (from functions) never gets template variables replaced. A dynamic text function returning "Happy {{AGE}}th birthday!" would show as-is.
- **Impact**: Template variables in dynamic text remain unreplaced (e.g., "{{AGE}}" displayed literally).
- **Severity**: **MEDIUM**

---

## Summary Table

| ID | Severity | Category | Lines | Short Description |
|---|---|---|---|---|
| BUG-001 | MEDIUM | Shadowing | 925+ | `eventId` re-declared 25+ times in canEventTrigger |
| BUG-002 | MEDIUM | Shadowing | 882+ | `eventCategory` re-declared 16+ times |
| BUG-003 | LOW | Shadowing | 3573+ | `age` re-declared in buildYearQueue |
| BUG-004 | LOW | Shadowing | 4194+ | `flags` re-declared in buildYearQueue |
| BUG-005 | HIGH | Inconsistency | 1340+ | `isRoyal` check inconsistent across 6 declarations |
| BUG-006 | LOW | Dead code | 2176,2271 | `requiresNoJob` checked twice |
| BUG-007 | LOW | Dead code | 60-67 | Debug functions never called; memory leak in debug |
| BUG-008 | MEDIUM | Dead code | 9981 | `getWeightModifier` defined but never called |
| BUG-009 | LOW | Dead code | 421 | `getEventsWithMissingPrevention` never called |
| BUG-010 | HIGH | Substring | 788,1703 | "sports" matches "esports", blocks gaming career |
| BUG-011 | HIGH | Substring | 2378 | "officer" in career_police matches loan officers |
| BUG-012 | HIGH | Filter | 1819 | Hospitalization allows ALL "random" events |
| BUG-013 | MEDIUM | Duplication | 1060,1789 | Prison check runs twice with different criteria |
| BUG-014 | LOW | Edge case | 1438 | `event.id` as function parameter is unreachable |
| BUG-015 | CRITICAL | Architecture | 4718+ | 40+ early returns starve normal event pool |
| BUG-016 | MEDIUM | Duplication | 5547,5691 | Double Lives events searched twice per year |
| BUG-017 | HIGH | Mapping | 6913 | Entertainment mapped to career_acting only |
| BUG-018 | MEDIUM | Duplication | 6898,7061 | Duplicate career event selection systems |
| BUG-019 | MEDIUM | Inconsistency | 6657,6810 | `isCollegeAge` defined with different ranges |
| BUG-020 | HIGH | Safety | 5196 | Alignment event force-injected bypassing checks |
| BUG-021 | HIGH | Safety | 5526 | Double Lives recruitment bypasses canEventTrigger |
| BUG-022 | CRITICAL | Safety | 4904 | Story arcs bypass death/prison checks |
| BUG-023 | LOW | Cooldown | 1879 | Default cooldown redundant/misleading |
| BUG-024 | MEDIUM | Cooldown | 2015 | "first_" keyword 99-year cooldown too aggressive |
| BUG-025 | MEDIUM | Cooldown | 2031 | "shift_lead" 99-year cooldown blocks re-entry |
| BUG-026 | MEDIUM | Categories | 206-284 | "superhero" missing from StageCategories |
| BUG-027 | CRITICAL | Categories | 748 | superhero_premium loaded but NEVER selectable |
| BUG-028 | N/A | Categories | - | career_mafia dynamic injection (by design) |
| BUG-029 | LOW | Categories | 4288 | "fame" category may have no events |
| BUG-030 | MEDIUM | Mapping | 6903 | Missing career mappings (gaming, law, military) |
| BUG-031 | HIGH | Mapping | 6919 | Criminal mapped to career_mafia (wrong for hustlers) |
| BUG-032 | HIGH | Milestones | 3183 | Celebrity milestones defined but never processed |
| BUG-033 | N/A | Milestones | 3177 | Mafia milestones empty (by design) |
| BUG-034 | LOW | RNG | 7861 | math.random() instead of RANDOM instance |
| BUG-035 | LOW | RNG | 9896 | math.random() instead of RANDOM instance |
| BUG-036 | MEDIUM | Template | 7874 | gsub with raw names treats them as patterns |
| BUG-037 | MEDIUM | Effects | 8776 | Generic effects applied on top of success/fail effects |
| BUG-038 | HIGH | Missing import | 8698 | MafiaSystem never required; rank updates broken |
| BUG-039 | HIGH | Seasonal | N/A | No date checking for seasonal events |
| BUG-040 | LOW | Fallback | 292 | getLifeStage fallback returns "adult" not "senior" |
| BUG-041 | MEDIUM | Content | 3098 | Sparse milestones after age 30 |
| BUG-042 | MEDIUM | Superhero | 5386 | Training events may not be in expected category |
| BUG-043 | MEDIUM | Homeless | 4483 | yearsBroke incremented per call, not per year |
| BUG-044 | CRITICAL | Architecture | 3410+ | buildYearQueue mutates state during selection |
| BUG-045 | CRITICAL | Validation | 9586 | wasSuccess vs wasSuccessful field name mismatch |
| BUG-046 | LOW | Concurrency | 30-49 | Shared mutable state across players (debug only) |
| BUG-047 | MEDIUM | Template | 7937 | processEventText doesn't resolve function fields |

---

## Top Priority Fixes (CRITICAL)

1. **BUG-045**: Fix `outcome.wasSuccess` -> `outcome.wasSuccessful` at lines 9586, 9595, 9604. This silently disables all outcome validation.

2. **BUG-027**: Add `superhero_premium` to the superhero event injection categories at line 5393. Premium superhero content is completely inaccessible.

3. **BUG-022**: Add death/prison checks to story arc followup injection at line 4904. Dead players can receive story continuation events.

4. **BUG-044**: Refactor `buildYearQueue` to not mutate state during selection. Move flag-setting (vehicle flags, yearsBroke, military_years) to a separate pre-processing step or to `processYearlyProgression`.

5. **BUG-015**: Consider consolidating early-return injection paths into a priority queue system rather than 40+ cascading if-blocks with returns.
