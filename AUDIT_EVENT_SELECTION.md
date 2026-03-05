# Event Selection System Audit

**File:** `LifeServer/Modules/LifeEvents/init.lua` (~10,857 lines)
**Date:** 2026-03-05

## 1. Main Event Selection Function

**Function:** `LifeEvents.buildYearQueue(state, options)`
**Location:** Lines 3439–7963 (~4,500 lines)
**Called as:** `LifeEvents.buildYearQueue(playerState, { maxEvents = 1 })`

## 2. Event Selection Flow (in execution order)

| Phase | Lines | Description |
|-------|-------|-------------|
| A. Category Building | 3636–4571 | Builds category list for player's life stage + dynamic career/passion injections |
| B. Premium Path Validation | 4571–4760 | Injects premium categories (royalty, mafia, celebrity, superhero) for gamepass owners |
| C. Milestone & Priority Injection | 4762–5560 | Force-injects graduation, critical milestones, soft milestones, `isMilestone`/`mustTrigger` events, `AgeMilestoneEvents` |
| D. Path-Specific Injection | 5562–5971 | Crime empire, double lives, hacker, racing, secret identity — each with probability gate |
| E. Life Stage Injection | 5973–7541 | School (45%), early life, college (40%), tech chain (45%), teen (35%), law (45%), career-generic (35%), mafia (35%), celebrity (35%), universal career (40%), homeless (70%), wedding, rapper/creator firsts |
| F. Premium Integrated Events | 7552–7579 | 25% chance for adults (18+) to get premium-integrated event |
| G. Royalty/Celebrity Milestones | 7582–7736 | Premium milestone events by age |
| H. Main Event Pool | 7738–7963 | Collects ALL eligible events from ALL categories, weighted random selection — final fallback |

Most injection blocks short-circuit with `return selectedEvents` if they fire.

## 3. Probability/Chance Systems

There is **no single `baseEventChance` or `eventChancePerYear`**. Instead, five layered systems control event firing:

### Layer 1: `quietChance` — Lines 7846–7890

Per-stage probability of a "quiet year" (no events at all), checked only if no prior phase selected an event.

| Stage | quietChance | With job | Ages 13–25 + job |
|-------|------------|----------|-------------------|
| baby (0–2) | 0.02 | 0.01 | — |
| toddler (3–4) | 0.02 | 0.01 | — |
| child (5–12) | 0.03 | 0.015 | — |
| teen (13–17) | 0.02 | 0.005 | 0.005 |
| young_adult (18–29) | 0.03 | 0.0075 | 0.0075 |
| adult (30–49) | 0.05 | 0.025 | — |
| middle_age (50–64) | 0.06 | 0.03 | — |
| senior (65+) | 0.08 | 0.04 | — |

Entertainment careers get an additional `*0.1` reduction.

**Verdict:** quietChance is 0.5–8% — NOT the main cause of empty ages.

### Layer 2: Per-Event `baseChance` — Lines 2711–2726

Individual events can set `baseChance` (typically 0.35–0.45). Checked inside `canEventTrigger()`.

- Never-seen events: `baseChance * 3.0` (capped at 1.0) — effectively guaranteed
- Seen once: `baseChance * 2.0`
- Seen twice: `baseChance * 1.5`
- Seen 3+ times: raw `baseChance` (55–65% rejection rate)

Typical values: Adult.lua has 88/114 events with baseChance, Random.lua has 68/74.

### Layer 3: Per-Event Cooldowns — Lines 1924–1946

Default 2-year cooldown. Random events: 3 years. Career events: 2 years.
Blocks the SAME event from repeating within the cooldown window.

### Layer 4: Category Cooldowns — Lines 1970–2040

After any event fires in a category, ALL events in that category are blocked:

- injury/illness: 3 years
- career_tech/career_medical/career_hacker: 4 years
- crime/social_media/celebrity: 3 years
- disaster: 5 years
- superhero_evolution/superhero_world_crisis: 8 years
- Many career categories: 2–3 years

### Layer 5: Injection Probability Gates

Each injection block independently rolls probability. For a typical employed adult (no special flags), applicable injections are:

| Injection | Chance | Fires for typical adult? |
|-----------|--------|--------------------------|
| Career-specific (L7132) | 35% | Yes if career mapped |
| Universal career (L7283) | 40% | Yes if employed |
| Premium integrated (L7552) | 25% | Yes if age 18+ |

Combined probability of at least one firing: ~70.7%.
Combined failure probability: ~29.3%.

For UNEMPLOYED adults without special flags: almost all injections are inapplicable.

## 4. Progressive/Milestone vs Random Event Decision

No binary switch. Instead:

- **Ages 0–6:** `AgeMilestoneEvents` (20–30+ events per age, 60% chance) + `softMilestones` (ages 5–6 only, 55% chance) + main pool
- **Ages 7–12:** `AgeMilestoneEvents` + `softMilestones` (ages 7–11) + school injection (30%) + youth athletics
- **Ages 13–17:** `softMilestones` (ages 13–16) + `AgeMilestoneEvents` + teen injection (35%) + `criticalMilestones` (age 17)
- **Ages 18–29:** `criticalMilestones` (17–19, 21–22) + `AgeMilestoneEvents` (every age) + career/college injections
- **Ages 30+:** `AgeMilestoneEvents` ONLY at ages 30, 35, 40, 50, 60, 65, 70, 75, 80. **All other adult ages have NO milestone coverage.**

## 5. `AgeMilestoneEvents` Coverage Gaps

Ages WITH entries: 0–29 (every age), 30, 35, 40, 50, 60, 65, 70, 75, 80.

Ages WITHOUT entries (rely entirely on injections + main pool):
- **31–34, 36–39, 41–49, 51–59, 61–64, 66–69, 71–74, 76–79, 81+**

These gap ages lose the 60% milestone event chance that reliably covers younger ages.

## 6. Root Causes for Ages With No Events

### Cause A: Milestone gap for adult ages
`AgeMilestoneEvents` and `softMilestones` have no entries for ages 31–34, 36–39, 41–49, etc. The 55–60% milestone trigger chance simply doesn't apply.

### Cause B: Injection probability cascade failure
For typical adults, career injections have ~29% combined failure rate. For unemployed adults, failure rate approaches 75–95%.

### Cause C: Category cooldown depletion
After a few years of events, aggressive category cooldowns (3–4 years) block large portions of the event pool simultaneously.

### Cause D: `baseChance` filtering in main pool
Events seen 3+ times have 55–65% individual rejection from `baseChance`. Compounds with cooldowns to thin the pool.

### Cause E: Empty candidate pool = immediate return
At line 7879, if `candidateEvents == 0`, the function returns `{}` with no fallback or retry.

## 7. Recommended Changes

### R1: Fill `AgeMilestoneEvents` gaps (HIGHEST IMPACT)
Add entries for ages 31–34, 36–39, 41–49, 51–59, 61–64, 66–69, 71–74, 76–79 using existing adult events (career_peak, health_checkup, hobby_discovery, nostalgia_moment, etc.).

### R2: Add empty-pool fallback (HIGH IMPACT)
At line 7879, instead of returning `{}`, retry with relaxed cooldowns or broader category search to guarantee at least one event.

### R3: Raise career injection probability (MEDIUM IMPACT)
Increase career-specific from 35% to 50% or universal career from 40% to 55% for employed adults. Or add a combined check that fires if both miss.

### R4: Add generic life event injection for unemployed adults (MEDIUM IMPACT)
Add ~50% injection for generic adult events (health, relationship, financial, social, hobby) for adults without a job.

### R5: Dynamic cooldown relaxation (MEDIUM IMPACT)
If a player has gone 2+ ages with no events, temporarily reduce category cooldowns by 50%.

### R6: Move `baseChance` from hard gate to weight multiplier (LOW-MEDIUM IMPACT)
Instead of rejecting events in `canEventTrigger`, multiply their weight by `baseChance` so they always enter the pool but with lower selection probability.
