# Nil-Crash Bug Audit: LifeBackend.lua

Comprehensive scan performed on 2026-02-27.

## HIGH RISK Findings

### 1. MafiaSystem called without nil check (9 locations)

Unlike `RoyaltyEvents`, `CelebrityEvents`, and `SuperheroPremiumEvents` (which are always
guarded with `if ModuleName and ...`), `MafiaSystem` method calls are made **without checking
if the module is non-nil**. If `MafiaSystem` fails to require/load, all of these lines crash.

| Line  | Code | Context |
|-------|------|---------|
| 16181 | `serialized.MobState = MafiaSystem:serialize(state)` | `serializeState` - runs on every state push |
| 23283 | `local mobEvents = MafiaSystem:onYearPass(state)` | `handleAgeUp` - runs every year for every player |
| 38389 | `local joinSuccess, joinMsg = MafiaSystem:joinFamily(state, "italian")` | `startStoryPath("mafia")` |
| 39859 | `local canJoin, reason = MafiaSystem:canJoinMob(state)` | `handleJoinMob` |
| 39873 | `local success, message = MafiaSystem:joinFamily(state, familyId)` | `handleJoinMob` |
| 39911 | `MafiaSystem:serialize(state)` in return table | `handleJoinMob` return value |
| 39920 | `local success, message, consequences = MafiaSystem:leaveFamily(state)` | `handleLeaveMob` |
| 40006 | `MafiaSystem:doOperationWithForcedResult(...)` | `handleMobOperation` |
| 40009 | `MafiaSystem:doOperation(...)` | `handleMobOperation` |

**Fix**: Wrap all calls with `if MafiaSystem then` or add a global fallback at the top.

### 2. state.Flags.nfl_draft_age / nba_draft_age can be boolean (2 locations)

These flags use the pattern `state.Flags.XXX and ((state.Age or 30) - (state.Flags.XXX or 22))`.
If the flag is set to `true` (boolean) instead of a number, the `or 22` fallback does NOT trigger
(because `true or 22` evaluates to `true`), causing arithmetic on a boolean value.

| Line  | Code |
|-------|------|
| 18584 | `local yearsPlayed = state.Flags.nfl_draft_age and ((state.Age or 30) - (state.Flags.nfl_draft_age or 22)) or 8` |
| 18594 | `local yearsPlayed = state.Flags.nba_draft_age and ((state.Age or 30) - (state.Flags.nba_draft_age or 21)) or 10` |

**Fix**: Use `type(state.Flags.nfl_draft_age) == "number"` check, like line 23208 does for `married_at_age`.

## MEDIUM RISK Findings

### 3. PrisonActivityEvents called without nil check (5 locations)

All inside the prison event generation block. If `PrisonActivityEvents` module fails to load,
all jailed players will crash on age-up.

| Line  | Function called |
|-------|----------------|
| 24174 | `PrisonActivityEvents.resetYearlyCount(state)` |
| 24181 | `PrisonActivityEvents.canShowMoreThisYear(state)` |
| 24204 | `PrisonActivityEvents.canShowCategory(state, category)` |
| 24208 | `PrisonActivityEvents.markCategoryShown(state, category)` |
| 24209 | `PrisonActivityEvents.incrementYearlyCount(state)` |

**Fix**: Wrap the prison event block with `if PrisonActivityEvents then`.

### 4. Operator precedence bug in MobState respect tracking (line 39028)

```lua
currentProgress = state.MobState and state.MobState.respect or currentProgress + progressGained
```

Due to Lua operator precedence, this evaluates as:
`(state.MobState and state.MobState.respect) or (currentProgress + progressGained)`

If `state.MobState.respect` is `0` (a falsy value in Lua), the `or` branch fires and
`currentProgress` becomes `currentProgress + progressGained` instead of `0`.

**Fix**: Use parentheses or a conditional:
```lua
currentProgress = (state.MobState and state.MobState.respect ~= nil) and state.MobState.respect or (currentProgress + progressGained)
```

### 5. Nil age propagation (line 34514)

```lua
age = options.age or state.Age,
```

If both `options.age` and `state.Age` are nil, this sets `age = nil` which can crash downstream.

**Fix**: `age = options.age or state.Age or 0`

## LOW RISK Findings

### 6. state.Age passed raw to print() (lines 4971, 16954)

Won't crash (Lua's `print` handles nil), but produces `nil` in logs.

## SAFE Patterns (no issues found)

- **state.Age in string.format**: All instances use `state.Age or 0` or `state.Age or -1`.
- **state.Flags.married_at_age arithmetic** (line 23208): Properly type-checked.
- **state.RoyalState accesses**: All properly guarded with `state.RoyalState and` or `state.RoyalState = state.RoyalState or {}`.
- **state.MobState accesses**: Almost all properly guarded with `state.MobState and state.MobState.inMob`.
- **RoyaltyEvents, CelebrityEvents, SuperheroPremiumEvents**: All guarded with `if Module and ...`.
- **PleaDealEvents**: All wrapped in `if PleaDealEvents then` and/or `pcall`.
