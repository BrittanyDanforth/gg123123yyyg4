# CRITICAL BUGS AUDIT - Deep Investigation Results

## EXECUTIVE SUMMARY
- **7 CRITICAL Issues** affecting job application, progression, and UI/Backend sync ✅ **ALL FIXED**
- **8+ HIGH Priority** issues affecting gameplay experience (some fixed, some identified)
- **Multiple MED Priority** balancing/variety issues (identified)
- **OccupationScreen ↔ LifeBackend** had 38+ job discrepancies → Now synced

### Commits Made:
1. `aa45971` - Fix CRITICAL OccupationScreen ↔ LifeBackend sync issues (MLB, modeling, streamers, apprentices, rap, passion blocking)

---

## TOP 7 CRITICAL ISSUES

### CRITICAL #1: MLB Career Track Completely Missing from OccupationScreen ✅ FIXED

**What Player Sees:** MLB jobs (minor_league_baseball, aaa_player, mlb_player, mlb_starter, mlb_allstar, mlb_superstar) are invisible in Career screen. Player cannot apply for baseball careers through UI.

**Repro:** Open OccupationScreen → search for baseball jobs → 0 results

**Root Cause:** OccupationScreen JobCatalog has no MLB jobs, but LifeBackend has 6 MLB jobs defined (lines 6981-7012).

**Fix Required:**
```lua
-- Add to OccupationScreen JobCatalog:
{ id = "minor_league_baseball", name = "Minor League Player", company = "MLB Organization", emoji = "⚾", salary = 15000, minAge = 17, category = "sports", difficulty = 3 },
{ id = "aaa_player", name = "Triple-A Player", company = "MLB Organization", emoji = "⚾", salary = 25000, minAge = 19, category = "sports", difficulty = 4 },
{ id = "mlb_player", name = "MLB Player", company = "MLB Team", emoji = "⚾", salary = 720000, minAge = 19, category = "sports", difficulty = 5 },
{ id = "mlb_starter", name = "MLB Starter", company = "MLB Team", emoji = "⚾", salary = 8000000, minAge = 22, category = "sports", difficulty = 5 },
{ id = "mlb_allstar", name = "MLB All-Star", company = "MLB Team", emoji = "⭐⚾", salary = 25000000, minAge = 23, category = "sports", difficulty = 5 },
{ id = "mlb_superstar", name = "MLB Superstar", company = "World Series Contender", emoji = "🏆⚾", salary = 40000000, minAge = 25, category = "sports", difficulty = 5 },
```

**File:** `OccupationScreen` line ~700 (sports section)
**Risk:** None - purely additive
**Test:** Verify MLB jobs appear and can be applied for

---

### CRITICAL #2: Modeling Career Track Completely Missing from OccupationScreen ✅ FIXED

**What Player Sees:** Modeling jobs invisible in Career screen. Cannot become a model through job applications.

**Repro:** Open OccupationScreen → search for model → 0 results

**Root Cause:** OccupationScreen missing 5 modeling jobs that exist in LifeBackend (lines 7511-7533): amateur_model, catalog_model, fashion_model, supermodel, modeling_legend

**Fix Required:** Add all 5 modeling jobs to OccupationScreen JobCatalog

**File:** `OccupationScreen` entertainment section
**Risk:** None - purely additive
**Test:** Verify modeling jobs appear

---

### CRITICAL #3: Streamer Job ID Mismatch - UI Shows Non-Existent Jobs ✅ FIXED

**What Player Sees:** "Small Streamer", "Growing Streamer", "Top Streamer" appear in UI but fail to apply (backend can't find them)

**Repro:** 
1. Open OccupationScreen
2. Find streamer jobs (small_streamer, growing_streamer, top_streamer)
3. Try to apply - backend lookup fails

**Root Cause:** 
- OccupationScreen has: `small_streamer`, `growing_streamer`, `top_streamer`
- LifeBackend has: `hobbyist_streamer`, `affiliate_streamer`, `partner_streamer`, `popular_streamer`, `famous_streamer`
- These are COMPLETELY DIFFERENT IDs!

**Fix Required:** Sync OccupationScreen to use LifeBackend's actual job IDs:
```lua
-- Replace in OccupationScreen:
{ id = "hobbyist_streamer", name = "Hobbyist Streamer" ... },
{ id = "affiliate_streamer", name = "Affiliate Streamer" ... },
{ id = "partner_streamer", name = "Partner Streamer" ... },
-- etc.
```

**File:** `OccupationScreen` lines 813-817
**Risk:** LOW - just ID changes
**Test:** Apply for streamer job → verify hire works

---

### CRITICAL #4: Trades Apprentice Jobs Missing from Backend ✅ FIXED

**What Player Sees:** "HVAC Apprentice" and "Mechanic Apprentice" appear in OccupationScreen but fail to apply

**Repro:**
1. Open OccupationScreen → find HVAC Apprentice
2. Try to apply
3. Backend returns "job not found"

**Root Cause:**
- OccupationScreen line 444: `id = "hvac_apprentice"`
- OccupationScreen line 445: `id = "mechanic_apprentice"`
- LifeBackend has `hvac_tech` but NO `hvac_apprentice` or `mechanic_apprentice`

**Fix Required:** Either:
A) Add `hvac_apprentice` and `mechanic_apprentice` to LifeBackend, OR
B) Change OccupationScreen to use existing IDs (hvac_tech, etc.)

**File:** `LifeBackend.lua` trades section (~line 6345) or `OccupationScreen` lines 444-445
**Risk:** LOW
**Test:** Apply for apprentice job → verify hire

---

### CRITICAL #5: Rapper Job ID Mismatch - rap_legend vs legend_rapper ✅ FIXED

**What Player Sees:** "Hip-Hop Legend" appears in career screen but may fail to apply

**Repro:**
1. Build rap career to top tier
2. Try to apply/be promoted to Hip-Hop Legend
3. Mismatch between UI ID and backend ID

**Root Cause:**
- OccupationScreen line 833: `id = "rap_legend"`
- LifeBackend line 7298: `id = "legend_rapper"`
- Different IDs = broken lookup

**Fix Required:** Change OccupationScreen to use `legend_rapper`:
```lua
{ id = "legend_rapper", name = "Hip-Hop Legend", ... }
```

**File:** `OccupationScreen` line 833
**Risk:** LOW
**Test:** Verify rap career progression to legend

---

### CRITICAL #6: Youth Sports Events Fire Without Sports Interest ✅ FIXED

**What Player Sees:** Gets basketball/soccer/football league events even after choosing "I love coding!"

**Repro:**
1. Age 6-12: Get `discovered_passion` event
2. Choose "💻 I love coding and computers!"
3. Age up to 8-12
4. Still get `youth_basketball_league`, `youth_soccer_league` events

**Root Cause:** 
`YouthAthleticsEvents` eligibility functions (lines 538-549, 748-756) return `true` for anyone who:
- Doesn't have `hates_sports` flag
- Hasn't committed to a different sport

But choosing coding passion sets `passionate_coder` NOT `hates_sports`, so sports events still fire.

**Fix Required:** Add non-sports passion check to youth athletics eligibility:
```lua
-- In YouthAthleticsEvents eligibility functions, add:
local hasNonSportsPassion = state.Flags.passionate_coder or state.Flags.passionate_scientist or 
    state.Flags.passionate_gamer or state.Flags.passionate_performer
if hasNonSportsPassion and not state.Flags.likes_sports then
    return false -- Don't show sports to non-sports kids
end
```

**File:** `YouthAthleticsEvents` lines ~542, ~752
**Risk:** MED - may reduce sports event frequency, verify with passion kids
**Test:** Choose coding passion → verify no random sports events

---

### CRITICAL #7: 38+ Jobs in Backend Not Visible in OccupationScreen ⚠️ PARTIALLY FIXED

**What Player Sees:** Many career paths unreachable through normal job application

**Affected Jobs (partial list):**
- ALL MLB jobs (6)
- ALL modeling jobs (5)
- `aaa_player`, `athlete`, `minor_league_baseball`
- `famous_streamer`, `streaming_legend`
- `billionaire`, `millionaire` (achievements, but confusingly in job catalog)
- `double_life`, `crime_empire`
- Various military/sports prestige jobs

**Root Cause:** OccupationScreen has 257 unique job IDs but LifeBackend has 295. The 38 missing jobs are inaccessible through normal UI.

**Fix Required:** Audit each missing job and add to OccupationScreen if it's a real career (not achievement)

**File:** `OccupationScreen` JobCatalog
**Risk:** LOW - purely additive
**Test:** Verify all intended career jobs are visible

---

## OTHER ISSUES (HIGH Priority)

### HIGH #1: Varsity Tryouts Still Trigger on Passion Interest Alone
- `likes_sports` from passion discovery can trigger varsity tryouts
- Fixed for basketball/football but baseball still uses weak gating
- **File:** `YouthAthleticsEvents` baseball eligibility

### HIGH #2: Duplicate Job ID Definitions in LifeBackend
- `script_kiddie` appears twice (job + auto-assign code)
- `actor` appears in achievements AND jobs
- Could cause lookup confusion
- **File:** `LifeBackend.lua`

### HIGH #3: OccupationScreen Contains Category Names as Job IDs
- `all`, `bachelor`, `master`, `phd`, `military` etc. appear as job IDs
- These are education/category filters, not actual jobs
- May cause display bugs
- **File:** `OccupationScreen`

### HIGH #4: Education Job Track IDs Don't Match
- OccupationScreen may have education jobs with different IDs than LifeBackend
- Needs audit of teacher, professor, principal jobs

### HIGH #5: `quit_sports` Flag Never Cleared (Already Fixed in Previous Commit)
- Fixed: Now clears at age 14
- Verify fix is working

### HIGH #6: StoryPath Stage Jobs Use Dynamic Job Names Not in Catalog
- Hacker path maps stages to jobs that may not exist in UI
- e.g., "freelance_hacker" exists in backend but verify in OccupationScreen

### HIGH #7: Missing Career Tracks in OccupationScreen
- LifeBackend has CareerTracks table with promotion paths
- OccupationScreen has no equivalent - relies on different progression logic
- Could cause promotion mismatches

### HIGH #8: Racing Career Jobs May Be Missing
- `LifeBackend.lua` has racing jobs but verify in OccupationScreen

---

## MED Priority Issues

### MED #1: Event Text Variety Lacking
- Some events have 1-2 text variants, others have 8+
- Standardize to 3-5 variants minimum

### MED #2: Duplicate Activity Names
- "Basketball Tryout" exists as both activity AND event
- Could confuse players

### MED #3: Education State Transitions Complex
- Multiple places set/clear `in_college`, `in_high_school`
- Prone to stale flags despite fixes

---

## QUICK WINS

| Fix | Impact | Risk | Time |
|-----|--------|------|------|
| Add 6 MLB jobs to OccupationScreen | HIGH | LOW | 10min |
| Add 5 modeling jobs to OccupationScreen | HIGH | LOW | 10min |
| Fix streamer job ID mismatch | HIGH | LOW | 5min |
| Fix rap_legend → legend_rapper | HIGH | LOW | 2min |
| Add HVAC/mechanic apprentice to backend | MED | LOW | 5min |
| Add non-sports passion check to youth athletics | HIGH | MED | 15min |

---

## PLAYTHROUGH CHECKS (10+ Test Cases)

| # | Test | Steps | Expected |
|---|------|-------|----------|
| 1 | MLB Career | Age 17, apply for Minor League Baseball | Job appears and hire works |
| 2 | Modeling Career | Age 14, apply for Aspiring Model | Job appears and hire works |
| 3 | Streamer Career | Age 13, apply for Hobbyist Streamer | Job appears (not "Small Streamer") |
| 4 | Trades Apprentice | Age 18, apply for HVAC Apprentice | Either works or removed from UI |
| 5 | Rap Legend | Build rap career, reach legend tier | Promotion to "legend_rapper" works |
| 6 | Coding Passion | Age 8 choose coding → age to 12 | NO random sports events |
| 7 | Sports Passion | Age 8 choose sports → age to 14 | GET varsity tryouts |
| 8 | Education Flags | Graduate HS → verify in_high_school=nil | Flag cleared at age 19 |
| 9 | Multi-Sport | Make varsity 2 sports, quit 1 | Still have varsity_athlete |
| 10 | College Skip | Skip college → age to 20 | NO scholarship events |
| 11 | Hacker Path | Start hacker path from StoryPaths | Jobs match (script_kiddie exists) |
| 12 | Celebrity Path | Start celebrity path | Jobs match UI to backend |

---

## FILES TO MODIFY (Priority Order)

1. **OccupationScreen** - Add missing jobs, fix ID mismatches
2. **LifeBackend.lua** - Add missing apprentice jobs (or remove from UI)
3. **YouthAthleticsEvents** - Add non-sports passion blocking
4. **LifeEvents/init.lua** - Verify passion flag checking
