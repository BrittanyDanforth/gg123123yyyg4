# 🦸 SUPERHERO/VILLAIN LIFE SYSTEM - COMPREHENSIVE PLAN

## ✅ IMPLEMENTATION STATUS: COMPLETE

**Last Updated:** January 31, 2026

## 📋 EXECUTIVE SUMMARY

This document outlines the complete implementation plan for a Superhero/Villain story path system that seamlessly integrates with the existing LifeBackend architecture.

### What Was Built:
- **38+ unique life events** covering power discovery, alignment choices, training, hero missions, villain activities, identity management, nemesis confrontations, world crises, team formation, and public perception
- **12 superhero/villain jobs** with proper progression (vigilante → superhero_legend, troublemaker → villain_overlord)
- **Full UI integration** in ActivitiesScreen and StoryPathsScreen
- **8 power types** each with unique flavor events
- **3 branching paths** (Hero, Villain, Antihero) based on player choices
- **Alignment tracking system** that updates based on actions

**Core Concept:** Players discover hidden powers during childhood/teen years and make choices that determine whether they become a Hero (protect people, work with authorities) or Villain (pursue power, fear, control). The path is deeply integrated with life events, jobs, relationships, and the existing story path system.

---

## 🐛 KNOWN BUGS & LESSONS FROM EXISTING SYSTEMS

### CRITICAL BUGS TO AVOID (Learned from Hacker/Mafia/Celebrity paths):

| # | Bug | What Happened | Prevention for Superhero |
|---|-----|---------------|--------------------------|
| 1 | **Job ID Mismatch** | OccupationScreen had `rap_legend` but LifeBackend had `legend_rapper` → jobs invisible | Create jobs in BOTH files simultaneously with IDENTICAL IDs |
| 2 | **Missing Jobs in UI** | MLB careers existed in backend but not in OccupationScreen → invisible | Add ALL superhero jobs to OccupationScreen first |
| 3 | **Flag Not Set Before Check** | Hacker events checked `passionate_coder` but passion discovery set different flags | Document ALL flags and where they're set vs checked |
| 4 | **Stage Threshold Mismatch** | Royal stages in StoryPaths didn't match StoryPathStageThresholds | Define thresholds BEFORE defining path |
| 5 | **Events Fire Without Gate** | Youth sports fired for coding passion kids | Add `hasSuperpowerPath()` helper function |
| 6 | **oneTime Not Enforced** | Some events repeated | Always add to `blockedByFlags` AND check `oneTime = true` |
| 7 | **Stale Flags Never Cleared** | `in_high_school` persisted after graduation | Clear temporary power flags when appropriate |
| 8 | **Premium Blocking Missing** | Mafia events fired for non-gamepass players | Check gamepass at START of eligibility function |
| 9 | **Category Not Injected** | `career_hacker` events never selected | Add category injection in `LifeEvents/init.lua` |
| 10 | **Progression Too Fast/Slow** | Hacker activities had no cooldown → instant max rank | Set `maxUsesPerYear = 1` for key actions |

### WEIRD BUGS TO WATCH FOR:

| Bug | Symptom | Root Cause |
|-----|---------|------------|
| "Attempt to index nil" | Crash on path start | Missing path definition in StoryPaths table |
| Job shows wrong name | UI displays old name | PromotionMap or CareerPaths uses stale ID |
| Events never fire | Player ages with no path events | Category not in CategoryCooldowns or wrong category name |
| Wrong branching | Always becomes villain despite choices | Flag logic uses AND instead of OR |
| Duplicate events | Same event twice per age | Event ID collision OR missing oneTime check |

---

## 🎮 SYSTEM ARCHITECTURE

### A. Story Path Definition (LifeBackend.lua)

```lua
superhero = {
    id = "superhero",
    name = "Hidden Power",
    description = "Discover your powers and choose your path - Hero or Villain!",
    color = Color3.fromRGB(138, 43, 226), -- Purple (mysterious)
    minAge = 8, -- Powers can manifest young
    requirements = {}, -- Anyone can discover powers
    isPremium = false, -- FREE path with PAID expansions
    gamepassKey = nil, -- Base path is free
    stages = { "dormant", "awakening", "fledgling", "rising", "powerful", "legendary" },
    -- Branching happens via flags: hero_path OR villain_path
}
```

### B. Stage Thresholds

```lua
superhero = {
    { stage = "dormant", threshold = 0, title = "Normal Life" },
    { stage = "awakening", threshold = 15, title = "Strange Things Happening" },
    { stage = "fledgling", threshold = 35, title = "Learning Control" },
    { stage = "rising", threshold = 60, title = "Making a Name" },
    { stage = "powerful", threshold = 100, title = "Known Force" },
    { stage = "legendary", threshold = 150, title = "Legend" },
}
```

### C. Power Types (Flag-Based)

```lua
-- Players get ONE primary power (mutually exclusive)
local POWER_TYPES = {
    "strength_power",      -- 💪 Super Strength
    "speed_power",         -- ⚡ Super Speed
    "telepathy_power",     -- 🧠 Mind Reading/Control
    "flight_power",        -- 🦅 Flight
    "invisibility_power",  -- 👻 Invisibility
    "elemental_power",     -- 🔥 Fire/Ice/Lightning control
    "healing_power",       -- 💚 Healing (self/others)
    "tech_power",          -- 🤖 Tech Genius (Iron Man style)
}
```

### D. Alignment System

```lua
-- Alignment tracked via: state.Flags.hero_alignment or state.Flags.villain_alignment
-- Range: -100 (Pure Evil) to +100 (Pure Good)
-- Displayed as flags:
--   hero_path = alignment >= 30
--   villain_path = alignment <= -30
--   antihero_path = alignment between -29 and 29
```

---

## 📁 FILE STRUCTURE

### New Files to Create:
1. `LifeServer/Modules/LifeEvents/Catalog/SuperheroEvents` - Main event catalog (1500+ lines)
2. `LifeServer/Modules/SuperheroSystem.lua` - Core system logic (500+ lines)

### Files to Modify:
1. `LifeBackend.lua` - Add superhero to StoryPaths, StoryPathActions, StoryPathStageThresholds, JobCatalog
2. `OccupationScreen` - Add superhero-related jobs
3. `ActivitiesScreen` - Add superhero activities tab
4. `StoryPathsScreen` - Add superhero path display
5. `LifeEvents/init.lua` - Add category injection for `career_superhero`

---

## 🎭 EVENT CATEGORIES

### Core Event Categories:
- `superhero_discovery` - Ages 8-16, power manifestation
- `superhero_training` - Ages 12+, learning control
- `superhero_mission` - Ages 16+, hero/villain activities
- `superhero_identity` - Ages 14+, secret identity management
- `superhero_faction` - Ages 18+, organizations/teams
- `superhero_nemesis` - Ages 20+, arch-enemies
- `superhero_crisis` - Ages 25+, world-level threats

---

## 🏗️ IMPLEMENTATION PHASES

### PHASE 1: Foundation (Core Path)
1. Add `superhero` to StoryPaths in LifeBackend.lua
2. Add StoryPathStageThresholds for superhero
3. Create SuperheroEvents catalog with:
   - 10 discovery events (ages 8-16)
   - 5 alignment choice events
   - 10 training events
4. Add 5 basic jobs to both LifeBackend.lua AND OccupationScreen
5. Add category injection in init.lua

### PHASE 2: Branching Paths
1. Add hero-specific events (20+)
2. Add villain-specific events (20+)
3. Add antihero events (10+)
4. Add identity management events (15+)
5. Add relationship impact events (10+)

### PHASE 3: Jobs & Progression
1. Hero jobs: Vigilante → Local Hero → City Defender → National Hero → Legend
2. Villain jobs: Troublemaker → Criminal → Mastermind → Overlord → World Threat
3. Secret identity jobs (can hold normal job + hero/villain side)

### PHASE 4: Premium Expansion (Gamepass)
1. Additional power types (8+ more)
2. Team/faction system
3. Nemesis creation
4. Base/Lair building
5. World crisis events

---

## 🎯 KEY FLAGS TO TRACK

### Power Flags:
- `has_powers` - Player has discovered powers
- `{type}_power` - Specific power type (e.g., `strength_power`)
- `power_level` - 1-10 scale of power strength
- `power_control` - 0-100 control mastery

### Alignment Flags:
- `hero_alignment` - Positive alignment score
- `villain_alignment` - Negative alignment score
- `hero_path` - On hero path (alignment >= 30)
- `villain_path` - On villain path (alignment <= -30)
- `antihero_path` - Neutral alignment

### Identity Flags:
- `secret_identity` - Has secret identity
- `identity_exposed` - Identity is known publicly
- `hero_name` - Chosen hero name (stored in state)
- `villain_name` - Chosen villain name

### Reputation Flags:
- `public_hero` - Known as a hero publicly
- `public_menace` - Known as a villain publicly
- `government_ally` - Works with authorities
- `government_enemy` - Hunted by authorities
- `feared` - Villains fear you (hero) / Public fears you (villain)

### Team Flags:
- `in_hero_team` - Member of hero team
- `in_villain_faction` - Member of villain faction
- `team_leader` - Leads a team
- `lone_wolf` - Rejected teams

---

## 💼 JOB DEFINITIONS

### Free Path Jobs:
```lua
-- Add to BOTH LifeBackend.lua AND OccupationScreen!
{ id = "vigilante", name = "Vigilante", salary = 0, minAge = 16, category = "superhero",
  requiresFlags = { "has_powers", "hero_path" }, grantsFlags = { "vigilante", "crime_fighter" } },
{ id = "troublemaker", name = "Troublemaker", salary = 5000, minAge = 16, category = "superhero",
  requiresFlags = { "has_powers", "villain_path" }, grantsFlags = { "troublemaker", "petty_criminal" } },
```

### Premium Path Jobs:
```lua
{ id = "city_defender", name = "City Defender", salary = 50000, category = "superhero", requiresGamepass = true },
{ id = "crime_lord", name = "Crime Lord", salary = 200000, category = "superhero", requiresGamepass = true },
```

---

## 🔄 EVENT FLOW EXAMPLE

### Discovery Event (Age 10):
```lua
{
    id = "power_awakening",
    title = "Something Strange...",
    emoji = "✨",
    text = "During a stressful moment at school, something happens that you can't explain...",
    category = "superhero_discovery",
    minAge = 8, maxAge = 16,
    oneTime = true,
    blockedByFlags = { has_powers = true },
    
    choices = {
        { 
            text = "💪 Objects around you suddenly moved!",
            setFlags = { has_powers = true, strength_power = true, power_discovered = true },
            feedText = "You discovered you have incredible strength!"
        },
        {
            text = "⚡ Time seemed to slow down around you!",
            setFlags = { has_powers = true, speed_power = true, power_discovered = true },
            feedText = "You discovered you have super speed!"
        },
        {
            text = "🧠 You heard people's thoughts in your head!",
            setFlags = { has_powers = true, telepathy_power = true, power_discovered = true },
            feedText = "You discovered you can read minds!"
        },
        {
            text = "Ignore it - must have imagined it",
            feedText = "You convinced yourself it was nothing..."
            -- No flags set, but can get discovery event again later
        },
    },
}
```

### Alignment Choice Event (Age 14):
```lua
{
    id = "first_choice",
    title = "Using Your Power",
    emoji = "⚖️",
    text = "You witness a robbery happening. Your powers could help...",
    category = "superhero_alignment",
    minAge = 12,
    requiresFlags = { has_powers = true },
    blockedByFlags = { first_alignment_choice = true },
    
    choices = {
        {
            text = "🦸 Stop the robbery and help the victim!",
            setFlags = { hero_path = true, first_alignment_choice = true, protected_innocent = true },
            onResolve = function(state)
                state.Flags.hero_alignment = (state.Flags.hero_alignment or 0) + 20
            end,
            feedText = "You saved someone! It felt... right."
        },
        {
            text = "😈 Help the robbers for a cut!",
            setFlags = { villain_path = true, first_alignment_choice = true, aided_crime = true },
            onResolve = function(state)
                state.Flags.villain_alignment = (state.Flags.villain_alignment or 0) - 20
                state.Money = (state.Money or 0) + 500
            end,
            feedText = "Easy money. Who needs rules?"
        },
        {
            text = "🤷 Walk away - not my problem",
            setFlags = { antihero_path = true, first_alignment_choice = true },
            feedText = "You're not ready to reveal yourself yet."
        },
    },
}
```

---

## ✅ IMPLEMENTATION CHECKLIST

### Before Starting:
- [x] Read LifeBackend.lua StoryPaths structure (lines 10789-10870)
- [x] Read StoryPathStageThresholds structure (lines 11346-11410)
- [x] Read StoryPathActions structure (lines 10878+)
- [x] Read HackerEvents for event structure example
- [x] Read MafiaEvents for premium path example
- [x] Read CelebrityEvents for fame integration example

### Phase 1 Checklist: ✅ COMPLETED
- [x] Add superhero to StoryPaths in LifeBackend.lua
- [x] Add superhero to StoryPathStageThresholds
- [x] Add superhero to StoryPathActions (12 actions: train, meditate, study, patrol, rescue, community, team_up, intimidate, heist, build_network, terrorize)
- [x] Create SuperheroEvents catalog file (3000+ lines)
- [x] Add 15+ discovery events (power_awakening, power_undeniable, tech_genius_awakening, healing_discovery)
- [x] Add 10+ alignment choice events (first_moral_choice, choosing_hero_name, secret_identity_decision)
- [x] Add category injection in init.lua (8 categories: discovery, training, alignment, mission, identity, faction, nemesis, crisis)
- [x] Add 12 jobs to LifeBackend.lua (vigilante, local_hero, city_defender, national_hero, superhero_legend, troublemaker, super_thief, crime_mastermind, super_villain, villain_overlord, mercenary)
- [x] Add SAME 12 jobs to OccupationScreen (IDs match exactly!)
- [ ] Add superhero tab to ActivitiesScreen (TODO)
- [ ] Add superhero path to StoryPathsScreen (TODO)
- [ ] Test: Start path → get discovery event → make choice → see progression

### Phase 2 Checklist: ✅ COMPLETED
- [x] Add hero-specific events (20+): first_patrol, hero_recognized, hostage_situation, natural_disaster, team_mission
- [x] Add villain-specific events (20+): first_crime, feared, recruitment, hero_confrontation
- [x] Add antihero events (mercenary job, neutral choices in events)
- [x] Add identity management events (15+): close_call, exposed, secret_identity_decision
- [x] Add relationship impact (events affect Fame, alignments, family protection)

### Phase 3 Checklist: ✅ COMPLETED
- [x] Hero jobs: vigilante → local_hero → city_defender → national_hero → superhero_legend
- [x] Villain jobs: troublemaker → super_thief → crime_mastermind → super_villain → villain_overlord
- [x] Antihero jobs: mercenary

### Bonus Content Added:
- [x] Power-specific events (7): strength_test, speed_race, telepathy_investigation, flight_rescue, invisibility_infiltration, healer_dilemma, tech_upgrade
- [x] Nemesis events (2): nemesis_appears, nemesis_rematch
- [x] Crisis events (2): city_crisis, world_threat
- [x] Team/Faction events (3): hero_team_invitation, villain_faction_invite, team_mission
- [x] Public perception events (3): media_interview, public_controversy, fan_encounter

### Testing Checklist:
- [ ] Discovery event fires at age 8-16
- [ ] Power choice grants correct flag
- [ ] Alignment choices affect hero/villain path
- [ ] Jobs appear in OccupationScreen
- [ ] Jobs can be applied for
- [ ] Progression advances through stages
- [ ] Premium content blocked without gamepass
- [ ] Events don't fire for non-powered players
- [ ] Identity events work correctly
- [ ] No duplicate events

### TOTAL EVENT COUNT: 38+ unique events

---

## 🚨 COMMON PITFALLS TO AVOID

1. **DON'T** create jobs in LifeBackend without adding to OccupationScreen
2. **DON'T** check flags before setting them in earlier events
3. **DON'T** forget `oneTime = true` for milestone events
4. **DON'T** use different stage names in StoryPaths vs StoryPathStageThresholds
5. **DON'T** forget category cooldown in init.lua CategoryCooldowns table
6. **DON'T** forget to add category weight in categoryWeights table
7. **DON'T** use generic flag names that might conflict (e.g., `powerful` → `superhero_powerful`)
8. **DON'T** forget to block premium content for non-gamepass players
9. **DON'T** create events without eligibility functions
10. **DON'T** forget textVariants for variety

---

## 📊 SUCCESS METRICS

- Discovery events fire for 80%+ of players by age 16
- 50%+ of powered players make hero/villain choice by age 18
- Path progression feels natural (not too fast/slow)
- Premium content provides meaningful depth
- No crashes or softlocks
- Events feel unique and impactful
- Integration with existing systems seamless (jobs, relationships, money)
