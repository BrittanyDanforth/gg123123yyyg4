--[[
	TimeMachine.lua
	
	Time travel system for BitLife-style game.
	Allows players to go back in time when they die.
	
	REQUIRES: Time Machine gamepass OR individual product purchases
]]

local TimeMachine = {}
TimeMachine.__index = TimeMachine

-- ════════════════════════════════════════════════════════════════════════════
-- TIME TRAVEL OPTIONS
-- ════════════════════════════════════════════════════════════════════════════

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #101: Real Developer Product IDs for Time Machine
-- These IDs match the ones configured in Roblox Developer Portal
-- ════════════════════════════════════════════════════════════════════════════

TimeMachine.ProductIds = {
	TIME_5_YEARS = 3477466389,   -- Go back in time 5 years!
	TIME_10_YEARS = 3477466522,  -- Go back in time 10 years!
	TIME_20_YEARS = 3477466619,  -- Go back in time 20 years!
	TIME_30_YEARS = 0,           -- Not provided yet
	TIME_BABY = 3477466778,      -- Go back to being a baby!
}

TimeMachine.Options = {
	{
		id = "5_years",
		years = 5,
		label = "Go Back 5 Years",
		emoji = "⏰",
		description = "Return to 5 years ago",
		productKey = "TIME_5_YEARS",
		productId = 3477466389,
	},
	{
		id = "10_years",
		years = 10,
		label = "Go Back 10 Years",
		emoji = "⏰",
		description = "Return to 10 years ago",
		productKey = "TIME_10_YEARS",
		productId = 3477466522,
	},
	{
		id = "20_years",
		years = 20,
		label = "Go Back 20 Years",
		emoji = "⏰",
		description = "Return to 20 years ago",
		productKey = "TIME_20_YEARS",
		productId = 3477466619,
	},
	{
		id = "30_years",
		years = 30,
		label = "Go Back 30 Years",
		emoji = "⏰",
		description = "Return to 30 years ago",
		productKey = "TIME_30_YEARS",
		productId = 0,  -- Not available yet
	},
	{
		id = "baby",
		years = -1, -- Special: restart from birth
		label = "Restart as Baby",
		emoji = "👶",
		description = "Start over from age 0 (keep character)",
		productKey = "TIME_BABY",
		productId = 3477466778,
	},
}

-- Helper function to get product ID by years
function TimeMachine.getProductIdForYears(years)
	for _, opt in ipairs(TimeMachine.Options) do
		if opt.years == years then
			return opt.productId
		end
	end
	return 0
end

-- Helper function to get option by product ID
function TimeMachine.getOptionByProductId(productId)
	for _, opt in ipairs(TimeMachine.Options) do
		if opt.productId == productId then
			return opt
		end
	end
	return nil
end

-- ════════════════════════════════════════════════════════════════════════════
-- SNAPSHOT SYSTEM (for time travel) - DataStore persisted
-- ════════════════════════════════════════════════════════════════════════════

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local SnapshotStore = nil
pcall(function()
	SnapshotStore = DataStoreService:GetDataStore("TimeMachineSnapshots_v1")
end)

-- In-memory cache (fast reads, persisted on save)
local StateSnapshots = {}

local function getStoreKey(playerId)
	return "snapshots_" .. tostring(playerId)
end

-- Load snapshots from DataStore when player joins
function TimeMachine.loadSnapshots(player)
	if not SnapshotStore then return end
	local playerId = player.UserId
	local success, data = pcall(function()
		return SnapshotStore:GetAsync(getStoreKey(playerId))
	end)
	if success and data and type(data) == "table" then
		for _, snapshot in ipairs(data) do
			local key = playerId .. "_" .. (snapshot.age or 0)
			StateSnapshots[key] = snapshot
		end
	end
end

-- Persist snapshots to DataStore
local function persistSnapshots(playerId)
	if not SnapshotStore then return end
	local playerData = {}
	for key, snapshot in pairs(StateSnapshots) do
		if key:match("^" .. tostring(playerId) .. "_") then
			table.insert(playerData, snapshot)
		end
	end
	table.sort(playerData, function(a, b) return (a.age or 0) > (b.age or 0) end)
	-- Keep max 10 snapshots per player
	while #playerData > 10 do
		table.remove(playerData)
	end
	pcall(function()
		SnapshotStore:SetAsync(getStoreKey(playerId), playerData)
	end)
end

function TimeMachine.saveSnapshot(player, lifeState, serializedState)
	local playerId = player.UserId
	local age = lifeState and lifeState.Age or 0
	
	if age % 5 == 0 or age == 0 or age == 18 then
		local key = playerId .. "_" .. age
		StateSnapshots[key] = {
			age = age,
			year = lifeState.Year,
			timestamp = os.time(),
			state = serializedState,
		}
		
		-- Prune old snapshots in memory
		local playerSnapshots = {}
		for k, v in pairs(StateSnapshots) do
			if k:match("^" .. tostring(playerId) .. "_") then
				table.insert(playerSnapshots, { key = k, age = v.age or 0 })
			end
		end
		table.sort(playerSnapshots, function(a, b) return a.age > b.age end)
		for i = 11, #playerSnapshots do
			StateSnapshots[playerSnapshots[i].key] = nil
		end
		
		-- Persist to DataStore asynchronously
		task.defer(function()
			persistSnapshots(playerId)
		end)
	end
end

function TimeMachine.getSnapshot(player, targetAge)
	local playerId = player.UserId
	
	local bestSnapshot = nil
	local bestAge = -1
	
	for key, snapshot in pairs(StateSnapshots) do
		if key:match("^" .. tostring(playerId) .. "_") then
			if (snapshot.age or 0) <= targetAge and (snapshot.age or 0) > bestAge then
				bestSnapshot = snapshot
				bestAge = snapshot.age or 0
			end
		end
	end
	
	return bestSnapshot
end

-- Clean up memory when player leaves
function TimeMachine.onPlayerLeaving(player)
	local playerId = player.UserId
	persistSnapshots(playerId)
	-- Clear memory cache
	local toRemove = {}
	for key in pairs(StateSnapshots) do
		if key:match("^" .. tostring(playerId) .. "_") then
			table.insert(toRemove, key)
		end
	end
	for _, key in ipairs(toRemove) do
		StateSnapshots[key] = nil
	end
end

function TimeMachine.getAvailableSnapshots(player)
	local playerId = player.UserId
	local snapshots = {}
	
	for key, snapshot in pairs(StateSnapshots) do
		if key:match("^" .. playerId .. "_") then
			table.insert(snapshots, {
				age = snapshot.age,
				year = snapshot.year,
			})
		end
	end
	
	-- Sort by age ascending
	table.sort(snapshots, function(a, b) return a.age < b.age end)
	
	return snapshots
end

-- ════════════════════════════════════════════════════════════════════════════
-- TIME TRAVEL EXECUTION
-- ════════════════════════════════════════════════════════════════════════════

function TimeMachine.canTimeTravel(player, lifeState, yearsBack)
	-- Can't time travel if not dead (this would be called from death screen)
	-- But we'll allow it for testing
	
	local currentAge = lifeState.Age
	local targetAge = yearsBack == -1 and 0 or (currentAge - yearsBack)
	
	if targetAge < 0 then
		return false, "Can't go back that far!"
	end
	
	return true, targetAge
end

function TimeMachine.getTimeTravelOptions(lifeState)
	local currentAge = lifeState.Age
	local options = {}
	
	for _, opt in ipairs(TimeMachine.Options) do
		local targetAge = opt.years == -1 and 0 or (currentAge - opt.years)
		-- M-041: Mark 30-year option unavailable when productId is 0 (not configured)
		local available = targetAge >= 0 and (opt.productId == nil or opt.productId ~= 0)
		
		table.insert(options, {
			id = opt.id,
			years = opt.years,
			label = opt.label,
			emoji = opt.emoji,
			description = opt.description,
			productKey = opt.productKey,
			targetAge = math.max(0, targetAge),
			available = available,
		})
	end
	
	return options
end

function TimeMachine.executeTimeTravel(player, lifeState, yearsBack)
	local currentAge = lifeState.Age
	local targetAge = yearsBack == -1 and 0 or (currentAge - yearsBack)
	
	if targetAge < 0 then
		targetAge = 0
	end
	
	-- Try to find a snapshot
	local snapshot = TimeMachine.getSnapshot(player, targetAge)
	
	if snapshot then
		-- Restore from snapshot
		return true, {
			type = "snapshot",
			age = snapshot.age,
			year = snapshot.year,
			state = snapshot.state,
			message = string.format("⏰ Time traveled back to age %d!", snapshot.age),
		}
	else
		-- No snapshot - do a partial reset
		-- Keep identity, reset stats to reasonable values for target age
		return true, {
			type = "partial",
			age = targetAge,
			year = lifeState.Year - (currentAge - targetAge),
			message = string.format("⏰ Time traveled back to age %d!", targetAge),
			resetStats = TimeMachine.getDefaultStatsForAge(targetAge),
		}
	end
end

function TimeMachine.getDefaultStatsForAge(age)
	local baseStats = {
		Happiness = 75,
		Health = 100,
		Smarts = 50,
		Looks = 50,
	}
	
	-- Adjust based on age
	if age < 5 then
		baseStats.Happiness = 90
		baseStats.Health = 100
	elseif age < 13 then
		baseStats.Happiness = 80
		baseStats.Health = 95
	elseif age < 18 then
		baseStats.Happiness = 70
		baseStats.Health = 95
	elseif age < 30 then
		baseStats.Health = 90
	elseif age < 50 then
		baseStats.Health = 80
	elseif age < 70 then
		baseStats.Health = 65
	else
		baseStats.Health = 50
	end
	
	return baseStats
end

-- ════════════════════════════════════════════════════════════════════════════
-- DEATH SCREEN DATA
-- ════════════════════════════════════════════════════════════════════════════

function TimeMachine.getDeathScreenData(player, lifeState, hasGamepass)
	local options = TimeMachine.getTimeTravelOptions(lifeState)
	
	return {
		currentAge = lifeState.Age,
		currentYear = lifeState.Year,
		hasGamepass = hasGamepass,
		options = options,
		availableSnapshots = TimeMachine.getAvailableSnapshots(player),
	}
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #477-479: ENHANCED STATE RESTORATION
-- Properly restore state after time travel with all systems intact
-- ════════════════════════════════════════════════════════════════════════════

-- Flags that should be cleared when time traveling back
TimeMachine.TemporaryFlags = {
	"dead", "died", "death_cause",
	"in_hospital", "hospitalized",
	"pending_trial", "on_trial",
	"just_promoted", "just_fired",
	"grieving",
}

-- Flags that should persist even after time travel (achievements, career identity, etc.)
-- CRITICAL FIX: Expanded list to preserve career knowledge!
TimeMachine.PersistentFlags = {
	"time_traveled", "uses_time_machine",
	-- Identity flags
	"male", "female",
	-- Gamepass flags (CRITICAL - must always persist!)
	"royalty_gamepass", "mafia_gamepass", "celebrity_gamepass", "god_mode_gamepass", 
	"time_machine_gamepass", "bitizen",
	-- Career identity flags
	"plays_basketball", "plays_football", "varsity_athlete", "pro_athlete",
	"is_royalty", "born_royal", "in_mob", "made_man",
	"is_doctor", "is_lawyer", "is_military", "is_police",
	-- Achievement flags (permanent)
	"championship_winner", "hall_of_famer", "oscar_winner", "grammy_winner",
	"nba_champion", "nfl_champion", "super_bowl_champion",
}

function TimeMachine.prepareStateForTimeTravel(state, targetAge)
	-- Clear death-related flags
	state.Flags = state.Flags or {}
	
	for _, flag in ipairs(TimeMachine.TemporaryFlags) do
		state.Flags[flag] = nil
	end
	
	-- Mark that time travel occurred
	state.Flags.time_traveled = true
	state.Flags.uses_time_machine = true
	state.Flags.times_time_traveled = (state.Flags.times_time_traveled or 0) + 1
	state.Flags.last_time_travel_from = state.Age
	
	return state
end

function TimeMachine.restoreFromSnapshot(snapshot, currentState)
	local restored = snapshot.state
	
	if type(restored) == "string" then
		-- If snapshot is serialized, we need to deserialize
		-- (Actual deserialization would depend on format used)
		return nil, "Snapshot needs deserialization"
	end
	
	-- Preserve persistent data from current state
	if currentState then
		-- Keep identity
		restored.FirstName = currentState.FirstName or restored.FirstName
		restored.LastName = currentState.LastName or restored.LastName
		restored.Gender = currentState.Gender or restored.Gender
		restored.Country = currentState.Country or restored.Country
		
		-- Keep player info
		restored.PlayerId = currentState.PlayerId
		
		-- Merge persistent flags
		restored.Flags = restored.Flags or {}
		if currentState.Flags then
			for _, flag in ipairs(TimeMachine.PersistentFlags) do
				if currentState.Flags[flag] then
					restored.Flags[flag] = currentState.Flags[flag]
				end
			end
			
			-- Keep time travel tracking
			restored.Flags.time_traveled = true
			restored.Flags.times_time_traveled = (currentState.Flags.times_time_traveled or 0) + 1
		end
	end
	
	return restored, nil
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #480-482: PARTIAL RESET WITH PREMIUM FEATURE HANDLING
-- Handle MobState, RoyalState, FameState during time travel
-- ════════════════════════════════════════════════════════════════════════════

function TimeMachine.buildPartialResetState(currentState, targetAge)
	local newState = {}
	
	-- Keep identity
	newState.FirstName = currentState.FirstName
	newState.LastName = currentState.LastName
	newState.Gender = currentState.Gender
	newState.Country = currentState.Country
	newState.PlayerId = currentState.PlayerId
	
	-- Set new age/year
	newState.Age = targetAge
	local yearsBack = currentState.Age - targetAge
	newState.Year = (currentState.Year or 2026) - yearsBack
	
	-- Reset stats to appropriate values
	local baseStats = TimeMachine.getDefaultStatsForAge(targetAge)
	newState.Happiness = baseStats.Happiness
	newState.Health = baseStats.Health
	newState.Smarts = math.max(baseStats.Smarts, math.floor((currentState.Smarts or 50) * 0.8))
	newState.Looks = currentState.Looks or baseStats.Looks
	
	-- Reset money based on age
	if targetAge < 18 then
		newState.Money = math.floor(math.random(0, 500))
	elseif targetAge < 30 then
		newState.Money = math.floor(math.random(500, 5000))
	else
		-- Keep some proportion of current money
		local ageRatio = (currentState.Age or 1) > 0 and (targetAge / currentState.Age) or 0
		newState.Money = math.floor((currentState.Money or 0) * ageRatio * 0.5)
	end
	
	-- Handle education
	if targetAge < 18 then
		newState.Education = "none"
	elseif targetAge >= 18 and targetAge < 22 then
		newState.Education = "high_school"
	else
		-- Keep current education
		newState.Education = currentState.Education
	end
	
	-- Clear job if going back to before working age
	if targetAge < 16 then
		newState.CurrentJob = nil
	elseif targetAge < 18 then
		-- Clear full-time job, could have part-time
		if currentState.CurrentJob and currentState.CurrentJob.fullTime then
			newState.CurrentJob = nil
		end
	end
	
	-- Handle premium features
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Properly recalculate mob years using joinedAt, not subtraction!
	-- BUG: Old code subtracted yearsBack from yearsInMob, but after multiple time machine
	-- uses yearsInMob accumulated across lifetimes (showing "126 years in the mafia").
	-- FIX: Use joinedAt to calculate correct yearsInMob for the target age.
	-- Also include ALL MobState fields (old code was missing earnings, kills, loyalty, etc.)
	-- ═══════════════════════════════════════════════════════════════════════════════
	if targetAge < 18 then
		newState.MobState = nil
	elseif currentState.MobState then
		local joinedAt = currentState.MobState.joinedAt or 18
		if targetAge < joinedAt then
			-- Going back to before joining the mob: clear entirely
			newState.MobState = nil
		else
			-- Recalculate years based on joinedAt (correct, not accumulated)
			local correctYears = math.max(0, targetAge - joinedAt)
			local oldYears = math.max(1, currentState.MobState.yearsInMob or 1)
			local ratio = (oldYears > 0 and correctYears < oldYears) and (correctYears / oldYears) or 1
			newState.MobState = {
				inMob = currentState.MobState.inMob,
				familyId = currentState.MobState.familyId,
				familyName = currentState.MobState.familyName,
				familyEmoji = currentState.MobState.familyEmoji,
				rankIndex = correctYears < 5 and 1 or math.min(currentState.MobState.rankIndex or 1, 2),
				rankLevel = correctYears < 5 and 1 or math.min(currentState.MobState.rankLevel or 1, 2),
				rankName = correctYears < 5 and "Associate" or (currentState.MobState.rankName or "Associate"),
				rankEmoji = correctYears < 5 and "👤" or (currentState.MobState.rankEmoji or "👤"),
				respect = math.floor((currentState.MobState.respect or 0) * ratio),
				loyalty = currentState.MobState.loyalty or 100,
				heat = 0,
				kills = math.floor((currentState.MobState.kills or 0) * ratio),
				earnings = math.floor((currentState.MobState.earnings or 0) * ratio),
				yearsInMob = correctYears,
				joinedAt = joinedAt,
				operationsCompleted = math.floor((currentState.MobState.operationsCompleted or 0) * ratio),
				operationsFailed = math.floor((currentState.MobState.operationsFailed or 0) * ratio),
			}
		end
	end
	
	-- Royal state - keep if born royal, but reset some progress
	if currentState.RoyalState and currentState.RoyalState.bornRoyal then
		newState.RoyalState = {
			isRoyal = true,
			bornRoyal = true,
			countryId = currentState.RoyalState.countryId,
			title = targetAge < 18 and "prince" or currentState.RoyalState.title,
			lineOfSuccession = currentState.RoyalState.lineOfSuccession,
			popularity = 50, -- Reset popularity
			isMonarch = false, -- Can't be monarch in the past
		}
	end
	
	-- Fame state - scale back based on time traveled
	if currentState.FameState and targetAge >= 18 then
		local fameReduction = yearsBack * 5
		newState.FameState = {
			careerPath = currentState.FameState.careerPath,
			fame = math.max(0, (currentState.FameState.fame or 0) - fameReduction),
			followers = math.floor((currentState.FameState.followers or 0) * 0.5),
			yearsInCareer = math.max(0, (currentState.FameState.yearsInCareer or 0) - yearsBack),
		}
	elseif targetAge < 18 then
		newState.FameState = nil
	end
	
	-- Clear relationships that haven't happened yet
	if currentState.Relationships then
		newState.Relationships = {}
		for key, rel in pairs(currentState.Relationships) do
			if type(rel) == "table" then
				-- Keep family relationships
				if rel.role == "Parent" or rel.role == "Sibling" then
					newState.Relationships[key] = rel
				end
				-- Keep partner only if met before target age
				-- (simplified: keep if target age is adult)
				if targetAge >= 18 and rel.role == "Partner" then
					newState.Relationships[key] = rel
				end
			end
		end
	end
	
	-- Clear assets purchased after target age
	-- (simplified: scale down assets)
	-- CRITICAL FIX: Use correct capitalization (Properties/Vehicles not properties/vehicles)
	if currentState.Assets then
		newState.Assets = {
			Properties = {},
			Vehicles = {},
			Items = {},
			Investments = {},
			Crypto = {},
			Businesses = {},
		}
		-- Keep some properties if adult
		-- CRITICAL FIX: Check both capitalizations for backwards compatibility
		local props = currentState.Assets.Properties or currentState.Assets.properties or {}
		if targetAge >= 25 and #props > 0 then
			for i, prop in ipairs(props) do
				if i <= 1 then -- Keep first property
					table.insert(newState.Assets.Properties, prop)
				end
			end
		end
		-- CRITICAL FIX: Also preserve some vehicles if adult
		local vehicles = currentState.Assets.Vehicles or currentState.Assets.vehicles or {}
		if targetAge >= 18 and #vehicles > 0 then
			for i, vehicle in ipairs(vehicles) do
				if i <= 1 then -- Keep first vehicle
					table.insert(newState.Assets.Vehicles, vehicle)
				end
			end
		end
	end
	
	-- Initialize flags
	newState.Flags = {
		time_traveled = true,
		uses_time_machine = true,
		times_time_traveled = (currentState.Flags and currentState.Flags.times_time_traveled or 0) + 1,
	}
	
	-- CRITICAL FIX: Preserve important flags when time traveling!
	-- BUG: "ensure when I die and revive or go back in time stuff works the same"
	-- Career, identity, and achievement flags were being WIPED on time travel!
	if currentState.Flags then
		-- Gender flags
		if currentState.Flags.male then newState.Flags.male = true end
		if currentState.Flags.female then newState.Flags.female = true end
		
		-- CAREER FLAGS - Must preserve to maintain career knowledge!
		local careerFlagsToPreserve = {
			-- Sports career flags
			"plays_basketball", "plays_football", "varsity_athlete", "varsity_basketball", "varsity_football",
			"college_basketball", "college_football", "basketball_prodigy", "football_star",
			"nba_player", "nba_drafted", "nba_retired", "nfl_player", "nfl_drafted", "nfl_retired",
			"pro_athlete", "signed_athlete", "star_athlete", "sports_legend", "hall_of_famer",
			-- Military flags
			"military_service", "army_veteran", "navy_veteran", "air_force_veteran", "military_retired",
			"special_forces", "combat_veteran", "war_veteran", "wounded_in_action",
			-- Royalty flags (identity)
			"is_royalty", "born_royal", "royal_birth", "royal_family", "in_line_of_succession",
			-- Mafia flags
			"in_mob", "made_man", "mob_associate", "crime_boss",
			-- Celebrity/Fame flags
			"famous", "celebrity", "fame_career", "influencer", "content_creator", "streamer",
			-- Education flags
			"high_school_graduate", "college_graduate", "phd", "medical_degree", "law_degree",
			-- Other important career identifiers
			"is_doctor", "is_lawyer", "is_teacher", "is_police", "is_military", "is_criminal",
			"entrepreneur", "business_owner", "retired",
			-- Achievement flags (should never be lost)
			"championship_winner", "nba_champion", "nfl_champion", "super_bowl_champion",
			"oscar_winner", "grammy_winner", "nobel_prize",
		}
		
		for _, flagName in ipairs(careerFlagsToPreserve) do
			if currentState.Flags[flagName] then
				newState.Flags[flagName] = currentState.Flags[flagName]
			end
		end
		
		-- Preserve gamepass ownership flags
		if currentState.Flags.royalty_gamepass then newState.Flags.royalty_gamepass = true end
		if currentState.Flags.mafia_gamepass then newState.Flags.mafia_gamepass = true end
		if currentState.Flags.celebrity_gamepass then newState.Flags.celebrity_gamepass = true end
		if currentState.Flags.god_mode_gamepass then newState.Flags.god_mode_gamepass = true end
		if currentState.Flags.time_machine_gamepass then newState.Flags.time_machine_gamepass = true end
		if currentState.Flags.bitizen then newState.Flags.bitizen = true end
	end
	
	-- Preserve job only if target age is close to current age (within 5 years)
	-- Prevents exploit of keeping CEO job when going back to age 18
	if targetAge >= 18 and currentState.CurrentJob then
		local ageDiff = (currentState.Age or 0) - targetAge
		if ageDiff <= 5 then
			newState.CurrentJob = currentState.CurrentJob
		else
			newState.CurrentJob = nil
			newState.Flags = newState.Flags or {}
			newState.Flags.employed = nil
			newState.Flags.has_job = nil
		end
	end
	
	return newState
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #483: VALIDATE TIME TRAVEL PRODUCT OWNERSHIP
-- ════════════════════════════════════════════════════════════════════════════

function TimeMachine.validatePurchase(player, productId)
	local option = TimeMachine.getOptionByProductId(productId)
	if not option then
		return false, "Invalid product"
	end
	
	if option.productId == 0 then
		return false, "Product not available"
	end
	
	return true, option
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #484: CLEAR SNAPSHOTS ON NEW LIFE
-- ════════════════════════════════════════════════════════════════════════════

function TimeMachine.clearSnapshots(player)
	local playerId = player.UserId
	local keysToRemove = {}
	
	for key, _ in pairs(StateSnapshots) do
		if key:match("^" .. playerId .. "_") then
			table.insert(keysToRemove, key)
		end
	end
	
	for _, key in ipairs(keysToRemove) do
		StateSnapshots[key] = nil
	end
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #485: ENHANCED SNAPSHOT WITH PREMIUM FEATURES
-- ════════════════════════════════════════════════════════════════════════════

function TimeMachine.saveEnhancedSnapshot(player, lifeState)
	local playerId = player.UserId
	local age = lifeState.Age
	
	-- Save at key milestones
	local shouldSave = (age % 5 == 0) or (age == 0) or (age == 18) or (age == 21) or (age == 30) or (age == 50) or (age == 65)
	
	if shouldSave then
		local key = playerId .. "_" .. age
		
		-- Create comprehensive snapshot
		local snapshot = {
			age = age,
			year = lifeState.Year,
			timestamp = os.time(),
			-- Core state
			state = {
				FirstName = lifeState.FirstName,
				LastName = lifeState.LastName,
				Gender = lifeState.Gender,
				Country = lifeState.Country,
				Age = lifeState.Age,
				Year = lifeState.Year,
				Money = lifeState.Money,
				Education = lifeState.Education,
				Happiness = lifeState.Happiness,
				Health = lifeState.Health,
				Smarts = lifeState.Smarts,
				Looks = lifeState.Looks,
				CurrentJob = lifeState.CurrentJob,
				Flags = lifeState.Flags and table.clone(lifeState.Flags) or {},
				Relationships = lifeState.Relationships,
				Assets = lifeState.Assets,
				-- Premium feature states
				MobState = lifeState.MobState,
				RoyalState = lifeState.RoyalState,
				FameState = lifeState.FameState,
			},
		}
		
		StateSnapshots[key] = snapshot
		
		-- Cleanup old snapshots (keep last 15)
		local playerSnapshots = {}
		for k, v in pairs(StateSnapshots) do
			if k:match("^" .. playerId .. "_") then
				table.insert(playerSnapshots, { key = k, age = v.age })
			end
		end
		
		table.sort(playerSnapshots, function(a, b) return a.age > b.age end)
		
		for i = 16, #playerSnapshots do
			StateSnapshots[playerSnapshots[i].key] = nil
		end
		
		return true
	end
	
	return false
end

return TimeMachine
