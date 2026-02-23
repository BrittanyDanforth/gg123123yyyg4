# Event Content Depth Analysis

## Executive Summary

**Total unique event definitions: 3,714** across 101 files (46 Catalog + 55 top-level Lua).

The game has a heavily front-loaded content curve: **ages 25-45 have 3.3x more available events than ages 0-4**, and the **Senior stage (65+) has a critical density problem** with only 58.7 unique events per year of age vs 352 at Young Adult. After completing a major path (Superhero/Celebrity/Mafia), a retired 75-year-old player has access to ~1,135 generic events — but 78% of those are also available at every other life stage, making late-game feel repetitive.

---

## Table 1: Event Counts Per File

### Catalog Files (46 files, 1,263 events)

| File | Events | File Size |
|------|-------:|----------:|
| SuperheroEvents | 103 | 348,430 |
| EarlyLifeEvents | 115 | 233,770 |
| MilitaryCareerEvents | 62 | 131,206 |
| DoubleLivesEvents | 34 | 129,448 |
| RapperContentCreatorEvents | 41 | 128,360 |
| AssetEvents | 49 | 122,923 |
| RomanceEvents | 36 | 90,806 |
| CrimeEvents | 30 | 83,388 |
| YouthAthleticsEvents | 23 | 80,884 |
| NFLCareerEvents | 37 | 80,544 |
| ChildhoodSagaEvents | 22 | 76,389 |
| NBACareerEvents | 34 | 72,691 |
| CareerEvents | 31 | 69,626 |
| ProgressiveLifeEvents | 40 | 69,112 |
| PersonalizedAssetEvents | 30 | 63,839 |
| StreetHustlerEvents | 27 | 63,944 |
| CollegeSportsEvents | 26 | 63,958 |
| HackerEvents | 42 | 62,798 |
| CoreMilestones | 20 | 62,590 |
| CrimeEmpireEvents | 19 | 60,538 |
| CareerExpansionEvents | 23 | 58,584 |
| TechCareerEvents | 20 | 55,607 |
| PoliceEvents | 15 | 54,042 |
| RandomLifeEvents | 35 | 51,633 |
| StoryArcEvents.lua | 15 | 51,112 |
| MusicianCareerEvents | 19 | 48,851 |
| AthleteCareerEvents | 19 | 49,367 |
| RacingEvents | 27 | 48,055 |
| GovernmentCareerEvents | 19 | 45,488 |
| LawCareerEvents | 17 | 43,948 |
| EducationCareerEvents | 20 | 42,689 |
| ServiceCareerEvents | 18 | 41,424 |
| OfficeCareerEvents | 17 | 40,531 |
| ActorCareerEvents | 19 | 39,838 |
| TradesCareerEvents | 18 | 39,038 |
| InvestmentBankingEvents | 18 | 38,666 |
| MedicalCareerEvents | 15 | 34,317 |
| MinorLeagueEvents | 20 | 32,423 |
| FastFoodEvents | 9 | 31,259 |
| GamerCareerEvents | 13 | 30,137 |
| GLeagueEvents | 19 | 27,684 |
| YoungLifeEvents | 12 | 22,945 |
| CreativeCareerEvents | 11 | 22,312 |
| ScienceCareerEvents | 10 | 20,440 |
| EnforcerEvents | 7 | 19,321 |
| IntelligenceCareerEvents | 7 | 16,278 |

### Top-Level Lua Files (55 files, 2,451 events)

| File | Events | File Size |
|------|-------:|----------:|
| CelebrityEvents.lua | 236 | 185,887 |
| RoyaltyEvents.lua | 223 | 330,089 |
| Teen.lua | 148 | 271,147 |
| Adult.lua | 114 | 240,961 |
| Childhood.lua | 101 | 201,039 |
| MafiaEvents.lua | 98 | 172,391 |
| ActivityEvents.lua | 87 | 57,329 |
| Career.lua | 77 | 148,523 |
| Random.lua | 74 | 181,375 |
| JobSpecificEvents.lua | 71 | 134,382 |
| PremiumIntegratedEvents.lua | 62 | 190,735 |
| AdultExpanded.lua | 57 | 121,268 |
| ToddlerPreschoolEvents.lua | 56 | 102,888 |
| LifeExperiences.lua | 53 | 92,461 |
| ChildhoodExpanded.lua | 52 | 105,889 |
| Relationships.lua | 50 | 98,533 |
| RelationshipsExpanded.lua | 47 | 90,965 |
| TeenExpanded.lua | 46 | 83,350 |
| Milestones.lua | 37 | 114,216 |
| Senior.lua | 40 | 99,350 |
| FriendshipDecayEvents.lua | 34 | 80,672 |
| FinancialEvents.lua | 31 | 76,373 |
| HealthEvents.lua | 31 | 112,255 |
| SchoolExpanded.lua | 32 | 80,775 |
| HomelessEvents.lua | 30 | 49,883 |
| MedicalActivityEvents.lua | 28 | 40,341 |
| RandomExpanded.lua | 27 | 55,488 |
| SchoolActivityEvents.lua | 27 | 41,817 |
| SeniorExpanded.lua | 26 | 45,927 |
| HobbyActivityEvents.lua | 25 | 39,101 |
| RomanceActivityEvents.lua | 25 | 45,946 |
| MiscEvents.lua | 25 | 30,867 |
| PrisonActivityEvents.lua | 24 | 42,543 |
| VehicleEvents.lua | 22 | 98,695 |
| HobbyEvents.lua | 21 | 45,296 |
| VacationActivityEvents.lua | 21 | 38,930 |
| FamilyEvents.lua | 21 | 50,129 |
| CommunityEvents.lua | 20 | 41,363 |
| CareerActivityEvents.lua | 20 | 35,732 |
| PropertyEvents.lua | 20 | 74,994 |
| CrimeActivityEvents.lua | 20 | 23,203 |
| SocialActivityEvents.lua | 20 | 30,418 |
| SpecialMoments.lua | 19 | 26,768 |
| DailyLifeEvents.lua | 18 | 36,244 |
| LifeChallenges.lua | 16 | 30,693 |
| SeasonalEvents.lua | 16 | 33,298 |
| LawCareerEvents (not .lua) | — | (in Catalog) |
| LegalEvents.lua | 13 | 34,247 |
| LuckEvents.lua | 13 | 18,539 |
| TravelEvents.lua | 13 | 32,943 |
| SocialMediaEvents.lua | 12 | 23,356 |
| PetEvents.lua | 12 | 27,635 |
| SuperheroPremiumEvents.lua | 11 | 54,901 |
| ReputationEvents.lua | 10 | 14,464 |
| PleaDealEvents.lua | 4 | 27,937 |

---

## Table 2: Events Per Life Stage

| Life Stage | Total Events | Exclusive* | Career | Non-Career | Events/Year |
|---|---:|---:|---:|---:|---:|
| **Baby/Toddler (0-4)** | 974 | 53 | 114 | 860 | **194.8** |
| **Childhood (5-12)** | 1,466 | 202 | 126 | 1,340 | **183.5** |
| **Teen (13-17)** | 1,731 | 155 | 210 | 1,521 | **346.6** |
| **Young Adult (18-25)** | 2,817 | 55 | 698 | 2,119 | **352.4** |
| **Adult (26-45)** | 2,848 | 15 | 761 | 2,087 | **142.5** |
| **Middle Age (46-64)** | 2,632 | 2 | 612 | 2,020 | **138.6** |
| **Senior (65+)** | 2,054 | 24 | 278 | 1,776 | **58.7** |

\* Exclusive = events whose entire age range falls within this stage only.

**795 events (21.4%) have NO age restriction** and inflate all stage counts equally. These are mostly from CelebrityEvents (216), ActivityEvents (87), RoyaltyEvents (62), and various Activity files.

### Year-by-Year Density (excluding no-age-restriction events)

```
Age  0: ████ 19 events (newborn)
Age  1: ██████ 35
Age  2: ████████ 65
Age  3: ████████████ 118
Age  4: ██████████████ 145
Age  5: ████████████████████████████ 281     ← jump at school entry
Age 10: ████████████████████████████████████████████ 450
Age 13: ████████████████████████████████████████████████ 495
Age 16: ████████████████████████████████████████████████████████████████████████████████ 858
Age 18: ████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████ 1,252 ← career events unlock
Age 25: ████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████ 1,863 ← PEAK
Age 30: █████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████ 1,959 ← absolute peak
Age 50: ████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████ 1,790
Age 65: ██████████████████████████████████████████████████████████████████████████████████████████████████████████████████████████ 1,240
Age 75: ████████████████████████████████████████████████████████████████████████████████████ 876
Age 85: ███████████████████████████████████████████████████████████ 599
Age 95: ████████████████████████████████████ 365
Age 99: ███████████████████████████████████ 334
```

---

## Table 3: Content Gap Analysis

### Critical Finding: No Age Has Zero Events

There are no hard "content deserts" where a player sees nothing. However, the **relative** density drop-off is severe:

| Gap Range | Events at That Age | % of Peak (1,959) | Risk Level |
|---|---:|---:|---|
| **Age 0** | 19 specific events | 1.0% | **EXTREME** — newborn year is almost empty |
| **Age 1** | 35 specific events | 1.8% | **EXTREME** — barely any content |
| **Ages 2-4** | 65-145 events | 3-7% | **SEVERE** — mostly filler/milestone |
| **Ages 80-85** | 599-834 events | 31-43% | **MODERATE** — starts feeling thin |
| **Ages 86-90** | 573-574 events | 29% | **MODERATE-HIGH** — noticeable repetition |
| **Ages 91-99** | 334-366 events | 17-19% | **HIGH** — long-lived players see repeats |

### The "Boring Baby" Problem (Ages 0-4)

At age 0, there are only **19 age-specific events** (14 of which are 0-1 range, plus 5 royalty-specific). The remaining 795 "available" events are no-age-restriction ones (Celebrity, Activity, etc.) which are gated behind eligibility checks and won't fire for a baby.

**Actual baby experience:** A newborn sees ~2-3 events from EarlyLifeEvents and ProgressiveLifeEvents (first smile, first crawl, personality emerging). A player aging from 0-4 likely sees fewer than 10 unique events across 5 years, meaning 2-3 button clicks with minimal content. This is the **first impression of the game**.

### The "Retirement Cliff" Problem (Ages 65+)

The Senior stage spans 35 years (65-99) but only has:
- **40 events** in `Senior.lua`
- **26 events** in `SeniorExpanded.lua`
- **77 total** senior-exclusive events (minAge >= 60)

With a 35-year stage and ~59 events/year average, but many of those are wide-range events also available at younger ages. A player who reaches 80+ will see the same health/retirement/grandchild events cycling. The one-time events (81 total at age 75) are exhausted within a few years.

---

## Table 4: Path-Specific Event Coverage

### Superhero Path (114 events)

| Life Stage | Events Available |
|---|---:|
| Baby/Toddler (0-4) | 2 |
| Childhood (5-12) | 29 |
| Teen (13-17) | 58 |
| Young Adult (18-25) | 110 |
| Adult (26-45) | 111 |
| Middle Age (46-64) | 111 |
| Senior (65+) | 110 |

Well-distributed across adult life. Most events use minAge 10-20 with maxAge 99. Good longevity.

### Mafia/Crime Path (174 events)

| Life Stage | Events Available |
|---|---:|
| Baby/Toddler (0-4) | 28 |
| Childhood (5-12) | 28 |
| Teen (13-17) | 54 |
| Young Adult (18-25) | 147 |
| Adult (26-45) | 171 |
| Middle Age (46-64) | 158 |
| **Senior (65+)** | **82** |

Drops significantly for seniors. An aging mob boss has fewer unique crime events. Most crime events cap at maxAge 60-70.

### Celebrity Path (315 events)

| Life Stage | Events Available |
|---|---:|
| Baby/Toddler (0-4) | 216 |
| Childhood (5-12) | 216 |
| Teen (13-17) | 258 |
| Young Adult (18-25) | 310 |
| Adult (26-45) | 313 |
| Middle Age (46-64) | 303 |
| Senior (65+) | 246 |

Largest path by far (CelebrityEvents.lua alone has 236 events). 216 events at Baby are almost all no-age-restriction stage-based fame events that won't actually trigger for babies. Good coverage across all ages.

---

## Table 5: Endgame Content Analysis

### After Completing All Paths (Age 50, Retired)

| Category | Count |
|---|---:|
| Total events available at age 50 | 2,587 |
| After removing Superhero/Mafia/Celebrity events | 1,989 |
| After also removing career-specific events | **1,450** |

### After Completing All Paths (Age 75, Retired)

| Category | Count |
|---|---:|
| Total events available at age 75 | 1,673 |
| After removing path-specific content | 1,265 |
| After also removing career events | **1,135** |

**Top endgame content sources at 75:**

| File | Events |
|---|---:|
| RoyaltyEvents.lua | 145 (requires royalty path) |
| ActivityEvents.lua | 87 (no age restriction) |
| Random.lua | 57 |
| Adult.lua | 37 |
| Senior.lua | 34 |
| LifeExperiences.lua | 32 |
| DoubleLivesEvents | 31 |
| RandomLifeEvents | 31 |
| HealthEvents.lua | 29 |

**Of the 1,135 endgame events:** 81 are one-time (exhausted quickly), 1,054 are repeatable. Of those repeatable, 885 have cooldown < 5 years, meaning they can cycle frequently. This creates an **illusion of content** — the same events recur every 2-3 years.

### Repetition Risk Score

| Life Stage | Events/Year | One-Time | Repeatable | Risk |
|---|---:|---:|---:|---|
| Baby/Toddler | 194.8 | 86 | 888 | LOW (short stage) |
| Childhood | 183.5 | 189 | 1,279 | LOW |
| Teen | 346.6 | 228 | 1,505 | VERY LOW |
| Young Adult | 352.4 | 440 | 2,379 | VERY LOW |
| Adult | 142.5 | 433 | 2,417 | LOW |
| Middle Age | 138.6 | 342 | 2,292 | LOW-MEDIUM |
| **Senior** | **58.7** | **220** | **1,836** | **HIGH** |

---

## Critical Content Gaps (Ranked by Impact)

### 1. AGE 0-2: "The Boring Baby" (CRITICAL)
- **19 events at age 0**, 35 at age 1, 65 at age 2
- This is the player's FIRST EXPERIENCE of the game
- Only 14 events are specifically for newborns
- **Impact:** First 2-3 minutes of gameplay feel empty, hurting first-session retention

### 2. AGES 85-99: "The Endless Senior" (HIGH)
- 334-599 events (17-31% of peak)
- Senior stage lasts 35 years but only 66 dedicated senior events
- One-time events exhaust within 5-10 years
- Players who live to 90+ see heavy repetition
- **Impact:** Players who invest deeply (long playthroughs) feel punished

### 3. AGES 3-4: "The Toddler Gap" (MODERATE-HIGH)
- 118-145 events, but mostly generic milestones
- Ages 3-4 are a brief transition period with few memorable events
- **Impact:** Early game feels like a "hold to skip" phase

### 4. POST-PATH ENDGAME: "The Empty Victory" (HIGH)
- After completing Superhero OR Mafia OR Celebrity, there are ~1,135 generic events left
- 87 of those are from ActivityEvents (no age restriction, always available = repetitive)
- RoyaltyEvents contributes 145 but only for royalty players
- **Without an active career or path, a retired senior has ~40 Senior.lua + 26 SeniorExpanded.lua unique events**
- **Impact:** Players who "beat the game" have nothing compelling to do. Day 7 dropout.

### 5. MIDDLE AGE NON-CAREER (MODERATE)
- Only 2 exclusive events for ages 46-64
- Nearly all content in this range is shared with Adult (26-45)
- No unique "midlife crisis", "empty nest", or "peak earning" event clusters
- **Impact:** Ages 46-64 feel identical to 26-45, just with health declining

---

## Recommendations

1. **Triple the age 0-4 content** — add 50+ baby/toddler events (daycare drama, sibling rivalry, funny firsts, family dynamics)
2. **Create "Legacy Events" for 75+** — memoir writing, great-grandchildren, community elder status, passing down wisdom (need 40-60 new events)
3. **Add "Post-Path" event chains** — retired superhero mentoring, ex-mob boss in witness protection, washed-up celebrity comeback
4. **Create Middle Age exclusive content** — midlife crisis, children leaving home, career peak/burnout, health wake-up calls
5. **Reduce wide-range event spans** — events like "minAge=18, maxAge=99" dilute uniqueness; narrow them to create more age-specific flavor
