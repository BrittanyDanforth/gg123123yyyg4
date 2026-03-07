# PresidentEvents Deep Audit Report

**File:** `/workspace/LifeServer/Modules/LifeEvents/Catalog/PresidentEvents`  
**Lines:** 2792  
**Events:** 22 (in `PresidentEvents.events` table)  
**Date:** 2026-03-07  

---

## SYSTEMIC ISSUE: Double Stat Application

**Severity: HIGH (affects 20 of 22 events)**

The event engine applies `choice.effects` (line 9039 of `init.lua`) **before** calling `choice.onResolve`. Many events in this file define stat changes in BOTH `effects = { Happiness = X }` AND call `modStatIfPossible(state, "Happiness", Y)` inside `onResolve`. This causes the stat to be applied **twice**.

Example from `president_inauguration`, choice 1:
- `effects = { Happiness = 20 }` → engine applies +20 Happiness
- `modStatIfPossible(state, "Happiness", 30)` in `onResolve` → applies +30 Happiness
- **Result:** Player gets +50 Happiness instead of the intended amount

This is the single most impactful class of bug in the file. Every instance is catalogued per-event below.

---

## EVENT-BY-EVENT AUDIT

---

### 1. `president_inauguration` (Lines 281–374)

**Choices:** 4 ✅  
**onResolve meaningful:** Yes — sets flags, modifies approval/legacy, grants political progress ✅  
**Counters updated:** `president_style`, `president_enemies` ✅  
**modifyApproval() used:** Yes ✅  
**Feed messages:** All choices have `addFeed()` in `onResolve` ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 1 | 306, 317 | **High** | Choice 1: `effects.Happiness = 20` + `modStatIfPossible("Happiness", 30)` = +50 Happiness (double application) |
| 2 | 325, 333 | **High** | Choice 2: `effects.Happiness = 15` + `modStatIfPossible("Happiness", 25)` = +40 Happiness (double application) |
| 3 | 339, 351 | **High** | Choice 3: `effects.Happiness = 10` + `modStatIfPossible("Happiness", 20)` = +30 Happiness (double application) |
| 4 | 358, 370 | **High** | Choice 4: `effects.Happiness = 5` + `modStatIfPossible("Happiness", 10)` = +15 Happiness (double application) |

**Fix:** Remove `effects` entries and keep only the `modStatIfPossible` calls in `onResolve` (or vice versa).

---

### 2. `president_sign_law` (Lines 379–469)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — signs/vetoes law, updates counters, dynamic approval ✅  
**Counters updated:** `president_laws_passed`, `president_laws_vetoed` ✅  
**modifyApproval() used:** Yes ✅  
**Feed messages:** All choices ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 5 | 449, 462 | **Medium** | Choice 3 (negotiate): `effects.Smarts = 3` + `modStatIfPossible("Smarts", 3)` on success path = +6 Smarts (double application) |

**Otherwise well-implemented.** Dynamic law selection, controversy scaling, different approval outcomes for popular vs unpopular laws. ✅

---

### 3. `president_executive_order` (Lines 472–528)

**Choices:** 2 ⚠️  
**onResolve meaningful:** Yes — branching outcomes with 3-way roll ✅  
**Counters updated:** `executive_orders_signed` ✅  
**modifyApproval() used:** Yes ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 6 | 489–528 | **Low** | Only 2 choices. Could have a third option like "Table it for later" or "Modify the scope" |
| 7 | 495–513 | **Medium** | Choice 1 does NOT call `grantPoliticalProgress()` at all (choice 2 does with 3) |

**No duplicate stat issues.** Effects and onResolve don't overlap. ✅

---

### 4. `president_military_crisis` (Lines 533–657)

**Choices:** 4 ✅  
**onResolve meaningful:** Yes — complex branching with war escalation ✅  
**Counters updated:** `president_military_ops`, `president_wars_started`, `president_enemies`, `president_allies` ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 8 | 559, 574 | **High** | Choice 1: `effects.Happiness = -5` + `modStatIfPossible("Happiness", -15)` on war path = -20 combined |
| 9 | 559, 580 | **High** | Choice 1: `effects.Happiness = -5` + `modStatIfPossible("Happiness", 10)` on success = +5 net (confusing — starts with penalty then reward) |
| 10 | 559, 586 | **High** | Choice 1: `effects.Happiness = -5` + `modStatIfPossible("Happiness", -25)` on disaster = -30 combined |
| 11 | 614, 626 | **High** | Choice 3: `effects.Happiness = 5` + `effects.Smarts = 3` + `modStatIfPossible("Happiness", 20)` on peace = +25 Happiness (double) |
| 12 | 556–657 | **Low** | No `grantPoliticalProgress()` calls in any choice |

---

### 5. `president_end_war` (Lines 660–754)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — ends wars, clears war flags ✅  
**Counters updated:** `president_wars_ended` ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 13 | 685, 699 | **High** | Choice 1: `effects.Happiness = 10` + `modStatIfPossible("Happiness", 25)` on peace = +35 (double) |
| 14 | 709, 727 | **High** | Choice 2: `effects.Happiness = -10` + `modStatIfPossible("Happiness", -20)` on failure = -30 (double) |
| 15 | 706–754 | **Low** | Choices 2 and 3 don't call `grantPoliticalProgress()` (choice 1 calls with 10 on success) |

---

### 6. `president_foreign_summit` (Lines 760–845)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — trade deals, alliance building ✅  
**Counters updated:** `president_allies`, `president_enemies` ✅  
**Money effect:** Choice 1 grants $500,000 on success ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 16 | 812, 824 | **High** | Choice 2: `effects.Happiness = 5` + `modStatIfPossible("Happiness", 15)` on success = +20 (double) |

---

### 7. `president_national_disaster` (Lines 851–933)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — disaster response with consequences ✅  
**Money effect:** Choice 1 costs $100,000 ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 17 | 879, 891 | **High** | Choice 1: `effects.Happiness = 10` + `modStatIfPossible("Happiness", 15)` = +25 (double) |
| 18 | 919, 929 | **High** | Choice 3: `effects.Happiness = -5` + `modStatIfPossible("Happiness", -15)` = -20 (double) |

---

### 8. `president_pardon_request` (Lines 939–1023)

**Status: OK** ✅

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — sympathy-based outcomes, counter tracking ✅  
**Counters updated:** `president_pardons` ✅  
**No duplicate stats:** `effects` are modest, `onResolve` doesn't call `modStatIfPossible` ✅  
**Well-implemented:** Sympathy thresholds create meaningful different outcomes per pardon case.

---

### 9. `president_major_scandal` (Lines 1029–1108)

**Status: OK** ✅

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — different scandal management strategies with varying outcomes ✅  
**Counters updated:** `president_scandals` ✅  
**No duplicate stats** ✅  

---

### 10. `president_impeachment_threat` (Lines 1111–1210)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — handles removal, resignation, survival ✅  
**clearPresidentJob called:** On impeachment and resignation ✅  
**Eligibility:** Requires `president_scandals >= 2` AND `approval < 40` — well-gated ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 19 | 1141, 1153 | **High** | Choice 1: `effects.Happiness = -15` + `modStatIfPossible("Happiness", 20)` on survive = net +5 (double, confusing) |
| 20 | 1141, 1159 | **High** | Choice 1: `effects.Happiness = -15` + `modStatIfPossible("Happiness", -40)` on removal = -55 (double) |
| 21 | 1165, 1175 | **High** | Choice 2: `effects.Happiness = -20` + `modStatIfPossible("Happiness", -30)` = -50 (double) |
| 22 | 1180, 1193 | **High** | Choice 3: `effects.Happiness = -10` + `modStatIfPossible("Happiness", 25)` on speech success = +15 (double, swing) |
| 23 | 1180, 1205 | **High** | Choice 3: `effects.Happiness = -10` + `modStatIfPossible("Happiness", -35)` on removal = -45 (double) |

---

### 11. `president_reelection` (Lines 1216–1289)

**Choices:** 2 ⚠️  
**onResolve meaningful:** Yes — election simulation with approval-scaled win chance ✅  
**Win chance formula:** `(approval - 30) / 100 + 0.3`, clamped `[0.1, 0.9]` — **balanced** ✅  
**Resets `president_years_served`:** Yes, line 1259 ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 24 | 1245, 1264 | **High** | Choice 1 win: `effects.Happiness = 5` + `modStatIfPossible("Happiness", 30)` = +35 (double) |
| 25 | 1245, 1269 | **High** | Choice 1 lose: `effects.Happiness = 5` + `modStatIfPossible("Happiness", -20)` = -15 net (confusing — gain then penalty) |
| 26 | 1274, 1284 | **High** | Choice 2: `effects.Happiness = 10` + `modStatIfPossible("Happiness", 15)` = +25 (double) |
| 27 | 1216–1289 | **Low** | Only 2 choices — could have a "Run but drop out during primaries" option |

---

### 12. `president_state_of_union` (Lines 1294–1359)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 28 | 1318, 1325 | **High** | Choice 1: `effects.Happiness = 10` + `modStatIfPossible("Happiness", 15)` = +25 (double) |

Choices 2 and 3 are clean — no duplicate stats. ✅

---

### 13. `president_press_conference` (Lines 1362–1424)

**Status: OK** ✅

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — different media strategies with risk/reward ✅  
**No duplicate stats** ✅  

---

### 14. `president_yearly_review` (Lines 1430–1489)

**Choices:** 2 ⚠️  
**onResolve meaningful:** Partially — choice 1 is mostly a feed message with conditional `good_president` flag. Choice 2 grants political progress and smarts. ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 29 | 1460, 1475 | **Medium** | Choice 1: `effects.Happiness = 10` + `modStatIfPossible("Happiness", 5)` = +15 (double) |
| 30 | 1430–1489 | **Low** | Only 2 choices — could add "Frustrated — considering resignation" or similar |
| 31 | 1463–1476 | **Medium** | Choice 1: When `approval < 40`, no stat effects or flag changes occur — just a feed message. This is a lazy low-approval path. At minimum should set `bad_president = true` or give negative legacy |

---

### 15. `president_terror_threat` (Lines 1495–1570)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — complex outcomes for security decisions ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 32 | 1516, 1527 | **High** | Choice 1 success: `effects.Happiness = -5` + `modStatIfPossible("Happiness", 20)` = +15 net (confusing) |
| 33 | 1516, 1536 | **High** | Choice 1 failure: `effects.Happiness = -5` + `modStatIfPossible("Happiness", -15)` = -20 (double) |
| 34 | 1543, 1554 | **High** | Choice 2 failure: `effects.Happiness = 3` + `modStatIfPossible("Happiness", -25)` = -22 net (confusing — gain then penalty) |

---

### 16. `president_economic_crisis` (Lines 1576–1651)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — bailout vs stimulus vs laissez-faire ✅  
**Money effects:** Choice 1 costs $200K, Choice 2 costs $150K ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 35 | 1618, 1628 | **High** | Choice 2: `effects.Happiness = 8` + `modStatIfPossible("Happiness", 10)` = +18 (double) |
| 36 | 1634, 1645 | **High** | Choice 3 failure: `effects.Happiness = -3` + `modStatIfPossible("Happiness", -20)` = -23 (double) |

---

### 17. `president_scotus_nomination` (Lines 1656–1734)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — confirmation battles with rejection risk ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 37 | 1697, 1707 | **High** | Choice 2 confirm: `effects.Happiness = 3` + `modStatIfPossible("Happiness", 15)` = +18 (double) |
| 38 | 1718, 1727 | **High** | Choice 3 confirm: `effects.Happiness = 8` + `modStatIfPossible("Happiness", 20)` = +28 (double) |
| 39 | 1674–1734 | **Low** | No `grantPoliticalProgress()` in any choice — a SCOTUS appointment is a major political achievement |

---

### 18. `president_assassination_attempt` (Lines 1740–1796)

**Choices:** 2 ⚠️  
**onResolve meaningful:** Yes — survival mechanics with health effects ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 40 | 1762, 1774 | **High** | Choice 1 defiant: `effects.Happiness = -10` + `modStatIfPossible("Happiness", 20)` = +10 net (confusing swing) |
| 41 | 1740–1796 | **Low** | Only 2 choices — could add "Use it to push emergency legislation" |

---

### 19. `president_white_house_life` (Lines 1802–1867)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — personal moments with approval effects ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 42 | 1831, 1834 | **High** | Choice 1: `effects.Happiness = 15` + `modStatIfPossible("Happiness", 15)` = +30 (double, exact same value) |
| 43 | 1853, 1860 | **Medium** | Choice 3 spotted: `effects.Happiness = 8` + `modStatIfPossible("Happiness", 10)` = +18 (double) |
| 44 | 1853, 1862 | **Medium** | Choice 3 not spotted: `effects.Happiness = 8` + `modStatIfPossible("Happiness", 5)` = +13 (double) |

---

### 20. `president_nuclear_crisis` (Lines 1873–1961)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — nuclear war, hotline diplomacy, survival ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 45 | 1900, 1912 | **High** | Choice 1 nuclear war: `effects.Happiness = -30` + `modStatIfPossible("Happiness", -50)` = -80 (clamped to 0, but massive double) |
| 46 | 1925, 1935 | **High** | Choice 2 success: `effects.Happiness = -10` + `modStatIfPossible("Happiness", 30)` = +20 net (confusing swing) |

---

### 21. `president_approval_drift` (Lines 1967–2042)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — approval management strategies ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 47 | 2014, 2019 | **Medium** | Choice 2: `effects.Happiness = 5` + `modStatIfPossible("Happiness", 5)` = +10 (double, exact same value) |

---

### 22. `president_leave_office` (Lines 2048–2144)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — legacy calculation, post-presidency setup ✅  
**clearPresidentJob called:** Yes, all 3 choices ✅  
**Money:** All choices give $2,000,000 ✅  

**Exit scenario coverage:**
- ✅ Term limit (term 2, years >= 4): Handled by eligibility `term >= 2 and years >= 4`
- ✅ Lost reelection: `flags.president_lost_reelection` check
- ✅ One-term by choice: `flags.one_term_president and years >= 4`
- ✅ Impeached: `flags.president_impeached` check
- ✅ Resigned: `flags.president_resigned` check

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 48 | 2093, 2109 | **High** | Choice 1: `effects.Happiness = 20` + `modStatIfPossible("Happiness", 25)` = +45 (double) |
| 49 | 2131, 2140–41 | **High** | Choice 3: `effects = { Happiness = 15, Health = 10 }` + `modStatIfPossible("Happiness", 20)` + `modStatIfPossible("Health", 10)` = +35 Happiness, +20 Health (double for both stats) |
| 50 | 2048–2144 | **Medium** | The `text()` function always says "Your presidency is over" even for impeached/resigned presidents where `clearPresidentJob` was already called by the impeachment event. The event still fires (which is fine — closure moment), but could acknowledge the exit type |

---

### 23. `president_election_campaign` (Lines 2150–2276)

**Choices:** 4 ✅  
**onResolve meaningful:** Yes — full election simulation ✅  
**assignPresidentJob called:** On win ✅  

**Win chance analysis:**
| Campaign Style | Formula | At rep=5, inf=150 | At rep=10, inf=200 |
|---------------|---------|-------------------|---------------------|
| Positive | `0.35 + rep*0.02 + inf/500` | 0.75 | 0.95→0.8 (clamped) |
| Attack | `0.4 + rep*0.015 + inf/600` | 0.70 | 0.78→0.75 (clamped) |
| Populist | flat `0.45` | **0.45** | **0.45** |

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 51 | 2247–2248 | **Medium** | Choice 3 (populist): Flat 45% win chance — completely ignores reputation and influence. Should scale like other choices. Players who grind political stats get no benefit from choosing this. |
| 52 | 2185, 2199 | **High** | Choice 1 win: `effects.Happiness = 5` + `modStatIfPossible("Happiness", 30)` = +35 (double) |
| 53 | 2185, 2204 | **High** | Choice 1 lose: `effects.Happiness = 5` + `modStatIfPossible("Happiness", -25)` = -20 net (confusing) |
| 54 | 2212, 2228 | **High** | Choice 2 win: `effects.Happiness = -3` + `modStatIfPossible("Happiness", 25)` = +22 net (confusing) |
| 55 | 2212, 2234 | **High** | Choice 2 lose: `effects.Happiness = -3` + `modStatIfPossible("Happiness", -30)` = -33 (double) |
| 56 | 2242, 2253 | **High** | Choice 3 win: `effects.Happiness = 3` + `modStatIfPossible("Happiness", 30)` = +33 (double) |
| 57 | 2242, 2258 | **High** | Choice 3 lose: `effects.Happiness = 3` + `modStatIfPossible("Happiness", -20)` = -17 net (confusing) |

---

### 24. `president_war_casualties_report` (Lines 2282–2342)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 58 | 2306, 2312 | **High** | Choice 1: `effects.Happiness = -10` + `modStatIfPossible("Happiness", -10)` = -20 (double, exact same value) |

---

### 25. `president_war_protest` (Lines 2345–2407)

**Status: OK** ✅

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — meeting, condemnation, peace initiative ✅  
**Counters updated:** Sets `peace_initiative` flag ✅  
**No duplicate stats:** `effects` values are simple, `onResolve` doesn't call `modStatIfPossible` ✅  

---

### 26. `president_leadership_test` (Lines 2413–2496)

**Status: OK** ✅

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — style-specific branching for all 4 presidential styles ✅  
**No duplicate stats** ✅  
**Well-implemented:** Different narrative paths based on `president_style` choice from inauguration.

---

### 27. `president_cabinet_betrayal` (Lines 2502–2565)

**Status: OK** ✅

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — fire, accept resignation, or retaliate ✅  
**No duplicate stats** ✅  

---

### 28. `president_family_crisis` (Lines 2571–2638)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 59 | 2630, 2635 | **Medium** | Choice 3: `effects.Happiness = 5` + `modStatIfPossible("Happiness", 8)` = +13 (double) |

---

### 29. `president_g7_summit` (Lines 2644–2712)

**Status: OK** ✅

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — alliance building with allies/enemies tracking ✅  
**Counters updated:** `president_allies`, `president_enemies` ✅  
**No duplicate stats** ✅  

---

### 30. `president_corruption_probe` (Lines 2718–2788)

**Choices:** 3 ✅  
**onResolve meaningful:** Yes — cooperate, fight, or fire special counsel ✅  

**Issues:**

| # | Line(s) | Severity | Description |
|---|---------|----------|-------------|
| 60 | 2740, 2749 | **High** | Choice 1 cleared: `effects.Happiness = -5` + `modStatIfPossible("Happiness", 15)` = +10 net (confusing) |
| 61 | 2776, 2785 | **High** | Choice 3: `effects.Happiness = -10` + `modStatIfPossible("Happiness", -15)` = -25 (double) |

---

## SUMMARY TABLE

| Event ID | Status | # Issues | Worst Severity |
|----------|--------|----------|---------------|
| president_inauguration | ⚠️ | 4 | High |
| president_sign_law | ⚠️ | 1 | Medium |
| president_executive_order | ⚠️ | 2 | Medium |
| president_military_crisis | ⚠️ | 5 | High |
| president_end_war | ⚠️ | 3 | High |
| president_foreign_summit | ⚠️ | 1 | High |
| president_national_disaster | ⚠️ | 2 | High |
| president_pardon_request | ✅ OK | 0 | — |
| president_major_scandal | ✅ OK | 0 | — |
| president_impeachment_threat | ⚠️ | 5 | High |
| president_reelection | ⚠️ | 4 | High |
| president_state_of_union | ⚠️ | 1 | High |
| president_press_conference | ✅ OK | 0 | — |
| president_yearly_review | ⚠️ | 3 | Medium |
| president_terror_threat | ⚠️ | 3 | High |
| president_economic_crisis | ⚠️ | 2 | High |
| president_scotus_nomination | ⚠️ | 3 | High |
| president_assassination_attempt | ⚠️ | 2 | High |
| president_white_house_life | ⚠️ | 3 | High |
| president_nuclear_crisis | ⚠️ | 2 | High |
| president_approval_drift | ⚠️ | 1 | Medium |
| president_leave_office | ⚠️ | 3 | High |
| president_election_campaign | ⚠️ | 7 | High |
| president_war_casualties_report | ⚠️ | 1 | High |
| president_war_protest | ✅ OK | 0 | — |
| president_leadership_test | ✅ OK | 0 | — |
| president_cabinet_betrayal | ✅ OK | 0 | — |
| president_family_crisis | ⚠️ | 1 | Medium |
| president_g7_summit | ✅ OK | 0 | — |
| president_corruption_probe | ⚠️ | 2 | High |

**Total issues found: 61**
- High: 45 (all double stat application)
- Medium: 11
- Low: 5

**Events OK (no issues): 7 / 22** (+ 8 ancillary events including war/style/cabinet/etc.)

---

## ISSUES BY CATEGORY

### Double Stat Application (45 High issues)
The `effects` field on choices is processed by the event engine, AND `modStatIfPossible()` is called in `onResolve`. Both apply. **Fix:** Remove the `effects` stat entries and keep only the `onResolve` calls (which have more nuanced, outcome-dependent values), OR remove the `modStatIfPossible` calls and keep only `effects`.

**Recommendation:** Remove stat entries from `effects` and keep only the `onResolve` calls, since `onResolve` handles branching outcomes (e.g., different Happiness for success vs failure).

### Missing `grantPoliticalProgress()` (4 events)
- `president_executive_order` choice 1 (line 495)
- `president_military_crisis` all choices (lines 556–657)
- `president_end_war` choices 2 and 3 (lines 706–754)
- `president_scotus_nomination` all choices (lines 1674–1734)

### Only 2 Choices (4 events)
- `president_executive_order` (line 489)
- `president_reelection` (line 1242)
- `president_assassination_attempt` (line 1758)
- `president_yearly_review` (line 1457)

### Confusing Net Effects from Double Application (8 instances)
When `effects` applies a bonus and `onResolve` applies a penalty (or vice versa), the net result is confusing and likely unintended. For example, choice 1 of `president_terror_threat` gives `effects.Happiness = -5` then on the BEST outcome path gives `modStatIfPossible("Happiness", 20)`, resulting in +15 net — but the player sees a -5 happiness hit from `effects` first.

### Lazy Low-Approval Path (1 event)
- `president_yearly_review` choice 1 (line 1472): When approval < 40, only adds a feed message. No flag changes, no legacy impact, no stat effects. Should set `bad_president = true` and/or apply negative legacy.

### Flat Win Chance Ignoring Stats (1 event)
- `president_election_campaign` choice 3 populist path (line 2248): Fixed 45% win chance regardless of political reputation or influence. Should scale with stats like choices 1 and 2.

---

## WHAT'S WELL-DONE

Despite the systemic `effects`+`onResolve` double-application bug, the event content quality is high:

1. **Rich narrative variety** — 22 events covering inauguration through leaving office
2. **Dynamic text** — Most events use `function(state)` for context-aware descriptions
3. **Proper use of `modifyApproval()`** — No hardcoded approval manipulation
4. **Proper use of `modStatIfPossible()`** — No direct `state:ModifyStat()` calls
5. **Good counter tracking** — Laws, pardons, wars, allies, enemies all tracked
6. **Balanced impeachment gating** — Requires 2+ scandals AND <40% approval
7. **Balanced reelection formula** — Approval-scaled win chance with reasonable bounds
8. **`president_leave_office` handles all exit scenarios** correctly
9. **`president_reelection` properly resets `president_years_served`**
10. **Style-based events** (`president_leadership_test`) create meaningful variety based on inauguration choice
11. **No empty choices arrays** — All events have 2+ choices with text
12. **No `grantPoliticalProgress(state, 0)` calls** — All calls use meaningful amounts
13. **Good use of cooldown/maxOccurrences** — Prevents spamming of major events
