# Life Events System - Deep Audit Report

## EXECUTIVE SUMMARY

**Total Issues Found:** 15+
**Critical Issues Fixed:** 6/6 ✅
**High Priority Issues:** 5 identified
**Medium Priority Issues:** 3 identified
**Quick Wins Implemented:** 6/6 ✅

### Commits Made:
1. `fd50514` - Fix CRITICAL lifecycle and eligibility bugs
2. `1d9b72c` - Additional passion and lifecycle fixes  
3. `61f5f2b` - Fix varsity baseball tryouts gate

---

## TOP 5 CRITICAL ISSUES (ALL FIXED ✅)

---

### CRITICAL #1: Passion Discovery → Hacker Path Disconnect

**Symptom:** Player chooses "💻 I love coding and computers!" in the `discovered_passion` event (ages 6-12), but this has ZERO effect on the hacker path discovery event.

**Repro Steps:**
1. Age up to 6-12
2. Get `discovered_passion` event
3. Choose "💻 I love coding and computers!"
4. Flags set: `passionate_coder`, `future_developer`, `coding_interest`, `tech_talent`, `likes_tech`, `problem_solver`
5. Age to 12+, never get `first_hack_discovery` event or it requires high Smarts anyway

**Root Cause:**
`HackerEvents` line 57-61 eligibility function checks for:
```lua
state.Flags.coder or state.Flags.tech_savvy or state.Flags.gamer or 
state.Flags.hacker_interest or state.Flags.computer_interest or
state.Flags.coding_prodigy or state.Flags.script_kiddie
```
But NEVER checks for passion flags: `passionate_coder`, `future_developer`, `coding_interest`, `tech_talent`, `likes_tech`

**Fix:**
```lua
-- File: LifeServer/Modules/LifeEvents/Catalog/HackerEvents
-- Line: ~58-61
-- ADD these flags to the eligibility check:
if state.Flags.coder or state.Flags.tech_savvy or state.Flags.gamer or 
   state.Flags.hacker_interest or state.Flags.computer_interest or
   state.Flags.coding_prodigy or state.Flags.script_kiddie or
   -- CRITICAL FIX: Add passion discovery flags!
   state.Flags.passionate_coder or state.Flags.future_developer or
   state.Flags.coding_interest or state.Flags.tech_talent or
   state.Flags.likes_tech or state.Flags.problem_solver then
    return true
end
```

**Side Effects:** More players will discover hacking. Test: kid chooses coding passion → should get hacker discovery by age 14.

---

### CRITICAL #2: Varsity Tryouts Fire Without Being On A Team

**Symptom:** Player gets varsity basketball/football tryout events even if they only have `likes_sports` flag (from passion discovery) but never actually played on any team.

**Repro Steps:**
1. Age 6-12: Choose "⚽ I LOVE playing sports!" in passion discovery
2. Flags set: `likes_sports`, `athletic_talent`, `passionate_athlete`, `sports_interest`
3. Never do any sports activities, never join teams
4. Age to 14: Get varsity_basketball_tryouts event

**Root Cause:**
`YouthAthleticsEvents` line 1410-1413 eligibility check:
```lua
local hasSportsInterest = state.Flags.plays_basketball or state.Flags.likes_sports or
    state.Flags.athletic_kid or state.Flags.sporty_kid or state.Flags.natural_athlete or
    state.Flags.school_sports or state.Flags.on_sports_team or ...
```
`likes_sports` alone shouldn't qualify for varsity tryouts - you need to have actually PLAYED.

**Fix:**
```lua
-- File: LifeServer/Modules/LifeEvents/Catalog/YouthAthleticsEvents
-- Line: ~1410-1413
-- REQUIRE actual playing experience, not just interest:
local hasSportsInterest = state.Flags.plays_basketball or 
    state.Flags.school_basketball or state.Flags.youth_basketball or
    state.Flags.aau_basketball or state.Flags.on_sports_team
-- Remove: likes_sports, athletic_kid, sporty_kid, natural_athlete from this check
```

**Side Effects:** Fewer random varsity events. Test: player with only `likes_sports` should NOT get varsity tryouts.

---

### CRITICAL #3: Education State Flags Never Cleared on Graduation

**Symptom:** Player has `in_high_school = true` even after graduating and going to college. Causes wrong event eligibility.

**Repro Steps:**
1. Age to 14 (in high school)
2. `in_high_school = true` gets set
3. Age to 18, graduate high school
4. `in_high_school` flag is only cleared in ONE place (CoreMilestones line 425)
5. If graduation event doesn't fire (skipped, etc.), flag persists forever

**Root Cause:**
- `in_high_school` is SET in 5+ places (RoyaltyEvents, CoreMilestones, etc.)
- Only CLEARED in 2 places (CoreMilestones line 425, Teen.lua when dropping out)
- Age-based graduation should ALWAYS clear it in LifeBackend

**Fix:**
```lua
-- File: LifeBackend.lua
-- Add to age-up logic (around line 3137 where in_college is cleared):
if state.Age >= 18 then
    state.Flags.in_high_school = nil -- Clear on aging past 18
end
if state.Age >= 22 then
    state.Flags.in_college = nil -- Already exists
    state.Flags.enrolled_college = nil
end
```

**Side Effects:** Some edge cases (held back students) may be affected. Test: Graduate → flags cleared.

---

### CRITICAL #4: Sports Quitting Clears Wrong Flags

**Symptom:** Player quits varsity basketball, but `varsity_athlete` flag is cleared. They were ALSO on varsity football - now they lose varsity status entirely.

**Repro Steps:**
1. Make varsity basketball team (varsity_basketball = true, varsity_athlete = true)
2. Also make varsity football team (varsity_football = true)
3. Quit basketball → Teen.lua line 794 sets `varsity_athlete = nil`
4. Now NOT a varsity athlete at all, even though still on football team!

**Root Cause:**
`Teen.lua` lines 794, 921, 2520 clear `varsity_athlete = nil` without checking if player is still on OTHER varsity teams.

**Fix:**
```lua
-- File: LifeServer/Modules/LifeEvents/Teen.lua
-- Line: ~794, 921, 2520
-- BEFORE clearing varsity_athlete, check if on other teams:
state.Flags.varsity_basketball = nil -- Clear specific sport
-- Only clear varsity_athlete if not on ANY varsity team
if not state.Flags.varsity_football and not state.Flags.varsity_baseball 
   and not state.Flags.varsity_soccer then
    state.Flags.varsity_athlete = nil
end
```

**Side Effects:** Multi-sport athletes retain varsity status. Test: Quit one sport, check flag for other.

---

### CRITICAL #5: College Sports Events Fire Without Being In College

**Symptom:** Player gets college basketball scholarship offers even though they never enrolled in college.

**Repro Steps:**
1. Age to 17-18 with varsity_basketball = true
2. Choose "Get a job" at graduation (skip college)
3. Still get `college_basketball_offer` event at age 19-20

**Root Cause:**
`CollegeSportsEvents` lines 96-106 eligibility:
```lua
eligibility = function(state)
    if not canPlayCollegeSports(state) then return false end -- Only checks age 17-24
    -- NO CHECK for actually being in college!
    local hasBasketball = state.Flags.plays_basketball or state.Flags.varsity_basketball
    return hasBasketball
end
```
`canPlayCollegeSports` at line 73-79 only checks age, not enrollment.

**Fix:**
```lua
-- File: LifeServer/Modules/LifeEvents/Catalog/CollegeSportsEvents
-- Line: ~73-79
local function canPlayCollegeSports(state)
    if not state then return false end
    if state.Flags and state.Flags.in_prison then return false end
    if state.Flags and state.Flags.college_sports_ineligible then return false end
    local age = state.Age or 18
    if age < 17 or age > 24 then return false end
    -- CRITICAL FIX: Must actually be enrolled OR have scholarship offer pending
    local isEnrolled = state.Flags.in_college or state.Flags.college_student or 
                       state.Flags.enrolled_college or state.Flags.college_bound or
                       state.Flags.plans_for_college
    return isEnrolled
end
```

**Side Effects:** Players must be in/going to college for scholarship offers. Test: Skip college → no scholarship events.

---

## OTHER ISSUES

### HIGH #1: Youth Sports Discovery Fires After Declined

**Symptom:** Player chose "I don't like sports" in sports_preference_choice but still gets later youth sports events.

**Root Cause:** Some youth athletics events check `hates_sports` but not `declined_sports` or `prefers_non_sports`.

**Fix:** Add `declined_sports` and `prefers_non_sports` to ALL youth athletics blockedByFlags.

**File:** YouthAthleticsEvents lines ~400-1000 - audit all events

---

### HIGH #2: Music/Performing Passion Doesn't Chain to Actor Path

**Symptom:** Choosing "🎵 I love music and performing!" sets `natural_performer`, `likes_performing` but ActorCareerEvents checks different flags.

**Root Cause:** Flag mismatch - passion sets `natural_performer`, actor events check `acting_talent`.

**Fix:** Either add `natural_performer` to actor eligibility OR add `acting_talent` to passion discovery.

**File:** ActorCareerEvents eligibility functions, Childhood.lua discovered_passion

---

### HIGH #3: Gaming Passion Sets `future_streamer` But Streamer Path Doesn't Check It

**Symptom:** Choosing gaming passion sets `future_streamer` but streamer career events don't check this flag.

**Root Cause:** RapperContentCreatorEvents eligibility doesn't include `future_streamer`.

**Fix:** Add `future_streamer` to content creator eligibility checks.

**File:** RapperContentCreatorEvents eligibility

---

### HIGH #4: `quit_sports` Flag Blocks ALL Sports Forever

**Symptom:** Player quits sports at age 8, can never rejoin at age 14.

**Root Cause:** `quit_sports = true` is set but never cleared. Blocks events forever.

**Fix:** Clear `quit_sports` after 2-3 years OR make it age-specific (`quit_sports_child`, `quit_sports_teen`).

**File:** YouthAthleticsEvents, EarlyLifeEvents, Childhood.lua

---

### HIGH #5: No Cooldown for Career Category Events

**Symptom:** Player gets career_science events every single year.

**Root Cause:** Some career categories don't have cooldowns defined in init.lua line ~1590.

**Fix:** Add cooldowns for all career categories (career_medical = 3, career_law = 3, etc.)

**File:** init.lua CategoryCooldowns table

---

### MED #1: Duplicate Bike Learning Events

**Symptom:** Two bike events exist with different IDs but same title "Learning to Ride a Bike"

**Root Cause:** `learning_to_ride_bike` in CoreMilestones AND `learned_bike` in Childhood.lua

**Fix:** Remove one or ensure `bike_rider` flag properly blocks both (currently does, but confusing)

---

### MED #2: Passion Discovery Has No "Content Creation" Option

**Symptom:** No way to express interest in content creation/streaming as a child.

**Root Cause:** discovered_passion only has 5 choices, none for content creation.

**Fix:** Add choice: "📱 I love making videos!" → sets `content_creator_interest`, `future_influencer`

---

### MED #3: `prefers_studying` Blocks Sports Even If Likes Both

**Symptom:** Player who chose "focus on academics" at school is blocked from ALL sports.

**Root Cause:** `hasIncompatiblePath` checks `prefers_studying and not likes_sports` - but `likes_sports` might not be set yet.

**Fix:** Change to check for explicit rejection only: `hates_sports`, `declined_sports`

---

## QUICK WINS

1. **Add passion flags to HackerEvents** (+6 flags to eligibility) - 5 min fix, huge impact ✅ FIXED
2. **Add `declined_sports` to varsity blockedByFlags** - already partially done, complete it ✅ FIXED
3. **Clear `in_high_school` on age 18+** in LifeBackend - prevents stale flags ✅ FIXED
4. **Add career_nba/career_nfl cooldowns** - already added in recent fix, verify it works ✅ EXISTS
5. **Add `future_streamer` to RapperContentCreatorEvents** - 1 line fix ✅ FIXED
6. **Clear `quit_sports` at age 14** - gives second chance in high school ✅ FIXED

---

## TEST PLAN

### Test 1: Coding Passion → Hacker Path
- Age to 8, choose "I love coding!" passion
- Age to 14, verify `first_hack_discovery` event triggers
- Expected: Should trigger due to `passionate_coder` flag

### Test 2: Sports Passion Without Playing
- Age to 8, choose "I love sports!" passion
- Never do sports activities
- Age to 14, verify NO varsity tryout events
- Expected: Should NOT get varsity events without playing

### Test 3: High School Flag Clearing
- Graduate high school (age 18)
- Verify `in_high_school = nil`
- Enroll in college
- Verify `in_college = true`

### Test 4: Multi-Sport Athlete Quit
- Make varsity basketball AND football
- Quit basketball
- Verify `varsity_athlete = true` (still on football)
- Verify `varsity_basketball = nil`

### Test 5: College Sports Without College
- Skip college at graduation
- Age to 20
- Verify NO college_basketball_offer events
- Expected: Events require enrollment

### Test 6: Gaming Passion → Streamer Path
- Choose "I love video games!" passion
- Age to 18+
- Verify streamer career events check `future_streamer`

### Test 7: Sports Rejection Persists
- Age 6, choose "I don't like sports" in preference event
- Age to 14
- Verify NO youth_athletics events fire

### Test 8: Quit Sports Recovery
- Quit sports at age 8 (`quit_sports = true`)
- Age to 14
- Verify can rejoin sports (or test if blocked forever)

### Test 9: Education State Transitions
- High school (in_high_school)
- Drop out (dropped_out_high_school)
- Get GED (has_ged)
- Enroll in college (in_college)
- Verify flags transition correctly

### Test 10: oneTime Events Don't Repeat
- Trigger `discovered_passion` event
- Age up multiple years
- Verify event never fires again
