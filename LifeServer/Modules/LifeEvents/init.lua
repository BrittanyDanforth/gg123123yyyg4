--[[
	╔══════════════════════════════════════════════════════════════════════════════╗
	║                         LIFE EVENTS ENGINE v2.0                              ║
	║                     AAA-Quality Event Management System                       ║
	╠══════════════════════════════════════════════════════════════════════════════╣
	║  This is the ENGINE - it loads events from external module files.            ║
	║                                                                              ║
	║  FEATURES:                                                                   ║
	║  • Modular event loading from separate category files                        ║
	║  • Comprehensive contextual requirements (job, partner, flags, stats, etc.)  ║
	║  • Weighted random selection with variety tracking                           ║
	║  • Event history & cooldown management                                       ║
	║  • Dynamic relationship creation                                             ║
	║  • Life stage awareness                                                      ║
	║                                                                              ║
	║  USAGE:                                                                      ║
	║    local LifeEvents = require(path.to.LifeEvents)                           ║
	║    local events = LifeEvents.buildYearQueue(playerState, { maxEvents = 1 }) ║
	║    LifeEvents.EventEngine.completeEvent(eventDef, choiceIndex, state)       ║
	╚══════════════════════════════════════════════════════════════════════════════╝
]]

local LifeEvents = {}

-- ════════════════════════════════════════════════════════════════════════════════════
-- CORE SYSTEMS
-- ════════════════════════════════════════════════════════════════════════════════════

local RANDOM = Random.new()
local AllEvents = {}
local EventsByCategory = {}
local LoadedModules = {}

local MafiaSystem = nil
pcall(function()
	local mafiaModule = script.Parent and script.Parent:FindFirstChild("MafiaSystem")
	if mafiaModule and mafiaModule:IsA("ModuleScript") then
		MafiaSystem = require(mafiaModule)
	end
end)

-- ════════════════════════════════════════════════════════════════════════════════════
-- DEBUG SYSTEM - Toggle for detailed event selection logging
-- Set DEBUG_EVENTS = true to see why events were rejected during selection
-- ════════════════════════════════════════════════════════════════════════════════════

local DEBUG_EVENTS = false -- Set to true to enable detailed event logging

-- Debug log function (only prints if DEBUG_EVENTS is enabled)
local function debugLog(...)
	if DEBUG_EVENTS then
		print("[LifeEvents DEBUG]", ...)
	end
end

-- Track rejection reasons for debugging
local rejectionReasons = {}

local function trackRejection(eventId, reason)
	if DEBUG_EVENTS then
		rejectionReasons[eventId] = rejectionReasons[eventId] or {}
		table.insert(rejectionReasons[eventId], reason)
		debugLog("REJECTED:", eventId, "-", reason)
	end
end

-- Get rejection reasons for an event (for debugging)
local function getRejectionReasons(eventId)
	return rejectionReasons[eventId]
end

-- Clear rejection tracking (call at start of selection)
local function clearRejectionTracking()
	rejectionReasons = {}
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- Canonical royalty check — covers ALL flag variants so callers stay consistent
-- ════════════════════════════════════════════════════════════════════════════════════
local function isRoyal(state)
	local flags = state.Flags or {}
	return flags.is_royalty or flags.royal_birth or flags.born_royal
		or flags.married_to_royalty or flags.royal_by_marriage
		or flags.royalty_gamepass or flags.is_royal
		or (state.RoyalState and state.RoyalState.isRoyal)
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #DYNAMIC-1: Safe Dynamic Field Access Helpers
-- Many event fields (title, text, category, choices) can be FUNCTIONS that return
-- dynamic content based on state. These helpers safely resolve them.
-- ════════════════════════════════════════════════════════════════════════════════════

-- Safely get a string field that might be a function
-- Returns: string (resolved value or empty string on failure)
-- CRITICAL FIX #SILENT-1: Now logs pcall errors instead of silently returning ""
local function safeGetString(value, state)
	if type(value) == "string" then
		return value
	elseif type(value) == "function" then
		local success, result = pcall(value, state)
		if success and type(result) == "string" then
			return result
		elseif not success then
			-- CRITICAL FIX: Log the error instead of silently failing!
			warn("[LifeEvents] safeGetString pcall error:", tostring(result))
		end
	end
	return ""
end

-- Safely get a table field that might be a function (for choices, tags, etc.)
-- Returns: table (resolved value or empty table on failure)
-- CRITICAL FIX #SILENT-2: Now logs pcall errors instead of silently returning {}
local function safeGetTable(value, state)
	if type(value) == "table" then
		return value
	elseif type(value) == "function" then
		local success, result = pcall(value, state)
		if success and type(result) == "table" then
			return result
		elseif not success then
			-- CRITICAL FIX: Log the error instead of silently failing!
			warn("[LifeEvents] safeGetTable pcall error:", tostring(result))
		end
	end
	return {}
end

-- Safely get string and lowercase it (for comparisons)
-- Returns: lowercase string
local function safeGetLower(value, state)
	return safeGetString(value, state):lower()
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #LICENSE-1: CENTRALIZED LICENSE CHECK HELPER
-- Multiple flag names exist for driver's license:
--   has_license, drivers_license, driver_license, has_drivers_license
-- This helper checks ALL of them to prevent "has license but can't buy car" bugs
-- ════════════════════════════════════════════════════════════════════════════════════

local function hasDriversLicense(state)
	if not state or not state.Flags then return false end
	local f = state.Flags
	return f.has_license == true or f.drivers_license == true or 
	       f.driver_license == true or f.has_drivers_license == true
end

-- Export for use in other modules
LifeEvents.hasDriversLicense = hasDriversLicense

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #PROGRESS-SYNC-1: PROGRESS SYNCHRONIZATION HELPERS
-- Ensures all progress tracking flags stay in sync
-- ════════════════════════════════════════════════════════════════════════════════════

local function syncCrimeProgress(state, amount)
	if not state or not amount then return end
	state.Flags = state.Flags or {}
	-- Sync both criminal reputation and progress flags
	state.Flags.crime_reputation = (type(state.Flags.crime_reputation) == "number" and state.Flags.crime_reputation or 0) + amount
	state.Flags.criminal_progress = (type(state.Flags.criminal_progress) == "number" and state.Flags.criminal_progress or 0) + amount
end

local function syncMafiaProgress(state, amount)
	if not state or not amount then return end
	state.Flags = state.Flags or {}
	state.MobState = state.MobState or {}
	-- Sync all three mafia progress sources
	state.Flags.mafia_progress = (type(state.Flags.mafia_progress) == "number" and state.Flags.mafia_progress or 0) + amount
	state.Flags.mob_respect = (type(state.Flags.mob_respect) == "number" and state.Flags.mob_respect or 0) + amount
	state.MobState.respect = (state.MobState.respect or 0) + amount
end

local function syncRoyalProgress(state, amount)
	if not state or not amount then return end
	state.Flags = state.Flags or {}
	state.RoyalState = state.RoyalState or {}
	-- Sync both royal progress sources
	state.Flags.royal_favor = (type(state.Flags.royal_favor) == "number" and state.Flags.royal_favor or 0) + amount
	state.Flags.royal_progress = state.Flags.royal_favor
	state.RoyalState.favor = state.Flags.royal_favor
end

-- Export for use in other modules
LifeEvents.syncCrimeProgress = syncCrimeProgress
LifeEvents.syncMafiaProgress = syncMafiaProgress
LifeEvents.syncRoyalProgress = syncRoyalProgress

-- ════════════════════════════════════════════════════════════════════════════════════
-- LIFE STAGES CONFIGURATION
-- ════════════════════════════════════════════════════════════════════════════════════

local LifeStages = {
	-- CRITICAL FIX #715-722: DRASTICALLY reduced quietChance for MUCH MORE events per year!
	-- Old values caused too many "quiet years" where nothing happened - BORING!
	-- Players should get EVENTS almost every year for engaging gameplay
	{ id = "baby",        minAge = 0,  maxAge = 2,   quietChance = 0.02 },
	{ id = "toddler",     minAge = 3,  maxAge = 4,   quietChance = 0.02 },
	{ id = "child",       minAge = 5,  maxAge = 12,  quietChance = 0.03 },
	{ id = "teen",        minAge = 13, maxAge = 17,  quietChance = 0.02 },
	{ id = "young_adult", minAge = 18, maxAge = 29,  quietChance = 0.03 },
	{ id = "adult",       minAge = 30, maxAge = 49,  quietChance = 0.05 },
	{ id = "middle_age",  minAge = 50, maxAge = 64,  quietChance = 0.06 },
	{ id = "senior",      minAge = 65, maxAge = 999, quietChance = 0.08 },
}

-- Category mappings per life stage
-- CRITICAL FIX: Added career_racing and career_hacker to appropriate stages
-- Racing discovery can happen as young as age 10, hacker discovery at age 12
-- CRITICAL FIX: Added "teen" to young_adult to catch late-teen events like graduation
-- CRITICAL FIX: Added career_street, career_police, and assets categories which were MISSING!
-- These categories MUST be included or their events NEVER trigger!
-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #26: Added career categories for all job-specific events
-- This ensures tech, medical, finance, office, creative events can trigger
-- ════════════════════════════════════════════════════════════════════════════════════
-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #CATEGORY-1: Added ALL missing event categories!
-- Many events use categories like "finance", "health", "family", "legal" etc.
-- But these weren't in StageCategories so the events NEVER triggered!
-- User complaint: "I havnt had alot of events happen" - because categories were missing!
-- ═══════════════════════════════════════════════════════════════════════════════
local StageCategories = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: EXPANDED BABY & TODDLER CATEGORIES FOR MORE ENGAGING EARLY GAME!
	-- User complaint: "GAME IS BORING FIRST 5 MINUTES"
	-- Early life needs MORE variety - fun moments, adventures, discoveries!
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #WISH-2: Added "dream" and "wish" categories for childhood wish fulfillment events!
	-- premium_career_day_dream (ages 5-7) and premium_magic_wish (ages 6-10) use these categories
	-- CRITICAL FIX #MEGA-CAT-1: Added commonly used categories that events use!
	-- Many events in Childhood.lua, ToddlerPreschoolEvents, etc. use categories like
	-- "play", "development", "discovery", "safety" that weren't in StageCategories!
	baby        = { "childhood", "milestones", "royalty", "family", "health", "pets", "random", "early_life", "special_moments", "dream", "wish", "play", "development", "safety", "emotions" },
	toddler     = { "childhood", "milestones", "royalty", "family", "health", "pets", "random", "early_life", "special_moments", "social", "dream", "wish", "play", "development", "safety", "emotions", "discovery", "school" },
	-- CRITICAL FIX #984: Added "assets" to child so gaming PCs, phones, etc. trigger events!
	-- CRITICAL FIX: Added "school", "conflict", "academics" categories so school events trigger!
	-- User complaint: "age 5-18 is basically always the same, no classmate hits you or cheating"
	-- CRITICAL FIX #CAREER-CAT-1: REMOVED career_nba, career_nfl from static categories!
	-- BUG: "says youve been selected for basketball hall of fame! but im not a basketball player!!"
	-- These career categories are now DYNAMICALLY INJECTED only for players who actually have those careers
	-- See lines ~3145-3188 for dynamic injection based on player flags
	-- CRITICAL FIX #MISSING-CAT-1: Added "creativity", "social_media", "experience", "athletics", "leadership" categories!
	-- BUG: Events using category "creativity" (art_class, music_class, etc.) NEVER triggered
	-- BUG: SchoolExpanded events with "experience", "athletics", "leadership" categories NEVER triggered!
	-- CRITICAL FIX #MEGA-CAT-2: Added ALL commonly used categories from Childhood*.lua, EarlyLifeEvents, etc!
	-- BUG: Dozens of childhood events use "play", "discovery", "adventure", "behavior", "money", "music",
	-- "performance", "weather", "skills", "interests", "responsibility", "routine" etc. - ALL were NEVER triggering!
	child       = { "childhood", "milestones", "random", "career_racing", "royalty", "family", "health", "pets", "hobbies", "social", "seasonal", "early_life", "special_moments", "dream", "wish", "assets", "school", "conflict", "academics", "creativity", "social_media", "experience", "athletics", "leadership", "education", "drama", "sports", "play", "development", "discovery", "adventure", "behavior", "celebration", "creative", "emotions", "identity", "money", "music", "performance", "weather", "skills", "interests", "responsibility", "routine", "safety", "literacy", "loss", "psychology", "achievement", "empathy", "moral_development", "morality", "friendship" },
	-- CRITICAL FIX #510: Added career_music for rapper/content creator events!
	-- Also added career_entertainment for general entertainment careers
	-- CRITICAL FIX #631: Added career_creative for teen content creators!
	-- CRITICAL FIX #MEGA-1: Added ALL missing career categories that were loaded but never triggered!
	-- CRITICAL FIX #CATEGORY-2: Added finance, health, family, legal, pets, hobbies, social, seasonal, milestone categories!
	-- CRITICAL FIX #WISH-1: Added "romance" category for wish fulfillment events (royalty romance, etc.)
	-- CRITICAL FIX #DYNAMIC-1: Added "consequence" category for dynamic events based on past actions!
	-- User complaint: "game so boring and shallow, what you do has no impact"
	-- CRITICAL FIX #983: Added "assets" to teen so sneakers/phones/gaming PCs trigger events!
	-- CRITICAL FIX #1040: Added "karma", "nostalgia" categories for consequence events!
	-- CRITICAL FIX: Added "school", "conflict", "academics" for teen school events!
	-- CRITICAL FIX #CAREER-CAT-2: REMOVED career_nba, career_nfl - dynamically injected only for actual players
	-- CRITICAL FIX #MISSING-CAREERS-1: Added ALL missing career categories that have events but weren't triggering!
	-- career_law (lawyers, judges), career_government (police, firefighters, FBI, politicians), career_coach, career_retail, career_rapper
	-- Also generic career event categories: workplace, growth, risk, success, travel, decision, entrepreneurship, challenge, change, networking, money, random, opportunity, entry
	-- CRITICAL FIX #MISSING-CAT-2: Added ALL missing event categories found in catalog files!
	-- BUG: Teen school events (science fair, student council, sports) NEVER triggered!
	-- BUG: "education", "drama", "sports", "entry" categories used by events but missing from teen!
	-- CRITICAL FIX #MEGA-CAT-3: Added ALL commonly used categories from Teen*.lua, TeenExpanded, etc!
	-- BUG: Teen events use "discovery", "work", "technology", "risky", "growth", "activities", 
	-- "mental_health", "philosophy", "hobby", "entertainment" etc. - ALL were NEVER triggering!
	teen        = { "teen", "milestones", "milestone", "relationships", "random", "consequence", "karma", "nostalgia", "crime", "crime_path", "career_racing", "career_hacker", "career_service", "career_street", "career", "career_music", "career_creative", "career_entertainment", "career_influencer", "career_streaming", "career_gaming", "career_law", "career_government", "career_coach", "career_retail", "career_rapper", "career_entry", "career_workplace", "career_growth", "career_risk", "career_success", "career_travel", "career_decision", "career_entrepreneurship", "career_challenge", "career_change", "career_networking", "career_money", "career_random", "career_opportunity", "royalty", "celebrity", "finance", "health", "family", "legal", "pets", "hobbies", "social", "seasonal", "romance", "dream", "vehicle", "property", "assets", "school", "conflict", "academics", "double_life", "creativity", "social_media", "experience", "athletics", "leadership", "education", "drama", "sports", "entry", "discovery", "work", "technology", "risky", "growth", "activities", "mental_health", "philosophy", "hobby", "entertainment", "personal", "lifestyle", "money", "psychology", "adventure", "business", "skills", "friendship" },
	-- CRITICAL FIX #CAREER-CAT-3: REMOVED career_nba, career_nfl - dynamically injected only for actual players
	-- CRITICAL FIX #MISSING-CAREERS-2: Added career_law, career_government, career_coach, career_retail, career_rapper + generic career categories
	-- CRITICAL FIX #AGE-BUCKET-1: REMOVED "teen" from young_adult! Teen events should NOT fire for adults!
	-- This was causing drivers_license, prom_invite, rebellion_phase to fire for 25-year-olds!
	-- CRITICAL FIX #RETENTION-2: Added "story_arc" category for multi-step retention arcs!
	-- CRITICAL FIX #MEGA-CAT-4: Added ALL commonly used categories from Adult*.lua, Career.lua, etc!
	-- BUG: Adult events use "housing", "daily", "adventure", "business", "lifestyle", "mental_health",
	-- "opportunity", "psychology", "transportation", "gambling", "investment", "scam", "luck" etc.
	young_adult = { "adult", "milestones", "milestone", "relationships", "random", "consequence", "karma", "nostalgia", "crime", "crime_path", "homeless", "career_racing", "career_hacker", "career_service", "career_street", "career_police", "career", "career_tech", "career_medical", "career_finance", "career_office", "career_creative", "career_trades", "career_education", "career_military", "career_science", "career_music", "career_entertainment", "career_influencer", "career_streaming", "career_esports", "career_gaming", "career_acting", "career_sports", "career_intelligence", "career_law", "career_government", "career_coach", "career_retail", "career_rapper", "career_entry", "career_workplace", "career_growth", "career_risk", "career_success", "career_travel", "career_decision", "career_entrepreneurship", "career_challenge", "career_change", "career_networking", "career_money", "career_random", "career_opportunity", "assets", "royalty", "celebrity", "mafia", "finance", "health", "family", "legal", "pets", "hobbies", "social", "seasonal", "romance", "vehicle", "property", "double_life", "story_arc", "creativity", "social_media", "inheritance", "entry", "freelance", "executive", "management", "drama", "sports", "education", "intelligence", "general", "housing", "daily", "adventure", "business", "lifestyle", "mental_health", "opportunity", "psychology", "transportation", "gambling", "investment", "scam", "luck", "confrontation", "disaster", "encounter", "hardship", "kindness", "misfortune", "surprise", "hobby", "entertainment", "personal", "money", "identity", "life", "life_transition", "work", "technology", "wedding", "fitness", "wellness", "community", "volunteer", "charity", "civic", "spiritual", "reputation", "achievement", "growth", "experience", "friendship", "planning", "challenge", "academics", "school" },
	-- CRITICAL FIX #CAREER-CAT-4: REMOVED career_nba, career_nfl - dynamically injected only for actual players
	-- CRITICAL FIX #MISSING-CAREERS-3: Added career_law, career_government, career_coach, career_retail, career_rapper + generic career categories
	-- CRITICAL FIX #RETENTION-3: Added "story_arc" category for multi-step retention arcs!
	-- CRITICAL FIX #MEGA-CAT-5: Added ALL commonly used categories (same as young_adult)
	adult       = { "adult", "milestones", "milestone", "relationships", "random", "consequence", "karma", "nostalgia", "crime", "crime_path", "homeless", "career_racing", "career_hacker", "career_service", "career_street", "career_police", "career", "career_tech", "career_medical", "career_finance", "career_office", "career_creative", "career_trades", "career_education", "career_military", "career_science", "career_music", "career_entertainment", "career_influencer", "career_streaming", "career_esports", "career_gaming", "career_acting", "career_sports", "career_intelligence", "career_law", "career_government", "career_coach", "career_retail", "career_rapper", "career_entry", "career_workplace", "career_growth", "career_risk", "career_success", "career_travel", "career_decision", "career_entrepreneurship", "career_challenge", "career_change", "career_networking", "career_money", "career_random", "career_opportunity", "assets", "royalty", "celebrity", "mafia", "finance", "health", "family", "legal", "pets", "hobbies", "social", "seasonal", "romance", "vehicle", "property", "double_life", "story_arc", "creativity", "social_media", "inheritance", "entry", "freelance", "executive", "management", "drama", "sports", "education", "intelligence", "general", "housing", "daily", "adventure", "business", "lifestyle", "mental_health", "opportunity", "psychology", "transportation", "gambling", "investment", "scam", "luck", "confrontation", "disaster", "encounter", "hardship", "kindness", "misfortune", "surprise", "hobby", "entertainment", "personal", "money", "identity", "life", "life_transition", "work", "technology", "wedding", "fitness", "wellness", "community", "volunteer", "charity", "civic", "spiritual", "reputation", "achievement", "growth", "experience", "friendship", "planning", "challenge", "academics", "school" },
	-- CRITICAL FIX #CAREER-CAT-5: REMOVED career_nba, career_nfl - dynamically injected only for actual players
	-- CRITICAL FIX #MISSING-CAREERS-4: Added career_law, career_government, career_coach, career_retail, career_rapper, career_service, career_street + generic career categories
	-- CRITICAL FIX #AGE-BUCKET-2: REMOVED "senior" from middle_age! Senior events should NOT fire for 50-year-olds!
	-- This was causing golden_years, retirement events to fire too early!
	-- CRITICAL FIX #RETENTION-4: Added "story_arc" category for multi-step retention arcs!
	-- CRITICAL FIX #MEGA-CAT-6: Added ALL commonly used categories (same as adult)
	middle_age  = { "adult", "milestones", "milestone", "relationships", "random", "consequence", "karma", "nostalgia", "crime", "crime_path", "homeless", "career_racing", "career_hacker", "career_police", "career_service", "career_street", "career", "career_tech", "career_medical", "career_finance", "career_office", "career_creative", "career_trades", "career_education", "career_military", "career_science", "career_music", "career_entertainment", "career_influencer", "career_streaming", "career_esports", "career_gaming", "career_acting", "career_sports", "career_intelligence", "career_law", "career_government", "career_coach", "career_retail", "career_rapper", "career_entry", "career_workplace", "career_growth", "career_risk", "career_success", "career_travel", "career_decision", "career_entrepreneurship", "career_challenge", "career_change", "career_networking", "career_money", "career_random", "career_opportunity", "assets", "royalty", "celebrity", "mafia", "finance", "health", "family", "legal", "pets", "hobbies", "social", "seasonal", "romance", "vehicle", "property", "double_life", "story_arc", "creativity", "social_media", "inheritance", "entry", "freelance", "executive", "management", "drama", "sports", "education", "intelligence", "general", "housing", "daily", "adventure", "business", "lifestyle", "mental_health", "opportunity", "psychology", "transportation", "gambling", "investment", "scam", "luck", "confrontation", "disaster", "encounter", "hardship", "kindness", "misfortune", "surprise", "hobby", "entertainment", "personal", "money", "identity", "life", "life_transition", "work", "technology", "wedding", "fitness", "wellness", "community", "volunteer", "charity", "civic", "spiritual", "reputation", "achievement", "growth", "experience", "friendship", "planning", "challenge", "academics", "school" },
	-- CRITICAL FIX #CAREER-CAT-6: REMOVED career_nba, career_nfl - dynamically injected only for actual players
	-- NOTE: NBA/NFL Hall of Fame and Jersey Retirement events are ONLY for retired NBA/NFL players!
	-- The dynamic injection at lines ~3145-3188 adds career_nba/career_nfl based on player flags
	-- CRITICAL FIX #MISSING-CAREERS-5: Added career_law, career_government for senior judges, retired police/firefighters, politicians + generic career categories
	-- CRITICAL FIX #MEGA-CAT-7: Added ALL commonly used categories for seniors!
	-- Senior.lua uses: "adventure", "end_of_life", "housing", "independence", "lifestyle", "loss",
	-- "reflection", "scam", "technology", "travel", "volunteering", "career_memory" etc.
	senior      = { "adult", "senior", "milestones", "milestone", "relationships", "random", "consequence", "karma", "nostalgia", "crime_path", "homeless", "career_racing", "career", "career_music", "career_entertainment", "career_acting", "career_sports", "career_education", "career_science", "career_law", "career_government", "career_coach", "career_medical", "career_finance", "career_office", "career_tech", "career_creative", "career_retail", "career_rapper", "career_workplace", "career_growth", "career_success", "career_decision", "career_opportunity", "assets", "royalty", "celebrity", "finance", "health", "family", "legal", "pets", "hobbies", "social", "seasonal", "romance", "vehicle", "property", "double_life", "creativity", "social_media", "inheritance", "entry", "freelance", "executive", "management", "drama", "sports", "education", "intelligence", "general", "housing", "daily", "adventure", "lifestyle", "mental_health", "psychology", "luck", "disaster", "hobby", "entertainment", "personal", "money", "identity", "life", "technology", "wedding", "fitness", "wellness", "community", "volunteer", "charity", "civic", "spiritual", "reputation", "achievement", "growth", "experience", "friendship", "end_of_life", "reflection", "loss", "legacy", "independence", "scam", "travel", "volunteering", "career_memory", "celebration", "challenges", "leisure", "planning", "purpose" },
}

function LifeEvents.getLifeStage(age)
	for _, stage in ipairs(LifeStages) do
		if age >= stage.minAge and age <= stage.maxAge then
			return stage
		end
	end
	-- L-023: Ages 65+ should return senior, not adult
	return LifeStages[8] -- senior (minAge 65, maxAge 999)
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- MODULE LOADING SYSTEM
-- ════════════════════════════════════════════════════════════════════════════════════

local function safeRequire(moduleInstance)
	local success, result = pcall(function()
		return require(moduleInstance)
	end)
	if success then
		return result
	else
		warn("[LifeEvents] ❌ Failed to require module:", moduleInstance.Name, "-", result)
		return nil
	end
end

local function findModule(moduleName)
	-- Method 1: Direct child of this script (Rojo: init.lua children)
	local child = script:FindFirstChild(moduleName)
	if child and child:IsA("ModuleScript") then
		return child
	end
	
	-- Method 2: Sibling in parent folder
	if script.Parent then
		child = script.Parent:FindFirstChild(moduleName)
		if child and child:IsA("ModuleScript") and child ~= script then
			return child
		end
	end
	
	-- Method 3: Check inside Catalog subfolder (for organized event modules)
	local catalogFolder = script:FindFirstChild("Catalog")
	if catalogFolder then
		child = catalogFolder:FindFirstChild(moduleName)
		if child and child:IsA("ModuleScript") then
			return child
		end
	end
	
	-- Method 4: Check Catalog in parent folder (alternate structure)
	if script.Parent then
		catalogFolder = script.Parent:FindFirstChild("Catalog")
		if catalogFolder then
			child = catalogFolder:FindFirstChild(moduleName)
			if child and child:IsA("ModuleScript") then
				return child
			end
		end
	end
	
	return nil
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- EVENT VALIDATOR/SANITIZER SYSTEM
-- CRITICAL FIX #EVENT-VALIDATOR: Enforce prevention rules for ALL events
-- NOTE: Must be defined BEFORE loadEventModule which calls it
-- ════════════════════════════════════════════════════════════════════════════════════

-- Track events missing prevention rules for debug output
local eventsWithMissingPrevention = {}

local function validateAndSanitizeEvent(event, sourceName)
	if not event or not event.id then return end
	
	local eventId = event.id
	local hasCooldown = event.cooldown and event.cooldown > 0
	local hasOneTime = event.oneTime == true
	local hasMaxOccurrences = event.maxOccurrences and event.maxOccurrences > 0
	local hasBlockedByFlags = event.blockedByFlags and next(event.blockedByFlags)
	
	-- Check if event has ANY prevention mechanism
	local hasPrevention = hasCooldown or hasOneTime or hasMaxOccurrences or hasBlockedByFlags
	
	if not hasPrevention then
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- Apply category-based default prevention rules
		-- ═══════════════════════════════════════════════════════════════════════════════
		local category = event.category or event._category or "general"
		
		-- Milestone and awakening events should be oneTime
		if event.isMilestone or event.priority == "critical" or eventId:find("discovery") 
			or eventId:find("awakening") or eventId:find("first_") or eventId:find("turning_") then
			event.oneTime = true
			-- Note: Not warning since we're auto-fixing
		-- Common filler events get default cooldown
		elseif category == "random" or category == "adult" or category == "social_media" then
			event.cooldown = event.cooldown or 3 -- Default 3-year cooldown
			event.maxOccurrences = event.maxOccurrences or 8 -- Max 8 times per life
		-- Career events get moderate protection
		elseif category:find("career") then
			event.cooldown = event.cooldown or 2 -- 2-year cooldown
			event.maxOccurrences = event.maxOccurrences or 10
		-- Chain events or generic fallback: apply minimal prevention
		else
			event.cooldown = event.cooldown or 2
		end
		
		-- Track for debug output
		table.insert(eventsWithMissingPrevention, {
			id = eventId,
			source = sourceName,
			category = category,
			applied = event.oneTime and "oneTime" or "cooldown=" .. tostring(event.cooldown)
		})
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- Additional validation: Ensure chain events have proper flags
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.requiresFlags and not hasBlockedByFlags then
		-- Chain events should usually have blockedByFlags to prevent loops
		-- Log warning for manual review
		if eventId:find("_stage") or eventId:find("_level") or eventId:find("_progression") then
			-- These are likely progression events that need blockedByFlags
			-- Don't auto-fix but track for review
		end
	end
end

-- Get events with missing prevention (for debug output)
local function getEventsWithMissingPrevention()
	return eventsWithMissingPrevention
end

local function loadEventModule(moduleName, categoryName)
	local moduleInstance = findModule(moduleName)
	if not moduleInstance then
		warn("[LifeEvents] ⚠️ Module not found:", moduleName)
		return 0
	end
	
	local moduleData = safeRequire(moduleInstance)
	if not moduleData then
		return 0
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #41-43: Support multiple export formats including premium modules
	-- Premium modules (MafiaEvents, RoyaltyEvents, CelebrityEvents) use .LifeEvents
	-- Standard modules use .events, .Events, or return an array directly
	-- ═══════════════════════════════════════════════════════════════════════════════
	local events = moduleData.events 
		or moduleData.Events 
		or moduleData.LifeEvents  -- CRITICAL FIX: Premium modules use LifeEvents
		or moduleData.GeneralEvents  -- Some modules use GeneralEvents
		or moduleData
	
	if type(events) ~= "table" then
		warn("[LifeEvents] ⚠️ Invalid events format in:", moduleName)
		return 0
	end
	
	-- Ensure it's an array of events
	if events[1] == nil and next(events) ~= nil then
		-- It's a dictionary, not an array - check for nested arrays
		-- CRITICAL FIX #42: CelebrityEvents has events nested in career paths
		-- Try to find and combine all event arrays from the module
		local combinedEvents = {}
		
		-- Check for common event array names
		local possibleArrayNames = { "LifeEvents", "GeneralFameEvents", "events", "Events" }
		for _, arrayName in ipairs(possibleArrayNames) do
			if type(moduleData[arrayName]) == "table" and moduleData[arrayName][1] ~= nil then
				for _, event in ipairs(moduleData[arrayName]) do
					table.insert(combinedEvents, event)
				end
			end
		end
		
		-- If still no events found, skip
		if #combinedEvents == 0 then
			warn("[LifeEvents] ⚠️ Events should be an array in:", moduleName, "- found dictionary without event arrays")
			return 0
		end
		
		events = combinedEvents
	end
	
	local defaultCategory = categoryName or moduleName:lower()
	EventsByCategory[defaultCategory] = EventsByCategory[defaultCategory] or {}
	
	local count = 0
	local duplicatesFound = 0
	for _, event in ipairs(events) do
		if event.id then
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: DUPLICATE EVENT ID DETECTION!
			-- If two events have the same ID, SKIP the duplicate instead of overwriting!
			-- This prevents events from disappearing when two share an ID.
			-- ═══════════════════════════════════════════════════════════════════════════════
			if AllEvents[event.id] then
				local existingSource = AllEvents[event.id]._source or "unknown"
				warn(string.format("[LifeEvents] ⚠️ DUPLICATE EVENT ID '%s' in %s! Already exists from %s - SKIPPING duplicate!", 
					event.id, moduleName, existingSource))
				duplicatesFound = duplicatesFound + 1
				-- CRITICAL FIX: SKIP duplicate - keep the first-loaded version!
				-- This prevents silent event loss from ID collisions.
			else
				-- CRITICAL FIX #640: Respect individual event categories!
				-- If event has its own category, use that instead of module default
				-- This is crucial for RapperContentCreatorEvents which has both
				-- career_music (rapper) and career_creative (content creator) events
				local eventCategory = event.category or defaultCategory
				EventsByCategory[eventCategory] = EventsByCategory[eventCategory] or {}
				
				event._category = eventCategory
				event._source = moduleName
				
				-- ═══════════════════════════════════════════════════════════════════════════════
				-- CRITICAL FIX #EVENT-VALIDATOR-1: Apply default prevention rules for events
				-- missing protection against repetition. This prevents "samey" gameplay.
				-- ═══════════════════════════════════════════════════════════════════════════════
				validateAndSanitizeEvent(event, moduleName)
				
				AllEvents[event.id] = event
				table.insert(EventsByCategory[eventCategory], event)
				count += 1
			end
		end
	end
	
	-- CRITICAL FIX: Warn if duplicates were found in this module
	if duplicatesFound > 0 then
		warn(string.format("[LifeEvents] ⚠️ Module '%s' had %d DUPLICATE event IDs that overwrote existing events!", 
			moduleName, duplicatesFound))
	end
	
	LoadedModules[moduleName] = {
		instance = moduleInstance,
		eventCount = count,
		category = categoryName,
		duplicatesFound = duplicatesFound,
	}
	
	return count
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- INITIALIZATION
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.init()
	AllEvents = {}
	EventsByCategory = {}
	LoadedModules = {}
	
	-- Define module -> category mappings
	local moduleConfig = {
		-- Core event modules (direct children)
		{ name = "Childhood",     category = "childhood" },
		{ name = "ToddlerPreschoolEvents", category = "childhood" }, -- 25+ ages 3-6 events with tons of variety
		{ name = "Teen",          category = "teen" },
		{ name = "Adult",         category = "adult" },
		{ name = "Senior",        category = "senior" },              -- Senior/retirement events (ages 60+)
		{ name = "Career",        category = "career" },
		{ name = "Relationships", category = "relationships" },
		{ name = "Milestones",    category = "milestones" },
		{ name = "Random",        category = "random" },
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- MASSIVE EXPANSION MODULES - 300+ new events total
		-- All events use randomized outcomes - NO god mode
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "ChildhoodExpanded",  category = "childhood" },      -- 40+ new childhood events (ages 0-12)
		{ name = "TeenExpanded",       category = "teen" },           -- 60+ new teen events (ages 13-17)
		{ name = "AdultExpanded",      category = "adult" },          -- 60+ new adult events (ages 18-60)
		{ name = "SeniorExpanded",     category = "senior" },         -- 35+ new senior events (ages 60+)
		{ name = "RandomExpanded",     category = "random" },         -- 30+ new random life events (any age)
		{ name = "JobSpecificEvents",  category = "career" },         -- 60+ job-specific events per career category
		{ name = "RelationshipsExpanded", category = "relationships" }, -- 25+ expanded relationship events
		{ name = "LifeExperiences",  category = "random" },        -- 30+ life experience events
		{ name = "SchoolExpanded",   category = "childhood" },     -- 30+ school/education events
		{ name = "CommunityEvents",  category = "random" },        -- 30+ community/social events
		{ name = "FinancialEvents",  category = "random" },        -- 25+ financial events
		{ name = "HealthEvents",     category = "health" },        -- 25+ health/wellness events
		{ name = "TravelEvents",     category = "random" },        -- 15+ travel/vacation events
		{ name = "FamilyEvents",     category = "family" },        -- 15+ family/parenting events
		{ name = "HobbyEvents",      category = "hobbies" },       -- 20+ hobby/interest events
		{ name = "SocialMediaEvents", category = "random" },       -- 12+ social media/online events
		{ name = "PetEvents",        category = "pets" },          -- 12+ pet/animal events
		{ name = "LegalEvents",      category = "legal" },         -- 12+ legal/justice events
		{ name = "LifeChallenges",   category = "random" },        -- 18+ life challenge events
		{ name = "SeasonalEvents",   category = "seasonal" },      -- 20+ seasonal/holiday events
		{ name = "MiscEvents",       category = "random" },        -- 18+ miscellaneous events
		{ name = "DailyLifeEvents",  category = "random" },        -- 22+ daily routine events
		{ name = "SpecialMoments",   category = "milestone" },     -- 16+ special moment events
		{ name = "ReputationEvents", category = "social" },        -- 10+ reputation/social events
		{ name = "LuckEvents",       category = "random" },        -- 4+ luck/superstition events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- AAA FIX: FRIENDSHIP DECAY EVENTS - Like competition game
		-- Tracks when you haven't talked to friends for years
		-- Friends get angry, distant, or the friendship fades
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "FriendshipDecayEvents", category = "relationships" },
		
		-- Catalog modules (organized event collections)
		{ name = "CareerEvents",   category = "career" },
		{ name = "RomanceEvents",  category = "relationships" },
		{ name = "CrimeEvents",    category = "crime" },
		{ name = "CoreMilestones", category = "milestones" },
		
		-- CRITICAL FIX #716: Progressive Life Events for ages 0-30
		-- Adds 50+ new varied events to prevent repetition
		{ name = "ProgressiveLifeEvents", category = "childhood" },
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- MASSIVE EARLY LIFE EXPANSION - 50+ new events for ages 0-17
		-- User request: "THE GAME IS THE EXACT SAME FROM AGE 0-15 EXPAND SO MUCH"
		-- All events have RANDOMIZED outcomes (BitLife style - can't pick outcome)
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "EarlyLifeEvents", category = "childhood" },
		
		-- Specialized career paths with minigame integration
		{ name = "RacingEvents",   category = "career_racing" },
		{ name = "HackerEvents",   category = "career_hacker" },
		{ name = "StreetHustlerEvents", category = "career_street" }, -- Street Hustler/Dealer career
		{ name = "PoliceEvents",   category = "career_police" },      -- Law Enforcement career
		{ name = "AssetEvents",    category = "assets" },             -- Asset enjoyment events (cars, properties)
		{ name = "FastFoodEvents", category = "career_service" },     -- Fast food/service industry events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #932: Vehicle Events - Car-based interactions!
		-- Racing, breakdowns, traffic incidents, road trips, car customization
		-- Events depend on vehicle quality for outcomes (better car = better chances)
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "VehicleEvents",  category = "vehicle" },            -- 15+ car-based events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Personalized Asset Events - Make assets MEANINGFUL!
		-- User complaint: "bought a ferrari and no car stuff popped up"
		-- Ferrari-specific, Lambo-specific, mansion loneliness, penthouse views
		-- Events that make purchases actually matter in gameplay!
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "PersonalizedAssetEvents", category = "assets" },    -- 20+ personalized events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #RETENTION-1: Story Arc Events - Multi-step retention hooks!
		-- Career promotion journey, love story, investment opportunity, health journey
		-- These arcs span 2-4 years, creating mid-term hooks for Day-7 retention
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "StoryArcEvents", category = "story_arc" },
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #933: Property Events - Home-based interactions!
		-- Break-ins, renovations, parties, neighbors, maintenance
		-- Events depend on property tier for outcomes
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "PropertyEvents", category = "property" },           -- 10+ property-based events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- MASSIVE CAREER EXPANSION - Job-specific events for all careers
		-- User request: "HUGE HUGE HUGE EXPANSION ALL EVERY SINGLE ONE"
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "TechCareerEvents",          category = "career_tech" },       -- DevOps, Security Consultant
		{ name = "GamerCareerEvents",         category = "career_gaming" },     -- Pro Gamer, Esports
		{ name = "ActorCareerEvents",         category = "career_acting" },     -- Actor, Movie Star
		{ name = "MusicianCareerEvents",      category = "career_music" },      -- Signed Musician, Recording Artist
		{ name = "InvestmentBankingEvents",   category = "career_finance" },    -- Investment Banking, Hedge Fund
		{ name = "IntelligenceCareerEvents",  category = "career_intelligence" }, -- CIA Agent, FBI
		{ name = "EnforcerEvents",            category = "career_mafia" },      -- Enforcer, Mob Muscle
		{ name = "AthleteCareerEvents",       category = "career_sports" },     -- Professional Athlete
		{ name = "NBACareerEvents",           category = "career_nba" },        -- NBA Basketball Career Path
		{ name = "NFLCareerEvents",           category = "career_nfl" },        -- NFL Football Career Path
		{ name = "MLBCareerEvents",           category = "career_mlb" },        -- MLB Baseball Career Path
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- YOUTH TO PRO SPORTS PIPELINE - Complete flag chain for sports careers
		-- YouthAthletics -> CollegeSports -> GLeague/MinorLeague -> NBA/NFL/MLB
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "YouthAthleticsEvents",      category = "youth_athletics" },   -- Ages 4-18: Foundation athletic flags
		{ name = "CollegeSportsEvents",       category = "college_sports" },    -- Ages 17-23: College basketball/football/baseball
		{ name = "GLeagueEvents",             category = "g_league" },          -- Ages 18-35: G-League basketball path to NBA
		{ name = "MinorLeagueEvents",         category = "minor_league" },      -- Ages 17-35: Minor league baseball path to MLB
		
		{ name = "TradesCareerEvents",        category = "career_trades" },     -- Construction, Electrician, Plumber, Mechanic, Trucker
		{ name = "ServiceCareerEvents",       category = "career_service" },    -- Waiter, Bartender, Flight Attendant, Personal Trainer
		{ name = "MedicalCareerEvents",       category = "career_medical" },    -- EMT, Nurse, Doctor, Surgeon, Pharmacist
		{ name = "OfficeCareerEvents",        category = "career_office" },     -- Data Entry, Secretary, HR, Marketing, Accounting
		{ name = "EducationCareerEvents",     category = "career_education" },  -- Teacher, Professor, Principal, Dean
		{ name = "MilitaryCareerEvents",      category = "career_military" },   -- Enlisted, Sergeant, Officer, General
		{ name = "ScienceCareerEvents",       category = "career_science" },    -- Lab Tech, Scientist, Research Director
		{ name = "CreativeCareerEvents",      category = "career_creative" },   -- Designer, Journalist, Marketing
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Added missing career event files for Law and Government careers
		-- These categories existed but had very few events (only 5-6 scattered in other files)
		-- Now they have 20+ dedicated events each for proper career progression!
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "LawCareerEvents",           category = "career_law" },        -- Lawyers, Judges, Prosecutors, Partners
		{ name = "GovernmentCareerEvents",    category = "career_government" }, -- Firefighters, Politicians, Postal Workers, Social Workers
		{ name = "PresidentEvents",           category = "career_government" }, -- President of the United States events (laws, wars, diplomacy, pardons, scandals, re-election)
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- RANDOM LIFE EVENTS - For variety so no two lives are the same!
		-- User request: "ENSURE EVERY LIFE ISN'T THE SAME CREATE SO MUCH GOOD CONTENT"
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "RandomLifeEvents",          category = "random" },            -- Random encounters, luck, surprises
		{ name = "YoungLifeEvents",           category = "childhood" },         -- Childhood and teen random events
		{ name = "ChildhoodSagaEvents",       category = "childhood" },         -- Multi-year story arcs: family dynamics, passion discovery, moral dilemmas, world-shaking events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- PREMIUM GAMEPASS EVENT MODULES - Require specific gamepasses
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "RoyaltyEvents",   category = "royalty" },           -- Royalty gamepass events
		{ name = "CelebrityEvents", category = "celebrity" },         -- Celebrity/Fame gamepass events  
		{ name = "MafiaEvents",     category = "mafia" },             -- Mafia gamepass events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- PREMIUM INTEGRATED EVENTS - Events with optional gamepass choices
		-- All players can play, premium choices enhance but don't force purchases
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "PremiumIntegratedEvents", category = "random" },    -- 20+ events with tasteful gamepass options
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- RAPPER & CONTENT CREATOR EXPANSION - MASSIVE career paths
		-- From underground nobody to legendary superstar
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "RapperContentCreatorEvents", category = "career_music" }, -- 50+ rapper/creator events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- CRIME EMPIRE PATH - Criminal story path events
		-- Progressive crime career from street hustler to crime boss
		-- Requires crime_path_active flag set by startStoryPath for "criminal" path
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "CrimeEmpireEvents", category = "crime_path" },  -- 30+ crime empire progression events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- HOMELESS LIFE EVENTS - Comprehensive homeless experience
		-- From eviction to street survival to recovery
		-- User request: "ENSURE U CAN GO HOMELESS AND EXPAND EXISTING STUFF"
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "HomelessEvents", category = "homeless" },  -- 25+ homeless life events
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- 🔥 UPDATE 2.0: DOUBLE LIVES & MISSIONS - THE BIGGEST EXPANSION EVER! 🔥
		-- 22,000+ players interested! Secret identities, underground roles, missions
		-- Corporate Spy, Informant, Vigilante, Fixer, Whistleblower, Double Agent
		-- Your career now shapes your money, status, and hidden opportunities
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "DoubleLivesEvents", category = "career" },          -- 18 double life/secret identity events (spy, informant, vigilante, fixer, whistleblower missions)
		{ name = "CareerExpansionEvents", category = "career" },      -- 23 career expansion events (MBA, CEO, setbacks, comebacks, pivots)
		
		-- ══════════════════════════════════════════════════════════════════════════════
		-- 🦸 SUPERHERO/POWERS SYSTEM - Complete superpowers expansion!
		-- Discovery → Training → Hero/Villain Path → Nemesis → Crisis
		-- Powers: Strength, Speed, Fire, Telepathy, Flight, Tech-based
		-- ══════════════════════════════════════════════════════════════════════════════
		{ name = "SuperheroEvents", category = "superhero" },         -- 20+ superhero/powers events with progression
		{ name = "SuperheroPremiumEvents", category = "superhero_premium", isNotCatalog = true }, -- Premium superhero gamepass content
	}
	
	local totalEvents = 0
	local loadedCategories = 0
	
	for _, config in ipairs(moduleConfig) do
		local count = loadEventModule(config.name, config.category)
		if count > 0 then
			totalEvents += count
			loadedCategories += 1
			print(string.format("[LifeEvents] ✅ Loaded %s: %d events", config.name, count))
		end
	end
	
	print(string.format("[LifeEvents] 🎮 Initialized: %d events across %d categories", totalEvents, loadedCategories))
	
	return totalEvents
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- EVENT HISTORY SYSTEM
-- ════════════════════════════════════════════════════════════════════════════════════

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #ANTI-REPEAT-2: Derive event signature from category/id/tags
-- Used for signature-based anti-repeat logic to prevent thematic repetition
-- NOTE: Defined early so recordEventShown can use it
-- ═══════════════════════════════════════════════════════════════════════════════
local function deriveEventSignature(event)
	if not event then return "general.general" end
	if event.signature then return event.signature end
	
	local eventId = event.id or ""
	local category = event._category or event.category or "general"
	
	-- Extract topic from event ID (first meaningful word)
	local topic = ""
	
	-- Common patterns to extract topic
	if eventId:find("sports") or eventId:find("athletic") or eventId:find("basketball") or eventId:find("football") then
		topic = "sports"
	elseif eventId:find("bike") or eventId:find("bicycle") then
		topic = "bike"
	elseif eventId:find("read") or eventId:find("book") then
		topic = "reading"
	elseif eventId:find("school") or eventId:find("class") or eventId:find("teacher") then
		topic = "school"
	elseif eventId:find("friend") or eventId:find("social") or eventId:find("party") then
		topic = "social"
	elseif eventId:find("drive") or eventId:find("car") or eventId:find("license") then
		topic = "driving"
	elseif eventId:find("job") or eventId:find("career") or eventId:find("work") then
		topic = "career"
	elseif eventId:find("date") or eventId:find("romance") or eventId:find("love") then
		topic = "romance"
	elseif eventId:find("health") or eventId:find("sick") or eventId:find("doctor") then
		topic = "health"
	elseif eventId:find("power") or eventId:find("superhero") or eventId:find("hero") or eventId:find("villain") then
		topic = "superhero"
	elseif eventId:find("crime") or eventId:find("prison") or eventId:find("jail") then
		topic = "crime"
	elseif eventId:find("family") or eventId:find("parent") or eventId:find("sibling") then
		topic = "family"
	elseif eventId:find("money") or eventId:find("financial") or eventId:find("debt") then
		topic = "finance"
	elseif eventId:find("viral") or eventId:find("fame") or eventId:find("celebrity") then
		topic = "fame"
	else
		topic = "general"
	end
	
	return category .. "." .. topic
end

local function getEventHistory(state)
	-- BULLETPROOF: Handle nil state
	if not state then
		return {
			occurrences = {},
			lastOccurrence = {},
			completed = {},
			recentCategories = {},
			recentEvents = {},
			lastCategoryOccurrence = {},
		}
	end
	
	-- Ensure EventHistory exists on state
	if type(state.EventHistory) ~= "table" then
		state.EventHistory = {}
	end
	
	local history = state.EventHistory
	
	-- Ensure ALL required fields exist (handles legacy/incomplete history objects)
	history.occurrences = history.occurrences or {}
	history.lastOccurrence = history.lastOccurrence or {}
	history.completed = history.completed or {}
	history.recentCategories = history.recentCategories or {}
	history.recentEvents = history.recentEvents or {}
	history.lastCategoryOccurrence = history.lastCategoryOccurrence or {} -- NEW: Category-based cooldowns
	
	return history
end

local function recordEventShown(state, event)
	-- Guard: invalid inputs
	if not state then
		warn("[LifeEvents] recordEventShown: state is nil")
		return
	end
	if not event or type(event) ~= "table" or not event.id then
		warn("[LifeEvents] recordEventShown: invalid event")
		return
	end
	
	local history = getEventHistory(state)
	if not history then
		warn("[LifeEvents] recordEventShown: could not get event history")
		return
	end
	
	local eventId = event.id
	
	-- Track occurrence count (with nil safety)
	if type(history.occurrences) == "table" then
		history.occurrences[eventId] = (history.occurrences[eventId] or 0) + 1
	end
	
	-- Track when it last occurred
	if type(history.lastOccurrence) == "table" then
		history.lastOccurrence[eventId] = state.Age or 0
	end
	
	-- Mark one-time events as completed
	if event.oneTime and type(history.completed) == "table" then
		history.completed[eventId] = true
	end
	
	-- Track recent categories (for variety)
	if type(history.recentCategories) == "table" then
		local category = event._category or event.category or "general"
		table.insert(history.recentCategories, category)
		while #history.recentCategories > 12 do
			table.remove(history.recentCategories, 1)
		end
	end
	
	-- Track recent events
	if type(history.recentEvents) == "table" then
		table.insert(history.recentEvents, eventId)
		while #history.recentEvents > 25 do
			table.remove(history.recentEvents, 1)
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ANTI-REPEAT-3: Track recent signatures for anti-repeat logic
	-- This enables signature-based penalties to reduce thematic repetition
	-- ═══════════════════════════════════════════════════════════════════════════════
	history.recentSignatures = history.recentSignatures or {}
	local eventSignature = event.signature or deriveEventSignature(event)
	table.insert(history.recentSignatures, eventSignature)
	while #history.recentSignatures > 15 do
		table.remove(history.recentSignatures, 1)
	end
	
	-- CRITICAL: Track category-based cooldowns to prevent spamming
	local eventCategory = event.category or event._category
	if eventCategory then
		history.lastCategoryOccurrence = history.lastCategoryOccurrence or {}
		history.lastCategoryOccurrence[eventCategory] = state.Age or 0
	end
	
	-- CRITICAL FIX #SPAM-3: Also track keyword-based cooldowns
	-- This prevents "viral", "first_", "hater" etc. events from spamming
	local eventId = (event.id or ""):lower()
	local spamKeywords = { "viral", "hater", "first_", "exploding", "millions" }
	for _, keyword in ipairs(spamKeywords) do
		if eventId:find(keyword) then
			history.lastCategoryOccurrence = history.lastCategoryOccurrence or {}
			history.lastCategoryOccurrence["keyword_" .. keyword] = state.Age or 0
		end
	end
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CONTEXTUAL ELIGIBILITY SYSTEM
-- This is the CORE logic that prevents random/inappropriate events
-- ════════════════════════════════════════════════════════════════════════════════════

local function canEventTrigger(event, state)
	local age = state.Age or 0
	local history = getEventHistory(state)
	local flags = state.Flags or {}
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Dead players should not receive any events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if state.IsDead or flags.dead or (state.Stats and state.Stats.Health and state.Stats.Health <= 0) then
		return false -- Dead players can't have events
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #STORY-ARC-2: Story arc followup events (step 2+) should ONLY trigger
	-- when they're scheduled in PendingStoryArcs! This prevents random popups.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.storyArcId and event.storyArcStep and event.storyArcStep > 1 then
		-- This is a followup event in a story arc - check if it's actually scheduled
		if not state.PendingStoryArcs or not state.PendingStoryArcs[event.storyArcId] then
			-- Not scheduled - block this event from random selection
			return false
		end
		-- Check if the scheduled event matches this event
		local arcData = state.PendingStoryArcs[event.storyArcId]
		if arcData.eventId ~= event.id then
			-- Different event scheduled for this arc - block
			return false
		end
		-- Check if targetAge has been reached
		local age = state.Age or 0
		if arcData.targetAge and age < arcData.targetAge then
			-- Not time yet - block
			return false
		end
	end
	
	-- ═════════════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #RVS-2: PREMIUM PATH MUTEX ENFORCEMENT AT ELIGIBILITY LEVEL
	-- If a player has already chosen a premium path (via primary_wish_type), they CANNOT
	-- receive events that would start a DIFFERENT premium path!
	-- This prevents the "royalty but got mafia event" bug at the source.
	-- ═════════════════════════════════════════════════════════════════════════════════════
	local primaryWish = flags.primary_wish_type
	
	-- CRITICAL FIX: God Mode users bypass the premium path mutex completely!
	-- BUG: God Mode is supposed to let you be royalty AND mafia simultaneously,
	-- but the mutex was blocking all cross-path events even for God Mode users.
	local hasGodMode = flags.god_mode_gamepass or flags.god_mode or flags.godmode_owner or
		(state.GamepassOwnership and state.GamepassOwnership.GOD_MODE) or
		(state.GamepassOwnership and state.GamepassOwnership.godMode) or
		(state.GodModeState and state.GodModeState.enabled)
	
	if primaryWish and not hasGodMode then
		-- Player has already made a childhood wish AND doesn't have God Mode - block conflicting path events
		local eventId = event.id or ""
		local eventCategory = event.category or ""
		
		-- Check if this event is trying to start a DIFFERENT premium path
		local isRoyaltyPathEvent = event.isRoyalOnly or event.isRoyaltyEvent or 
			eventCategory == "royalty" or eventId:find("royalty") or eventId:find("royal")
		local isMafiaPathEvent = event.isMafiaOnly or event.isMafiaEvent or 
			eventCategory == "mafia" or eventId:find("mafia") or eventId:find("mob")
		local isCelebrityPathEvent = event.isCelebrityOnly or event.isFameEvent or 
			eventCategory == "celebrity" or eventCategory == "fame" or eventId:find("fame") or eventId:find("celebrity")
		
		-- MUTEX ENFORCEMENT: Block events that start conflicting paths
		if primaryWish == "royalty" then
			-- Player chose royalty - block mafia and celebrity START events
			if isMafiaPathEvent then
				-- Allow if player is ALREADY in mob (continuing events ok)
				local isAlreadyInMob = flags.in_mob or (state.MobState and state.MobState.inMob)
				if not isAlreadyInMob then
					return false -- Block mafia entry for royalty players
				end
			end
			if isCelebrityPathEvent then
				-- Allow if player ALREADY has fame career (continuing events ok)
				local alreadyFamous = flags.fame_career or (state.FameState and state.FameState.careerPath)
				if not alreadyFamous then
					return false -- Block celebrity entry for royalty players
				end
			end
		elseif primaryWish == "mafia" then
			-- Player chose mafia - block royalty and celebrity START events
			if isRoyaltyPathEvent then
				local isAlreadyRoyal = flags.is_royalty or flags.dating_royalty or (state.RoyalState and state.RoyalState.isRoyal)
				if not isAlreadyRoyal then
					return false -- Block royalty entry for mafia players
				end
			end
			if isCelebrityPathEvent then
				local alreadyFamous = flags.fame_career or (state.FameState and state.FameState.careerPath)
				if not alreadyFamous then
					return false -- Block celebrity entry for mafia players
				end
			end
		elseif primaryWish == "celebrity" then
			-- Player chose celebrity - block royalty and mafia START events
			if isRoyaltyPathEvent then
				local isAlreadyRoyal = flags.is_royalty or flags.dating_royalty or (state.RoyalState and state.RoyalState.isRoyal)
				if not isAlreadyRoyal then
					return false -- Block royalty entry for celebrity players
				end
			end
			if isMafiaPathEvent then
				local isAlreadyInMob = flags.in_mob or (state.MobState and state.MobState.inMob)
				if not isAlreadyInMob then
					return false -- Block mafia entry for celebrity players
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #JAIL-1: GLOBAL PRISON EVENT FILTER
	-- Players who are incarcerated should ONLY receive prison-specific events!
	-- BUG: Random events (identity_theft, home_invasion, mugged, etc.) were triggering
	-- while player was serving a 21-year sentence - completely immersion-breaking!
	-- FIX: Block ALL non-prison events when player is in jail
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isIncarcerated = state.InJail or flags.in_prison or flags.incarcerated
	
	if isIncarcerated then
		-- CRITICAL FIX #DYNAMIC-2: Use safe helpers - event fields can be functions!
		-- Check if this is a prison-specific event (allowed while incarcerated)
		local eventId = safeGetLower(event.id, state)
		local eventCategory = safeGetLower(event.category, state)
		local eventTitle = safeGetLower(event.title, state)
		
		-- Events explicitly marked as prison events are allowed
		if event.isPrisonEvent or event.allowInPrison then
			-- This event is explicitly allowed in prison, let it through
		-- Events with prison-related IDs or categories are allowed
		elseif eventId:find("prison") or eventId:find("jail") or eventId:find("inmate") 
			or eventId:find("warden") or eventId:find("parole") or eventId:find("cell")
			or eventId:find("sentence") or eventId:find("locked_up") or eventId:find("behind_bars")
			or eventCategory == "prison" or eventCategory == "jail" or eventCategory == "incarceration"
			or eventTitle:find("prison") or eventTitle:find("jail") then
			-- Prison-related event, allow it
		-- Events about family visiting or letter from family while in prison
		elseif eventId:find("family_visit") or eventId:find("letter_from") then
			-- Allow family interaction events even in prison
		-- Health events can happen in prison (getting sick, etc.)
		elseif eventId:find("health_decline") or eventId:find("sick") or eventId:find("medical")
			or eventCategory == "health" then
			-- Health can deteriorate in prison
		-- Death events should still work in prison
		elseif eventId:find("death") or event.isDeath then
			-- Death events pass through
		else
			-- ALL OTHER EVENTS ARE BLOCKED WHILE IN PRISON!
			-- This prevents identity_theft, home_invasion, mugged, community events, etc.
			return false
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #5/#14: PREMIUM GAMEPASS EVENT FILTERING
	-- Events marked as premium-only MUST check for gamepass ownership!
	-- Without this, players without gamepasses could get royalty/mafia/celebrity events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: CHECK event.requiresGamepass AT EVENT LEVEL
	-- This is DIFFERENT from isRoyalOnly/isMafiaOnly/isCelebrityOnly!
	-- event.requiresGamepass = "ROYALTY" means the player needs the gamepass but does
	-- NOT need to already BE royalty. This is used for "wish fulfillment" events where
	-- a player with the gamepass can BECOME royalty through romance, inheritance, etc.
	-- 
	-- Examples:
	-- - premium_wish_royalty_encounter: Player with ROYALTY gamepass meets royalty
	-- - premium_wish_mafia_approach: Player with MAFIA gamepass gets recruited
	-- - premium_wish_fame_discovery: Player with CELEBRITY gamepass gets discovered
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.requiresGamepass then
		local gamepassKey = event.requiresGamepass
		local gamepassOwnership = state.GamepassOwnership or {}
		
		-- Map gamepass keys to flag names
		local gamepassToFlag = {
			GOD_MODE = "god_mode_gamepass",
			MAFIA = "mafia_gamepass",
			CELEBRITY = "celebrity_gamepass",
			ROYALTY = "royalty_gamepass",
			SUPERHERO = "superhero_gamepass",
			TIME_MACHINE = "time_machine_gamepass",
			BOSS_MODE = "boss_mode_gamepass",
			BITIZENSHIP = "bitizen",
		}
		
		local flagName = gamepassToFlag[gamepassKey]
		local ownsGamepass = false
		
		-- Check GamepassOwnership table first (most reliable)
		if gamepassOwnership[gamepassKey:lower()] or gamepassOwnership[gamepassKey] then
			ownsGamepass = true
		end
		
		-- Then check flags
		if not ownsGamepass and flagName then
			ownsGamepass = flags[flagName] == true
		end
		
		if not ownsGamepass then
			return false -- Player doesn't own required gamepass for this event
		end
		
		-- NOTE: If event has BOTH requiresGamepass AND isRoyalOnly/isMafiaOnly/etc,
		-- the stricter checks below will also apply. requiresGamepass alone only
		-- checks ownership, not whether the player is IN that premium feature.
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #61-63: STRICT PREMIUM EVENT FILTERING
	-- Premium events should ONLY trigger for players who have BOTH:
	-- 1. The gamepass ownership
	-- 2. Actually started that premium feature (joined mob, born royal, etc.)
	-- Without this, players could randomly get royal events even if they didn't choose royal!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- ROYALTY events require Royalty gamepass AND actually being royalty
	if event.isRoyalOnly then
		if not flags.royalty_gamepass then
			return false -- Must own Royalty gamepass
		end
		-- CRITICAL FIX #62: Must actually BE royalty, not just own gamepass
		-- CRITICAL FIX: Check all possible royal flags for consistency
		local isActuallyRoyal = flags.is_royalty or flags.royal_birth or flags.born_royal or flags.is_royal
			or (state.RoyalState and state.RoyalState.isRoyal)
		if not isActuallyRoyal then
			return false -- Must have chosen royal at birth or became royal somehow
		end
	end
	
	-- CRITICAL FIX #17: Also check events with "royal" in their ID or category
	-- Even if isRoyalOnly isn't explicitly set, royal-themed events need the check
	local eventId = event.id and event.id:lower() or ""
	local eventCategory = event.category and event.category:lower() or ""
	local isRoyalThemed = eventId:find("royal") or eventId:find("throne") or eventId:find("palace") 
		or eventId:find("kingdom") or eventId:find("monarch") or eventId:find("prince") or eventId:find("princess")
		or eventCategory == "royalty" or eventCategory == "royal"
	
	if isRoyalThemed and not event.isRoyalOnly then
		-- CRITICAL FIX: Skip this check for "wish fulfillment" events that have requiresGamepass
		-- These are events where the player can BECOME royalty (via romance, inheritance, etc.)
		-- The gamepass check above already verified they own ROYALTY gamepass
		-- Examples: premium_wish_royalty_encounter, premium_wish_royal_proposal
		local isWishFulfillmentEvent = event.requiresGamepass ~= nil
		
		if not isWishFulfillmentEvent then
			-- This is a royal-themed event without explicit isRoyalOnly flag
			-- Still require player to actually be royalty
			-- CRITICAL FIX: Check all possible royal flags for consistency
			local isActuallyRoyal = flags.is_royalty or flags.royal_birth or flags.born_royal or flags.is_royal
				or (state.RoyalState and state.RoyalState.isRoyal)
			if not isActuallyRoyal then
				return false -- Block royal-themed events for non-royals
			end
		else
			-- Wish fulfillment events - but check if player made a DIFFERENT wish!
			-- CRITICAL FIX: If player wished for mafia/celebrity, don't show royalty events
			local primaryWish = flags.primary_wish_type
			if primaryWish and primaryWish ~= "royalty" then
				return false -- Player wished for a different premium path
			end
		end
	end
	
	-- MAFIA events require Mafia gamepass AND being in the mob
	if event.isMafiaOnly then
		if not flags.mafia_gamepass then
			return false -- Must own Mafia gamepass
		end
		
		-- CRITICAL FIX #61/#63: Check if this is an "approach" event vs "member" event
		-- Approach events (mafia_approach) should trigger for gamepass owners who AREN'T in mob yet
		-- All OTHER mafia events require actually being in the mob
		-- CRITICAL FIX: Nil-safe string.find - ensure event.id is a string
		local eventId = (event.id and type(event.id) == "string") and event.id or ""
		local isApproachEvent = eventId ~= "" and (
			string.find(eventId, "approach") or 
			string.find(eventId, "recruit") or
			string.find(eventId, "offer_to_join")
		)
		
		if not isApproachEvent then
			-- Regular mafia events - MUST be in the mob
			local isInMob = flags.in_mob or (state.MobState and state.MobState.inMob)
			if not isInMob then
				return false -- Must have joined a crime family first
			end
		else
			-- Approach events - should NOT trigger if already in mob
			local isInMob = flags.in_mob or (state.MobState and state.MobState.inMob)
			if isInMob then
				return false -- Already in mob, don't recruit again
			end
			
			-- CRITICAL FIX: If player made a different premium wish (royalty/celebrity),
			-- don't show mafia approach events unless they explicitly chose mafia path
			local primaryWish = flags.primary_wish_type
			if primaryWish and primaryWish ~= "mafia" then
				return false -- Player wished for a different premium path
			end
		end
	end
	
	-- CELEBRITY events require Celebrity gamepass AND having a fame career
	if event.isCelebrityOnly then
		if not flags.celebrity_gamepass then
			return false -- Must own Celebrity gamepass
		end
		-- CRITICAL FIX #69: Must actually have a fame career to get career events
		-- General fame events (paparazzi, fans) just need some fame
		local rawCareerPath = state.FameState and state.FameState.careerPath
		local playerCareerPath = (type(rawCareerPath) == "string") and rawCareerPath or nil
		local hasActiveFameCareer = flags.fame_career or flags.career_actor 
			or flags.career_musician or flags.career_influencer or flags.career_athlete
			or playerCareerPath
		local hasFame = (state.Fame or 0) >= 20
		
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #USER-1: Career-specific events MUST match player's career path!
		-- This prevents streamer events from firing for rappers and vice versa
		-- e.g., "Tournament Victory" should ONLY fire for streamers, NOT rappers
		-- ═══════════════════════════════════════════════════════════════════════════════
		if event.careerPath then
			-- Event requires a specific career path - player must have THAT path
			if not playerCareerPath then
				return false -- Event needs a career path, player doesn't have one
			end
			if playerCareerPath ~= event.careerPath then
				return false -- Player's career path doesn't match event's required path
			end
		elseif not hasActiveFameCareer and not hasFame then
			-- Check if this is a "discovery" event (entering celebrity path)
			-- These should be blocked if player chose a different premium wish
			-- CRITICAL FIX: Nil-safe string.find
			local eventIdStr = (event.id and type(event.id) == "string") and event.id or ""
			local isDiscoveryEvent = eventIdStr ~= "" and (
				string.find(eventIdStr, "discover") or 
				string.find(eventIdStr, "talent") or
				string.find(eventIdStr, "famous")
			)
			
			if isDiscoveryEvent then
				-- CRITICAL FIX: Block if player made a different premium wish
				local primaryWish = flags.primary_wish_type
				if primaryWish and primaryWish ~= "celebrity" then
					return false -- Player wished for a different premium path
				end
			else
				return false -- Need either career or natural fame
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: FAME EVENTS (free for all fame career holders)
	-- User feedback: "Story paths don't do much" - free players couldn't get fame events!
	-- isFameEvent events work for ANYONE pursuing fame, not just Celebrity gamepass owners
	-- This enables influencer/streamer paths (which are FREE) to get fame-related events
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.isFameEvent then
		-- Check if player is pursuing fame through ANY means
		local isPursuingFame = flags.pursuing_fame or flags.pursuing_streaming 
			or flags.content_creator or flags.streamer or flags.influencer
			or flags.broadcaster or flags.youtube_started or flags.tiktok_active
		
		-- Check if player has a fame career (influencer/streamer/etc)
		local hasFameCareer = false
		if state.CurrentJob then
			local jobId = (state.CurrentJob.id or ""):lower()
			local jobCategory = (state.CurrentJob.category or ""):lower()
			hasFameCareer = jobCategory == "entertainment" or jobCategory == "esports"
				or jobId:find("influencer") or jobId:find("streamer") 
				or jobId:find("content") or jobId:find("creator")
				or jobId:find("gamer") or state.CurrentJob.isFameCareer
		end
		
		-- Check FameState
		local hasFameState = state.FameState and (
			state.FameState.pursuing or 
			state.FameState.careerPath or 
			(state.FameState.socialFollowers or 0) > 0
		)
		
		-- Must have SOME indication of fame pursuit
		if not isPursuingFame and not hasFameCareer and not hasFameState then
			return false -- Not pursuing fame at all
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #646-650: ROYAL LIFESTYLE BLOCKING
	-- Royals have completely different experiences than commoners!
	-- User complaint: "IM ROYALTY BUT GETTING NORMAL ELEMENTARY SCHOOL AND LIFE ASSESSMENT EVENTS"
	-- MASSIVELY expanded list of events that royals should NOT see
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isRoyal_ = isRoyal(state)
	
	if isRoyal_ then
		-- If this event is specifically FOR royals, allow it!
		if event.isRoyalOnly or event.isRoyalEducation or event.isRoyalEvent then
			-- Royal event - explicitly allow it
		else
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: MASSIVELY EXPANDED list of "commoner" events royals should NOT see
			-- User complaint: "THE ROYALTY BARELY CHANGES STUFF BRUH"
			-- Royals have private tutors, security, chauffeurs, servants, palaces, etc.
			-- ═══════════════════════════════════════════════════════════════════════════════
			local normalLifeEventIds = {
				-- ALL School/Education events (royals have private tutors at palace)
				"starting_school", "first_day_school", "elementary_start", "middle_school_start",
				"high_school_start", "public_school", "first_grade", "kindergarten",
				"school_bully", "homework_help", "cafeteria", "school_detention",
				"school_play", "school_dance", "school_suspension", "normal_education",
				"public_education", "regular_school", "school_registration",
				"preschool_start", "preschool", "kindergarten_simple", "elementary",
				"school_picture", "school_field_trip", "school_lunch", "school_project",
				"sick_day_school", "school_nurse", "class_clown", "school_bus",
				"new_school", "school_talent", "spelling_bee", "show_and_tell",
				"science_fair", "group_project", "recess", "playground",
				-- CRITICAL FIX: Block generic graduation for royalty - they get royal_graduation!
				-- User bug: "IM ROYALTY AND IT SAYS HIGH SCHOOL GRADUATION BLABLA"
				"high_school_graduation",
				-- Block sweet sixteen for royalty - they get royal_sixteenth_birthday instead
				"sweet_sixteen",
				-- Childhood events that are for "normal" kids
				"lemonade_stand", "paper_route", "babysitting_job", "mowing_lawns",
				"allowance", "chores", "pocket_money", "garage_sale",
				-- Life assessment events (royals have different life milestones)
				"life_assessment", "approaching_30", "quarter_life_crisis", "midlife_reflection",
				"life_crossroads", "turning_30", "turning_40", "dirty_thirty",
				"late_20s_life", "late_20s_health", "health_wake_up",
				-- Driving events (royals have chauffeurs and get royal_drivers_training)
				"learning_to_drive", "driver_ed", "first_drive", "parking_disaster",
				"driving_test", "car_accident_minor", "road_rage", "speeding_ticket",
				"first_car", "used_car", "car_payment", "car_broke_down",
				-- CRITICAL FIX: Block generic driver's license events for royalty
				"driving_license", "drivers_license", "dmv_visit", "license_renewal",
				-- Job hunting (royals don't need normal jobs)
				"job_interview", "job_search", "unemployment", "fired", "laid_off",
				"first_job", "part_time", "minimum_wage", "fast_food",
				"retail_job", "office_job", "temp_job", "internship_unpaid",
				"coworker_drama", "workplace_gossip", "slacking_coworker",
				"boss_yelling", "overtime", "promotion_denied", "work_stress",
				-- Housing struggles (royals have palaces)
				"eviction", "rent_due", "homeless", "apartment_hunting", "roommate",
				"first_apartment", "landlord", "moving_out", "rent_increase",
				"studio_apartment", "shared_bathroom", "noisy_neighbors",
				-- Money struggles (royals are wealthy from birth)
				"financial_crisis", "broke", "debt_collector", "payday_loan",
				"bounced_check", "overdraft", "credit_card_debt", "bill_overdue",
				"student_loan", "asking_parents_money", "pawn_shop",
				-- CRITICAL FIX: Added more money-related events royalty shouldn't see
				"adult_side_gig_opportunity", "adult_side_hustle", "side_gig", "side_hustle",
				"adult_unexpected_bill", "unexpected_expense", "surprise_expense",
				"adult_financial_emergency", "financial_emergency", "money_trouble",
				"gig_economy", "delivery_driver", "uber_driver",
				-- CRITICAL FIX: Student loans - royalty has treasury-funded education!
				"adult_student_loans", "student_loan", "loan_payment", "debt_collector",
				-- CRITICAL FIX: Salary negotiation - royalty doesn't need to negotiate for money!
				"adult_salary_negotiation", "salary_negotiation", "asking_for_raise",
				-- CRITICAL FIX: Career hunting - royalty has royal duties, not job hunts!
				"adult_career_choice", "career_choice", "career_crossroads",
				"adult_job_interview", "adult_first_apartment",
				-- Public transport (royals have private transport)
				"public_transit", "bus_ride", "subway", "commute", "carpool",
				-- Dating app / regular dating (royals have arranged meetings, galas, etc.)
				"dating_app", "online_dating", "tinder", "blind_date",
				"speed_dating", "singles_bar", "meet_cute",
				-- Street crime (royals have security)
				"mugged", "pickpocket", "car_stolen", "home_burglary",
				-- Everyday mundane (royals have staff for this)
				"grocery_shopping", "laundromat", "doing_laundry", "cooking_dinner",
				"cleaning_house", "mowing_lawn", "taking_trash", "diy_repair",
				-- CRITICAL FIX #ROYAL-11: More commoner events that royalty shouldn't see
				-- Milestone moving out (royalty lives in palace)
				"milestone_moving_out", "young_adult_move_out", "young_adult_first_apartment",
				-- Regular teen/young adult experiences
				"teen_first_job_offer", "teen_car_purchase_dream", "teen_part_time",
				-- College financial struggles (royalty has treasury-funded education)
				"college_financial_aid", "fafsa", "college_loans", "work_study",
			}
			
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Safely get event ID and title (handle functions!)
			-- Error was: "attempt to index function with 'lower'"
			-- Some events have dynamic id/title/category as functions, must handle that!
			-- ═══════════════════════════════════════════════════════════════════════════════
			local eventId = ""
			if event.id then
				if type(event.id) == "string" then
					eventId = event.id:lower()
				elseif type(event.id) == "function" then
					local success, result = pcall(event.id, state)
					if success and type(result) == "string" then
						eventId = result:lower()
					end
				end
			end
			
			local eventTitle = ""
			if event.title then
				if type(event.title) == "string" then
					eventTitle = event.title:lower()
				elseif type(event.title) == "function" then
					local success, result = pcall(event.title, state)
					if success and type(result) == "string" then
						eventTitle = result:lower()
					end
				end
			end
			
			-- Check if this is a "normal life" event by ID
			for _, normalId in ipairs(normalLifeEventIds) do
				if eventId:find(normalId) then
					return false -- Royals don't experience commoner life events!
				end
			end
			
			-- CRITICAL FIX: Also block by event category/tags (safely handle functions!)
			if event.category then
				local cat = ""
				if type(event.category) == "string" then
					cat = event.category:lower()
				elseif type(event.category) == "function" then
					local success, result = pcall(event.category, state)
					if success and type(result) == "string" then
						cat = result:lower()
					end
				end
				if cat == "school" or cat == "public_school" or cat == "normal_school" then
					return false -- Block all school-category events for royalty
				end
			end
			
			-- CRITICAL FIX: Block events with school tags for royalty (safely!)
			if event.tags and type(event.tags) == "table" then
				for _, tag in ipairs(event.tags) do
					local t = ""
					if type(tag) == "string" then
						t = tag:lower()
					end
					if t == "school" or t == "public_school" or t == "classroom" or t == "cafeteria" then
						-- Check if it's a royal school variant
						if not event.isRoyalEducation and not eventId:find("royal") then
							return false -- Block school-tagged events for royalty
						end
					end
				end
			end
			
			-- CRITICAL FIX #648: Also check for generic school tags
			if (event.isPublicSchool or event.isNormalSchool) and not event.isRoyalEducation then
				return false -- Block any explicitly public school events
			end
			
			-- CRITICAL FIX #649: Check education type requirements
			if event.requiresEducationType then
				local eduType = event.requiresEducationType:lower()
				if eduType == "public" or eduType == "normal" or eduType == "public_school" then
					return false -- Royals don't have public school education
				end
			end
			
			-- CRITICAL FIX: Block events that are obviously for commoners
			if event.isCommonerEvent or event.isWorkingClass then
				return false
			end
		end
		-- CRITICAL FIX #650: Royal events are boosted in weight calculation
	end
	
	-- CRITICAL FIX #436: Check ALL flags in conditions.requiresFlags, not just gamepass flags!
	-- This was causing events like become_boss to trigger without underboss flag,
	-- and prison_respect to trigger when not in prison!
	if event.conditions and event.conditions.requiresFlags then
		for flag, requiredValue in pairs(event.conditions.requiresFlags) do
			local playerHasFlag = flags[flag]
			
			-- If requiredValue is true, player must have the flag
			if requiredValue == true and not playerHasFlag then
				return false -- Missing required flag
			end
			
			-- If requiredValue is false, player must NOT have the flag
			if requiredValue == false and playerHasFlag then
				return false -- Has blocked flag
			end
		end
	end
	
	-- CRITICAL FIX #437: Check conditions.blockedFlags (dict format) 
	-- This is DIFFERENT from cond.blockedFlags (array format) checked below
	if event.conditions and event.conditions.blockedFlags then
		if type(event.conditions.blockedFlags) == "table" then
			-- Check if it's array format or dict format
			if #event.conditions.blockedFlags > 0 then
				-- Array format: {"flag1", "flag2"}
				for _, flag in ipairs(event.conditions.blockedFlags) do
					if flags[flag] then
						return false -- Has blocking flag
					end
				end
			else
				-- Dict format: {flag1 = true, flag2 = true}
				for flag, _ in pairs(event.conditions.blockedFlags) do
					if flags[flag] then
						return false -- Has blocking flag
					end
				end
			end
		end
	end
	
	-- CRITICAL FIX #438: Check minRank and minRespect conditions for mafia events
	if event.conditions then
		-- Check minimum mob rank
		if event.conditions.minRank then
			local mobState = state.MobState
			local currentRank = mobState and mobState.rankIndex or 0
			if currentRank < event.conditions.minRank then
				return false -- Not high enough rank
			end
		end
		
		-- Check minimum respect
		if event.conditions.minRespect then
			local mobState = state.MobState
			local currentRespect = mobState and mobState.respect or 0
			if currentRespect < event.conditions.minRespect then
				return false -- Not enough respect
			end
		end
		
		-- Check minimum heat for mafia
		if event.conditions.minHeat then
			local mobState = state.MobState
			local currentHeat = mobState and mobState.heat or 0
			if currentHeat < event.conditions.minHeat then
				return false -- Not enough heat
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MOBILE-18: Check minFame for celebrity events
	-- Events with minFame property should only trigger for players with that fame level
	-- This prevents Grammy nominations for hobbyist streamers, etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.minFame then
		local playerFame = state.Fame or 0
		if playerFame < event.minFame then
			return false -- Player doesn't have enough fame for this event
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MOBILE-19: Check minSubscribers for content creator events
	-- Events requiring certain subscriber count should be blocked for small creators
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.minSubscribers then
		local subs = (state.FameState and state.FameState.subscribers) or 0
		if subs < event.minSubscribers then
			return false -- Not enough subscribers for this event
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CAREER-PATH-1: Check careerPath for celebrity career events
	-- Events tagged with careerPath = "actor"/"musician"/"influencer" etc should ONLY
	-- fire for players actually in that career! This prevents Grammy nominations for
	-- baristas, movie premieres for janitors, etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.careerPath then
		local currentJob = state.CurrentJob
		local careerPath = event.careerPath:lower()
		local isInCareerPath = false
		
		if currentJob then
			local jobId = (currentJob.id or ""):lower()
			local jobCategory = (currentJob.category or ""):lower()
			local jobTitle = (currentJob.title or currentJob.name or ""):lower()
			
			-- Check if player's job matches the required career path
			if careerPath == "actor" then
				isInCareerPath = jobId:find("actor") or jobId:find("acting") or jobId:find("movie")
					or jobCategory == "acting" or jobCategory == "actor" or jobCategory == "entertainment"
					or jobTitle:find("actor") or jobTitle:find("actress")
			elseif careerPath == "musician" then
				isInCareerPath = jobId:find("musician") or jobId:find("singer") or jobId:find("band")
					or jobId:find("music") or jobId:find("rapper")
					or jobCategory == "music" or jobCategory == "musician" or jobCategory == "entertainment"
					or jobTitle:find("musician") or jobTitle:find("singer") or jobTitle:find("rapper")
			elseif careerPath == "influencer" then
				isInCareerPath = jobId:find("influencer") or jobId:find("content") or jobId:find("youtuber")
					or jobId:find("tiktok") or jobId:find("streamer")
					or jobCategory == "influencer" or jobCategory == "content_creator" or jobCategory == "social_media"
					or jobTitle:find("influencer") or jobTitle:find("content creator")
			elseif careerPath == "streamer" then
				isInCareerPath = jobId:find("streamer") or jobId:find("twitch") or jobId:find("gaming")
					or jobCategory == "streaming" or jobCategory == "streamer"
					or jobTitle:find("streamer")
			elseif careerPath == "rapper" then
				isInCareerPath = jobId:find("rapper") or jobId:find("hip_hop") or jobId:find("hiphop")
					or jobCategory == "rapper" or jobCategory == "music"
					or jobTitle:find("rapper")
			elseif careerPath == "athlete" then
				isInCareerPath = jobId:find("athlete") or jobId:find("sports") or jobId:find("player")
					or jobId:find("basketball") or jobId:find("football") or jobId:find("soccer")
					or jobId:find("baseball") or jobId:find("hockey")
					or jobCategory == "sports" or jobCategory == "athlete"
					or jobTitle:find("athlete") or jobTitle:find("player")
			elseif careerPath == "model" then
				isInCareerPath = jobId:find("model") or jobId:find("fashion")
					or jobCategory == "modeling" or jobCategory == "model" or jobCategory == "fashion"
					or jobTitle:find("model")
			end
		end
		
	-- Also check FameState for career path
	if not isInCareerPath and state.FameState and type(state.FameState.careerPath) == "string" then
		local fameCareer = state.FameState.careerPath:lower()
		isInCareerPath = fameCareer == careerPath or fameCareer:find(careerPath)
	end
		
		-- Also check flags for pursuing specific paths
		if not isInCareerPath and flags then
			if careerPath == "actor" then
				isInCareerPath = flags.is_actor or flags.acting_career
			elseif careerPath == "musician" then
				isInCareerPath = flags.is_musician or flags.music_career or flags.is_rapper or flags.rapper_career
			elseif careerPath == "influencer" then
				isInCareerPath = flags.is_influencer or flags.content_creator
			elseif careerPath == "streamer" then
				isInCareerPath = flags.is_streamer or flags.streaming_career
			elseif careerPath == "rapper" then
				isInCareerPath = flags.is_rapper or flags.rapper_career
			elseif careerPath == "athlete" then
				isInCareerPath = flags.is_athlete or flags.sports_career
			elseif careerPath == "model" then
				isInCareerPath = flags.is_model or flags.modeling_career
			end
		end
		
		if not isInCareerPath then
			return false -- Player is not in the required career path for this event
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #PASSION-SPORTS-3: Block sports chain events for non-athletic players
	-- If player chose coding/science/gaming passion, they shouldn't get sports events
	-- User complaint: "I chose coding but keep getting sports tryout events"
	-- ═══════════════════════════════════════════════════════════════════════════════
	local eventId = event.id or ""
	local eventCategory = event._category or event.category or ""
	local isEsportsEvent = eventCategory == "esports" or eventCategory == "gaming"
		or eventId:find("esports") or eventId:find("gaming_career") or eventId:find("streamer")
	local isSportsEvent = (not isEsportsEvent) and (eventCategory == "youth_athletics" or eventCategory == "sports"
		or eventCategory == "college_sports" or eventCategory == "athlete"
		or eventId:find("sports") or eventId:find("athletic") or eventId:find("tryout")
		or eventId:find("varsity") or eventId:find("basketball") or eventId:find("football")
		or eventId:find("soccer") or eventId:find("baseball") or eventId:find("nba")
		or eventId:find("nfl") or eventId:find("mlb"))
	
	if isSportsEvent then
		-- Check if player has explicitly opted out of sports or chose non-athletic passion
		local hasNonAthleticPassion = flags.passionate_coder or flags.passionate_scientist
			or flags.non_athletic_passion or flags.prefers_indoor_activities
		local hasOptedOutSports = flags.hates_sports or flags.sports_avoidance
			or flags.declined_sports or flags.prefers_non_sports
		local hasAthleticInterest = flags.likes_sports or flags.athletic_talent
			or flags.passionate_athlete or flags.sports_interest or flags.athletic_kid
		
		-- Block sports events if player has non-athletic passion and never showed sports interest
		if (hasNonAthleticPassion or hasOptedOutSports) and not hasAthleticInterest then
			return false -- Player chose non-athletic path, block sports chain events
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #USER-XXL: Check minStage/maxStage for career-specific events
	-- Events like "XXL Freshman" have minStage = 3, meaning you need to be at career
	-- stage 3 (hot rapper level) before this event can trigger. Without this check,
	-- underground rappers would get XXL Freshman nominations!
	-- User reported: "IT SAID XXL FRESHMAN BUT I WASNT EVEN FAMOUS"
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.minStage or event.maxStage then
		local playerStage = 1  -- Default to stage 1 (lowest)
		
		-- Get player's current career stage from FameState
		if state.FameState and state.FameState.currentStage then
			playerStage = state.FameState.currentStage
		end
		
		-- Check minimum stage requirement
		local minStage = event.minStage or 1
		local maxStage = event.maxStage or 999
		
		if playerStage < minStage then
			return false -- Player hasn't reached the required career stage
		end
		
		if playerStage > maxStage then
			return false -- Player is past the maximum stage for this event
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #5: Critically ill/dying players shouldn't get fun events
	-- Only allow health-related, medical, or high-priority events for very sick players
	-- This prevents the weird situation of getting "Travel Opportunity!" while dying
	-- ═══════════════════════════════════════════════════════════════════════════════
	local health = (state.Stats and state.Stats.Health) or state.Health or 50
	if health <= 15 then
		-- Player is critically ill - only allow relevant events
		local eventCategory = event._category or event.category or ""
		local eventId = event.id or ""
		local allowedWhileDying = event.allowedWhileDying
			or event.priority == "high"
			or event.isMilestone
			or eventCategory == "health"
			or eventCategory == "medical"
			or eventCategory == "death"
			or string.find(eventId, "health")
			or string.find(eventId, "illness")
			or string.find(eventId, "death")
			or string.find(eventId, "hospital")
			or string.find(eventId, "doctor")
		
		if not allowedWhileDying then
			return false -- Don't show random events to dying players
		end
	end
	
	-- Flatten conditions if present (some events use conditions.minAge instead of minAge)
	local cond = event.conditions or {}
	local minAge = event.minAge or cond.minAge
	local maxAge = event.maxAge or cond.maxAge
	
	-- INCARCERATION CHECK: Handled by comprehensive prison filter at L1074+
	-- (checks InJail, in_prison, incarcerated flags; allows health/death/family/prison events)
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- HOSPITALIZATION CHECK - CRITICAL FIX
	-- Players in the hospital cannot do normal activities, only medical/recovery events
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if flags.hospitalized then
		local eventCategory = event._category or event.category or ""
		-- CRITICAL FIX: Ensure event.id is a valid string before using string.find
		local eventIdStr = (event.id and type(event.id) == "string") and event.id or ""
		local allowedInHospital = event.allowedInHospital
			or eventCategory == "medical"
			or eventCategory == "recovery"
			or (eventIdStr ~= "" and (
				string.find(eventIdStr, "hospital")
				or string.find(eventIdStr, "recovery")
				or string.find(eventIdStr, "medical")
				or string.find(eventIdStr, "health")
				or string.find(eventIdStr, "injury")
			))
		
		if not allowedInHospital then
			return false -- Block this event - player is hospitalized
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- SEASONAL DATE CHECK
	-- Only allow seasonal events during their real-world time window
	-- ═══════════════════════════════════════════════════════════════════════════════
	local eventCategory = event._category or event.category or ""
	if eventCategory == "seasonal" then
		local eventTags = event.tags or {}
		local tagSet = {}
		for _, t in ipairs(eventTags) do tagSet[t] = true end

		local currentMonth = tonumber(os.date("*t").month)

		local seasonMatch = false
		-- Christmas / winter holidays: Nov-Dec
		if tagSet["holiday"] or tagSet["winter"] or tagSet["storm"] then
			seasonMatch = (currentMonth >= 11 or currentMonth <= 1)
		-- New Year: Dec-Jan
		elseif tagSet["new_year"] then
			seasonMatch = (currentMonth == 12 or currentMonth == 1)
		-- Valentine's: Jan-Feb
		elseif tagSet["valentines"] then
			seasonMatch = (currentMonth >= 1 and currentMonth <= 2)
		-- Spring (Easter, allergies, cleaning): Mar-May
		elseif tagSet["spring"] or tagSet["easter"] or tagSet["allergies"] then
			seasonMatch = (currentMonth >= 3 and currentMonth <= 5)
		-- Summer (vacation, heat, July 4th): Jun-Aug
		elseif tagSet["summer"] or tagSet["july_4th"] or tagSet["patriotic"] or tagSet["heat"] then
			seasonMatch = (currentMonth >= 6 and currentMonth <= 8)
		-- Halloween / fall: Sep-Oct
		elseif tagSet["halloween"] or tagSet["spooky"] or tagSet["fall"] or tagSet["autumn"] then
			seasonMatch = (currentMonth >= 9 and currentMonth <= 10)
		-- Thanksgiving: Nov
		elseif tagSet["thanksgiving"] or tagSet["gratitude"] then
			seasonMatch = (currentMonth >= 10 and currentMonth <= 11)
		else
			-- Birthday/anniversary events and unknown tags are always valid
			seasonMatch = true
		end

		if not seasonMatch then
			return false
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- BASIC CHECKS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Age range check (check both event.minAge/maxAge and conditions.minAge/maxAge)
	if minAge and age < minAge then return false end
	if maxAge and age > maxAge then return false end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Enforce ageBand restrictions!
	-- Many events set ageBand but it was NEVER enforced, letting kids get adult events
	-- like stock investing, bankruptcy, etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local ageBand = event.ageBand
	if ageBand and ageBand ~= "any" then
		if ageBand == "child" then
			if age > 12 then return false end
		elseif ageBand == "teen" then
			if age < 13 or age > 17 then return false end
		elseif ageBand == "adult" then
			if age < 18 then return false end
		elseif ageBand == "senior" then
			if age < 65 then return false end
		elseif ageBand == "young_adult" then
			if age < 18 or age > 35 then return false end
		elseif ageBand == "middle_age" then
			if age < 35 or age > 64 then return false end
		end
	end
	
	-- One-time event already completed
	if event.oneTime and history.completed[event.id] then
		trackRejection(event.id, "oneTime already completed")
		return false
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #712-715: BALANCED COOLDOWN & VARIETY SYSTEM
	-- Cooldowns prevent immediate repetition while still allowing variety
	-- CRITICAL FIX #513: LOOSENED cooldowns for MORE event variety!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- ════════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: BALANCED cooldowns to prevent events from firing too frequently
	-- User feedback: "Random events popping up at wrong times" - cooldowns were too low!
	-- ════════════════════════════════════════════════════════════════════════════════
	local cooldown = event.cooldown or 2  -- BALANCED: Default cooldown now 2 (was 1, too low)

	-- Childhood/teen cooldowns - more events in formative years but not overwhelming
	local eventCategory = event._category or event.category or ""
	if eventCategory == "childhood" or eventCategory == "teen" then
		cooldown = event.cooldown or 2 -- Balanced variety in formative years
	end

	-- Random event cooldowns - prevent random events from spamming
	if eventCategory == "random" then
		cooldown = event.cooldown or 3 -- Random events should be more spaced out!
	end

	-- Career events cooldown - careers can be active but not overwhelming
	if eventCategory:find("career") then
		cooldown = event.cooldown or 2 -- Career events balanced
	end
	
	local lastAge = history.lastOccurrence[event.id]
	if lastAge and (age - lastAge) < cooldown then
		trackRejection(event.id, "cooldown not met (last=" .. lastAge .. ", current=" .. age .. ", cooldown=" .. cooldown .. ")")
		return false
	end
	
	-- CRITICAL FIX #727: MASSIVELY increased max occurrences for WAY more variety! (was 6, now 15)
	local occurCount = history.occurrences[event.id] or 0
	local maxAllowed = event.maxOccurrences or 15
	if occurCount >= maxAllowed then
		trackRejection(event.id, "maxOccurrences reached (" .. occurCount .. "/" .. maxAllowed .. ")")
		return false
	end
	
	-- NOTE: Max occurrences is now checked above in CRITICAL FIX #715
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CATEGORY-BASED COOLDOWN - Prevent spamming of similar events
	-- e.g., don't show multiple injury events in quick succession
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	local eventCategory = event.category or event._category
	if eventCategory then
		-- CRITICAL FIX #SPAM-1: Define category cooldowns (years between events of same category)
		-- User complaint: "STUFF IS GETTING SPAMMED LIKE EVENTS"
		-- This prevents the same types of events from firing back-to-back
		-- CRITICAL FIX #SPAM-3: Increased cooldowns to reduce event spam
		-- User complaint: "FIX SPAMMY LIFE EVENTS"
		local categoryCooldowns = {
			injury = 3,
			illness = 3,
			mental_health = 4,
			disaster = 5,
			crime = 3,
			social_media = 3,
			celebrity = 3,
			viral = 4,
			fame = 3,
			hater = 3,
			career_workplace = 3,
			career_office = 3,
			-- CRITICAL FIX: Fast food / service career events were spamming
			career_service = 3,   -- At least 3 years between fast food/service events (was 2)
			career_food = 3,      -- At least 3 years between food service events (was 2)
			career_retail = 3,    -- At least 3 years between retail events (was 2)
			career_entry = 3,     -- At least 3 years between entry-level job events (was 2)
			-- Other career categories
			career_tech = 4,      -- At least 4 years between tech events (was 3)
			career_medical = 4,   -- At least 4 years between medical events (was 3)
			career_science = 3,   -- At least 3 years between science/lab events
			career_military = 3,  -- At least 3 years between military events
			career_police = 3,    -- At least 3 years between police events
			career_creative = 2,  -- At least 2 years between creative career events
			career_trades = 3,    -- At least 3 years between trades events
			-- CRITICAL FIX #DEEP-1: Added more category cooldowns
			career_finance = 3,   -- At least 3 years between finance events
			career_law = 3,       -- At least 3 years between law events
			career_education = 3, -- At least 3 years between education events
			career_racing = 3,    -- At least 3 years between racing events
			career_hacker = 4,    -- At least 4 years between hacker events (was 3)
			career_gaming = 3,    -- At least 3 years between gaming/esports events (was 2)
			career_acting = 3,    -- At least 3 years between acting events (was 2)
			career_music = 3,     -- At least 3 years between music events (was 2)
			career_sports = 3,    -- At least 3 years between sports events (was 2)
			career_influencer = 3, -- At least 3 years between influencer events (was 2)
			career_streaming = 3,  -- At least 3 years between streaming events (was 2)
			-- Superhero category cooldowns
			superhero = 2,             -- At least 2 years between generic superhero events
			superhero_training = 1,    -- Training events fire yearly so progression isn't glacial
			superhero_crisis = 5,      -- At least 5 years between crisis events
			superhero_mission = 3,     -- At least 3 years between mission events
			superhero_nemesis = 4,     -- At least 4 years between nemesis events
			superhero_identity = 3,    -- At least 3 years between identity events
			superhero_corruption = 5,  -- At least 5 years between corruption temptation events
			superhero_redemption = 5,  -- At least 5 years between redemption events
			superhero_evolution = 8,   -- Power evolution is once-in-a-lifetime
			superhero_team = 3,        -- At least 3 years between team events
			superhero_world_crisis = 8, -- World crises are rare and epic
			superhero_premium = 2,     -- Premium superhero events general
			superhero_sidekick = 4,    -- Sidekick events are impactful
			superhero_government = 5,  -- Government interactions are rare
			superhero_mission_chain = 3, -- Mission chains every 3 years
			superhero_legacy = 10,     -- Legacy events are once-in-a-lifetime
			superhero_reputation = 3,  -- Reputation events every 3 years
			family = 2,
			romance = 2,
			friends = 2,
			pets = 3,
			hobbies = 2,
			travel = 3,
			financial = 3,
			legal = 4,
			housing = 3,
			homeless = 3,
			consequence = 3,
			daily = 2,
			experience = 2,
			achievement = 3,
			random = 2,
			milestones = 2,
		}
		
		local catCooldown = categoryCooldowns[eventCategory]
		if catCooldown then
			-- Check history.lastCategoryOccurrence
			history.lastCategoryOccurrence = history.lastCategoryOccurrence or {}
			local lastCatAge = history.lastCategoryOccurrence[eventCategory]
			if lastCatAge and (age - lastCatAge) < catCooldown then
				return false -- Too soon for another event of this category
			end
		end
		
		-- CRITICAL FIX #SPAM-2: Check event ID for spam-prone keywords
		-- User complaint: "YOUR LATEST POST IS EXPLODING MILLIONS OF VIEWS I GOT IT TWICE"
		local eventId = (event.id or ""):lower()
		local spamKeywords = {
			viral = 5,      -- At least 5 years between viral events
			hater = 4,      -- At least 4 years between hater events  
			first_ = 99,    -- "First X" events should be oneTime, enforce with long cooldown
			exploding = 4,  -- Explosive growth events need cooldown
			millions = 4,   -- Millions of views events need cooldown
			promotion = 5,  -- CRITICAL FIX: At least 5 years between promotion events
			promoted = 5,   -- CRITICAL FIX: At least 5 years between any promotion
			credit = 5,     -- CRITICAL FIX: At least 5 years between credit-stealing events
			toxic = 8,      -- CRITICAL FIX: At least 8 years between toxic boss/coworker events
			terrible = 8,   -- CRITICAL FIX: At least 8 years between terrible boss events
			sabotag = 8,    -- CRITICAL FIX: At least 8 years between sabotage events
			-- CRITICAL FIX: Fast food/service event keyword cooldowns
			karen = 4,      -- At least 4 years between Karen events
			rude_customer = 3, -- At least 3 years between rude customer events
			rush = 3,       -- At least 3 years between rush hour events
			tipper = 4,     -- At least 4 years between tipper events
			coworker_drama = 3, -- At least 3 years between coworker drama events
			burnout = 5,    -- At least 5 years between burnout events
			shift_lead = 99, -- Shift lead promotion is basically one-time
			escape_fast = 4, -- At least 4 years between "escape fast food" existential crises
			-- CRITICAL FIX #DEEP-2: Added MORE keyword cooldowns for common spam patterns
			jackpot = 10,    -- At least 10 years between jackpot events
			lottery = 10,    -- At least 10 years between lottery wins
			inheritance = 10, -- At least 10 years between inheritance events
			windfall = 10,   -- At least 10 years between windfall events
			layoff = 5,      -- At least 5 years between layoff events
			fired = 4,       -- At least 4 years between getting fired
			bankrupt = 10,   -- At least 10 years between bankruptcy events
			accident = 4,    -- At least 4 years between accidents
			disaster = 8,    -- At least 8 years between disasters
			robbery = 4,     -- At least 4 years between robbery events
			mugged = 5,      -- At least 5 years between mugging events
			stalker = 8,     -- At least 8 years between stalker events
			lawsuit = 6,     -- At least 6 years between lawsuits
			audit = 6,       -- At least 6 years between audit events
			scandal = 5,     -- At least 5 years between scandal events
			affair = 8,      -- At least 8 years between affair events
			divorce = 10,    -- At least 10 years between divorce events
			propose = 5,     -- At least 5 years between proposal events (shouldn't spam)
			wedding = 10,    -- At least 10 years between wedding events
			pregnant = 3,    -- At least 3 years between pregnancy events
			baby = 3,        -- At least 3 years between baby events
			illness = 3,     -- At least 3 years between illness events
			disease = 4,     -- At least 4 years between disease events
			surgery = 5,     -- At least 5 years between surgery events
			hospital = 4,    -- At least 4 years between hospital events
			paparazzi = 3,   -- At least 3 years between paparazzi events
			stalker_fan = 5, -- At least 5 years between stalker fan events
			award = 4,       -- At least 4 years between award events
			nomination = 3,  -- At least 3 years between nomination events
		}
		
		for keyword, keywordCooldown in pairs(spamKeywords) do
			if eventId:find(keyword) then
				history.lastCategoryOccurrence = history.lastCategoryOccurrence or {}
				local keywordKey = "keyword_" .. keyword
				local lastKeywordAge = history.lastCategoryOccurrence[keywordKey]
				if lastKeywordAge and (age - lastKeywordAge) < keywordCooldown then
					return false -- Too soon for another event with this keyword
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- FLAG REQUIREMENTS - Check player's life flags
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if event.requiresFlags then
		for flag, requiredValue in pairs(event.requiresFlags) do
			local playerHasFlag = flags[flag]
			
			if requiredValue == true and not playerHasFlag then
				return false -- Missing required flag
			end
			
			if requiredValue == false and playerHasFlag then
				return false -- Has blocked flag
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Support requiresAnyFlags - player must have AT LEAST ONE of these flags
	-- User complaint: "BIG AUDITION popping up when I never did any acting!"
	-- Events like fame_audition have requiresAnyFlags = { talent_acting = true, ... }
	-- but this wasn't being checked! Player needs at least ONE talent flag.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.requiresAnyFlags then
		local hasAnyFlag = false
		for flag, requiredValue in pairs(event.requiresAnyFlags) do
			if requiredValue == true and flags[flag] then
				hasAnyFlag = true
				break
			end
		end
		if not hasAnyFlag then
			return false -- Player doesn't have ANY of the required flags
		end
	end
	
	-- Support old "conditions.requiredFlags" format (array of flag names)
	if cond.requiredFlags then
		for _, flag in ipairs(cond.requiredFlags) do
			if not flags[flag] then
				return false
			end
		end
	end
	
	-- CRITICAL FIX #479: Handle blockedByFlags as both array AND dictionary format
	if event.blockedByFlags then
		if #event.blockedByFlags > 0 then
			-- Array format: { "in_prison", "incarcerated" }
			for _, flag in ipairs(event.blockedByFlags) do
				if flags[flag] then
					return false -- Has blocking flag
				end
			end
		else
			-- Dictionary format: { in_prison = true }
			for flag, _ in pairs(event.blockedByFlags) do
				if flags[flag] then
					return false -- Has blocking flag
				end
			end
		end
	end
	
	-- CRITICAL FIX #PREMIUM-1: Also check event.blockedFlags (not just blockedByFlags!)
	-- Many events like premium wishes, mafia events, and royalty events use blockedFlags
	-- at the top level instead of blockedByFlags. This was causing blocked events to still fire!
	if event.blockedFlags then
		if type(event.blockedFlags) == "table" then
			if #event.blockedFlags > 0 then
				-- Array format: { "married", "is_royalty" }
				for _, flag in ipairs(event.blockedFlags) do
					if flags[flag] then
						return false -- Has blocking flag
					end
				end
			else
				-- Dictionary format: { married = true, is_royalty = true }
				for flag, blockValue in pairs(event.blockedFlags) do
					if blockValue == true and flags[flag] then
						return false -- Has blocking flag
					end
				end
			end
		end
	end
	
	-- Support old "conditions.blockedFlags" format (array of flag names)
	if cond.blockedFlags then
		for _, flag in ipairs(cond.blockedFlags) do
			if flags[flag] then
				return false
			end
		end
	end
	
	-- Support old "requiresNoJob" field (same as blockedByFlags = {employed})
	-- CRITICAL FIX: Check ALL job indicators to prevent job events for employed players
	if event.requiresNoJob then
		if state.CurrentJob then
			return false -- Has a current job
		end
		if flags.employed or flags.has_job or flags.has_teen_job then
			return false -- Has employment flags
		end
		-- Also check for tech/coding jobs that aren't tracked via flags
		if flags.coder or flags.tech_experience or flags.hacker_experience then
			return false -- Has tech job experience
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- STAT REQUIREMENTS - Check player's stats
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if event.requiresStats then
		local stats = state.Stats or state
		for stat, requirement in pairs(event.requiresStats) do
			local value = stats[stat] or state[stat] or 50
			
			if type(requirement) == "number" then
				if value < requirement then return false end
			elseif type(requirement) == "table" then
				if requirement.min and value < requirement.min then return false end
				if requirement.max and value > requirement.max then return false end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- JOB/CAREER REQUIREMENTS - No career events if unemployed or retired!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- CRITICAL FIX #QUIT-1: Events in career categories AUTOMATICALLY require a job
	-- User complaint: "WHEN I QUIT IM STILL GETTING THE CARDS FOR JOBS I QUIT"
	-- Events with category starting with "career_" should not trigger without a job
	-- CRITICAL FIX #DYNAMIC-3: Use safe helpers - these fields CAN be functions!
	local eventCategory = safeGetLower(event.category or event._category, state)
	local eventId = safeGetLower(event.id, state)
	local eventTitle = safeGetLower(event.title, state)
	
	-- CRITICAL FIX #QUIT-2: MUCH more comprehensive career event detection
	-- Check if this is a career-related event that should require a job
	local isCareerEvent = eventCategory:find("^career_") or eventCategory == "career" or eventCategory == "job"
		or eventId:find("_job_") or eventId:find("job_") or eventId:find("_job$")
		or eventId:find("work_") or eventId:find("_work_") or eventId:find("workplace")
		or eventId:find("promotion_") or eventId:find("_promotion")
		or eventId:find("coworker_") or eventId:find("_coworker")
		or eventId:find("boss_") or eventId:find("_boss") or eventId:find("manager")
		or eventId:find("office_") or eventId:find("_office")
		or eventId:find("salary") or eventId:find("raise") or eventId:find("fired")
		or eventId:find("layoff") or eventId:find("overtime") or eventId:find("performance")
		or eventId:find("meeting") or eventId:find("deadline") or eventId:find("project")
		or eventId:find("client_") or eventId:find("corporate")
		or eventId:find("employee") or eventId:find("colleague")
		or eventId:find("shift_") or eventId:find("workload")
		or eventId:find("career_") or eventId:find("_career")
		-- Also check title for common job-related words
		or eventTitle:find("at work") or eventTitle:find("your job") or eventTitle:find("your boss")
		or eventTitle:find("coworker") or eventTitle:find("colleague") or eventTitle:find("office ")
		or eventTitle:find("workplace") or eventTitle:find("promotion") or eventTitle:find("salary")
		or eventTitle:find("performance review") or eventTitle:find("manager")
	
	-- Automatically require job for career events
	if isCareerEvent and not event.allowUnemployed then
		if not state.CurrentJob then
			return false -- Career events require a job
		end
		-- Check if player was just fired/quit (CurrentJob might be nil but flags still set)
		if flags.retired or flags.just_quit or flags.just_fired then
			return false -- Don't trigger career events right after leaving job
		end
		-- CRITICAL FIX: Also check if player is in prison
		if flags.in_prison or flags.incarcerated or state.InJail then
			return false -- Can't work from prison
		end
	end
	
	if event.requiresJob then
		if not state.CurrentJob then
			return false -- MUST have a job
		end
		-- CRITICAL FIX: Also block if player is retired (even if CurrentJob wasn't cleared)
		if flags.retired then
			return false -- Retired players shouldn't get job events
		end
		-- CRITICAL FIX #2: Players in prison can't have work events!
		-- Even if they technically still have a "job", they can't go to work from prison
		if flags.in_prison or flags.incarcerated or state.InJail then
			return false -- Can't work from prison
		end
	end
	
	if event.requiresNoJob then
		if state.CurrentJob then
			return false -- MUST NOT have a job
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #JOBID-1: Check requiresJobId for job-specific events!
	-- User bug: "IT SAYS ETHICAL DILEMMA BOSS WANTS YOU TO TELL A CUSTOMER THEIR 
	-- TRANSMISSION IS SHOT IM LEGIT A FAST FOOD WORKER??"
	-- Events like mechanic_scam_customer need to check if player is actually a mechanic!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.requiresJobId then
		if not state.CurrentJob then
			return false -- Need a job
		end
		local playerJobId = (state.CurrentJob.id or ""):lower()
		local allowedJobIds = event.requiresJobId
		
		-- Support both string and array
		if type(allowedJobIds) == "string" then
			if playerJobId ~= allowedJobIds:lower() then
				return false -- Job ID doesn't match
			end
		elseif type(allowedJobIds) == "table" then
			local jobMatch = false
			for _, allowedId in ipairs(allowedJobIds) do
				if playerJobId == allowedId:lower() or playerJobId:find(allowedId:lower()) then
					jobMatch = true
					break
				end
			end
			if not jobMatch then
				return false -- Job ID not in allowed list
			end
		end
	end
	
	if event.requiresJobCategory then
		if not state.CurrentJob then
			return false
		end
		local jobCat = (state.CurrentJob.category or state.CurrentJob.Category or ""):lower()
		local jobId = (state.CurrentJob.id or ""):lower()
		
		-- CRITICAL FIX #504: Support both string and array for requiresJobCategory
		-- Entertainment careers (rapper, musician, actor, etc.) should NOT get corporate events
		local allowedCategories = event.requiresJobCategory
		if type(allowedCategories) == "string" then
			-- Single category string
			if jobCat ~= allowedCategories:lower() then
				return false
			end
		elseif type(allowedCategories) == "table" then
			-- Array of allowed categories
			local categoryMatch = false
			for _, allowedCat in ipairs(allowedCategories) do
				if jobCat == allowedCat:lower() then
					categoryMatch = true
					break
				end
			end
			if not categoryMatch then
				return false -- Job category not in allowed list
			end
		end
	end
	
	-- CRITICAL FIX #505: Block corporate events for entertainment careers
	-- Rappers, musicians, actors, etc. should NOT get "CEO email" events
	if event.requiresJob and state.CurrentJob then
		local jobCat = (state.CurrentJob.category or state.CurrentJob.Category or ""):lower()
		local jobId = (state.CurrentJob.id or ""):lower()
		
		-- Check if this is an entertainment career
		local isEntertainment = jobCat == "entertainment" or jobCat == "creative" or jobCat == "music"
			or jobId:find("rapper") or jobId:find("musician") or jobId:find("actor")
			or jobId:find("influencer") or jobId:find("youtuber") or jobId:find("streamer")
			or jobId:find("singer") or jobId:find("artist") or jobId:find("celebrity")
		
		-- Block corporate-specific events for entertainment careers
		local eventId = event.id or ""
		local isCorporateEvent = eventId:find("layoff") or eventId:find("fired_for_cause")
			or eventId:find("toxic_coworker") or eventId:find("ceo_") or eventId:find("hr_")
			or eventId:find("office_") or eventId:find("corporate")
		
		if isEntertainment and isCorporateEvent then
			return false -- Entertainment careers don't get corporate events
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Block career-specific events for players NOT in that career!
	-- User bug: "RANDOM CARDS POPPIN UP AND IM NOT EVEN IN THOSE JOBS"
	-- Career events should ONLY fire for players actually in that career!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local eventCategory = event.category or event._category or ""
	local eventId = event.id or ""
	
	-- Define career-specific categories and their required job patterns
	local careerSpecificCategories = {
		-- CRITICAL FIX: More specific military patterns - "officer" alone matched Loan Officer, Parole Officer, etc.
		career_military = { "military", "enlisted", "sergeant", "colonel", "general", "army", "navy", "marines", "air_force", "soldier", "corporal", "lieutenant", "private_", "major_", "warrant_officer", "coast_guard" },
		career_medical = { "medical", "doctor", "nurse", "surgeon", "physician", "dentist", "therapist", "hospital", "clinic", "healthcare" },
		career_education = { "education", "teacher", "professor", "principal", "dean", "instructor", "tutor", "school" },
		career_tech = { "tech", "software", "developer", "programmer", "engineer", "it_", "data", "cyber", "web" },
		career_finance = { "finance", "bank", "invest", "accountant", "analyst", "trader", "broker", "cfo", "financial" },
		career_police = { "police", "cop", "detective", "officer", "sheriff", "law_enforcement", "fbi", "cia", "agent" },
		career_sports = { "sport", "athlete", "player", "coach", "basketball", "football", "soccer", "baseball", "hockey", "tennis", "golf" },
		career_gaming = { "game", "gamer", "esport", "streamer", "pro_gamer", "twitch" },
		career_acting = { "actor", "actress", "acting", "movie", "film", "hollywood", "theater", "theatre", "tv_star" },
		career_racing = { "racing", "racer", "driver", "formula", "nascar", "motorsport" },
		career_hacker = { "hacker", "hack", "cyber_criminal", "black_hat" },
		career_coach = { "coach", "coaching", "trainer", "manager_sports" },
		career_trades = { "trade", "plumber", "electrician", "mechanic", "carpenter", "construction", "hvac", "welder", "ironworker", "diesel", "wind_turbine" },
		career_service = { "service", "fast_food", "retail", "cashier", "server", "waiter", "bartender", "barista", "chef", "cook", "sous_chef", "culinary", "kitchen" },
		career_science = { "science", "scientist", "research", "lab", "chemistry", "biology", "physics", "aerospace", "astronaut", "space" },
		career_office = { "office", "corporate", "admin", "secretary", "receptionist", "clerk", "manager", "consultant" },
		career_creative = { "creative", "artist", "designer", "photographer", "writer", "author", "journalist", "architect" },
		career_aviation = { "pilot", "aviation", "flight", "airline", "captain" },
		career_agriculture = { "farm", "agriculture", "ranch", "harvest", "crop" },
		career_real_estate = { "real_estate", "realty", "broker", "property_developer" },
		career_music = { "music", "musician", "singer", "rapper", "dj", "producer", "band", "rock_star" },
		career_mafia = { "mafia", "mob", "crime_boss", "gangster", "organized_crime" },
		career_intelligence = { "intelligence", "spy", "agent", "cia", "fbi", "secret_service" },
	}
	
	-- Check if this is a career-specific event
	for careerCat, jobPatterns in pairs(careerSpecificCategories) do
		if eventCategory == careerCat or eventId:find(careerCat:gsub("career_", "")) then
			-- This is a career-specific event - check if player is in this career!
			if state.CurrentJob then
				local playerJobId = (state.CurrentJob.id or ""):lower()
				local playerJobCat = (state.CurrentJob.category or ""):lower()
				
				local jobMatch = false
				for _, pattern in ipairs(jobPatterns) do
					if playerJobId:find(pattern) or playerJobCat:find(pattern) then
						jobMatch = true
						break
					end
				end
				
				-- ═══════════════════════════════════════════════════════════════════════════════
				-- CRITICAL FIX #536: If no match AND event requires job, ALWAYS block it!
				-- OLD BUG: Was allowing events through if they had eligibility functions,
				-- but eligibility functions could error or not check job properly.
				-- User complaint: "Military ball showing when I'm not in military"
				-- Now: requiresJob is STRICT - if job doesn't match category, block!
				-- ═══════════════════════════════════════════════════════════════════════════════
				if not jobMatch and event.requiresJob then
					return false -- Player is not in the required career!
				end
			else
				-- No job but career event requires job
				if event.requiresJob then
					return false
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Block job-specific events based on event ID keywords
	-- Events with keywords like "mechanic_", "teacher_", "doctor_" should only fire for those jobs
	-- ═══════════════════════════════════════════════════════════════════════════════
	local jobKeywords = {
		["mechanic_"] = { "mechanic", "auto", "garage" },
		["teacher_"] = { "teacher", "education", "school", "professor" },
		["doctor_"] = { "doctor", "medical", "hospital", "physician" },
		["nurse_"] = { "nurse", "medical", "hospital", "healthcare" },
		["lawyer_"] = { "lawyer", "attorney", "legal", "law_firm" },
		["cop_"] = { "police", "cop", "detective", "officer" },
		["soldier_"] = { "military", "soldier", "army", "marine" },
		["chef_"] = { "chef", "cook", "restaurant", "kitchen" },
		["pilot_"] = { "pilot", "aviation", "airline", "flight" },
		["plumber_"] = { "plumber", "plumbing", "trades" },
		["electrician_"] = { "electrician", "electrical", "trades" },
		["athlete_"] = { "athlete", "sports", "player", "basketball", "football" },
		["actor_"] = { "actor", "actress", "acting", "hollywood" },
		["gamer_"] = { "gamer", "esports", "streamer", "pro_gamer" },
		["rapper_"] = { "rapper", "music", "hip_hop", "artist" },
		["farmer_"] = { "farmer", "farm", "agriculture", "ranch" },
		["firefighter_"] = { "firefighter", "fire_department", "emt" },
	}
	
	if state.CurrentJob then
		local playerJobId = (state.CurrentJob.id or ""):lower()
		local playerJobCat = (state.CurrentJob.category or ""):lower()
		
		for keyword, allowedJobs in pairs(jobKeywords) do
			if eventId:find(keyword) then
				local jobMatch = false
				for _, allowedJob in ipairs(allowedJobs) do
					if playerJobId:find(allowedJob) or playerJobCat:find(allowedJob) then
						jobMatch = true
						break
					end
				end
				if not jobMatch then
					return false -- Event is for a different job type!
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- RELATIONSHIP REQUIREMENTS - No marriage events if single!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if event.requiresPartner then
		-- CRITICAL FIX: Check BOTH relationship table AND flags for partner status
		-- CRITICAL FIX #2: Also check for spouse (partner becomes spouse after marriage!)
		-- MINOR FIX #PARTNER-1: Also check has_spouse flag added during proper marriage!
		local hasPartnerRelation = state.Relationships and (state.Relationships.partner or state.Relationships.spouse)
		local hasPartnerFlag = state.Flags and (state.Flags.has_partner or state.Flags.has_spouse or state.Flags.dating or state.Flags.engaged or state.Flags.married)
		if not hasPartnerRelation and not hasPartnerFlag then
			return false -- MUST have a partner
		end
	end
	
	if event.requiresSingle or event.requiresNoPartner then
		local hasLivingPartner = state.Relationships
			and ((state.Relationships.partner and state.Relationships.partner.alive ~= false)
				or (state.Relationships.spouse and state.Relationships.spouse.alive ~= false))
		local hasPartnerFlag = state.Flags and (state.Flags.has_partner or state.Flags.has_spouse or state.Flags.dating or state.Flags.engaged or state.Flags.married)
		if hasLivingPartner or hasPartnerFlag then
			return false
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- EDUCATION REQUIREMENTS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if event.requiresEducation then
		local eduLevels = {
			none = 0, elementary = 1, middle_school = 2, high_school = 3,
			community = 4, associate = 4, bachelor = 5, master = 6,
			law = 7, medical = 7, doctorate = 8, phd = 8
		}
		
		local playerEdu = state.Education or "none"
		local playerLevel = eduLevels[playerEdu:lower()] or 0
		local requiredLevel = eduLevels[event.requiresEducation:lower()] or 0
		
		if playerLevel < requiredLevel then
			return false
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PREREQUISITE EVENTS - Must have completed certain events first
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if event.requiresEvents then
		for _, reqEventId in ipairs(event.requiresEvents) do
			if not history.completed[reqEventId] and (history.occurrences[reqEventId] or 0) == 0 then
				return false
			end
		end
	end
	
	if event.blockedByEvents then
		for _, blockEventId in ipairs(event.blockedByEvents) do
			if history.completed[blockEventId] or (history.occurrences[blockEventId] or 0) > 0 then
				return false
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #44-46,51: MAFIA-SPECIFIC CONDITION CHECKS
	-- Mafia events use conditions.minRank, conditions.minHeat, conditions.promotionReady
	-- These were NOT being checked, causing events to trigger for wrong rank players!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Check for mob membership requirement (CRITICAL FIX #51)
	if event.requiresMobMembership then
		local mobState = state.MobState
		if not mobState or not mobState.inMob then
			if not flags.in_mob then
				return false -- Must be in a crime family
			end
		end
	end
	
	-- Check minRank condition (CRITICAL FIX #44)
	if cond.minRank then
		local mobState = state.MobState
		local playerRank = 0
		if mobState and mobState.inMob then
			playerRank = mobState.rankIndex or mobState.rankLevel or 1
		end
		if playerRank < cond.minRank then
			return false -- Not high enough rank
		end
	end
	
	-- Check minHeat condition (CRITICAL FIX #45)
	if cond.minHeat then
		local mobState = state.MobState
		local playerHeat = 0
		if mobState then
			playerHeat = mobState.heat or 0
		end
		if playerHeat < cond.minHeat then
			return false -- Not enough heat for this event
		end
	end
	
	-- Check promotionReady condition (CRITICAL FIX #46)
	if cond.promotionReady then
		local mobState = state.MobState
		if not mobState or not mobState.inMob then
			return false -- Not in mob
		end
		-- Check if player has enough respect for next rank
		-- This requires knowledge of rank thresholds
		local respectThresholds = { 0, 100, 500, 2000, 10000 }
		local currentRank = mobState.rankIndex or 1
		local nextRank = currentRank + 1
		local nextThreshold = respectThresholds[nextRank]
		if not nextThreshold then
			return false -- Already at max rank
		end
		if (mobState.respect or 0) < nextThreshold then
			return false -- Not enough respect for promotion
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #47: CUSTOM CHECK CALLBACK - For complex event conditions
	-- Events can define conditions.customCheck as a function for advanced logic
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if cond.customCheck and type(cond.customCheck) == "function" then
		local success, result = pcall(cond.customCheck, state)
		if success then
			if result == false then
				return false -- Custom condition check failed
			end
		else
			-- CRITICAL FIX #SILENT-3: Log customCheck errors AND block the event!
			warn("[LifeEvents] cond.customCheck pcall error for event '" .. tostring(event.id) .. "':", tostring(result), "- BLOCKING event")
			return false -- Block event if customCheck errors
		end
	end
	
	-- Also support event-level customCheck for convenience
	if event.customCheck and type(event.customCheck) == "function" then
		local success, result = pcall(event.customCheck, state)
		if success then
			if result == false then
				return false -- Custom condition check failed
			end
		else
			-- CRITICAL FIX #SILENT-4: Log event.customCheck errors AND block the event!
			warn("[LifeEvents] event.customCheck pcall error for event '" .. tostring(event.id) .. "':", tostring(result), "- BLOCKING event")
			return false -- Block event if customCheck errors
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CUSTOM ELIGIBILITY FUNCTION - For complex checks (like money thresholds)
	-- CRITICAL FIX: This allows events to have custom logic beyond simple flags
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if event.eligibility and type(event.eligibility) == "function" then
		local success, result = pcall(event.eligibility, state)
		if success then
			-- CRITICAL FIX: Treat ANY falsy return (nil, false) as BLOCK!
			-- OLD BUG: Only checked for explicit `false`, but many eligibility functions
			-- return nil (e.g., string.find returns nil on no match, which is NOT false).
			-- This caused enforcer events firing for influencers, military events for
			-- civilians, etc. - any eligibility function returning nil would pass through!
			-- NOW: Only explicit `true` allows the event through. Nil = blocked.
			if not result then
				return false -- Custom eligibility check failed (nil OR false)
			end
		else
			-- ═══════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX #AAA-MEGA-5: If eligibility function ERRORS, BLOCK the event!
			-- OLD BUG: Erroring eligibility functions caused events to fire anyway
			-- This caused PR Crisis events for Movie Ushers, office events for service workers, etc.
			-- If an eligibility check can't run properly, the event should NOT fire!
			-- ═══════════════════════════════════════════════════════════════════════
			warn("[LifeEvents] eligibility function error for " .. tostring(event.id) .. ": " .. tostring(result) .. " - BLOCKING event")
			return false -- CRITICAL: Block event if eligibility function errors!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- RANDOM CHANCE - Final roll (only if all other checks pass)
	-- CRITICAL FIX #550: Significantly boosted chance for never-seen events
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if event.baseChance then
		local chance = event.baseChance
		-- CRITICAL FIX #731: GUARANTEED trigger for never-seen events (3x boost)
		if (history.occurrences[event.id] or 0) == 0 then
			chance = math.min(1, chance * 3.0)  -- CRITICAL FIX #731: Was 2x, now 3x!
		elseif (history.occurrences[event.id] or 0) == 1 then
			-- CRITICAL FIX #732: Bigger boost for events seen only once (was 1.5x, now 2x)
			chance = math.min(1, chance * 2.0)
		elseif (history.occurrences[event.id] or 0) == 2 then
			-- CRITICAL FIX #733: NEW - Boost for events seen twice
			chance = math.min(1, chance * 1.5)
		end
		if RANDOM:NextNumber() > chance then
			return false
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #HARDLOCK-1: SHOW ALL CHOICES BUT MARK UNAFFORDABLE ONES
	-- User feedback: "thats nice but now hides the choices and shuld just grey them out"
	-- Instead of hiding the event, we let it trigger and mark unaffordable choices
	-- The UI will gray them out with "(Can't Afford)" text
	-- This is better UX - players SEE the options and know what they're missing!
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- NOTE: Affordability is now checked at the UI level and choice selection level
	-- Events ALWAYS show so players see what's possible in the game
	
	return true
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- WEIGHT CALCULATION - Prioritize variety and freshness
-- ════════════════════════════════════════════════════════════════════════════════════

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #65/#66/#67: AGE-SPECIFIC MILESTONE EVENTS
-- These are events that MUST trigger at specific ages (DMV, graduation, etc.)
-- ═══════════════════════════════════════════════════════════════════════════════
-- ═══════════════════════════════════════════════════════════════════════════════
-- AGE-SPECIFIC GUARANTEED MILESTONE EVENTS
-- These events WILL trigger at specific ages (unless already triggered)
-- This ensures players don't miss important life moments like DMV, graduation, etc.
-- ═══════════════════════════════════════════════════════════════════════════════
-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #717-730: EXPANDED AGE MILESTONE EVENTS
-- More varied milestones at each age to prevent repetition
-- The system will pick ONE eligible event from the list for each age
-- ═══════════════════════════════════════════════════════════════════════════════
-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #736-740: MASSIVELY EXPANDED AGE MILESTONES
-- Each age now has 4-8 possible events to choose from
-- This dramatically reduces repetition across different lives
-- ═══════════════════════════════════════════════════════════════════════════════
local AgeMilestoneEvents = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #970: ENHANCED EARLY GAME for player retention!
	-- First 10 minutes (ages 0-5) MUST be exciting to hook players!
	-- Added new viral, superpower, adventure, and talent discovery events
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- BABY/TODDLER (0-4) - MASSIVELY EXPANDED for variety!
	-- CRITICAL FIX #VARIETY-MEGA: 20+ events per age = way less repetition!
	-- ═══════════════════════════════════════════════════════════════════════════════
	[0] = { 
		-- Birth & first moments - CLEANED UP!
		-- CRITICAL FIX #ROYAL-STAGE-0: Royal events FIRST for ages 0!
		-- CRITICAL FIX #DUPE-AGE0: Removed events that shouldn't happen at birth (first_word/steps are age 1)
		"royal_birth_announcement", "royal_christening", "royal_nursery_life",
		"baby_first_smile", "baby_first_laugh", "newborn_checkup", 
		"first_photo", "naming_ceremony", "baby_personality_emerging", "baby_doctor_visit",
		"baby_sleep_schedule", "baby_crawling",
		"baby_secret_power", "baby_celebrity_encounter", "baby_discovered_talent",
		-- NEW: Cleaned (removed baby_first_word/steps - those are age 1 milestones, not birth!)
		"baby_meeting_grandparents", "baby_first_bath", "baby_sleeping_through_night", 
		"baby_rolling_over", "baby_hiccups"
	},
	[1] = { 
		-- Age 1: Walking, talking, exploring - CLEANED UP DUPLICATES!
		-- CRITICAL FIX #ROYAL-STAGE-1: Royal events for age 1!
		-- CRITICAL FIX #DUPE-AGE1: Removed duplicate content (first_words=baby_first_word, first_steps=baby_first_steps)
		"royal_first_steps", "royal_potty_training", "royal_nursery_life",
		"royal_christening", "first_words", "first_steps", "baby_first_food", "baby_teething_pain", 
		"first_birthday", "walk_talk_milestone", "baby_discovered_talent", "baby_laugh_attack",
		"baby_sibling_arrival", "baby_doctor_visit", "baby_sleep_schedule", "baby_crawling",
		"baby_secret_power", "baby_celebrity_encounter",
		"toddler_first_friend", "toddler_first_drawing", "toddler_favorite_food", "toddler_first_music",
		"toddler_pet_encounter", "toddler_magical_friend", "toddler_treasure_hunt",
		-- NEW: Cleaned duplicates (removed baby_first_word=first_words, baby_first_steps=first_steps, toddler_pet_bond=toddler_pet_encounter)
		"baby_meeting_grandparents", "baby_first_bath", "baby_sleeping_through_night",
		"baby_rolling_over", "baby_hiccups"
	},
	[2] = { 
		-- Age 2: Terrible twos, independence - CLEANED UP DUPLICATES!
		-- CRITICAL FIX #ROYAL-STAGE-2: Royal events for age 2!
		-- CRITICAL FIX #DUPE-AGE2: Removed duplicate content events (potty/tantrum/art appeared multiple times)
		"royal_potty_training", "royal_toddler_tantrum",
		"toddler_potty_training", "toddler_tantrum", "toddler_language_explosion", "terrible_twos", 
		"playground_adventure", "toddler_big_choice", "toddler_picky_eater",
		"toddler_favorite_toy", "toddler_separation_anxiety", "toddler_first_haircut",
		"toddler_sibling_reaction", "toddler_night_terror", "toddler_art_creation",
		"toddler_playground_adventure", "toddler_pet_encounter", "toddler_helping_chores", "toddler_water_play",
		"toddler_independence", "toddler_color_learning", -- CRITICAL FIX: Removed toddler_counting_milestone (duplicate of counting_fingers)
		"toddler_bedtime_routine", "toddler_afraid_of_dark", "toddler_learning_abc", "toddler_lost_in_store",
		"toddler_making_friends", "toddler_bath_time_fun",
		-- NEW: Added more variety (removed duplicate potty_milestone, invisible_companion=imaginary_friend, temper_tantrum=tantrum, drawing_masterpiece=art_creation)
		"toddler_hiding_game", "toddler_mud_puddle", "toddler_fridge_raid", "toddler_copying_adult", "toddler_pet_bond"
	},
	[3] = { 
		-- Age 3: Preschool prep, imagination - CLEANED UP DUPLICATES!
		-- CRITICAL FIX #ROYAL-STAGE-3: Royal events for age 3!
		-- CRITICAL FIX #DUPE-AGE3: Removed duplicate content (imaginary_friend appeared 2x, sharing 2x, tantrum 2x)
		"royal_learning_to_read", "royal_palace_exploration", "royal_toddler_tantrum",
		"first_public_appearance", "preschool_start", "imaginary_friend", "toddler_fear_dark", 
		"first_pet_encounter", "bedtime_stories", "princess_prince_phase",
		"toddler_sibling_moment", "toddler_learning_shapes", "toddler_playground_slide", "toddler_broken_toy",
		"toddler_first_joke", "toddler_dress_up", "sharing_is_hard", "toddler_messy_eating",
		"toddler_question_phase", "toddler_best_friend_forever", "toddler_sleep_problems", "toddler_outdoor_discovery",
		"toddler_tantrum_public", "preschool_show_and_tell", "naptime_rebellion", "potty_accident",
		"best_friend_fight", "superhero_phase", "learning_abcs", "counting_fingers",
		"toddler_superhero_moment", "toddler_magic_discovery", "child_building_blocks", "child_role_playing",
		-- NEW: Cleaned duplicates (removed toddler_imaginary_friend=imaginary_friend, toddler_sharing_lesson=sharing_is_hard)
		"toddler_hiding_game", "toddler_mud_puddle", "toddler_fridge_raid", "toddler_copying_adult",
		"preschool_best_painter", "preschool_line_leader", "preschool_new_kid", "preschool_bug_discovery", "preschool_playground_fall"
	},
	[4] = { 
		-- Age 4: Pre-K, social skills - CLEANED UP DUPLICATES!
		-- CRITICAL FIX #ROYAL-STAGE-4: Royal events for age 4!
		-- CRITICAL FIX #DUPE-AGE4: Removed duplicate content (potty at age 4 when already happened at 2-3, haircut dupes, tantrum dupes)
		"royal_learning_to_read", "royal_palace_exploration", "royal_media_debut",
		"toddler_curiosity_incident", "toddler_sibling_dynamics", "first_playdate", 
		"learning_colors", "hide_and_seek_champion", "child_superpower_discovery", "preschool_first_day",
		"toddler_birthday_party", "classmate_birthday", "art_project", "lunchbox_disaster", "snack_time_drama",
		"public_tantrum", "first_day_crying", "ran_to_class_late", "preschool_show_and_tell_day",
		"preschool_music_class", "playground_champion", "playground_bully_encounter", "toddler_meeting_new_pet",
		"learned_numbers", "playground_friend",
		"kindergarten_simple", "toddler_animal_encounter", "child_imaginary_world", "child_bedtime_routine",
		-- NEW: Cleaned duplicates (removed potty_training=should happen earlier, temper_tantrum_public=public_tantrum, first_haircut=toddler_first_haircut at age 2, toddler_picky_eater=appeared at age 2)
		"preschool_best_painter", "preschool_line_leader", "preschool_new_kid", "preschool_bug_discovery", 
		"preschool_playground_fall", "toddler_hiding_game", "toddler_mud_puddle", "toddler_copying_adult"
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- EARLY CHILDHOOD (5-8) - School and discovery - MASSIVELY EXPANDED!
	-- ═══════════════════════════════════════════════════════════════════════════════
	[5] = { 
		-- Age 5: Kindergarten, new world - CLEANED UP DUPLICATES!
		-- CRITICAL FIX #ROYAL-STAGE-5: Royal events for age 5!
		-- CRITICAL FIX #DUPE-AGE5: Removed duplicate content (lost_first_tooth=losing_tooth, reading_discovery=learning_to_read, kindergarten_simple duplicate)
		"royal_losing_tooth", "royal_first_bike", "royal_media_debut", "royal_palace_exploration",
		"first_day_kindergarten", "royal_education_choice", "stage_transition_child", "child_reading_discovery", 
		"losing_tooth", "first_homework", "making_friends", "child_adventure_call",
		"learned_bike", "school_bully", "class_pet", "playground_accident",
		"lost_in_store", "new_baby_sibling", "childhood_sports_choice", "piano_lessons", "sleepover_first",
		"show_and_tell", "treehouse_adventure", "swimming_lessons", "holiday_excitement",
		"dentist_visit", "learning_to_read", "learned_numbers", "playground_friend", "childhood_birthday_celebration",
		"school_picture_day", "field_trip", "learned_tie_shoes", "chore_introduction",
		-- NEW: Cleaned duplicates (removed lost_first_tooth=losing_tooth, reading_discovery=learning_to_read, learning_alphabet=learning_to_read, kindergarten_simple=already at age 4, first_day_anxiety=first_day_kindergarten)
		"school_lunch_trade", "school_reading_award", "school_pencil_collection", "school_class_hamster",
		"school_recess_game", "school_show_and_tell_epic", "school_fire_drill", "school_library_day",
		"preschool_new_kid", "preschool_bug_discovery", "school_substitute_teacher"
	},
	[6] = { 
		-- Age 6: First grade, friendships - CLEANED UP DUPLICATES!
		-- CRITICAL FIX #ROYAL-STAGE-6: Royal events for age 6!
		-- CRITICAL FIX #DUPE-AGE6: Removed duplicate content (learning_to_read at age 5, sharing_lesson at age 3, loose_tooth duplicates)
		"royal_losing_tooth", "royal_first_bike", "royal_passion_discovery", "royal_education_choice",
		"first_day_school", "first_best_friend", "child_show_and_tell", "child_music_lesson", "elementary_adventure", 
		"playground_king", "premium_career_day_dream", "child_adventure_call", "school_lunch",
		"class_project_partner", "sick_day_school", "homework_struggle", "recess_choices", "new_sibling_adjustment",
		"art_class_project", "school_nurse_visit", "classroom_disruption", "caught_curse_word", "childhood_fear",
		"making_up_stories", "childhood_collection", "caught_picking_nose",
		"childhood_school_photo_day", "childhood_recess_drama", "childhood_birthday_party",
		"child_first_lie", "child_homework_habits", "child_sick_day_real", "child_nature_discovery", "child_creativity_expression",
		-- NEW: Cleaned duplicates (removed learning_to_read=at age 5, sharing_lesson=at age 3, childhood_loose_tooth/first_loose_tooth_eating=losing_tooth at age 5)
		"school_lunch_trade", "school_reading_award", "school_pencil_collection", "school_class_hamster",
		"school_recess_game", "school_show_and_tell_epic", "school_mystery_lunch", "school_substitute_teacher",
		"school_fire_drill", "school_library_day"
	},
	[7] = { 
		-- Age 7: Growing confidence - CLEANED UP DUPLICATES!
		-- CRITICAL FIX #ROYAL-STAGE-7: Royal events for age 7!
		-- CRITICAL FIX #DUPE-AGE7: Removed duplicate content (3 versions of first crush!, talent_show duplicates, etc)
		"royal_passion_discovery", "royal_first_bike", "royal_charity_visit",
		"child_playground_adventure", "child_sports_tryout", "sports_talent_discovered", "child_allowance_lesson", 
		"science_project", "school_play", "summer_reading", "premium_magic_wish", 
		"child_superpower_discovery", "discovered_passion", "science_fair", "summer_camp", "pet_encounter",
		"first_crush", "allowance_decision", "scary_movie", "talent_show", "spelling_bee", "caught_lying",
		"video_game_discovery", "bad_dream", "broken_favorite_toy", "caught_in_rain",
		"childhood_summer_camp", "childhood_pet_want", "childhood_school_play",
		"childhood_music_lessons", "childhood_science_experiment", "childhood_teacher_favorite",
		-- NEW: Cleaned duplicates (removed first_crush_maybe=first_crush, childhood_first_crush=first_crush, childhood_talent_show=talent_show, childhood_allowance=allowance_decision)
		"school_lunch_trade", "school_reading_award", "school_class_hamster", "school_recess_game",
		"school_mystery_lunch", "school_substitute_teacher", "school_fire_drill", "school_library_day"
	},
	[8] = { 
		-- Age 8: Independence growing - 45+ options!
		-- CRITICAL FIX #ROYAL-STAGE-8: Royal events for age 8!
		"royal_friends", "royal_charity_visit", "royal_passion_discovery", "royal_pony_lessons",
		"learning_to_ride_bike", "child_video_games_discovery", "sports_first_competition", "child_summer_camp", 
		"sleepover_first", "collector_hobby", "tree_climbing", "neighborhood_explorer", "premium_dream_big",
		"learned_ride_scooter", "childhood_sports_tryout", "childhood_sleepover", "childhood_reading_discovery",
		"childhood_chores", "childhood_scary_movie", "childhood_cooking_attempt", "childhood_field_trip",
		"childhood_video_game_addiction", "sports_interest_growing", "child_playground_accident_serious",
		"child_first_pet_responsibility", "child_school_fight", "child_money_lesson", "child_sibling_rivalry_intense",
		"child_stranger_danger", "child_achievement_academic", "child_first_award", "child_first_concert",
		"child_learning_instrument_progress", "child_superhero_phase", "child_cooking_with_parent", "child_secret_spot",
		-- NEW: Added more variety!
		"school_lunch_trade", "school_reading_award", "school_pencil_collection", "school_class_hamster",
		"school_recess_game", "school_mystery_lunch", "school_substitute_teacher", "school_fire_drill", "school_library_day"
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- LATE CHILDHOOD (9-12) - Growing up - MASSIVELY EXPANDED!
	-- ═══════════════════════════════════════════════════════════════════════════════
	[9] = { 
		-- Age 9: Pre-teen awakening - 30+ options!
		"discovered_passion", "child_first_crush", "hobby_discovery", "sports_interest_growing", 
		"sports_burnout_warning", "best_friend_forever", "school_award", "family_vacation", "premium_dream_big",
		"child_video_game_obsession", "child_promise_to_friend", "child_saved_animal", "child_standing_up_to_bully",
		"child_big_lie", "child_talent_discovered", "school_copy_homework", "school_classmate_hits_you",
		"school_teacher_accuses", "school_bathroom_incident", "school_rumor_spreading", "school_cafeteria_incident",
		"school_group_project", "school_caught_passing_notes", "child_moving_houses", "child_new_school",
		"child_test_cheating_dilemma", "child_embarrassing_moment", "child_grades_slipping", "child_religion_question",
		"childhood_sick_day", "child_family_crisis"
	},
	[10] = { 
		-- Age 10: Double digits, growing up - 30+ options!
		"talent_show", "double_digits", "school_competition", "first_cell_phone", "sleepover_party", 
		"childhood_ending", "growing_independence", "premium_dream_big", "sports_first_competition",
		"sports_talent_discovered", "first_crush", "video_game_discovery", "spelling_bee", "science_fair",
		"school_play", "summer_camp", "child_first_pet_responsibility", "child_school_fight", "child_money_lesson",
		"child_homework_habits", "child_sibling_rivalry_intense", "child_achievement_academic", "child_first_award",
		"child_first_concert", "child_learning_instrument_progress", "child_cooking_with_parent",
		"child_standing_up_to_bully", "child_talent_discovered", "school_group_project", "child_grades_slipping"
	},
	[11] = { 
		-- Age 11: Middle school prep - 25+ options!
		"middle_school_start", "royal_summer_vacation", "friend_group_changes", "sports_scholarship_talk", 
		"new_interests", "voice_changing", "growth_spurt", "independence_growing", "child_moving_houses",
		"child_new_school", "child_embarrassing_moment", "child_test_cheating_dilemma", "school_rumor_spreading",
		"school_cafeteria_incident", "child_big_lie", "school_classmate_hits_you", "school_bathroom_incident",
		"sports_interest_growing", "sports_burnout_warning", "child_video_game_obsession", "child_promise_to_friend",
		"child_saved_animal", "child_talent_discovered", "child_family_crisis", "childhood_first_crush"
	},
	[12] = { 
		-- Age 12: Teen transition - 25+ options!
		"elementary_graduation", "growing_up_fast", "teen_transition", "sports_scholarship_talk", 
		"first_dance", "mature_conversations", "childhood_goodbye", "middle_school_life", "child_first_crush",
		"sports_first_competition", "first_crush", "video_game_discovery", "child_new_school",
		"child_embarrassing_moment", "school_rumor_spreading", "school_group_project", "child_grades_slipping",
		"child_standing_up_to_bully", "child_talent_discovered", "child_family_crisis", "sports_talent_discovered",
		"voice_changing", "growth_spurt", "child_religion_question", "school_caught_passing_notes"
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- EARLY TEEN (13-15) - Identity formation - MASSIVELY EXPANDED!
	-- ═══════════════════════════════════════════════════════════════════════════════
	[13] = { 
		-- Age 13: Teen awakening - 40+ options!
		"stage_transition_teen", "teen_social_media", "talent_discovery", "teen_social_media_debut", 
		"first_crush_serious", "style_change", "friend_drama", "teen_self_questioning", "teen_friend_group_change",
		"teen_popularity_contest", "teen_clique_pressure", "teen_online_life", "teen_viral_post",
		"teen_acne", "teen_embarrassing_moment", "teen_bedroom_privacy", "teen_weekend_plans",
		"teen_phone_drama", "teen_fashion_sense", "teen_social_media_start", "teen_identity",
		"teen_hobby_discovery", "teen_music_taste", "teen_fashion_evolution", "teen_sibling_dynamic",
		"teen_anxiety_episode", "teen_parent_fight", "teen_sibling_relationship_teen", "teen_family_secret",
		"teen_sports_tryouts", "teen_artistic_expression", "teen_gaming_serious", "teen_reading_habit"
	},
	[14] = { 
		-- Age 14: High school prep - 40+ options!
		"class_selection", "teen_study_habits", "teen_friend_drama", "teen_sports_varsity", 
		"first_relationship", "high_school_prep", "rebel_phase", "identity_question", "teen_relationship_stages",
		"teen_heartbreak", "teen_dating_app_secret", "teen_grade_pressure_overload", "teen_college_prep",
		"teen_risky_party_invite", "teen_sneaking_out", "teen_substance_pressure", "teen_self_esteem_crisis",
		"teen_crush_confession", "teen_social_media_drama", "teen_parent_conflict", "teen_bullying_witness",
		"teen_internet_argument", "teen_late_night_studying", "teen_dating_drama", "teen_caught_sneaking",
		"teen_secret_party", "teen_unexpected_friendship", "teen_cheating_request", "teen_locker_room_confrontation",
		"teen_party_invitation", "teen_teacher_conflict", "teen_random_act_kindness", "teen_fitness_journey"
	},
	[15] = { 
		-- Age 15: Almost driving - 40+ options!
		"learning_to_drive", "teen_part_time_job_decision", "teen_sports_college_scout", "teen_future_planning", 
		"sweet_fifteen", "independence_push", "career_dream", "first_car_dream", "teen_learning_drive",
		"teen_prom_drama", "teen_standardized_test", "teen_extracurricular_overload", "teen_scholarship_opportunity",
		"teen_driving_reckless", "teen_shoplifting_dare", "teen_depression_warning", "teen_therapy_decision",
		"teen_part_time_struggle", "teen_essay_contest", "teen_car_purchase_dream", "teen_band_start",
		"teen_first_kiss", "teen_college_rejection", "teen_volunteer_impact", "teen_sports_injury",
		"teen_house_party", "teen_ap_classes", "teen_talent_discovered", "teen_first_real_relationship",
		"teen_school_competition_win", "teen_defining_moment", "teen_mentor_figure", "teen_cooking_skills"
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- LATE TEEN (16-18) - Major milestones - MASSIVELY EXPANDED!
	-- ═══════════════════════════════════════════════════════════════════════════════
	[16] = { 
		-- Age 16: Sweet sixteen - 40+ options!
		"driving_license", "teen_first_job", "prom_invite", "teen_sports_state_championship", 
		"teen_sports_injury_setback", "fame_audition", "teen_first_heartbreak", "sweet_sixteen", 
		"car_obsession", "college_prep", "premium_turning_point", "teen_drivers_license",
		"teen_messages_leaked", "teen_viral_moment", "teen_secret_revealed", "teen_viral_video",
		"teen_social_media_explosion", "teen_caught_skipping", "teen_internet_rabbit_hole",
		"teen_existential_crisis", "teen_unexpected_talent", "teen_school_project_partner",
		"teen_crush_drama", "teen_new_hobby_discovery", "teen_school_dance", "teen_sibling_rivalry",
		"teen_identity_exploration", "teen_summer_job", "teen_academic_pressure", "teen_social_media_fame",
		"teen_first_job_experience", "teen_money_management", "teen_entrepreneurship", "teen_coding_project"
	},
	[17] = { 
		-- Age 17: Senior year - 40+ options!
		"high_school_graduation", "prom_invite", "teen_sports_college_scout", "teen_sports_state_championship", 
		"senior_year", "college_applications", "last_summer", "farewell_friends", "adult_soon", "premium_turning_point",
		"teen_senioritis", "teen_identity_crisis", "teen_peer_pressure_party", "teen_talent_discovery",
		"teen_guidance_opportunity", "teen_creative_project", "teen_friendship_drama", "teen_future_dreams",
		"teen_volunteering", "teen_mortifying_moment", "teen_college_pressure", "teen_online_gaming",
		"teen_family_argument", "teen_summer_plans", "teen_first_job_interview", "teen_online_drama_explosion",
		"teen_college_application_stress", "teen_social_circle_shift", "teen_athletic_injury", "teen_internet_famous",
		"teen_self_discovery_journey", "teen_mental_health", "teen_car_dreams", "teen_gaming_tournament"
	},
	[18] = { 
		-- Age 18: Legal adult - 40+ options!
		"turning_18", "high_school_graduation", "moving_out", "young_adult_move_out", "coming_of_age_ball", 
		"young_adult_adulting_struggle", "legal_adult", "vote_first_time", "premium_life_crossroads", 
		"college_basketball_scholarship", "college_football_scholarship", "teen_rebellion_phase",
		"teen_future_career_thoughts", "teen_romantic_devastation", "teen_school_stress_overload",
		"teen_online_friends", "teen_body_image", "teen_senioritis", "teen_first_date",
		"teen_laundry_disaster", "teen_independence_moment", "teen_music_performance",
		"teen_filmed_viral", "teen_band_gig", "teen_first_job_offer", "teen_anxiety_attack", 
		"teen_acne_struggle", "teen_college_rejection", "teen_family_move"
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- YOUNG ADULT (19-24) - Independence and discovery - MASSIVELY EXPANDED!
	-- ═══════════════════════════════════════════════════════════════════════════════
	[19] = { 
		-- Age 19: College life - 25+ options!
		-- CRITICAL FIX: Removed non-existent events (new_city_life, first_roommate) and duplicates
		"college_experience", "young_adult_first_apartment", "adult_leaving_home", "adult_college_experience", 
		"nba_draft_declaration", "college_heisman_race", "adult_existential_crisis_early", "adult_student_loans",
		"adult_dating_scene", "adult_career_choice", "adult_job_interview", "adult_health_checkup",
		"adult_fitness_goal", "adult_mental_health_adult", "adult_friendship_evolution", "adult_social_event",
		"adult_networking", "adult_hobby_discovery", "adult_quarter_life_crisis", "adult_first_apartment"
	},
	[20] = { 
		-- Age 20: Twenties begin - 30+ options!
		-- CRITICAL FIX: Removed non-existent events (twenties_begin, identity_crisis_light, new_decade_new_me)
		"young_adult_fitness_resolution", "young_adult_financial_habits", "adult_college_experience",
		"adult_existential_crisis_early", "adult_student_loans", "nba_draft_declaration", "college_heisman_race",
		"adult_dating_scene", "adult_serious_relationship", "adult_relationship_challenges", "adult_breakup",
		"adult_side_hustle", "adult_financial_emergency", "adult_investment_opportunity", "adult_tax_situation",
		"adult_salary_negotiation", "adult_networking_event", "adult_side_gig_opportunity", "adult_friendship_fade",
		"adult_social_comparison", "adult_burnout", "adult_new_hobby", "adult_dating_apps", "adult_imposter_syndrome"
	},
	[21] = { 
		-- Age 21: Legal adult - 30+ options!
		-- CRITICAL FIX: Removed non-existent/TOS-violating events
		"royal_military_service", "adult_leaving_home", "adult_dating_scene", "adult_job_interview", 
		"nba_draft_declaration", "nfl_draft_declaration", "adult_college_experience",
		"adult_career_crossroads", "adult_health_scare", "adult_viral_fame", "adult_mentor_opportunity",
		"adult_existential_thoughts", "adult_reunion", "adult_random_kindness", "adult_tech_burnout",
		"adult_office_politics", "adult_friend_drift", "adult_money_windfall", "adult_creative_block",
		"adult_health_wake_up", "adult_unexpected_bill", "adult_new_passion_discovery", "adult_neighbor_drama"
	},
	[22] = { 
		-- Age 22: Post-graduation - 30+ options!
		"young_adult_career_crossroads", "job_hunting", "degree_celebration", 
		"real_job_search", "career_start", "nba_draft_declaration", "nfl_draft_declaration",
		"adult_career_setback", "adult_career_peak", "adult_career_fork_decision", "adult_health_checkup_result",
		"adult_social_event_invite", "adult_career_opportunity", "adult_life_milestone_reflection",
		"adult_pet_consideration", "adult_random_encounter", "adult_unexpected_mentor", "adult_life_crossroads",
		"adult_random_opportunity", "adult_nostalgia_moment", "adult_bucket_list_item", "adult_vacation_plans"
	},
	[23] = { 
		-- Age 23: Real world - 25+ options!
		"young_adult_relationship_milestone", "first_real_job", "adult_friendship", "living_alone", "budget_reality",
		"adult_wedding_event", "adult_having_children", "adult_home_ownership", "adult_parents_aging",
		"adult_car_situation", "adult_pet_decision", "adult_neighborhood_issues", "adult_work_life_balance",
		"adult_car_shopping", "adult_salary_negotiation", "adult_investment_opportunity", "adult_side_hustle",
		"adult_networking", "adult_social_event", "adult_career_opportunity", "adult_new_hobby"
	},
	[24] = { 
		-- Age 24: Quarter life - 25+ options!
		"quarter_life_reflection", "career_established", "friendship_evolution", "serious_dating", "life_direction",
		"adult_quarter_life_crisis", "adult_midlife_crisis", "adult_career_crossroads", "adult_health_scare",
		"adult_existential_thoughts", "adult_burnout", "adult_dating_apps", "adult_imposter_syndrome",
		"adult_mentor_opportunity", "adult_reunion", "adult_tech_burnout", "adult_office_politics",
		"adult_money_windfall", "adult_creative_block", "adult_new_passion_discovery", "adult_random_encounter"
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MID-LATE 20s (25-29) - Settling into adulthood - MASSIVELY EXPANDED!
	-- ═══════════════════════════════════════════════════════════════════════════════
	[25] = { 
		-- Age 25: Quarter century - 25+ options!
		"quarter_life_crisis", "royal_engagement_pressure", "late_20s_hobby_serious", "mid_twenties_milestone", 
		"career_advancement", "relationship_pressure", "premium_life_crossroads", "premium_special_opportunity",
		"adult_quarter_life_crisis", "adult_career_crossroads", "adult_health_scare", "adult_viral_fame",
		"adult_networking_event", "adult_side_gig_opportunity", "adult_burnout", "adult_dating_apps",
		"adult_mentor_opportunity", "adult_existential_thoughts", "adult_money_windfall", "adult_new_passion_discovery"
	},
	[26] = { 
		-- Age 26: Late twenties - 20+ options!
		"late_20s_social_circle_shift", "career_plateau", "friends_marrying", "biological_clock", "life_comparison",
		"adult_serious_relationship", "adult_relationship_challenges", "adult_breakup", "adult_wedding_event",
		"adult_investment_opportunity", "adult_salary_negotiation", "adult_home_ownership", "adult_parents_aging",
		"adult_car_situation", "adult_pet_decision", "adult_work_life_balance", "adult_friend_drift"
	},
	[27] = { 
		-- Age 27: Approaching 30 - 20+ options!
		"late_20s_health_wake_up", "career_advancement", "settling_down_thoughts", "travel_urge", "achievement_review",
		"adult_health_checkup", "adult_fitness_goal", "adult_mental_health_adult", "adult_vacation_plans",
		"adult_hobby_discovery", "adult_neighborhood_issues", "adult_career_peak", "adult_side_hustle",
		"adult_financial_emergency", "adult_tax_situation", "adult_random_opportunity", "adult_bucket_list_item"
	},
	[28] = { 
		-- Age 28: Pre-30 - 20+ options!
		-- CRITICAL FIX: Removed non-existent events
		"late_20s_life_assessment", "adult_existential_crisis_early", "relationship_milestone", "adult_career_setback", "adult_fitness_goal",
		"adult_midlife_crisis", "adult_career_fork_decision", "adult_health_checkup_result", "adult_career_opportunity",
		"adult_life_milestone_reflection", "adult_pet_consideration", "adult_random_encounter", "adult_unexpected_mentor",
		"adult_life_crossroads", "adult_nostalgia_moment", "adult_having_children", "adult_existential_crisis_early"
	},
	[29] = { 
		-- Age 29: Last year of twenties - 20+ options!
		-- CRITICAL FIX: Removed non-existent events
		"quarter_life_crisis", "relationship_milestone", "late_20s_life_assessment", "adult_midlife_crisis",
		"adult_health_wake_up", "adult_unexpected_bill", "adult_neighbor_drama", "adult_social_event_invite",
		"adult_career_opportunity", "adult_reunion", "adult_creative_block", "adult_tech_burnout",
		"adult_office_politics", "adult_imposter_syndrome", "adult_new_hobby", "adult_social_comparison"
	},
	
	-- 30s-40s - Established adulthood
	-- CRITICAL FIX: Using events that actually exist
	[30] = { "turning_30", "adult_career_peak", "adult_midlife_crisis", "adult_health_checkup", "adult_wedding_event" },
	[35] = { "royal_charity_focus", "adult_career_peak", "adult_midlife_crisis", "adult_having_children", "adult_home_ownership" },
	[40] = { "adult_midlife_crisis", "adult_parents_aging", "adult_health_checkup", "adult_career_crossroads", "royal_mid_reign" },
	
	-- 50s-60s - Later adulthood  
	-- CRITICAL FIX: Using events that actually exist
	[50] = { "adult_midlife_crisis", "adult_parents_aging", "adult_health_checkup", "adult_career_peak" },
	[60] = { "adult_parents_aging", "adult_health_checkup", "adult_career_crossroads", "adult_hobby_discovery" },
	
	-- 65+ - Senior years
	-- CRITICAL FIX: Using events that actually exist
	[65] = { "adult_parents_aging", "adult_health_checkup", "adult_hobby_discovery", "adult_vacation_plans" },
	[70] = { "adult_health_checkup", "adult_hobby_discovery", "adult_nostalgia_moment" },
	[75] = { "adult_health_checkup", "adult_hobby_discovery" },
	[80] = { "adult_health_checkup" },
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #99/#100: PREMIUM MILESTONE EVENTS
-- These milestone events are for premium gamepass holders
-- ═══════════════════════════════════════════════════════════════════════════════
local PremiumMilestoneEvents = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: MASSIVELY EXPANDED Royalty milestones!
	-- User complaint: "THE ROYALTY BARELY CHANGES STUFF BRUH LIKE ENSURE ROYATLTY IN BEGINNING OF LIFE WORKS GREAT"
	-- Royals need events for EVERY age, not just a few milestone ages!
	-- These are arrays of possible events for each age - one will be randomly chosen
	-- ═══════════════════════════════════════════════════════════════════════════════
	royalty = {
		-- BABY/TODDLER (0-4) - Royal baby experiences
		[0] = { "royal_birth_announcement" },
		[1] = { "royal_christening", "royal_first_public_appearance" },
		[2] = { "toddler_tantrum", "princess_prince_phase" },
		[3] = { "first_public_appearance", "imaginary_friend" },
		[4] = { "royal_first_public_appearance", "hide_and_seek_champion" },
		-- EARLY CHILDHOOD (5-8) - Royal tutoring instead of school!
		[5] = { "royal_childhood_education_start", "royal_etiquette_lessons" },
		[6] = { "royal_tutors_childhood", "royal_etiquette_lessons" },
		[7] = { "royal_siblings_lessons", "royal_etiquette_lessons" },
		[8] = { "royal_pony_lessons", "royal_christmas_broadcast" },
		-- LATE CHILDHOOD (9-12) - Royal duties begin
		[9] = { "royal_charity_visit", "royal_christmas_broadcast" },
		[10] = { "royal_friends", "royal_media_training" },
		[11] = { "royal_media_training", "royal_christmas_broadcast" },
		[12] = { "royal_coming_of_age_prep", "royal_christmas_broadcast" },
		-- EARLY TEEN (13-15) - Royal responsibilities increase
		[13] = { "royal_first_solo_engagement", "royal_media_training" },
		[14] = { "royal_boarding_school", "royal_christmas_broadcast" },
		[15] = { "royal_drivers_training", "royal_first_solo_engagement" },
		-- LATE TEEN (16-18) - Major royal milestones
		[16] = { "royal_sixteenth_birthday", "royal_charity_patronage" },
		[17] = { "royal_gap_year_decision", "royal_christmas_broadcast" },
		[18] = { "coming_of_age_ball", "royal_military_service" },
		-- YOUNG ADULT (19-24) - Royal duties and university
		[19] = { "royal_christmas_broadcast", "royal_charity_patronage" },
		[20] = { "royal_christmas_broadcast", "royal_state_visit" },
		[21] = { "royal_military_service", "royal_charity_patronage" },
		[22] = { "royal_state_visit", "royal_charity_patronage" },
		[23] = { "royal_christmas_broadcast", "royal_charity_patronage" },
		[24] = { "royal_engagement_pressure", "royal_state_visit" },
		-- MID-LATE 20s - Settling into royal life
		[25] = { "royal_engagement_pressure", "royal_state_visit" },
		[26] = { "royal_state_visit", "royal_charity_patronage" },
		[27] = { "royal_charity_focus", "royal_christmas_broadcast" },
		[28] = { "royal_state_visit", "royal_christmas_broadcast" },
		[29] = { "royal_christmas_broadcast", "royal_charity_patronage" },
		-- 30s-40s - Established royal life
		[30] = { "royal_christmas_broadcast", "royal_state_visit" },
		[35] = { "royal_charity_focus", "royal_state_visit" },
		[40] = { "royal_christmas_broadcast", "royal_state_visit" },
		-- 50s-60s - Senior royalty
		[50] = { "silver_jubilee", "royal_state_visit" },
		[60] = { "golden_jubilee", "royal_christmas_broadcast" },
		-- 65+ - Elder royalty
		[65] = { "royal_succession_planning", "royal_christmas_broadcast" },
		[70] = { "diamond_jubilee", "royal_christmas_broadcast" },
		[75] = { "platinum_jubilee", "royal_christmas_broadcast" },
		[80] = { "royal_christmas_broadcast", "royal_state_visit" },
	},
	-- Mafia milestones (require in_mob flag)
	mafia = {
		-- These trigger based on rank/respect, not age
	},
	-- Celebrity milestones (require fame_career flag)
	celebrity = {
		[13] = "talent_discovery",
		[16] = "fame_audition",
		[21] = "first_big_break",
		[25] = "award_nomination",
		[30] = "fame_breakthrough",
		[35] = "career_peak",
		[40] = "comeback_opportunity",
		[50] = "lifetime_achievement",
	},
}

local function isAgeMilestoneEvent(eventId, age)
	local milestones = AgeMilestoneEvents[age]
	if not milestones then return false end
	for _, id in ipairs(milestones) do
		if id == eventId then return true end
	end
	return false
end

local function calculateEventWeight(event, state)
	local history = getEventHistory(state)
	-- CRITICAL FIX: Handle weight being a function (some events calculate weight dynamically)
	local baseWeight = event.weight
	if type(baseWeight) == "function" then
		local ok, result = pcall(baseWeight, state)
		baseWeight = (ok and type(result) == "number") and result or 10
	elseif type(baseWeight) ~= "number" then
		baseWeight = 10
	end
	local weight = baseWeight
	local age = state.Age or 0
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #67: MASSIVE BOOST for age-specific milestone events
	-- Events like DMV at 15-16, graduation at 17-18 should ALWAYS trigger
	-- ═══════════════════════════════════════════════════════════════════════════════
	if isAgeMilestoneEvent(event.id, age) then
		local eventOccurred = (history.occurrences[event.id] or 0) > 0
		if not eventOccurred then
			weight = weight * 8 -- Strong boost but doesn't dominate entire pool
		end
	end
	
	-- BOOST: Never-seen events get priority
	local occurCount = history.occurrences[event.id] or 0
	if occurCount == 0 then
		weight = weight * 2.5
	elseif occurCount == 1 then
		weight = weight * 1.5
	end

	-- CROSS-LIFE MEMORY: Penalize events the player saw in PREVIOUS lives
	-- so each new life feels fresh instead of replaying the same milestones.
	local crossLife = state.CrossLifeEventMemory
	if crossLife and occurCount == 0 then
		local pastCount = crossLife[event.id] or 0
		if pastCount >= 3 then
			weight = weight * 0.15
		elseif pastCount >= 2 then
			weight = weight * 0.3
		elseif pastCount >= 1 then
			weight = weight * 0.5
		end
	end

	-- BOOST: Milestone/priority events
	if event.priority == "high" or event.isMilestone then
		weight = weight * 3
	end
	
	-- BOOST: One-time events that haven't been seen yet
	if event.oneTime and occurCount == 0 then
		weight = weight * 2
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #98: PREMIUM EVENT WEIGHT BOOSTING
	-- Premium events should have higher priority for gamepass holders
	-- This ensures royal/mafia/celebrity events actually trigger
	-- ═══════════════════════════════════════════════════════════════════════════════
	local flags = state.Flags or {}
	
	-- Boost royal events for royal players
	if event.isRoyalOnly then
		if isRoyal(state) then
			weight = weight * 3 -- Triple weight for royal events when player is royal
		end
	end
	
	-- Boost mafia events for mob members
	if event.isMafiaOnly then
		local isInMob = flags.in_mob or (state.MobState and state.MobState.inMob)
		if isInMob then
			weight = weight * 3 -- Triple weight for mafia events when player is in mob
		end
	end
	
	-- Boost celebrity events for famous players
	if event.isCelebrityOnly then
		local hasFameCareer = flags.fame_career or (state.FameState and state.FameState.careerPath)
		if hasFameCareer then
			weight = weight * 3 -- Triple weight for celebrity events when player has fame career
		end
	end
	
	-- Boost president events for sitting presidents
	if flags.is_president and event.id and type(event.id) == "string" and event.id:find("^president_") then
		weight = weight * 3
	end
	
	-- CRITICAL FIX: Boost POWER-SPECIFIC superhero events over generic ones
	-- User feedback: "speed powers are boring, only generic events fire"
	-- Power-specific events (strength_power, speed_power, etc.) should be PREFERRED
	-- over generic superhero events to make each power feel unique
	if event.requiresFlags and flags.has_powers then
		local powerTypes = { "strength_power", "speed_power", "telepathy_power", "flight_power", 
			"invisibility_power", "elemental_power", "healing_power", "tech_power" }
		for _, pType in ipairs(powerTypes) do
			if event.requiresFlags[pType] and flags[pType] then
				weight = weight * 2.5 -- 2.5x boost for events matching player's specific power type
				break
			end
		end
	end
	
	-- Extra boost for premium milestone events
	if event.isMilestone then
		if event.isRoyalOnly or event.isMafiaOnly or event.isCelebrityOnly then
			weight = weight * 2 -- Extra boost for premium milestones
		end
	end
	
	-- NOTE: Premium integrated events get their frequency from the dedicated
	-- injection check in the event selection function (~25% chance/year for adults).
	-- No weight boost needed here - they compete normally when not injected.
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #65/#66: Age-appropriate milestone boosting
	-- Boost events based on how appropriate they are for current age
	-- ═══════════════════════════════════════════════════════════════════════════════
	local minAge = event.minAge or 0
	local maxAge = event.maxAge or 999
	
	-- If event is at its PRIME age, boost it
	local midAge = (minAge + maxAge) / 2
	local ageDistance = math.abs(age - midAge)
	local ageRange = (maxAge - minAge) / 2
	if ageRange > 0 then
		local ageRelevance = 1 - (ageDistance / ageRange)
		if ageRelevance > 0.8 then
			weight = weight * 1.5 -- Prime age for this event
		end
	end
	
	-- REDUCE: Recently seen categories (variety) - CRITICAL FIX: More aggressive reduction
	-- Bug: "every life feels the same" - same categories kept showing up
	for _, recentCat in ipairs(history.recentCategories or {}) do
		if recentCat == event._category then
			weight = weight * 0.35 -- Was 0.6, now 0.35 for much more variety
			break
		end
	end
	
	-- REDUCE: Recently seen events - CRITICAL FIX: Much stronger reduction
	for _, recentId in ipairs(history.recentEvents or {}) do
		if recentId == event.id then
			weight = weight * 0.1 -- Was 0.3, now 0.1 - almost never repeat recently seen events
			break
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ANTI-REPEAT-1: SIGNATURE-BASED ANTI-REPEAT PENALTIES
	-- Events with similar "signatures" (topic/theme) get penalized to prevent repetition
	-- Example: development.reading, development.bike should not repeat frequently
	-- This provides more granular variety control than just category
	-- ═══════════════════════════════════════════════════════════════════════════════
	local eventSignature = event.signature or deriveEventSignature(event)
	local recentSignatures = history.recentSignatures or {}
	
	-- Check how many times this signature appeared in recent history (last 15 events)
	local signatureCount = 0
	for _, sig in ipairs(recentSignatures) do
		if sig == eventSignature then
			signatureCount = signatureCount + 1
		end
	end
	
	-- Apply penalty based on signature frequency
	if signatureCount >= 3 then
		weight = weight * 0.2 -- Heavy penalty - this theme appeared 3+ times recently
	elseif signatureCount >= 2 then
		weight = weight * 0.5 -- Moderate penalty
	elseif signatureCount >= 1 then
		weight = weight * 0.8 -- Light penalty
	end
	
	-- REDUCE: Time since last occurrence
	local lastAge = history.lastOccurrence[event.id]
	if lastAge then
		local yearsSince = age - lastAge
		if yearsSince < 3 then
			weight = weight * 0.4
		elseif yearsSince < 5 then
			weight = weight * 0.7
		end
	end
	
	return math.max(weight, 0.1)
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- BUILD YEAR QUEUE - Main event selection logic
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.buildYearQueue(state, options)
	options = options or {}
	local maxEvents = options.maxEvents or 1
	
	if not state then
		warn("[LifeEvents] buildYearQueue called with nil state")
		return {}
	end
	
	-- Guard against double-calling in the same year (prevents state mutation compounding)
	local currentAge = state.Age or 0
	if state._lastBuildYearAge == currentAge and not (options and options.forceRebuild) then
		return state._lastBuildYearResult or {}
	end
	state._lastBuildYearAge = currentAge
	
	do -- scope: state helper method injection
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #METHODS-EARLY-2: Inject helper methods for eligibility checks
	-- Some events use state:ModifyStat() or state:AddFeed() in eligibility functions
	-- Inject these early to prevent silent errors during event selection
	-- ═══════════════════════════════════════════════════════════════════════════════
	if not state.ModifyStat then
		state.ModifyStat = function(self, statName, delta)
			self.Stats = self.Stats or {}
			if self.Stats[statName] == nil then
				local defaults = { Happiness = 50, Health = 50, Smarts = 50, Looks = 50 }
				self.Stats[statName] = defaults[statName] or 50
			end
			self.Stats[statName] = math.max(0, math.min(100, (self.Stats[statName] or 50) + delta))
			return self
		end
	end
	if not state.AddFeed then
		state.AddFeed = function(self, text)
			if text and text ~= "" then
				self.PendingFeed = text
			end
			return self
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-3: Also inject AddAsset for events that grant assets!
	-- User bug: Some events use state:AddAsset() but it wasn't available
	if not state.AddAsset then
		state.AddAsset = function(self, assetType, assetData)
			self.Assets = self.Assets or {}
			self.Assets[assetType] = self.Assets[assetType] or {}
			table.insert(self.Assets[assetType], assetData)
			return self
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-4: Inject GetFlag helper for consistent flag checking
	if not state.GetFlag then
		state.GetFlag = function(self, flagName)
			if self.Flags and self.Flags[flagName] then
				return self.Flags[flagName]
			end
			return nil
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-5: Inject SetCareer for event career changes!
	-- BUG: Racing wins, hacker promotions, and career expansion events all call
	-- state:SetCareer() to change the player's job. But SetCareer wasn't injected
	-- into state during event selection, so ALL career changes from events were
	-- SILENTLY SKIPPED! Players would win a race but never become a racer!
	if not state.SetCareer then
		state.SetCareer = function(self, jobData)
			if not jobData then return end
			self.CurrentJob = {
				id = jobData.id or "unknown",
				name = jobData.name or "Unknown Job",
				title = jobData.name or "Unknown Job",
				company = jobData.company or "",
				salary = jobData.salary or 0,
				category = jobData.category or "general",
				isFameCareer = jobData.isFameCareer,
			}
			-- Set employment flags
			self.Flags = self.Flags or {}
			self.Flags.employed = true
			self.Flags.has_job = true
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-6: Inject ClearCareer for events that fire/resign jobs!
	if not state.ClearCareer then
		state.ClearCareer = function(self)
			self.CurrentJob = nil
			self.Flags = self.Flags or {}
			self.Flags.employed = nil
			self.Flags.has_job = nil
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-7: Inject AddMoney for crime/career events!
	-- BUG: CrimeEvents, CareerEvents, DoubleLivesEvents call state:AddMoney()
	-- but it wasn't injected, causing silent failures on money rewards!
	if not state.AddMoney then
		state.AddMoney = function(self, amount)
			self.Money = math.max(0, (self.Money or 0) + (amount or 0))
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-8: Inject LeaveJob for career/double lives events!
	if not state.LeaveJob then
		state.LeaveJob = function(self)
			self.CurrentJob = nil
			self.Flags = self.Flags or {}
			self.Flags.employed = nil
			self.Flags.has_job = nil
			self.Flags.just_quit = true
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-9: Inject ApplyRaise for career expansion events!
	if not state.ApplyRaise then
		state.ApplyRaise = function(self, raisePercent)
			if self.CurrentJob and self.CurrentJob.salary then
				local raise = math.floor(self.CurrentJob.salary * (raisePercent or 0.10))
				self.CurrentJob.salary = self.CurrentJob.salary + raise
			end
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-10: Inject IsEnrolledInEducation for college sports events!
	if not state.IsEnrolledInEducation then
		state.IsEnrolledInEducation = function(self)
			local f = self.Flags or {}
			return f.in_college or f.college_student or f.in_university or f.enrolled_in_school
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-11: Inject AddRelationship for romance/family events!
	-- BUG: 7+ events call state:AddRelationship() to create partners, siblings, grandchildren
	-- but the method was NEVER injected! All relationship creation from events was SILENTLY
	-- SKIPPED - players would get "You found love!" but no actual partner relationship!
	if not state.AddRelationship then
		state.AddRelationship = function(self, name, relTypeOrData, affinity)
			self.Relationships = self.Relationships or {}
			local relData = {}
			if type(relTypeOrData) == "table" then
				-- Full relationship data passed
				relData = relTypeOrData
				relData.name = relData.name or name
			else
				-- Simple params: name, type, affinity
				relData = {
					name = name,
					type = relTypeOrData or "friend",
					affinity = affinity or 0.5,
					age = 0,
				}
			end
			-- Generate unique ID
			relData.id = relData.id or (name:lower():gsub(" ", "_") .. "_" .. tostring(os.time()))
			relData.createdAt = self.Age or 0
			
			-- Store by type for easy lookup
			local relType = relData.type or "friend"
			if relType == "romantic" or relType == "partner" then
				self.Relationships.partner = relData
				self.Flags = self.Flags or {}
				self.Flags.has_partner = true
				self.Flags.in_relationship = true
			elseif relType == "sibling" or name:find("sibling") then
				self.Relationships.siblings = self.Relationships.siblings or {}
				table.insert(self.Relationships.siblings, relData)
			elseif relType == "child" or relType == "grandchild" then
				self.Relationships.children = self.Relationships.children or {}
				table.insert(self.Relationships.children, relData)
			else
				self.Relationships.friends = self.Relationships.friends or {}
				table.insert(self.Relationships.friends, relData)
			end
			return relData
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-12: Inject EnrollEducation for MBA/degree events!
	if not state.EnrollEducation then
		state.EnrollEducation = function(self, educationData)
			self.Education = self.Education or {}
			self.Education.current = educationData
			self.Flags = self.Flags or {}
			self.Flags.in_school = true
			if educationData and educationData.type == "college" then
				self.Flags.in_college = true
				self.Flags.college_student = true
			end
		end
	end
	end -- scope: state helper method injection
	
	local age = state.Age or 0
	local stage = LifeEvents.getLifeStage(age)
	local selectedEvents = {}
	local currentActivePath = state.ActivePath or (state.Paths and state.Paths.active) or ""
	local flags = state.Flags or {}
	local history = getEventHistory(state)
	local RANDOM_LOCAL = Random.new()
	local crossLife = state.CrossLifeEventMemory
	
	-- Get categories relevant to this life stage
	local categories = StageCategories[stage.id] or { "random" }
	do -- scope: category building
	
	-- Add career category only if player has a job
	if state.CurrentJob and age >= 18 then
		local hasCareer = false
		for _, cat in ipairs(categories) do
			if cat == "career" then hasCareer = true break end
		end
		if not hasCareer then
			table.insert(categories, "career")
		end
		
		-- CRITICAL FIX: Add specialized career categories based on job type
		-- This ensures racing drivers get racing events, hackers get hacker events, etc.
		local jobCategory = state.CurrentJob.category or ""
		jobCategory = jobCategory:lower()
		local jobId = (state.CurrentJob.id or ""):lower()
		
		if jobCategory == "racing" then
			local hasRacing = false
			for _, cat in ipairs(categories) do
				if cat == "career_racing" then hasRacing = true break end
			end
			if not hasRacing then
				table.insert(categories, "career_racing")
			end
		elseif jobCategory == "hacker" or jobCategory == "tech" then
			local hasHacker = false
			for _, cat in ipairs(categories) do
				if cat == "career_hacker" then hasHacker = true break end
			end
			if not hasHacker then
				table.insert(categories, "career_hacker")
			end
		-- CRITICAL FIX: Add police career category for law enforcement jobs
		elseif jobId:find("police") or jobId:find("detective") or jobId:find("fbi") or jobId:find("cia") then
			local hasPolice = false
			for _, cat in ipairs(categories) do
				if cat == "career_police" then hasPolice = true break end
			end
			if not hasPolice then
				table.insert(categories, "career_police")
			end
		-- CRITICAL FIX #LAW-1: Add LAW career category for lawyers, judges, prosecutors!
		-- BUG: LawCareerEvents were never triggering because career_law wasn't being injected!
		elseif jobCategory == "law" or jobCategory == "legal" or 
			   jobId:find("lawyer") or jobId:find("attorney") or jobId:find("paralegal") or
			   jobId:find("judge") or jobId:find("prosecutor") or jobId:find("legal") then
			local hasLaw = false
			for _, cat in ipairs(categories) do
				if cat == "career_law" then hasLaw = true break end
			end
			if not hasLaw then
				table.insert(categories, "career_law")
			end
		-- CRITICAL FIX #GOVT-1: Add GOVERNMENT career category for firefighters, postal, politicians!
		-- BUG: GovernmentCareerEvents were never triggering because career_government wasn't injected!
		elseif jobCategory == "government" or 
			   jobId:find("firefighter") or jobId:find("fire_captain") or
			   jobId:find("postal") or jobId:find("social_worker") or
			   jobId:find("mayor") or jobId:find("governor") or jobId:find("senator") or jobId:find("president") or
			   jobId:find("diplomat") or jobId:find("city_council") or jobId:find("dmv") then
			local hasGovt = false
			for _, cat in ipairs(categories) do
				if cat == "career_government" then hasGovt = true break end
			end
			if not hasGovt then
				table.insert(categories, "career_government")
			end
		-- CRITICAL FIX: Add fast food/service career events
		elseif jobCategory == "entry" or jobCategory == "service" or jobCategory == "retail" or
			   jobId:find("fastfood") or jobId:find("waiter") or jobId:find("barista") or
			   jobId:find("cashier") or jobId:find("retail") or jobId:find("server") then
			local hasService = false
			for _, cat in ipairs(categories) do
				if cat == "career_service" then hasService = true break end
			end
			if not hasService then
				table.insert(categories, "career_service")
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #511: Add music/entertainment career events for rappers, streamers, creators
	-- This was COMPLETELY MISSING - rapper events were never being selected because
	-- the career_music category wasn't being added to the event pool!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if state.CurrentJob then
		local jobCategory = (state.CurrentJob.category or ""):lower()
		local jobId = (state.CurrentJob.id or ""):lower()
		local jobName = (state.CurrentJob.name or ""):lower()
		
		-- Check if this is an entertainment/music career
		local isEntertainment = jobCategory == "entertainment" or jobCategory == "music" or jobCategory == "creative"
		local isMusicJob = jobId:find("rapper") or jobId:find("musician") or jobId:find("singer")
		                or jobId:find("streamer") or jobId:find("creator") or jobId:find("influencer")
		                or jobId:find("youtuber") or jobId:find("actor")
		                or jobName:find("rapper") or jobName:find("streamer")
		
		if isEntertainment or isMusicJob then
			local hasMusicCat = false
			for _, cat in ipairs(categories) do
				if cat == "career_music" then hasMusicCat = true break end
			end
			if not hasMusicCat then
				table.insert(categories, "career_music")
			end
			
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX #MOBILE-14: Only add celebrity category if player has ACTUAL FAME
			-- BUG: Celebrity events (Grammy, Superbowl) were firing for hobbyist streamers
			-- A hobbyist streamer is just starting out - they shouldn't get major celebrity events!
			-- FIX: Only add celebrity category if Fame >= 30 (Rising Star level or higher)
			-- ═══════════════════════════════════════════════════════════════════════════════
			local hasCelebCat = false
			for _, cat in ipairs(categories) do
				if cat == "celebrity" then hasCelebCat = true break end
			end
			local playerFame = state.Fame or 0
			if not hasCelebCat and state.CurrentJob.isFameCareer and playerFame >= 30 then
				table.insert(categories, "celebrity")
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MOBILE-1: SPLIT RAPPER AND CREATOR/STREAMER CATEGORIES!
	-- BUG: Rapper events were firing for streamers because they shared "career_music" category
	-- FIX: Separate into career_rapper and career_creator categories
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- CHECK IF PLAYER IS A RAPPER (music/rap career)
	local isRapperFlags = state.Flags and (
		state.Flags.rapper or state.Flags.pursuing_rap or state.Flags.underground_artist or
		state.Flags.hip_hop_experience or state.Flags.first_track_recorded or
		state.Flags.trap_rapper or state.Flags.lyrical_rapper or state.Flags.melodic_rapper or state.Flags.drill_rapper
	)
	local hasRapperJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("rapper") or
		(state.CurrentJob.name or ""):lower():find("rapper") or
		(state.CurrentJob.name or ""):lower():find("hip.?hop")
	)
	
	-- Add career_rapper category ONLY for rappers
	if isRapperFlags or hasRapperJob then
		local hasRapperCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_rapper" or cat == "career_music" then hasRapperCat = true break end
		end
		if not hasRapperCat then
			table.insert(categories, "career_rapper")
			table.insert(categories, "career_music") -- Also add career_music for backwards compatibility
		end
	end
	
	-- CHECK IF PLAYER IS A CONTENT CREATOR/STREAMER (NOT rapper!)
	local isCreatorFlags = state.Flags and (
		state.Flags.content_creator or state.Flags.streamer or state.Flags.pursuing_streaming or
		state.Flags.first_video_uploaded or state.Flags.broadcaster or state.Flags.influencer
	)
	local hasCreatorJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("streamer") or
		(state.CurrentJob.id or ""):lower():find("creator") or
		(state.CurrentJob.id or ""):lower():find("youtuber") or
		(state.CurrentJob.id or ""):lower():find("influencer")
	)
	
	-- Add career_creative category ONLY for creators/streamers
	-- NOTE: Events use "career_creative" not "career_creator"
	if isCreatorFlags or hasCreatorJob then
		local hasCreatorCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_creative" then hasCreatorCat = true break end
		end
		if not hasCreatorCat then
			table.insert(categories, "career_creative")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #GAMER-1: ADD GAMING/ESPORTS CAREER CATEGORY INJECTION!
	-- BUG: GamerCareerEvents NEVER triggered because career_gaming category wasn't injected!
	-- User complaint: "GAMER CAREER DOESN'T EVEN CALL SOMETIMES AND ISN'T LINKED NICELY"
	-- FIX: Check for gaming job or gamer flags and inject career_gaming category
	-- CRITICAL FIX: Also check for early-life gamer flags from EarlyLifeEvents!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isGamerFlags = state.Flags and (
		state.Flags.pro_gamer or state.Flags.esports_player or state.Flags.gaming_streamer or
		state.Flags.signed_to_org or state.Flags.competitive_player or state.Flags.tournament_champion or
		state.Flags.gamer or state.Flags.competitive_gamer or state.Flags.gaming_prodigy or
		state.Flags.loves_games or state.Flags.esports_winner or state.Flags.casual_gamer
	)
	local hasGamerJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("gamer") or
		(state.CurrentJob.id or ""):lower():find("esports") or
		(state.CurrentJob.id or ""):lower():find("gaming") or
		(state.CurrentJob.category or ""):lower() == "gaming" or
		(state.CurrentJob.category or ""):lower() == "esports"
	)
	
	if isGamerFlags or hasGamerJob then
		local hasGamerCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_gaming" or cat == "career_esports" then hasGamerCat = true break end
		end
		if not hasGamerCat then
			table.insert(categories, "career_gaming")
			table.insert(categories, "career_esports")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #HACKER-1: ADD HACKER CAREER CATEGORY INJECTION!
	-- BUG: HackerEvents not triggering for players with tech interest from early life!
	-- FIX: Check for tech flags from EarlyLifeEvents and inject career_hacker category
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isHackerFlags = state.Flags and (
		state.Flags.hacker_discovered or state.Flags.hacker_interest or state.Flags.hacker_knowledge or
		state.Flags.tech_savvy or state.Flags.coder or state.Flags.coding_prodigy or
		state.Flags.script_kiddie or state.Flags.black_hat or state.Flags.white_hat or
		state.Flags.computer_interest or state.Flags.early_coder or state.Flags.programming_knowledge
	)
	local hasHackerJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("hacker") or
		(state.CurrentJob.id or ""):lower():find("security") or
		(state.CurrentJob.id or ""):lower():find("cyber") or
		(state.CurrentJob.category or ""):lower() == "hacker" or
		(state.CurrentJob.category or ""):lower() == "tech"
	)
	
	if isHackerFlags or hasHackerJob then
		local hasHackerCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_hacker" then hasHackerCat = true break end
		end
		if not hasHackerCat then
			table.insert(categories, "career_hacker")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ACTOR-1: ADD ACTOR/ACTING CAREER CATEGORY INJECTION!
	-- BUG: ActorCareerEvents had issues because career_acting category wasn't always injected!
	-- FIX: Check for acting job or actor flags and inject career_acting category
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isActorFlags = state.Flags and (
		state.Flags.landed_big_role or state.Flags.a_list_actor or state.Flags.tv_regular or
		state.Flags.oscar_winner or state.Flags.franchise_star or state.Flags.superhero_actor
	)
	local hasActorJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("actor") or
		(state.CurrentJob.id or ""):lower():find("actress") or
		(state.CurrentJob.id or ""):lower():find("movie") or
		(state.CurrentJob.id or ""):lower():find("director") or
		(state.CurrentJob.category or ""):lower() == "acting" or
		(state.CurrentJob.category or ""):lower() == "film"
	)
	
	if isActorFlags or hasActorJob then
		local hasActorCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_acting" then hasActorCat = true break end
		end
		if not hasActorCat then
			table.insert(categories, "career_acting")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ATHLETE-1: ADD ATHLETE/SPORTS CAREER CATEGORY INJECTION!
	-- BUG: AthleteCareerEvents had issues because career_sports category wasn't always injected!
	-- FIX: Check for sports job or athlete flags and inject career_sports category
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isAthleteFlags = state.Flags and (
		state.Flags.signed_athlete or state.Flags.pro_athlete or state.Flags.champion_athlete or
		state.Flags.hall_of_famer or state.Flags.endorsed_athlete or state.Flags.franchise_player
	)
	local hasAthleteJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("athlete") or
		(state.CurrentJob.id or ""):lower():find("player") or
		(state.CurrentJob.id or ""):lower():find("football") or
		(state.CurrentJob.id or ""):lower():find("basketball") or
		(state.CurrentJob.id or ""):lower():find("baseball") or
		(state.CurrentJob.id or ""):lower():find("soccer") or
		(state.CurrentJob.id or ""):lower():find("mma") or
		(state.CurrentJob.id or ""):lower():find("boxing") or
		(state.CurrentJob.category or ""):lower() == "sports"
	)
	
	if isAthleteFlags or hasAthleteJob then
		local hasAthleteCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_sports" then hasAthleteCat = true break end
		end
		if not hasAthleteCat then
			table.insert(categories, "career_sports")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #NBA-1: ADD NBA CAREER CATEGORY INJECTION
	-- CRITICAL FIX #SPORTS-SPAM-7: STRICTER eligibility - don't inject for casual players!
	-- BUG: Players who just "liked basketball" as a kid were getting NBA draft events!
	-- Now requires: college/varsity basketball OR actual NBA career flags
	-- plays_basketball alone is NOT enough - that's just childhood interest
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hatesSportsNBA = state.Flags and (state.Flags.hates_sports or state.Flags.prefers_non_sports)
	local isNBAEligible = not hatesSportsNBA and state.Flags and (
		-- Must have SERIOUS basketball background, not just childhood play
		state.Flags.nba_player or state.Flags.nba_declared or state.Flags.nba_drafted or
		state.Flags.college_basketball or state.Flags.varsity_basketball or
		state.Flags.basketball_prodigy or state.Flags.aau_player or
		state.Flags.march_madness_star or state.Flags.college_poy
		-- NOTE: plays_basketball alone is NOT enough for NBA career events!
	)
	local hasNBAJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("nba") or
		(state.CurrentJob.id or ""):lower():find("basketball")
	)
	
	if (isNBAEligible or hasNBAJob) and not hatesSportsNBA then
		local hasNBACat = false
		for _, cat in ipairs(categories) do
			if cat == "career_nba" then hasNBACat = true break end
		end
		if not hasNBACat then
			table.insert(categories, "career_nba")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #NFL-1: ADD NFL CAREER CATEGORY INJECTION
	-- CRITICAL FIX #SPORTS-SPAM-8: STRICTER eligibility - don't inject for casual players!
	-- BUG: Players who just "liked football" as a kid were getting NFL Combine events!
	-- Now requires: college/varsity football OR actual NFL career flags
	-- plays_football alone is NOT enough - that's just childhood interest
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hatesSportsNFL = state.Flags and (state.Flags.hates_sports or state.Flags.prefers_non_sports)
	local isNFLEligible = not hatesSportsNFL and state.Flags and (
		-- Must have SERIOUS football background, not just childhood play
		state.Flags.nfl_player or state.Flags.nfl_declared or state.Flags.nfl_drafted or
		state.Flags.college_football or state.Flags.varsity_football or
		state.Flags.football_star or state.Flags.heisman_winner or
		state.Flags.bowl_game_mvp or state.Flags.camp_standout
		-- NOTE: plays_football alone is NOT enough for NFL career events!
	)
	local hasNFLJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("nfl") or
		(state.CurrentJob.id or ""):lower():find("football")
	)
	
	if (isNFLEligible or hasNFLJob) and not hatesSportsNFL then
		local hasNFLCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_nfl" then hasNFLCat = true break end
		end
		if not hasNFLCat then
			table.insert(categories, "career_nfl")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- YOUTH ATHLETICS CATEGORY INJECTION
	-- Ages 4-18: Foundation athletic events for young players
	-- CRITICAL FIX #SPORTS-SPAM-2: Don't inject for ALL kids - only those with interest!
	-- BUG: Non-athletic kids were getting sports events constantly
	-- Now: Young discovery phase (4-9) has LOW chance injection, older kids need interest
	-- CRITICAL FIX #CHAIN-1: Added passionate_coder, passionate_gamer, passionate_scientist!
	-- BUG: "I chose coding but youth soccer league always shows up"
	-- FIX: Players who chose non-sports passions don't get sports events
	-- ═══════════════════════════════════════════════════════════════════════════════
	local age = state.Age or 0
	local isYouthAthleticsAge = age >= 4 and age <= 18
	local isDiscoveryAge = age >= 4 and age <= 9  -- Young enough to discover sports interest
	-- CRITICAL FIX: Stronger check for actual athletic participation
	local hasAthleticInterest = state.Flags and (
		state.Flags.athletic_kid or state.Flags.sporty_kid or
		state.Flags.plays_basketball or state.Flags.plays_football or state.Flags.plays_baseball or
		state.Flags.on_sports_team or state.Flags.school_sports or state.Flags.athletic_talent or
		state.Flags.natural_athlete or state.Flags.youth_sports
	)
	-- likes_sports alone is weaker - they showed interest but may not be committed
	local hasWeakInterest = state.Flags and state.Flags.likes_sports and not hasAthleticInterest
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CHAIN-2: Check if player CHOSE a non-sports passion!
	-- BUG: "I chose coding is my jam but still getting soccer tryout events"
	-- Player explicitly picked coding/gaming/science over sports - BLOCK sports events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Lua precedence bug - `and` binds tighter than `or`, so the old code
	-- evaluated as: ... or (discovered_passion and (not passionate_athlete))
	-- which meant ANY player with discovered_passion who wasn't a passionate athlete
	-- would be blocked from sports. Added parentheses to fix.
	local hasNonSportsPassion = state.Flags and (
		state.Flags.passionate_coder or state.Flags.passionate_scientist or
		state.Flags.passionate_gamer or state.Flags.passionate_performer or
		state.Flags.non_athletic_passion or state.Flags.prefers_indoor_activities or
		(state.Flags.discovered_passion and (not state.Flags.passionate_athlete) and (not state.Flags.athlete))
	)
	-- Check if player actively dislikes sports
	local hatesSportsYouth = state.Flags and (
		state.Flags.hates_sports or state.Flags.prefers_non_sports or 
		state.Flags.declined_sports or state.Flags.bookworm or
		state.Flags.prefers_studying or state.Flags.gamer_kid or
		state.Flags.academic_focus or state.Flags.nerd_group or
		hasNonSportsPassion -- CRITICAL: Non-sports passion also blocks sports!
	)
	
	-- CRITICAL FIX: More selective injection
	-- Discovery age (4-9): Allow some events so kids can discover if they like sports
	-- Development age (10-18): Only if they showed interest AND don't hate sports
	local shouldInjectYouthAthletics = false
	if hatesSportsYouth then
		shouldInjectYouthAthletics = false -- Never inject for kids who hate sports
	elseif hasAthleticInterest or (isDiscoveryAge and not hatesSportsYouth) or (hasWeakInterest and isYouthAthleticsAge) then
		shouldInjectYouthAthletics = true -- Athletic kids, discovery age, or weak interest
	end
	
	if shouldInjectYouthAthletics then
		local hasYouthAthCat = false
		for _, cat in ipairs(categories) do
			if cat == "youth_athletics" then hasYouthAthCat = true break end
		end
		if not hasYouthAthCat then
			table.insert(categories, "youth_athletics")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CHAIN-3: YOUTH TECH/CODING CATEGORY INJECTION FOR TECH-PASSIONATE KIDS!
	-- BUG: "I chose coding passion but no chain events happen for coding"
	-- FIX: Inject hobbies category with priority for tech-passionate kids so they get
	-- coding events like teen_coding_project, teen_gaming_tournament, etc.
	-- This creates the chain: coding passion → coding events → script kiddie job → hacker
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasTechPassion = state.Flags and (
		state.Flags.passionate_coder or state.Flags.passionate_gamer or
		state.Flags.tech_talent or state.Flags.coding_interest or
		state.Flags.future_developer or state.Flags.loves_coding or
		state.Flags.passionate_scientist or state.Flags.coding_prodigy
	)
	local isTechPassionAge = age >= 8 and age <= 18
	
	if hasTechPassion and isTechPassionAge then
		-- Add hobbies category for tech chain events (teen_coding_project, etc.)
		local hasHobbyCat = false
		for _, cat in ipairs(categories) do
			if cat == "hobbies" then hasHobbyCat = true break end
		end
		if not hasHobbyCat then
			table.insert(categories, "hobbies")
		end
		-- Also add career_tech for early exposure
		local hasTechCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_tech" then hasTechCat = true break end
		end
		if not hasTechCat then
			table.insert(categories, "career_tech")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CHAIN-4: YOUTH CREATOR CATEGORY INJECTION FOR CREATOR-PASSIONATE KIDS!
	-- BUG: "Hidden talent clicked I love creating content and nothing happens chain event wise"
	-- FIX: Inject career_creative category for content creator passion
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CHAIN-27: Added future_streamer and passionate_gamer for gaming→streaming chain!
	-- BUG: Gaming passion set future_streamer but it wasn't checked here
	local hasCreatorPassion = state.Flags and (
		state.Flags.content_creator_talent or state.Flags.loves_creating_content or
		state.Flags.performer_talent or state.Flags.natural_performer or
		state.Flags.passionate_performer or state.Flags.influencer_interest or
		state.Flags.streamer_interest or state.Flags.youtuber_interest or
		state.Flags.future_streamer or state.Flags.passionate_gamer or
		state.Flags.content_creator or state.Flags.streamer
	)
	local isCreatorPassionAge = age >= 10 and age <= 25
	
	if hasCreatorPassion and isCreatorPassionAge then
		local hasCreativeCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_creative" then hasCreativeCat = true break end
		end
		if not hasCreativeCat then
			table.insert(categories, "career_creative")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CHAIN-29: MUSIC CAREER CATEGORY INJECTION FOR MUSIC-PASSIONATE KIDS!
	-- BUG: Music passion set flags but didn't inject career_music category
	-- FIX: Inject career_music category for music-passionate players
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasMusicPassion = state.Flags and (
		state.Flags.passionate_performer or state.Flags.musical_talent or
		state.Flags.pursuing_music or state.Flags.music_passion or
		state.Flags.passionate_musician or state.Flags.instrument_player or
		state.Flags.plays_piano or state.Flags.plays_guitar or state.Flags.plays_drums or
		state.Flags.started_music_lessons or state.Flags.in_a_band or state.Flags.band_kid
	)
	local isMusicPassionAge = age >= 10 and age <= 35
	
	if hasMusicPassion and isMusicPassionAge then
		local hasMusicCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_music" then hasMusicCat = true break end
		end
		if not hasMusicCat then
			table.insert(categories, "career_music")
		end
		-- Also add entertainment for variety
		local hasEntCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_entertainment" then hasEntCat = true break end
		end
		if not hasEntCat then
			table.insert(categories, "career_entertainment")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- COLLEGE SPORTS CATEGORY INJECTION
	-- Ages 17-24: College basketball, football, baseball events
	-- CRITICAL FIX #SPORTS-SPAM-1: Only inject for players with ACTUAL sports background!
	-- BUG: "NFL Combine is coming!" event for non-athletes because likes_sports was too weak
	-- Now requires: college sports flags, varsity sports, or declared for draft
	-- Removed hasAthleticInterest - likes_sports alone is NOT enough for college sports!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isCollegeSportsAge = age >= 17 and age <= 24
	-- CRITICAL FIX: Stricter flags - must have ACTUAL sports participation, not just interest
	local hasCollegeSportsFlags = state.Flags and (
		state.Flags.college_basketball or state.Flags.college_football or state.Flags.college_baseball or
		state.Flags.college_athlete or state.Flags.scholarship_athlete or 
		-- CRITICAL: Varsity sports require actual participation, not just tryouts
		(state.Flags.varsity_athlete and (state.Flags.plays_basketball or state.Flags.plays_football or state.Flags.plays_baseball)) or
		state.Flags.varsity_basketball or state.Flags.varsity_football or state.Flags.varsity_baseball or
		state.Flags.nba_draft_eligible or state.Flags.nfl_draft_eligible or state.Flags.nfl_declared or state.Flags.nba_declared or
		state.Flags.march_madness_bid or state.Flags.bowl_game_mvp or state.Flags.heisman_winner
	)
	-- CRITICAL FIX: Also check they don't hate sports
	local hatesSports = state.Flags and (state.Flags.hates_sports or state.Flags.prefers_non_sports or state.Flags.declined_sports)
	
	-- CRITICAL FIX: ONLY inject if player has ACTUAL college sports flags, not just age + interest!
	if hasCollegeSportsFlags and not hatesSports then
		local hasColSportsCat = false
		for _, cat in ipairs(categories) do
			if cat == "college_sports" then hasColSportsCat = true break end
		end
		if not hasColSportsCat then
			table.insert(categories, "college_sports")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- G-LEAGUE CATEGORY INJECTION
	-- Ages 18-35: G-League basketball career (alternative path to NBA)
	-- Inject for G-League players or basketball career aspirants
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isGLeagueAge = age >= 18 and age <= 35
	local hasGLeagueFlags = state.Flags and (
		state.Flags.g_league_player or state.Flags.g_league_signed or state.Flags.two_way_contract or
		state.Flags.nba_dream_setback or state.Flags.overseas_basketball or state.Flags.exhibit_10_signed
	)
	local hasGLeagueJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("g_league") or
		(state.CurrentJob.name or ""):lower():find("g-league")
	)
	
	if hasGLeagueFlags or hasGLeagueJob or (isGLeagueAge and hasCollegeSportsFlags) then
		local hasGLeagueCat = false
		for _, cat in ipairs(categories) do
			if cat == "g_league" then hasGLeagueCat = true break end
		end
		if not hasGLeagueCat then
			table.insert(categories, "g_league")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MINOR LEAGUE CATEGORY INJECTION
	-- Ages 17-35: Minor league baseball career path to MLB
	-- Inject for minor league players or baseball career aspirants
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isMinorLeagueAge = age >= 17 and age <= 35
	local hasMinorLeagueFlags = state.Flags and (
		state.Flags.minor_league_player or state.Flags.mlb_drafted or state.Flags.mlb_prospect or
		state.Flags.single_a_player or state.Flags.aa_player or state.Flags.aaa_player or
		state.Flags.college_baseball or state.Flags.travel_baseball or state.Flags.baseball_career
	)
	local hasMinorLeagueJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("minor_league") or
		(state.CurrentJob.name or ""):lower():find("minor league")
	)
	
	if hasMinorLeagueFlags or hasMinorLeagueJob then
		local hasMinorLeagueCat = false
		for _, cat in ipairs(categories) do
			if cat == "minor_league" then hasMinorLeagueCat = true break end
		end
		if not hasMinorLeagueCat then
			table.insert(categories, "minor_league")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: PATH/GAMEPASS CATEGORY INJECTION
	-- Works for BOTH StoryPathsScreen users AND gamepass-only users!
	-- Story path users: Have path-active flags from StoryPathsScreen
	-- Gamepass users: Have jobs/flags from direct job applications or events
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- flags defined at function scope above
	
	-- Helper: Check if player has a criminal job
	local function hasCriminalJob()
		if not state.CurrentJob then return false end
		local jobId = (state.CurrentJob.id or ""):lower()
		local jobCat = (state.CurrentJob.category or ""):lower()
		return jobCat == "criminal"
			or jobId:find("dealer") or jobId:find("hustler") or jobId:find("enforcer")
			or jobId:find("crew") or jobId:find("crime") or jobId:find("underboss")
	end
	
	-- Helper: Check if player has a political job
	local function hasPoliticalJob()
		if not state.CurrentJob then return false end
		local jobId = (state.CurrentJob.id or ""):lower()
		return jobId == "city_council" or jobId == "mayor" or jobId == "governor"
			or jobId == "senator" or jobId == "president" or jobId == "diplomat"
	end
	
	-- Helper: Check if player has a fame/entertainment job
	local function hasFameJob()
		if not state.CurrentJob then return false end
		local jobId = (state.CurrentJob.id or ""):lower()
		local jobCat = (state.CurrentJob.category or ""):lower()
		return jobCat == "entertainment" or jobCat == "celebrity" or jobCat == "creative"
			or jobId:find("influencer") or jobId:find("streamer") or jobId:find("rapper")
			or jobId:find("actor") or jobId:find("musician") or jobId:find("content")
	end
	
	-- CRIMINAL: Inject crime_path category (BOTH story path AND gamepass users)
	local isCriminal = flags.crime_path_active or flags.criminal_path or flags.pursuing_crime
		or flags.street_hustler or flags.criminal or hasCriminalJob()
	if isCriminal then
		local hasCrimeCat = false
		for _, cat in ipairs(categories) do
			if cat == "crime_path" or cat == "criminal" then hasCrimeCat = true break end
		end
		if not hasCrimeCat then
			table.insert(categories, "crime_path")
			table.insert(categories, "criminal")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MAFIA: PREMIUM - Requires mafia_gamepass!
	-- Only inject mafia category if player OWNS the gamepass AND is in the mafia
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasMafiaGamepass = flags.mafia_gamepass == true
	local isMafia = hasMafiaGamepass and (
		flags.mafia_path_active or flags.mafia_path or flags.in_mob
		or flags.mafia_member or (state.MobState and state.MobState.inMob)
	)
	if isMafia then
		local hasMafiaCat = false
		for _, cat in ipairs(categories) do
			if cat == "mafia" or cat == "mob" then hasMafiaCat = true break end
		end
		if not hasMafiaCat then
			table.insert(categories, "mafia")
		end
		
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: DYNAMICALLY INJECT career_mafia FOR ENFORCER EVENTS!
		-- career_mafia was removed from static StageCategories to prevent enforcer events
		-- from firing for non-mafia players. But mafia members/enforcers NEED these events!
		-- Similar to how career_nba/career_nfl are dynamically injected for actual players.
		-- EnforcerEvents use category "career_mafia" and have their own eligibility checks
		-- (isMafiaAssociate, isEnforcer) so they'll only fire for actual mafia members.
		-- ═══════════════════════════════════════════════════════════════════════════════
		local hasCareerMafiaCat = false
		for _, cat in ipairs(categories) do
			if cat == "career_mafia" then hasCareerMafiaCat = true break end
		end
		if not hasCareerMafiaCat then
			table.insert(categories, "career_mafia")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CELEBRITY: PREMIUM - Requires celebrity_gamepass (except underground rapper)!
	-- Underground rapper is FREE and gets basic rapper events
	-- Full celebrity content requires the gamepass
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasCelebrityGamepass = flags.celebrity_gamepass == true
	local isUndergroundRapper = state.CurrentJob and (state.CurrentJob.id or ""):lower() == "underground_rapper"
	
	-- Underground rapper gets basic fame category (FREE)
	if isUndergroundRapper then
		local hasFameCat = false
		for _, cat in ipairs(categories) do
			if cat == "fame" or cat == "career_rapper" then hasFameCat = true break end
		end
		if not hasFameCat then
			table.insert(categories, "fame")
			table.insert(categories, "career_rapper")
		end
	-- Full celebrity content requires gamepass
	elseif hasCelebrityGamepass then
		local isFamePursuer = flags.pursuing_fame or flags.celebrity_aspirant or flags.fame_career
			or flags.is_famous or hasFameJob()
			or (state.ActivePath == "celebrity") or (state.Paths and state.Paths.active == "celebrity")
			or (state.FameState and state.FameState.careerPath)
		if isFamePursuer then
			local hasFameCat = false
			for _, cat in ipairs(categories) do
				if cat == "celebrity" or cat == "fame" then hasFameCat = true break end
			end
			if not hasFameCat then
				table.insert(categories, "fame")
				-- Only add celebrity for higher fame levels (Rising Star+)
				if (state.Fame or 0) >= 30 then
					table.insert(categories, "celebrity")
				end
			end
		end
	end
	
	-- POLITICAL: Inject political/government categories (BOTH story path AND gamepass users)
	local isPolitician = flags.pursuing_politics or flags.political_aspirant
		or flags.elected_official or flags.is_mayor or flags.is_governor
		or flags.is_senator or flags.is_president or hasPoliticalJob()
		or (state.ActivePath == "political") or (state.Paths and state.Paths.active == "political")
	if isPolitician then
		local hasPoliticsCat = false
		for _, cat in ipairs(categories) do
			if cat == "politics" or cat == "political" or cat == "career_government" then hasPoliticsCat = true break end
		end
		if not hasPoliticsCat then
			table.insert(categories, "politics")
			table.insert(categories, "career_government")
		end
	end
	
	-- CRITICAL FIX: Add street hustler events if player has hustler flags
	-- Even without a "job", hustlers should get their events
	if flags.street_hustler or flags.dealer or flags.supplier or hasCriminalJob() then
		local hasStreet = false
		for _, cat in ipairs(categories) do
			if cat == "career_street" then hasStreet = true break end
		end
		if not hasStreet then
			table.insert(categories, "career_street")
		end
	end
	
	-- CRITICAL FIX: Add asset events if player owns any assets
	if state.Assets then
		local hasAssets = false
		local hasVehicles = false
		local hasProperties = false
		
		for assetType, assetList in pairs(state.Assets) do
			if type(assetList) == "table" and #assetList > 0 then
				hasAssets = true
				if assetType == "Vehicles" then hasVehicles = true end
				if assetType == "Properties" then hasProperties = true end
			end
		end
		
		-- Add "assets" category for all asset owners
		if hasAssets then
			local hasAssetCat = false
			for _, cat in ipairs(categories) do
				if cat == "assets" then hasAssetCat = true break end
			end
			if not hasAssetCat then
				table.insert(categories, "assets")
			end
		end
		
		-- CRITICAL FIX: Add "vehicle" category for vehicle owners
		-- User complaint: "bought a ferrari and no car stuff popped up"
		if hasVehicles then
			local hasVehicleCat = false
			for _, cat in ipairs(categories) do
				if cat == "vehicle" then hasVehicleCat = true break end
			end
			if not hasVehicleCat then
				table.insert(categories, "vehicle")
			end
			
			-- CRITICAL: Set vehicle owner flags based on what they own
			-- This ensures personalized events can trigger for specific cars
			state.Flags = state.Flags or {}
			state.Flags.has_car = true
			state.Flags.has_vehicle = true
			
			for _, vehicle in ipairs(state.Assets.Vehicles) do
				local id = (vehicle.id or ""):lower()
				local name = (vehicle.name or ""):lower()
				local value = vehicle.value or vehicle.price or 0
				
				-- Set specific owner flags for personalized events
				if id:find("ferrari") or name:find("ferrari") then
					state.Flags.ferrari_owner = true
					state.Flags.supercar_owner = true
				elseif id:find("lambo") or name:find("lambo") or name:find("lamborghini") then
					state.Flags.lambo_owner = true
					state.Flags.supercar_owner = true
				elseif id:find("porsche") or name:find("porsche") then
					state.Flags.porsche_owner = true
					state.Flags.luxury_car = true
				elseif id:find("bugatti") or name:find("bugatti") then
					state.Flags.bugatti_owner = true
					state.Flags.supercar_owner = true
				elseif id:find("mclaren") or name:find("mclaren") then
					state.Flags.mclaren_owner = true
					state.Flags.supercar_owner = true
				elseif id:find("bentley") or name:find("bentley") then
					state.Flags.bentley_owner = true
					state.Flags.luxury_car = true
				elseif id:find("rolls") or name:find("rolls") or name:find("royce") then
					state.Flags.rolls_royce_owner = true
					state.Flags.luxury_car = true
				end
				
				-- Set tier-based flags
				if value >= 250000 then
					state.Flags.supercar_owner = true
				elseif value >= 100000 then
					state.Flags.luxury_car = true
				end
			end
		end
		
		-- CRITICAL FIX: Add "property" category for property owners
		if hasProperties then
			local hasPropertyCat = false
			for _, cat in ipairs(categories) do
				if cat == "property" then hasPropertyCat = true break end
			end
			if not hasPropertyCat then
				table.insert(categories, "property")
			end
			
			-- CRITICAL: Set property owner flags based on what they own
			state.Flags = state.Flags or {}
			
			for _, prop in ipairs(state.Assets.Properties) do
				local id = (prop.id or ""):lower()
				local name = (prop.name or ""):lower()
				local value = prop.value or prop.price or 0
				
				-- Set specific owner flags for personalized property events
				if id:find("mansion") or name:find("mansion") then
					state.Flags.mansion_owner = true
					state.Flags.luxury_homeowner = true
				elseif id:find("penthouse") or name:find("penthouse") then
					state.Flags.penthouse_owner = true
					state.Flags.luxury_homeowner = true
				elseif id:find("beach") or name:find("beach") then
					state.Flags.beach_house_owner = true
				elseif id:find("estate") or name:find("estate") then
					state.Flags.estate_owner = true
					state.Flags.luxury_homeowner = true
				elseif id:find("villa") or name:find("villa") then
					state.Flags.villa_owner = true
					state.Flags.luxury_homeowner = true
				elseif id:find("cabin") or name:find("cabin") then
					state.Flags.cabin_owner = true
				end
				
				-- Set value-based flags
				if value >= 2000000 then
					state.Flags.mega_property_owner = true
					state.Flags.luxury_homeowner = true
				elseif value >= 800000 then
					state.Flags.luxury_homeowner = true
				end
			end
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #HOMELESS-1: DYNAMIC HOMELESS CATEGORY INJECTION
	-- Add homeless category when player is in financial trouble OR already homeless
	-- This ensures homeless events actually trigger when conditions warrant it!
	-- User complaint: "I never had a homeless event happen even when broke for years"
	-- ═══════════════════════════════════════════════════════════════════════════════
	local playerMoney = state.Money or 0
	local hasNoJob = not state.CurrentJob
	local isHomeless = state.Flags and state.Flags.homeless
	local isCouchSurfing = state.Flags and state.Flags.couch_surfing
	local isLivingInCar = state.Flags and state.Flags.living_in_car

	-- CRITICAL FIX #HOMELESS-2: Track "years broke" for realistic eviction timing
	-- If player has been broke for 2+ years, they should face eviction!
	-- M-037: _lastBuildYearAge guard at buildYearQueue entry prevents double-call per age.
	-- Belt-and-suspenders: only mutate yearsBroke once per age to prevent per-call inflation.
	state.FinancialState = state.FinancialState or {}
	local currentAge = state.Age or 0
	if (not state.FinancialState._lastYearsBrokeAge or state.FinancialState._lastYearsBrokeAge ~= currentAge) then
		state.FinancialState._lastYearsBrokeAge = currentAge
		if playerMoney < 500 and hasNoJob then
			state.FinancialState.yearsBroke = (state.FinancialState.yearsBroke or 0) + 1
		elseif playerMoney < 1000 then
			-- Struggling but not completely broke
			state.FinancialState.yearsBroke = math.max(0, (state.FinancialState.yearsBroke or 0) - 0.5)
		else
			-- Financially stable
			state.FinancialState.yearsBroke = 0
		end
	end

	-- Add homeless category ONLY if player is ACTUALLY in financial distress OR already homeless
	-- FIXED: Removed "or age >= 18" which was adding homeless to ALL adults!
	local inFinancialDistress = (playerMoney < 500 and hasNoJob)
		or (state.FinancialState.yearsBroke or 0) >= 2
		or isHomeless or isCouchSurfing or isLivingInCar

	if inFinancialDistress then
		local hasHomelessCat = false
		for _, cat in ipairs(categories) do
			if cat == "homeless" then hasHomelessCat = true break end
		end
		if not hasHomelessCat then
			table.insert(categories, "homeless")
		end
	end
	end -- scope: category building

	do -- scope: premium path validation

	-- ═════════════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #RVS-1: PREMIUM PATH MUTEX VALIDATION AT EVENT SELECTION TIME
	-- Before selecting ANY events, validate that the player's premium path flags are coherent
	-- This prevents conflicting events from ever entering the selection pool
	-- ═════════════════════════════════════════════════════════════════════════════════════
	-- flags defined at function scope above
	local primaryWish = flags.primary_wish_type
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Check for God Mode FIRST!
	-- God Mode allows players to have multiple premium paths (royalty + mafia, etc.)
	-- User feedback: "GOD MODE GAMEPASS ALLOWS U BE ROYALTY AND A MAFIA IF YOU WANTED"
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasGodMode = flags.god_mode_gamepass or flags.god_mode or flags.godmode_owner or 
		(state.GamepassOwnership and state.GamepassOwnership.GOD_MODE) or
		(state.GamepassOwnership and state.GamepassOwnership.godMode) or
		(state.GodModeState and state.GodModeState.enabled)
	
	-- Validate premium path state and block conflicting event injection
	local isRoyalty = isRoyal(state)
	local isDatingRoyalty = flags.dating_royalty or flags.royal_romance
	local isInMob = flags.in_mob or (state.MobState and state.MobState.inMob)
	local isFamous = flags.fame_career or flags.is_famous or (state.FameState and (state.FameState.careerPath or state.FameState.isFamous))
	
	-- Count active premium paths
	local activePaths = 0
	if isRoyalty or isDatingRoyalty then activePaths = activePaths + 1 end
	if isInMob then activePaths = activePaths + 1 end
	if isFamous then activePaths = activePaths + 1 end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Only warn/resolve conflicts if player DOESN'T have God Mode!
	-- God Mode players CAN have multiple premium paths active simultaneously
	-- ═══════════════════════════════════════════════════════════════════════════════
	if activePaths > 1 then
		if hasGodMode then
			-- God Mode: Allow multiple paths! Just log for debugging (only once)
			if not flags._godmode_multi_path_logged then
				flags._godmode_multi_path_logged = true
				print("[LifeEvents] God Mode active - allowing multiple premium paths:", 
					"Royalty:", tostring(isRoyalty), "Mafia:", tostring(isInMob), "Famous:", tostring(isFamous))
			end
		else
			-- NO God Mode: This is a CORRUPT state that should be cleaned
			-- CRITICAL FIX: Rate-limit these warnings to prevent spam (was 45+ errors in logs)
			if not flags._corrupt_state_logged then
				flags._corrupt_state_logged = true
				warn("[LifeEvents] CORRUPT STATE: Multiple premium paths without God Mode! Primary wish:", tostring(primaryWish))
				warn("[LifeEvents] isRoyalty:", tostring(isRoyalty), "isDatingRoyalty:", tostring(isDatingRoyalty), "isInMob:", tostring(isInMob), "isFamous:", tostring(isFamous))
			end
			-- ROOT CAUSE FIX: Actually CLEAR the conflicting state flags permanently!
			-- Previously this only set local variables which reset every buildYearQueue call,
			-- meaning the CORRUPT STATE warning fired every single time = 45+ errors.
			-- Now we permanently fix the state so it never conflicts again.
			if primaryWish == "royalty" then
				flags.in_mob = nil
				flags.mafia_member = nil
				flags.mafia_path_active = nil
				if state.MobState then state.MobState = nil end
				flags.fame_career = nil
				flags.is_famous = nil
				if state.FameState then
					state.FameState.isFamous = false
					state.FameState.careerPath = nil
				end
				isInMob = false
				isFamous = false
			elseif primaryWish == "mafia" then
				flags.is_royalty = nil
				flags.royal_birth = nil
				flags.born_royal = nil
				flags.dating_royalty = nil
				if state.RoyalState then state.RoyalState = nil end
				flags.fame_career = nil
				flags.is_famous = nil
				if state.FameState then
					state.FameState.isFamous = false
					state.FameState.careerPath = nil
				end
				isRoyalty = false
				isDatingRoyalty = false
				isFamous = false
			elseif primaryWish == "celebrity" then
				flags.in_mob = nil
				flags.mafia_member = nil
				if state.MobState then state.MobState = nil end
				flags.is_royalty = nil
				flags.royal_birth = nil
				flags.born_royal = nil
				flags.dating_royalty = nil
				if state.RoyalState then state.RoyalState = nil end
				isRoyalty = false
				isDatingRoyalty = false
				isInMob = false
			else
				if isRoyalty then
					flags.in_mob = nil
					flags.mafia_member = nil
					if state.MobState then state.MobState = nil end
					flags.fame_career = nil
					flags.is_famous = nil
					if state.FameState then
						state.FameState.isFamous = false
						state.FameState.careerPath = nil
					end
					isInMob = false
					isFamous = false
					flags.primary_wish_type = "royalty"
				elseif isInMob then
					flags.fame_career = nil
					flags.is_famous = nil
					if state.FameState then
						state.FameState.isFamous = false
						state.FameState.careerPath = nil
					end
					isFamous = false
					flags.primary_wish_type = "mafia"
				elseif isFamous then
					flags.primary_wish_type = "celebrity"
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #68: PREMIUM GAMEPASS EVENT CATEGORIES
	-- Add premium event categories ONLY for players who have the gamepass AND are active in it
	-- This ensures premium events appear in the event pool when appropriate
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- MAFIA: Only add category if player has gamepass AND is in mob
	-- CRITICAL FIX: Check both capital and lowercase for compatibility
	if flags.mafia_gamepass or (state.GamepassOwnership and (state.GamepassOwnership.Mafia or state.GamepassOwnership.mafia)) then
		local isInMob = flags.in_mob or (state.MobState and state.MobState.inMob)
		if isInMob then
			-- Player is in mob - add mafia events
			local hasMafiaCat = false
			for _, cat in ipairs(categories) do
				if cat == "mafia" or cat == "crime" then hasMafiaCat = true break end
			end
			if not hasMafiaCat then
				table.insert(categories, "mafia")
			end
			-- CRITICAL FIX: Also inject career_mafia for EnforcerEvents!
			-- EnforcerEvents use category "career_mafia" which was removed from static
			-- StageCategories. Must dynamically inject for actual mafia members.
			local hasCareerMafiaCat = false
			for _, cat in ipairs(categories) do
				if cat == "career_mafia" then hasCareerMafiaCat = true break end
			end
			if not hasCareerMafiaCat then
				table.insert(categories, "career_mafia")
			end
		else
			-- Player NOT in mob yet - only add recruitment events category
			local hasRecruitCat = false
			for _, cat in ipairs(categories) do
				if cat == "mafia_recruit" then hasRecruitCat = true break end
			end
			if not hasRecruitCat then
				table.insert(categories, "mafia_recruit")
			end
		end
	end
	
	-- ROYALTY: Only add category if player has gamepass AND is royalty
	-- CRITICAL FIX: Check both capital and lowercase for compatibility
	if flags.royalty_gamepass or (state.GamepassOwnership and (state.GamepassOwnership.Royalty or state.GamepassOwnership.royalty)) then
		if isRoyal(state) then
			local hasRoyalCat = false
			for _, cat in ipairs(categories) do
				if cat == "royalty" or cat == "royal" then hasRoyalCat = true break end
			end
			if not hasRoyalCat then
				table.insert(categories, "royalty")
			end
		end
	end
	
	-- CELEBRITY: Only add category if player has gamepass AND has fame career OR natural fame
	-- CRITICAL FIX: Check both capital and lowercase for compatibility
	if flags.celebrity_gamepass or (state.GamepassOwnership and (state.GamepassOwnership.Celebrity or state.GamepassOwnership.celebrity)) then
		local hasFameCareer = flags.fame_career or flags.career_actor 
			or flags.career_musician or flags.career_influencer or flags.career_athlete
			or (state.FameState and state.FameState.careerPath)
		local hasFame = (state.Fame or 0) >= 10
		
		if hasFameCareer or hasFame then
			local hasCelebCat = false
			for _, cat in ipairs(categories) do
				if cat == "celebrity" or cat == "fame" then hasCelebCat = true break end
			end
			if not hasCelebCat then
				table.insert(categories, "celebrity")
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	end -- scope: premium path validation

	do -- scope: milestone and priority event injection
	-- CRITICAL FIX #MILESTONE-1: GUARANTEED MILESTONE EVENT SELECTION FIRST!!!
	-- User bug: "AT 18 I DIDNT GET ASKED GO TO COLLEGE" - milestones weren't prioritized!
	-- Milestone events (graduation, turning 18, etc.) MUST trigger before other events!
	-- This check runs BEFORE all other event selections to guarantee milestones fire!
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- history defined at function scope above
	-- RANDOM_LOCAL defined at function scope above
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- FORCE-INJECT: High school graduation event at age 17-22
	-- Extended range: if the event failed at 17-18 (jail, event conflict, etc.),
	-- keep trying until 22 so the player gets the graduation choices.
	-- After 22, auto-graduation handles it server-side.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if age >= 17 and age <= 22 and not flags.graduated_high_school and not flags.high_school_graduate then
		local gradEventId = isRoyal(state) and "royal_graduation" or "high_school_graduation"
		local gradEvent = AllEvents[gradEventId]
		if gradEvent then
			local occurCount = (history.occurrences[gradEventId] or 0)
			if occurCount == 0 then
				-- Use only the event's own eligibility check for graduation
				-- (not the full canEventTrigger which may block critical milestones)
				local eligible = true
				if gradEvent.eligibility then
					local ok, result = pcall(gradEvent.eligibility, state)
					if not ok or result == false then
						eligible = false
					end
				end
				if eligible then
					print("[LifeEvents] 🎓 FORCE-INJECTING GRADUATION EVENT:", gradEventId, "at age", age)
					table.insert(selectedEvents, gradEvent)
					recordEventShown(state, gradEvent)
					return selectedEvents
				end
			end
		end
	end

	-- Check ALL events for milestone flags: isMilestone, mustTrigger, priority="critical"
	local criticalMilestones = {
		[17] = { "high_school_graduation", "royal_graduation" },
		[18] = { "high_school_graduation", "royal_graduation", "turning_18" },
		[19] = { "high_school_graduation", "royal_graduation" },
		[21] = { "turning_21", "degree_celebration" },
		[22] = { "degree_celebration", "young_adult_career_crossroads" },
	}

	local softMilestones = {
		[5] = { "first_day_kindergarten", "first_day_school", "childhood_best_friend", "child_imaginary_friend", "childhood_show_and_tell" },
		[6] = { "first_day_kindergarten", "first_grade_start", "childhood_school_play", "childhood_pet_wish", "elem_school_project" },
		[7] = { "learning_to_ride_bike", "childhood_summer_camp", "childhood_lemonade_stand", "elem_field_trip", "childhood_sleepover" },
		[8] = { "discovered_passion", "childhood_science_fair", "childhood_first_crush", "elem_field_trip", "childhood_treehouse" },
		[9] = { "discovered_passion", "childhood_sleepover", "childhood_pet_wish", "elem_school_project", "childhood_talent_show" },
		[10] = { "turning_double_digits", "childhood_summer_camp", "childhood_lemonade_stand", "discovered_passion" },
		[11] = { "preteen_growth_spurt", "childhood_best_friend", "childhood_science_fair", "childhood_first_crush" },
		[13] = { "becoming_teenager", "teen_transition", "teen_first_crush", "teen_school_project", "teen_part_time_job_offer" },
		[14] = { "talent_discovery", "teen_school_dance", "teen_social_media", "teen_first_date", "teen_rebellion" },
		[15] = { "learning_to_drive", "drivers_license_prep", "teen_summer_job", "teen_school_dance", "teen_part_time_job_offer" },
		[16] = { "drivers_license_test", "sweet_sixteen", "teen_prom", "teen_standardized_test", "college_application_stress" },
		[30] = { "turning_30" },
		[40] = { "turning_40", "midlife_crisis" },
		[50] = { "turning_50" },
		[65] = { "retirement_approaching", "senior_transition" },
	}

	-- crossLife defined at function scope above

	local ageCritical = criticalMilestones[age]
	if ageCritical then
		local shuffled = {}
		for _, id in ipairs(ageCritical) do table.insert(shuffled, id) end
		for i = #shuffled, 2, -1 do
			local j = RANDOM_LOCAL:NextInteger(1, i)
			shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
		end
		for _, milestoneId in ipairs(shuffled) do
			local milestoneEvent = AllEvents[milestoneId]
			if milestoneEvent then
				local occurCount = (history.occurrences[milestoneId] or 0)
				if occurCount == 0 and canEventTrigger(milestoneEvent, state) then
					table.insert(selectedEvents, milestoneEvent)
					recordEventShown(state, milestoneEvent)
					return selectedEvents
				end
			end
		end
	end

	local ageSoft = softMilestones[age]
	if ageSoft then
		local softChance = 0.55
		if crossLife then
			local seenCount = 0
			for _, id in ipairs(ageSoft) do
				if crossLife[id] and crossLife[id] >= 1 then seenCount = seenCount + 1 end
			end
			if seenCount >= #ageSoft * 0.5 then softChance = 0.25 end
		end

		if RANDOM_LOCAL:NextNumber() < softChance then
			local candidates = {}
			for _, id in ipairs(ageSoft) do
				local ev = AllEvents[id]
				if ev then
					local occurCount = (history.occurrences[id] or 0)
					if occurCount == 0 and canEventTrigger(ev, state) then
						local pastSeen = (crossLife and crossLife[id]) or 0
						local weight = 10
						if pastSeen >= 3 then weight = 1
						elseif pastSeen >= 2 then weight = 3
						elseif pastSeen >= 1 then weight = 5
						end
						for _ = 1, weight do
							table.insert(candidates, ev)
						end
					end
				end
			end

			if #candidates > 0 then
				local chosenEvent = candidates[RANDOM_LOCAL:NextInteger(1, #candidates)]
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				return selectedEvents
			end
		end
	end
	
	-- ALSO check for events with isMilestone=true or priority="critical" that are eligible
	-- CRITICAL FIX: Collect ALL eligible milestones and randomly pick one!
	-- BUG: "The beginning life is always the same" - Previously picked the FIRST eligible
	-- milestone from pairs() iteration which always returned the same event at the same age.
	-- FIX: Collect all eligible milestones, then randomly select one for variety.
	-- mustTrigger events still get absolute priority.
	local eligibleMilestones = {}
	local mustTriggerEvent = nil
	
	for eventId, event in pairs(AllEvents) do
		if event.isMilestone or event.mustTrigger or event.priority == "critical" then
			-- CRITICAL FIX: Skip superhero discovery events here!
			local eventCategory = event.category or event._category or ""
			if eventCategory == "superhero_discovery" or eventId:find("power_awakening") then
				-- Skip - handled by superhero injection code
			else
				local minAge = event.minAge or 0
				local maxAge = event.maxAge or 999
				if age >= minAge and age <= maxAge then
					local occurCount = (history.occurrences[eventId] or 0)
					local isOneTime = event.oneTime
					
					if (occurCount == 0 or not isOneTime) and canEventTrigger(event, state) then
						if event.mustTrigger then
							mustTriggerEvent = event -- Absolute priority
							break
						end
						table.insert(eligibleMilestones, event)
					end
				end
			end
		end
	end
	
	-- mustTrigger events get absolute priority
	if mustTriggerEvent then
		table.insert(selectedEvents, mustTriggerEvent)
		recordEventShown(state, mustTriggerEvent)
		return selectedEvents
	end
	
	if #eligibleMilestones > 0 then
		local milestoneChance = 0.55
		if age <= 12 then milestoneChance = 0.40 end
		if age >= 13 and age <= 17 then milestoneChance = 0.45 end
		if crossLife then
			local allSeenBefore = true
			for _, ms in ipairs(eligibleMilestones) do
				if not crossLife[ms.id] or crossLife[ms.id] == 0 then
					allSeenBefore = false
					break
				end
			end
			if allSeenBefore then milestoneChance = milestoneChance * 0.5 end
		end

		if RANDOM_LOCAL:NextNumber() < milestoneChance then
			local weightedMs = {}
			for _, ms in ipairs(eligibleMilestones) do
				local pastSeen = (crossLife and crossLife[ms.id]) or 0
				local w = 10
				if pastSeen >= 3 then w = 1
				elseif pastSeen >= 2 then w = 3
				elseif pastSeen >= 1 then w = 5
				end
				for _ = 1, w do table.insert(weightedMs, ms) end
			end
			if #weightedMs > 0 then
				local chosenMilestone = weightedMs[RANDOM_LOCAL:NextInteger(1, #weightedMs)]
				table.insert(selectedEvents, chosenMilestone)
				recordEventShown(state, chosenMilestone)
				return selectedEvents
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- STORY ARC FOLLOWUP EVENT INJECTION
	-- Scheduled story arc events (from PendingStoryArcs) get injected with high priority.
	-- Same-year chains (targetAge == scheduledAt, e.g. multi-phase crisis within one year)
	-- return early since they're part of one continuous event.
	-- Next-year followups DON'T return early, allowing normal life events alongside them.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if state.PendingStoryArcs then
		for arcId, arcData in pairs(state.PendingStoryArcs) do
			-- Check if this arc's targetAge has been reached
			if arcData.targetAge and age >= arcData.targetAge and arcData.eventId then
				local followupEvent = AllEvents[arcData.eventId]
				if followupEvent then
					local occurCount = (history.occurrences[arcData.eventId] or 0)
					-- Story arc followups bypass cooldowns but NOT death/prison
					if state.IsDead or (flags and flags.dead) then
						state.PendingStoryArcs[arcId] = nil
						break
					end
					if state.InJail or (flags and flags.in_prison) then
						arcData.targetAge = (arcData.targetAge or age) + 1
						break
					end
					local flagsOk = true
					if followupEvent.requiresFlags then
						for flagName, flagValue in pairs(followupEvent.requiresFlags) do
							if not state.Flags or state.Flags[flagName] ~= flagValue then
								flagsOk = false
								break
							end
						end
					end
					if occurCount == 0 and flagsOk then
						print("[LifeEvents] 📖 INJECTING STORY ARC FOLLOWUP:", arcData.eventId, "| Arc:", arcId, "| Age:", age)
						table.insert(selectedEvents, followupEvent)
						recordEventShown(state, followupEvent)
						-- Only return early for SAME-YEAR chains (multi-phase events like city crisis)
						-- Next-year followups should allow normal events alongside them
						local isSameYearChain = arcData.scheduledAt and arcData.scheduledAt == arcData.targetAge
						if isSameYearChain then
							return selectedEvents -- Same-year multi-phase chain - exclusive
						end
						-- For next-year followups, continue selecting normal events too!
						if followupEvent.category and tostring(followupEvent.category):find("superhero") then
							state.Flags = state.Flags or {}
							state.Flags.last_superhero_event_age = age
						end
						break -- Only inject one story arc followup per year
					elseif occurCount > 0 then
						-- Event already shown, clear the pending arc
						print("[LifeEvents] 📖 Story arc event already shown, clearing:", arcData.eventId)
						state.PendingStoryArcs[arcId] = nil
						if state.Flags then
							state.Flags["pending_" .. arcId] = nil
						end
					else
						-- Flags don't match - if arc is 5+ years overdue, clean it up
						local yearsOverdue = age - (arcData.targetAge or age)
						if yearsOverdue >= 5 then
							state.PendingStoryArcs[arcId] = nil
							if state.Flags then state.Flags["pending_" .. arcId] = nil end
						end
					end
				else
					state.PendingStoryArcs[arcId] = nil
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #WISH-1: CHILDHOOD WISH FOLLOW-UP EVENT INJECTION
	-- If player made a childhood wish (palace_wish, power_wish, fame_wish, etc.)
	-- we need to inject the wish follow-up events into the pool with HIGH priority!
	-- These events make the wishes come true (meet royalty, join mafia, get discovered)
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Check for childhood wish flags
	local hasRoyaltyWish = flags.palace_wish or flags.royal_fantasies
	local hasMafiaWish = flags.power_wish or flags.fascinated_by_power
	local hasFameWish = flags.fame_wish or flags.star_dreams or flags.performer
	
	-- ROYALTY WISH FOLLOW-UP: 25% chance per year if player made the wish and is adult
	if hasRoyaltyWish and age >= 18 and age <= 35 then
		-- Check if they haven't already met royalty
		if not flags.married and not flags.dating_royalty and not flags.is_royalty then
			if RANDOM_LOCAL:NextNumber() < 0.25 then
				-- Try to find and trigger the royalty encounter event
				local wishEvent = AllEvents["premium_wish_royalty_encounter"]
				if wishEvent and canEventTrigger(wishEvent, state) then
					local occurCount = (history.occurrences["premium_wish_royalty_encounter"] or 0)
					if occurCount == 0 then
						table.insert(selectedEvents, wishEvent)
						recordEventShown(state, wishEvent)
						return selectedEvents -- This is a major life event!
					end
				end
			end
		end
		
		-- Check for royal proposal if dating royalty
		-- CRITICAL FIX: Increased chance from 35% to 60% so proposal happens faster
		-- Also: check either dating_royalty OR royal_romance (not both required)
		local isDatingRoyal = flags.dating_royalty or flags.royal_romance
		if isDatingRoyal and not flags.married and not flags.is_royalty then
			-- Higher chance to propose after dating for a while
			local datingYears = flags.dating_royalty_years or 0
			local proposalChance = 0.40 + (datingYears * 0.10) -- 40% base + 10% per year dating
			proposalChance = math.min(0.80, proposalChance) -- Max 80%
			
			if RANDOM_LOCAL:NextNumber() < proposalChance then
				local proposalEvent = AllEvents["premium_wish_royal_proposal"]
				if proposalEvent and canEventTrigger(proposalEvent, state) then
					local occurCount = (history.occurrences["premium_wish_royal_proposal"] or 0)
					if occurCount == 0 then
						table.insert(selectedEvents, proposalEvent)
						recordEventShown(state, proposalEvent)
						return selectedEvents
					end
				end
			else
				-- Track years dating royalty to increase proposal chance
				flags.dating_royalty_years = (flags.dating_royalty_years or 0) + 1
			end
		end
	end
	
	-- MAFIA WISH FOLLOW-UP: 25% chance per year if player made the wish and is adult
	if hasMafiaWish and age >= 18 and age <= 35 then
		if not flags.in_mob and not flags.refused_mob then
			if RANDOM_LOCAL:NextNumber() < 0.25 then
				local wishEvent = AllEvents["premium_wish_mafia_approach"]
				if wishEvent and canEventTrigger(wishEvent, state) then
					local occurCount = (history.occurrences["premium_wish_mafia_approach"] or 0)
					if occurCount == 0 then
						table.insert(selectedEvents, wishEvent)
						recordEventShown(state, wishEvent)
						return selectedEvents
					end
				end
			end
		end
	end
	
	-- FAME WISH FOLLOW-UP: High chance per year if player made the wish and is young adult
	if hasFameWish and age >= 16 and age <= 30 then
		if not flags.is_famous and not flags.celebrity_career_chosen then
			local discoveryChance = 0.70
			if age >= 18 then discoveryChance = 0.85 end
			if RANDOM_LOCAL:NextNumber() < discoveryChance then
				local wishEvent = AllEvents["premium_wish_fame_discovery"]
				if wishEvent and canEventTrigger(wishEvent, state) then
					local occurCount = (history.occurrences["premium_wish_fame_discovery"] or 0)
					if occurCount == 0 then
						table.insert(selectedEvents, wishEvent)
						recordEventShown(state, wishEvent)
						return selectedEvents
					end
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CELEBRITY PATH GUARANTEED CAREER CHOICE INJECTION
	-- If celebrity path is active but player hasn't chosen a career, force-inject
	-- the career choice event so they can pick actor/musician/influencer/etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasCelebrityPath = currentActivePath == "celebrity"
		or (state.Paths and state.Paths.active == "celebrity")
		or flags.celebrity_aspirant or flags.pursuing_fame
	local hasCelebrityGamepass = flags.celebrity_gamepass
	
	if hasCelebrityPath and hasCelebrityGamepass and age >= 16 and age <= 35 then
		if not flags.celebrity_career_chosen and not flags.is_famous then
			local careerEvent = AllEvents["celebrity_career_choice"]
			if careerEvent and canEventTrigger(careerEvent, state) then
				local occurCount = (history.occurrences["celebrity_career_choice"] or 0)
				if occurCount == 0 then
					print("[LifeEvents] 🌟 CELEBRITY PATH: Injecting career choice event!")
					table.insert(selectedEvents, careerEvent)
					recordEventShown(state, careerEvent)
					return selectedEvents
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #SUPERHERO-PATH: SUPERHERO PATH EVENT INJECTION
	-- If player started the superhero path from StoryPathsScreen, GUARANTEE power discovery!
	-- Without this, superhero events were being drowned out by other events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasSuperheroWish = flags.pursuing_powers or flags.superhero_aspirant or 
		flags.power_interest or flags.superhero_path_started or flags.awaiting_powers
	
	if hasSuperheroWish and not flags.has_powers and not flags.rejected_powers and currentActivePath == "superhero" then
		print("[LifeEvents] ⚡ SUPERHERO PATH ACTIVE - Checking for power discovery event...")
		
		-- Check if player has the gamepass for premium exclusive powers
		local hasGamepass = flags.superhero_gamepass or 
			(state.GamepassOwnership and state.GamepassOwnership.superhero)
		
		local discoveryEventId = nil
		if hasGamepass then
			-- PREMIUM: Use premium discovery with exclusive power types
			-- (time manipulation, reality warp, shadow, cosmic) + standard powers
			local premiumId = "premium_power_awakening"
			local premiumOccur = (history.occurrences[premiumId] or 0)
			if premiumOccur == 0 and AllEvents[premiumId] then
				discoveryEventId = premiumId
				print("[LifeEvents] ⚡ PREMIUM gamepass detected! Using premium_power_awakening")
			else
				-- Fallback to standard if premium already shown
				discoveryEventId = age <= 16 and "power_awakening" or "adult_power_awakening"
			end
		else
			-- FREE: Standard power discovery
			if age >= 8 and age <= 16 then
				discoveryEventId = "power_awakening"
			elseif age >= 17 then
				discoveryEventId = "adult_power_awakening"
			end
		end
		
		if discoveryEventId then
			local discoveryEvent = AllEvents[discoveryEventId]
			if discoveryEvent then
				print("[LifeEvents] ⚡ Found power discovery event:", discoveryEventId)
				local occurCount = (history.occurrences[discoveryEventId] or 0)
				if occurCount == 0 then
					-- CRITICAL FIX: Check eligibility but be more lenient
					local canTrigger = canEventTrigger(discoveryEvent, state)
					print("[LifeEvents] ⚡ canEventTrigger result:", canTrigger)
					if canTrigger then
						print("[LifeEvents] ⚡ INJECTING POWER DISCOVERY EVENT!")
						table.insert(selectedEvents, discoveryEvent)
						recordEventShown(state, discoveryEvent)
						return selectedEvents
					else
						print("[LifeEvents] ⚡ canEventTrigger returned false - skipping (player may have declined)")
					end
				else
					print("[LifeEvents] ⚡ Event already occurred. occurCount:", occurCount)
					-- ═══════════════════════════════════════════════════════════════════
					-- CRITICAL FIX: Player already saw discovery event but denied powers!
					-- Try the rediscovery event (power_undeniable) which triggers when
					-- player has power_denial flag. Also try adult version.
					-- BUG: "I chose nothing and then went 13+ years without getting
					-- the power event again" - because this code never tried power_undeniable!
					-- ═══════════════════════════════════════════════════════════════════
					if flags.power_denial and not flags.has_powers then
						local rediscoveryId = "power_undeniable"
						local rediscoveryEvent = AllEvents[rediscoveryId]
						if rediscoveryEvent then
							local rediscoveryCount = (history.occurrences[rediscoveryId] or 0)
							if rediscoveryCount == 0 then
								print("[LifeEvents] ⚡ INJECTING REDISCOVERY EVENT (player denied powers)!")
								table.insert(selectedEvents, rediscoveryEvent)
								recordEventShown(state, rediscoveryEvent)
								return selectedEvents
							else
								-- Player denied TWICE?! Force the adult awakening
								local forceId = "adult_power_awakening"
								local forceEvent = AllEvents[forceId]
								local forceCount = (history.occurrences[forceId] or 0)
								if forceEvent and forceCount == 0 then
									print("[LifeEvents] ⚡ FORCE INJECTING ADULT AWAKENING (denied twice)!")
									table.insert(selectedEvents, forceEvent)
									recordEventShown(state, forceEvent)
									return selectedEvents
								end
							end
						end
					end
				end
			else
				print("[LifeEvents] ⚠️ Power discovery event not found in AllEvents:", discoveryEventId)
				-- Try to find any superhero discovery event
				local superheroEvents = EventsByCategory["superhero"] or EventsByCategory["superhero_discovery"] or {}
				print("[LifeEvents] ⚡ Superhero events in category:", #superheroEvents)
				for _, event in ipairs(superheroEvents) do
					if event.id and event.id:find("power") and event.id:find("awaken") then
						local occurCount = (history.occurrences[event.id] or 0)
						if occurCount == 0 and canEventTrigger(event, state) then
							print("[LifeEvents] ⚡ INJECTING ALTERNATE POWER EVENT:", event.id)
							table.insert(selectedEvents, event)
							recordEventShown(state, event)
							return selectedEvents
						end
					end
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PREMIUM POWER UPGRADE INJECTION
	-- Player has free powers + just bought gamepass = they need the premium_power_upgrade
	-- event to evolve into exclusive premium powers (Time, Reality, Shadow, Cosmic).
	-- Without this, premium_power_awakening is blocked (has_powers=true) and
	-- players who buy the gamepass AFTER discovering powers can NEVER access
	-- the 4 exclusive premium power types - the #1 selling point of the pass.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasGamepass = flags.superhero_gamepass or (state.GamepassOwnership and state.GamepassOwnership.superhero)
	if flags.has_powers and hasGamepass and not flags.premium_power and currentActivePath == "superhero" then
		local upgradeEvent = AllEvents["premium_power_upgrade"]
		if upgradeEvent then
			local occurCount = (history.occurrences and history.occurrences["premium_power_upgrade"]) or 0
			if occurCount == 0 then
				local currentPower = flags.superhero_power_type or flags.power_type
				local isAlreadyPremium = currentPower == "time_manipulation" or currentPower == "reality_warp" or currentPower == "shadow" or currentPower == "cosmic"
				if currentPower and not isAlreadyPremium then
					print("[LifeEvents] 🌌 PREMIUM POWER UPGRADE - Player has free power (" .. tostring(currentPower) .. ") + gamepass, injecting upgrade event!")
					table.insert(selectedEvents, upgradeEvent)
					recordEventShown(state, upgradeEvent)
					return selectedEvents
				end
			end
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ALIGNMENT-INJECTION: Force alignment event IMMEDIATELY after awakening
	-- User reported: "powers_confirmed_what_now showed up at age 24 - way too late!"
	-- This ensures the player chooses hero/villain path BEFORE any mission events fire
	-- CRITICAL FIX: Only inject if SUPERHERO is the active path! When switching from
	-- superhero to double_lives, power discovery fires again and sets has_powers +
	-- superhero_confirmed but NOT powers_path_chosen. This caused alignment event to
	-- spam every year on non-superhero paths. Must check currentActivePath == "superhero".
	-- ═══════════════════════════════════════════════════════════════════════════════
	if flags.has_powers and flags.superhero_confirmed and not flags.powers_path_chosen
		and currentActivePath == "superhero" then
		local alignmentEvent = AllEvents["powers_confirmed_what_now"]
		if alignmentEvent then
			local occurCount = (history.occurrences["powers_confirmed_what_now"] or 0)
			if occurCount == 0 then
				local canTrigger = canEventTrigger(alignmentEvent, state)
				print("[LifeEvents] ⚡ Alignment event canTrigger:", canTrigger)
				if canTrigger then
					print("[LifeEvents] ⚡ INJECTING ALIGNMENT EVENT - powers_confirmed_what_now")
					table.insert(selectedEvents, alignmentEvent)
					recordEventShown(state, alignmentEvent)
					return selectedEvents
				else
					print("[LifeEvents] ⚡ FORCE INJECTING ALIGNMENT EVENT (canTrigger was false)")
					table.insert(selectedEvents, alignmentEvent)
					recordEventShown(state, alignmentEvent)
					return selectedEvents
				end
			end
		else
			print("[LifeEvents] ⚠️ powers_confirmed_what_now event not found in AllEvents!")
		end
	end

	if flags.has_powers and flags.powers_path_chosen and not flags.first_alignment_choice then
		local moralEvent = AllEvents["first_moral_choice"]
		if moralEvent then
			local occ = (history.occurrences and history.occurrences["first_moral_choice"]) or 0
			if occ == 0 and canEventTrigger(moralEvent, state) then
				print("[LifeEvents] ⚡ MORAL CHOICE - Injecting first_moral_choice!")
				table.insert(selectedEvents, moralEvent)
				recordEventShown(state, moralEvent)
				return selectedEvents
			end
		end
	end

	if flags.has_powers and flags.first_alignment_choice and not flags.public_hero and not flags.public_villain then
		local stageEvent = AllEvents["training_stage_advancement"]
		if stageEvent then
			local occ = (history.occurrences and history.occurrences["training_stage_advancement"]) or 0
			if occ == 0 and canEventTrigger(stageEvent, state) then
				local trainingSessions = flags.training_sessions or 0
				if trainingSessions >= 2 then
					print("[LifeEvents] ⚡ STAGE ADVANCEMENT - Injecting training_stage_advancement!")
					table.insert(selectedEvents, stageEvent)
					recordEventShown(state, stageEvent)
					return selectedEvents
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- VILLAIN STORY CHAIN INJECTION
	-- Force villain progression events in order so the story actually progresses.
	-- Without this, villain events rely on 15-25% random selection and may never fire.
	-- Chain: first_crime -> feared -> territory -> faction -> ultimate_scheme
	-- ═══════════════════════════════════════════════════════════════════════════════
	if flags.villain_path and flags.has_powers and currentActivePath == "superhero" then
		local villainChain = {
			{ id = "villain_first_crime", needs = {}, blocks = { "first_big_crime" } },
			{ id = "villain_feared", needs = { "first_big_crime" }, blocks = {} },
			{ id = "villain_territory", needs = { "first_big_crime" }, blocks = { "has_territory" }, minAge = 20 },
			{ id = "villain_faction_invite", needs = { "first_big_crime" }, blocks = { "in_villain_faction", "lone_wolf" }, minAge = 20 },
			{ id = "villain_hero_confrontation", needs = { "first_big_crime" }, blocks = {}, minAge = 20 },
			{ id = "villain_ultimate_scheme", needs = { "has_territory" }, blocks = { "ultimate_scheme_done" }, minAge = 30 },
		}

		for _, step in ipairs(villainChain) do
			local meetsNeeds = true
			for _, need in ipairs(step.needs) do
				if not flags[need] then meetsNeeds = false; break end
			end
			local isBlocked = false
			for _, block in ipairs(step.blocks) do
				if flags[block] then isBlocked = true; break end
			end
			local meetsAge = not step.minAge or age >= step.minAge

			if meetsNeeds and not isBlocked and meetsAge then
				local evt = AllEvents[step.id]
				if evt then
					local occ = (history.occurrences and history.occurrences[step.id]) or 0
					local isOneTime = evt.oneTime
					if occ == 0 or not isOneTime then
						if canEventTrigger(evt, state) then
							print("[LifeEvents] 😈 VILLAIN CHAIN - Injecting: " .. step.id)
							table.insert(selectedEvents, evt)
							recordEventShown(state, evt)
							state.Flags.last_superhero_event_age = age
							break
						end
					end
				end
			end
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- HERO STORY CHAIN INJECTION
	-- Same pattern for hero path progression.
	-- Chain: first_save -> recognized -> natural_disaster -> city_crisis
	-- ═══════════════════════════════════════════════════════════════════════════════
	if flags.hero_path and flags.has_powers and currentActivePath == "superhero" then
		local heroChain = {
			{ id = "training_first_save", needs = {}, blocks = { "first_heroic_save" } },
			{ id = "hero_recognized", needs = { "first_patrol_done" }, blocks = {}, minAge = 16 },
			{ id = "hero_natural_disaster", needs = { "first_patrol_done" }, blocks = {}, minAge = 22, cooldownYears = 8 },
			{ id = "hero_corrupt_official", needs = { "first_patrol_done" }, blocks = {}, minAge = 25, cooldownYears = 10 },
			{ id = "city_under_attack", needs = {}, blocks = { "major_crisis_faced" }, minAge = 25 },
		}

		for _, step in ipairs(heroChain) do
			local meetsNeeds = true
			for _, need in ipairs(step.needs) do
				if not flags[need] then meetsNeeds = false; break end
			end
			local isBlocked = false
			for _, block in ipairs(step.blocks) do
				if flags[block] then isBlocked = true; break end
			end
			local meetsAge = not step.minAge or age >= step.minAge
			local meetsCooldown = true
			if step.cooldownYears then
				local lastAge = flags["last_" .. step.id .. "_age"] or 0
				if (age - lastAge) < step.cooldownYears then meetsCooldown = false end
			end

			if meetsNeeds and not isBlocked and meetsAge and meetsCooldown then
				local evt = AllEvents[step.id]
				if evt then
					local occ = (history.occurrences and history.occurrences[step.id]) or 0
					local isOneTime = evt.oneTime
					if occ == 0 or not isOneTime then
						if canEventTrigger(evt, state) then
							print("[LifeEvents] 🦸 HERO CHAIN - Injecting: " .. step.id)
							table.insert(selectedEvents, evt)
							recordEventShown(state, evt)
							state.Flags.last_superhero_event_age = age
							state.Flags["last_" .. step.id .. "_age"] = age
							break
						end
					end
				end
			end
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- SUPERHERO EVENT INJECTION (if player has powers)
	-- 
	-- CRITICAL FIX: Reduced from 40% to 25% chance per year. Added cooldown so
	-- superhero events can't fire every single year, allowing normal life events
	-- (career, relationships, family, etc.) to still progress naturally.
	--
	-- TRAINING PRIORITY: Before the player has done enough training (training_sessions < 3),
	-- ONLY training events are eligible. Crisis/mission/nemesis events are blocked
	-- until the player has actually trained. This prevents "immediately got a crisis"
	-- and ensures proper story progression: discovery → training → missions → crisis.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local superheroEventInjected = false
	-- Only inject superhero events if superhero is the ACTIVE PATH
	if flags.has_powers and currentActivePath == "superhero" then
		-- Cooldown: Skip superhero injection if we had one recently
		local lastSuperheroAge = flags.last_superhero_event_age or 0
		local superheroAge = age
		local yearsSinceLastSuperhero = superheroAge - lastSuperheroAge
		local trainingSessions = flags.training_sessions or 0
		
		-- Dynamic injection rate - balanced for engaging superhero gameplay!
		-- Players who PAID for the gamepass want superhero events frequently.
		-- Without enough events, the path feels empty and boring.
		-- Gamepass owners get higher rates since they paid for this content.
		local hasGamepass = flags.superhero_gamepass or 
			(state.GamepassOwnership and state.GamepassOwnership.superhero)
		local injectionChance
		local minCooldownYears
		if trainingSessions < 2 then
			injectionChance = hasGamepass and 0.50 or 0.30
			minCooldownYears = 1
		elseif trainingSessions < 5 then
			injectionChance = hasGamepass and 0.45 or 0.25
			minCooldownYears = 1
		else
			injectionChance = hasGamepass and 0.40 or 0.20
			minCooldownYears = 1
		end
		
		-- Apply cooldown (skip if too soon after last superhero event)
		local cooldownOk = yearsSinceLastSuperhero >= minCooldownYears
		
		if cooldownOk and RANDOM_LOCAL:NextNumber() < injectionChance then
			-- Build list of eligible superhero events
			local superheroEvents = {}
			local trainingOnly = trainingSessions < 2 -- Force training-only until player has trained
			
			if trainingOnly then
				-- ONLY training events until player has done real training
				local trainingEvents = EventsByCategory["superhero_training"] or {}
				for _, evt in ipairs(trainingEvents) do
					table.insert(superheroEvents, evt)
				end
			else
				local allCategories = { "superhero", "superhero_discovery", "superhero_alignment", "superhero_identity", "superhero_mission", "superhero_training", "superhero_premium" }
				if trainingSessions >= 2 then
					table.insert(allCategories, "superhero_reputation")
				end
				if trainingSessions >= 3 then
					table.insert(allCategories, "superhero_nemesis")
					table.insert(allCategories, "superhero_faction")
					table.insert(allCategories, "superhero_team")
					table.insert(allCategories, "superhero_government")
					table.insert(allCategories, "superhero_sidekick")
					table.insert(allCategories, "superhero_mission_chain")
				end
				if trainingSessions >= 5 then
					table.insert(allCategories, "superhero_crisis")
					table.insert(allCategories, "superhero_corruption")
					table.insert(allCategories, "superhero_redemption")
					table.insert(allCategories, "superhero_evolution")
					table.insert(allCategories, "superhero_world_crisis")
					table.insert(allCategories, "superhero_legacy")
				end
				for _, catName in ipairs(allCategories) do
					local catEvents = EventsByCategory[catName] or {}
					for _, evt in ipairs(catEvents) do
						table.insert(superheroEvents, evt)
					end
				end
			end
			
			-- Filter to eligible events
			local eligibleEvents = {}
			for _, event in ipairs(superheroEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleEvents, event)
					end
				end
			end
			
			if #eligibleEvents > 0 then
				local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				superheroEventInjected = true
				-- Track when last superhero event fired for cooldown
				state.Flags.last_superhero_event_age = age
				-- Don't return early! Let normal events also be selected for variety.
				-- The only exception: story arc milestones that MUST be the only event
				if chosenEvent.storyArcId and chosenEvent.isMilestone then
					return selectedEvents
				end
			end
		end
	end
	end -- scope: milestone and priority event injection

	do -- scope: path-specific event injection
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CRIMINAL-PATH: CRIMINAL/CRIME EMPIRE PATH EVENT INJECTION
	-- Same pattern as superhero - path starters need guaranteed discovery events!
	-- Without this, crime events were being drowned out by regular life events.
	-- CRITICAL FIX #PATH-INJECT-2: Don't early return for regular crime events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasCriminalWish = flags.pursuing_crime or flags.criminal_aspirant or 
		flags.interested_in_crime or flags.crime_path_active or flags.street_hustler
	
	if hasCriminalWish and age >= 16 and RANDOM_LOCAL:NextNumber() < 0.50 then
		-- Find crime empire events
		-- CRITICAL FIX: Added "crime_path" to the categories - that's where CrimeEmpireEvents are registered!
		local crimeCategories = { "crime", "crime_path", "crime_empire", "career_crime", "criminal" }
		local crimeEvents = {}
		for _, catName in ipairs(crimeCategories) do
			local catEvents = EventsByCategory[catName] or {}
			for _, evt in ipairs(catEvents) do
				table.insert(crimeEvents, evt)
			end
		end
		
		if #crimeEvents > 0 then
			local eligibleEvents = {}
			for _, event in ipairs(crimeEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleEvents, event)
					end
				end
			end
			
			if #eligibleEvents > 0 then
				local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
				print("[LifeEvents] 🔫 INJECTING CRIME PATH EVENT:", chosenEvent.id)
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				-- Only return early for milestone/critical events
				if chosenEvent.isMilestone or chosenEvent.priority == "critical" then
					return selectedEvents
				end
				-- Continue to allow other life events for variety
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: DOUBLE LIVES PATH EVENT INJECTION
	-- BUG: "NOTHING pops up for double lives, it does nothing, I just age up years
	-- and nothing happens" - Double Lives events were in "career" category but never
	-- got special injection priority like superhero/criminal/hacker paths.
	-- FIX: 60% chance each year to get a Double Lives event if on the path.
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Also check that double_lives is the active path!
	-- Prevents cross-contamination if has_secret_identity was set from old saves
	-- before the discovery event fix.
	local isDoubleLivesPath = currentActivePath == "double_lives"
	local hasDoubleLives = isDoubleLivesPath and (
		flags.double_lives_path_started or flags.has_secret_identity or
		flags.corporate_spy or flags.underground_informant or flags.vigilante or
		flags.fixer or flags.whistleblower or flags.double_agent
	)
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: GUARANTEED recruitment for players who started double lives path!
	-- BUG: "I JOINED DOUBLE LIVES AND NOTHING HAPPENS" - recruitment event was random (90%)
	-- and also had maxAge=55 blocking seniors. Now we GUARANTEE the recruitment event fires
	-- immediately after starting the path, same pattern as superhero path discovery.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if hasDoubleLives and not flags.has_secret_identity and age >= 18 then
		-- Player started Double Lives path but hasn't gotten their secret identity yet
		-- MUST trigger recruitment event - NO RANDOM ROLL!
		print("[LifeEvents] 🕵️ DOUBLE LIVES PATH ACTIVE - Forcing recruitment event...")
		local recruitmentEvent = AllEvents["double_life_path_recruitment"]
		if recruitmentEvent then
			local occurCount = (history.occurrences["double_life_path_recruitment"] or 0)
			if occurCount == 0 then
				local canTrigger = canEventTrigger(recruitmentEvent, state)
				print("[LifeEvents] 🕵️ Recruitment event canTrigger:", canTrigger)
				if canTrigger then
					print("[LifeEvents] 🕵️ INJECTING DOUBLE LIVES RECRUITMENT EVENT!")
					table.insert(selectedEvents, recruitmentEvent)
					recordEventShown(state, recruitmentEvent)
					return selectedEvents -- CRITICAL: Return immediately so this fires first!
				else
					-- Force inject anyway - player explicitly started path
					print("[LifeEvents] 🕵️ FORCE INJECTING RECRUITMENT (canTrigger was false)")
					table.insert(selectedEvents, recruitmentEvent)
					recordEventShown(state, recruitmentEvent)
					return selectedEvents
				end
			else
				print("[LifeEvents] 🕵️ Recruitment already occurred, occurCount:", occurCount)
			end
		else
			print("[LifeEvents] ⚠️ double_life_path_recruitment event not found in AllEvents!")
		end
	end
	
	-- Regular Double Lives event injection (for players who already have a secret identity)
	local injectedDoubleLivesEvent = false
	if hasDoubleLives and flags.has_secret_identity and age >= 18 and RANDOM_LOCAL:NextNumber() < 0.60 then
		-- Find double lives events from the career category
		local careerEvents = EventsByCategory["career"] or {}
		local doubleLivesEvents = {}
		for _, evt in ipairs(careerEvents) do
			local evtId = (evt.id or ""):lower()
			-- Match double lives events by ID pattern
			if evtId:find("double_life") or evtId:find("secret_identity") or
			   evtId:find("spy_mission") or evtId:find("informant") or
			   evtId:find("vigilante") or evtId:find("fixer_") or
			   evtId:find("whistleblower") or evtId:find("undercover") or
			   evtId:find("covert") or evtId:find("secret_mission") or
			   (evt.tags and type(evt.tags) == "table") then
				-- Also check tags for double_life tag
				local isDoubleLive = evtId:find("double_life") ~= nil
				if not isDoubleLive and evt.tags then
					for _, tag in ipairs(evt.tags) do
						if tag == "double_life" or tag == "secret_identity" or tag == "spy" or
						   tag == "informant" or tag == "vigilante" or tag == "fixer" then
							isDoubleLive = true
							break
						end
					end
				end
				if isDoubleLive then
					table.insert(doubleLivesEvents, evt)
				end
			end
		end
		
		if #doubleLivesEvents > 0 then
			local eligibleEvents = {}
			for _, event in ipairs(doubleLivesEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleEvents, event)
					end
				end
			end
			
			if #eligibleEvents > 0 then
				local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
				print("[LifeEvents] 🕵️ INJECTING DOUBLE LIVES EVENT:", chosenEvent.id)
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				injectedDoubleLivesEvent = true
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #HACKER-PATH: HACKER PATH EVENT INJECTION
	-- Hacker discovery events were getting drowned out by regular events.
	-- Players who discover hacking talent need to get hacker progression events!
	-- CRITICAL FIX #PATH-INJECT-3: Don't early return for regular hacker events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasHackerInterest = flags.hacker_discovered or flags.hacker_interest or 
		flags.tech_interest or flags.coder or flags.script_kiddie
	local hasHackerJob = state.CurrentJob and 
		((state.CurrentJob.category or ""):lower() == "hacker" or 
		 (state.CurrentJob.id or ""):lower():find("hacker"))
	
	if (hasHackerInterest or hasHackerJob) and age >= 14 and RANDOM_LOCAL:NextNumber() < 0.45 then
		local hackerEvents = EventsByCategory["career_hacker"] or {}
		
		if #hackerEvents > 0 then
			local eligibleEvents = {}
			for _, event in ipairs(hackerEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleEvents, event)
					end
				end
			end
			
			if #eligibleEvents > 0 then
				local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
				print("[LifeEvents] 💻 INJECTING HACKER PATH EVENT:", chosenEvent.id)
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				-- Only return early for milestone/critical events
				if chosenEvent.isMilestone or chosenEvent.priority == "critical" then
					return selectedEvents
				end
				-- Continue to allow other life events for variety
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ORGANIC DISCOVERY: POLITICAL PATH
	-- BitLife-style: players with education + smarts discover politics organically.
	-- Chance scales with Smarts and increases with higher education.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasPoliticalInterest = flags.pursuing_politics or flags.political_aspirant or
		flags.interested_in_politics or flags.community_leader or
		(state.Paths and state.Paths.active == "political") or state.ActivePath == "political"
	local hasPoliticalJob = state.CurrentJob and
		((state.CurrentJob.category or ""):lower() == "government" or
		 (state.CurrentJob.id or ""):lower():find("city_council") or
		 (state.CurrentJob.id or ""):lower():find("mayor"))

	local playerSmarts = (state.Stats and state.Stats.Smarts) or 0
	local playerEducation = state.Education or "none"
	local hasHigherEd = playerEducation == "bachelor" or playerEducation == "master"
		or playerEducation == "law" or playerEducation == "phd"
		or playerEducation == "community"
	local politicalChance = 0
	if hasHigherEd and playerSmarts >= 40 then
		politicalChance = 0.12 + (playerSmarts - 40) * 0.002
	elseif flags.campaign_experience or flags.community_leader then
		politicalChance = 0.10
	end

	if not hasPoliticalInterest and not hasPoliticalJob and age >= 20 and age <= 45
		and not flags.political_discovery_seen
		and politicalChance > 0
		and RANDOM_LOCAL:NextNumber() < politicalChance then
		local discoveryEvent = {
			id = "political_path_discovery",
			title = "🏛️ Political Opportunity",
			emoji = "🏛️",
			text = function(st)
				local name = st.Name or "You"
				return "A local community organizer notices your leadership skills. '" .. name .. ", you have a real gift for bringing people together. Have you ever thought about running for office? The city council election is coming up and we need fresh voices.'"
			end,
			question = "Do you have political ambitions?",
			category = "career",
			oneTime = true,
			weight = 10,
			choices = {
				{ index = 1, text = "🏛️ Yes! I want to make a difference!", effects = { Happiness = 10, Smarts = 3 },
					feedText = "You decided to pursue a career in politics! Your journey to change the world begins now.",
					onResolve = function(st)
						st.Flags = st.Flags or {}
						st.Flags.pursuing_politics = true
						st.Flags.political_aspirant = true
						st.Flags.political_discovery_seen = true
						st.Paths = st.Paths or {}
						if not st.Paths.active or st.Paths.active == "" then
							st.Paths.active = "political"
							st.ActivePath = "political"
							st.Flags.primary_wish_type = st.Flags.primary_wish_type or "political"
						end
					end },
				{ index = 2, text = "🤔 Maybe someday, but not now", effects = { Happiness = 3 },
					feedText = "You appreciated the encouragement but aren't ready for politics yet.",
					onResolve = function(st)
						st.Flags = st.Flags or {}
						st.Flags.political_discovery_seen = true
					end },
				{ index = 3, text = "🙅 Politics isn't for me", effects = { Happiness = 2 },
					feedText = "You politely declined. Politics isn't your calling.",
					onResolve = function(st)
						st.Flags = st.Flags or {}
						st.Flags.political_discovery_seen = true
					end },
			},
		}
		table.insert(selectedEvents, discoveryEvent)
		recordEventShown(state, discoveryEvent)
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ORGANIC DISCOVERY: DOUBLE LIVES PATH
	-- Players should discover the secret agent path through gameplay.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if not hasDoubleLives and age >= 21 and age <= 40
		and not flags.double_lives_discovery_seen
		and not flags.double_lives_path_started
		and (flags.employed or state.CurrentJob)
		and ((state.Stats and state.Stats.Smarts or 0) >= 45)
		and RANDOM_LOCAL:NextNumber() < 0.12 then
		local dlDiscoveryEvent = {
			id = "double_lives_path_discovery",
			title = "🕵️ A Mysterious Proposition",
			emoji = "🕵️",
			text = function(st)
				local job = st.CurrentJob and st.CurrentJob.name or "your job"
				return "After leaving " .. job .. " one evening, a woman in a dark coat approaches you. 'I've been watching you for some time. You have skills that could be... useful. What if I told you there's a world beneath the surface that most people never see? Would you be interested in learning more?'"
			end,
			question = "Do you follow the mysterious stranger?",
			category = "career",
			oneTime = true,
			weight = 8,
			choices = {
				{ index = 1, text = "🕵️ I'm intrigued... tell me more", effects = { Happiness = 8, Smarts = 3 },
					feedText = "You followed the stranger into a new world of secrets and double identities. Your double life begins.",
					onResolve = function(st)
						st.Flags = st.Flags or {}
						st.Flags.double_lives_path_started = true
						st.Flags.pursuing_secret_life = true
						st.Flags.double_lives_aspirant = true
						st.Flags.double_lives_discovery_seen = true
						st.Paths = st.Paths or {}
						if not st.Paths.active or st.Paths.active == "" then
							st.Paths.active = "double_lives"
							st.ActivePath = "double_lives"
						end
					end },
				{ index = 2, text = "🚶 That sounds dangerous. No thanks.", effects = { Happiness = 2 },
					feedText = "You walked away from the mysterious offer. Some doors are better left closed.",
					onResolve = function(st)
						st.Flags = st.Flags or {}
						st.Flags.double_lives_discovery_seen = true
					end },
			},
		}
		table.insert(selectedEvents, dlDiscoveryEvent)
		recordEventShown(state, dlDiscoveryEvent)
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #RACING-PATH: RACING PATH EVENT INJECTION
	-- Racing career events were getting drowned out by regular events.
	-- Players who are in racing need to get racing progression events!
	-- CRITICAL FIX #PATH-INJECT-4: Don't early return for regular racing events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasRacingCareer = state.CurrentJob and 
		((state.CurrentJob.category or ""):lower() == "racing" or 
		 (state.CurrentJob.id or ""):lower():find("racer") or
		 (state.CurrentJob.id or ""):lower():find("driver"))
	local racingFlags = flags.is_racer or flags.racing_career or flags.pro_racer
		or flags.on_racing_path or flags.racing_aspirant or flags.discovered_racing
	-- CRITICAL FIX #RACING-CAR-1: Supercar/luxury car owners should get racing events too!
	-- BUG: "I NEVER GET A RACING EVENT LIKE FOR WHEN I HAVE NICE CARS"
	-- Players who own Ferraris, Lambos, etc. should get street race/car meet/track day events!
	local hasSupercar = flags.supercar_owner or flags.ferrari_owner or flags.lambo_owner 
		or flags.bugatti_owner or flags.mclaren_owner or flags.porsche_owner
	
	if (hasRacingCareer or racingFlags or hasSupercar) and RANDOM_LOCAL:NextNumber() < 0.50 then
		local racingEvents = EventsByCategory["career_racing"] or EventsByCategory["racing"] or {}
		
		if #racingEvents > 0 then
			local eligibleEvents = {}
			for _, event in ipairs(racingEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleEvents, event)
					end
				end
			end
			
			if #eligibleEvents > 0 then
				local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
				print("[LifeEvents] 🏎️ INJECTING RACING PATH EVENT:", chosenEvent.id)
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				-- Only return early for milestone/critical events
				if chosenEvent.isMilestone or chosenEvent.priority == "critical" then
					return selectedEvents
				end
				-- Continue to allow other life events for variety
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #DOUBLE-LIVES-PATH: DOUBLE LIVES/SECRET IDENTITY EVENT INJECTION
	-- Players with secret identities need to get double lives events!
	-- CRITICAL FIX #PATH-INJECT-5: Don't early return for regular double lives events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasSecretIdentity = flags.has_secret_identity or flags.corporate_spy or 
		flags.underground_informant or flags.vigilante or flags.fixer or 
		flags.whistleblower or flags.double_agent
	
	if hasSecretIdentity and not injectedDoubleLivesEvent and RANDOM_LOCAL:NextNumber() < 0.45 then
		local doubleLifeEvents = EventsByCategory["double_life"] or EventsByCategory["secret_identity"] or {}
		-- Also check career category for double life events
		local careerDoubleLife = EventsByCategory["career"] or {}
		for _, evt in ipairs(careerDoubleLife) do
			if evt.tags and type(evt.tags) == "table" then
				for _, tag in ipairs(evt.tags) do
					if tag == "double_life" or tag == "secret" then
						table.insert(doubleLifeEvents, evt)
						break
					end
				end
			end
		end
		
		if #doubleLifeEvents > 0 then
			local eligibleEvents = {}
			for _, event in ipairs(doubleLifeEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleEvents, event)
					end
				end
			end
			
			if #eligibleEvents > 0 then
				local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
				print("[LifeEvents] 🕵️ INJECTING DOUBLE LIVES EVENT:", chosenEvent.id)
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				-- Only return early for milestone/critical events
				if chosenEvent.isMilestone or chosenEvent.priority == "critical" then
					return selectedEvents
				end
				-- Continue to allow other life events for variety
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #105/#116: GUARANTEED PREMIUM EVENT CHECK
	-- For royal/mafia/celebrity players, ensure they get premium events frequently
	-- This runs a 40% chance to force a premium event for engaged premium players
	-- Without this, premium events were being drowned out by regular events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Royal players: 40% chance to get a royal event each year
	if isRoyal(state) and RANDOM_LOCAL:NextNumber() < 0.40 then
		local royalEvents = EventsByCategory["royalty"] or {}
		local eligibleRoyalEvents = {}
		
		for _, event in ipairs(royalEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleRoyalEvents, event)
				end
			end
		end
		
		if #eligibleRoyalEvents > 0 then
			-- Pick a random eligible royal event
			local chosenEvent = eligibleRoyalEvents[RANDOM_LOCAL:NextInteger(1, #eligibleRoyalEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Return early - royal event takes priority
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #WAR-1: Military players AT WAR get military events FREQUENTLY
	-- When deployed or at war, normal life events should be rare - war takes priority!
	-- This makes the war experience feel immersive and realistic
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isAtWar = flags.at_war == true
	local isDeployed = flags.deployed == true
	local isMilitary = state.CurrentJob and (state.CurrentJob.category or ""):lower() == "military"
	
	-- 80% chance to get military event when at war or deployed
	if (isAtWar or isDeployed) and isMilitary and RANDOM_LOCAL:NextNumber() < 0.80 then
		local militaryEvents = EventsByCategory["career_military"] or {}
		local eligibleMilitaryEvents = {}
		
		for _, event in ipairs(militaryEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleMilitaryEvents, event)
				end
			end
		end
		
		if #eligibleMilitaryEvents > 0 then
			local chosenEvent = eligibleMilitaryEvents[RANDOM_LOCAL:NextInteger(1, #eligibleMilitaryEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Military event takes priority when at war!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MIL-BASE: REGULAR MILITARY PERSONNEL GET MILITARY EVENTS!
	-- BUG: Only deployed/at-war soldiers were getting military events.
	-- Regular enlisted soldiers had NO guaranteed military event check!
	-- FIX: Add 70% chance for ANY military personnel to get military events.
	-- NEW SOLDIERS (first 3 years): 90% chance to get military events!
	-- This ensures soldiers get training, PT tests, promotions, barracks life, etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Check how long player has been in military
	local militaryYears = flags.military_years or 0
	local isNewSoldier = militaryYears < 3 or (not flags.basic_training_complete)
	
	-- NEW SOLDIERS get 90% chance, veterans get 70% chance for military events
	local militaryEventChance = isNewSoldier and 0.90 or 0.70
	
	if isMilitary and not isDeployed and not isAtWar and RANDOM_LOCAL:NextNumber() < militaryEventChance then
		local militaryEvents = EventsByCategory["career_military"] or {}
		local eligibleMilitaryEvents = {}
		local priorityEvents = {} -- For high-weight early career events
		
		for _, event in ipairs(militaryEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					-- Prioritize high-weight events for new soldiers
					if event.weight and event.weight >= 80 then
						table.insert(priorityEvents, event)
					else
						table.insert(eligibleMilitaryEvents, event)
					end
				end
			end
		end
		
		-- NEW SOLDIERS: Prioritize basic training and early career events!
		if isNewSoldier and #priorityEvents > 0 then
			local chosenEvent = priorityEvents[RANDOM_LOCAL:NextInteger(1, #priorityEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			-- Increment military years
			flags.military_years = (flags.military_years or 0) + 1
			return selectedEvents -- Priority military event for new soldier
		end
		
		if #eligibleMilitaryEvents > 0 then
			local chosenEvent = eligibleMilitaryEvents[RANDOM_LOCAL:NextInteger(1, #eligibleMilitaryEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			-- Increment military years
			flags.military_years = (flags.military_years or 0) + 1
			return selectedEvents -- Military career event for active duty soldier
		end
	end
	
	-- Track military service years even if no event triggered
	if isMilitary then
		flags.military_years = (flags.military_years or 0) + 1
	end
	end -- scope: path-specific event injection

	do -- scope: life stage event injection
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #SCHOOL-INTERACTIVE-1: SCHOOL EVENT INJECTION FOR STUDENTS!
	-- BUG: "SCHOOL ISNT THAT INTERACTIVE" - School events were almost never firing!
	-- School-age players (5-18) should get school-related events frequently.
	-- 45% chance per year for students to get a school event (test, bully, project, etc.)
	-- This makes school years much more engaging with actual school interactions!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isSchoolAge = age >= 5 and age <= 18
	local isInSchool = isSchoolAge and not flags.dropped_out and not flags.expelled
	local isInCollege = flags.in_college or flags.college_student or flags.in_university
	
	if (isInSchool or isInCollege) and not flags.in_prison and RANDOM_LOCAL:NextNumber() < 0.45 then
		-- Collect school events from multiple categories
		local schoolCategories = { "school", "academics", "creativity", "athletics", "leadership", "experience" }
		local schoolEvents = {}
		for _, catName in ipairs(schoolCategories) do
			local catEvents = EventsByCategory[catName] or {}
			for _, evt in ipairs(catEvents) do
				table.insert(schoolEvents, evt)
			end
		end
		
		-- Also include social events that are school-themed (by ID pattern)
		local socialEvents = EventsByCategory["social"] or {}
		for _, evt in ipairs(socialEvents) do
			local evtId = (evt.id or ""):lower()
			if evtId:find("school") or evtId:find("class") or evtId:find("teacher") 
				or evtId:find("elem_") or evtId:find("middle_") or evtId:find("high_")
				or evtId:find("peer_") or evtId:find("study") or evtId:find("exam") then
				table.insert(schoolEvents, evt)
			end
		end
		
		if #schoolEvents > 0 then
			local eligibleEvents = {}
			for _, event in ipairs(schoolEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleEvents, event)
					end
				end
			end
			
			if #eligibleEvents > 0 then
				local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				-- Don't return early - allow other life events alongside school events
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ASSET-BALANCE-1: BALANCED ASSET EVENT INJECTION!
	-- 
	-- PROBLEM: Asset events (Ferrari, property, etc.) were firing 80-95% of the time,
	-- completely drowning out story arcs, career events, and other life events!
	-- Players complained of boring, repetitive gameplay with only car/property events.
	--
	-- SOLUTION: 
	-- 1. Dramatically reduced base rates (80% → 20%, 65% → 15%, etc.)
	-- 2. Added cooldown: Asset events only fire every 3-5 years, not every year!
	-- 3. Made mutually exclusive: Only ONE asset event category per year max
	-- 4. Story arc priority: Skip asset injection if story arc is pending
	-- 5. Recent purchase boost: Only first 1-2 years after purchase get higher rates
	-- 
	-- This ensures assets MATTER but don't DOMINATE the gameplay experience!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local hasSupercar = flags.ferrari_owner or flags.lambo_owner or flags.bugatti_owner or 
		flags.mclaren_owner or flags.supercar_owner or flags.hypercar_owner
	local hasLuxuryCar = flags.porsche_owner or flags.bentley_owner or flags.rolls_royce_owner or 
		flags.luxury_car or flags.luxury_car_owner
	local hasAnyVehicle = flags.has_car or flags.has_vehicle or flags.car_owner
	local hasLuxuryProperty = flags.mansion_owner or flags.penthouse_owner or flags.estate_owner or
		flags.luxury_homeowner or flags.mega_property_owner
	local hasAnyProperty = flags.homeowner or flags.has_property
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ASSET-BALANCE-2: ASSET EVENT COOLDOWN SYSTEM
	-- Track last asset event age to prevent spamming every single year!
	-- Asset events should be OCCASIONAL highlights, not constant spam.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local lastAssetEventAge = flags.last_asset_event_age or 0
	local yearsSinceAssetEvent = age - lastAssetEventAge
	local assetEventCooldown = 3 -- Minimum years between asset events (was effectively 0!)
	
	-- Skip asset injection entirely if on cooldown (unless VERY recent purchase)
	local yearsSinceVehiclePurchase = flags.last_vehicle_purchase_age and (age - flags.last_vehicle_purchase_age) or 999
	local yearsSincePropertyPurchase = flags.last_property_purchase_age and (age - flags.last_property_purchase_age) or 999
	local veryRecentPurchase = yearsSinceVehiclePurchase <= 1 or yearsSincePropertyPurchase <= 1
	
	-- CRITICAL: Check if story arc events are pending - prioritize those over asset events!
	local hasStoryArcPending = false
	if state.PendingStoryArcs then
		for arcId, arcData in pairs(state.PendingStoryArcs) do
			if arcData.targetAge and age >= arcData.targetAge then
				hasStoryArcPending = true
				break
			end
		end
	end
	
	-- Skip ALL asset event injection if:
	-- 1. Story arc is pending (prioritize narrative content!)
	-- 2. Asset event fired recently AND not a very recent purchase
	local skipAssetInjection = hasStoryArcPending or (yearsSinceAssetEvent < assetEventCooldown and not veryRecentPurchase)
	
	if skipAssetInjection then
		-- Asset events on cooldown or story arc pending - skip to allow other events
		if hasStoryArcPending then
			-- Debug log only for story arc priority
			-- print("[LifeEvents] 📖 Skipping asset injection - story arc pending")
		end
	else
		-- Asset injection allowed - but with MUCH lower rates and mutual exclusivity!
		-- Only ONE asset category can inject per year (using elseif chain)
		local assetEventInjected = false
		
		-- Recent purchase check (only first 1-2 years get any boost)
		local recentVehiclePurchase = yearsSinceVehiclePurchase <= 2
		local recentPropertyPurchase = yearsSincePropertyPurchase <= 2
		
		-- SUPERCAR OWNERS: 20% base chance (40% if purchased within 2 years)
		-- Previously was 80-95%! Way too high, drowning out all other events
		local supercarChance = recentVehiclePurchase and 0.40 or 0.20
		if hasSupercar and not assetEventInjected and RANDOM_LOCAL:NextNumber() < supercarChance then
			local assetEvents = EventsByCategory["assets"] or {}
			local vehicleEvents = EventsByCategory["vehicle"] or {}
			local eligibleEvents = {}
			
			-- Collect supercar-specific asset and vehicle events
			for _, event in ipairs(assetEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					-- Require proper cooldown between same event
					if occurCount == 0 or (not event.oneTime and (event.cooldown or 3) <= (age - (history.lastOccurrence[event.id] or 0))) then
						local eventId = (event.id or ""):lower()
						-- Prioritize supercar-specific events
						if eventId:find("ferrari") or eventId:find("lambo") or eventId:find("bugatti") or
						   eventId:find("mclaren") or eventId:find("supercar") or eventId:find("exotic") then
							table.insert(eligibleEvents, event)
						end
					end
				end
			end
			for _, event in ipairs(vehicleEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or (not event.oneTime and (event.cooldown or 3) <= (age - (history.lastOccurrence[event.id] or 0))) then
						table.insert(eligibleEvents, event)
					end
				end
			end
			
			if #eligibleEvents > 0 then
				local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
				print("[LifeEvents] 🏎️ INJECTING SUPERCAR ASSET EVENT:", chosenEvent.id)
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				assetEventInjected = true
				flags.last_asset_event_age = age -- Track for cooldown!
			end
		
		-- LUXURY CAR OWNERS: 15% base chance (30% if purchased within 2 years)
		-- Previously was 65%! Much too high
		elseif hasLuxuryCar and not assetEventInjected then
			local luxuryCarChance = recentVehiclePurchase and 0.30 or 0.15
			if RANDOM_LOCAL:NextNumber() < luxuryCarChance then
				local assetEvents = EventsByCategory["assets"] or {}
				local vehicleEvents = EventsByCategory["vehicle"] or {}
				local eligibleEvents = {}
				
				for _, event in ipairs(assetEvents) do
					if canEventTrigger(event, state) then
						local occurCount = (history.occurrences[event.id] or 0)
						if occurCount == 0 or (not event.oneTime and (event.cooldown or 3) <= (age - (history.lastOccurrence[event.id] or 0))) then
							local eventId = (event.id or ""):lower()
							if eventId:find("porsche") or eventId:find("luxury") or eventId:find("bentley") or
							   eventId:find("rolls") or eventId:find("car") or eventId:find("vehicle") then
								table.insert(eligibleEvents, event)
							end
						end
					end
				end
				for _, event in ipairs(vehicleEvents) do
					if canEventTrigger(event, state) then
						local occurCount = (history.occurrences[event.id] or 0)
						if occurCount == 0 or (not event.oneTime and (event.cooldown or 3) <= (age - (history.lastOccurrence[event.id] or 0))) then
							table.insert(eligibleEvents, event)
						end
					end
				end
				
				if #eligibleEvents > 0 then
					local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
					print("[LifeEvents] 🚗 INJECTING LUXURY CAR EVENT:", chosenEvent.id)
					table.insert(selectedEvents, chosenEvent)
					recordEventShown(state, chosenEvent)
					assetEventInjected = true
					flags.last_asset_event_age = age
				end
			end
		
		-- ANY VEHICLE OWNER: 10% base chance (25% if purchased within 2 years)
		-- Previously was 45%! Much too high
		elseif hasAnyVehicle and not assetEventInjected then
			local vehicleChance = recentVehiclePurchase and 0.25 or 0.10
			if RANDOM_LOCAL:NextNumber() < vehicleChance then
				local vehicleEvents = EventsByCategory["vehicle"] or {}
				local eligibleEvents = {}
				
				for _, event in ipairs(vehicleEvents) do
					if canEventTrigger(event, state) then
						local occurCount = (history.occurrences[event.id] or 0)
						if occurCount == 0 or (not event.oneTime and (event.cooldown or 3) <= (age - (history.lastOccurrence[event.id] or 0))) then
							table.insert(eligibleEvents, event)
						end
					end
				end
				
				if #eligibleEvents > 0 then
					local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
					print("[LifeEvents] 🚙 INJECTING VEHICLE EVENT:", chosenEvent.id)
					table.insert(selectedEvents, chosenEvent)
					recordEventShown(state, chosenEvent)
					assetEventInjected = true
					flags.last_asset_event_age = age
				end
			end
		end
		
		-- PROPERTY EVENTS: Only inject if no vehicle event was injected (mutual exclusivity!)
		-- This prevents both a car event AND property event in the same year
		if not assetEventInjected then
			-- LUXURY PROPERTY OWNERS: 15% base chance (30% if purchased within 2 years)
			-- Previously was 50%! Much too high
			if hasLuxuryProperty then
				local luxuryPropertyChance = recentPropertyPurchase and 0.30 or 0.15
				if RANDOM_LOCAL:NextNumber() < luxuryPropertyChance then
					local propertyEvents = EventsByCategory["property"] or {}
					local assetEvents = EventsByCategory["assets"] or {}
					local eligibleEvents = {}
					
					for _, event in ipairs(propertyEvents) do
						if canEventTrigger(event, state) then
							local occurCount = (history.occurrences[event.id] or 0)
							if occurCount == 0 or (not event.oneTime and (event.cooldown or 3) <= (age - (history.lastOccurrence[event.id] or 0))) then
								table.insert(eligibleEvents, event)
							end
						end
					end
					for _, event in ipairs(assetEvents) do
						if canEventTrigger(event, state) then
							local occurCount = (history.occurrences[event.id] or 0)
							if occurCount == 0 or (not event.oneTime and (event.cooldown or 3) <= (age - (history.lastOccurrence[event.id] or 0))) then
								local eventId = (event.id or ""):lower()
								if eventId:find("mansion") or eventId:find("penthouse") or eventId:find("property") or
								   eventId:find("estate") or eventId:find("luxury_home") then
									table.insert(eligibleEvents, event)
								end
							end
						end
					end
					
					if #eligibleEvents > 0 then
						local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
						print("[LifeEvents] 🏰 INJECTING LUXURY PROPERTY EVENT:", chosenEvent.id)
						table.insert(selectedEvents, chosenEvent)
						recordEventShown(state, chosenEvent)
						assetEventInjected = true
						flags.last_asset_event_age = age
					end
				end
			
			-- ANY PROPERTY OWNER: 8% base chance (20% if purchased within 2 years)
			-- Previously was 30%! Reduced significantly
			elseif hasAnyProperty then
				local propertyChance = recentPropertyPurchase and 0.20 or 0.08
				if RANDOM_LOCAL:NextNumber() < propertyChance then
					local propertyEvents = EventsByCategory["property"] or {}
					local eligibleEvents = {}
					
					for _, event in ipairs(propertyEvents) do
						if canEventTrigger(event, state) then
							local occurCount = (history.occurrences[event.id] or 0)
							if occurCount == 0 or (not event.oneTime and (event.cooldown or 3) <= (age - (history.lastOccurrence[event.id] or 0))) then
								table.insert(eligibleEvents, event)
							end
						end
					end
					
					if #eligibleEvents > 0 then
						local chosenEvent = eligibleEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEvents)]
						print("[LifeEvents] 🏠 INJECTING PROPERTY EVENT:", chosenEvent.id)
						table.insert(selectedEvents, chosenEvent)
						recordEventShown(state, chosenEvent)
						assetEventInjected = true
						flags.last_asset_event_age = age
					end
				end
			end
		end
	end -- End of asset injection allowed block
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #YOUTH-1: YOUTH ATHLETICS EVENTS FOR AGES 4-18!
	-- User feedback: "ONLY IF I HAVE ATHLETIC TRAIT FROM DO ATHLETIC STUFF AS A KID"
	-- 
	-- SMART LOGIC:
	-- Ages 4-7: DISCOVERY phase - 25% base chance (anyone can discover they like sports)
	-- Ages 8-18: DEVELOPMENT phase - Only triggers if player has shown athletic interest!
	--            Must have flags like: athletic_kid, likes_sports, on_sports_team, etc.
	-- 
	-- This creates a proper progression:
	-- 1. Young kid (4-7) gets "discovery" events asking if they like sports
	-- 2. If they say yes, they get athletic flags
	-- 3. Older kids (8-18) with athletic flags get more sports events
	-- 4. Kids who said "no" to sports don't get spammed with sports events
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isYouthAthleticsAge = age >= 4 and age <= 18
	local isDiscoveryAge = age >= 4 and age <= 7
	local isDevelopmentAge = age >= 8 and age <= 18
	
	-- Check if player has already shown athletic interest (from previous choices)
	local hasAthleticInterest = flags.athletic_kid or flags.likes_sports or flags.sporty_kid or
		flags.active_kid or flags.natural_athlete or flags.athletic_talent or
		flags.plays_basketball or flags.plays_football or flags.plays_baseball or flags.plays_soccer or
		flags.on_sports_team or flags.school_sports or flags.youth_sports or
		flags.loves_running or flags.loves_swimming or flags.athletic_discovered
	
	-- Check if player has explicitly rejected sports
	-- CRITICAL FIX: Added prefers_non_sports and declined_sports from sports_preference_choice event
	local hatesSports = flags.hates_sports or flags.prefers_quiet or flags.prefers_studying or 
					   flags.prefers_non_sports or flags.declined_sports
	
	-- Determine if we should try youth athletics
	local shouldTryYouthAthletics = false
	local youthAthleticsChance = 0
	
	if isDiscoveryAge and not hatesSports then
		-- DISCOVERY PHASE: Low chance for anyone to discover sports interest
		-- Even non-athletic kids might discover they enjoy running/playing
		shouldTryYouthAthletics = true
		youthAthleticsChance = 0.25 -- 25% base chance
		
		-- Higher chance if they already showed some interest
		if hasAthleticInterest then
			youthAthleticsChance = 0.50 -- 50% if already interested
		end
	elseif isDevelopmentAge and hasAthleticInterest and not hatesSports then
		-- DEVELOPMENT PHASE: Only for kids who have shown athletic interest!
		shouldTryYouthAthletics = true
		youthAthleticsChance = 0.45 -- 45% chance for athletic kids
		
		-- Even higher for very athletic kids
		if flags.natural_athlete or flags.athletic_talent or flags.on_sports_team then
			youthAthleticsChance = 0.60 -- 60% for talented/team players
		end
	end
	
	if shouldTryYouthAthletics and RANDOM_LOCAL:NextNumber() < youthAthleticsChance then
		local youthAthEvents = EventsByCategory["youth_athletics"] or {}
		local eligibleYouthEvents = {}
		
		-- CRITICAL FIX #YOUTH-SMART-1: Smart event selection based on player's chosen sport!
		-- Prioritize events matching the sport they chose in sports_preference_choice
		local chosenSport = flags.chosen_sport
		local playsBasketball = flags.plays_basketball
		local playsFootball = flags.plays_football
		local playsSoccer = flags.plays_soccer
		local playsBaseball = flags.plays_baseball
		
		for _, event in ipairs(youthAthEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					local eventId = (event.id or ""):lower()
					
					-- Prioritize sport-specific events matching player's choice
					if (playsBasketball and eventId:find("basketball")) or (playsFootball and eventId:find("football"))
						or (playsSoccer and eventId:find("soccer")) or (playsBaseball and eventId:find("baseball")) then
						table.insert(eligibleYouthEvents, event)
						table.insert(eligibleYouthEvents, event) -- Add twice for higher priority
					else
						-- General athletic events - always include
						table.insert(eligibleYouthEvents, event)
					end
				end
			end
		end
		
		if #eligibleYouthEvents > 0 then
			local chosenEvent = eligibleYouthEvents[RANDOM_LOCAL:NextInteger(1, #eligibleYouthEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Youth athletics takes priority for athletic kids!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #EARLY-1: EARLY LIFE EVENTS FOR AGES 0-12!
	-- User complaint: "age 5-18 is basically always the same, no variety"
	-- BUG: EarlyLifeEvents (113 events!) existed but weren't getting priority selection
	-- FIX: Add chance for ages 0-12 to get childhood/early_life events FIRST!
	-- CRITICAL FIX #VARIETY-7: Reduced from 50% to 35% and added category rotation!
	-- This prevents early_life from dominating and allows other events through!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isEarlyLifeAge = age >= 0 and age <= 12
	
	-- VARIETY: Alternate between early_life priority and letting other events through
	-- This creates different event sequences across playthroughs
	local earlyLifeChance = 0.35 -- Reduced from 0.50 for more variety
	-- Add age-based variation: younger kids get more childhood events, older get more variety
	if age >= 8 and age <= 12 then
		earlyLifeChance = 0.25 -- Even lower for older kids to get school/social events
	end
	
	if isEarlyLifeAge and RANDOM_LOCAL:NextNumber() < earlyLifeChance then
		-- Try early_life category first, then childhood
		local earlyEvents = EventsByCategory["early_life"] or {}
		local childhoodEvents = EventsByCategory["childhood"] or {}
		local eligibleEarlyEvents = {}
		
		-- Collect early_life events
		for _, event in ipairs(earlyEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleEarlyEvents, event)
				end
			end
		end
		
		-- Also include childhood events for variety
		for _, event in ipairs(childhoodEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleEarlyEvents, event)
				end
			end
		end
		
		if #eligibleEarlyEvents > 0 then
			local chosenEvent = eligibleEarlyEvents[RANDOM_LOCAL:NextInteger(1, #eligibleEarlyEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Early life events take priority for children!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #SCHOOL-VARIETY-1: SCHOOL EVENTS FOR AGES 5-18!
	-- BUG: "age 5-18 is basically always the same, no classmate hits you or cheating"
	-- FIX: Add 30% chance for school-age players to get school/academics events!
	-- This ensures school drama, bullying, cheating, friendship events happen!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isSchoolAge = age >= 5 and age <= 18
	
	if isSchoolAge and RANDOM_LOCAL:NextNumber() < 0.30 then
		local schoolEvents = EventsByCategory["school"] or {}
		local academicsEvents = EventsByCategory["academics"] or {}
		local conflictEvents = EventsByCategory["conflict"] or {}
		local eligibleSchoolEvents = {}
		
		-- Collect school events
		for _, event in ipairs(schoolEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleSchoolEvents, event)
				end
			end
		end
		
		-- Also include academics events
		for _, event in ipairs(academicsEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleSchoolEvents, event)
				end
			end
		end
		
		-- Include conflict events for drama (bullying, fighting, etc.)
		for _, event in ipairs(conflictEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleSchoolEvents, event)
				end
			end
		end
		
		if #eligibleSchoolEvents > 0 then
			local chosenEvent = eligibleSchoolEvents[RANDOM_LOCAL:NextInteger(1, #eligibleSchoolEvents)]
			print("[LifeEvents] 🏫 INJECTING SCHOOL/ACADEMICS EVENT:", chosenEvent.id)
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- School events add variety for students!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- COLLEGE EVENTS INJECTION FOR ENROLLED STUDENTS (ages 18-25)
	-- Mirrors the school injection above but for college students.
	-- Ensures major declaration, college parties, all-nighters, etc. actually fire.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isCollegeStudent = (flags.in_college or flags.college_student or flags.in_university)
		and age >= 18 and age <= 25
	
	if isCollegeStudent and RANDOM_LOCAL:NextNumber() < 0.40 then
		local academicsEvents = EventsByCategory["academics"] or {}
		local educationEvents = EventsByCategory["education"] or {}
		local eligibleCollegeEvents = {}
		
		for _, event in ipairs(academicsEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleCollegeEvents, event)
					if event.priority == "high" then
						table.insert(eligibleCollegeEvents, event)
						table.insert(eligibleCollegeEvents, event)
					end
				end
			end
		end
		
		for _, event in ipairs(educationEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					local eventId = (event.id or ""):lower()
					if eventId:find("college") or eventId:find("university") or eventId:find("major") then
						table.insert(eligibleCollegeEvents, event)
					end
				end
			end
		end
		
		if #eligibleCollegeEvents > 0 then
			local chosenEvent = eligibleCollegeEvents[RANDOM_LOCAL:NextInteger(1, #eligibleCollegeEvents)]
			print("[LifeEvents] 🎓 INJECTING COLLEGE/ACADEMICS EVENT:", chosenEvent.id)
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CHAIN-5: TECH/CODING CHAIN EVENTS FOR PASSIONATE CODERS!
	-- BUG: "I chose coding passion but no chain events happen for coding into hacker"
	-- FIX: 45% chance for tech-passionate kids to get coding chain events!
	-- Creates chain: coding passion → teen_coding_project → script kiddie → hacker
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isTechChainAge = age >= 10 and age <= 18
	local hasTechPassionForChain = flags.passionate_coder or flags.tech_talent or 
		flags.coding_interest or flags.future_developer or flags.loves_coding or
		flags.passionate_gamer or flags.gaming_interest or flags.passionate_scientist
	
	if isTechChainAge and hasTechPassionForChain and RANDOM_LOCAL:NextNumber() < 0.45 then
		local hobbyEvents = EventsByCategory["hobbies"] or {}
		local techEvents = EventsByCategory["career_tech"] or {}
		local eligibleTechEvents = {}
		
		-- Collect tech-related hobby events (teen_coding_project, teen_gaming_tournament, etc.)
		for _, event in ipairs(hobbyEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					local eventId = (event.id or ""):lower()
					-- Prioritize coding/gaming/tech events
					if eventId:find("coding") or eventId:find("tech") or eventId:find("game") or
					   eventId:find("computer") or eventId:find("app") or eventId:find("hack") then
						table.insert(eligibleTechEvents, event)
						table.insert(eligibleTechEvents, event) -- Add twice for priority
					elseif eventId:find("project") or eventId:find("build") then
						table.insert(eligibleTechEvents, event)
					end
				end
			end
		end
		
		-- Also include career_tech events for older teens
		if age >= 14 then
			for _, event in ipairs(techEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleTechEvents, event)
					end
				end
			end
		end
		
		if #eligibleTechEvents > 0 then
			local chosenEvent = eligibleTechEvents[RANDOM_LOCAL:NextInteger(1, #eligibleTechEvents)]
			print("[LifeEvents] 💻 INJECTING TECH/CODING CHAIN EVENT:", chosenEvent.id)
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Tech passion chain events!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CHAIN-6: CONTENT CREATOR CHAIN EVENTS!
	-- BUG: "Hidden talent clicked I love creating content and nothing happens"
	-- FIX: 40% chance for creator-passionate kids to get creator chain events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isCreatorChainAge = age >= 12 and age <= 25
	local hasCreatorPassionForChain = flags.performer_talent or flags.natural_performer or
		flags.passionate_performer or flags.content_creator_talent or 
		flags.loves_creating_content or flags.influencer_interest
	
	if isCreatorChainAge and hasCreatorPassionForChain and RANDOM_LOCAL:NextNumber() < 0.40 then
		local creativeEvents = EventsByCategory["career_creative"] or {}
		local entertainmentEvents = EventsByCategory["career_entertainment"] or {}
		local eligibleCreatorEvents = {}
		
		-- Collect creator/entertainment events
		for _, event in ipairs(creativeEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleCreatorEvents, event)
				end
			end
		end
		
		for _, event in ipairs(entertainmentEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleCreatorEvents, event)
				end
			end
		end
		
		if #eligibleCreatorEvents > 0 then
			local chosenEvent = eligibleCreatorEvents[RANDOM_LOCAL:NextInteger(1, #eligibleCreatorEvents)]
			print("[LifeEvents] 📱 INJECTING CREATOR CHAIN EVENT:", chosenEvent.id)
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Creator passion chain events!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CHAIN-30: MUSIC PASSION CHAIN EVENTS!
	-- BUG: Music passion doesn't chain properly to music career events
	-- FIX: 40% chance for music-passionate kids to get music chain events!
	-- Creates chain: music passion → teen_music_performance → local_musician → etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isMusicChainAge = age >= 10 and age <= 25
	local hasMusicPassionForChain = flags.passionate_performer or flags.musical_talent or
		flags.pursuing_music or flags.music_passion or flags.passionate_musician or
		flags.instrument_player or flags.plays_piano or flags.plays_guitar or flags.plays_drums or
		flags.started_music_lessons or flags.in_a_band or flags.band_kid
	
	if isMusicChainAge and hasMusicPassionForChain and RANDOM_LOCAL:NextNumber() < 0.40 then
		local musicEvents = EventsByCategory["career_music"] or {}
		local hobbyEvents = EventsByCategory["hobbies"] or {}
		local eligibleMusicEvents = {}
		
		-- Collect music career events
		for _, event in ipairs(musicEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleMusicEvents, event)
				end
			end
		end
		
		-- Also check hobbies for music-related events like teen_music_performance
		for _, event in ipairs(hobbyEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					local eventId = (event.id or ""):lower()
					if eventId:find("music") or eventId:find("band") or eventId:find("instrument") or
					   eventId:find("perform") or eventId:find("concert") or eventId:find("gig") then
						table.insert(eligibleMusicEvents, event)
					end
				end
			end
		end
		
		if #eligibleMusicEvents > 0 then
			local chosenEvent = eligibleMusicEvents[RANDOM_LOCAL:NextInteger(1, #eligibleMusicEvents)]
			print("[LifeEvents] 🎵 INJECTING MUSIC CHAIN EVENT:", chosenEvent.id)
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Music passion chain events!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #TEEN-1: TEEN EVENTS FOR AGES 13-17!
	-- BUG: Teen events (137+) existed but weren't getting priority selection
	-- FIX: Add chance for ages 13-17 to get teen-specific events FIRST!
	-- CRITICAL FIX #VARIETY-8: Reduced from 45% to 35% and added event rotation!
	-- This allows more event types (career, relationship, hobby) to come through!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isTeenAge = age >= 13 and age <= 17
	
	-- VARIETY: Lower chance to allow career/social/hobby events through
	local teenChance = 0.35 -- Reduced from 0.45 for more variety
	-- Add a "force variety" check: if we've had too many teen events recently, skip
	local recentTeenEvents = history.categoryCount and history.categoryCount["teen"] or 0
	if recentTeenEvents > 3 then
		teenChance = 0.20 -- Lower chance if we've had many teen events
	end
	
	if isTeenAge and RANDOM_LOCAL:NextNumber() < teenChance then
		local teenEvents = EventsByCategory["teen"] or {}
		local schoolEvents = EventsByCategory["school"] or {}
		local eligibleTeenEvents = {}
		
		-- Collect teen events
		for _, event in ipairs(teenEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleTeenEvents, event)
				end
			end
		end
		
		-- Also include school events for variety
		for _, event in ipairs(schoolEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleTeenEvents, event)
				end
			end
		end
		
		if #eligibleTeenEvents > 0 then
			local chosenEvent = eligibleTeenEvents[RANDOM_LOCAL:NextInteger(1, #eligibleTeenEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Teen events take priority for teenagers!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #TEEN-JOB-1: TEEN JOB EVENTS FOR YOUNG WORKERS!
	-- BUG: Teens with jobs (background_actor, street_performer, etc.) weren't getting
	-- age-appropriate job events! They only got generic career events.
	-- FIX: Add 40% chance for teen workers to get entertainment/music career events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isTeenWorker = isTeenAge and state.CurrentJob and (state.Age or 0) >= 10
	
	if isTeenWorker and RANDOM_LOCAL:NextNumber() < 0.40 then
		local jobCategory = (state.CurrentJob.category or ""):lower()
		local jobId = (state.CurrentJob.id or ""):lower()
		local eligibleJobEvents = {}
		
		-- Check what type of teen job they have
		if jobId:find("background") or jobId:find("actor") or jobId:find("extra") then
			-- Acting career - get acting events
			local actingEvents = EventsByCategory["career_acting"] or {}
			local entertainmentEvents = EventsByCategory["career_entertainment"] or {}
			
			for _, event in ipairs(actingEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleJobEvents, event)
					end
				end
			end
			for _, event in ipairs(entertainmentEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleJobEvents, event)
					end
				end
			end
			
		elseif jobId:find("street_performer") or jobId:find("musician") or jobId:find("performer") then
			-- Music career - get music events
			local musicEvents = EventsByCategory["career_music"] or {}
			local entertainmentEvents = EventsByCategory["career_entertainment"] or {}
			
			for _, event in ipairs(musicEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleJobEvents, event)
					end
				end
			end
			for _, event in ipairs(entertainmentEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleJobEvents, event)
					end
				end
			end
			
		elseif jobId:find("go_kart") or jobId:find("racer") then
			-- Racing career - get racing events
			local racingEvents = EventsByCategory["career_racing"] or {}
			
			for _, event in ipairs(racingEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleJobEvents, event)
					end
				end
			end
		end
		
		if #eligibleJobEvents > 0 then
			local chosenEvent = eligibleJobEvents[RANDOM_LOCAL:NextInteger(1, #eligibleJobEvents)]
			print("[LifeEvents] 🎬 INJECTING TEEN JOB EVENT:", chosenEvent.id, "for job:", state.CurrentJob.id)
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Teen job events help career progression!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #COLLEGE-1: COLLEGE SPORTS FOR AGES 17-23 WITH ATHLETIC BACKGROUND!
	-- BUG: College sports events weren't triggering for players with varsity backgrounds
	-- FIX: Add 40% chance for college-age players with athletic flags to get college sports events!
	-- CRITICAL FIX #SPORTS-FLAG-1: Now checks for sport-specific flags from youth choice events!
	-- Flags: plays_basketball, plays_football, plays_soccer, plays_baseball, dedicated_athlete
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isCollegeAge = age >= 17 and age <= 24
	
	-- CRITICAL FIX: Check for sport-specific flags from youth sports choice events!
	-- These are set by sports_preference_choice event and sports_commitment_check
	local hasBasketballPath = flags.plays_basketball or flags.varsity_basketball or 
		flags.school_basketball or flags.aau_player or flags.basketball_talent
	local hasFootballPath = flags.plays_football or flags.varsity_football or 
		flags.school_football or flags.football_star or flags.football_talent
	local hasBaseballPath = flags.plays_baseball or flags.varsity_baseball or 
		flags.school_baseball or flags.baseball_talent or flags.travel_baseball
	local hasSoccerPath = flags.plays_soccer or flags.varsity_soccer or 
		flags.school_soccer or flags.soccer_talent
	
	-- Generic athletic background (fallback)
	local hasAthleticBackground = flags.athletic_kid or flags.varsity_athlete or 
		flags.school_sports or flags.on_sports_team or flags.athletic_talent or
		flags.college_athlete or flags.scholarship_athlete or flags.dedicated_athlete or
		flags.passionate_athlete or flags.sporty_kid or flags.varsity_potential or
		hasBasketballPath or hasFootballPath or hasBaseballPath or hasSoccerPath
	
	-- Higher chance (45%) if they chose a specific sport and committed to it
	local hasCommittedToSport = flags.dedicated_athlete or flags.passionate_athlete or 
		flags.varsity_potential or flags.elite_potential
	local collegeSportsChance = hasCommittedToSport and 0.45 or 0.35
	
	if isCollegeAge and hasAthleticBackground and RANDOM_LOCAL:NextNumber() < collegeSportsChance then
		local collegeSportsEvents = EventsByCategory["college_sports"] or {}
		local eligibleCollegeSports = {}
		
		-- CRITICAL FIX: Prioritize events matching the player's chosen sport!
		for _, event in ipairs(collegeSportsEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					-- Weight events matching player's sport more highly
					local eventId = (event.id or ""):lower()
					if (hasBasketballPath and eventId:find("basketball")) or (hasFootballPath and eventId:find("football")) or (hasBaseballPath and eventId:find("baseball")) then
						-- Add multiple times for higher weight
						table.insert(eligibleCollegeSports, event)
						table.insert(eligibleCollegeSports, event)
					end
					
					-- Always add once for variety
					table.insert(eligibleCollegeSports, event)
				end
			end
		end
		
		if #eligibleCollegeSports > 0 then
			local chosenEvent = eligibleCollegeSports[RANDOM_LOCAL:NextInteger(1, #eligibleCollegeSports)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- College sports takes priority for college athletes!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #LAW-2: LAW PROFESSIONALS GET LAW CAREER EVENTS!
	-- BUG: Lawyers, judges, prosecutors weren't getting their career events
	-- FIX: 45% chance for law professionals to get career_law events
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isLawJob = state.CurrentJob and (
		(state.CurrentJob.category or ""):lower() == "law" or
		(state.CurrentJob.id or ""):lower():find("lawyer") or
		(state.CurrentJob.id or ""):lower():find("attorney") or
		(state.CurrentJob.id or ""):lower():find("paralegal") or
		(state.CurrentJob.id or ""):lower():find("judge") or
		(state.CurrentJob.id or ""):lower():find("prosecutor") or
		(state.CurrentJob.id or ""):lower():find("legal")
	)
	
	if isLawJob and RANDOM_LOCAL:NextNumber() < 0.45 then
		local lawEvents = EventsByCategory["career_law"] or {}
		local eligibleLawEvents = {}
		
		for _, event in ipairs(lawEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleLawEvents, event)
				end
			end
		end
		
		if #eligibleLawEvents > 0 then
			local chosenEvent = eligibleLawEvents[RANDOM_LOCAL:NextInteger(1, #eligibleLawEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Law career events take priority for legal professionals!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #GOVT-2: GOVERNMENT WORKERS GET GOVERNMENT CAREER EVENTS!
	-- BUG: Firefighters, postal workers, politicians weren't getting their career events
	-- FIX: 45% chance for government workers to get career_government events
	-- Excludes police (handled by career_police)
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isGovernmentJob = state.CurrentJob and (
		(state.CurrentJob.category or ""):lower() == "government"
	)
	local isPoliceJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("police") or
		(state.CurrentJob.id or ""):lower():find("detective") or
		(state.CurrentJob.id or ""):lower():find("fbi") or
		(state.CurrentJob.id or ""):lower():find("cia")
	)
	
	-- Government jobs (excluding police which has its own events)
	-- Political path players get a higher chance (65%) for government career events
	local govtChance = 0.45
	if state.ActivePath == "political" or (state.Paths and state.Paths.active == "political") then
		govtChance = 0.65
	end
	if isGovernmentJob and not isPoliceJob and RANDOM_LOCAL:NextNumber() < govtChance then
		local govtEvents = EventsByCategory["career_government"] or {}
		local eligibleGovtEvents = {}
		
		for _, event in ipairs(govtEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleGovtEvents, event)
				end
			end
		end
		
		if #eligibleGovtEvents > 0 then
			-- Weighted selection: events with higher weight are more likely to fire
			local totalWeight = 0
			for _, evt in ipairs(eligibleGovtEvents) do
				totalWeight = totalWeight + (evt.weight or 5)
			end
			local roll = RANDOM_LOCAL:NextNumber() * totalWeight
			local cumulative = 0
			local chosenEvent = eligibleGovtEvents[1]
			for _, evt in ipairs(eligibleGovtEvents) do
				cumulative = cumulative + (evt.weight or 5)
				if roll <= cumulative then
					chosenEvent = evt
					break
				end
			end
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #COLLEGE-SPORTS-1: College athletes get college sports events!
	-- BUG: Walk-on players and scholarship athletes weren't getting follow-up events
	-- After making the team, players need conference tournaments, March Madness, etc.
	-- 45% chance for college athletes to get college_sports events
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isCollegeAthlete = flags.college_athlete == true or 
							 flags.college_basketball == true or 
							 flags.college_football == true or
							 flags.college_baseball == true or
							 flags.scholarship_athlete == true or
							 flags.walkon_player == true
	local isCollegeAge = age >= 18 and age <= 24
	
	-- 45% chance to get college sports event when you're a college athlete
	if isCollegeAthlete and isCollegeAge and RANDOM_LOCAL:NextNumber() < 0.45 then
		local collegeSportsEvents = EventsByCategory["college_sports"] or {}
		local eligibleCollegeEvents = {}
		
		for _, event in ipairs(collegeSportsEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleCollegeEvents, event)
				end
			end
		end
		
		if #eligibleCollegeEvents > 0 then
			local chosenEvent = eligibleCollegeEvents[RANDOM_LOCAL:NextInteger(1, #eligibleCollegeEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- College sports events take priority for student-athletes!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #NBA-2: NBA players get NBA career events frequently
	-- When you're in the NBA, your career should be the focus of your life!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isNBAPlayer = flags.nba_player == true
	local hasNBAJob = state.CurrentJob and (state.CurrentJob.id or ""):lower():find("nba")
	
	-- 50% chance to get NBA event when you're an NBA player
	if (isNBAPlayer or hasNBAJob) and RANDOM_LOCAL:NextNumber() < 0.50 then
		local nbaEvents = EventsByCategory["career_nba"] or {}
		local eligibleNBAEvents = {}
		
		for _, event in ipairs(nbaEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleNBAEvents, event)
				end
			end
		end
		
		if #eligibleNBAEvents > 0 then
			local chosenEvent = eligibleNBAEvents[RANDOM_LOCAL:NextInteger(1, #eligibleNBAEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #NFL-2: NFL players get NFL career events frequently
	-- When you're in the NFL, your career should be the focus of your life!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isNFLPlayer = flags.nfl_player == true
	local hasNFLJob = state.CurrentJob and (state.CurrentJob.id or ""):lower():find("nfl")
	
	-- 50% chance to get NFL event when you're an NFL player
	if (isNFLPlayer or hasNFLJob) and RANDOM_LOCAL:NextNumber() < 0.50 then
		local nflEvents = EventsByCategory["career_nfl"] or {}
		local eligibleNFLEvents = {}
		
		for _, event in ipairs(nflEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleNFLEvents, event)
				end
			end
		end
		
		if #eligibleNFLEvents > 0 then
			local chosenEvent = eligibleNFLEvents[RANDOM_LOCAL:NextInteger(1, #eligibleNFLEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CAREERS-1: ALL CAREER TYPES GET PRIORITY EVENT SELECTION!
	-- User complaint: "MY OTHER JOBS DON'T WORK STILL... EVENTS DON'T POPUP"
	-- BUG: Only military, NBA, NFL had priority event selection
	-- FIX: Add 35% priority chance for ALL major career categories!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if state.CurrentJob then
		local jobCategory = (state.CurrentJob.category or ""):lower()
		local jobId = (state.CurrentJob.id or ""):lower()
		
		-- Map job categories to event categories
		local careerCategoryMap = {
			tech = "career_tech",
			medical = "career_medical",
			trades = "career_trades",
			service = "career_service",
			office = "career_office",
			education = "career_education",
			science = "career_science",
			creative = "career_creative",
			finance = "career_finance",
			entertainment = "career_entertainment",
			sports = "career_sports",
			racing = "career_racing",
			hacker = "career_hacker",
			criminal = "career_criminal",
			military = "career_military",
			law = "career_law",
			gaming = "career_gaming",
			esports = "career_gaming",
		}
		
		local eventCategory = careerCategoryMap[jobCategory]
		
		-- Also check by job ID patterns
		if not eventCategory then
			if jobId:find("developer") or jobId:find("engineer") or jobId:find("tech") or jobId:find("it_") then
				eventCategory = "career_tech"
			elseif jobId:find("doctor") or jobId:find("nurse") or jobId:find("medical") or jobId:find("surgeon") or jobId:find("emt") then
				eventCategory = "career_medical"
			elseif jobId:find("plumber") or jobId:find("electrician") or jobId:find("mechanic") or jobId:find("construction") or jobId:find("welder") then
				eventCategory = "career_trades"
			elseif jobId:find("waiter") or jobId:find("server") or jobId:find("bartender") or jobId:find("barista") then
				eventCategory = "career_service"
			elseif jobId:find("teacher") or jobId:find("professor") or jobId:find("principal") then
				eventCategory = "career_education"
			elseif jobId:find("scientist") or jobId:find("researcher") or jobId:find("lab") then
				eventCategory = "career_science"
			elseif jobId:find("designer") or jobId:find("artist") or jobId:find("writer") or jobId:find("journalist") then
				eventCategory = "career_creative"
			elseif jobId:find("accountant") or jobId:find("banker") or jobId:find("analyst") or jobId:find("financial") then
				eventCategory = "career_finance"
			elseif jobId:find("actor") or jobId:find("actress") then
				eventCategory = "career_acting"
			elseif jobId:find("rapper") or jobId:find("musician") or jobId:find("singer") or jobId:find("music")
				or jobId:find("streamer") or jobId:find("influencer") or jobId:find("content") or jobId:find("model") then
				eventCategory = "career_entertainment"
			elseif jobId:find("racer") or jobId:find("driver") then
				eventCategory = "career_racing"
			elseif jobId:find("enforcer") or jobId:find("hitman") or jobId:find("muscle") or jobId:find("mafia") or jobId:find("mob") then
				eventCategory = "career_mafia"
			elseif jobId:find("dealer") or jobId:find("hustler") or jobId:find("smuggler") or jobId:find("thief") then
				eventCategory = "career_criminal"
			elseif jobId:find("military") or jobId:find("army") or jobId:find("marine") or jobId:find("navy") or jobId:find("soldier") then
				eventCategory = "career_military"
			elseif jobId:find("lawyer") or jobId:find("attorney") or jobId:find("judge") or jobId:find("paralegal") then
				eventCategory = "career_law"
			elseif jobId:find("gamer") or jobId:find("esport") then
				eventCategory = "career_gaming"
			end
		end
		
		-- 35% chance to get career-specific event for any matched category
		if eventCategory and RANDOM_LOCAL:NextNumber() < 0.35 then
			local careerEvents = EventsByCategory[eventCategory] or {}
			local eligibleCareerEvents = {}
			
			for _, event in ipairs(careerEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleCareerEvents, event)
					end
				end
			end
			
			if #eligibleCareerEvents > 0 then
				local chosenEvent = eligibleCareerEvents[RANDOM_LOCAL:NextInteger(1, #eligibleCareerEvents)]
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				return selectedEvents -- Career-specific event takes priority!
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #602: Mafia event selection requires STRICT in_mob verification
	-- User complaint: "IT SAID I WAS IN MAFIA BUT IM NOT IN MAFIA"
	-- This ensures mafia events ONLY trigger for actual mafia members
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isInMob = flags.in_mob == true -- STRICT check - must be exactly true, not truthy
	local hasMobState = state.MobState and state.MobState.inMob == true
	local hasMafiaGamepass = flags.mafia_gamepass == true
	
	-- Must have at least ONE concrete indicator of mafia membership
	local isActuallyInMafia = isInMob or hasMobState
	
	-- 35% chance to get a mafia event each year IF player is actually in mafia
	if isActuallyInMafia and hasMafiaGamepass and RANDOM_LOCAL:NextNumber() < 0.35 then
		local mafiaEvents = EventsByCategory["mafia"] or {}
		-- CRITICAL FIX: Also include career_mafia (EnforcerEvents) in the mafia event pool!
		-- EnforcerEvents use category "career_mafia" which was removed from static StageCategories.
		-- They must be included here so mafia members can get enforcer events alongside story events.
		local enforcerEvents = EventsByCategory["career_mafia"] or {}
		local eligibleMafiaEvents = {}
		
		-- Collect from both mafia and career_mafia pools
		local allMafiaEvents = {}
		for _, event in ipairs(mafiaEvents) do
			table.insert(allMafiaEvents, event)
		end
		for _, event in ipairs(enforcerEvents) do
			table.insert(allMafiaEvents, event)
		end
		
		for _, event in ipairs(allMafiaEvents) do
			-- CRITICAL: Skip events that explicitly require in_mob if player doesn't have it
			local eventRequiresInMob = event.requiresFlags and event.requiresFlags.in_mob
			local condRequiresInMob = event.conditions and event.conditions.requiresFlags and event.conditions.requiresFlags.in_mob
			
			local shouldSkip = false
			if eventRequiresInMob or condRequiresInMob then
				-- Event requires in_mob - verify player ACTUALLY has it
				if not isInMob and not hasMobState then
					-- Skip this event - player isn't actually in mob
					shouldSkip = true
				end
			end
			
			if not shouldSkip and canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleMafiaEvents, event)
				end
			end
		end
		
		if #eligibleMafiaEvents > 0 then
			local chosenEvent = eligibleMafiaEvents[RANDOM_LOCAL:NextInteger(1, #eligibleMafiaEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end
	
	-- Celebrity players: 35% chance to get a celebrity event each year
	local hasFameCareer = flags.fame_career or (state.FameState and state.FameState.careerPath)
	if hasFameCareer and RANDOM_LOCAL:NextNumber() < 0.35 then
		local celebEvents = EventsByCategory["celebrity"] or {}
		local eligibleCelebEvents = {}
		
		for _, event in ipairs(celebEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleCelebEvents, event)
				end
			end
		end
		
		if #eligibleCelebEvents > 0 then
			-- CRITICAL FIX #433: Was using celebEvents instead of eligibleCelebEvents!
			-- This could pick an ineligible event or cause index out of bounds
			local chosenEvent = eligibleCelebEvents[RANDOM_LOCAL:NextInteger(1, #eligibleCelebEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CAREER-UNIVERSAL: ALL CAREER TYPES GET CAREER-SPECIFIC EVENTS!
	-- BUG: Only special careers (NBA, NFL, Military, Mafia, etc) had priority boosts.
	-- Regular careers (medical, police, tech, finance, trades, education, service)
	-- were getting drowned out by generic Adult events!
	-- FIX: 40% chance for ANY employed player to get their career-category event.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if state.CurrentJob and state.CurrentJob.category then
		local jobCategory = (state.CurrentJob.category or ""):lower()
		
		-- Map job categories to event categories
		local careerEventCategories = {
			medical = "career_medical",
			police = "career_police",
			tech = "career_tech",
			finance = "career_finance",
			trades = "career_trades",
			education = "career_education",
			service = "career_service",
			science = "career_science",
			office = "career_office",
			creative = "career_creative",
			racing = "career_racing",
			hacker = "career_hacker",
			gaming = "career_gaming",
			esports = "career_gaming",
			acting = "career_acting",
			sports = "career_sports",
			entertainment = "career_entertainment",
			law = "career_law",
			military = "career_military",
			government = "career_government",
			criminal = "career_criminal",
			intelligence = "career_intelligence",
			entry = "career_service",
			food_service = "career_service",
		}
		
		local eventCategoryName = careerEventCategories[jobCategory]
		
		-- Skip if already handled by a more specific check above
		local alreadyHandled = (jobCategory == "military" or jobCategory == "mafia" or 
							   jobCategory == "celebrity" or jobCategory == "royalty")
		
		if eventCategoryName and not alreadyHandled and RANDOM_LOCAL:NextNumber() < 0.40 then
			local careerEvents = EventsByCategory[eventCategoryName] or {}
			local eligibleCareerEvents = {}
			
			for _, event in ipairs(careerEvents) do
				if canEventTrigger(event, state) then
					local occurCount = (history.occurrences[event.id] or 0)
					if occurCount == 0 or not event.oneTime then
						table.insert(eligibleCareerEvents, event)
					end
				end
			end
			
			if #eligibleCareerEvents > 0 then
				local chosenEvent = eligibleCareerEvents[RANDOM_LOCAL:NextInteger(1, #eligibleCareerEvents)]
				table.insert(selectedEvents, chosenEvent)
				recordEventShown(state, chosenEvent)
				return selectedEvents -- Career-specific event for this job category
			end
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #HOMELESS-3: GUARANTEED HOMELESS EVENT SELECTION
	-- If player is homeless, they should get homeless events FREQUENTLY (70% chance)
	-- If player is in financial distress (broke 2+ years), GUARANTEE eviction event!
	-- User complaint: "I never had a homeless event happen even when broke for years"
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isHomeless = flags.homeless
	local isCouchSurfing = flags.couch_surfing
	local isLivingInCar = flags.living_in_car
	local yearsBroke = (state.FinancialState and state.FinancialState.yearsBroke) or 0
	local playerMoney = state.Money or 0
	local hasNoJob = not state.CurrentJob

	-- FIXED: Guaranteed eviction after 2+ years broke - but STILL check canEventTrigger!
	-- This ensures age/flag requirements are still respected
	if yearsBroke >= 2 and not isHomeless and not isCouchSurfing and not isLivingInCar then
		local evictionEvent = AllEvents["financial_crisis_eviction"]
		if evictionEvent and canEventTrigger(evictionEvent, state) then
			-- Check if already happened (oneTime event)
			local occurCount = (history.occurrences[evictionEvent.id] or 0)
			if occurCount == 0 then
				table.insert(selectedEvents, evictionEvent)
				recordEventShown(state, evictionEvent)
				return selectedEvents
			end
		end
	end

	-- CRITICAL FIX #HOMELESS-5: Homeless players get homeless events 70% of the time!
	if isHomeless and RANDOM_LOCAL:NextNumber() < 0.70 then
		local homelessEvents = EventsByCategory["homeless"] or {}
		local eligibleHomelessEvents = {}

		for _, event in ipairs(homelessEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleHomelessEvents, event)
				end
			end
		end

		if #eligibleHomelessEvents > 0 then
			local chosenEvent = eligibleHomelessEvents[RANDOM_LOCAL:NextInteger(1, #eligibleHomelessEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end

	-- CRITICAL FIX #HOMELESS-6: Couch surfers and car-dwellers also get homeless events
	if (isCouchSurfing or isLivingInCar) and RANDOM_LOCAL:NextNumber() < 0.50 then
		local homelessEvents = EventsByCategory["homeless"] or {}
		local eligibleHomelessEvents = {}

		for _, event in ipairs(homelessEvents) do
			if canEventTrigger(event, state) then
				table.insert(eligibleHomelessEvents, event)
			end
		end

		if #eligibleHomelessEvents > 0 then
			local chosenEvent = eligibleHomelessEvents[RANDOM_LOCAL:NextInteger(1, #eligibleHomelessEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #WEDDING-1: GUARANTEED WEDDING EVENT AFTER ENGAGEMENT!
	-- User complaint: "PROPOSE MEANS U GET MARRIED LIKE A MARRIFIED LIFE EVENT POPS UP NEXT AGE UP"
	-- If player is engaged and not married, FORCE the wedding_planning event to trigger!
	-- This ensures players don't have to manually go to Activities -> Marriage
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isEngaged = flags.engaged == true
	local isMarried = flags.married == true
	local isRoyalEngaged = flags.engaged_to_royalty == true
	
	if isEngaged and not isMarried then
		-- Check how long they've been engaged (auto-wedding after 1-2 years)
		local yearsEngaged = flags.years_engaged or 0
		flags.years_engaged = yearsEngaged + 1
		
		-- 80% chance to trigger wedding on first year, guaranteed by year 2
		local weddingChance = (yearsEngaged >= 1) and 1.0 or 0.80
		
		if RANDOM_LOCAL:NextNumber() < weddingChance then
			-- Try regular wedding_planning first
			local weddingEvent = AllEvents["wedding_planning"]
			
			-- Royal weddings use a different event
			if isRoyalEngaged then
				weddingEvent = AllEvents["royal_wedding_planning"] or AllEvents["premium_wish_wedding"] or weddingEvent
			end
			
			if weddingEvent and canEventTrigger(weddingEvent, state) then
				local occurCount = (history.occurrences[weddingEvent.id] or 0)
				if occurCount == 0 or not weddingEvent.oneTime then
					table.insert(selectedEvents, weddingEvent)
					recordEventShown(state, weddingEvent)
					return selectedEvents
				end
			end
		end
	else
		-- Clear engagement counter if no longer engaged
		if flags.years_engaged then
			flags.years_engaged = nil
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MOBILE-2: SPLIT RAPPER AND CREATOR EVENTS COMPLETELY!
	-- BUG: Rapper events fired for streamers because they were grouped together
	-- FIX: Now we check SEPARATELY for rappers and creators - they are different careers!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- CHECK IF PLAYER IS A RAPPER (hip-hop career)
	local hasRapperJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("rapper") or
		(state.CurrentJob.name or ""):lower():find("rapper") or
		(state.CurrentJob.name or ""):lower():find("hip.?hop")
	)
	-- RAPPER FLAGS ONLY - NOT streamer/creator flags!
	local isRapper = flags.rapper or flags.pursuing_rap or flags.underground_artist or
	                 flags.hip_hop_experience or flags.trap_rapper or flags.lyrical_rapper or
	                 flags.melodic_rapper or flags.drill_rapper or flags.first_track_recorded
	
	-- CHECK IF PLAYER IS A CONTENT CREATOR/STREAMER (YouTube/Twitch career)
	local hasCreatorJob = state.CurrentJob and (
		(state.CurrentJob.id or ""):lower():find("streamer") or
		(state.CurrentJob.id or ""):lower():find("creator") or
		(state.CurrentJob.id or ""):lower():find("youtuber") or
		(state.CurrentJob.id or ""):lower():find("influencer")
	)
	-- CREATOR FLAGS ONLY - NOT rapper flags!
	local isCreator = flags.content_creator or flags.streamer or flags.pursuing_streaming or
	                  flags.first_video_uploaded or flags.broadcaster or flags.influencer
	
	local hasEntertainmentJob = state.CurrentJob and (
		(state.CurrentJob.category or ""):lower() == "entertainment" or hasRapperJob or hasCreatorJob
	)
	
	-- CRITICAL FIX #MOBILE-3: GUARANTEED first track event ONLY for RAPPERS!
	-- This should NOT fire for streamers/creators - they get creator_first_video instead
	if (hasRapperJob or isRapper) and not flags.first_track_recorded then
		local firstTrackEvent = AllEvents["rapper_first_track"]
		if firstTrackEvent and canEventTrigger(firstTrackEvent, state) then
			-- GUARANTEED trigger for first track!
			table.insert(selectedEvents, firstTrackEvent)
			recordEventShown(state, firstTrackEvent)
			return selectedEvents
		end
	end
	
	-- CRITICAL FIX #602: GUARANTEED first video for creators who haven't posted yet!
	-- CRITICAL FIX #PROGRESSION-1: Also check Fame path flags for proper progression!
	-- BUG: Player started Fame path but first video event wasn't triggering because
	-- they didn't have content_creator/streamer flags yet
	-- CRITICAL FIX #PROGRESSION-8: Also check aspiring_content_creator flag (set by Fame path)
	local wantsToCreate = flags.wants_to_create_content or flags.ready_to_start_creating 
		or flags.pursuing_fame or flags.celebrity_aspirant or flags.pursuing_streaming
		or flags.aspiring_content_creator
	if (hasCreatorJob or flags.content_creator or flags.streamer or wantsToCreate) and not flags.first_video_posted then
		local firstVideoEvent = AllEvents["creator_first_video"]
		if firstVideoEvent and canEventTrigger(firstVideoEvent, state) then
			table.insert(selectedEvents, firstVideoEvent)
			recordEventShown(state, firstVideoEvent)
			return selectedEvents
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MOBILE-4: SEPARATE RAPPER AND CREATOR EVENT POOLS!
	-- BUG: Rapper events were in the same pool as creator events, causing mixups
	-- FIX: Rappers get career_rapper/career_music, Creators get career_creator
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- RAPPER EVENTS (80% chance if they're a rapper)
	if (hasRapperJob or isRapper) and RANDOM_LOCAL:NextNumber() < 0.80 then
		local rapperEvents = EventsByCategory["career_rapper"] or {}
		local musicEvents = EventsByCategory["career_music"] or {}
		local eligibleRapperEvents = {}
		
		-- Collect rapper-specific events
		for _, event in ipairs(rapperEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleRapperEvents, event)
				end
			end
		end
		
		-- Also include general music events for rappers
		for _, event in ipairs(musicEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleRapperEvents, event)
				end
			end
		end
		
		if #eligibleRapperEvents > 0 then
			local chosenEvent = eligibleRapperEvents[RANDOM_LOCAL:NextInteger(1, #eligibleRapperEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end
	
	-- CREATOR/STREAMER EVENTS (80% chance if they're a creator/streamer)
	if (hasCreatorJob or isCreator) and RANDOM_LOCAL:NextNumber() < 0.80 then
		-- NOTE: All creator/streamer events use "career_creative" category
		local creativeEvents = EventsByCategory["career_creative"] or {}
		local eligibleCreatorEvents = {}
		
		-- Collect all career_creative events
		for _, event in ipairs(creativeEvents) do
			if canEventTrigger(event, state) then
				local occurCount = (history.occurrences[event.id] or 0)
				if occurCount == 0 or not event.oneTime then
					table.insert(eligibleCreatorEvents, event)
				end
			end
		end
		
		if #eligibleCreatorEvents > 0 then
			local chosenEvent = eligibleCreatorEvents[RANDOM_LOCAL:NextInteger(1, #eligibleCreatorEvents)]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end
	end -- scope: life stage event injection
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PREMIUM INTEGRATED EVENTS - Same pattern as rapper/creator event injection
	-- These are real life events (health crises, career moments, social situations)
	-- with an optional premium choice alongside free choices. They're not ads.
	-- ~25% chance each year for adults (age 18+) to pull from premium pool.
	-- That works out to roughly 1 premium event every 4 years on average -
	-- frequent enough that players see gamepass value, rare enough to never feel
	-- spammy. The events are genuinely fun regardless of whether you buy.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if age >= 18 and RANDOM_LOCAL:NextNumber() < 0.25 then
		-- Build pool of eligible premium events from ALL categories
		local eligiblePremium = {}
		for catName, catEvents in pairs(EventsByCategory) do
			for _, event in ipairs(catEvents) do
				if event._source == "PremiumIntegratedEvents" then
					if canEventTrigger(event, state) then
						local occ = (history.occurrences[event.id] or 0)
						if occ == 0 or (not event.oneTime and occ < (event.maxOccurrences or 5)) then
							-- Prefer unseen events (2x weight) for variety
							local w = occ == 0 and 2 or 1
							for _ = 1, w do
								table.insert(eligiblePremium, event)
							end
						end
					end
				end
			end
		end

		if #eligiblePremium > 0 then
			local chosen = eligiblePremium[RANDOM_LOCAL:NextInteger(1, #eligiblePremium)]
			table.insert(selectedEvents, chosen)
			recordEventShown(state, chosen)
			return selectedEvents
		end
		-- If no eligible premium events, fall through to normal selection
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: ROYALTY GETS ROYAL MILESTONES FIRST!
	-- User complaint: "THE ROYALTY BARELY CHANGES STUFF BRUH LIKE ENSURE ROYATLTY IN BEGINNING OF LIFE WORKS GREAT"
	-- Royals should ONLY see royal-specific events, not normal school/life events!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isRoyal_ = isRoyal(state)
	
	if isRoyal_ and PremiumMilestoneEvents.royalty[age] then
		local royalMilestones = PremiumMilestoneEvents.royalty[age]
		-- Convert to array if it's a single string
		if type(royalMilestones) == "string" then
			royalMilestones = { royalMilestones }
		end
		
		-- Shuffle royal milestones for variety
		local shuffledRoyalMilestones = {}
		for _, m in ipairs(royalMilestones) do
			table.insert(shuffledRoyalMilestones, m)
		end
		for i = #shuffledRoyalMilestones, 2, -1 do
			local j = RANDOM:NextInteger(1, i)
			shuffledRoyalMilestones[i], shuffledRoyalMilestones[j] = shuffledRoyalMilestones[j], shuffledRoyalMilestones[i]
		end
		
		-- Find eligible royal milestones
		local eligibleRoyalMilestones = {}
		for _, milestoneId in ipairs(shuffledRoyalMilestones) do
			local event = AllEvents[milestoneId]
			if event then
				local occurCount = (history.occurrences[milestoneId] or 0)
				if occurCount == 0 then
					if canEventTrigger(event, state) then
						table.insert(eligibleRoyalMilestones, event)
					end
				end
			end
		end
		
		-- If we have eligible royal milestones, use them!
		if #eligibleRoyalMilestones > 0 then
			local chosenIndex = RANDOM:NextInteger(1, #eligibleRoyalMilestones)
			local chosenEvent = eligibleRoyalMilestones[chosenIndex]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents -- Royal milestones take priority!
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CELEBRITY MILESTONE EVENTS
	-- Same pattern as royalty milestones but for fame_career flagged players
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isCelebrity = flags.fame_career or flags.is_celebrity or flags.famous_path or (state.FameState and state.FameState.isFamous)
	
	if isCelebrity and PremiumMilestoneEvents.celebrity and PremiumMilestoneEvents.celebrity[age] then
		local celebMilestones = PremiumMilestoneEvents.celebrity[age]
		if type(celebMilestones) == "string" then
			celebMilestones = { celebMilestones }
		end
		
		local eligibleCelebMilestones = {}
		for _, milestoneId in ipairs(celebMilestones) do
			local event = AllEvents[milestoneId]
			if event then
				local occurCount = (history.occurrences[milestoneId] or 0)
				if occurCount == 0 then
					if canEventTrigger(event, state) then
						table.insert(eligibleCelebMilestones, event)
					end
				end
			end
		end
		
		if #eligibleCelebMilestones > 0 then
			local chosenIndex = RANDOM:NextInteger(1, #eligibleCelebMilestones)
			local chosenEvent = eligibleCelebMilestones[chosenIndex]
			table.insert(selectedEvents, chosenEvent)
			recordEventShown(state, chosenEvent)
			return selectedEvents
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #67: GUARANTEED MILESTONE EVENTS
	-- First, check if there's an age-specific milestone that MUST trigger
	-- These are events that should NEVER be skipped (DMV at 16, graduation at 18, etc.)
	-- 
	-- CRITICAL FIX #VARIETY-2: RANDOMIZE milestone order to prevent same events every life!
	-- The old code always checked milestones in the same order, causing the same events
	-- to trigger in the same order across different lives. Now we shuffle the order!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local guaranteedMilestones = AgeMilestoneEvents[age]
	
	-- CRITICAL FIX: Skip normal milestones entirely for royalty - they use royal milestones!
	if isRoyal_ then
		guaranteedMilestones = nil -- Royals don't get normal milestones
	end
	
	if guaranteedMilestones then
		-- CRITICAL FIX #VARIETY-3: Create a shuffled copy of milestones for variety
		local shuffledMilestones = {}
		for _, m in ipairs(guaranteedMilestones) do
			table.insert(shuffledMilestones, m)
		end
		-- Fisher-Yates shuffle for true randomization
		for i = #shuffledMilestones, 2, -1 do
			local j = RANDOM:NextInteger(1, i)
			shuffledMilestones[i], shuffledMilestones[j] = shuffledMilestones[j], shuffledMilestones[i]
		end
		
		-- Collect ALL eligible milestones, not just the first one
		local eligibleMilestones = {}
		for _, milestoneId in ipairs(shuffledMilestones) do
			local event = AllEvents[milestoneId]
			if event then
				-- Check if event already occurred
				local occurCount = (history.occurrences[milestoneId] or 0)
				if occurCount == 0 then
					-- Event hasn't happened yet - check if it can trigger
					if canEventTrigger(event, state) then
						table.insert(eligibleMilestones, event)
					end
				end
			end
		end
		
		if #eligibleMilestones > 0 then
			local ageMsChance = 0.60
			if crossLife then
				local allSeen = true
				for _, ms in ipairs(eligibleMilestones) do
					if not crossLife[ms.id] or crossLife[ms.id] == 0 then allSeen = false break end
				end
				if allSeen then ageMsChance = 0.30 end
			end

			if RANDOM:NextNumber() < ageMsChance then
				local weightedPool = {}
				for _, ms in ipairs(eligibleMilestones) do
					local pastSeen = (crossLife and crossLife[ms.id]) or 0
					local w = 10
					if pastSeen >= 3 then w = 1
					elseif pastSeen >= 2 then w = 3
					elseif pastSeen >= 1 then w = 5
					end
					for _ = 1, w do table.insert(weightedPool, ms) end
				end
				if #weightedPool > 0 then
					local chosenEvent = weightedPool[RANDOM:NextInteger(1, #weightedPool)]
					table.insert(selectedEvents, chosenEvent)
					recordEventShown(state, chosenEvent)
					return selectedEvents
				end
			end
		end
	end
	
	-- Collect all eligible events
	local candidateEvents = {}
	local priorityEvents = {}
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #VARIETY-6: SHUFFLE CATEGORIES FOR EVENT DIVERSITY!
	-- BUG: "Every life feels the same" - Categories were always checked in same order,
	-- meaning early categories (childhood, random) dominated event selection.
	-- FIX: Shuffle the categories list so different types of events get priority
	-- in different playthroughs. This creates massive variety between lives!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local shuffledCategories = {}
	for _, cat in ipairs(categories) do
		table.insert(shuffledCategories, cat)
	end
	-- Fisher-Yates shuffle for true randomization
	for i = #shuffledCategories, 2, -1 do
		local j = RANDOM:NextInteger(1, i)
		shuffledCategories[i], shuffledCategories[j] = shuffledCategories[j], shuffledCategories[i]
	end
	
	for _, categoryName in ipairs(shuffledCategories) do
		local categoryEvents = EventsByCategory[categoryName] or {}
		for _, event in ipairs(categoryEvents) do
			if canEventTrigger(event, state) then
				local weight = calculateEventWeight(event, state)
				
				local isAgeMilestone = isAgeMilestoneEvent(event.id, age)
				local eventOccurred = (history.occurrences[event.id] or 0) > 0

				-- Only truly critical milestones (stage transitions, graduation, legal
				-- milestones like DMV/turning 18) should be priority.  Generic childhood
				-- milestones (learned_tie_shoes, discovered_passion, etc.) compete in
				-- the normal pool so every life doesn't play the same sequence.
				local isCriticalMilestone = event.priority == "high" or event.isMilestone
				local eventIdLower = (event.id or ""):lower()
				if isAgeMilestone and not eventOccurred then
					local isStageTrans = eventIdLower:find("stage_transition") ~= nil
					local isGraduation = eventIdLower:find("graduation") or eventIdLower:find("diploma")
					local isLegalAge = eventIdLower:find("driving_license") or eventIdLower:find("turning_18") or eventIdLower:find("legal_adult")
					if isStageTrans or isGraduation or isLegalAge then
						isCriticalMilestone = true
					end
				end

				local candidate = {
					event = event,
					weight = weight,
					isPriority = isCriticalMilestone,
				}
				
				if candidate.isPriority then
					table.insert(priorityEvents, candidate)
				else
					table.insert(candidateEvents, candidate)
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #735: Use WEIGHTED RANDOM for priority events too!
	-- The old code always picked the highest-weighted event, causing "learning_to_ride_bike"
	-- and other milestone events to repeat every life since they had the same weight boost.
	-- Now we use weighted random selection to pick from ALL eligible milestone events.
	--
	-- CRITICAL FIX #VARIETY-5: Sometimes skip priority events for MORE variety!
	-- This prevents every life from being the same sequence of milestones.
	-- 25% chance to pick from regular events instead of priority (if regular events exist)
	-- ═══════════════════════════════════════════════════════════════════════════════
	if #priorityEvents > 0 then
		-- VARIETY FIX: 50% chance to pick a random event instead of priority milestone
		-- Without this, every life plays the same sequence of milestones (baby_crawling,
		-- first_words, learned_tie_shoes, discovered_passion, etc.) which feels repetitive.
		-- Stage transitions and graduation remain high-priority via their weight boost.
		if #candidateEvents > 0 and RANDOM:NextNumber() < 0.50 then
			-- Skip to regular events for variety - don't return here
			-- Fall through to the regular event selection below
		else
			-- Use weighted random selection instead of just picking highest weight
			local totalPriorityWeight = 0
			for _, candidate in ipairs(priorityEvents) do
				totalPriorityWeight = totalPriorityWeight + candidate.weight
			end
			
			if totalPriorityWeight > 0 then
				local roll = RANDOM:NextNumber() * totalPriorityWeight
				local cumulative = 0
				
				for _, candidate in ipairs(priorityEvents) do
					cumulative = cumulative + candidate.weight
					if roll <= cumulative then
						table.insert(selectedEvents, candidate.event)
						recordEventShown(state, candidate.event)
						return selectedEvents
					end
				end
			end
			
			-- Fallback: pick randomly from priority events
			local chosenIdx = RANDOM:NextInteger(1, #priorityEvents)
			local chosen = priorityEvents[chosenIdx]
			table.insert(selectedEvents, chosen.event)
			recordEventShown(state, chosen.event)
			return selectedEvents
		end
	end
	
	-- Check for quiet year (no events)
	-- CRITICAL FIX #734-740: MASSIVELY REDUCED quiet years for MORE engaging gameplay!
	-- Players want EVENTS, not boring years of nothing happening
	local quietChance = stage.quietChance or 0.1  -- CRITICAL FIX #734: Was 0.4, now 0.1
	
	-- CRITICAL FIX #735: Entertainment careers should ALMOST NEVER have quiet years!
	local hasEntertainmentCareer = state.CurrentJob and (
		(state.CurrentJob.category or ""):lower() == "entertainment" or
		(state.CurrentJob.id or ""):lower():find("rapper") or
		(state.CurrentJob.id or ""):lower():find("streamer") or
		(state.CurrentJob.id or ""):lower():find("creator") or
		(state.CurrentJob.id or ""):lower():find("musician") or
		(state.CurrentJob.id or ""):lower():find("actor") or
		(state.CurrentJob.id or ""):lower():find("celeb")
	)
	
	-- CRITICAL FIX #736: Entertainment careers get 90% less quiet years!
	if hasEntertainmentCareer then
		quietChance = quietChance * 0.1  -- Was 0.3, now 0.1 - almost NEVER quiet
	end
	
	-- CRITICAL FIX #737: ANY job holder should get more events
	if state.CurrentJob then
		quietChance = quietChance * 0.5  -- 50% less likely to be quiet if employed
	end
	
	-- CRITICAL FIX #738: Teens and young adults should get TONS of events
	local age = state.Age or 0
	if age >= 13 and age <= 25 then
		quietChance = quietChance * 0.5  -- 50% less likely to be quiet
	end
	
	local forceEvent = options and options.forceEvent
	if #candidateEvents == 0 then
		if #selectedEvents > 0 then
			return selectedEvents
		end
		return {}
	end
	-- If priority injection already added events, skip quiet year check
	if #selectedEvents == 0 then
		if not forceEvent and RANDOM:NextNumber() < quietChance then
			return {}
		end
	end
	
	-- Weighted random selection (adds variety alongside priority events)
	local totalWeight = 0
	for _, candidate in ipairs(candidateEvents) do
		totalWeight = totalWeight + candidate.weight
	end
	
	if totalWeight <= 0 then
		if #selectedEvents > 0 then
			return selectedEvents
		end
		return {}
	end
	
	-- If priority injection already added events, only add 1 more for variety
	local eventsToSelect = #selectedEvents > 0 and 1 or maxEvents
	for _ = 1, eventsToSelect do
		if #candidateEvents == 0 then break end
		
		local roll = RANDOM:NextNumber() * totalWeight
		local cumulative = 0
		
		for i, candidate in ipairs(candidateEvents) do
			cumulative = cumulative + candidate.weight
			if roll <= cumulative then
				-- CRITICAL FIX #VARIETY-1: Apply text variations for event variety
				-- User feedback: "HAVE MULTIPLE DIFFERENT TEXT LIKE FOR SAME SCENE"
				local eventCopy = LifeEvents.applyTextVariation(candidate.event)
				
				table.insert(selectedEvents, eventCopy)
				recordEventShown(state, candidate.event)
				
				-- Remove from pool and update total weight
				totalWeight = totalWeight - candidate.weight
				table.remove(candidateEvents, i)
				break
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #DEBUG-1: Comprehensive event selection logging
	-- Helps debug "random popup" issues by showing exactly why events were selected
	-- ═══════════════════════════════════════════════════════════════════════════════
	if #selectedEvents > 0 then
		for i, evt in ipairs(selectedEvents) do
			local eventId = evt.id or "unknown"
			local eventCat = evt.category or "none"
			local eventWeight = tonumber(evt.weight) or 0
			local eventArc = evt.storyArcId or "none"
			local eventStep = tonumber(evt.storyArcStep) or 0
			
			print(string.format("[LifeEvents] 🎯 EVENT SELECTED #%d: '%s' | Category: %s | Weight: %d | Age: %d | StoryArc: %s (step %d)",
				i, tostring(eventId), tostring(eventCat), eventWeight, state.Age or 0, tostring(eventArc), eventStep))
			
			-- Log key eligibility factors
			if evt.requiresFlags then
				local reqFlags = {}
				for k, v in pairs(evt.requiresFlags) do
					table.insert(reqFlags, k .. "=" .. tostring(v))
				end
				if #reqFlags > 0 then
					print(string.format("[LifeEvents] 📋 Required flags: %s", table.concat(reqFlags, ", ")))
				end
			end
		end
	else
		print(string.format("[LifeEvents] ⚪ No events selected for age %d (stage: %s)", state.Age or 0, stage.id or "unknown"))
	end
	
	state._lastBuildYearResult = selectedEvents
	return selectedEvents
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- TEXT VARIATION SYSTEM - For variety so same events feel different
-- User feedback: "HAVE MUTLIPLE LIKE DIFFERENT TEXT LIKE FOR SAME SCENE"
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.applyTextVariation(event)
	-- If event has no text variations, return as-is
	if not event.textVariants or type(event.textVariants) ~= "table" or #event.textVariants == 0 then
		return event
	end
	
	-- Create a shallow copy to avoid modifying the original event
	local eventCopy = {}
	for key, value in pairs(event) do
		eventCopy[key] = value
	end
	
	-- Randomly select a text variation
	local selectedText = event.textVariants[RANDOM:NextInteger(1, #event.textVariants)]
	eventCopy.text = selectedText
	
	-- Also check for title variants
	if event.titleVariants and type(event.titleVariants) == "table" and #event.titleVariants > 0 then
		eventCopy.title = event.titleVariants[RANDOM:NextInteger(1, #event.titleVariants)]
	end
	
	-- And question variants
	if event.questionVariants and type(event.questionVariants) == "table" and #event.questionVariants > 0 then
		eventCopy.question = event.questionVariants[RANDOM:NextInteger(1, #event.questionVariants)]
	end
	
	-- Apply textVariants on individual choices too
	local rawChoices = eventCopy.choices
	if rawChoices then
		local choicesList = rawChoices
		if type(rawChoices) == "function" then
			choicesList = nil
		end
		if choicesList and type(choicesList) == "table" then
			local newChoices = {}
			for i, choice in ipairs(choicesList) do
				if choice.textVariants and type(choice.textVariants) == "table" and #choice.textVariants > 0 then
					local choiceCopy = {}
					for k, v in pairs(choice) do
						choiceCopy[k] = v
					end
					choiceCopy.text = choice.textVariants[RANDOM:NextInteger(1, #choice.textVariants)]
					newChoices[i] = choiceCopy
				else
					newChoices[i] = choice
				end
			end
			eventCopy.choices = newChoices
		end
	end
	
	return eventCopy
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: TEMPLATE VARIABLE REPLACEMENT SYSTEM
-- User bug: "it says {{AGE}}! and not correctly working"
-- This function replaces {{AGE}}, {{NAME}}, {{GENDER}}, etc. with actual values
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.replaceTemplateVariables(text, state)
	if not text or type(text) ~= "string" then return text end
	if not state then return text end
	
	local result = text
	
	-- Basic player info
	result = result:gsub("{{AGE}}", tostring(state.Age or 0))
	result = result:gsub("{{NAME}}", tostring(state.Name or "You"))
	result = result:gsub("{{GENDER}}", tostring(state.Gender or "person"))
	result = result:gsub("{{MONEY}}", tostring(state.Money or 0))
	
	-- Format money with commas
	local formattedMoney = tostring(state.Money or 0):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	result = result:gsub("{{FORMATTED_MONEY}}", formattedMoney)
	
	-- Stats
	result = result:gsub("{{HAPPINESS}}", tostring((state.Stats and state.Stats.Happiness) or state.Happiness or 50))
	result = result:gsub("{{HEALTH}}", tostring((state.Stats and state.Stats.Health) or state.Health or 100))
	result = result:gsub("{{SMARTS}}", tostring((state.Stats and state.Stats.Smarts) or state.Smarts or 50))
	result = result:gsub("{{LOOKS}}", tostring((state.Stats and state.Stats.Looks) or state.Looks or 50))
	
	-- Job/Career info
	local job = state.CurrentJob or {}
	local jobName = tostring(job.name or job.Name or job.title or job.Title or "your job")
	result = result:gsub("{{JOB_TITLE}}", jobName)
	result = result:gsub("{{JOB_NAME}}", jobName)  -- CRITICAL FIX: Support both JOB_TITLE and JOB_NAME
	result = result:gsub("{{COMPANY}}", tostring(job.company or job.Company or "the company"))
	result = result:gsub("{{SALARY}}", tostring(job.salary or job.Salary or "your salary"))
	result = result:gsub("{{YEARS_AT_JOB}}", tostring(job.yearsWorked or job.YearsWorked or 1))
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Family names - Use "Your Mom"/"Your Dad" instead of actual names!
	-- User feedback: "for like first day of school ever it says the parents name like 
	-- there direct name have it say Your Mom or Your Dad so its easier understand!"
	-- For parents: Use role titles (Your Mom, Your Dad) for clarity
	-- For others: Use actual names when known
	-- ═══════════════════════════════════════════════════════════════════════════════
	local fatherName = "your dad"
	local motherName = "your mom"
	local partnerName = "your partner"
	local friendName = "your friend"
	local siblingName = "your sibling"
	local childName = "your child"
	
	if state.Relationships then
		for _, rel in pairs(state.Relationships) do
			if type(rel) == "table" then
				local relType = (rel.type or rel.relationship or ""):lower()
				local relRole = (rel.role or ""):lower()
				-- CRITICAL FIX: Parents use role titles, not actual names!
				if relType == "father" or relRole == "father" then
					fatherName = "your dad" -- Always use "your dad" for clarity
				elseif relType == "mother" or relRole == "mother" then
					motherName = "your mom" -- Always use "your mom" for clarity
				elseif relType == "partner" or relType == "spouse" or relType == "romantic" or relType == "fiance" or relRole == "partner" or relRole == "spouse" or relRole == "boyfriend" or relRole == "girlfriend" or relRole == "husband" or relRole == "wife" then
					partnerName = rel.name or rel.Name or "your partner"
				elseif relType == "friend" or relRole == "friend" then
					friendName = rel.name or rel.Name or "your friend"
				elseif relType == "sibling" or relRole == "sibling" or relRole == "brother" or relRole == "sister" then
					siblingName = rel.name or rel.Name or "your sibling"
				elseif relType == "child" or relRole == "child" or relRole == "son" or relRole == "daughter" then
					childName = rel.name or rel.Name or "your child"
				end
			end
		end
		-- Also check direct partner reference
		if state.Relationships.partner and type(state.Relationships.partner) == "table" then
			partnerName = state.Relationships.partner.name or state.Relationships.partner.Name or partnerName
		end
		-- CRITICAL FIX: Also check spouse (partner becomes spouse after marriage!)
		if state.Relationships.spouse and type(state.Relationships.spouse) == "table" then
			partnerName = state.Relationships.spouse.name or state.Relationships.spouse.Name or partnerName
		end
	end
	
	result = result:gsub("{{FATHER_NAME}}", fatherName)
	result = result:gsub("{{MOTHER_NAME}}", motherName)
	result = result:gsub("{{PARTNER_NAME}}", partnerName)
	-- CRITICAL FIX: Add FRIEND_NAME replacement!
	result = result:gsub("{{FRIEND_NAME}}", friendName)
	result = result:gsub("{{SIBLING_NAME}}", siblingName)
	result = result:gsub("{{CHILD_NAME}}", childName)
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Add PARENT_NAME and PARENT_ROLE templates!
	-- User bug: "it says YOUR {PARENT.ROLE} instead of my parent's name"
	-- Pick a random parent (mom or dad) for generic parent references
	-- ═══════════════════════════════════════════════════════════════════════════════
	local parentName = (math.random() > 0.5) and motherName or fatherName
	local parentRole = (parentName == motherName) and "Mom" or "Dad"
	result = result:gsub("{{PARENT_NAME}}", parentName)
	result = result:gsub("{{PARENT_ROLE}}", parentRole)
	-- Also handle lowercase/alternative formats that might slip through
	result = result:gsub("{parent%.role}", parentRole)
	result = result:gsub("{parent%.name}", parentName)
	
	-- CRITICAL FIX: Replace any remaining raw parent names with role titles
	-- This catches cases where parent names were hardcoded into event text
	if state.Relationships and state.Relationships.mother then
		local momActualName = state.Relationships.mother.name or state.Relationships.mother.Name
		if momActualName and momActualName ~= "" and momActualName ~= "Mom" then
			local escaped = momActualName:gsub("([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1")
			result = result:gsub(escaped, "your mom")
		end
	end
	if state.Relationships and state.Relationships.father then
		local dadActualName = state.Relationships.father.name or state.Relationships.father.Name
		if dadActualName and dadActualName ~= "" and dadActualName ~= "Dad" then
			local escaped = dadActualName:gsub("([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1")
			result = result:gsub(escaped, "your dad")
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Support LOWERCASE template formats!
	-- Found 99 instances of {partner}, {friend}, etc. in RomanceActivityEvents.lua
	-- These need to be replaced with actual names too!
	-- ═══════════════════════════════════════════════════════════════════════════════
	result = result:gsub("{partner}", partnerName)
	result = result:gsub("{friend}", friendName)
	result = result:gsub("{sibling}", siblingName)
	result = result:gsub("{child}", childName)
	result = result:gsub("{father}", fatherName)
	result = result:gsub("{mother}", motherName)
	result = result:gsub("{parent}", parentName)
	
	-- Family status
	local familyStatus = ""
	if state.Flags and state.Flags.married then
		familyStatus = "Your spouse is counting on you."
	elseif state.Flags and state.Flags.has_kids then
		familyStatus = "Your kids depend on you."
	end
	result = result:gsub("{{FAMILY_STATUS}}", familyStatus)
	
	-- Country
	result = result:gsub("{{COUNTRY}}", tostring(state.Country or state.BirthCountry or "your country"))
	
	-- Pronouns based on gender
	local gender = (state.Gender or "male"):lower()
	if gender == "nonbinary" then
		result = result:gsub("{{HE_SHE}}", "they")
		result = result:gsub("{{HIM_HER}}", "them")
		result = result:gsub("{{HIS_HER}}", "their")
		result = result:gsub("{{HIMSELF_HERSELF}}", "themself")
	elseif gender == "female" then
		result = result:gsub("{{HE_SHE}}", "she")
		result = result:gsub("{{HIM_HER}}", "her")
		result = result:gsub("{{HIS_HER}}", "her")
		result = result:gsub("{{HIMSELF_HERSELF}}", "herself")
	else
		result = result:gsub("{{HE_SHE}}", "he")
		result = result:gsub("{{HIM_HER}}", "him")
		result = result:gsub("{{HIS_HER}}", "his")
		result = result:gsub("{{HIMSELF_HERSELF}}", "himself")
	end
	
	return result
end

-- Apply template replacement to all text fields in an event
function LifeEvents.processEventText(event, state)
	if not event then return event end
	
	-- Create a shallow copy to avoid modifying the original
	local eventCopy = {}
	for key, value in pairs(event) do
		eventCopy[key] = value
	end
	
	-- Replace template variables in text fields
	if eventCopy.text then
		eventCopy.text = LifeEvents.replaceTemplateVariables(eventCopy.text, state)
	end
	if eventCopy.title then
		eventCopy.title = LifeEvents.replaceTemplateVariables(eventCopy.title, state)
	end
	if eventCopy.question then
		eventCopy.question = LifeEvents.replaceTemplateVariables(eventCopy.question, state)
	end
	
	-- Process choice text too
	if eventCopy.choices then
		local processedChoices = {}
		for i, choice in ipairs(eventCopy.choices) do
			local choiceCopy = {}
			for k, v in pairs(choice) do
				choiceCopy[k] = v
			end
			if choiceCopy.text then
				choiceCopy.text = LifeEvents.replaceTemplateVariables(choiceCopy.text, state)
			end
			if choiceCopy.feedText then
				choiceCopy.feedText = LifeEvents.replaceTemplateVariables(choiceCopy.feedText, state)
			end
			processedChoices[i] = choiceCopy
		end
		eventCopy.choices = processedChoices
	end
	
	return eventCopy
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- ACCESSOR FUNCTIONS
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.getEvent(eventId)
	return AllEvents[eventId]
end

function LifeEvents.getAllEvents()
	return AllEvents
end

function LifeEvents.getEventsByCategory(categoryName)
	return EventsByCategory[categoryName] or {}
end

function LifeEvents.getLoadedModules()
	return LoadedModules
end

function LifeEvents.getEventCount()
	local count = 0
	for _ in pairs(AllEvents) do
		count = count + 1
	end
	return count
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- EVENT ENGINE - Handles event completion and outcomes
-- ════════════════════════════════════════════════════════════════════════════════════

local EventEngine = {}

-- ═══════════════════════════════════════════════════════════════════════════════
-- ASSET MANAGEMENT API
-- These helpers let events add/remove assets consistently (BitLife-style glue)
-- ═══════════════════════════════════════════════════════════════════════════════

function EventEngine.ensureAssetTables(state)
	-- CRITICAL FIX #35: Check if state exists before accessing properties
	if not state then return end
	state.Assets = state.Assets or {}
	state.Assets.Properties = state.Assets.Properties or {}
	state.Assets.Vehicles = state.Assets.Vehicles or {}
	state.Assets.Items = state.Assets.Items or {}
	state.Assets.Crypto = state.Assets.Crypto or {}
	state.Assets.Investments = state.Assets.Investments or {}
	state.Assets.Businesses = state.Assets.Businesses or {}
end

--[[
	EventEngine.addAsset(state, assetType, assetData)
	
	Adds an asset to the player's state.
	
	@param state - The player's LifeState object
	@param assetType - One of: "property", "vehicle", "item", "crypto", "investment", "business"
	@param assetData - Table with asset information:
		{
			id = "unique_id",
			name = "Display Name",
			emoji = "🚗" (optional),
			price = 2500,
			value = 2500,
			condition = 35 (optional, for vehicles),
			acquiredAge = state.Age (optional),
			acquiredYear = state.Year (optional),
			isEventAcquired = true (optional, marks as story-given)
		}
	
	Example:
		EventEngine.addAsset(state, "vehicle", {
			id = "cheap_used_car",
			name = "Cheap Used Car",
			emoji = "🚗",
			price = 2500,
			value = 2500,
			condition = 35,
			acquiredAge = state.Age,
			isEventAcquired = true,
		})
]]
function EventEngine.addAsset(state, assetType, assetData)
	EventEngine.ensureAssetTables(state)
	
	-- Normalize asset type to plural category name
	local categoryMap = {
		property = "Properties",
		properties = "Properties",
		vehicle = "Vehicles",
		vehicles = "Vehicles",
		item = "Items",
		items = "Items",
		crypto = "Crypto",
		investment = "Investments",
		investments = "Investments",
		business = "Businesses",
		businesses = "Businesses",
	}
	
	local category = categoryMap[assetType:lower()]
	if not category then
		warn("[EventEngine] Unknown asset type:", assetType)
		return false
	end
	
	-- Ensure asset has required fields
	local asset = {
		id = assetData.id or (assetType .. "_" .. tostring(RANDOM:NextInteger(10000, 99999))),
		name = assetData.name or "Unknown Asset",
		emoji = assetData.emoji,
		price = assetData.price or 0,
		value = assetData.value or assetData.price or 0,
		condition = assetData.condition,
		acquiredAge = assetData.acquiredAge or (state.Age or 0),
		acquiredYear = assetData.acquiredYear or (state.Year or 2025),
		isEventAcquired = assetData.isEventAcquired,
		income = assetData.income,
	}
	
	-- Use LifeState method if available, otherwise direct insert
	if state.AddAsset and type(state.AddAsset) == "function" then
		state:AddAsset(category, asset)
	else
		state.Assets[category] = state.Assets[category] or {}
		table.insert(state.Assets[category], asset)
	end
	
	return true
end

--[[
	EventEngine.removeAssetById(state, assetType, assetId)
	
	Removes an asset from the player's state by its ID.
	
	@param state - The player's LifeState object
	@param assetType - One of: "property", "vehicle", "item", "crypto", "investment", "business"
	@param assetId - The unique ID of the asset to remove
	
	@returns The removed asset, or nil if not found
]]
function EventEngine.removeAssetById(state, assetType, assetId)
	EventEngine.ensureAssetTables(state)
	
	-- Normalize asset type
	local categoryMap = {
		property = "Properties",
		properties = "Properties",
		vehicle = "Vehicles",
		vehicles = "Vehicles",
		item = "Items",
		items = "Items",
		crypto = "Crypto",
		investment = "Investments",
		investments = "Investments",
		business = "Businesses",
		businesses = "Businesses",
	}
	
	local category = categoryMap[assetType:lower()]
	if not category then
		warn("[EventEngine] Unknown asset type:", assetType)
		return nil
	end
	
	-- Use LifeState method if available
	if state.RemoveAsset and type(state.RemoveAsset) == "function" then
		return state:RemoveAsset(category, assetId)
	end
	
	-- Fallback: direct removal
	local bucket = state.Assets[category]
	if not bucket then return nil end
	
	for i = #bucket, 1, -1 do
		if bucket[i].id == assetId then
			return table.remove(bucket, i)
		end
	end
	
	return nil
end

--[[
	EventEngine.hasAsset(state, assetType, assetId)
	
	Checks if the player owns a specific asset.
	
	@param state - The player's LifeState object
	@param assetType - Asset category (or nil to search all)
	@param assetId - The asset ID to find
	
	@returns true if owned, false otherwise
]]
function EventEngine.hasAsset(state, assetType, assetId)
	EventEngine.ensureAssetTables(state)
	
	local categoryMap = {
		property = "Properties",
		properties = "Properties",
		vehicle = "Vehicles",
		vehicles = "Vehicles",
		item = "Items",
		items = "Items",
		crypto = "Crypto",
		investment = "Investments",
		investments = "Investments",
		business = "Businesses",
		businesses = "Businesses",
	}
	
	-- If no specific type, search all categories
	local categoriesToSearch
	if assetType then
		local category = categoryMap[assetType:lower()]
		if not category then return false end
		categoriesToSearch = { category }
	else
		categoriesToSearch = { "Properties", "Vehicles", "Items", "Crypto", "Investments", "Businesses" }
	end
	
	for _, category in ipairs(categoriesToSearch) do
		local bucket = state.Assets[category]
		if bucket then
			for _, asset in ipairs(bucket) do
				if asset.id == assetId then
					return true
				end
			end
		end
	end
	
	return false
end

--[[
	EventEngine.countAssets(state, assetType)
	
	Counts how many assets the player owns in a category.
	
	@param state - The player's LifeState object
	@param assetType - Asset category (or nil for total count)
	
	@returns number of assets
]]
function EventEngine.countAssets(state, assetType)
	EventEngine.ensureAssetTables(state)
	
	local categoryMap = {
		property = "Properties",
		properties = "Properties",
		vehicle = "Vehicles",
		vehicles = "Vehicles",
		item = "Items",
		items = "Items",
		crypto = "Crypto",
		investment = "Investments",
		investments = "Investments",
		business = "Businesses",
		businesses = "Businesses",
	}
	
	if assetType then
		local category = categoryMap[assetType:lower()]
		if not category then return 0 end
		return #(state.Assets[category] or {})
	end
	
	-- Count all assets
	local total = 0
	for _, category in pairs(state.Assets) do
		if type(category) == "table" then
			total = total + #category
		end
	end
	return total
end

-- Name pools for dynamic relationship creation (EXPANDED - 100+ names each for variety)
local NamePools = {
	male = {
		-- Classic American
		"James", "Michael", "David", "John", "Robert", "Christopher", "Daniel", "Matthew", "Anthony", "Mark",
		"Steven", "Andrew", "Joshua", "Kevin", "Brian", "Ryan", "Justin", "Brandon", "Eric", "Tyler",
		"Alexander", "Jake", "Ethan", "Noah", "Liam", "Mason", "Lucas", "Oliver", "Aiden", "Carter",
		"Sebastian", "Henry", "Owen", "Jack", "Leo", "Nathan", "Logan", "Dylan", "Jayden", "Wyatt",
		"Caleb", "Luke", "Gabriel", "Isaac", "Connor", "Elijah", "Hunter", "Cameron", "Evan", "Austin",
		-- Hispanic/Latino
		"Diego", "Carlos", "Miguel", "Rafael", "Alejandro", "Juan", "Marco", "Antonio", "Luis", "Eduardo",
		"Mateo", "Santiago", "Javier", "Pablo", "Ricardo", "Andres", "Fernando", "Hector", "Oscar", "Victor",
		-- African American
		"Jamal", "Darius", "Malik", "Terrence", "Andre", "DeShawn", "Marcus", "Dante", "Isaiah", "Xavier",
		-- Asian
		"Kenji", "Ryu", "Akira", "Ren", "Sora", "Kai", "Hiro", "Yuto", "Jun", "Tao",
		"Wei", "Chen", "Jin", "Min", "Jae", "Sung", "Arjun", "Raj", "Vikram", "Rahul",
		-- Middle Eastern
		"Amir", "Omar", "Hassan", "Khalid", "Zaid", "Tariq", "Yusuf", "Ahmed", "Ali", "Samir"
	},
	female = {
		-- Classic American
		"Emma", "Olivia", "Sophia", "Isabella", "Mia", "Charlotte", "Amelia", "Harper", "Evelyn", "Abigail",
		"Emily", "Elizabeth", "Sofia", "Avery", "Ella", "Scarlett", "Grace", "Chloe", "Victoria", "Riley",
		"Aria", "Lily", "Zoey", "Hannah", "Layla", "Nora", "Zoe", "Leah", "Hazel", "Luna",
		"Penelope", "Stella", "Aurora", "Violet", "Savannah", "Audrey", "Brooklyn", "Claire", "Skylar", "Paisley",
		"Natalie", "Madison", "Addison", "Eleanor", "Lillian", "Aubrey", "Ellie", "Camila", "Genesis", "Kennedy",
		-- Hispanic/Latino
		"Maria", "Carmen", "Valentina", "Lucia", "Ana", "Rosa", "Elena", "Gabriela", "Natalia", "Isabella",
		"Camila", "Mariana", "Daniela", "Fernanda", "Paula", "Andrea", "Carolina", "Diana", "Adriana", "Alejandra",
		-- African American
		"Aaliyah", "Destiny", "Diamond", "Jasmine", "Imani", "Tiana", "Sierra", "Aisha", "Nia", "Maya",
		-- Asian
		"Sakura", "Yuki", "Mei", "Hana", "Aiko", "Rin", "Mika", "Kaori", "Nanami", "Koharu",
		"Lin", "Mei-Lin", "Jing", "Yuna", "Hye", "Ji-Yeon", "Priya", "Ananya", "Isha", "Diya",
		-- Middle Eastern
		"Fatima", "Zahra", "Leila", "Nadia", "Sara", "Amira", "Yasmin", "Layla", "Mariam", "Aisha"
	}
}

local function generateName(gender)
	local pool = NamePools[gender] or NamePools.male
	return pool[RANDOM:NextInteger(1, #pool)]
end

local function getOppositeGender(playerGender)
	local g = (playerGender or "male"):lower()
	if g == "nonbinary" then
		return math.random() < 0.5 and "male" or "female"
	end
	return g == "male" and "female" or "male"
end

function EventEngine.createRelationship(state, relType, options)
	options = options or {}
	state.Relationships = state.Relationships or {}
	
	local age = state.Age or 20
	
	-- CRITICAL FIX: For romance/partner, use "partner" as the ID to prevent duplicates!
	-- Previously, this created BOTH state.Relationships["romance_XXXX"] AND state.Relationships.partner
	-- pointing to the same object, causing duplicate display in RelationshipsScreen
	local id
	if relType == "romance" or relType == "partner" then
		id = "partner"  -- Use consistent ID for partners
	else
		id = relType .. "_" .. tostring(RANDOM:NextInteger(1000, 9999)) .. "_" .. tostring(tick())
	end
	
	local gender
	local name = options.name
	local relAge = age
	
	if relType == "romance" or relType == "partner" then
		gender = getOppositeGender(state.Gender)
		name = name or generateName(gender)
		relAge = math.max(18, age + RANDOM:NextInteger(-5, 5))
	elseif relType == "friend" then
		gender = options.gender or (RANDOM:NextNumber() > 0.5 and "male" or "female")
		name = name or generateName(gender)
		relAge = math.max(5, age + RANDOM:NextInteger(-3, 3))
	else
		gender = options.gender or "male"
		name = name or generateName(gender)
	end
	
	local relationship = {
		id = id,
		name = name,
		type = relType,
		role = options.role or (relType == "romance" and "Partner" or relType:sub(1,1):upper() .. relType:sub(2)),
		relationship = options.startLevel or RANDOM:NextInteger(50, 75),
		age = relAge,
		gender = gender,
		alive = true,
		metAge = state.Age,
		metYear = state.Year or 2025,
	}
	
	-- CRITICAL FIX: Only store in ONE location, not two!
	-- For partners, store at Relationships.partner (which is also Relationships["partner"])
	-- For friends/others, store at Relationships[id]
	if relType == "romance" or relType == "partner" then
		state.Relationships.partner = relationship
		state.Flags = state.Flags or {}
		state.Flags.has_partner = true
	else
		state.Relationships[id] = relationship
	end
	
	return relationship
end

function EventEngine.completeEvent(eventDef, choiceIndex, state)
	-- CRITICAL FIX #115: Full nil safety for event completion
	if not eventDef then
		warn("[EventEngine] Invalid event definition - nil")
		return nil
	end
	if not eventDef.choices then
		warn("[EventEngine] Invalid event definition - no choices:", eventDef.id or "unknown")
		return nil
	end
	if not state then
		warn("[EventEngine] Invalid state - nil")
		return nil
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #METHODS-EARLY: Inject helper methods EARLY in event resolution
	-- This ensures ModifyStat and AddFeed are available throughout the entire process
	-- Prevents silent errors when events call these methods in eligibility checks, etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if not state.ModifyStat then
		state.ModifyStat = function(self, statName, delta)
			self.Stats = self.Stats or {}
			if self.Stats[statName] == nil then
				local defaults = { Happiness = 50, Health = 50, Smarts = 50, Looks = 50 }
				self.Stats[statName] = defaults[statName] or 50
			end
			self.Stats[statName] = math.max(0, math.min(100, (self.Stats[statName] or 50) + delta))
			return self
		end
	end
	if not state.AddFeed then
		state.AddFeed = function(self, text)
			if text and text ~= "" then
				self.PendingFeed = text
			end
			return self
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-3b: Also inject AddAsset in completeEvent!
	if not state.AddAsset then
		state.AddAsset = function(self, assetType, assetData)
			self.Assets = self.Assets or {}
			self.Assets[assetType] = self.Assets[assetType] or {}
			table.insert(self.Assets[assetType], assetData)
			return self
		end
	end
	-- CRITICAL FIX #METHODS-EARLY-4b: Inject GetFlag helper
	if not state.GetFlag then
		state.GetFlag = function(self, flagName)
			if self.Flags and self.Flags[flagName] then
				return self.Flags[flagName]
			end
			return nil
		end
	end
	
	-- CRITICAL FIX #DYNAMIC-4: Resolve dynamic choices (choices can be a function!)
	-- User error: "attempt to get length of a function value"
	local resolvedChoices = safeGetTable(eventDef.choices, state)
	if #resolvedChoices == 0 then
		warn("[EventEngine] Event has no choices after resolution:", eventDef.id or "unknown")
		return nil
	end
	
	-- CRITICAL FIX #116: Validate choiceIndex is within bounds
	if type(choiceIndex) ~= "number" or choiceIndex < 1 or choiceIndex > #resolvedChoices then
		warn("[EventEngine] Invalid choice index:", choiceIndex, "for event:", eventDef.id, "max:", #resolvedChoices)
		return nil
	end
	
	local choice = resolvedChoices[choiceIndex]
	if not choice then
		warn("[EventEngine] Choice at index is nil:", choiceIndex)
		return nil
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: AUTOMATIC AFFORDABILITY CHECK!
	-- User bug: "IT SAYS MOVING OUT YOUR OWN PLACE BUT DIDNT CHECK IF IM BROKE"
	-- This automatically checks if the player can afford choices with Money costs
	-- BEFORE they can select them - prevents broke players from choosing expensive options!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.effects and choice.effects.Money and choice.effects.Money < 0 then
		local cost = math.abs(choice.effects.Money)
		local playerMoney = state.Money or 0
		
		-- Check if player can afford this choice
		if playerMoney < cost then
			-- Format cost nicely
			local costStr = "$" .. tostring(cost)
			if cost >= 1000 then
				costStr = "$" .. string.format("%.0f", cost / 1000) .. "K"
			end
			
			warn("[EventEngine] Affordability check failed:", eventDef.id, "choice:", choiceIndex, 
				"- costs", cost, "but player only has", playerMoney)
			
			return {
				success = false,
				failed = true,
				failReason = "💸 You can't afford this! You need " .. costStr .. " but only have $" .. tostring(playerMoney) .. ".",
				eventId = eventDef.id,
				choiceIndex = choiceIndex,
			}
		end
	end
	
	-- Also check 'cost' field which some events use instead of effects.Money
	if choice.cost and choice.cost > 0 then
		local playerMoney = state.Money or 0
		if playerMoney < choice.cost then
			local costStr = "$" .. tostring(choice.cost)
			warn("[EventEngine] Cost check failed:", eventDef.id, "choice:", choiceIndex,
				"- costs", choice.cost, "but player only has", playerMoney)
			return {
				success = false,
				failed = true,
				failReason = "💸 You can't afford this! You need $" .. tostring(choice.cost) .. " but only have $" .. tostring(playerMoney) .. ".",
				eventId = eventDef.id,
				choiceIndex = choiceIndex,
			}
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Check per-choice eligibility BEFORE applying effects
	-- This prevents players from selecting choices they can't afford or aren't qualified for
	-- CRITICAL FIX #ELIGIBILITY-2: Use "not eligible" instead of "eligible == false"
	-- Bug: Eligibility functions returning nil were not being rejected!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.eligibility and type(choice.eligibility) == "function" then
		local success, eligible, failReason = pcall(choice.eligibility, state)
		if success then
			if not eligible then
				warn("[EventEngine] Choice eligibility failed:", eventDef.id, "choice:", choiceIndex, "reason:", failReason or "unknown")
				return {
					success = false,
					failed = true,
					failReason = failReason or "You can't select this option right now.",
					eventId = eventDef.id,
					choiceIndex = choiceIndex,
				}
			end
		else
			warn("[EventEngine] Choice eligibility function error:", eligible)
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #502: Check requiresGamepass on choices for premium options
	-- Premium choices (God Mode, Mafia, Celebrity, Royalty) require gamepass ownership
	-- This enables tasteful gamepass integration without forcing purchases
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.requiresGamepass then
		local gamepassKey = choice.requiresGamepass
		local flags = state.Flags or {}
		local gamepassOwnership = state.GamepassOwnership or {}
		
		-- Map gamepass keys to flag names
		local gamepassToFlag = {
			GOD_MODE = "god_mode_gamepass",
			MAFIA = "mafia_gamepass",
			CELEBRITY = "celebrity_gamepass",
			ROYALTY = "royalty_gamepass",
			SUPERHERO = "superhero_gamepass",
			TIME_MACHINE = "time_machine_gamepass",
		}
		local gamepassToOwnership = {
			GOD_MODE = "godMode",
			MAFIA = "mafia",
			CELEBRITY = "celebrity",
			ROYALTY = "royalty",
			SUPERHERO = "superhero",
			TIME_MACHINE = "timeMachine",
		}
		
		local flagName = gamepassToFlag[gamepassKey]
		local ownershipName = gamepassToOwnership[gamepassKey]
		local hasGamepass = flags[flagName] or gamepassOwnership[ownershipName]
		
		if not hasGamepass then
			-- Player doesn't have the required gamepass
			local gamepassNames = {
				GOD_MODE = "God Mode",
				MAFIA = "Mafia",
				CELEBRITY = "Celebrity",
				ROYALTY = "Royalty",
				SUPERHERO = "Superhero",
				TIME_MACHINE = "Time Machine",
			}
			local gamepassName = gamepassNames[gamepassKey] or gamepassKey
			local emoji = choice.gamepassEmoji or "🔒"
			
			return {
				success = false,
				failed = true,
				requiresGamepass = true,
				gamepassKey = gamepassKey,
				gamepassName = gamepassName,
				failReason = string.format("%s This premium option requires the %s gamepass!", emoji, gamepassName),
				eventId = eventDef.id,
				choiceIndex = choiceIndex,
			}
		end
		
		-- Also check requiresFlags on premium choices (e.g., must be in mob for mafia options)
		if choice.requiresFlags then
			for rFlagName, requiredValue in pairs(choice.requiresFlags) do
				local playerHasFlag = flags[rFlagName]
				if requiredValue == true and not playerHasFlag then
					-- CRITICAL FIX #706: Provide helpful error messages for premium choice flag failures!
					-- BUG: Player bought MAFIA gamepass but "[Mafia] Have the family 'handle' it"
					-- fails with generic "You don't meet the requirements" because they haven't
					-- joined a mafia family yet (no in_mob flag).
					local helpfulMessage = "You don't meet the requirements for this option."
					if rFlagName == "in_mob" or rFlagName == "mafia_member" then
						helpfulMessage = "🔫 You need to join a Mafia family first! Go to Story Paths and start the Mafia path."
					elseif rFlagName == "is_royalty" or rFlagName == "is_royal" then
						helpfulMessage = "👑 You need to be royalty first! Start the Royal path in Story Paths."
					elseif rFlagName == "is_famous" or rFlagName == "fame_career" then
						helpfulMessage = "⭐ You need to be famous first! Start a fame career in Story Paths."
					elseif rFlagName == "has_powers" or rFlagName == "superhero_path_started" then
						helpfulMessage = "⚡ You need superpowers first! Start the Superhero path in Story Paths."
					end
					return {
						success = false,
						failed = true,
						failReason = helpfulMessage,
						eventId = eventDef.id,
						choiceIndex = choiceIndex,
					}
				end
			end
		end
	end
	
	-- Initialize outcome
	-- CRITICAL FIX #DYNAMIC-5: Safely resolve potentially dynamic fields
	local outcome = {
		eventId = eventDef.id,
		eventTitle = safeGetString(eventDef.title, state),
		choiceIndex = choiceIndex,
		choiceText = safeGetString(choice.text, state),
		feedText = safeGetString(choice.feedText or choice.feed or choice.text, state),
		statChanges = {},
		flagChanges = {},
		moneyChange = 0,
	}
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #473: Handle successChance on choices (for risky actions)
	-- Many events use successChance/successMafiaEffect/failMafiaEffect pattern
	-- NOTE: successChance can be 0-1 OR 0-100 format, detect and handle both!
	-- ═══════════════════════════════════════════════════════════════════════════════
	local wasSuccessful = true
	if choice.successChance ~= nil then
		local roll = RANDOM:NextNumber() * 100 -- Roll 0-100
		-- Normalize successChance to 0-100 scale (some events use 0-1, others use 0-100)
		local normalizedChance = choice.successChance
		if normalizedChance <= 1 then
			normalizedChance = normalizedChance * 100
		end
		wasSuccessful = roll < normalizedChance
		outcome.wasSuccessful = wasSuccessful
		outcome.successRoll = roll
		
		if wasSuccessful then
			-- Use success effects if available
			if choice.successFeed then
				outcome.feedText = choice.successFeed
			elseif choice.successFeedText then
				outcome.feedText = choice.successFeedText
			end
			if choice.successMoney then
				-- CRITICAL FIX #529: Protect money from going negative
				state.Money = math.max(0, (state.Money or 0) + choice.successMoney)
				outcome.moneyChange = choice.successMoney
			end
			if choice.successFame then
				local fameVal = tonumber(state.Fame) or 0
				local fameDelta = tonumber(choice.successFame) or 0
				state.Fame = math.min(100, fameVal + fameDelta)
				if fameDelta > 0 and state.Flags and state.Flags.fame_career then
					local celProg = tonumber(state.Flags.celebrity_progress) or 0
					state.Flags.celebrity_progress = math.min(120, celProg + fameDelta)
				end
			end
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Handle successEffects for stat changes on success
			-- User bug: "fame_audition didn't tell me if I got the job"
			-- Events like fame_audition use successEffects = { Happiness = 20 }
			-- ═══════════════════════════════════════════════════════════════════════════════
			if choice.successEffects then
				for stat, change in pairs(choice.successEffects) do
					local delta = change
					if type(change) == "table" then
						local min = change.min or change[1] or 0
						local max = change.max or change[2] or 0
						delta = RANDOM:NextInteger(math.min(min, max), math.max(min, max))
					end
					outcome.statChanges[stat] = delta
					if stat == "Money" or stat == "money" then
						state.Money = math.max(0, (state.Money or 0) + delta)
						outcome.moneyChange = (outcome.moneyChange or 0) + delta
					else
						state.Stats = state.Stats or {}
						local current = state.Stats[stat] or state[stat] or 50
						local newValue = math.clamp(current + delta, 0, 100)
						state.Stats[stat] = newValue
						state[stat] = newValue
					end
				end
			end
			-- CRITICAL FIX #474: Handle successMafiaEffect
			if choice.successMafiaEffect and state.MobState then
				local mEffect = choice.successMafiaEffect
				if mEffect.respect then
					state.MobState.respect = (state.MobState.respect or 0) + mEffect.respect
				end
				if mEffect.money then
					-- CRITICAL FIX #530: Protect mafia money from going negative
					state.Money = math.max(0, (state.Money or 0) + mEffect.money)
					outcome.moneyChange = (outcome.moneyChange or 0) + mEffect.money
				end
				if mEffect.heat then
					state.MobState.heat = math.min(100, (state.MobState.heat or 0) + mEffect.heat)
				end
				if mEffect.heatDecay then
					state.MobState.heat = math.max(0, (state.MobState.heat or 0) - mEffect.heatDecay)
				end
				if mEffect.kills then
					state.MobState.kills = (state.MobState.kills or 0) + mEffect.kills
				end
				if mEffect.rankUp then
					-- CRITICAL FIX: Update ALL rank fields properly when ranking up
					local newRankIndex = (state.MobState.rankIndex or 1) + 1
					state.MobState.rankLevel = newRankIndex
					state.MobState.rankIndex = newRankIndex
					
					-- Update rank name and emoji from MafiaSystem if available
					if MafiaSystem and state.MobState.familyId then
						local family = MafiaSystem.Families and MafiaSystem.Families[state.MobState.familyId]
						if family and family.ranks and family.ranks[newRankIndex] then
							state.MobState.rankName = family.ranks[newRankIndex].name
							state.MobState.rankEmoji = family.ranks[newRankIndex].emoji
						end
					end
				end
			end
		else
			-- Use fail effects if available
			if choice.failFeed then
				outcome.feedText = choice.failFeed
			elseif choice.failFeedText then
				outcome.feedText = choice.failFeedText
			end
			if choice.failMoney then
				state.Money = math.max(0, (state.Money or 0) + choice.failMoney)
				outcome.moneyChange = choice.failMoney
			end
			if choice.failFame then
				state.Fame = math.max(0, (state.Fame or 0) + choice.failFame)
				if choice.failFame > 0 and state.Flags and state.Flags.fame_career then
					state.Flags.celebrity_progress = math.min(120, (state.Flags.celebrity_progress or 0) + choice.failFame)
				end
			end
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Handle failEffects for stat changes on failure
			-- User bug: "fame_audition didn't tell me if I got the job"
			-- Events like fame_audition use failEffects = { Happiness = -10 }
			-- ═══════════════════════════════════════════════════════════════════════════════
			if choice.failEffects then
				for stat, change in pairs(choice.failEffects) do
					local delta = change
					if type(change) == "table" then
						local min = change.min or change[1] or 0
						local max = change.max or change[2] or 0
						delta = RANDOM:NextInteger(math.min(min, max), math.max(min, max))
					end
					outcome.statChanges[stat] = delta
					if stat == "Money" or stat == "money" then
						state.Money = math.max(0, (state.Money or 0) + delta)
						outcome.moneyChange = (outcome.moneyChange or 0) + delta
					else
						state.Stats = state.Stats or {}
						local current = state.Stats[stat] or state[stat] or 50
						local newValue = math.clamp(current + delta, 0, 100)
						state.Stats[stat] = newValue
						state[stat] = newValue
					end
				end
			end
			-- CRITICAL FIX #475: Handle failMafiaEffect
			if choice.failMafiaEffect and state.MobState then
				local mEffect = choice.failMafiaEffect
				if mEffect.respect then
					state.MobState.respect = math.max(0, (state.MobState.respect or 0) + mEffect.respect)
				end
				if mEffect.heat then
					state.MobState.heat = math.min(100, (state.MobState.heat or 0) + mEffect.heat)
				end
				if mEffect.arrested then
					state.InJail = true
					state.JailYearsLeft = mEffect.jailYears or 5
					state.Flags.in_prison = true
					state.Flags.incarcerated = true
					-- Lose job when arrested
					if state.CurrentJob then
						state.CurrentJob = nil
						state.Flags.employed = nil
						state.Flags.has_job = nil
					end
				end
			end
		end
	end
	
	-- Apply stat effects only if NOT already handled by successEffects/failEffects
	local hasSuccessFailPath = choice.successChance ~= nil and (choice.successEffects or choice.failEffects)
	local effects = (not hasSuccessFailPath) and (choice.effects or choice.deltas or {}) or {}
	for stat, change in pairs(effects) do
		local delta = change
		
		-- Handle random ranges
		if type(change) == "table" then
			local min = change.min or change[1] or 0
			local max = change.max or change[2] or 0
			delta = RANDOM:NextInteger(math.min(min, max), math.max(min, max))
		end
		
		-- CRITICAL FIX: Safety check - delta MUST be a number to prevent "add on number and table" error
		if type(delta) ~= "number" then
			warn("[EventEngine] Non-numeric delta for stat", stat, ":", type(delta), "- skipping")
			delta = 0
		end
		
		outcome.statChanges[stat] = delta
		
		-- Apply to state
		if stat == "Money" or stat == "money" then
			state.Money = math.max(0, (state.Money or 0) + delta)
			outcome.moneyChange = (outcome.moneyChange or 0) + delta
		else
			state.Stats = state.Stats or {}
			local current = state.Stats[stat] or state[stat] or 50
			local newValue = math.clamp(current + delta, 0, 100)
			state.Stats[stat] = newValue
			state[stat] = newValue
		end
	end
	
	-- Apply flag changes
	local flagChanges = choice.setFlags or choice.flags or {}
	state.Flags = state.Flags or {}
	for flag, value in pairs(flagChanges) do
		state.Flags[flag] = value
		outcome.flagChanges[flag] = value
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Sync story path progress when reputation/progress flags are set!
	-- When events set crime_reputation, mafia_progress, etc. also update the _progress vars
	-- This ensures StoryPathsScreen stage thresholds work correctly with events
	-- ═══════════════════════════════════════════════════════════════════════════════
	if flagChanges.crime_reputation then
		-- Sync criminal path progress: use the higher of crime_reputation or criminal_progress
		local crimeRep = state.Flags.crime_reputation or 0
		local crimeProgress = state.Flags.criminal_progress or 0
		state.Flags.criminal_progress = math.max(crimeRep, crimeProgress)
	end
	if flagChanges.political_influence then
		-- Sync political path progress
		local influence = state.Flags.political_influence or 0
		local progress = state.Flags.political_progress or 0
		state.Flags.political_progress = math.max(influence, progress)
	end
	if flagChanges.mob_respect then
		-- Sync mafia path progress (also handled in mafiaEffect, but just in case)
		local respect = state.Flags.mob_respect or 0
		local progress = state.Flags.mafia_progress or 0
		state.Flags.mafia_progress = math.max(respect, progress)
	end
	
	-- CRITICAL FIX: Handle clearFlags (for events like prison escape that need to remove flags)
	local clearFlagChanges = choice.clearFlags or {}
	for flag, _ in pairs(clearFlagChanges) do
		if state.Flags[flag] then
			state.Flags[flag] = nil
			outcome.flagChanges[flag] = nil -- Mark as cleared
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Handle grantsEarlyRelease for premium prison options
	-- When player selects God Mode/Mafia appeal option, they get released early
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.grantsEarlyRelease then
		state.InJail = nil
		state.JailYearsLeft = nil
		state.Flags.in_prison = nil
		state.Flags.incarcerated = nil
		state.Flags.in_jail = nil
		state.Flags.early_released = true
		state.Flags.served_time = true
		outcome.releasedFromPrison = true
		outcome.feedText = (outcome.feedText or "") .. " You've been released from prison!"
		
		-- CRITICAL BUG FIX #5: Handle education resumption on early release!
		-- Without this, players using God Mode/Mafia early release won't get education event
		-- and their education will stay stuck in "suspended" status forever
		if state.EducationData and state.EducationData.StatusBeforeJail == "enrolled" then
			-- Set flag for LifeBackend to show education resumption event
			state.Flags.pending_education_event = true
			-- Keep education in suspended state for the choice event
		end
		
		-- Clear prison tracking state
		state._prisonEventHistory = nil
		state._prisonEventsThisYear = nil
		state._lastPrisonEventAge = nil
	end
	
	-- Career hints
	if choice.hintCareer then
		state.CareerHints = state.CareerHints or {}
		state.CareerHints[choice.hintCareer] = true
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #476: Handle mafiaEffect on choices (for mafia events)
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.mafiaEffect then
		local mEffect = choice.mafiaEffect
		state.MobState = state.MobState or {}
		
		-- CRITICAL FIX: Handle joinFamily to actually join the mafia!
		if mEffect.joinFamily then
			state.MobState.inMob = true
			state.MobState.yearsInMob = 0
			state.MobState.rankLevel = 1
			state.MobState.rankIndex = 1
			state.MobState.rankName = "Associate"
			state.MobState.rankEmoji = "🔰"
			state.MobState.respect = state.MobState.respect or 0
			state.MobState.heat = 0
			state.MobState.loyalty = 60
			state.Flags.in_mob = true
			state.Flags.mafia_member = true
			-- Set family info if provided
			if type(mEffect.joinFamily) == "table" then
				state.MobState.familyId = mEffect.joinFamily.id or "italian"
				state.MobState.familyName = mEffect.joinFamily.name or "La Cosa Nostra"
				state.MobState.familyEmoji = mEffect.joinFamily.emoji or "🇮🇹"
			else
				state.MobState.familyId = "italian"
				state.MobState.familyName = "La Cosa Nostra"
				state.MobState.familyEmoji = "🇮🇹"
			end
		end
		if mEffect.respect then
			state.MobState.respect = (state.MobState.respect or 0) + mEffect.respect
			-- CRITICAL FIX: Sync mafia_progress with StoryPathsScreen!
			-- When respect is gained from events, also update mafia_progress so stage thresholds work
			state.Flags = state.Flags or {}
			state.Flags.mafia_progress = (type(state.Flags.mafia_progress) == "number" and state.Flags.mafia_progress or 0) + mEffect.respect
		end
		if mEffect.money then
			-- CRITICAL FIX #531: Protect mafia money effect from going negative
			state.Money = math.max(0, (state.Money or 0) + mEffect.money)
			outcome.moneyChange = (outcome.moneyChange or 0) + mEffect.money
		end
		if mEffect.heat then
			state.MobState.heat = math.min(100, (state.MobState.heat or 0) + mEffect.heat)
		end
		if mEffect.heatDecay then
			state.MobState.heat = math.max(0, (state.MobState.heat or 0) - mEffect.heatDecay)
		end
		if mEffect.kills then
			state.MobState.kills = (state.MobState.kills or 0) + mEffect.kills
		end
		if mEffect.rankUp then
			-- CRITICAL FIX: Update ALL rank fields properly when ranking up
			-- User bug: "mafia rank not displaying correctly"
			local newRankIndex = (state.MobState.rankIndex or 1) + 1
			state.MobState.rankLevel = newRankIndex
			state.MobState.rankIndex = newRankIndex
			
			-- Update rank name and emoji from MafiaSystem if available
			if MafiaSystem and state.MobState.familyId then
				local family = MafiaSystem.Families and MafiaSystem.Families[state.MobState.familyId]
				if family and family.ranks and family.ranks[newRankIndex] then
					state.MobState.rankName = family.ranks[newRankIndex].name
					state.MobState.rankEmoji = family.ranks[newRankIndex].emoji
				end
			end
			
			-- Set rank achievement flags
			state.Flags = state.Flags or {}
			if newRankIndex >= 5 then
				state.Flags.mob_boss = true
			elseif newRankIndex >= 4 then
				state.Flags.mob_underboss = true
			elseif newRankIndex >= 3 then
				state.Flags.mob_capo = true
			elseif newRankIndex >= 2 then
				state.Flags.mob_soldier = true
			else
				state.Flags.mob_associate = true
			end
		end
		if mEffect.loyalty then
			state.MobState.loyalty = math.clamp((state.MobState.loyalty or 50) + mEffect.loyalty, 0, 100)
		end
		if mEffect.betrayal then
			state.Flags.mob_betrayer = true
		end
		if mEffect.arrested then
			state.InJail = true
			state.JailYearsLeft = mEffect.jailYears or 5
			state.Flags.in_prison = true
			state.Flags.incarcerated = true
			if state.CurrentJob then
				state.CurrentJob = nil
				state.Flags.employed = nil
				state.Flags.has_job = nil  -- CRITICAL FIX: Also clear has_job flag!
			end
		end
		-- CRITICAL FIX: Handle initiated (become a made member)
		if mEffect.initiated then
			state.Flags.initiated = true
			state.MobState.rankName = "Soldier"
			state.MobState.rankEmoji = "🔫"
			state.MobState.rankIndex = math.max(state.MobState.rankIndex or 1, 2)
			state.MobState.rankLevel = state.MobState.rankIndex
		end
		-- CRITICAL FIX: Handle madeMember
		if mEffect.madeMember then
			state.Flags.made_member = true
			state.MobState.rankName = "Made Man"
			state.MobState.rankEmoji = "💀"
			state.MobState.rankIndex = math.max(state.MobState.rankIndex or 1, 3)
			state.MobState.rankLevel = state.MobState.rankIndex
		end
		-- CRITICAL FIX: Handle kicked from mob
		if mEffect.kicked then
			state.MobState.inMob = false
			state.Flags.in_mob = nil
			state.Flags.kicked_from_mob = true
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #477: Handle royaltyEffect on choices (for royalty events)
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.royaltyEffect then
		local rEffect = choice.royaltyEffect
		state.RoyalState = state.RoyalState or {}
		state.Flags = state.Flags or {}
		
		if rEffect.popularity then
			state.RoyalState.popularity = math.clamp((state.RoyalState.popularity or 50) + rEffect.popularity, 0, 100)
		end
		if rEffect.scandals then
			state.RoyalState.scandals = (state.RoyalState.scandals or 0) + rEffect.scandals
		end
		-- CRITICAL FIX: Handle dutiesCompleted effect!
		-- Bug: Events with dutiesCompleted in royaltyEffect weren't incrementing the counter!
		if rEffect.dutiesCompleted then
			state.RoyalState.dutiesCompleted = (state.RoyalState.dutiesCompleted or 0) + rEffect.dutiesCompleted
		end
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #501: Handle favor (royal_favor) for stage progression!
		-- Bug: Royal events never increased royal_favor so players couldn't progress through stages!
		-- This is the key metric used by StoryPathsScreen to calculate progress and unlock stages.
		-- ═══════════════════════════════════════════════════════════════════════════════
		if rEffect.favor then
			state.Flags.royal_favor = (type(state.Flags.royal_favor) == "number" and state.Flags.royal_favor or 0) + rEffect.favor
			state.Flags.royal_progress = state.Flags.royal_favor -- Keep both in sync
			state.RoyalState.favor = state.Flags.royal_favor -- Also update RoyalState
		end
		-- Also handle royal_favor directly (if someone uses that key instead)
		if rEffect.royal_favor then
			state.Flags.royal_favor = (type(state.Flags.royal_favor) == "number" and state.Flags.royal_favor or 0) + rEffect.royal_favor
			state.Flags.royal_progress = state.Flags.royal_favor
			state.RoyalState.favor = state.Flags.royal_favor
		end
		if rEffect.wealthGain then
			state.Money = (state.Money or 0) + rEffect.wealthGain
			outcome.moneyChange = (outcome.moneyChange or 0) + rEffect.wealthGain
		end
		if rEffect.wealthCost then
			state.Money = math.max(0, (state.Money or 0) - rEffect.wealthCost)
			outcome.moneyChange = (outcome.moneyChange or 0) - rEffect.wealthCost
		end
		if rEffect.abdicated then
			state.RoyalState.abdicated = true
			state.Flags.abdicated = true
		end
		if rEffect.exiled then
			state.RoyalState.exiled = true
			state.Flags.exiled = true
		end
		if rEffect.stepDown then
			state.RoyalState.steppedDown = true
			state.Flags.stepped_down = true
		end
		-- CRITICAL FIX: Handle becomeMonarch effect!
		-- Bug: Coronation event sets becomeMonarch=true but it wasn't being processed here!
		-- This caused players to not actually become monarch after coronation!
		if rEffect.becomeMonarch then
			state.RoyalState.isMonarch = true
			state.RoyalState.lineOfSuccession = 0
			state.RoyalState.reignYears = 0
			state.Flags = state.Flags or {}
			state.Flags.is_monarch = true
			state.Flags.became_monarch = true
			state.Flags.crowned = true
			-- Update title to monarch title
			local gender = (state.Gender or "Male"):lower()
			local countryId = state.RoyalState.country or "uk"
			local monarchTitles = {
				uk = { male = "King", female = "Queen" },
				japan = { male = "Emperor", female = "Empress" },
				monaco = { male = "Sovereign Prince", female = "Sovereign Princess" },
				spain = { male = "King", female = "Queen" },
				sweden = { male = "King", female = "Queen" },
				thailand = { male = "King", female = "Queen" },
			}
			local countryTitles = monarchTitles[countryId] or monarchTitles.uk
			state.RoyalState.title = (gender == "male") and countryTitles.male or countryTitles.female
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #478: Handle fameEffect on choices (for celebrity events)
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.fameEffect then
		local fEffect = choice.fameEffect
		local fameChange = 0
		if type(fEffect) == "number" then
			fameChange = fEffect
			state.Fame = math.clamp((state.Fame or 0) + fEffect, 0, 100)
		else
			if fEffect.fame then
				fameChange = fEffect.fame
				state.Fame = math.clamp((state.Fame or 0) + fEffect.fame, 0, 100)
			end
			if fEffect.followers then
				state.FameState = state.FameState or {}
				state.FameState.followers = (state.FameState.followers or 0) + fEffect.followers
			end
		end
		if fameChange > 0 and state.Flags and state.Flags.fame_career then
			state.Flags.celebrity_progress = math.min(120, (state.Flags.celebrity_progress or 0) + fameChange)
		end
	end
	
	-- Process fameGain on choices (celebrity events use this extensively)
	if choice.fameGain and type(choice.fameGain) == "number" and choice.fameGain > 0 then
		state.Fame = math.min(100, (state.Fame or 0) + choice.fameGain)
		if state.Flags and state.Flags.fame_career then
			state.Flags.celebrity_progress = math.min(120, (state.Flags.celebrity_progress or 0) + choice.fameGain)
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- SPECIAL EVENT HANDLING - Relationship creation, etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	local eventId = eventDef.id
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Universal friend creation handler
	-- Any event that sets has_best_friend, has_work_friend, or made_friend flags
	-- should create an actual friend relationship!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.setFlags then
		local friendFlags = { "has_best_friend", "has_work_friend", "made_friend", "has_close_friend" }
		local shouldCreateFriend = false
		local friendType = "Friend"
		
		for _, flag in ipairs(friendFlags) do
			if choice.setFlags[flag] then
				shouldCreateFriend = true
				if flag == "has_work_friend" then
					friendType = "Work Friend"
				elseif flag == "has_best_friend" then
					friendType = "Best Friend"
				end
				break
			end
		end
		
		if shouldCreateFriend then
			local friend = EventEngine.createRelationship(state, "friend", { role = friendType })
			if friend then
				outcome.newRelationship = friend
				-- Update feed text to include friend's name
				if outcome.feedText then
					outcome.feedText = outcome.feedText .. " " .. friend.name .. " became your " .. friendType:lower() .. "!"
				else
					outcome.feedText = friend.name .. " became your " .. friendType:lower() .. "!"
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Auto-create partner for ANY event that sets has_partner flag
	-- Previously only worked for 2 hardcoded events, leaving all other dating events broken!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.setFlags and choice.setFlags.has_partner then
		if not state.Relationships then
			state.Relationships = {}
		end
		-- Only create a new partner if we don't already have one
		if not state.Relationships.partner then
			local partner = EventEngine.createRelationship(state, "romance")
			if partner then
				outcome.newRelationship = partner
				-- Update feed text to include partner's name
				-- MINOR FIX: Added fallback for partner name
				local partnerName = partner.name or partner.Name or "someone special"
				if outcome.feedText then
					outcome.feedText = outcome.feedText .. " You started dating " .. partnerName .. "!"
				else
					outcome.feedText = "You started dating " .. partnerName .. "!"
				end
			end
		end
		-- Ensure dating flag is set
		state.Flags.dating = true
	end
	
	-- Wedding - update partner role
	-- CRITICAL FIX: Handle BOTH wedding_day event AND any event that sets married = true
	if eventId == "wedding_day" then
		if state.Relationships and state.Relationships.partner then
			-- CRITICAL FIX #SPOUSE-2: Move partner to spouse field on wedding
			local partner = state.Relationships.partner
			partner.role = "Spouse"
			partner.isSpouse = true
			partner.marriedAt = state.Age
			
			-- Move to spouse field for proper detection
			state.Relationships.spouse = partner
			state.Relationships.partner = nil -- They're now spouse!
			
			state.Flags.married = true
			state.Flags.has_spouse = true
			state.Flags.engaged = nil
			state.Flags.dating = nil -- No longer just dating!
			-- CRITICAL FIX: Safe access to partner name with fallback
			local partnerName = partner.name or partner.Name or "your partner"
			outcome.feedText = "You married " .. partnerName .. "!"
		end
	end
	
	-- CRITICAL FIX: Universal handler for ANY choice that sets married flag
	-- This ensures wedding_planning (Adult.lua) and similar events update relationship properly
	if choice.setFlags and choice.setFlags.married then
		if state.Relationships and state.Relationships.partner then
			-- CRITICAL FIX #SPOUSE-1: Move partner to spouse field AND update role
			-- Previously only changed role to "Spouse" but didn't move to spouse field
			-- This caused bugs where LifeState:HasPartner() couldn't find the spouse!
			local partner = state.Relationships.partner
			partner.role = "Spouse"
			partner.isSpouse = true
			partner.marriedAt = state.Age
			
			-- Move to spouse field for proper detection
			state.Relationships.spouse = partner
			state.Relationships.partner = nil -- Clear partner - they're now spouse!
			
			state.Flags.engaged = nil -- No longer engaged, now married
			state.Flags.dating = nil -- No longer just dating
			state.Flags.has_spouse = true -- Set spouse flag for detection
			state.Flags.years_engaged = nil -- CRITICAL FIX #WEDDING-3: Clear years_engaged counter after wedding
			
			-- CRITICAL FIX: Safe access to partner name with fallback
			local partnerName = partner.name or partner.Name or "your partner"
			-- Update feed text to include partner name if not already mentioned
			if outcome.feedText and not outcome.feedText:find("married") then
				outcome.feedText = outcome.feedText .. " You and " .. partnerName .. " are officially married!"
			end
		end
	end
	
	-- CRITICAL FIX: Universal handler for ANY choice that sets engaged flag
	if choice.setFlags and choice.setFlags.engaged then
		if state.Relationships and state.Relationships.partner then
			local partnerGender = state.Relationships.partner.gender or "female"
			state.Relationships.partner.role = (partnerGender == "female") and "Fiancée" or "Fiancé"
		end
		-- CRITICAL FIX #WEDDING-2: Initialize years_engaged counter when engagement happens
		-- This is used by the wedding auto-queue system to trigger wedding_planning
		state.Flags.years_engaged = 0
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #8: Universal breakup handler
	-- Any event that sets recently_single should FULLY clear all relationship state
	-- This prevents bugs where player is "single" but still has has_partner flag
	-- User bugs fixed:
	--   "broke up with my boyfriend but he still was on the romantic list"
	--   "when I break up it still says I'm in a relationship"
	--   "I do not have a romance but it is not letting me 'find' someone"
	-- ═══════════════════════════════════════════════════════════════════════════════
	if choice.setFlags and choice.setFlags.recently_single then
		local partnerName = "your partner"
		if state.Relationships then
			-- Check both partner AND spouse
			if state.Relationships.partner then
				partnerName = state.Relationships.partner.name or state.Relationships.partner.Name or "your partner"
				-- Move to ex-partner storage for potential "ex returns" events later
				state.Relationships.last_ex = state.Relationships.partner
				state.Relationships.last_ex.breakupAge = state.Age
				state.Relationships.partner = nil
			end
			if state.Relationships.spouse then
				partnerName = state.Relationships.spouse.name or state.Relationships.spouse.Name or "your spouse"
				state.Relationships.ex_spouse = state.Relationships.spouse
				state.Relationships.ex_spouse.divorceAge = state.Age
				state.Relationships.spouse = nil
			end
		end
		
		-- CRITICAL FIX: Clear ALL relationship flags to prevent inconsistent state
		state.Flags.has_partner = nil
		state.Flags.has_spouse = nil
		state.Flags.dating = nil
		state.Flags.committed_relationship = nil
		state.Flags.married = nil
		state.Flags.engaged = nil
		state.Flags.lives_with_partner = nil
		state.Flags.office_romance = nil
		state.Flags.long_distance = nil
		state.Flags.dating_royalty = nil
		state.Flags.royal_romance = nil
		state.Flags.back_with_ex = nil
		state.Flags.met_cute = nil
		state.Flags.great_first_date = nil
		state.Flags.years_engaged = nil
		
		-- Ensure feedText includes the partner name
		if not outcome.feedText or outcome.feedText == "" then
			outcome.feedText = "You and " .. partnerName .. " broke up."
		end
	end
	
	-- CRITICAL FIX: Also handle divorce specifically (sets divorced flag)
	-- User bug: "when I divorce my partner it still says I'm in a relationship"
	if choice.setFlags and choice.setFlags.divorced then
		local partnerName = "your spouse"
		-- CRITICAL FIX: Check BOTH partner and spouse (partner becomes spouse after marriage!)
		if state.Relationships then
			if state.Relationships.spouse then
				-- After marriage, the partner is stored as spouse
				partnerName = state.Relationships.spouse.name or state.Relationships.spouse.Name or "your spouse"
				state.Relationships.ex_spouse = state.Relationships.spouse
				state.Relationships.ex_spouse.divorceAge = state.Age
				state.Relationships.ex_spouse.divorceYear = state.Year
				state.Relationships.spouse = nil
			end
			if state.Relationships.partner then
				-- Fallback: Some code paths still use partner
				partnerName = state.Relationships.partner.name or state.Relationships.partner.Name or "your spouse"
				state.Relationships.ex_spouse = state.Relationships.partner
				state.Relationships.ex_spouse.divorceAge = state.Age
				state.Relationships.ex_spouse.divorceYear = state.Year
				state.Relationships.partner = nil
			end
		end
		
		-- CRITICAL FIX: Clear ALL relationship flags comprehensively
		state.Flags.has_partner = nil
		state.Flags.has_spouse = nil
		state.Flags.married = nil
		state.Flags.engaged = nil
		state.Flags.lives_with_partner = nil
		state.Flags.dating = nil
		state.Flags.committed_relationship = nil
		state.Flags.office_romance = nil
		state.Flags.long_distance = nil
		state.Flags.dating_royalty = nil
		state.Flags.royal_romance = nil
		state.Flags.years_engaged = nil
		-- Set post-divorce flags
		state.Flags.recently_divorced = true
		state.Flags.recently_single = true
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CUSTOM onResolve HANDLER - Execute event-specific logic (asset creation, etc.)
	-- This is the key glue that connects story events to actual state changes!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if choice.onResolve and type(choice.onResolve) == "function" then
		-- CRITICAL FIX #PREMIUM-2: Ensure state object has necessary methods
		-- Some events (especially premium events) use state:ModifyStat() and state:AddFeed()
		-- which may not exist if state is a plain table. Inject these methods if missing.
		if not state.ModifyStat then
			state.ModifyStat = function(self, statName, delta)
				self.Stats = self.Stats or {}
				-- Initialize stat if missing
				if self.Stats[statName] == nil then
					local defaults = { Happiness = 50, Health = 50, Smarts = 50, Looks = 50 }
					self.Stats[statName] = defaults[statName] or 50
				end
				self.Stats[statName] = math.max(0, math.min(100, (self.Stats[statName] or 50) + delta))
				return self
			end
		end
		if not state.AddFeed then
			state.AddFeed = function(self, text)
				if text and text ~= "" then
					-- CRITICAL FIX: Replace template variables like {{AGE}} in feed text!
					-- User bug: "it says {{AGE}}! and not correctly working"
					local processedText = text
					
					-- Basic replacements
					processedText = processedText:gsub("{{AGE}}", tostring(self.Age or 0))
					processedText = processedText:gsub("{{NAME}}", tostring(self.Name or "You"))
					processedText = processedText:gsub("{{MONEY}}", tostring(self.Money or 0))
					
					-- Parent names from relationships
					local motherName = "Mom"
					local fatherName = "Dad"
					if self.Relationships then
						for _, rel in pairs(self.Relationships) do
							if type(rel) == "table" then
								if rel.type == "Mother" or rel.relationship == "Mother" then
									motherName = rel.name or rel.Name or "Mom"
								elseif rel.type == "Father" or rel.relationship == "Father" then
									fatherName = rel.name or rel.Name or "Dad"
								end
							end
						end
					end
					processedText = processedText:gsub("{{MOTHER_NAME}}", motherName)
					processedText = processedText:gsub("{{FATHER_NAME}}", fatherName)
					
					-- Job info
					if self.CurrentJob then
						processedText = processedText:gsub("{{JOB_NAME}}", tostring(self.CurrentJob.name or "your job"))
						processedText = processedText:gsub("{{COMPANY}}", tostring(self.CurrentJob.company or "the company"))
						processedText = processedText:gsub("{{SALARY}}", tostring(self.CurrentJob.salary or 0))
					else
						processedText = processedText:gsub("{{JOB_NAME}}", "your job")
						processedText = processedText:gsub("{{COMPANY}}", "the company")
						processedText = processedText:gsub("{{SALARY}}", "0")
					end
					
					self.PendingFeed = processedText
				end
				return self
			end
		end
		
		local success, err = pcall(function()
			-- CRITICAL FIX: Check if this choice has a minigame trigger
			-- If so, the onResolve expects (state, minigameResult) signature
			-- Otherwise, it uses the standard (state, choice, eventDef, outcome) signature
			if choice.triggerMinigame then
				-- Minigame events expect minigameResult as second parameter
				-- The minigameResult should be passed in via outcome.minigameResult
				-- For now, simulate a success/fail based on player stats if not provided
				local minigameResult = outcome.minigameResult
				if not minigameResult then
					-- Fallback: Generate result based on player stats
					local relevantStat = 50
					if choice.triggerMinigame == "qte" then
						relevantStat = (state.Stats and state.Stats.Health) or 50
					elseif choice.triggerMinigame == "hacking" or choice.triggerMinigame == "heist" then
						relevantStat = (state.Stats and state.Stats.Smarts) or 50
					end
					-- Success chance based on stat and difficulty
					local difficulty = choice.minigameOptions and choice.minigameOptions.difficulty or "medium"
					local difficultyMod = { easy = 0.2, medium = 0, hard = -0.2 }
					local successChance = 0.5 + (relevantStat / 200) + (difficultyMod[difficulty] or 0)
					minigameResult = {
						success = RANDOM:NextNumber() < successChance,
						score = relevantStat,
					}
				end
				choice.onResolve(state, minigameResult)
			else
				-- Standard signature for non-minigame events
				choice.onResolve(state, choice, eventDef, outcome)
			end
		end)
		if not success then
			warn("[EventEngine] onResolve handler error for event '" .. (eventDef.id or "unknown") .. "':", err)
		end
	end
	
	-- Also support event-level onComplete handler (runs after any choice)
	if eventDef.onComplete and type(eventDef.onComplete) == "function" then
		local success, err = pcall(function()
			eventDef.onComplete(state, choice, eventDef, outcome)
		end)
		if not success then
			warn("[EventEngine] onComplete handler error for event '" .. (eventDef.id or "unknown") .. "':", err)
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Post-event state cleanup to prevent conflicting paths
	-- After any event that sets a premium path flag, clear conflicting states
	-- This prevents "Mobster Prince" bug and similar state conflicts
	-- ═══════════════════════════════════════════════════════════════════════════════
	local flags = state.Flags or {}
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: GOD MODE allows players to be BOTH royalty AND mafia!
	-- User feedback: "GODMODE IS SUPPOSED TO LET YOU BE ROYALTY AND MAFIA IF U WANT AT SAME TIME"
	-- Only clear conflicting states for non-God-Mode players
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Consistent GodMode detection across all files!
	-- Check ALL possible GodMode flags for consistency with LifeBackend.lua
	local hasGodMode = flags.god_mode_gamepass or flags.god_mode or flags.godmode_owner or 
		(state.GamepassOwnership and state.GamepassOwnership.GOD_MODE) or
		(state.GamepassOwnership and state.GamepassOwnership.godMode) or
		(state.GodModeState and state.GodModeState.enabled)
	
	-- Check if player just became royalty through this event
	-- CRITICAL FIX: Only run conflict resolution ONCE per state change to prevent spam
	if flags.is_royalty or flags.royal_by_marriage then
		-- CRITICAL FIX: God Mode players can be BOTH royalty AND mafia - skip conflict clearing!
		if not hasGodMode and (flags.in_mob or state.MobState) and not flags._royalty_conflict_resolved then
			-- Only warn once
			flags._royalty_conflict_resolved = true
			flags.in_mob = nil
			flags.mafia_member = nil
			flags.chose_mafia_path = nil
			state.MobState = nil
		elseif hasGodMode and (flags.in_mob or state.MobState) and not flags._godmode_dual_logged then
			-- God Mode: Allow both! Just log once for debugging
			flags._godmode_dual_logged = true
		end
		-- Ensure primary_wish_type is correct for non-GodMode
		-- CRITICAL FIX: GodMode users can have multiple paths, so don't override their primary_wish_type
		if not hasGodMode and flags.primary_wish_type ~= "royalty" then
			flags.primary_wish_type = "royalty"
		end
		-- Update housing to palace
		state.HousingState = state.HousingState or {}
		if state.HousingState.status ~= "royal_palace" then
			state.HousingState.status = "royal_palace"
			state.HousingState.type = "palace"
			state.HousingState.rent = 0
			-- Clear old housing flags
			flags.renting = nil
			flags.has_apartment = nil
			flags.homeless = nil
		end
	end
	
	-- Check if player just joined mafia through this event
	if flags.in_mob or (state.MobState and state.MobState.inMob) then
		-- CRITICAL FIX: God Mode players can be BOTH royalty AND mafia - skip conflict clearing!
		-- CRITICAL FIX: Only run conflict resolution ONCE to prevent warn spam
		if not hasGodMode and (flags.is_royalty or state.RoyalState) and not flags._mafia_conflict_resolved then
			flags._mafia_conflict_resolved = true
			flags.is_royalty = nil
			flags.royal_birth = nil
			flags.dating_royalty = nil
			flags.chose_royalty_path = nil
			state.RoyalState = nil
		elseif hasGodMode and (flags.is_royalty or state.RoyalState) and not flags._godmode_dual_logged then
			flags._godmode_dual_logged = true
		end
		-- Clear conflicting celebrity state (only once) - SKIP for GodMode
		if not hasGodMode and flags.fame_career and not flags.mob_fame and not flags._mafia_fame_conflict_resolved then
			if not (state.FameState and state.FameState.careerPath == "crime_boss") then
				flags._mafia_fame_conflict_resolved = true
				flags.fame_career = nil
				flags.is_famous = nil
			end
		end
		-- Ensure primary_wish_type is correct for non-GodMode
		-- CRITICAL FIX: GodMode users can have multiple paths, so don't override their primary_wish_type
		if not hasGodMode and flags.primary_wish_type ~= "mafia" then
			flags.primary_wish_type = "mafia"
		end
	end
	
	-- Check if player just became famous/celebrity through this event
	if flags.fame_career or flags.is_famous or (state.FameState and state.FameState.careerPath) then
		local existingWish = flags.primary_wish_type
		-- Only set if no other premium path is already primary
		if not existingWish then
			flags.primary_wish_type = "celebrity"
		end
		-- Clear conflicting mafia state (unless fame is from mob activities) - ONLY ONCE
		if flags.in_mob and not flags.mob_fame and not flags._fame_mafia_conflict_resolved then
			if state.FameState and state.FameState.careerPath ~= "crime_boss" then
				flags._fame_mafia_conflict_resolved = true
				flags.in_mob = nil
				flags.mafia_member = nil
				state.MobState = nil
			end
		end
		-- Clear conflicting royalty state - ONLY ONCE
		if flags.is_royalty and not flags.royal_fame and not flags._fame_royalty_conflict_resolved then
			flags._fame_royalty_conflict_resolved = true
			flags.is_royalty = nil
			state.RoyalState = nil
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: OUTCOME VALIDATION
	-- Ensure the event actually produced the expected outcome before returning
	-- This prevents "Dream Fulfilled" showing without actual state changes
	-- ═══════════════════════════════════════════════════════════════════════════════
	if outcome then
		-- Mark outcome as validated
		outcome.validated = true
		
		-- Check if this was supposed to be a life-changing event
		local isRoyalEvent = eventDef.isRoyalOnly or (eventDef.category == "royalty")
		local isMafiaEvent = eventDef.isMafiaOnly or (eventDef.category == "mafia")
		local isFameEvent = eventDef.isCelebrityOnly or (eventDef.category == "celebrity")
		
		-- For royal proposal events, verify the marriage actually happened
		if eventDef.id and eventDef.id:find("proposal") and eventDef.id:find("royal") then
			if outcome.wasSuccessful and not (flags.married_to_royalty or flags.engaged) then
				warn("[EventEngine] Royal proposal success but no marriage/engagement flag set!")
				outcome.incompleteChain = true
			end
		end
		
		-- For mafia join events, verify the in_mob flag was set
		if eventDef.id and (eventDef.id:find("mafia") or eventDef.id:find("mob")) then
			if eventDef.id:find("approach") or eventDef.id:find("join") or eventDef.id:find("recruit") then
				if outcome.wasSuccessful and not flags.in_mob and not (state.MobState and state.MobState.inMob) then
					warn("[EventEngine] Mafia join success but no in_mob flag set!")
					outcome.incompleteChain = true
				end
			end
		end
		
		-- For fame discovery events, verify the fame state was set
		if eventDef.id and (eventDef.id:find("fame") or eventDef.id:find("discovery") or eventDef.id:find("celebrity")) then
			if outcome.wasSuccessful and not flags.fame_career and not (state.FameState and state.FameState.careerPath) then
				warn("[EventEngine] Fame discovery success but no fame_career flag set!")
				outcome.incompleteChain = true
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL MONETIZATION FIX: Smart Product Suggestions
	-- Suggest relevant products based on what just happened in the event
	-- These suggestions are returned to the client for non-intrusive prompts
	-- ═══════════════════════════════════════════════════════════════════════════════
	outcome.suggestedProducts = {}
	
	-- 1. JAIL PRODUCT: Player just went to jail
	if state.InJail or flags.in_prison or flags.incarcerated then
		if state.JailYearsLeft and state.JailYearsLeft > 0 then
			table.insert(outcome.suggestedProducts, {
				key = "GET_OUT_OF_JAIL",
				reason = "escape_prison",
				message = "🔓 Get out of jail instantly!",
				priority = 10, -- High priority
			})
		end
	end
	
	-- 2. STAT BOOST: Player has critically low stats (only when MULTIPLE stats are bad)
	local health = (state.Stats and state.Stats.Health) or 50
	local happiness = (state.Stats and state.Stats.Happiness) or 50
	local smarts = (state.Stats and state.Stats.Smarts) or 50
	local lowCount = 0
	if health < 25 then lowCount = lowCount + 1 end
	if happiness < 25 then lowCount = lowCount + 1 end
	if smarts < 25 then lowCount = lowCount + 1 end
	if lowCount >= 2 then
		table.insert(outcome.suggestedProducts, {
			key = "STAT_BOOST",
			reason = "low_stats",
			message = "📈 Struggling? Boost ALL stats by +25!",
			priority = 7,
		})
	end
	
	-- 3. EXTRA LIFE: Show when health is dangerously low (under 15)
	-- CRITICAL FIX: Was health <= 5 which was almost NEVER seen (player dies before reaching it).
	-- This made EXTRA_LIFE "useless" because the suggestion never appeared.
	-- Now shows at health <= 15 which gives the player a realistic chance to see and buy it.
	-- The death screen also has a dedicated "Extra Life - Come Back!" button for post-death purchase.
	if health <= 15 then
		table.insert(outcome.suggestedProducts, {
			key = "EXTRA_LIFE",
			reason = "near_death",
			message = "💖 Your health is critical! Get a safety net!",
			priority = 9,
		})
	end
	
	-- 4. GO BACK: Player made a bad choice with major STAT losses (NOT money!)
	-- CRITICAL FIX: Money was included in totalNegative calculation which meant
	-- ANY event that cost money (buying a camera for $300, going on vacation, etc.)
	-- would trigger "Undo this!" - a $300 purchase counted as 300 negative points!
	-- BUG: "Capturing Moments (buy camera $300) shows 'Undo this and try different choice!'"
	-- Money is an intentional cost, not a bad outcome. Only count Health/Happiness/Smarts/Looks.
	local totalNegativeStats = 0
	local negativeStatCount = 0
	local worstSingleLoss = 0
	for stat, change in pairs(outcome.statChanges or {}) do
		-- Only count actual STATS, not Money
		local isStat = (stat == "Health" or stat == "Happiness" or stat == "Smarts" or stat == "Looks"
			or stat == "health" or stat == "happiness" or stat == "smarts" or stat == "looks")
		if isStat and change < 0 then
			local loss = math.abs(change)
			totalNegativeStats = totalNegativeStats + loss
			negativeStatCount = negativeStatCount + 1
			if loss > worstSingleLoss then
				worstSingleLoss = loss
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Detect DEATH/PASSING events - these should NEVER offer GO_BACK!
	-- You can't undo someone dying. Instead, promote God Mode with a "revive" message.
	-- BUG: "Losing a Parent got undo this and try a different choice! but people passing 
	-- away shouldn't get undo - they're gonna die anyway"
	-- ═══════════════════════════════════════════════════════════════════════════════
	local eventId = eventDef and eventDef.id or ""
	local eventTitle = eventDef and eventDef.title or ""
	local isDeathEvent = false
	if type(eventId) == "string" then
		isDeathEvent = eventId:find("passes_away") or eventId:find("death") or eventId:find("dies")
			or eventId:find("funeral") or eventId:find("deceased") or eventId:find("terminal")
			or eventId:find("lost_parent") or eventId:find("pet_death") or eventId:find("pet_dies")
			or eventId:find("losing_parent") or eventId:find("spouse_dies")
	end
	if not isDeathEvent and type(eventTitle) == "string" then
		isDeathEvent = eventTitle:find("Losing a Parent") or eventTitle:find("Passed Away")
			or eventTitle:find("Death") or eventTitle:find("Funeral") or eventTitle:find("R.I.P")
	end
	-- Also check the choice's setFlags for death indicators
	if not isDeathEvent and choice and choice.setFlags then
		for flagName, _ in pairs(choice.setFlags) do
			if type(flagName) == "string" and (
				flagName:find("deceased") or flagName:find("_died") or flagName:find("lost_both_parents")
				or flagName:find("recently_bereaved") or flagName:find("orphan")
				or flagName:find("pet_dead") or flagName:find("_passed")
			) then
				isDeathEvent = true
				break
			end
		end
	end
	
	if isDeathEvent then
		-- Death events: promote God Mode (revive/protect) instead of Go Back
		if not (state.GamepassOwnership or {}).godMode then
			table.insert(outcome.suggestedProducts, {
				key = "GOD_MODE",
				reason = "death_event",
				message = "⚡ With God Mode you can protect your loved ones and control fate!",
				priority = 8,
				isGamepass = true,
			})
		end
		-- Do NOT offer GO_BACK for death events - you can't undo death
	else
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- GO_BACK TRIGGER LOGIC - Three natural trigger paths:
		--
		-- A) MULTI-STAT PAIN: 15+ total stat loss across 2+ stats
		--    Examples: { Health=-10, Happiness=-5 }, { Health=-8, Happiness=-8 }
		--    Catches the "bad day" events where multiple things go wrong.
		--    (Lowered from 20 to 15 - the old threshold was too restrictive and
		--    missed events that genuinely feel terrible to players)
		--
		-- B) DEVASTATING SINGLE HIT: Any one stat dropped 12+ points
		--    Examples: { Health=-15 }, { Happiness=-20 }
		--    Catches serious injuries, major breakdowns, devastating blows to one stat.
		--    Threshold at 12 avoids mild stuff (-5 to -8 is just "tough luck")
		--    while catching events that make players go "oh no I want to undo that"
		--
		-- C) STAT + MONEY COMBO: 10+ stat loss AND lost $5,000+ in the same event
		--    Examples: { Health=-10, Money=-8000 } (hospital bill + injury)
		--    Catches "double whammy" moments where stats hurt AND wallet bleeds.
		--    The money loss must be significant ($5K+) to avoid triggering on
		--    small purchases. Money alone NEVER triggers (buying a car is fine).
		--
		-- None of these trigger on death events (handled above).
		-- None trigger on trivial stuff (-5 Happiness from a boring choice).
		-- The goal is to feel like a rescue offer, not an upsell.
		-- ═══════════════════════════════════════════════════════════════════════════════
		local shouldSuggestGoBack = false
		local goBackReason = "bad_outcome"
		local goBackMessage = "⏪ Undo this and try a different choice!"
		
		-- Path A: Multi-stat pain (15+ across 2+ stats)
		if totalNegativeStats >= 15 and negativeStatCount >= 2 then
			shouldSuggestGoBack = true
			goBackReason = "multi_stat_pain"
		end
		
		-- Path B: Devastating single hit (one stat lost 12+)
		if not shouldSuggestGoBack and worstSingleLoss >= 12 then
			shouldSuggestGoBack = true
			goBackReason = "devastating_hit"
			if worstSingleLoss >= 15 then
				goBackMessage = "⏪ That was brutal! Undo and try again?"
			end
		end
		
		-- Path C: Stat + money combo (10+ stat loss AND $5K+ money loss)
		if not shouldSuggestGoBack and totalNegativeStats >= 10 and negativeStatCount >= 1 then
			local moneyChange = outcome.moneyChange or 0
			if moneyChange < -5000 then
				shouldSuggestGoBack = true
				goBackReason = "stat_and_money_pain"
				goBackMessage = "⏪ Lost stats AND money? Undo this!"
			end
		end
		
		if shouldSuggestGoBack then
			table.insert(outcome.suggestedProducts, {
				key = "GO_BACK",
				reason = goBackReason,
				message = goBackMessage,
				priority = 5,
			})
		end
	end
	
	-- 5. MONEY BOOST: Disabled - MONEY_SMALL product has no Roblox product ID (id=0)
	-- When a real product ID is created, re-enable this:
	-- if (state.Money or 0) < 100 and outcome.moneyChange < 0 then
	-- 	table.insert(outcome.suggestedProducts, {
	-- 		key = "MONEY_SMALL", reason = "broke",
	-- 		message = "💵 Get $10,000 inheritance!", priority = 6,
	-- 	})
	-- end
	
	-- 6. GOD MODE: Player failed a success chance event WITH meaningful consequences
	-- Only suggest when the failure actually cost them something (not trivial fails)
	if outcome.wasSuccessful == false and not (state.GamepassOwnership or {}).godMode then
		-- Check if the failure had real negative impact
		local failHadImpact = totalNegativeStats >= 10 or (outcome.moneyChange and outcome.moneyChange < -1000)
			or state.InJail or flags.in_prison
		if failHadImpact then
			table.insert(outcome.suggestedProducts, {
				key = "GOD_MODE",
				reason = "failed_event",
				message = "⚡ Never fail again with God Mode!",
				priority = 4,
				isGamepass = true,
			})
		end
	end
	
	-- 7. MAFIA: Only suggest when contextually relevant (crime events, got arrested, etc.)
	-- CRITICAL FIX #708: Was triggering on ANY event when Money < 500
	-- BUG: "MAFIA KEEPS SPAM POPPING UP RANDOMLY" - too loose criteria
	-- Now only suggests during crime-related events or very low money after negative outcome
	if not flags.in_mob and not (state.GamepassOwnership or {}).mafia then
		if (state.Age or 0) >= 18 then
			local isCrimeEvent = eventDef and eventDef.id and (
				tostring(eventDef.id):find("crime") or 
				tostring(eventDef.id):find("shady") or
				tostring(eventDef.id):find("gang") or
				tostring(eventDef.id):find("steal") or
				tostring(eventDef.id):find("arrest") or
				tostring(eventDef.id):find("prison") or
				tostring(eventDef.id):find("jail")
			)
			local isDesperatelyBroke = (state.Money or 0) < 0 and outcome.moneyChange < -500
			if isCrimeEvent or isDesperatelyBroke then
				table.insert(outcome.suggestedProducts, {
					key = "MAFIA",
					reason = "crime_context",
					message = "🔫 Join the Mafia and take control!",
					priority = 3,
					isGamepass = true,
				})
			end
		end
	end
	
	-- 8. CELEBRITY: Only suggest when relevant (high-looks events, talent shows, etc.)
	-- CRITICAL FIX #708: Was triggering on ANY event when Looks >= 70
	local looks = (state.Stats and state.Stats.Looks) or 50
	if looks >= 80 and not flags.fame_career and not (state.GamepassOwnership or {}).celebrity then
		if (state.Age or 0) >= 16 and (state.Age or 0) <= 40 then
			local isFameEvent = eventDef and eventDef.id and (
				tostring(eventDef.id):find("talent") or
				tostring(eventDef.id):find("fame") or
				tostring(eventDef.id):find("social_media") or
				tostring(eventDef.id):find("celebrity") or
				tostring(eventDef.id):find("viral") or
				tostring(eventDef.id):find("audition") or
				tostring(eventDef.id):find("spotlight")
			)
			if isFameEvent then
				table.insert(outcome.suggestedProducts, {
					key = "CELEBRITY",
					reason = "fame_context",
					message = "⭐ Become famous with your looks!",
					priority = 2,
					isGamepass = true,
				})
			end
		end
	end
	
	-- 9. SUPERHERO PASS: Suggest when player is on superhero path but doesn't own expansion
	local currentPath = (state.Paths and state.Paths.active) or state.ActivePath or ""
	local isOnSuperheroPath = currentPath == "superhero" and (flags.superhero_path_started or flags.has_powers or flags.pursuing_powers)
	local ownsSuperheroPass = flags.superhero_gamepass or (state.GamepassOwnership or {}).superhero
	if isOnSuperheroPath and not ownsSuperheroPass then
		local eventIdStr = eventDef and eventDef.id and tostring(eventDef.id) or ""
		local eventCatStr = eventDef and eventDef.category and tostring(eventDef.category) or ""
		local isSuperheroEvent = (
			eventIdStr:find("power") or
			eventIdStr:find("hero") or
			eventIdStr:find("villain") or
			eventIdStr:find("nemesis") or
			eventIdStr:find("training") or
			eventIdStr:find("superhero") or
			eventIdStr:find("rescue") or
			eventIdStr:find("identity") or
			eventIdStr:find("fight_crime") or
			eventIdStr:find("combat") or
			eventIdStr:find("crisis") or
			eventCatStr:find("superhero")
		)
		local isPremiumChoice = choiceIndex and resolvedChoices[choiceIndex] and resolvedChoices[choiceIndex].requiresGamepass == "SUPERHERO"
		local isAnyEventOnPath = flags.has_powers and math.random(1, 3) == 1
		if isSuperheroEvent or isPremiumChoice or isAnyEventOnPath then
			local powerType = flags.superhero_power_type or flags.power_type
			local promoMessages = {
				"🦸 Unlock your FULL potential! Nemesis battles, team HQ, world crises & more!",
				"⚡ Superheroes Expanded: Power evolution, corruption arcs & ultimate abilities!",
				"🌍 Save the world! Get deeper storylines, nemesis system & power combos!",
				"💥 Expand your hero journey! Epic missions, team building & secret identities!",
			}
			if powerType then
				local powerPromos = {
					strength = "💪 Unlock Ground Slam, power evolution & epic strength storylines!",
					speed = "⚡ Unlock Speed Mirage, time dilation & epic speed storylines!",
					telepathy = "🧠 Unlock Mind Shield, psychic networks & epic telepathy storylines!",
					flight = "🦅 Unlock Sonic Boom, orbital flight & epic flying storylines!",
					invisibility = "👻 Unlock Phantom Strike, shadow ops & epic stealth storylines!",
				}
				if powerPromos[powerType] then
					table.insert(promoMessages, 1, powerPromos[powerType])
				end
			end
			table.insert(outcome.suggestedProducts, {
				key = "SUPERHERO",
				reason = "superhero_path_context",
				message = promoMessages[math.random(#promoMessages)],
				priority = 6,
				isGamepass = true,
			})
		end
	end

	-- Sort by priority (highest first)
	table.sort(outcome.suggestedProducts, function(a, b) return a.priority > b.priority end)
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CENTRALIZED: Increment training_sessions for ANY superhero_training category event
	-- This gates crisis/mission events behind actual training, preventing players from
	-- jumping straight from "I have powers" to "CITY UNDER ATTACK" with no training.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local eventCategory = eventDef.category or eventDef._category or ""
	if eventCategory == "superhero_training" then
		state.Flags = state.Flags or {}
		local current = state.Flags.training_sessions
		if type(current) ~= "number" then current = 0 end
		state.Flags.training_sessions = current + 1
	end
	
	return outcome
end

-- Expose the engine
LifeEvents.EventEngine = EventEngine

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #452-455: ENHANCED EVENT WEIGHT CALCULATION
-- Additional weight modifiers for better event balance
-- ════════════════════════════════════════════════════════════════════════════════════

LifeEvents.WeightModifiers = {
	-- Base weights for different event categories
	categoryWeights = {
		milestones = 3.0,  -- High priority
		career = 2.0,
		relationships = 1.8,
		health = 1.5,
		financial = 1.5,
		random = 1.0,
		crime = 0.8,  -- Slightly less common
		mafia = 1.5,  -- Good for mob members
		royalty = 1.5,  -- Good for royals
		celebrity = 1.5,  -- Good for famous
	},
	
	-- Boost events based on player flags
	flagBoosts = {
		employed = { "career", "financial" },
		married = { "relationships" },
		has_children = { "relationships" },
		wealthy = { "financial", "assets" },
		famous = { "celebrity" },
		in_mob = { "mafia", "crime" },
		is_royalty = { "royalty" },
	},
}

function LifeEvents.getWeightModifier(event, state)
	local modifier = 1.0
	local flags = state.Flags or {}
	
	-- Category weight
	local category = event._category or "random"
	modifier = modifier * (LifeEvents.WeightModifiers.categoryWeights[category] or 1.0)
	
	-- Flag-based boosts
	for flag, categories in pairs(LifeEvents.WeightModifiers.flagBoosts) do
		if flags[flag] then
			for _, cat in ipairs(categories) do
				if category == cat then
					modifier = modifier * 1.5
				end
			end
		end
	end
	
	-- Event-specific modifiers
	if event.weightMultiplier then
		modifier = modifier * event.weightMultiplier
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Use event's getWeight function if provided!
	-- User bug: "health events aren't linked to health stat"
	-- This allows events to dynamically adjust their weight based on player state
	-- e.g., illness events more likely when health is low
	-- ═══════════════════════════════════════════════════════════════════════════════
	if event.getWeight and type(event.getWeight) == "function" then
		local success, eventWeight = pcall(event.getWeight, state)
		if success and type(eventWeight) == "number" then
			-- Event weight is returned as percentage (100 = normal, 150 = 50% more likely)
			modifier = modifier * (eventWeight / 100)
		end
	end
	
	return modifier
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #456-458: LIFE STAGE TRANSITION HELPERS
-- Detect and trigger life stage changes
-- ════════════════════════════════════════════════════════════════════════════════════

LifeEvents.LifeStageTransitions = {
	{ fromAge = 2, toAge = 3, fromStage = "baby", toStage = "toddler", event = "stage_toddler" },
	{ fromAge = 4, toAge = 5, fromStage = "toddler", toStage = "child", event = "stage_childhood" },
	{ fromAge = 12, toAge = 13, fromStage = "child", toStage = "teen", event = "stage_teen" },
	{ fromAge = 17, toAge = 18, fromStage = "teen", toStage = "young_adult", event = "stage_adult" },
	{ fromAge = 29, toAge = 30, fromStage = "young_adult", toStage = "adult", event = "stage_thirties" },
	{ fromAge = 49, toAge = 50, fromStage = "adult", toStage = "middle_age", event = "stage_midlife" },
	{ fromAge = 64, toAge = 65, fromStage = "middle_age", toStage = "senior", event = "stage_retirement" },
}

function LifeEvents.checkLifeStageTransition(state, oldAge, newAge)
	for _, transition in ipairs(LifeEvents.LifeStageTransitions) do
		if oldAge <= transition.fromAge and newAge >= transition.toAge then
			return {
				transitioned = true,
				fromStage = transition.fromStage,
				toStage = transition.toStage,
				eventId = transition.event,
			}
		end
	end
	return { transitioned = false }
end

function LifeEvents.getLifeStageEvents(stage)
	local events = {}
	
	-- Get categories for this stage
	local categories = StageCategories[stage]
	if not categories then
		return events
	end
	
	-- Collect events from those categories
	for _, category in ipairs(categories) do
		local categoryEvents = EventsByCategory[category] or {}
		for _, event in ipairs(categoryEvents) do
			table.insert(events, event)
		end
	end
	
	return events
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #459-461: CAREER SKILL REQUIREMENTS SYSTEM
-- Check if player has required skills for jobs
-- ════════════════════════════════════════════════════════════════════════════════════

LifeEvents.CareerSkillRequirements = {
	-- Tech careers
	software_engineer = { Smarts = 70, skills = { "programming" } },
	data_scientist = { Smarts = 75, skills = { "programming", "math" } },
	it_manager = { Smarts = 65, skills = { "programming", "leadership" } },
	
	-- Medical careers
	doctor = { Smarts = 85, education = "medical" },
	nurse = { Smarts = 60, education = "bachelor" },
	surgeon = { Smarts = 90, education = "medical", skills = { "surgery" } },
	
	-- Finance careers
	investment_banker = { Smarts = 75, education = "bachelor", skills = { "finance" } },
	accountant = { Smarts = 65, education = "bachelor" },
	cfo = { Smarts = 80, education = "master", skills = { "finance", "leadership" } },
	
	-- Legal careers
	lawyer = { Smarts = 75, education = "law" },
	judge = { Smarts = 80, education = "law", yearsExperience = 10 },
	
	-- Entertainment careers
	actor = { Looks = 60 },
	model = { Looks = 75 },
	musician = { skills = { "music" } },
	
	-- Leadership
	ceo = { Smarts = 70, skills = { "leadership" }, yearsExperience = 8 },
	politician = { Smarts = 60, Looks = 50, skills = { "public_speaking" } },
}

function LifeEvents.checkCareerRequirements(state, careerId)
	local requirements = LifeEvents.CareerSkillRequirements[careerId]
	if not requirements then
		return true, nil -- No requirements
	end
	
	local missing = {}
	
	-- Check stats
	for stat, minValue in pairs({ Smarts = requirements.Smarts, Looks = requirements.Looks }) do
		if minValue then
			local playerValue = (state.Stats and state.Stats[stat]) or state[stat] or 0
			if playerValue < minValue then
				table.insert(missing, string.format("%s %d+ (have %d)", stat, minValue, playerValue))
			end
		end
	end
	
	-- Check education
	if requirements.education then
		local playerEd = state.Education or "none"
		local edLevels = { none = 0, high_school = 1, associate = 2, bachelor = 3, master = 4, law = 5, medical = 6, phd = 7 }
		
		if (edLevels[playerEd] or 0) < (edLevels[requirements.education] or 0) then
			table.insert(missing, string.format("%s degree required", requirements.education))
		end
	end
	
	-- Check skills
	if requirements.skills then
		local playerSkills = (state.CareerInfo and state.CareerInfo.skills) or {}
		for _, skill in ipairs(requirements.skills) do
			if not playerSkills[skill] then
				table.insert(missing, string.format("%s skill required", skill))
			end
		end
	end
	
	-- Check experience
	if requirements.yearsExperience then
		local yearsAtJob = (state.CareerInfo and state.CareerInfo.yearsAtJob) or 0
		if yearsAtJob < requirements.yearsExperience then
			table.insert(missing, string.format("%d years experience required", requirements.yearsExperience))
		end
	end
	
	if #missing > 0 then
		return false, missing
	end
	
	return true, nil
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #462-464: RELATIONSHIP EVENT REQUIREMENTS
-- Check relationship requirements for events
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.checkRelationshipRequirements(event, state)
	local requirements = event.relationshipRequirements or event.requiresRelationship
	if not requirements then
		return true
	end
	
	local relationships = state.Relationships or {}
	
	-- Check for specific relationship type
	if type(requirements) == "string" then
		-- Simple requirement like "partner" or "parent"
		if relationships[requirements:lower()] then
			return true
		end
		
		-- Check for partner
		if requirements == "partner" then
			for _, rel in pairs(relationships) do
				if type(rel) == "table" and (rel.type == "romantic" or rel.role == "Partner") then
					if rel.alive ~= false then
						return true
					end
				end
			end
		end
		
		return false
	end
	
	-- Complex requirements
	if type(requirements) == "table" then
		-- Requires any relationship
		if requirements.hasAny then
			for _, rel in pairs(relationships) do
				if type(rel) == "table" and rel.alive ~= false then
					return true
				end
			end
			return false
		end
		
		-- Requires specific type
		if requirements.type then
			for _, rel in pairs(relationships) do
				if type(rel) == "table" and rel.type == requirements.type then
					if rel.alive ~= false then
						-- Check relationship strength if required
						if requirements.minStrength then
							if (rel.relationship or 0) >= requirements.minStrength then
								return true
							end
						else
							return true
						end
					end
				end
			end
			return false
		end
		
		-- Requires minimum count
		if requirements.minCount then
			local count = 0
			for _, rel in pairs(relationships) do
				if type(rel) == "table" and rel.alive ~= false then
					count = count + 1
				end
			end
			return count >= requirements.minCount
		end
	end
	
	return true
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #465: COMPREHENSIVE YEARLY PROGRESSION CHECK
-- Called to process all yearly updates for premium features
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.processYearlyProgression(state)
	local results = {
		events = {},
		messages = {},
	}
	
	-- CRITICAL FIX: Clear "this year" flags at the start of each year
	-- These flags prevent conflicting events from firing in the same year
	if state.Flags then
		state.Flags.housing_changed_this_year = nil
		state.Flags.major_life_event_this_year = nil
	end
	
	-- Check for life stage transition
	local prevAge = (state.Age or 1) - 1
	local transition = LifeEvents.checkLifeStageTransition(state, prevAge, state.Age)
	-- CRITICAL FIX: Nil-safe stage name formatting
	if transition and transition.transitioned then
		local fromStage = transition.fromStage or "unknown"
		local toStage = transition.toStage or "unknown"
		-- Ensure they're strings before calling gsub
		fromStage = tostring(fromStage):gsub("_", " "):gsub("^%l", string.upper)
		toStage = tostring(toStage):gsub("_", " "):gsub("^%l", string.upper)
		table.insert(results.messages, string.format("Life Stage: %s → %s", fromStage, toStage))
	end
	
	-- Fame career progression
	if state.FameState and state.FameState.careerPath then
		state.FameState.yearsInCareer = (state.FameState.yearsInCareer or 0) + 1
	end
	
	-- Royal reign progression
	if state.RoyalState and state.RoyalState.isMonarch then
		state.RoyalState.reignYears = (state.RoyalState.reignYears or 0) + 1
	end
	
	-- Mafia years progression
	if state.MobState and state.MobState.inMob then
		state.MobState.yearsInMob = (state.MobState.yearsInMob or 0) + 1
	end
	
	-- Career years progression
	if state.CurrentJob then
		state.CareerInfo = state.CareerInfo or {}
		state.CareerInfo.yearsAtJob = (state.CareerInfo.yearsAtJob or 0) + 1
	end
	
	return results
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #RETENTION-1: STORY ARC / CLIFFHANGER SYSTEM
-- Allows events to schedule followup events that trigger in future years
-- This creates "to be continued..." moments that encourage return visits
-- ════════════════════════════════════════════════════════════════════════════════════

--[[
Story Arc Event Fields:
- storyArcId: string - Unique ID for this story arc
- storyArcStep: number - Which step this is (1, 2, 3...)
- storyArcTotal: number - Total steps in arc
- scheduleFollowup: { eventId = "...", delayYears = 1, message = "To be continued..." }
- requiresPreviousArc: { arcId = "...", step = 1 } - Requires previous arc step completed

Usage in event definition:
{
  id = "crime_heist_planning",
  storyArcId = "big_heist",
  storyArcStep = 1,
  storyArcTotal = 3,
  scheduleFollowup = {
    eventId = "crime_heist_execution",
    delayYears = 1,
    cliffhangerMessage = "The heist is planned for next year..."
  },
  ...
}
]]

-- Schedule a followup event for a story arc
function LifeEvents.scheduleStoryFollowup(state, arcId, eventId, delayYears, message)
	if not state then return end
	state.PendingStoryArcs = state.PendingStoryArcs or {}
	
	local targetAge = (state.Age or 0) + (delayYears or 1)
	
	state.PendingStoryArcs[arcId] = {
		eventId = eventId,
		targetAge = targetAge,
		cliffhangerMessage = message,
		scheduledAt = state.Age,
	}
	
	-- Set flag so UI can show "to be continued"
	state.Flags = state.Flags or {}
	state.Flags.has_pending_story = true
	state.Flags["pending_" .. arcId] = true
end

-- Check if any scheduled story events should trigger
function LifeEvents.checkPendingStoryArcs(state)
	if not state or not state.PendingStoryArcs then return nil end
	
	local age = state.Age or 0
	local triggeredArcs = {}
	
	for arcId, arcData in pairs(state.PendingStoryArcs) do
		if arcData.targetAge and age >= arcData.targetAge then
			table.insert(triggeredArcs, {
				arcId = arcId,
				eventId = arcData.eventId,
				cliffhangerMessage = arcData.cliffhangerMessage,
			})
		end
	end
	
	return #triggeredArcs > 0 and triggeredArcs or nil
end

-- Clear a story arc after it's completed
function LifeEvents.completeStoryArc(state, arcId)
	if not state then return end
	
	-- Record completion
	state.CompletedStoryArcs = state.CompletedStoryArcs or {}
	state.CompletedStoryArcs[arcId] = {
		completedAt = state.Age,
		completedYear = os.date("%Y"),
	}
	
	-- Clear pending
	if state.PendingStoryArcs then
		state.PendingStoryArcs[arcId] = nil
	end
	
	-- Clear flags
	if state.Flags then
		state.Flags["pending_" .. arcId] = nil
		-- Only clear has_pending_story if no other arcs pending
		local hasPending = false
		if state.PendingStoryArcs then
			for _ in pairs(state.PendingStoryArcs) do
				hasPending = true
				break
			end
		end
		if not hasPending then
			state.Flags.has_pending_story = nil
		end
	end
end

-- Get cliffhanger messages for UI display
function LifeEvents.getPendingCliffhangers(state)
	if not state or not state.PendingStoryArcs then return {} end
	
	local cliffhangers = {}
	local age = state.Age or 0
	
	for arcId, arcData in pairs(state.PendingStoryArcs) do
		if arcData.cliffhangerMessage and arcData.targetAge then
			local yearsUntil = arcData.targetAge - age
			if yearsUntil > 0 then
				table.insert(cliffhangers, {
					arcId = arcId,
					message = arcData.cliffhangerMessage,
					yearsUntil = yearsUntil,
				})
			end
		end
	end
	
	return cliffhangers
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #END-LIFE-2: COMPREHENSIVE LIFE SUMMARY GENERATOR
-- Generates a rich, personalized summary of the player's entire life journey
-- Used for death screen / end-of-life recap to make endings feel rewarding
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.generateLifeSummary(state)
	if not state then return { title = "Life Summary", sections = {} } end
	
	local flags = state.Flags or {}
	local age = state.Age or 0
	local money = state.Money or 0
	local fame = state.Fame or 0
	local stats = state.Stats or {}
	
	local summary = {
		title = "",
		subtitle = "",
		sections = {},
		highlights = {},
		stats = {},
	}
	
	-- Determine life title based on achievements
	if age >= 100 then
		summary.title = "A Legendary Century"
		summary.subtitle = string.format("Lived to the incredible age of %d", age)
	elseif flags.mob_boss then
		summary.title = "The Godfather's Legacy"
		summary.subtitle = "Rose to become a mob boss"
	elseif flags.is_royalty then
		summary.title = "A Royal Life"
		summary.subtitle = "Born into or married into royalty"
	elseif fame >= 90 then
		summary.title = "A Legend is Gone"
		summary.subtitle = "World-famous icon"
	elseif fame >= 70 then
		summary.title = "Star Power"
		summary.subtitle = "Achieved lasting fame"
	elseif money >= 10000000 then
		summary.title = "Billionaire's Legacy"
		summary.subtitle = string.format("Amassed $%s", tostring(money))
	elseif money >= 1000000 then
		summary.title = "Millionaire's Journey"
		summary.subtitle = string.format("Net worth: $%s", tostring(money))
	elseif flags.legendary_heist then
		summary.title = "Master of the Heist"
		summary.subtitle = "Pulled off a legendary score"
	elseif flags.grandparent then
		summary.title = "Family Legacy"
		summary.subtitle = "Left behind a loving family"
	elseif flags.crime_boss or flags.kingpin then
		summary.title = "Criminal Empire"
		summary.subtitle = "Built an underground empire"
	elseif flags.philanthropist then
		summary.title = "A Generous Soul"
		summary.subtitle = "Known for giving back"
	else
		summary.title = "A Life Lived"
		summary.subtitle = string.format("Lived to age %d", age)
	end
	
	-- Career Section
	local careerSection = { title = "💼 Career", items = {} }
	if state.CareerInfo and state.CareerInfo.lastJob then
		local job = state.CareerInfo.lastJob
		table.insert(careerSection.items, string.format("Final Position: %s", job.name or "Unknown"))
		if state.CareerInfo.totalYearsWorked then
			table.insert(careerSection.items, string.format("Years Worked: %d", state.CareerInfo.totalYearsWorked))
		end
	end
	if flags.retired then
		table.insert(careerSection.items, "Retired successfully")
	end
	if #careerSection.items > 0 then
		table.insert(summary.sections, careerSection)
	end
	
	-- Family Section
	local familySection = { title = "👨‍👩‍👧‍👦 Family", items = {} }
	if flags.married or flags.has_spouse then
		table.insert(familySection.items, "Found lasting love")
	end
	if flags.parent or flags.has_children then
		table.insert(familySection.items, "Raised children")
	end
	if flags.grandparent then
		table.insert(familySection.items, "Became a grandparent")
	end
	if #familySection.items > 0 then
		table.insert(summary.sections, familySection)
	end
	
	-- Achievements Section
	local achieveSection = { title = "🏆 Achievements", items = {} }
	if flags.lifetime_achievement then table.insert(achieveSection.items, "Won Lifetime Achievement Award") end
	if flags.legendary_heist then table.insert(achieveSection.items, "Pulled off a legendary heist") end
	if flags.mob_boss then table.insert(achieveSection.items, "Became mob boss") end
	if flags.centenarian then table.insert(achieveSection.items, "Lived to 100!") end
	if flags.is_royalty then table.insert(achieveSection.items, "Royalty") end
	if fame >= 90 then table.insert(achieveSection.items, "World-famous") end
	if flags.supercar_owner or flags.ferrari_owner then table.insert(achieveSection.items, "Owned supercars") end
	if flags.mansion_owner then table.insert(achieveSection.items, "Owned a mansion") end
	if #achieveSection.items > 0 then
		table.insert(summary.sections, achieveSection)
	end
	
	-- Notable Highlights
	if age >= 90 then table.insert(summary.highlights, string.format("🎂 Reached %d years old!", age)) end
	if money >= 1000000 then table.insert(summary.highlights, "💰 Became a millionaire!") end
	if fame >= 70 then table.insert(summary.highlights, "⭐ Achieved fame!") end
	if flags.legendary_heist then table.insert(summary.highlights, "🎭 Legendary heist completed!") end
	
	-- Final Stats
	summary.stats = {
		{ label = "Age at Death", value = tostring(age) },
		{ label = "Net Worth", value = string.format("$%d", money) },
		{ label = "Fame Level", value = string.format("%d%%", fame) },
		{ label = "Health", value = string.format("%d%%", stats.Health or 0) },
		{ label = "Happiness", value = string.format("%d%%", stats.Happiness or 0) },
	}
	
	return summary
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #RETENTION-2: DAILY LOGIN STREAK TRACKING
-- Track consecutive daily logins for retention rewards
-- ════════════════════════════════════════════════════════════════════════════════════

function LifeEvents.updateLoginStreak(state)
	if not state then return 0 end
	
	state.RetentionData = state.RetentionData or {}
	local now = os.time()
	local lastLogin = state.RetentionData.lastLoginTime or 0
	local daysSinceLastLogin = math.floor((now - lastLogin) / 86400)
	
	if daysSinceLastLogin == 0 then
		-- Same day, no update
		return state.RetentionData.loginStreak or 1
	elseif daysSinceLastLogin == 1 then
		-- Consecutive day! Increase streak
		state.RetentionData.loginStreak = (state.RetentionData.loginStreak or 0) + 1
	else
		-- Streak broken
		state.RetentionData.loginStreak = 1
	end
	
	state.RetentionData.lastLoginTime = now
	state.RetentionData.totalLogins = (state.RetentionData.totalLogins or 0) + 1
	
	-- Set milestone flags
	local streak = state.RetentionData.loginStreak
	state.Flags = state.Flags or {}
	if streak >= 3 then state.Flags.login_streak_3 = true end
	if streak >= 7 then state.Flags.login_streak_7 = true end
	if streak >= 14 then state.Flags.login_streak_14 = true end
	if streak >= 30 then state.Flags.login_streak_30 = true end
	
	return streak
end

-- ════════════════════════════════════════════════════════════════════════════════════
-- AUTO-INITIALIZATION
-- ════════════════════════════════════════════════════════════════════════════════════

LifeEvents.init()

function LifeEvents.getEventById(id)
	return AllEvents[id]
end

return LifeEvents
