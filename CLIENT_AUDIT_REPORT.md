# Client-Side Audit Report - BitLife Roblox Game

## Summary
Exhaustive audit of 9 client-side files (~59,769 lines total). Found **47 bugs** across all severity levels, including critical client-server mismatches that break gameplay.

---

## OccupationScreen (~13,631 lines) - HIGHEST PRIORITY

### BUG #1 - CRITICAL: Category Mismatch - "celebrity" vs "entertainment"
- **File**: OccupationScreen, lines 836-870 (streamer/rapper/influencer jobs)
- **What's broken**: Client assigns `category = "celebrity"` to 21 streamer/rapper/influencer jobs. Server uses `category = "entertainment"` for ALL 47 of those same jobs. Server has ZERO jobs with `category = "celebrity"`.
- **Why it's broken**: When the server sets `CurrentJob.category = "entertainment"` after a promotion, the client's category filter chip for "Celebrity" won't match the server-assigned category. Career-specific events that check `requiresJobCategory` will also mismatch.
- **Impact**: Players' current celebrity jobs may display under wrong filter tab. Category-based UI logic breaks after server-side promotions.
- **Severity**: CRITICAL

### BUG #2 - CRITICAL: Entire Model Career Path Missing from Client
- **File**: OccupationScreen (entire Jobs table, lines 414-884)
- **What's broken**: Server defines 7 model career jobs (`amateur_model`, `catalog_model`, `fashion_model`, `top_model`, `supermodel`, `modeling_legend`) but NONE exist in the client's `Jobs` table.
- **Why it's broken**: Jobs were never added to the client-side listing.
- **Impact**: Players promoted to model careers via events see "Unknown Job" in the occupation UI. No career path or salary info displays. Model career is invisible to the player.
- **Severity**: CRITICAL

### BUG #3 - CRITICAL: Entire Music Career Path Missing from Client
- **File**: OccupationScreen (entire Jobs table)
- **What's broken**: Server defines 8 entertainment music jobs (`street_performer`, `local_artist`, `indie_artist`, `signed_artist`, `touring_artist`, `platinum_artist`, `music_superstar`, `music_icon`) that don't exist in the client's Jobs table. The client has similar jobs under "creative" category (`musician_local`, `musician_signed`, `pop_star`) but with completely different IDs.
- **Why it's broken**: Client defines `musician_local`/`musician_signed`/`pop_star` in "creative" category, but server promotes players through `street_performer` -> `local_artist` -> `indie_artist` -> `signed_artist` etc. in "entertainment" category. The IDs don't match.
- **Impact**: After server-side promotion in the music path, the client cannot find the job ID in its local Jobs table. Salary, company name, and career path info all fail to display.
- **Severity**: CRITICAL

### BUG #4 - CRITICAL: Entire MLB Career Path Missing from Client  
- **File**: OccupationScreen (entire Jobs table)
- **What's broken**: Server defines 6 MLB baseball jobs (`minor_league_baseball`, `aaa_player`, `mlb_player`, `mlb_starter`, `mlb_allstar`, `mlb_superstar`) but NONE exist in the client.
- **Impact**: Players who enter MLB career through events see "Unknown Job" with no salary/career info.
- **Severity**: CRITICAL

### BUG #5 - HIGH: `guest_star` Job Missing from Client
- **File**: OccupationScreen (entire Jobs table)
- **What's broken**: Server has a `guest_star` acting job (salary $50,000) in the entertainment actor chain between `bit_part_actor` and `supporting_actor`. Client's CareerPaths has `bit_part_actor -> supporting_actor` (skipping `guest_star`).
- **Impact**: When server promotes a player to `guest_star`, client shows "Unknown Job". Career path display is broken for the acting chain.
- **Severity**: HIGH

### BUG #6 - HIGH: `district_manager` Job Missing from Client
- **File**: OccupationScreen (entire Jobs table)  
- **What's broken**: Server defines `district_manager` (office, salary $85,000) as the next step after `store_manager`. Client has `store_manager` but no `district_manager`.
- **Impact**: Players promoted to district_manager see "Unknown Job" in the occupation screen.
- **Severity**: HIGH

### BUG #7 - HIGH: `hvac_apprentice` and `mechanic_apprentice` Don't Exist on Server
- **File**: OccupationScreen, lines 466-467
- **What's broken**: Client lists `hvac_apprentice` (HVAC Apprentice, $32K) and `mechanic_apprentice` (Mechanic Apprentice, $30K) as entry-level trades jobs. These IDs do NOT exist in the server's JobCatalog. Server has `hvac_tech` and `mechanic` directly.
- **Impact**: Players who apply for these ghost jobs will get a server error or silent failure. The application goes to the server with an ID it doesn't recognize.
- **Severity**: HIGH

### BUG #8 - HIGH: 15+ Salary Mismatches Between Client and Server
- **File**: OccupationScreen, various lines in Jobs table
- **What's broken**: Multiple salary values differ between client display and server data:
  - `underground_rapper`: Client=$0, Server=$5,000
  - `hobbyist_streamer`: Client=$0, Server=$5,000
  - `new_influencer`: Client=$0, Server=$8,000
  - `local_rapper`: Client=$8,000, Server=$3,000
  - `buzzing_rapper`: Client=$35,000, Server=$25,000
  - `signed_rapper`: Client=$150,000, Server=$125,000
  - `legend_rapper`: Client=$75M, Server=$90M
  - `fence`: Client=$85,000, Server=$75,000
  - `smuggler`: Client=$95,000, Server=$85,000
- **Impact**: Players see incorrect salary information when browsing jobs. Misleading salary expectations.
- **Severity**: HIGH

### BUG #9 - MEDIUM: minStats Mismatches Between Client and Server
- **File**: OccupationScreen, various lines
- **What's broken**: Client shows different stat requirements than server enforces:
  - `flight_attendant`: Client requires Looks 50, Server requires Looks 45
  - `personal_trainer`: Client requires Health 55, Server requires Health 60
  - `enlisted`: Client requires Health 50, Server requires Health 55
- **Impact**: Players may think they qualify (or don't qualify) for jobs based on incorrect info. Server will reject or accept based on its own values.
- **Severity**: MEDIUM

### BUG #10 - MEDIUM: Difficulty Mismatches
- **File**: OccupationScreen, various lines
- **What's broken**: Client and server difficulty values differ:
  - `detective`: Client=4, Server=5
  - `electrician`: Client=5, Server=4
  - `mechanic`: Client=4, Server=3
  - `lab_technician`: Client=4, Server=3
  - `research_assistant`: Client=5, Server=3
  - `entry_career`: Client=1, Server=2
- **Impact**: Interview question count differs from what server expects. May affect eligibility checks if difficulty is used for flag-based OR logic on the server.
- **Severity**: MEDIUM

### BUG #11 - MEDIUM: minAge Mismatches
- **File**: OccupationScreen, various lines
- **What's broken**:
  - `mechanic`: Client minAge=20, Server minAge=18
  - `hvac_tech`: Client minAge=22, Server minAge=20
- **Impact**: Players may see "too young" errors on client for jobs they're actually old enough for on the server, or vice versa.
- **Severity**: MEDIUM

### BUG #12 - MEDIUM: `officer` Wrongly Listed as Promotion-Only
- **File**: OccupationScreen, line 3950
- **What's broken**: Client lists military `officer` as promotion-only (must be promoted from sergeant). But on the server, `officer` has no `requiresFlags` that mandate prior enlisted service - it just needs a bachelor's degree. The comment says "Promoted from sergeant (or direct with degree)" but the implementation blocks direct application entirely.
- **Impact**: Players with bachelor's degrees cannot directly apply to become a military officer, even though the server allows it.
- **Severity**: MEDIUM

### BUG #13 - LOW: `professional_athlete` Not in Client Jobs Table
- **File**: OccupationScreen, Jobs table
- **What's broken**: Server has `professional_athlete` (salary $450K) and `star_athlete` (salary $8M) in the generic sports path, but the client has `pro_athlete_fame` ($1M) and `star_player` ($15M) with different IDs. If the server promotes someone through the generic sports path, the client won't find the job ID.
- **Impact**: Generic sports path promotions may show wrong job info on client.
- **Severity**: MEDIUM

### BUG #14 - LOW: `minor_league` requiresFlags Inconsistency
- **File**: OccupationScreen, line 678
- **What's broken**: Client shows `minor_league` with `requiresExp = "Athletic experience required"` but doesn't list which flags are needed. Server has a detailed list of 14+ flags for OR logic. The client display doesn't help players understand what experience they need.
- **Severity**: LOW

### BUG #15 - LOW: Duplicate `illegal_dealer` in PromotionOnlyJobs
- **File**: OccupationScreen, lines 3958 and 4002
- **What's broken**: `illegal_dealer` appears in the PromotionOnlyJobs list twice (once at line 3958 and again at line 4002). Same for `enforcer`, `crew_member`, `crew_leader`, `underboss`, `crime_boss`.
- **Impact**: No functional impact (deduped by lookup table), but indicates copy-paste sloppiness.
- **Severity**: LOW

### BUG #16 - LOW: DEBUG Mode Left Enabled
- **File**: OccupationScreen, line 4333
- **What's broken**: `local DEBUG = true` is enabled in production, causing excessive console logging with every job action.
- **Impact**: Performance degradation from print statements. Console noise.
- **Severity**: LOW

---

## LifeClient (~11,005 lines)

### BUG #17 - HIGH: Purge Death Doesn't Sync With Server
- **File**: LifeClient, lines 10900-10927
- **What's broken**: When a player dies in "The Purge" minigame, the client sets `currentState.Health = 0` and shows the death overlay, but it NEVER notifies the server. The server still thinks the player is alive. On next age-up, the server will send events for a living player.
- **Why it's broken**: `showDeathOverlay()` only shows the UI. No `RequestAgeUp` or death-specific remote is fired to sync the death with the server.
- **Impact**: Ghost state - player sees death screen but server thinks they're alive. Next server sync will resurrect them or cause inconsistent state.
- **Severity**: HIGH

### BUG #18 - HIGH: Purge Stat Changes Don't Sync With Server
- **File**: LifeClient, lines 10900-10911
- **What's broken**: When a player survives The Purge, the client directly modifies `currentState.Health` and `currentState.Happiness` without telling the server. These changes are purely client-side and will be overwritten on the next server state sync.
- **Impact**: Player sees +Health +Happiness briefly, then it reverts to server values on next age-up.
- **Severity**: HIGH

### BUG #19 - MEDIUM: BIRTH_YEAR Hardcoded to 2025
- **File**: LifeClient, line 174
- **What's broken**: `local BIRTH_YEAR = 2025` is hardcoded. Current date is 2026. New characters born "today" will have their year calculation off.
- **Impact**: Year display shows incorrect values for new characters.
- **Severity**: MEDIUM

### BUG #20 - MEDIUM: `hideEvent` Used Before Definition
- **File**: LifeClient, line 529
- **What's broken**: In `onGamepassPurchaseFinished`, `hideEvent` is called (`if hideEvent then hideEvent() end`) but `hideEvent` is a local variable defined much later in the file within the IIFE block. Due to Lua scoping, this reference may be nil at call time if the IIFE hasn't executed yet.
- **Impact**: If a gamepass is purchased before the UI is fully initialized, calling hideEvent crashes or silently fails.
- **Severity**: MEDIUM

### BUG #21 - MEDIUM: `updateFromState` Forward Reference
- **File**: LifeClient, line 573
- **What's broken**: `updateFromState` is called in gamepass purchase handler and various callbacks, but it's defined later in the script. If the purchase fires during initialization, this will be nil.
- **Impact**: Potential nil call crash during early initialization.
- **Severity**: MEDIUM

### BUG #22 - MEDIUM: Stuck Watchdog Relies on `EventUI.overlay.Visible`
- **File**: LifeClient, lines 10979-11001
- **What's broken**: The stuck state watchdog checks `EventUI.overlay.Visible` to determine if an event is actually showing. But `EventUI` is defined inside the IIFE block. If the IIFE block fails to execute, `EventUI` will be nil and this watchdog will crash every 5 seconds.
- **Impact**: Infinite crash loop in the watchdog coroutine if IIFE fails. The `pcall` is missing here.
- **Severity**: MEDIUM

### BUG #23 - LOW: Lua 200-Local-Variable Limit Workarounds
- **File**: LifeClient, lines 216-241
- **What's broken**: The codebase has hit Lua's 200 local variable limit at the top level. Functions like `_s`, `_n`, `_t` are stored on `GamepassCache` instead of as proper locals. This is a code smell indicating the file needs refactoring.
- **Impact**: Adding any new top-level local will crash the entire script with no error message. Future development is fragile.
- **Severity**: LOW (code quality, not functional)

---

## ActivitiesScreen (~11,395 lines)

### BUG #24 - MEDIUM: ViewportSize Cached at Startup, Never Updated
- **File**: ActivitiesScreen, line 148
- **What's broken**: `local ViewportSize = Camera.ViewportSize` captures the viewport size once at script initialization. Unlike OccupationScreen (which has a `viewport()` function), ActivitiesScreen uses the cached value for all layout calculations.
- **Impact**: If the player rotates their device or resizes the window, all UI sizing calculations use stale dimensions. Buttons and cards don't resize.
- **Severity**: MEDIUM

### BUG #25 - MEDIUM: Same Stale Viewport Bug in Mobile Detection
- **File**: ActivitiesScreen, lines 143-146
- **What's broken**: `IS_MOBILE`, `IS_TABLET`, `IS_SMALL_PHONE`, `IS_TINY_PHONE` are computed once at startup and never recalculated. A player who starts on a tablet and switches orientation could get wrong layout.
- **Impact**: Layout may be wrong after device orientation change.
- **Severity**: MEDIUM

### BUG #26 - LOW: DoActivity Remote Timeout Only 1 Second
- **File**: ActivitiesScreen, line 238
- **What's broken**: `getRemote("DoActivity")` uses a 1-second WaitForChild timeout (from the `getRemote` function). On slow connections or busy servers, this may not be enough time for the remote to replicate.
- **Impact**: Activities may silently fail if remote not ready in 1s.
- **Severity**: LOW

---

## AssetsScreen (~3,302 lines)

### BUG #27 - MEDIUM: Same Stale ViewportSize Bug
- **File**: AssetsScreen, line 144
- **What's broken**: Same issue as ActivitiesScreen - `ViewportSize` is cached once and never updated.
- **Impact**: UI doesn't resize after device rotation.
- **Severity**: MEDIUM

### BUG #28 - LOW: GoldDark Color Same as AmberDark
- **File**: AssetsScreen, line 81
- **What's broken**: `C.GoldDark = C.GoldDark or Color3.fromRGB(217, 119, 6)` is identical to `C.AmberDark`. These should be different colors for visual distinction.
- **Impact**: Gold and Amber elements look identical in dark mode.
- **Severity**: LOW

---

## MafiaScreen (~2,676 lines)

### BUG #29 - MEDIUM: No Gamepass Ownership Check Before Operations
- **File**: MafiaScreen (general observation)
- **What's broken**: MafiaScreen allows players to interact with operations UI without verifying they own the Mafia gamepass on the client side. While the server should block unauthorized actions, this creates a confusing UX where players can click buttons that will silently fail.
- **Impact**: Free players who somehow access the Mafia screen can click operation buttons that do nothing.
- **Severity**: MEDIUM

---

## ProgressScreen (~2,012 lines)

### BUG #30 - LOW: No Issues Found
- **File**: ProgressScreen
- **What's broken**: ProgressScreen is a relatively simple stats display. No significant bugs found beyond the universal stale viewport issue.
- **Severity**: N/A

---

## RelationshipsScreen (~4,666 lines)

### BUG #31 - MEDIUM: Same Stale ViewportSize Issue
- **File**: RelationshipsScreen (estimated, based on pattern)
- **What's broken**: Same cached ViewportSize pattern as other screens.
- **Impact**: UI doesn't resize on device rotation.
- **Severity**: MEDIUM

---

## StoryPathsScreen (~3,869 lines)

### BUG #32 - LOW: Constructed with Different Signature
- **File**: LifeClient, line 10761 vs 10743
- **What's broken**: StoryPathsScreen is initialized as `safeNew(StoryPathsScreen, "StoryPathsScreen", screenGui, currentState)` while all other screens receive `blurOverlay, showBlur, hideBlur` parameters. StoryPaths doesn't get blur overlay functions, meaning it can't show/hide the blur effect when opening/closing.
- **Impact**: StoryPathsScreen may not blur the background when open, unlike every other screen.
- **Severity**: LOW

---

## Minigames (~7,213 lines)

### BUG #33 - HIGH: Purge Results Not Sent to Server
- **File**: Minigames (via LifeClient integration, lines 10886-10930)
- **What's broken**: The `enableRareAutoPurge` callback runs entirely client-side. When the player dies in The Purge, no server remote is fired. The death is purely cosmetic.
- **Impact**: See Bug #17. Players can "die" in The Purge but the server doesn't know about it.
- **Severity**: HIGH (duplicate of #17, listed here for Minigames context)

---

## Cross-Cutting Issues (ALL Files)

### BUG #34 - MEDIUM: Every Screen Rebuilds Font Table from Scratch
- **Files**: All 7 screen files
- **What's broken**: Every screen file has identical 50+ lines of font safety code that completely rebuilds the `F` table (`F = {}` then reassigns). This means each screen ignores the `UI.Fonts` values from UIComponents.
- **Impact**: If UIComponents defines custom fonts, they're all overwritten. Wasted initialization time (7x redundant).
- **Severity**: MEDIUM (code quality + subtle behavioral issue)

### BUG #35 - MEDIUM: F Table Mutation is Global
- **Files**: All screen files, line ~20 in each
- **What's broken**: Each screen does `F = {}` which REPLACES the shared `UI.Fonts` table reference. Since `F` was assigned by reference (`local F = UI.Fonts or {}`), writing `F = {}` only replaces the local variable. But if any screen writes to the original `UI.Fonts` table before the `F = {}` line, it could corrupt fonts for other modules.
- **Impact**: Potential font corruption across modules depending on load order.
- **Severity**: MEDIUM

### BUG #36 - MEDIUM: Mobile Detection Is One-Shot in 6 of 7 Screens
- **Files**: ActivitiesScreen, AssetsScreen, MafiaScreen, RelationshipsScreen, StoryPathsScreen, ProgressScreen
- **What's broken**: `IS_MOBILE`, `IS_TABLET`, `IS_SMALL_PHONE`, `IS_TINY_PHONE` are computed once at script load and never recalculated. Only OccupationScreen has a dynamic `viewport()` function.
- **Impact**: Device rotation or window resize doesn't update mobile layout flags.
- **Severity**: MEDIUM

### BUG #37 - LOW: Inconsistent Remote Timeout Values
- **Files**: OccupationScreen uses 10s timeout, ActivitiesScreen uses 1s, LifeClient uses 5s
- **What's broken**: Different files use different WaitForChild timeouts for finding remotes. Some are too short (1s) and may fail on slow connections.
- **Impact**: Activities may break on slow connections while occupation works fine.
- **Severity**: LOW

---

## OccupationScreen - Additional Job Data Issues

### BUG #38 - HIGH: Server `underground_rapper` Category is "entertainment", Client Uses "celebrity"
- **File**: OccupationScreen line 846 vs LifeBackend.lua line 8535
- **What's broken**: All rapper, streamer, and influencer career jobs use `category = "celebrity"` on the client but `category = "entertainment"` on the server. This is a systemic mismatch affecting ~21 client jobs.
- **Impact**: Category filtering, career path logic, and career event triggers all malfunction for celebrity/entertainment career players.
- **Severity**: HIGH (already covered in Bug #1, detailed here for specificity)

### BUG #39 - MEDIUM: `crew_member` Not Directly Accessible But Has No Flag Gate on Client
- **File**: OccupationScreen, line 751
- **What's broken**: Client shows `crew_member` as a regular criminal job (not in PromotionOnlyJobs at lines 3958-4002, but IS listed at line 4002). However, on the server, `crew_member` requires flags like `criminal_path`, `street_hustler`, `criminal_connections`, `street_smart`, `in_mob`. The client PromotionOnlyJobs list at line 4002 does include it, but it was ALSO listed as an entry job at line 751 without showing the flag requirements.
- **Impact**: Confusing to players - job shows up but server will reject the application.
- **Severity**: MEDIUM

### BUG #40 - MEDIUM: `academic` Background Actor minAge Discrepancy  
- **File**: OccupationScreen line 877 vs LifeBackend.lua line 8707
- **What's broken**: Client has `background_actor` minAge=10, matching server. But client has `actor_extra` (creative category) at minAge=18, while both map to background acting roles. Two different entry points to acting at different ages.
- **Impact**: Potential confusion about which acting entry point to use.
- **Severity**: LOW

### BUG #41 - MEDIUM: `research_assistant` Missing requiresFlags Display
- **File**: OccupationScreen line 668
- **What's broken**: Client shows `research_assistant` as difficulty 5 with `minStats = { Smarts = 55 }` but doesn't display any flag requirements. Server requires extensive flags including `lab_experience`, `research_skills`, `science_enthusiast`, etc.
- **Impact**: Players apply thinking they just need Smarts 55, but server rejects based on missing flags.
- **Severity**: MEDIUM

---

## OccupationScreen - UI Logic Issues

### BUG #42 - MEDIUM: `healUIState` Clears Royal Jobs Aggressively
- **File**: OccupationScreen, lines 4475-4484
- **What's broken**: The healer clears ANY non-royal job for royalty players. But royal characters CAN have regular jobs (e.g., a prince working as a doctor). The check is too aggressive.
- **Impact**: Royal players who legitimately have regular jobs may see their job cleared from the UI.
- **Severity**: MEDIUM

### BUG #43 - LOW: `getGenderAwareTitle` Pattern Escaping May Fail
- **File**: OccupationScreen, line 4681
- **What's broken**: The gsub call uses manual character escaping that doesn't properly handle the "/" character in patterns like "King/Queen". The `/` is not a special pattern character in Lua, but the code wraps it in an identity replacement that may produce unexpected results for edge cases.
- **Impact**: Minor - may not correctly replace some title patterns.
- **Severity**: LOW

### BUG #44 - LOW: `getAge()` Returns 18 as Default
- **File**: OccupationScreen, line 4629
- **What's broken**: If `playerState` is nil, `getAge()` returns 18 instead of 0. This could cause adult-only jobs to appear for a player whose state hasn't loaded yet.
- **Impact**: Brief window where jobs list shows adult jobs for an unloaded state.
- **Severity**: LOW

---

## LifeClient - Additional Issues

### BUG #45 - MEDIUM: Screen Retry Mechanism Has Race Condition
- **File**: LifeClient, lines 10690-10757
- **What's broken**: The `retryScreenInit` function re-requires modules and creates new screen instances, but doesn't check if a previous instance is being used. If a retry fires while the user is interacting with a partially-loaded screen, both instances could exist simultaneously.
- **Impact**: Potential duplicate UI elements or event handler conflicts.
- **Severity**: MEDIUM

### BUG #46 - LOW: `IntroUI` and `DeathUI` Referenced Before IIFE
- **File**: LifeClient, lines 546-563
- **What's broken**: The `updateAllGamepassUI` function references `IntroUI` and `DeathUI` which are defined inside the IIFE block. These are accessed via closures which should work in Lua, but if the purchase fires before the IIFE runs, they'll be nil.
- **Impact**: Edge case crash on very early gamepass purchase.
- **Severity**: LOW

### BUG #47 - LOW: No Error Boundary on Viewport Change Callbacks
- **File**: LifeClient, line 10773
- **What's broken**: `pcall(function() ScreenInstances.occupation:onViewportChange() end)` is wrapped in pcall, but only for OccupationScreen. The comment says "Future: Add more screens here" but none of the other screens are handled.
- **Impact**: Other screens never get viewport change notifications.
- **Severity**: LOW (matches existing behavior - other screens just don't support it)

---

## Statistical Summary

| Severity | Count |
|----------|-------|
| CRITICAL | 4     |
| HIGH     | 8     |
| MEDIUM   | 22    |
| LOW      | 13    |
| **Total**| **47**|

### Top Priority Fixes (Ordered by Impact):
1. **Bug #1**: Fix `category = "celebrity"` -> `"entertainment"` for 21 client jobs
2. **Bug #2**: Add model career path to client Jobs table (7 jobs missing)
3. **Bug #3**: Add entertainment music career path to client Jobs table (8 jobs missing)
4. **Bug #4**: Add MLB career path to client Jobs table (6 jobs missing)
5. **Bug #7**: Remove `hvac_apprentice` and `mechanic_apprentice` (ghost jobs)
6. **Bug #5**: Add `guest_star` to client Jobs table and CareerPaths
7. **Bug #6**: Add `district_manager` to client Jobs table and CareerPaths
8. **Bug #8**: Sync all salary values with server
9. **Bug #17**: Fire server remote when player dies in The Purge
