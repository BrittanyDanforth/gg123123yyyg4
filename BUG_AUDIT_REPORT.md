# LifeBackend.lua Critical Bug Audit Report

Audit Date: 2026-02-23
File: `/workspace/LifeBackend.lua` (40,250 lines)

---

## BUG #1 — TABLE MUTATION DURING `pairs()` ITERATION (Time Machine)
**Severity: CRITICAL — Undefined behavior / skipped entries / crash**
**Location: Lines 5148–5162**

```lua
for relId, rel in pairs(state.Relationships) do
    if type(rel) == "table" then
        if rel.role and (rel.role == "Son" or rel.role == "Daughter" or rel.role == "Child") then
            local childBirthAge = (rel.birthYear and state.Year) and (state.Year - rel.birthYear) or nil
            if childBirthAge and childBirthAge > targetAge then
                state.Relationships[relId] = nil  -- MODIFYING TABLE DURING ITERATION
            end
        end
        if rel.metAtAge and rel.metAtAge > targetAge then
            state.Relationships[relId] = nil  -- MODIFYING TABLE DURING ITERATION
        end
    end
end
```

**Why it crashes:** Setting keys to `nil` inside a `pairs()` loop is technically undefined behavior in Lua. In Luau (Roblox), setting *existing* keys to `nil` during `pairs()` is tolerated, but it can cause entries to be skipped or visited twice depending on the internal hash table state. This is in the Time Machine rewind path (`executeTimeMachineAction`), so using Time Machine can silently fail to prune relationships.

**Fix:** Collect IDs to remove into a separate table first, then remove after the loop (the pattern already used correctly at lines 6893–6937 in the same file).

---

## BUG #2 — TABLE MUTATION DURING `pairs()` ITERATION + NEW KEY INSERTION (advanceRelationships)
**Severity: CRITICAL — Crash / undefined behavior**
**Location: Lines 17061–17109**

```lua
for relId, rel in pairs(state.Relationships) do
    -- ... relationship processing ...
    if isInJail and rel.type == "romance" and rel.relationship < 20 then
        if RANDOM:NextNumber() < 0.4 then
            state.Relationships.ex_partners = state.Relationships.ex_partners or {} -- NEW KEY CREATION
            table.insert(state.Relationships.ex_partners, { ... })
            state.Relationships.partner = nil    -- SETTING KEY TO NIL
            state.Relationships[rel.id] = nil    -- SETTING KEY TO NIL
        end
    end
end
```

**Why it crashes:** This code both *removes* keys (`partner`, `rel.id`) and potentially *inserts a new key* (`ex_partners`) into `state.Relationships` during a `pairs()` iteration. Inserting new keys during `pairs()` is explicitly undefined behavior in all Lua variants and can cause crashes, infinite loops, or silently skip entries. Triggered when a partner leaves during jail.

---

## BUG #3 — TABLE MUTATION DURING `pairs()` ITERATION + NEW KEY INSERTION (applyRelationshipDecay)
**Severity: CRITICAL — Crash / undefined behavior**
**Location: Lines 19650–19729**

```lua
for relId, rel in pairs(state.Relationships) do
    -- ... decay processing ...
    if rel.relationship <= 10 and rel.type == "romantic" then
        if RANDOM:NextNumber() < 0.3 then
            state.Relationships.ex_partners = state.Relationships.ex_partners or {} -- NEW KEY CREATION
            table.insert(state.Relationships.ex_partners, { ... })
            state.Relationships.partner = nil    -- SETTING KEY TO NIL
            state.Relationships[rel.id] = nil    -- SETTING KEY TO NIL
        end
    end
end
```

**Why it crashes:** Identical pattern to Bug #2. This is in the yearly relationship decay function, triggered when a romantic relationship drops below 10%. Inserts the new `ex_partners` key into the table being iterated.

---

## BUG #4 — DEAD CODE: Variable Cleared Then Immediately Tested (applyCreditCardInterest)
**Severity: HIGH — Credit card debt silently disappears**
**Location: Lines 19875–19880**

```lua
if type(state.Flags.credit_card_debt) == "boolean" then
    state.Flags.credit_card_debt = nil              -- Line 19876: Set to nil
    if state.Flags.credit_card_debt == true then     -- Line 19877: ALWAYS FALSE (just set to nil!)
        state.Flags.has_credit_card_debt = true      -- Line 19878: NEVER EXECUTES
    end
    return
end
```

**Why it's broken:** Line 19876 sets `credit_card_debt` to `nil`. Line 19877 then checks if that same variable equals `true` — it never will, because it was *just* set to `nil`. The `has_credit_card_debt` flag is never set, meaning the game silently loses track that the player had credit card debt when the flag gets corrupted to boolean. Compare with the correct pattern at lines 19790–19792 which correctly sets `has_credit_card_debt = true` without the impossible re-check.

---

## BUG #5 — DEAD CODE: Variable Cleared Then Immediately Assigned (applyMortgagePayments)
**Severity: HIGH — Mortgage debt tracking lost, `has_mortgage` always nil'd**
**Location: Lines 20111–20113**

```lua
if type(state.Flags.mortgage_debt) == "boolean" then
    state.Flags.mortgage_debt = nil                  -- Line 20112: Set to nil
    state.Flags.has_mortgage = state.Flags.mortgage_debt  -- Line 20113: ALWAYS nil!
    return
end
```

**Why it's broken:** Line 20112 sets `mortgage_debt` to `nil`. Line 20113 then assigns `has_mortgage = state.Flags.mortgage_debt`, which is now `nil`. This means whenever a corrupted boolean mortgage_debt is encountered, the `has_mortgage` flag is cleared instead of being set to `true`. Compare with lines 19798–19800 which correctly set `has_mortgage = true` without referencing the cleared variable.

---

## BUG #6 — BOOLEAN-UNSAFE `or 0` ARITHMETIC (validateFameState)
**Severity: HIGH — Crash on corrupted fame data**
**Location: Line 3133**

```lua
elseif (fameState.subscribers or 0) > 0 or (fameState.followers or 0) > 0 then
```

**Why it crashes:** The code at lines 3149–3157 explicitly patches boolean subscribers/followers back to numbers, proving this corruption DOES happen in production. But line 3133 executes *before* that fix runs. If `fameState.subscribers` is `true` (boolean), then `(true or 0)` evaluates to `true`, and `true > 0` throws "attempt to compare boolean with number". The boolean fix at line 3150 never gets a chance to run.

---

## BUG #7 — BOOLEAN-UNSAFE `or 0` ARITHMETIC (mentor_sessions)
**Severity: MEDIUM — Potential crash in superhero mentor activity**
**Location: Line 11020**

```lua
local sessions = (state.Flags.mentor_sessions or 0) + 1
state.Flags.mentor_sessions = sessions
```

**Why it could crash:** If `mentor_sessions` were ever set to `true` (e.g., through an event `setFlags` directive), then `(true or 0)` = `true`, and `true + 1` crashes with "attempt to perform arithmetic on boolean". Currently `mentor_sessions` is only set via this arithmetic, but the generic `setFlags` system at lines 25522, 26808, 38237, 38850 copies flag values directly from event definitions. If any event definition ever adds `mentor_sessions = true` to its `setFlags`, this will crash. The correct pattern is `safeNumFlag(state, "mentor_sessions", 0) + 1` as used elsewhere.

---

## BUG #8 — BOOLEAN-UNSAFE `or 1` ARITHMETIC (team_size)
**Severity: MEDIUM — Potential crash in superhero team activity**
**Location: Line 11033**

```lua
state.Flags.team_size = (state.Flags.team_size or 1) + 1
```

**Why it could crash:** Same pattern as Bug #7. If `team_size` is `true`, then `(true or 1)` = `true`, and `true + 1` crashes. The validator at line 2053 resets non-number `team_size` to 0, but only runs on data load — not on every age-up tick. If a `setFlags` ever sets `team_size = true` within a session, this crashes before the validator next runs.

---

## BUG #9 — BOOLEAN-UNSAFE `or 0` ARITHMETIC (celebrity_progress — 3 locations)
**Severity: MEDIUM — Potential crash in celebrity career progression**
**Locations: Lines 18048, 18056, 25569, 25695**

```lua
-- Line 18048:
state.Flags.celebrity_progress = math.max(state.Flags.celebrity_progress or 0, stageInfo.progress)
-- Line 18056:
state.Flags.celebrity_progress = math.min(120, (state.Flags.celebrity_progress or 0) + fameGain)
-- Line 25569:
state.Flags.celebrity_progress = math.min(120, (state.Flags.celebrity_progress or 0) + 5)
-- Line 25695:
state.Flags.celebrity_progress = math.min(120, (state.Flags.celebrity_progress or 0) + 5)
```

**Why it could crash:** Same `(boolean or 0)` vulnerability. While `celebrity_progress` is currently always set to numeric values, the generic `setFlags` pipeline (lines 25522, 26808) would faithfully copy a `true` value from any event definition. All 4 lines would then crash on the next celebrity career tick with "attempt to perform arithmetic on boolean".

---

## BUG #10 — UNSAFE STRING CONCATENATION IN PRINT (power_progress)
**Severity: LOW — Crash in debug logging**
**Location: Line 27082**

```lua
print("[LifeBackend] ⚡ Power progress updated: " .. currentProgress .. " -> " .. newProgress .. " (Stage: " .. (state.Flags.superhero_stage or 0) .. ")")
```

**Why it could crash:** While `currentProgress` and `newProgress` are type-checked at lines 27042-27044, if `superhero_stage` is `true` (boolean), `(true or 0)` = `true`, and string concatenation `"..." .. true` would crash in standard Lua. In Luau, booleans can be concatenated, so this is only a problem in non-Roblox Lua. Severity is LOW because this is just a print statement. However, in standard Lua environments, this IS a crash.

---

## SUMMARY

| # | Bug | Severity | Category | Triggers When |
|---|-----|----------|----------|---------------|
| 1 | Table mutation during pairs() — Time Machine | CRITICAL | Table Iteration Corruption | Using Time Machine to rewind |
| 2 | Table mutation + new key during pairs() — Jail | CRITICAL | Table Iteration Corruption | Partner leaves during jail |
| 3 | Table mutation + new key during pairs() — Decay | CRITICAL | Table Iteration Corruption | Romantic relationship decays to <10% |
| 4 | Dead code: credit_card_debt flag lost | HIGH | Logic Error | Credit card debt flag becomes boolean |
| 5 | Dead code: has_mortgage always nil'd | HIGH | Logic Error | Mortgage debt flag becomes boolean |
| 6 | Boolean crash in fame validation | HIGH | Arithmetic on Boolean | FameState has boolean subscribers |
| 7 | Boolean-unsafe mentor_sessions arithmetic | MEDIUM | Arithmetic on Boolean | If setFlags ever sets to true |
| 8 | Boolean-unsafe team_size arithmetic | MEDIUM | Arithmetic on Boolean | If setFlags ever sets to true |
| 9 | Boolean-unsafe celebrity_progress (4 sites) | MEDIUM | Arithmetic on Boolean | If setFlags ever sets to true |
| 10 | Unsafe concatenation in debug print | LOW | Type Confusion | superhero_stage is boolean |

### Patterns NOT Found (Clean)
- **DataStore operations**: All properly pcall-wrapped
- **MarketplaceService calls**: Properly handled through GamepassSystem module
- **Division by zero**: All division operations have guards (e.g., `if oldYears > 0`, `siblingCount + 1`)
- **Nil state access**: Core state fields (`state.Flags`, `state.Stats`) are consistently nil-checked with `or {}` pattern
