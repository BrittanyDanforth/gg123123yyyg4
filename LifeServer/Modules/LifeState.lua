--[[
	LifeState.lua
	
	Manages player state for the BitLife-style game.
	Provides a clean interface for state manipulation and serialization.
]]

local LifeState = {}
LifeState.__index = LifeState

local RANDOM = Random.new()

-- ════════════════════════════════════════════════════════════════════════════
-- CONSTRUCTOR
-- ════════════════════════════════════════════════════════════════════════════

function LifeState.new(player)
	local self = setmetatable({}, LifeState)
	
	-- Identity
	self.Player = player
	self.Name = nil
	self.Gender = nil
	
	-- Age & Time
	self.Age = 0
	self.Year = 2025
	
	-- Core Stats (0-100)
	self.Stats = {
		Happiness = 75 + RANDOM:NextInteger(-10, 10),
		Health = 100,
		Smarts = 50 + RANDOM:NextInteger(-15, 15),
		Looks = 50 + RANDOM:NextInteger(-15, 15),
	}
	
	-- Shorthand access
	self.Happiness = self.Stats.Happiness
	self.Health = self.Stats.Health
	self.Smarts = self.Stats.Smarts
	self.Looks = self.Stats.Looks
	
	-- Money
	self.Money = 0
	
	-- Education
	self.Education = "none" -- none, high_school, community, bachelor, master, law, medical, phd
	self.EducationData = {
		Status = "none", -- none, enrolled, completed
		Level = nil,
		Progress = 0,
		Duration = nil, -- CRITICAL FIX: nil instead of 0 to prevent divide-by-zero in progress calc
		Institution = nil,
		GPA = nil,
		Debt = 0,
		CreditsEarned = 0,
		CreditsRequired = 0,
		Year = 0,
		TotalYears = 0,
	}
	
	-- Career
	self.CurrentJob = nil -- { id, name, company, salary, category }
	self.CareerInfo = {
		performance = 0,
		promotionProgress = 0,
		yearsAtJob = 0,
		raises = 0,
		promotions = 0, -- CRITICAL FIX: Track promotions separately from raises
		careerHistory = {},
		skills = {},
	}
	self.Career = {
		track = nil, -- current career track
		education = nil,
	}
	
	-- CRITICAL FIX: YearLog tracks events that happen during the year
	-- Used by generateYearSummary for event-based summaries instead of random messages
	self.YearLog = {}
	
	-- Prison
	self.InJail = false
	self.JailYearsLeft = 0
	
	-- Relationships
	self.Relationships = {}
	
	-- Assets
	self.Assets = {
		Properties = {},
		Vehicles = {},
		Items = {},
		Investments = {},
		Crypto = {},
		Businesses = {},
	}
	
	-- Flags (story/behavior tracking)
	self.Flags = {}
	
	-- CRITICAL FIX: Activity cooldown tracking for repeatable activities
	-- User bug: "Add cooldown validation for repeatable activities"
	self.ActivityHistory = {}
	
	-- CRITICAL FIX: Pet data for pet lifecycle tracking
	self.PetData = {}
	
	-- CRITICAL FIX: Child count for family tracking
	self.ChildCount = 0
	
	-- Career hints from childhood choices
	self.CareerHints = {}
	
	-- Story arcs the player is pursuing
	self.StoryArcs = {}
	
	-- Story Paths progress
	self.Paths = {
		active = nil,
	}
	self.ActivePath = nil
	
	-- Fame (0-100)
	self.Fame = 0
	
	-- ════════════════════════════════════════════════════════════════════════════
	-- PREMIUM FEATURE: Organized Crime/Mob State
	-- CRITICAL FIX #12: Full mob state initialization
	-- ════════════════════════════════════════════════════════════════════════════
	self.MobState = {
		inMob = false,
		familyId = nil,
		familyName = nil,
		familyEmoji = nil,
		familyColor = nil,
		rankIndex = 1,
		rankLevel = 1,
		rankName = "Associate",
		rankEmoji = "👤",
		respect = 0,
		notoriety = 0,
		heat = 0,
		loyalty = 100,
		kills = 0,
		earnings = 0,
		yearsInMob = 0,
		operationsCompleted = 0,
		operationsFailed = 0,
		operations = {}, -- Available operations
		territories = {},
		lastEvent = nil,
	}
	
	-- ════════════════════════════════════════════════════════════════════════════
	-- PREMIUM FEATURE: Royalty State
	-- CRITICAL FIX #13: Full royalty state initialization
	-- ════════════════════════════════════════════════════════════════════════════
	self.RoyalState = {
		isRoyal = false,
		isMonarch = false,
		country = nil,
		countryName = nil,
		countryEmoji = nil,
		palace = nil,
		title = nil,
		lineOfSuccession = 0,
		popularity = 0,
		scandals = 0,
		dutiesCompleted = 0,
		dutyStreak = 0,
		reignYears = 0,
		wealth = 0,
		awards = {},
		charitiesPatronized = {},
		stateVisits = {},
	}
	
	-- ════════════════════════════════════════════════════════════════════════════
	-- PREMIUM FEATURE: Celebrity/Fame State
	-- CRITICAL FIX #14: Full celebrity state initialization
	-- CRITICAL FIX #USER-31: Added ALL entertainment career stat fields
	-- These MUST exist for the client to display career stats properly!
	-- ════════════════════════════════════════════════════════════════════════════
	self.FameState = {
		isFamous = false,
		careerPath = nil, -- rapper, streamer, influencer, actor, musician
		careerName = nil,
		currentStage = 1, -- CRITICAL FIX: Lua is 1-indexed, was 0 which caused nil stage lookups
		stageName = nil,
		subType = nil, -- genre, sport, platform, etc.
		yearsInCareer = 0,
		lastPromotionYear = 0,
		followers = 0,
		endorsements = {},
		awards = {},
		scandals = 0,
		fameLevel = "Unknown",
		
		-- ═══════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #USER-31: RAPPER/MUSICIAN STATS
		-- These are set by rapper events and displayed in OccupationScreen
		-- ═══════════════════════════════════════════════════════════════════════
		monthlyListeners = 0,
		totalStreams = 0,
		totalTracks = 0,
		albumsReleased = 0,
		mixtapesReleased = 0,
		epsReleased = 0,
		showsPerformed = 0,
		toursCompleted = 0,
		collabs = 0,
		battleWins = 0,
		radioPlays = 0,
		blogFeatures = 0,
		viralMoments = 0,
		majorFeatures = 0,
		musicVideos = 0,
		connections = 0,
		style = nil,
		producerConnect = false,
		
		-- ═══════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #USER-31: STREAMER/YOUTUBER STATS
		-- These are set by creator events and displayed in OccupationScreen
		-- ═══════════════════════════════════════════════════════════════════════
		subscribers = 0,
		totalViews = 0,
		totalVideos = 0,
		viralVideos = 0,
		contentType = nil,
		brandDeals = 0,
		
		-- ═══════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #USER-31: INFLUENCER STATS
		-- ═══════════════════════════════════════════════════════════════════════
		totalPosts = 0,
		totalLikes = 0,
	}
	
	-- ════════════════════════════════════════════════════════════════════════════
	-- PREMIUM FEATURE: God Mode State
	-- CRITICAL FIX #15: God mode tracking
	-- ════════════════════════════════════════════════════════════════════════════
	self.GodModeState = {
		enabled = false,
		editsThisLife = 0,
		lastEditAge = 0,
	}
	
	-- Premium gamepass ownership flags
	self.GamepassOwnership = {
		royalty = false,
		mafia = false,
		celebrity = false,
		godMode = false,
		bitizenship = false,
		timeMachine = false,
		bossMode = false,
	}
	
	-- Event History (for preventing repeats)
	self.EventHistory = {
		occurrences = {},
		lastOccurrence = {},
		completed = {},
		recentCategories = {},
		recentEvents = {},
	}
	
	-- Death info
	self.CauseOfDeath = nil
	
	-- State flags
	self.awaitingDecision = false
	self.PendingFeed = nil
	self.lastFeed = nil
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- AGE ADVANCEMENT
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:AdvanceAge()
	self.Age = self.Age + 1
	self.Year = self.Year + 1
	
	-- Sync stat shortcuts
	self.Happiness = self.Stats.Happiness
	self.Health = self.Stats.Health
	self.Smarts = self.Stats.Smarts
	self.Looks = self.Stats.Looks
	
	-- Age-based stat decay
	if self.Age > 50 then
		local decay = math.floor((self.Age - 50) / 15)
		self.Stats.Health = math.max(0, self.Stats.Health - decay)
		self.Stats.Looks = math.max(0, self.Stats.Looks - math.floor(decay / 2))
		self.Health = self.Stats.Health
		self.Looks = self.Stats.Looks
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- EDUCATION AUTO-PROGRESSION (BitLife-style automatic school progression)
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Age 5: Start elementary school
	-- CRITICAL FIX: Elementary/Middle school are silent progressions - NO graduation events
	-- Only High School and higher get graduation events
	if self.Age == 5 and self.Education == "none" then
		self.EducationData.Status = "enrolled"
		self.EducationData.Institution = "Elementary School"
		self.EducationData.Level = "elementary" -- Mark as pre-high-school level
		self.EducationData.Duration = 6 -- Elementary is 6 years (ages 5-10)
		self.EducationData.Progress = 0
		self.Flags.in_school = true
	end
	
	-- CRITICAL FIX: If state.Education somehow got set to a pre-high-school level,
	-- reset it to "none" so auto-progression can continue. This fixes existing saves
	-- where the education sync bug set state.Education = "elementary" permanently.
	-- BUG: A 27-year-old player was stuck showing "In Elementary School" because
	-- state.Education was "elementary" and all age-transition checks require "none".
	if self.Education == "elementary" or self.Education == "middle_school" 
		or self.Education == "preschool" or self.Education == "kindergarten" then
		self.Education = "none"
	end
	
	-- Age 11: Middle school transition (automatic, no graduation message)
	if self.Age == 11 and self.Education == "none" then
		self.EducationData.Institution = "Middle School"
		self.EducationData.Level = "middle_school" -- Still pre-high-school
		self.EducationData.Duration = 3 -- Middle school is 3 years (ages 11-13)
		self.EducationData.Progress = 0 -- Reset progress for new phase
		-- No graduation message - this is silent progression
	end
	
	-- Age 14: Start high school (still no diploma yet!)
	-- CRITICAL FIX: Only set up high school if not already enrolled (event may have handled this)
	if self.Age == 14 and self.Education == "none" then
		-- Only initialize if not already set up by the Teen event
		if not self.EducationData.Institution or self.EducationData.Institution == "Middle School" then
			self.EducationData.Institution = "High School"
			self.EducationData.Level = "high_school"
			self.EducationData.Status = "enrolled"
			self.EducationData.Duration = 4 -- High school takes 4 years (ages 14-18)
			self.EducationData.Progress = self.EducationData.Progress or 0 -- Don't reset if already has progress
			self.Flags.in_high_school = true
		end
	end
	
	-- Age 18: Auto-graduate high school if player hasn't already via event
	-- This ensures EVERYONE gets high school education by 18
	-- CRITICAL FIX: Don't auto-graduate if player is in jail - they need to finish later
	-- CRITICAL FIX #806: Don't overwrite college enrollment! Only auto-graduate if STILL in high school
	if self.Age == 18 then
		if not self.InJail then
			-- CRITICAL FIX #806: Check if player has ALREADY enrolled in higher education via event
			-- If EducationData.Level is bachelor/community/trade/etc., DON'T overwrite it!
			local currentLevel = self.EducationData and self.EducationData.Level or "none"
			local isHigherEd = currentLevel == "bachelor" or currentLevel == "community" or currentLevel == "trade" 
				or currentLevel == "master" or currentLevel == "phd" or currentLevel == "law" or currentLevel == "medical"
			local hasCollegeFlags = self.Flags.in_college or self.Flags.college_student or self.Flags.enrolled_college
			
			-- Only auto-graduate if NOT in higher education and NOT already graduated
			if not isHigherEd and not hasCollegeFlags and not self.Flags.graduated_high_school then
				if self.Education == "none" or (self.EducationData.Status == "enrolled" and 
					(currentLevel == "high_school" or currentLevel == "middle_school" or currentLevel == "elementary" or currentLevel == nil or currentLevel == "none")) then
					self.Education = "high_school"
					self.EducationData.Status = "completed"
					self.EducationData.Level = "high_school"
					self.Flags.graduated_high_school = true
					self.Flags.high_school_graduate = true
					self.Flags.has_diploma = true
					self.Flags.has_ged_or_diploma = true
					self.Flags.in_high_school = nil
					if not self.PendingFeed then
						self.PendingFeed = "You automatically graduated from high school!"
					end
				end
			end
		else
			-- Player is in jail at 18 - mark that they missed graduation
			self.Flags.missed_graduation = true
			self.EducationData.Status = "suspended"
			if not self.PendingFeed then
				self.PendingFeed = "You couldn't attend graduation because you're in prison."
			end
		end
	end
	
	-- CRITICAL FIX: Allow late high school graduation when released from jail
	-- If player missed graduation due to jail and is now out, let them complete it
	if self.Age >= 18 and self.Age <= 25 then
		if not self.InJail and self.Flags.missed_graduation then
			if self.Education == "none" then
				-- Option to get GED in prison should set this flag
				if self.EducationData and self.EducationData.Status ~= "suspended" then
					self.Education = "high_school"
					self.EducationData.Status = "completed"
					self.EducationData.Level = "high_school"
					self.Flags.graduated_high_school = true
					self.Flags.high_school_graduate = true
					self.Flags.got_ged = true
					self.Flags.missed_graduation = nil
					if not self.PendingFeed then
						self.PendingFeed = "You earned your GED!"
					end
				end
			end
		end
	end
	
	-- NOTE: Jail time is now decremented in LifeBackend.lua to prevent DOUBLE decrementation bug
	-- The duplicate code here was causing jail sentences to decrease by 2 years per age instead of 1
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PENSION/RETIREMENT INCOME SYSTEM
	-- Retirees receive monthly pension based on their career history
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if self.Flags and self.Flags.retired then
		local pensionAmount = self.Flags.pension_amount or 0
		
		-- If no pension was set, calculate a basic social security amount
		if pensionAmount == 0 then
			-- Base social security: $12,000/year minimum, scaled by smarts (work history proxy)
			local baseSSI = 12000
			local smartsBonus = (self.Stats.Smarts or 50) * 100 -- Up to $5,000 extra
			pensionAmount = baseSSI + smartsBonus
			self.Flags.pension_amount = pensionAmount
		end
		
		-- Add annual pension (paid monthly but processed yearly)
		if pensionAmount > 0 then
			self.Money = (self.Money or 0) + pensionAmount
			-- Don't set PendingFeed if there's already one (avoid overwriting important messages)
			if not self.PendingFeed then
				self.PendingFeed = string.format("You received $%s in pension income.", pensionAmount)
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- SEMI-RETIRED INCOME (Part-time work)
	-- CRITICAL FIX: REMOVED duplicate salary payment!
	-- Semi-retired workers already get paid through LifeBackend:tickCareer()
	-- Having it here too was causing double-payment bug.
	-- 
	-- Note: The salary for semi-retired is halved when they become semi-retired
	-- (see Adult.lua and LifeStageSystem.lua onResolve handlers)
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- (Salary payment handled by LifeBackend:tickCareer, not here)
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- STAT MANIPULATION
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:ModifyStat(statName, delta)
	-- CRITICAL FIX: Initialize stat if missing (prevents silent failures)
	if self.Stats[statName] == nil then
		-- Initialize common stats to default values
		local defaults = { Happiness = 50, Health = 50, Smarts = 50, Looks = 50 }
		if defaults[statName] then
			self.Stats[statName] = defaults[statName]
		else
			return self -- Unknown stat, skip silently
		end
	end
	self.Stats[statName] = math.clamp(self.Stats[statName] + delta, 0, 100)
	self[statName] = self.Stats[statName]
	
	-- CRITICAL FIX: Check for death when health reaches 0
	-- User bug: "health going negative without triggering death"
	if statName == "Health" and self.Stats.Health <= 0 then
		self:TriggerDeath("Health depleted")
	end
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Trigger death properly when health reaches 0
-- Ensures consistent death handling across the game
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:TriggerDeath(cause)
	self.IsDead = true
	self.DeathReason = cause or "Unknown causes"
	self.DeathAge = self.Age
	self.DeathYear = self.Year
	self.Stats.Health = 0
	self.Health = 0
	
	-- Set death flags
	self.Flags = self.Flags or {}
	self.Flags.dead = true
	self.Flags.deceased = true
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Validate all stats are within proper ranges (0-100)
-- Call this periodically to fix any corrupted stat values
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:ValidateStats()
	self.Stats = self.Stats or {}
	
	-- Ensure all stats are numbers and within range
	local statNames = { "Happiness", "Health", "Smarts", "Looks" }
	for _, statName in ipairs(statNames) do
		local value = self.Stats[statName]
		if type(value) ~= "number" then
			value = 50  -- Default to 50 if corrupted
		end
		self.Stats[statName] = math.clamp(math.floor(value), 0, 100)
		self[statName] = self.Stats[statName]
	end
	
	-- Validate money (can't be negative)
	if type(self.Money) ~= "number" then
		self.Money = 0
	end
	self.Money = math.max(0, math.floor(self.Money))
	
	-- Validate age
	if type(self.Age) ~= "number" or self.Age < 0 then
		self.Age = 0
	end
	
	return self
end

function LifeState:SetStat(statName, value)
	if self.Stats[statName] ~= nil then
		self.Stats[statName] = math.clamp(value, 0, 100)
		self[statName] = self.Stats[statName]
	end
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #252-260: COMPREHENSIVE STAT SYNCHRONIZATION
-- Ensures Stats table and root properties are always in sync
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:SyncStats()
	-- Sync from Stats table to root properties
	if self.Stats then
		self.Happiness = self.Stats.Happiness
		self.Health = self.Stats.Health
		self.Smarts = self.Stats.Smarts
		self.Looks = self.Stats.Looks
	end
	return self
end

function LifeState:SyncStatsFromRoot()
	-- Sync from root properties to Stats table
	self.Stats = self.Stats or {}
	self.Stats.Happiness = self.Happiness or 50
	self.Stats.Health = self.Health or 50
	self.Stats.Smarts = self.Smarts or 50
	self.Stats.Looks = self.Looks or 50
	return self
end

function LifeState:EnsureStatSync()
	-- Ensures both directions are synced - called after events
	self.Stats = self.Stats or {}
	
	-- If Stats has values, use them as source of truth
	if self.Stats.Happiness ~= nil then
		self.Happiness = self.Stats.Happiness
	elseif self.Happiness ~= nil then
		self.Stats.Happiness = self.Happiness
	else
		self.Stats.Happiness = 50
		self.Happiness = 50
	end
	
	if self.Stats.Health ~= nil then
		self.Health = self.Stats.Health
	elseif self.Health ~= nil then
		self.Stats.Health = self.Health
	else
		self.Stats.Health = 50
		self.Health = 50
	end
	
	if self.Stats.Smarts ~= nil then
		self.Smarts = self.Stats.Smarts
	elseif self.Smarts ~= nil then
		self.Stats.Smarts = self.Smarts
	else
		self.Stats.Smarts = 50
		self.Smarts = 50
	end
	
	if self.Stats.Looks ~= nil then
		self.Looks = self.Stats.Looks
	elseif self.Looks ~= nil then
		self.Stats.Looks = self.Looks
	else
		self.Stats.Looks = 50
		self.Looks = 50
	end
	
	return self
end

function LifeState:AddMoney(amount)
	self.Money = math.max(0, self.Money + amount)
	return self
end

function LifeState:SubtractMoney(amount)
	self.Money = math.max(0, self.Money - amount)
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- FLAGS
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:SetFlag(flagName, value)
	self.Flags[flagName] = value
	return self
end

function LifeState:GetFlag(flagName)
	return self.Flags[flagName]
end

function LifeState:HasFlag(flagName)
	return self.Flags[flagName] == true
end

-- ════════════════════════════════════════════════════════════════════════════
-- RELATIONSHIPS
-- ════════════════════════════════════════════════════════════════════════════

-- CRITICAL FIX #480: Support both 2-arg (id, data) and 3-arg (id, type, strength) signatures
-- Event handlers in RelationshipsExpanded.lua use: state:AddRelationship("Partner", "romantic", 0.65)
-- But the original signature was: state:AddRelationship(id, data)
function LifeState:AddRelationship(id, typeOrData, strength)
	if type(typeOrData) == "table" then
		-- Original signature: (id, data)
		self.Relationships[id] = typeOrData
	else
		-- Event handler signature: (id, type, strength)
		-- Create a proper relationship object
		local RANDOM = Random.new()
		local maleNames = {"James", "Michael", "David", "John", "Robert", "William", "Thomas", "Daniel", "Matthew", "Anthony", "Liam", "Noah", "Oliver", "Ethan", "Lucas"}
		local femaleNames = {"Emma", "Olivia", "Ava", "Isabella", "Sophia", "Mia", "Charlotte", "Amelia", "Harper", "Evelyn", "Sarah", "Jessica", "Emily", "Ashley", "Rachel"}
		
		local relationshipType = typeOrData or "romance"
		local relationshipStrength = strength or 0.5
		
		-- Determine gender based on player's gender and relationship type
		local partnerGender = "female"
		if self.Gender == "Female" then
			partnerGender = "male"
		end
		-- Allow same-gender relationships randomly (~15% of the time for variety)
		if RANDOM:NextNumber() < 0.15 then
			partnerGender = self.Gender == "Male" and "male" or "female"
		end
		
		local nameList = partnerGender == "male" and maleNames or femaleNames
		local partnerName = nameList[RANDOM:NextInteger(1, #nameList)]
		
		local relationship = {
			id = id:lower(),
			name = partnerName,
			type = relationshipType,
			role = id, -- "Partner", "Date", etc.
			relationship = math.floor(relationshipStrength * 100), -- Convert 0-1 to 0-100
			gender = partnerGender,
			age = math.max(18, (self.Age or 18) + RANDOM:NextInteger(-5, 5)),
			alive = true,
			metAge = self.Age or 18,
		}
		
		-- Store in appropriate place based on type
		if relationshipType == "romantic" or relationshipType == "romance" then
			self.Relationships.partner = relationship
			self.Relationships[id:lower()] = relationship
		else
			self.Relationships[id:lower()] = relationship
		end
	end
	return self
end

function LifeState:GetRelationship(id)
	return self.Relationships[id]
end

function LifeState:ModifyRelationship(id, delta)
	local rel = self.Relationships[id]
	if rel then
		rel.relationship = math.clamp((rel.relationship or 50) + delta, 0, 100)
	end
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- ASSETS
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:AddAsset(category, asset)
	-- CRITICAL FIX: Validate inputs to prevent crashes
	if type(category) ~= "string" or category == "" then
		warn("[LifeState:AddAsset] Invalid category:", category)
		return self
	end
	if type(asset) ~= "table" then
		warn("[LifeState:AddAsset] Invalid asset (expected table):", type(asset))
		return self
	end
	
	-- CRITICAL FIX: Ensure asset has required fields
	asset.id = asset.id or (category .. "_" .. tostring(tick()))
	asset.name = asset.name or "Unknown Asset"
	asset.value = asset.value or asset.price or 0
	
	print("[LifeState:AddAsset] Adding to category:", category)
	print("  Asset id:", asset.id, "name:", asset.name)
	
	self.Assets[category] = self.Assets[category] or {}
	table.insert(self.Assets[category], asset)
	
	print("  Total in", category .. ":", #self.Assets[category])
	return self
end

function LifeState:RemoveAsset(category, assetId)
	local bucket = self.Assets[category]
	if not bucket then return nil end
	
	for i, asset in ipairs(bucket) do
		if asset.id == assetId then
			return table.remove(bucket, i)
		end
	end
	return nil
end

function LifeState:GetNetWorth()
	local total = self.Money
	
	for _, category in pairs(self.Assets) do
		for _, asset in pairs(category) do
			if type(asset) == "table" then
				total = total + (asset.value or asset.price or 0)
			elseif type(asset) == "number" then
				total = total + asset
			end
		end
	end
	
	return math.max(0, total)
end

-- ════════════════════════════════════════════════════════════════════════════
-- CAREER (for event handlers)
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:SetCareer(jobData)
	if type(jobData) ~= "table" then return self end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #59: Include emoji field in job data for proper display
	-- Also preserve title field if provided (some jobs use title vs name)
	-- ═══════════════════════════════════════════════════════════════════════════════
	self.CurrentJob = {
		id = jobData.id or "unknown",
		name = jobData.name or jobData.jobTitle or "Job",
		title = jobData.title or jobData.name or jobData.jobTitle or "Job",
		company = jobData.company or jobData.employer or "Company",
		salary = jobData.salary or 30000,
		category = jobData.category or "general",
		emoji = jobData.emoji or "💼", -- CRITICAL FIX: Include emoji for job display
		hiredAt = self.Age, -- Track when hired for career progression
	}
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #JOBHIST-1: Track job history for achievements!
	-- User complaint: "MY ACHIEVEMENTS ARENT WORKING PROPERLY CUZ IT SAYS NEVER HELD A JOB"
	-- The career history was only being written on QUIT/RETIRE, not on HIRE
	-- Now we track when jobs are obtained so achievements can see work history
	-- ═══════════════════════════════════════════════════════════════════════════════
	self.CareerInfo = self.CareerInfo or {}
	self.CareerInfo.careerHistory = self.CareerInfo.careerHistory or {}
	self.CareerInfo.startAge = self.Age
	self.CareerInfo.totalJobsHeld = (self.CareerInfo.totalJobsHeld or 0) + 1
	
	-- Add current job to history immediately (with startAge, endAge will be nil until quit)
	table.insert(self.CareerInfo.careerHistory, {
		job = self.CurrentJob.name,
		jobId = self.CurrentJob.id,
		company = self.CurrentJob.company,
		salary = self.CurrentJob.salary,
		category = self.CurrentJob.category,
		startAge = self.Age,
		endAge = nil, -- Will be set when quit/fired/retired
		endReason = nil,
	})
	
	self.CareerInfo.performance = 60
	self.CareerInfo.promotionProgress = 0
	self.CareerInfo.yearsAtJob = 0
	self.Career.track = jobData.category
	
	self.Flags.employed = true
	self.Flags.has_job = true
	-- CRITICAL FIX #JOBHIST-2: Set permanent flag that persists even after quitting
	-- This flag is NEVER cleared so achievements know player has worked at some point
	self.Flags.ever_worked = true
	self.Flags.ever_had_job = true
	
	-- CRITICAL FIX #60/#553: Grant experience flags based on job category
	-- This ensures players build up relevant experience for career progression
	if jobData.category == "entry" then
		self.Flags.entry_level_experience = true
	elseif jobData.category == "tech" then
		self.Flags.tech_experience = true
	elseif jobData.category == "medical" then
		self.Flags.medical_experience = true
	elseif jobData.category == "office" then
		self.Flags.office_experience = true
	elseif jobData.category == "finance" then
		self.Flags.finance_experience = true
	elseif jobData.category == "creative" then
		self.Flags.creative_experience = true
	-- CRITICAL FIX #554: Add entertainment/music career flags
	elseif jobData.category == "entertainment" then
		self.Flags.entertainment_experience = true
		self.Flags.fame_career = true
		-- CRITICAL FIX #555: Set specific flags for rapper jobs
		local jobId = (jobData.id or ""):lower()
		if jobId:find("rapper") then
			self.Flags.rapper = true
			self.Flags.pursuing_rap = true
			self.Flags.hip_hop_experience = true
		elseif jobId:find("streamer") or jobId:find("creator") then
			self.Flags.streamer = true
			self.Flags.content_creator = true
			self.Flags.pursuing_streaming = true
		elseif jobId:find("musician") or jobId:find("singer") or jobId:find("artist") then
			self.Flags.musician = true
			self.Flags.music_experience = true
		elseif jobId:find("actor") then
			self.Flags.actor = true
			self.Flags.acting_experience = true
		end
	-- CRITICAL FIX #556: Add esports career flags
	elseif jobData.category == "esports" then
		self.Flags.esports_experience = true
		self.Flags.gamer = true
		self.Flags.streamer = true
	end
	
	-- CRITICAL FIX #557: Also check job ID for rapper/streamer keywords regardless of category
	local jobId = (jobData.id or ""):lower()
	if jobId:find("rapper") or jobId:find("hip.?hop") then
		self.Flags.rapper = true
		self.Flags.pursuing_rap = true
	end
	if jobId:find("streamer") or jobId:find("content") then
		self.Flags.streamer = true
		self.Flags.content_creator = true
	end
	
	return self
end

-- NOTE: ClearCareer is defined later with full career history tracking (line 3266+)

-- ════════════════════════════════════════════════════════════════════════════
-- EDUCATION (for event handlers)
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:EnrollEducation(eduData)
	if type(eduData) ~= "table" then return self end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Prevent re-enrollment while already enrolled
	-- User bug: "education enrollment allowing re-enrollment while already enrolled"
	-- ═══════════════════════════════════════════════════════════════════════════════
	if self.EducationData and self.EducationData.Status == "enrolled" then
		-- Already enrolled - check if it's the same level (duplicate enrollment)
		local currentLevel = self.EducationData.Level or ""
		local newLevel = eduData.type or eduData.level or "bachelor"
		
		if currentLevel == newLevel then
			-- Trying to enroll in same program - reject
			return self, "Already enrolled in this program"
		end
		
		-- Enrolling in different program - drop out of current first
		if not eduData.forceEnroll then
			-- Set dropped out flags for current program
			self.Flags["dropped_out_" .. currentLevel] = true
		end
	end
	
	-- CRITICAL FIX #558: Preserve existing debt when enrolling
	local existingDebt = (self.EducationData and self.EducationData.Debt) or 0
	
	self.EducationData = {
		Status = "enrolled",
		Level = eduData.type or eduData.level or "bachelor",
		Progress = 0,
		Duration = eduData.duration or 4,
		Institution = eduData.name or eduData.institution or "University",
		GPA = nil,
		Debt = existingDebt + (eduData.cost or 0),
		CreditsEarned = 0,
		CreditsRequired = 120,
		Year = 1,
		TotalYears = eduData.duration or 4,
		-- CONSISTENCY FIX: Use EnrollmentAge (capital E, capital A) 
		-- to match LifeBackend stuck education detection
		EnrollmentAge = self.Age,
		ExpectedGraduationAge = (self.Age or 18) + (eduData.duration or 4),
	}
	
	-- CRITICAL FIX #560: Set ALL relevant college flags
	self.Flags.in_college = true
	self.Flags.college_student = true
	self.Flags.enrolled_college = true
	self.Flags.college_bound = true
	self.Flags.in_school = true
	
	-- CRITICAL FIX #561: Set education level in main Education field
	self.Education = eduData.type or eduData.level or "bachelor"
	
	return self
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Check if player is currently enrolled in education
-- ═══════════════════════════════════════════════════════════════════════════════
function LifeState:IsEnrolledInEducation()
	return self.EducationData and self.EducationData.Status == "enrolled"
end

function LifeState:GetCurrentEducationLevel()
	if self.EducationData and self.EducationData.Status == "enrolled" then
		return self.EducationData.Level
	end
	return nil
end

-- ════════════════════════════════════════════════════════════════════════════
-- FEED (for event handlers - stores pending feed text)
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:AddFeed(text)
	if text and text ~= "" then
		-- CRITICAL FIX: Replace template variables like {{AGE}} in feed text!
		-- User bug: "it says {{AGE}}! and not correctly working"
		local processedText = text
		
		-- Basic replacements
		processedText = processedText:gsub("{{AGE}}", tostring(self.Age or 0))
		processedText = processedText:gsub("{{NAME}}", tostring(self.Name or "You"))
		processedText = processedText:gsub("{{MONEY}}", tostring(self.Money or 0))
		processedText = processedText:gsub("{{GENDER}}", tostring(self.Gender or "person"))
		
		-- Parent names from relationships
		local motherName = "Mom"
		local fatherName = "Dad"
		local partnerName = "your partner"
		local friendName = "your friend"
		local siblingName = "your sibling"
		local childName = "your child"
		if self.Relationships then
			for id, rel in pairs(self.Relationships) do
				if type(rel) == "table" then
					-- CRITICAL FIX: rel.relationship might be a NUMBER (percentage), not string!
					-- Only use string values for type checking
					local relTypeRaw = rel.type
					if type(relTypeRaw) ~= "string" then relTypeRaw = "" end
					local relType = relTypeRaw:lower()
					
					local relRoleRaw = rel.role
					if type(relRoleRaw) ~= "string" then relRoleRaw = "" end
					local relRole = relRoleRaw:lower()
					if relType == "mother" or relRole == "mother" then
						motherName = rel.name or rel.Name or "Mom"
					elseif relType == "father" or relRole == "father" then
						fatherName = rel.name or rel.Name or "Dad"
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
			if self.Relationships.partner and type(self.Relationships.partner) == "table" then
				partnerName = self.Relationships.partner.name or self.Relationships.partner.Name or partnerName
			end
		end
		processedText = processedText:gsub("{{MOTHER_NAME}}", motherName)
		processedText = processedText:gsub("{{FATHER_NAME}}", fatherName)
		processedText = processedText:gsub("{{PARTNER_NAME}}", partnerName)
		-- CRITICAL FIX: Add FRIEND_NAME and other relationship templates!
		processedText = processedText:gsub("{{FRIEND_NAME}}", friendName)
		processedText = processedText:gsub("{{SIBLING_NAME}}", siblingName)
		processedText = processedText:gsub("{{CHILD_NAME}}", childName)
		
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

function LifeState:ClearFlag(flagName)
	self.Flags[flagName] = nil
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #261-270: JAIL RELEASE - CLEAR ALL FLAGS
-- When released from jail, need to clear ALL prison-related flags
-- CRITICAL FIX: Expanded to clear ALL prison-related state and flags
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:ReleaseFromJail()
	self.InJail = false
	self.JailYearsLeft = 0
	
	-- CRITICAL FIX: Clear ALL prison-related flags comprehensively
	local jailFlags = {
		-- Core prison status
		"in_prison", "incarcerated", "serving_time", "jail_time",
		"on_death_row", "life_sentence", "awaiting_trial", "in_jail",
		"imprisoned", "locked_up", "behind_bars", "doing_time",
		-- Prison conditions
		"in_solitary", "solitary_confinement", "max_security", "min_security",
		"prison_hospital", "prison_infirmary",
		-- Prison social
		"prison_gang", "prison_politics", "prison_informant", "prison_snitch",
		"prison_bitch", "prison_respect", "prison_feared",
		-- Escape related
		"escaped_prisoner", "attempted_escape", "escape_planned", "tunnel_progress",
		-- Current sentence tracking
		"current_sentence", "sentence_years", "years_served",
		-- Prison activities
		"prison_job", "prison_education", "prison_workout",
		"prison_library", "prison_yard_access",
		-- Parole related (not permanent flags)
		"parole_pending", "parole_hearing_scheduled",
	}
	
	self.Flags = self.Flags or {}
	for _, flag in ipairs(jailFlags) do
		self.Flags[flag] = nil
	end
	
	-- CRITICAL FIX: Clear prison-specific state data
	self.PrisonState = nil
	self.PrisonData = nil
	
	-- Restore education if it was suspended
	if self.EducationData and self.EducationData.StatusBeforeJail then
		self.EducationData.Status = self.EducationData.StatusBeforeJail
		self.EducationData.StatusBeforeJail = nil
	end
	
	-- CRITICAL FIX: Restore job if it was suspended (not fired)
	if self.CareerInfo and self.CareerInfo.jobBeforeJail and not self.Flags.fired_due_to_arrest then
		self.CurrentJob = self.CareerInfo.jobBeforeJail
		self.CareerInfo.jobBeforeJail = nil
		self.Flags.employed = true
		self.Flags.has_job = true
	end
	
	-- Set released flag (permanent criminal record flags)
	self.Flags.released_from_prison = true
	self.Flags.ex_convict = true
	self.Flags.criminal_record = true
	self.Flags.has_served_time = true
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Clear homeless state when player gets stable housing/job
-- User bug: "homeless flags get stuck even after getting a job and home"
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:ClearHomelessState()
	self.Flags = self.Flags or {}
	
	local homelessFlags = {
		"homeless", "is_homeless", "became_homeless",
		"living_on_street", "street_homeless", "sleeping_rough",
		"couch_surfing", "living_in_car", "car_homeless",
		"shelter_resident", "in_shelter", "homeless_shelter",
		"panhandling", "begging", "dumpster_diving",
		"no_address", "no_home", "evicted",
		"facing_eviction", "eviction_notice",
	}
	
	for _, flag in ipairs(homelessFlags) do
		self.Flags[flag] = nil
	end
	
	-- Clear financial distress tracking
	if self.FinancialState then
		self.FinancialState.yearsBroke = 0
		self.FinancialState.yearsStruggling = 0
	end
	
	-- Set recovery flags
	self.Flags.was_homeless = true  -- Track for achievements
	self.Flags.housing_stable = true
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #271-280: RELATIONSHIP DUPLICATE PREVENTION
-- Prevents creating duplicate relationships
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:HasRelationship(roleOrName)
	if not self.Relationships then return false end
	
	-- Check by role
	if self.Relationships[roleOrName:lower()] then
		return true
	end
	
	-- Check partner specifically
	if roleOrName:lower() == "partner" and self.Relationships.partner then
		return true
	end
	
	-- Check by name
	for _, rel in pairs(self.Relationships) do
		if type(rel) == "table" and rel.name == roleOrName then
			return true
		end
	end
	
	return false
end

-- NOTE: GetPartner and HasPartner are defined later with full partner lookup (line 3116+)

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #281-290: EDUCATION DEBT TRACKING
-- Proper debt accumulation and tracking
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:AddEducationDebt(amount)
	self.EducationData = self.EducationData or {}
	self.EducationData.Debt = (self.EducationData.Debt or 0) + amount
	self.Flags.has_student_loans = true
	self.Flags.in_debt = true
	return self
end

function LifeState:PayEducationDebt(amount)
	if not self.EducationData or not self.EducationData.Debt then
		return false, "No debt to pay"
	end
	
	-- CRITICAL FIX: Ensure values are numbers for math.min
	local debtBefore = tonumber(self.EducationData.Debt) or 0
	local amountNum = tonumber(amount) or 0
	local payment = math.min(amountNum, debtBefore)
	
	self.EducationData.Debt = debtBefore - payment
	self.Money = math.max(0, (self.Money or 0) - payment)
	
	-- Clear debt flags if paid off
	if self.EducationData.Debt <= 0 then
		self.EducationData.Debt = 0
		self.Flags.has_student_loans = nil
		self.Flags.student_debt_paid = true
		
		-- Check if all debt is cleared
		local totalDebt = self.EducationData.Debt
		if totalDebt <= 0 then
			self.Flags.in_debt = nil
			self.Flags.debt_free = true
		end
	end
	
	return true, payment
end

function LifeState:GetTotalDebt()
	local total = 0
	if self.EducationData and self.EducationData.Debt then
		total = total + self.EducationData.Debt
	end
	-- Could add other debt types here (mortgage, car loan, etc.)
	return total
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #291-300: CAREER SALARY UPDATES
-- Ensures salary updates correctly after promotions
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:ApplyPromotion(newTitle, salaryIncrease)
	if not self.CurrentJob then
		return false, "No current job"
	end
	
	-- Update job title if provided
	if newTitle then
		self.CurrentJob.name = newTitle
	end
	
	-- Apply salary increase
	local currentSalary = self.CurrentJob.salary or 30000
	if type(salaryIncrease) == "number" then
		if salaryIncrease > 1 then
			-- Flat increase
			self.CurrentJob.salary = currentSalary + salaryIncrease
		else
			-- Percentage increase (e.g., 0.15 = 15%)
			self.CurrentJob.salary = math.floor(currentSalary * (1 + salaryIncrease))
		end
	else
		-- Default 15% raise
		self.CurrentJob.salary = math.floor(currentSalary * 1.15)
	end
	
	-- Track promotion
	self.CareerInfo = self.CareerInfo or {}
	self.CareerInfo.promotions = (self.CareerInfo.promotions or 0) + 1
	self.CareerInfo.promotionProgress = 0 -- Reset progress
	-- CRITICAL FIX: Ensure values are numbers for math.min
	local currentPerformance = tonumber(self.CareerInfo.performance) or 50
	self.CareerInfo.performance = math.min(100, currentPerformance + 10)
	
	-- Set flags
	self.Flags.promoted = true
	self.Flags.recently_promoted = true
	
	return true, self.CurrentJob.salary
end

function LifeState:ApplyRaise(raisePercent)
	if not self.CurrentJob then
		return false, "No current job"
	end
	
	raisePercent = raisePercent or 0.05 -- Default 5%
	local currentSalary = self.CurrentJob.salary or 30000
	self.CurrentJob.salary = math.floor(currentSalary * (1 + raisePercent))
	
	-- Track raise
	self.CareerInfo = self.CareerInfo or {}
	self.CareerInfo.raises = (self.CareerInfo.raises or 0) + 1
	
	return true, self.CurrentJob.salary
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: RecordEvent function for event tracking
-- Called by EventEngine to track which events have occurred
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:RecordEvent(eventId, data)
	if not eventId then return self end
	
	self.EventHistory = self.EventHistory or {}
	self.EventHistory.completed = self.EventHistory.completed or {}
	self.EventHistory.occurrences = self.EventHistory.occurrences or {}
	
	self.EventHistory.completed[eventId] = true
	self.EventHistory.occurrences[eventId] = (self.EventHistory.occurrences[eventId] or 0) + 1
	
	if data then
		self.EventHistory.lastChoice = self.EventHistory.lastChoice or {}
		self.EventHistory.lastChoice[eventId] = data.choice
	end
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- EDUCATION DISPLAY NAME FORMATTER
-- Converts internal IDs (high_school) to display names (High School Diploma)
-- ════════════════════════════════════════════════════════════════════════════

local EducationDisplayNames = {
	none = "No Formal Education",
	elementary = "Elementary School",
	middle_school = "Middle School",
	high_school = "High School Diploma",
	highschool = "High School Diploma",
	community = "Associate's Degree",
	associate = "Associate's Degree",
	bachelor = "Bachelor's Degree",
	bachelors = "Bachelor's Degree",
	master = "Master's Degree",
	masters = "Master's Degree",
	law = "Law Degree (J.D.)",
	medical = "Medical Degree (M.D.)",
	doctorate = "Doctorate (Ph.D.)",
	phd = "Doctorate (Ph.D.)",
}

function LifeState:FormatEducation(educationLevel)
	local level = educationLevel or self.Education or "none"
	if not level or level == "" then
		return "No Formal Education"
	end
	return EducationDisplayNames[level:lower()] or level:gsub("_", " "):gsub("(%a)([%w_']*)", function(first, rest) return first:upper()..rest:lower() end)
end

-- ════════════════════════════════════════════════════════════════════════════
-- SERIALIZATION
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:Serialize()
	-- CRITICAL FIX: Removed verbose logging to reduce server spam
	-- Logging on every serialize was causing performance issues
	-- Only log warnings if Assets is nil (which indicates a bug)
	if not self.Assets then
		warn("[LifeState:Serialize] WARNING: self.Assets is nil!")
	end
	
	return {
		-- Identity
		Name = self.Name,
		Gender = self.Gender,
		
		-- Age & Time
		Age = self.Age,
		Year = self.Year,
		
		-- Stats
		Stats = {
			Happiness = self.Stats.Happiness,
			Health = self.Stats.Health,
			Smarts = self.Stats.Smarts,
			Looks = self.Stats.Looks,
		},
		Happiness = self.Stats.Happiness,
		Health = self.Stats.Health,
		Smarts = self.Stats.Smarts,
		Looks = self.Stats.Looks,
		
		-- Money
		Money = self.Money,
		
		-- Education
		Education = self.Education,
		EducationDisplay = self:FormatEducation(), -- CRITICAL FIX: Human-readable education level
		EducationData = self.EducationData,
		
		-- Career
		CurrentJob = self.CurrentJob,
		CareerInfo = self.CareerInfo,
		Career = self.Career,
		
		-- Prison
		InJail = self.InJail,
		JailYearsLeft = self.JailYearsLeft,
		
		-- Relationships
		Relationships = self.Relationships,
		
		-- Assets (deep copy to ensure proper serialization)
		Assets = self.Assets,
		
		-- Flags
		Flags = self.Flags,
		
		-- Career hints
		CareerHints = self.CareerHints,
		
		-- Story
		StoryArcs = self.StoryArcs,
		Paths = self.Paths,
		ActivePath = self.ActivePath,
		
		-- Fame
		Fame = self.Fame,
		
		-- CRITICAL FIX: Pet data for pet lifecycle (needed for pet age display)
		PetData = self.PetData,
		
		-- CRITICAL FIX: Child count for family display
		ChildCount = self.ChildCount,
		
		-- ════════════════════════════════════════════════════════════════════════════
		-- PREMIUM FEATURES - Full serialization
		-- ════════════════════════════════════════════════════════════════════════════
		
		-- PREMIUM FEATURE: Mob State for organized crime
		MobState = self.MobState,
		
		-- PREMIUM FEATURE: Royalty State
		RoyalState = self.RoyalState,
		
		-- PREMIUM FEATURE: Celebrity/Fame State
		FameState = self.FameState,
		
		-- PREMIUM FEATURE: God Mode State
		GodModeState = self.GodModeState,
		
		-- Gamepass ownership for client UI
		GamepassOwnership = self.GamepassOwnership,
		
		-- Event History (needed for client to show recent events)
		EventHistory = {
			feed = self.EventHistory.feed or {},
		},
		
		-- Death
		CauseOfDeath = self.CauseOfDeath,
	}
end

-- ════════════════════════════════════════════════════════════════════════════
-- PREMIUM FEATURE HELPERS
-- ════════════════════════════════════════════════════════════════════════════

-- CRITICAL FIX #16: Initialize royalty for new character
function LifeState:InitializeRoyalty(countryData, title)
	self.RoyalState.isRoyal = true
	self.RoyalState.country = countryData.id
	self.RoyalState.countryName = countryData.name
	self.RoyalState.countryEmoji = countryData.emoji
	self.RoyalState.palace = countryData.palace
	self.RoyalState.title = title
	self.RoyalState.lineOfSuccession = math.random(1, 5)
	self.RoyalState.popularity = 75 + math.random(-10, 10)
	
	-- Calculate starting wealth
	local wealthRange = countryData.startingWealth or { min = 10000000, max = 100000000 }
	self.RoyalState.wealth = math.random(wealthRange.min, wealthRange.max)
	self.Money = self.RoyalState.wealth
	
	-- Set flags
	self.Flags.is_royalty = true
	self.Flags.royal_birth = true
	self.Flags.royal_country = countryData.id
	self.Flags.wealthy_family = true
	self.Flags.upper_class = true
	self.Flags.famous_family = true
	
	return self
end

-- CRITICAL FIX #17: Initialize mafia membership
function LifeState:InitializeMafia(familyData)
	self.MobState.inMob = true
	self.MobState.familyId = familyData.id
	self.MobState.familyName = familyData.name
	self.MobState.familyEmoji = familyData.emoji
	if familyData.color then
		self.MobState.familyColor = { familyData.color.R, familyData.color.G, familyData.color.B }
	end
	self.MobState.rankIndex = 1
	self.MobState.rankLevel = 1
	self.MobState.rankName = familyData.ranks[1].name
	self.MobState.rankEmoji = familyData.ranks[1].emoji
	self.MobState.respect = 0
	self.MobState.loyalty = 100
	self.MobState.heat = 0
	self.MobState.yearsInMob = 0
	self.MobState.operationsCompleted = 0
	self.MobState.earnings = 0
	self.MobState.kills = 0
	
	-- Set flags
	self.Flags.in_mob = true
	self.Flags.mafia_member = true
	self.Flags.criminal_lifestyle = true
	
	return self
end

-- CRITICAL FIX #18: Initialize fame career
function LifeState:InitializeFameCareer(careerPath, careerData, firstStage)
	self.FameState.careerPath = careerPath
	self.FameState.careerName = careerData.name
	self.FameState.currentStage = 1
	self.FameState.stageName = firstStage.name
	self.FameState.yearsInCareer = 0
	self.FameState.lastPromotionYear = 0
	self.FameState.followers = firstStage.followers or 0
	
	-- Set job
	self.CurrentJob = {
		id = careerPath .. "_" .. firstStage.id,
		name = firstStage.name,
		title = firstStage.name, -- CRITICAL FIX: Set .title for event eligibility checks
		company = careerData.name .. " Industry",
		salary = math.random(firstStage.salary.min, firstStage.salary.max),
		category = "entertainment",
		isFameCareer = true,
	}
	
	-- Set flags
	self.Flags.fame_career = true
	self.Flags.entertainment_industry = true
	self.Flags["career_" .. careerPath] = true
	self.Flags.employed = true
	self.Flags.has_job = true
	
	return self
end

-- CRITICAL FIX #19: Enable god mode
function LifeState:EnableGodMode()
	self.GodModeState.enabled = true
	self.Flags.god_mode_active = true
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #331-340: ROYALTY POPULARITY UPDATE FUNCTIONS
-- Ensures royalty popularity is properly tracked and updated
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:ModifyRoyalPopularity(delta)
	if not self.RoyalState or not self.RoyalState.isRoyal then
		return self
	end
	
	local currentPop = self.RoyalState.popularity or 50
	self.RoyalState.popularity = math.clamp(currentPop + delta, 0, 100)
	
	-- Update flags based on popularity
	self.Flags = self.Flags or {}
	if self.RoyalState.popularity >= 80 then
		self.Flags.beloved_royal = true
		self.Flags.unpopular_royal = nil
	elseif self.RoyalState.popularity <= 20 then
		self.Flags.unpopular_royal = true
		self.Flags.beloved_royal = nil
	else
		self.Flags.beloved_royal = nil
		self.Flags.unpopular_royal = nil
	end
	
	return self
end

function LifeState:AddRoyalScandal()
	if not self.RoyalState or not self.RoyalState.isRoyal then
		return self
	end
	
	self.RoyalState.scandals = (self.RoyalState.scandals or 0) + 1
	
	-- Scandals hurt popularity
	local popLoss = math.random(5, 15)
	self:ModifyRoyalPopularity(-popLoss)
	
	self.Flags = self.Flags or {}
	self.Flags.royal_scandal = true
	
	if self.RoyalState.scandals >= 5 then
		self.Flags.scandal_plagued = true
	end
	
	return self
end

function LifeState:CompleteRoyalDuty(dutyId)
	if not self.RoyalState or not self.RoyalState.isRoyal then
		return self
	end
	
	self.RoyalState.dutiesCompleted = (self.RoyalState.dutiesCompleted or 0) + 1
	self.RoyalState.dutyStreak = (self.RoyalState.dutyStreak or 0) + 1
	
	-- Duties increase popularity
	local popGain = math.random(2, 8)
	self:ModifyRoyalPopularity(popGain)
	
	-- Track consecutive duty completions
	if self.RoyalState.dutyStreak >= 5 then
		self.Flags = self.Flags or {}
		self.Flags.dutiful_royal = true
	end
	
	return self
end

function LifeState:FailRoyalDuty()
	if not self.RoyalState or not self.RoyalState.isRoyal then
		return self
	end
	
	-- Reset streak
	self.RoyalState.dutyStreak = 0
	
	-- Failing duties hurts popularity
	self:ModifyRoyalPopularity(math.random(-3, -8))
	
	self.Flags = self.Flags or {}
	self.Flags.neglecting_duties = true
	
	return self
end

function LifeState:BecomeMonarch()
	if not self.RoyalState or not self.RoyalState.isRoyal then
		return false, "Not royalty"
	end
	
	self.RoyalState.isMonarch = true
	self.RoyalState.lineOfSuccession = 0
	self.RoyalState.reignYears = 0
	self.RoyalState.coronationYear = self.Year
	self.RoyalState.coronationAge = self.Age
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Use country-specific monarch titles instead of generic King/Queen
	-- User complaint: "have stuff actually personalized like what the card text says"
	-- ═══════════════════════════════════════════════════════════════════════════════
	local gender = (self.Gender or "Male"):lower()
	local countryId = self.RoyalState.country or "uk"
	
	-- Country-specific monarch titles
	local monarchTitles = {
		uk = { male = "King", female = "Queen" },
		japan = { male = "Emperor", female = "Empress" },
		monaco = { male = "Sovereign Prince", female = "Sovereign Princess" },
		saudi = { male = "King", female = "Queen" },
		spain = { male = "Rey", female = "Reina" },
		sweden = { male = "Kung", female = "Drottning" },
		norway = { male = "Kong", female = "Dronning" },
		denmark = { male = "Konge", female = "Dronning" },
		netherlands = { male = "Koning", female = "Koningin" },
		belgium = { male = "Roi", female = "Reine" },
		thailand = { male = "King", female = "Queen" },
		morocco = { male = "King", female = "Queen" },
		jordan = { male = "King", female = "Queen" },
		bahrain = { male = "King", female = "Queen" },
		qatar = { male = "Emir", female = "Emira" },
		uae = { male = "Sheikh", female = "Sheikha" },
		kuwait = { male = "Emir", female = "Emira" },
		brunei = { male = "Sultan", female = "Sultana" },
		liechtenstein = { male = "Prince", female = "Princess" },
		luxembourg = { male = "Grand Duke", female = "Grand Duchess" },
	}
	
	-- Get the appropriate title
	local countryTitles = monarchTitles[countryId] or monarchTitles.uk
	local newTitle = (gender == "male" or gender == "Male") and countryTitles.male or countryTitles.female
	
	-- Store both the generic and display titles
	self.RoyalState.title = newTitle
	self.RoyalState.monarchTitle = newTitle
	self.RoyalState.isKingOrQueen = (newTitle == "King" or newTitle == "Queen" or 
		newTitle == "Rey" or newTitle == "Reina" or 
		newTitle == "Kung" or newTitle == "Drottning")
	self.RoyalState.isEmperor = (newTitle == "Emperor" or newTitle == "Empress")
	self.RoyalState.isPrince = (newTitle:find("Prince") or newTitle:find("Sheikh") or newTitle:find("Emir"))
	
	self.Flags = self.Flags or {}
	self.Flags.is_monarch = true
	self.Flags.became_monarch = true
	self.Flags.ascended_throne = true
	self.Flags.crowned = true
	
	-- Set specific monarch type flags
	if self.RoyalState.isEmperor then
		self.Flags.is_emperor = true
	elseif self.RoyalState.isKingOrQueen then
		self.Flags.is_king = (gender == "male")
		self.Flags.is_queen = (gender == "female")
	end
	
	-- Boost fame and popularity
	local currentFame = tonumber(self.Fame) or 0
	self.Fame = math.min(100, currentFame + 30)
	self:ModifyRoyalPopularity(20)
	
	-- Generate personalized message
	local countryName = self.RoyalState.countryName or "the kingdom"
	local message = string.format("Long live %s %s of %s!", newTitle, self.Name or "Your Majesty", countryName)
	
	return true, message
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Get personalized royal title with name
-- ═══════════════════════════════════════════════════════════════════════════════
function LifeState:GetRoyalTitle()
	if not self.RoyalState or not self.RoyalState.isRoyal then
		return nil
	end
	
	local title = self.RoyalState.title or "Royal"
	local name = self.Name or ""
	
	return string.format("%s %s", title, name)
end

function LifeState:GetRoyalTitleWithCountry()
	if not self.RoyalState or not self.RoyalState.isRoyal then
		return nil
	end
	
	local title = self.RoyalState.title or "Royal"
	local name = self.Name or ""
	local country = self.RoyalState.countryName or ""
	
	if self.RoyalState.isMonarch then
		return string.format("%s %s of %s", title, name, country)
	else
		return string.format("%s %s of %s", title, name, country)
	end
end

function LifeState:Abdicate()
	if not self.RoyalState or not self.RoyalState.isMonarch then
		return false, "Not a monarch"
	end
	
	self.RoyalState.isMonarch = false
	self.RoyalState.title = (self.Gender == "Male") and "Former King" or "Former Queen"
	
	self.Flags = self.Flags or {}
	self.Flags.abdicated = true
	self.Flags.is_monarch = nil
	
	return true, "You have abdicated the throne."
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #341-350: DISEASE FLAG MANAGEMENT
-- Ensures disease flags persist properly and are tracked consistently
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:AddDisease(diseaseId, diseaseData)
	self.Flags = self.Flags or {}
	
	-- Set the disease flag
	self.Flags[diseaseId] = true
	
	-- Track in a dedicated diseases list
	self.Diseases = self.Diseases or {}
	self.Diseases[diseaseId] = diseaseData or {
		id = diseaseId,
		diagnosedAge = self.Age,
		severity = "moderate",
	}
	
	-- Set general illness flag
	self.Flags.has_illness = true
	
	-- Certain diseases set additional flags
	local chronicDiseases = {
		"diabetes", "heart_disease", "cancer", "hiv_positive", 
		"chronic_illness", "depression", "anxiety", "bipolar"
	}
	for _, chronic in ipairs(chronicDiseases) do
		if diseaseId == chronic then
			self.Flags.chronic_illness = true
			break
		end
	end
	
	local terminalDiseases = {
		"terminal_cancer", "terminal_illness", "aids"
	}
	for _, terminal in ipairs(terminalDiseases) do
		if diseaseId == terminal then
			self.Flags.terminal_illness = true
			break
		end
	end
	
	return self
end

function LifeState:RemoveDisease(diseaseId)
	self.Flags = self.Flags or {}
	self.Flags[diseaseId] = nil
	
	if self.Diseases then
		self.Diseases[diseaseId] = nil
	end
	
	-- Check if any diseases remain
	local hasAnyDisease = false
	if self.Diseases then
		for _ in pairs(self.Diseases) do
			hasAnyDisease = true
			break
		end
	end
	
	if not hasAnyDisease then
		self.Flags.has_illness = nil
		self.Flags.chronic_illness = nil
		self.Flags.terminal_illness = nil
	end
	
	return self
end

function LifeState:GetActiveDiseases()
	local diseases = {}
	local diseaseFlags = {
		"cold", "flu", "food_poisoning", "sick", "injured",
		"diabetes", "heart_disease", "cancer", "has_cancer",
		"hiv_positive", "has_std", "hepatitis", "herpes",
		"depression", "anxiety", "bipolar", "schizophrenia",
		"chronic_illness", "terminal_illness", "mental_illness",
	}
	
	for _, flag in ipairs(diseaseFlags) do
		if self.Flags and self.Flags[flag] then
			table.insert(diseases, flag)
		end
	end
	
	return diseases
end

-- ════════════════════════════════════════════════════════════════════════════
-- REMOVED: Addiction system removed for TOS compliance
-- These stub functions maintain API compatibility
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:AddAddiction(addictionType)
	-- Removed for TOS compliance - stub only
	return self
end

function LifeState:RemoveAddiction(addictionType)
	-- Removed for TOS compliance - stub only
	return self
end

function LifeState:GetActiveAddictions()
	-- Removed for TOS compliance - always returns empty
	return {}
end

function LifeState:TickAddictions()
	-- Removed for TOS compliance - stub only
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #361-370: EVENT SERIALIZATION FOR CLIENT DISPLAY
-- Ensures events are properly serialized for the client to display
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:SerializeEvent(eventDef, choices)
	if not eventDef then return nil end
	
	-- Determine event category for God Mode options
	local category = eventDef.category or eventDef._category or "general"
	
	-- Check if this is a special event type
	local isMafiaEvent = eventDef.isMafiaOnly or eventDef.isMafiaEvent
	local isRoyaltyEvent = eventDef.isRoyaltyOnly or eventDef.isRoyaltyEvent
	local isDiagnosisCard = eventDef.isDiagnosisCard
	
	local serialized = {
		-- Basic event info
		id = eventDef.id,
		title = eventDef.title or "Event",
		emoji = eventDef.emoji or "📋",
		text = eventDef.text or "",
		question = eventDef.question or "",
		
		-- Event metadata
		category = category,
		tags = eventDef.tags or {},
		isMilestone = eventDef.isMilestone,
		priority = eventDef.priority,
		
		-- Special event types
		isMafiaEvent = isMafiaEvent,
		isRoyaltyEvent = isRoyaltyEvent,
		isDiagnosisCard = isDiagnosisCard,
		diagnosisType = eventDef.diagnosisType,
		
		-- Choices (simplified for client)
		choices = {},
	}
	
	-- Serialize choices
	if eventDef.choices then
		for i, choice in ipairs(eventDef.choices) do
			local choiceData = {
				index = i,
				text = choice.text or ("Option " .. i),
				feedText = choice.feedText,
			}
			
			-- Include effect previews if visible
			if choice.effects then
				choiceData.effectPreview = {}
				for stat, delta in pairs(choice.effects) do
					if type(delta) == "number" then
						local sign = delta >= 0 and "+" or ""
						table.insert(choiceData.effectPreview, {
							stat = stat,
							delta = delta,
							display = sign .. tostring(delta),
						})
					end
				end
			end
			
			table.insert(serialized.choices, choiceData)
		end
	end
	
	return serialized
end

function LifeState:GetEventWithGodModeOptions(eventDef, hasGodMode)
	local serialized = self:SerializeEvent(eventDef)
	if not serialized then return nil end
	
	-- Add God Mode options (greyed out if no God Mode)
	serialized.godModeOptions = {}
	
	local category = serialized.category
	
	-- Import standard God Mode options based on category
	local godModeOptionsByCategory = {
		health = {
			{ id = "god_mode_cure", text = "⚡ Cure Instantly (God Mode)", action = "cure_disease" },
			{ id = "god_mode_max_health", text = "⚡ Max Health (God Mode)", action = "max_health" },
		},
		relationship = {
			{ id = "god_mode_charm", text = "⚡ Irresistible Charm (God Mode)", action = "charm_success" },
			{ id = "god_mode_fix_rel", text = "⚡ Fix Relationship (God Mode)", action = "max_relationship" },
		},
		career = {
			{ id = "god_mode_promotion", text = "⚡ Force Promotion (God Mode)", action = "instant_promotion" },
			{ id = "god_mode_raise", text = "⚡ Huge Raise (God Mode)", action = "triple_salary" },
		},
		legal = {
			{ id = "god_mode_escape", text = "⚡ Escape Justice (God Mode)", action = "escape_jail" },
			{ id = "god_mode_clear", text = "⚡ Clear Record (God Mode)", action = "clear_record" },
		},
		financial = {
			{ id = "god_mode_money", text = "⚡ Create $1M (God Mode)", action = "create_money" },
			{ id = "god_mode_debt", text = "⚡ Clear Debt (God Mode)", action = "clear_debt" },
		},
		mafia = {
			{ id = "god_mode_respect", text = "⚡ +500 Respect (God Mode)", action = "add_respect" },
			{ id = "god_mode_heat", text = "⚡ Clear Heat (God Mode)", action = "clear_heat" },
			{ id = "god_mode_rank", text = "⚡ Rank Up (God Mode)", action = "rank_up" },
		},
		royalty = {
			{ id = "god_mode_popularity", text = "⚡ Max Popularity (God Mode)", action = "max_popularity" },
			{ id = "god_mode_scandal", text = "⚡ Cover Scandal (God Mode)", action = "clear_scandal" },
		},
		general = {
			{ id = "god_mode_perfect", text = "⚡ Perfect Outcome (God Mode)", action = "perfect_outcome" },
		},
	}
	
	-- Add category-specific options
	local options = godModeOptionsByCategory[category] or godModeOptionsByCategory.general
	for _, opt in ipairs(options) do
		table.insert(serialized.godModeOptions, {
			id = opt.id,
			text = opt.text,
			action = opt.action,
			isLocked = not hasGodMode,
			lockedReason = not hasGodMode and "Requires God Mode Gamepass" or nil,
		})
	end
	
	-- Always add general option
	if category ~= "general" then
		table.insert(serialized.godModeOptions, {
			id = "god_mode_perfect",
			text = "⚡ Perfect Outcome (God Mode)",
			action = "perfect_outcome",
			isLocked = not hasGodMode,
			lockedReason = not hasGodMode and "Requires God Mode Gamepass" or nil,
		})
	end
	
	return serialized
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #371-375: ENHANCED SERIALIZATION WITH FULL STATE
-- Adds helper functions for complete client state
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:GetHealthStatus()
	local health = (self.Stats and self.Stats.Health) or 50
	local status = "Unknown"
	
	if health >= 90 then status = "Excellent"
	elseif health >= 70 then status = "Good"
	elseif health >= 50 then status = "Fair"
	elseif health >= 30 then status = "Poor"
	elseif health >= 10 then status = "Critical"
	else status = "Near Death"
	end
	
	return {
		value = health,
		status = status,
		diseases = self:GetActiveDiseases(),
		addictions = self:GetActiveAddictions(),
		isHospitalized = self.Flags and self.Flags.hospitalized,
		isTerminal = self.Flags and self.Flags.terminal_illness,
	}
end

function LifeState:GetFinancialStatus()
	local money = self.Money or 0
	local status = "Unknown"
	local class = "lower"
	
	if money >= 1000000000 then
		status = "Billionaire"
		class = "ultra_rich"
	elseif money >= 10000000 then
		status = "Multi-Millionaire"
		class = "wealthy"
	elseif money >= 1000000 then
		status = "Millionaire"
		class = "upper"
	elseif money >= 100000 then
		status = "Well-Off"
		class = "upper_middle"
	elseif money >= 30000 then
		status = "Middle Class"
		class = "middle"
	elseif money >= 5000 then
		status = "Working Class"
		class = "working"
	elseif money >= 0 then
		status = "Struggling"
		class = "lower"
	else
		status = "In Debt"
		class = "poverty"
	end
	
	return {
		money = money,
		status = status,
		class = class,
		netWorth = self:GetNetWorth(),
		debt = self:GetTotalDebt(),
		hasJob = self.CurrentJob ~= nil,
	}
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #95: Set gamepass flags from ownership data
-- This ensures all gamepass-related flags are properly set in state
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:SetGamepassFlags(gamepassOwnership)
	if not gamepassOwnership then return self end
	
	self.GamepassOwnership = self.GamepassOwnership or {}
	self.Flags = self.Flags or {}
	
	-- Royalty gamepass
	if gamepassOwnership.Royalty or gamepassOwnership.royalty then
		self.GamepassOwnership.royalty = true
		self.GamepassOwnership.Royalty = true
		self.Flags.royalty_gamepass = true
	end
	
	-- Mafia gamepass
	if gamepassOwnership.Mafia or gamepassOwnership.mafia then
		self.GamepassOwnership.mafia = true
		self.GamepassOwnership.Mafia = true
		self.Flags.mafia_gamepass = true
	end
	
	-- Celebrity/Fame gamepass
	if gamepassOwnership.Celebrity or gamepassOwnership.celebrity then
		self.GamepassOwnership.celebrity = true
		self.GamepassOwnership.Celebrity = true
		self.Flags.celebrity_gamepass = true
	end
	
	-- God Mode gamepass
	if gamepassOwnership.GodMode or gamepassOwnership.godMode then
		self.GamepassOwnership.godMode = true
		self.GamepassOwnership.GodMode = true
		self.Flags.god_mode_gamepass = true
	end
	
	-- Bitizenship gamepass
	if gamepassOwnership.Bitizenship or gamepassOwnership.bitizenship then
		self.GamepassOwnership.bitizenship = true
		self.GamepassOwnership.Bitizenship = true
		self.Flags.bitizenship = true
	end
	
	-- Time Machine gamepass
	if gamepassOwnership.TimeMachine or gamepassOwnership.timeMachine then
		self.GamepassOwnership.timeMachine = true
		self.GamepassOwnership.TimeMachine = true
		self.Flags.time_machine_gamepass = true
	end
	
	-- Boss Mode gamepass
	if gamepassOwnership.BossMode or gamepassOwnership.bossMode then
		self.GamepassOwnership.bossMode = true
		self.GamepassOwnership.BossMode = true
		self.Flags.boss_mode_gamepass = true
	end
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #73/#74: Check if player should start as royalty
-- Called during character creation when player selects "Royal" family wealth
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:CheckAndInitializeRoyalty()
	-- Only initialize if player has royalty gamepass AND selected royalty
	if self.Flags.royalty_gamepass and (self.Flags.selected_royalty or self.Flags.royal_family) then
		-- Pick a random royal country
		local RoyalCountries = {
			{ id = "uk", name = "United Kingdom", emoji = "🇬🇧", palace = "Buckingham Palace", startingWealth = { min = 50000000, max = 500000000 } },
			{ id = "japan", name = "Japan", emoji = "🇯🇵", palace = "Imperial Palace", startingWealth = { min = 100000000, max = 800000000 } },
			{ id = "monaco", name = "Monaco", emoji = "🇲🇨", palace = "Prince's Palace", startingWealth = { min = 200000000, max = 1000000000 } },
			{ id = "saudi", name = "Saudi Arabia", emoji = "🇸🇦", palace = "Al-Yamamah Palace", startingWealth = { min = 500000000, max = 5000000000 } },
		}
		
		local country = RoyalCountries[math.random(#RoyalCountries)]
		-- CRITICAL FIX: Case-insensitive gender check
		local title = (self.Gender == "Male" or self.Gender == "male") and "Prince" or "Princess"
		
		return self:InitializeRoyalty(country, title)
	end
	
	return self
end

-- CRITICAL FIX #20: Apply god mode stat edit
function LifeState:ApplyGodModeEdit(statKey, newValue)
	if not self.GodModeState.enabled then
		return false, "God Mode not enabled"
	end
	
	local validStats = { Happiness = true, Health = true, Smarts = true, Looks = true }
	if not validStats[statKey] then
		return false, "Invalid stat"
	end
	
	newValue = math.clamp(newValue, 0, 100)
	
	if self.Stats[statKey] ~= nil then
		self.Stats[statKey] = newValue
	end
	if self[statKey] ~= nil then
		self[statKey] = newValue
	end
	
	self.GodModeState.editsThisLife = self.GodModeState.editsThisLife + 1
	self.GodModeState.lastEditAge = self.Age
	
	return true, string.format("%s set to %d", statKey, newValue)
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #399-400: DISEASE PROGRESSION OVER TIME
-- Diseases can worsen, improve, or remain stable based on treatment
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:TickDiseases()
	if not self.Diseases then return self end
	
	for diseaseId, data in pairs(self.Diseases) do
		local yearsWithDisease = (self.Age or 0) - (data.diagnosedAge or 0)
		
		-- Different disease progressions
		local progressionRules = {
			-- Curable with time (cold, flu, food poisoning)
			cold = { healChance = 0.90, healAfterYears = 0 },
			flu = { healChance = 0.85, healAfterYears = 0 },
			food_poisoning = { healChance = 0.95, healAfterYears = 0 },
			
			-- Chronic but manageable
			diabetes = { healthLoss = 1, worsenChance = 0.05 },
			heart_disease = { healthLoss = 2, worsenChance = 0.10, deathChance = 0.02 },
			depression = { happinessLoss = 3, worsenChance = 0.08, healChance = 0.05 },
			anxiety = { happinessLoss = 2, worsenChance = 0.05, healChance = 0.10 },
			
			-- Serious conditions
			cancer = { healthLoss = 5, worsenChance = 0.20, deathChance = 0.15 },
			has_cancer = { healthLoss = 5, worsenChance = 0.20, deathChance = 0.15 },
			hiv_positive = { healthLoss = 2, worsenChance = 0.08 },
			
			-- Terminal
			terminal_cancer = { healthLoss = 10, deathChance = 0.40 },
			terminal_illness = { healthLoss = 10, deathChance = 0.35 },
			aids = { healthLoss = 8, deathChance = 0.25 },
		}
		
		local rules = progressionRules[diseaseId]
		if rules then
			-- Apply health loss
			if rules.healthLoss then
				self:ModifyStat("Health", -rules.healthLoss)
			end
			
			-- Apply happiness loss (mental health)
			if rules.happinessLoss then
				self:ModifyStat("Happiness", -rules.happinessLoss)
			end
			
			-- Check for natural healing
			if rules.healChance and math.random() < rules.healChance then
				if yearsWithDisease >= (rules.healAfterYears or 0) then
					self:RemoveDisease(diseaseId)
					self.Flags["recovered_from_" .. diseaseId] = true
				end
			end
			
			-- Check for worsening
			if rules.worsenChance and math.random() < rules.worsenChance then
				data.severity = data.severity == "mild" and "moderate" or "severe"
				self.Flags["severe_" .. diseaseId] = true
			end
			
			-- Check for death (handled by death system)
			if rules.deathChance then
				-- If severity is severe, double death chance
				local deathChance = rules.deathChance
				if data.severity == "severe" then
					deathChance = deathChance * 2
				end
				
				if math.random() < deathChance then
					self.Flags.disease_death_risk = diseaseId
				end
			end
		end
	end
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #401-402: ADDICTION RECOVERY MECHANICS
-- Proper rehab and recovery system
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:AttemptAddictionRecovery(addictionType, method)
	if not self.Addictions or not self.Addictions[addictionType] then
		return false, "No such addiction"
	end
	
	local data = self.Addictions[addictionType]
	method = method or "willpower"
	
	-- Recovery chances by method
	local methodChances = {
		willpower = 0.05,      -- Very hard on your own
		aa_meetings = 0.15,   -- 12-step programs
		outpatient = 0.25,    -- Outpatient rehab
		inpatient = 0.45,     -- Inpatient rehab (expensive)
		luxury_rehab = 0.60,  -- Celebrity-style rehab
	}
	
	local baseChance = methodChances[method] or 0.10
	
	-- Modifiers
	local modifier = 0
	
	-- Severity makes it harder
	if data.severity == "severe" then
		modifier = modifier - 0.15
	elseif data.severity == "mild" then
		modifier = modifier + 0.10
	end
	
	-- Years addicted makes it harder
	if (data.yearsAddicted or 0) > 10 then
		modifier = modifier - 0.10
	elseif (data.yearsAddicted or 0) < 2 then
		modifier = modifier + 0.10
	end
	
	-- Happiness helps
	if (self.Stats.Happiness or 50) > 70 then
		modifier = modifier + 0.05
	end
	
	-- Support system helps
	if self.Flags.strong_support_system or self.Flags.loving_family then
		modifier = modifier + 0.10
	end
	
	local finalChance = math.clamp(baseChance + modifier, 0.02, 0.90)
	
	if math.random() < finalChance then
		-- Success!
		self:RemoveAddiction(addictionType)
		self.Flags["beat_" .. addictionType] = true
		self.Flags.sober = true
		
		-- Track sobriety start
		self.SobrietyData = self.SobrietyData or {}
		self.SobrietyData.startAge = self.Age
		self.SobrietyData.method = method
		
		return true, "You've successfully recovered from " .. addictionType:gsub("_", " ") .. "!"
	else
		-- Failed attempt
		data.recoveryAttempts = (data.recoveryAttempts or 0) + 1
		
		-- Failed recovery can worsen condition
		if math.random() < 0.20 then
			data.severity = "severe"
		end
		
		return false, "Recovery attempt failed. Don't give up!"
	end
end

function LifeState:TickSobriety()
	if not self.SobrietyData then return self end
	
	local yearssSober = (self.Age or 0) - (self.SobrietyData.startAge or 0)
	
	-- Track sobriety milestones
	if yearsSober >= 1 and not self.Flags.one_year_sober then
		self.Flags.one_year_sober = true
	end
	if yearsSober >= 5 and not self.Flags.five_years_sober then
		self.Flags.five_years_sober = true
	end
	if yearsSober >= 10 and not self.Flags.ten_years_sober then
		self.Flags.ten_years_sober = true
	end
	
	-- Relapse risk (decreases over time)
	local relapseRisk = 0.15 - (yearsSober * 0.02)
	relapseRisk = math.max(0.02, relapseRisk) -- Always some risk
	
	-- Stress increases relapse risk
	if (self.Stats.Happiness or 50) < 30 then
		relapseRisk = relapseRisk + 0.10
	end
	
	self.SobrietyData.relapseRisk = relapseRisk
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #403-404: RELATIONSHIP AGING AND DEATH
-- Relationships age with player, partners can die
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:TickRelationships()
	if not self.Relationships then return self end
	
	for id, rel in pairs(self.Relationships) do
		if type(rel) == "table" and rel.age then
			-- Age the relationship
			rel.age = (rel.age or 0) + 1
			
			-- Update relationship status based on time
			local yearsTogether = (self.Age or 0) - (rel.metAge or 0)
			if yearsTogether >= 10 and not rel.longTermPartner then
				rel.longTermPartner = true
			end
			
			-- Partner death chance increases with age
			if rel.alive ~= false then
				local deathChance = 0
				
				if rel.age >= 80 then
					deathChance = 0.15
				elseif rel.age >= 70 then
					deathChance = 0.08
				elseif rel.age >= 60 then
					deathChance = 0.03
				elseif rel.age >= 50 then
					deathChance = 0.01
				end
				
				-- Random accidents (any age)
				deathChance = deathChance + 0.002
				
				if math.random() < deathChance then
					rel.alive = false
					rel.deathAge = rel.age
					rel.deathYear = self.Year
					
					-- Set grief flags
					self.Flags = self.Flags or {}
					if rel.role == "Partner" or rel.type == "romantic" then
						self.Flags.widowed = true
						self.Flags.lost_partner = true
						self:ModifyStat("Happiness", -30)
					elseif rel.role == "Parent" or rel.relationship == "parent" then
						self.Flags.lost_parent = true
						self:ModifyStat("Happiness", -25)
					elseif rel.role == "Child" then
						self.Flags.lost_child = true
						self:ModifyStat("Happiness", -40)
					else
						self:ModifyStat("Happiness", -15)
					end
				end
			end
		end
	end
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #405-406: PET LIFECYCLE MANAGEMENT
-- Pets age and can die based on species lifespan
-- ════════════════════════════════════════════════════════════════════════════
local PetLifespans = {
	dog = { min = 10, max = 15 },
	cat = { min = 12, max = 18 },
	hamster = { min = 2, max = 3 },
	goldfish = { min = 5, max = 10 },
	parrot = { min = 20, max = 50 },
	rabbit = { min = 8, max = 12 },
	turtle = { min = 30, max = 80 },
	horse = { min = 25, max = 35 },
	snake = { min = 15, max = 25 },
	lizard = { min = 10, max = 20 },
}

function LifeState:AddPet(petData)
	self.PetData = self.PetData or {}
	
	local petId = petData.id or ("pet_" .. tostring(tick()))
	local species = petData.species or "dog"
	local lifespan = PetLifespans[species:lower()] or { min = 10, max = 15 }
	
	self.PetData[petId] = {
		id = petId,
		name = petData.name or "Pet",
		species = species,
		age = petData.age or 0,
		maxAge = math.random(lifespan.min, lifespan.max),
		health = 100,
		happiness = 80,
		adoptedAge = self.Age,
		alive = true,
	}
	
	self.Flags = self.Flags or {}
	self.Flags.has_pet = true
	self.Flags["has_" .. species:lower()] = true
	
	return self, petId
end

function LifeState:TickPets()
	if not self.PetData then return self end
	
	local hasAlivePet = false
	
	for petId, pet in pairs(self.PetData) do
		if pet.alive then
			-- Age the pet
			pet.age = (pet.age or 0) + 1
			
			-- Pet health declines with age
			if pet.age > pet.maxAge * 0.7 then
				pet.health = math.max(0, (pet.health or 100) - math.random(5, 15))
			end
			
			-- Check for death
			local deathChance = 0
			if pet.age >= pet.maxAge then
				deathChance = 0.50
			elseif pet.age >= pet.maxAge * 0.9 then
				deathChance = 0.20
			elseif pet.age >= pet.maxAge * 0.8 then
				deathChance = 0.10
			end
			
			-- Low health increases death chance
			if (pet.health or 100) < 30 then
				deathChance = deathChance + 0.15
			end
			
			if math.random() < deathChance then
				pet.alive = false
				pet.deathAge = pet.age
				pet.deathYear = self.Year
				
				-- Grief
				self.Flags["lost_pet_" .. pet.species] = true
				self:ModifyStat("Happiness", -15)
			else
				hasAlivePet = true
			end
		end
	end
	
	-- Update has_pet flag
	self.Flags = self.Flags or {}
	self.Flags.has_pet = hasAlivePet
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Explicit pet death function for consistent handling
-- User bug: "pet death not being handled consistently"
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:KillPet(petId, cause)
	if not self.PetData or not self.PetData[petId] then
		return false, "Pet not found"
	end
	
	local pet = self.PetData[petId]
	if not pet.alive then
		return false, "Pet already deceased"
	end
	
	-- Mark pet as dead
	pet.alive = false
	pet.deathAge = pet.age
	pet.deathYear = self.Year
	pet.deathCause = cause or "natural causes"
	pet.deceased = true
	
	-- Set grief flags
	self.Flags = self.Flags or {}
	self.Flags.pet_died = true
	self.Flags["lost_pet_" .. (pet.species or "pet")] = true
	self.Flags.grieving_pet = true
	
	-- Happiness penalty based on relationship
	local happinessPenalty = -15
	if pet.relationship and pet.relationship > 80 then
		happinessPenalty = -25  -- Closer pets hurt more
	end
	self:ModifyStat("Happiness", happinessPenalty)
	
	-- Check if player still has any alive pets
	local hasAlivePet = false
	for _, otherPet in pairs(self.PetData) do
		if otherPet.alive then
			hasAlivePet = true
			break
		end
	end
	self.Flags.has_pet = hasAlivePet
	
	return true, string.format("%s passed away. (%s)", pet.name or "Your pet", cause or "natural causes")
end

function LifeState:GetAlivePets()
	local alivePets = {}
	if self.PetData then
		for petId, pet in pairs(self.PetData) do
			if pet.alive then
				table.insert(alivePets, pet)
			end
		end
	end
	return alivePets
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Inheritance handling when parent dies
-- User bug: "inheritance not being received from deceased parents"
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:ReceiveInheritance(amount, source)
	amount = tonumber(amount) or 0
	if amount <= 0 then return self end
	
	source = source or "inheritance"
	
	-- Add the money
	self.Money = (self.Money or 0) + amount
	
	-- Set inheritance flags
	self.Flags = self.Flags or {}
	self.Flags.received_inheritance = true
	self.Flags["inheritance_from_" .. source] = true
	
	-- Track total inheritance received
	self.FinancialState = self.FinancialState or {}
	self.FinancialState.totalInheritance = (self.FinancialState.totalInheritance or 0) + amount
	
	-- Happiness boost from inheritance (bittersweet)
	self:ModifyStat("Happiness", 5)  -- Small boost, parent death already caused sadness
	
	return self
end

function LifeState:HandleParentDeath(parentRelId)
	if not self.Relationships or not self.Relationships[parentRelId] then
		return false
	end
	
	local parent = self.Relationships[parentRelId]
	if not parent or parent.alive == false then
		return false  -- Already dead
	end
	
	-- Mark parent as dead
	parent.alive = false
	parent.deceased = true
	parent.deathAge = parent.age
	parent.deathYear = self.Year
	
	-- Set grief flags
	self.Flags = self.Flags or {}
	local role = (parent.role or ""):lower()
	
	if role:find("mother") or role:find("mom") or parent.gender == "female" then
		self.Flags.mother_dead = true
		self.Flags.lost_mother = true
	elseif role:find("father") or role:find("dad") or parent.gender == "male" then
		self.Flags.father_dead = true
		self.Flags.lost_father = true
	end
	
	self.Flags.parent_died = true
	self.Flags.grieving = true
	self.Flags.lost_loved_one = true
	
	-- Check if both parents are dead
	local motherDead = self.Flags.mother_dead
	local fatherDead = self.Flags.father_dead
	if motherDead and fatherDead then
		self.Flags.both_parents_dead = true
		self.Flags.orphan = true
	end
	
	-- Calculate and give inheritance (if parent had money)
	local parentWealth = parent.wealth or parent.money or math.random(5000, 50000)
	if parentWealth > 0 then
		-- Split with siblings if any
		local siblingCount = 0
		for _, rel in pairs(self.Relationships) do
			if type(rel) == "table" then
				local relRole = (rel.role or ""):lower()
				if relRole:find("sibling") or relRole:find("brother") or relRole:find("sister") then
					siblingCount = siblingCount + 1
				end
			end
		end
		
		-- Calculate player's share (at least 1 heir - the player)
		local heirCount = math.max(1, siblingCount + 1)
		local inheritanceAmount = math.floor(parentWealth / heirCount)
		
		-- Estate taxes (roughly 10%)
		inheritanceAmount = math.floor(inheritanceAmount * 0.9)
		
		if inheritanceAmount > 0 then
			self:ReceiveInheritance(inheritanceAmount, "parent")
		end
	end
	
	-- Happiness penalty
	self:ModifyStat("Happiness", -25)
	
	return true
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #407-408: EDUCATION GPA CALCULATIONS
-- Proper GPA tracking and academic performance
-- School choices now directly impact GPA through flags
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:CalculateGPA()
	if not self.EducationData then return nil end
	
	local smarts = self.Stats.Smarts or 50
	local baseGPA = smarts / 25 -- 0-4 scale based on smarts
	local flags = self.Flags or {}
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- POSITIVE MODIFIERS - Good study habits and academic focus
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Strong positive: Dedicated students
	if flags.studious or flags.studious_teen or flags.studious_royal then
		baseGPA = baseGPA + 0.4
	end
	if flags.bookworm or flags.loves_reading then
		baseGPA = baseGPA + 0.25
	end
	if flags.intellectual_child or flags.smart_kid then
		baseGPA = baseGPA + 0.2
	end
	if flags.honors_student then
		baseGPA = baseGPA + 0.35
	end
	if flags.valedictorian then
		baseGPA = baseGPA + 0.5
	end
	
	-- Moderate positive: Good habits
	if flags.quick_learner or flags.math_whiz then
		baseGPA = baseGPA + 0.15
	end
	if flags.academic_talent then
		baseGPA = baseGPA + 0.2
	end
	if flags.analytical_mind or flags.diverse_reader then
		baseGPA = baseGPA + 0.1
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- NEGATIVE MODIFIERS - Bad habits and distractions
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Strong negative: Problematic behavior
	if flags.lazy_student or flags.lazy then
		baseGPA = baseGPA - 0.5
	end
	if flags.troublemaker or flags.rebellious_streak then
		baseGPA = baseGPA - 0.4
	end
	if flags.class_clown or flags.prankster then
		baseGPA = baseGPA - 0.25
	end
	if flags.skipped_detention or flags.detention_regular then
		baseGPA = baseGPA - 0.3
	end
	
	-- Moderate negative: Distractions
	if flags.party_animal then
		baseGPA = baseGPA - 0.4
	end
	if flags.slacker then
		baseGPA = baseGPA - 0.35
	end
	if flags.skip_class then
		baseGPA = baseGPA - 0.45
	end
	
	-- Mild negative: Common issues
	if flags.phone_addict then
		baseGPA = baseGPA - 0.15
	end
	if flags.social_butterfly and not flags.studious then
		baseGPA = baseGPA - 0.1 -- Social life over studying
	end
	
	-- Extracurriculars (moderate penalty for overcommitment)
	local activities = 0
	if flags.plays_sports then activities = activities + 1 end
	if flags.in_band then activities = activities + 1 end
	if flags.in_drama then activities = activities + 1 end
	if flags.in_club then activities = activities + 1 end
	
	if activities >= 3 then
		baseGPA = baseGPA - 0.2
	elseif activities == 2 then
		baseGPA = baseGPA - 0.05 -- Slight penalty
	end
	
	-- Clamp to valid GPA range
	return math.clamp(baseGPA, 0.0, 4.0)
end

function LifeState:UpdateGPA()
	if self.EducationData and self.EducationData.Status == "enrolled" then
		self.EducationData.GPA = self:CalculateGPA()
	end
	return self
end

function LifeState:GetGPADescription()
	local gpa = self.EducationData and self.EducationData.GPA
	if not gpa then return "N/A" end
	
	if gpa >= 3.9 then return "Top of Class (4.0)"
	elseif gpa >= 3.7 then return "High Honors"
	elseif gpa >= 3.5 then return "Honors"
	elseif gpa >= 3.0 then return "Dean's List"
	elseif gpa >= 2.5 then return "Good Standing"
	elseif gpa >= 2.0 then return "Passing"
	elseif gpa >= 1.0 then return "Academic Probation"
	else return "Failing"
	end
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #409-410: ASSET DEPRECIATION CALCULATIONS
-- Vehicles depreciate, properties appreciate/depreciate
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:TickAssets()
	if not self.Assets then return self end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #AAA-6: ASSETS NOW HAVE ACTUAL GAMEPLAY EFFECTS!
	-- Vehicles and properties affect happiness, status, and have maintenance costs
	-- This makes owning assets meaningful in the game
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	local totalHappinessBonus = 0
	local totalMaintenanceCost = 0
	local hasLuxuryVehicle = false
	local hasLuxuryProperty = false
	local totalVehicleValue = 0
	local totalPropertyValue = 0
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MEGA-5: USE COMPREHENSIVE ASSET DATA FOR EFFECTS
	-- Now uses the detailed data stored in each asset (happinessBonus, maintenanceCost, etc.)
	-- Falls back to value-based calculation for legacy assets
	-- ═══════════════════════════════════════════════════════════════════════════════
	local totalFameBonus = 0
	local totalStatusBonus = 0
	local totalFuelCost = 0
	
	-- Depreciate vehicles AND apply happiness effects
	if self.Assets.Vehicles then
		for _, vehicle in ipairs(self.Assets.Vehicles) do
			if vehicle.value and vehicle.value > 0 then
				-- Track total value
				totalVehicleValue = totalVehicleValue + vehicle.value
				
				-- Use asset's depreciation rate if available, otherwise default 15%
				local depreciationRate = vehicle.depreciationRate or 0.15
				local depreciation = vehicle.value * depreciationRate
				vehicle.value = math.max(500, vehicle.value - depreciation)
				
				-- Age the vehicle
				vehicle.age = (vehicle.age or 0) + 1
				
				-- ═══════════════════════════════════════════════════════════════
				-- VEHICLE HAPPINESS, STATUS, AND FAME EFFECTS
				-- Uses comprehensive data from catalog if available
				-- ═══════════════════════════════════════════════════════════════
				
				-- Use stored bonus if available (from new comprehensive catalog)
				if vehicle.happinessBonus and vehicle.happinessBonus > 0 then
					totalHappinessBonus = totalHappinessBonus + vehicle.happinessBonus
				else
					-- Fallback to value-based calculation
					local originalValue = vehicle.purchasePrice or vehicle.price or vehicle.value
					if originalValue >= 500000 then
						totalHappinessBonus = totalHappinessBonus + 5
					elseif originalValue >= 100000 then
						totalHappinessBonus = totalHappinessBonus + 3
					elseif originalValue >= 50000 then
						totalHappinessBonus = totalHappinessBonus + 2
					elseif originalValue >= 25000 then
						totalHappinessBonus = totalHappinessBonus + 1
					end
				end
				
				-- Status and fame bonuses from comprehensive data
				if vehicle.statusBonus then
					totalStatusBonus = totalStatusBonus + vehicle.statusBonus
				end
				if vehicle.fameBonus then
					totalFameBonus = totalFameBonus + vehicle.fameBonus
				end
				
				-- Check for luxury tier
				if vehicle.tier == "supercar" or vehicle.tier == "ultra" or vehicle.tier == "billionaire" then
					hasLuxuryVehicle = true
				elseif vehicle.tier == "luxury" or vehicle.tier == "premium" then
					hasLuxuryVehicle = true
				elseif not vehicle.tier then
					-- Set tier based on value for legacy assets
					local originalValue = vehicle.purchasePrice or vehicle.price or vehicle.value
					if originalValue >= 500000 then
						vehicle.tier = "supercar"
						hasLuxuryVehicle = true
					elseif originalValue >= 100000 then
						vehicle.tier = "luxury"
						hasLuxuryVehicle = true
					elseif originalValue >= 50000 then
						vehicle.tier = "premium"
					elseif originalValue >= 25000 then
						vehicle.tier = "nice"
					else
						vehicle.tier = "basic"
					end
				end
				
				-- ═══════════════════════════════════════════════════════════════
				-- VEHICLE MAINTENANCE, FUEL & REPAIR COSTS
				-- Uses comprehensive data from catalog if available
				-- ═══════════════════════════════════════════════════════════════
				
				-- Use stored maintenance cost if available
				if vehicle.maintenanceCost and vehicle.maintenanceCost > 0 then
					totalMaintenanceCost = totalMaintenanceCost + vehicle.maintenanceCost
				else
					-- Fallback: 2% of original value
					local originalValue = vehicle.purchasePrice or vehicle.price or vehicle.value
					totalMaintenanceCost = totalMaintenanceCost + math.floor(originalValue * 0.02)
				end
				
				-- Add fuel costs
				if vehicle.fuelCost then
					totalFuelCost = totalFuelCost + vehicle.fuelCost
				end
				
				-- Old vehicles need repairs (increased chance for high-risk vehicles)
				local riskFactor = vehicle.riskFactor or 1.0
				local baseRepairChance = vehicle.age > 10 and 0.40 or (vehicle.age > 5 and 0.25 or 0)
				baseRepairChance = baseRepairChance * riskFactor
				
				if baseRepairChance > 0 and math.random() < baseRepairChance then
					vehicle.needsRepairs = true
					local originalValue = vehicle.purchasePrice or vehicle.price or vehicle.value
					local repairPercent = vehicle.age > 10 and 0.10 or 0.05
					vehicle.repairCost = math.random(500, math.floor(originalValue * repairPercent))
					totalMaintenanceCost = totalMaintenanceCost + vehicle.repairCost
				end
				
				-- Old vehicles reduce happiness
				if vehicle.age > 8 then
					totalHappinessBonus = totalHappinessBonus - 1
				end
			end
		end
	end
	
	-- Properties can appreciate or depreciate AND provide happiness
	if self.Assets.Properties then
		for _, property in ipairs(self.Assets.Properties) do
			if property.value and property.value > 0 then
				-- Track total value
				totalPropertyValue = totalPropertyValue + property.value
				
				-- Market fluctuation (-5% to +8% per year)
				local marketChange = (math.random() - 0.4) * 0.13
				property.value = math.floor(property.value * (1 + marketChange))
				
				-- Minimum value
				property.value = math.max(property.purchasePrice and property.purchasePrice * 0.3 or 10000, property.value)
				
				-- ═══════════════════════════════════════════════════════════════
				-- PROPERTY HAPPINESS, STATUS, AND FAME EFFECTS
				-- Uses comprehensive data from catalog if available
				-- ═══════════════════════════════════════════════════════════════
				
				-- Use stored bonus if available (from new comprehensive catalog)
				if property.happinessBonus and property.happinessBonus > 0 then
					totalHappinessBonus = totalHappinessBonus + property.happinessBonus
				else
					-- Fallback to value-based calculation
					local originalValue = property.purchasePrice or property.price or property.value
					if originalValue >= 5000000 then
						totalHappinessBonus = totalHappinessBonus + 8
					elseif originalValue >= 1000000 then
						totalHappinessBonus = totalHappinessBonus + 5
					elseif originalValue >= 500000 then
						totalHappinessBonus = totalHappinessBonus + 3
					elseif originalValue >= 200000 then
						totalHappinessBonus = totalHappinessBonus + 2
					elseif originalValue >= 100000 then
						totalHappinessBonus = totalHappinessBonus + 1
					end
				end
				
				-- Status and fame bonuses from comprehensive data
				if property.statusBonus then
					totalStatusBonus = totalStatusBonus + property.statusBonus
				end
				if property.fameBonus then
					totalFameBonus = totalFameBonus + property.fameBonus
				end
				
				-- Family bonus - extra happiness if property supports family and player has family
				if property.familyBonus and self.Flags and (self.Flags.married or self.Flags.has_children) then
					totalHappinessBonus = totalHappinessBonus + 5
				end
				
				-- Check for luxury tier
				if property.tier == "elite" or property.tier == "ultra" or property.tier == "billionaire" then
					hasLuxuryProperty = true
				elseif property.tier == "luxury" then
					hasLuxuryProperty = true
				elseif not property.tier then
					-- Set tier based on value for legacy assets
					local originalValue = property.purchasePrice or property.price or property.value
					if originalValue >= 5000000 then
						property.tier = "mansion"
						hasLuxuryProperty = true
					elseif originalValue >= 1000000 then
						property.tier = "luxury"
						hasLuxuryProperty = true
					elseif originalValue >= 500000 then
						property.tier = "upscale"
					elseif originalValue >= 200000 then
						property.tier = "nice"
					elseif originalValue >= 100000 then
						property.tier = "starter"
					else
						property.tier = "modest"
					end
				end
				
				-- ═══════════════════════════════════════════════════════════════
				-- PROPERTY MAINTENANCE COSTS
				-- Uses comprehensive data from catalog if available
				-- ═══════════════════════════════════════════════════════════════
				
				-- Use stored maintenance cost if available
				if property.maintenanceCost and property.maintenanceCost > 0 then
					totalMaintenanceCost = totalMaintenanceCost + property.maintenanceCost
				else
					-- Fallback: 1.5% of value annually
					totalMaintenanceCost = totalMaintenanceCost + math.floor(property.value * 0.015)
				end
				
				-- Random repair events (10% chance)
				if math.random() < 0.10 then
					local repairCost = math.random(500, 5000)
					property.pendingRepair = repairCost
					totalMaintenanceCost = totalMaintenanceCost + repairCost
				end
				
				-- Property income (rent, etc.)
				if property.income and property.income > 0 then
					self.Money = (self.Money or 0) + property.income
				end
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ITEMS EFFECTS (jewelry, tech, etc.)
	-- ═══════════════════════════════════════════════════════════════════════════════
	if self.Assets.Items then
		for _, item in ipairs(self.Assets.Items) do
			-- Apply item happiness bonus
			if item.happinessBonus and item.happinessBonus > 0 then
				totalHappinessBonus = totalHappinessBonus + item.happinessBonus
			end
			
			-- Apply status bonus
			if item.statusBonus then
				totalStatusBonus = totalStatusBonus + item.statusBonus
			end
			
			-- Apply fame bonus
			if item.fameBonus then
				totalFameBonus = totalFameBonus + item.fameBonus
			end
			
			-- Appreciating items (jewelry, art)
			if item.appreciates and item.value then
				local appreciationRate = item.appreciationRate or 0.03
				item.value = math.floor(item.value * (1 + appreciationRate))
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- APPLY ASSET EFFECTS TO PLAYER STATE
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- APPLY COMPREHENSIVE ASSET EFFECTS TO PLAYER STATE
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Apply happiness bonus from assets (capped at +25 for billionaire-tier assets)
	-- CRITICAL FIX: Ensure values are numbers for math.min
	local happinessEffect = math.min(25, tonumber(totalHappinessBonus) or 0)
	if happinessEffect > 0 and self.ModifyStat then
		-- Happiness boost from nice assets (applied each year, scaled by tier)
		local yearlyBoost = math.ceil(happinessEffect / 3)
		self:ModifyStat("Happiness", yearlyBoost)
	end
	
	-- Set asset-related flags
	self.Flags = self.Flags or {}
	
	if hasLuxuryVehicle then
		self.Flags.luxury_car_owner = true
		self.Flags.drives_nice_car = true
		self.Flags.high_status = true
	end
	
	if hasLuxuryProperty then
		self.Flags.mansion_owner = true
		self.Flags.lives_in_luxury = true
		self.Flags.high_status = true
	end
	
	if totalPropertyValue > 0 then
		self.Flags.homeowner = true
		self.Flags.property_owner = true
	end
	
	if totalVehicleValue > 0 then
		self.Flags.car_owner = true
		self.Flags.has_transport = true
	end
	
	-- Wealth tier flags based on total asset value
	local totalAssetValue = totalPropertyValue + totalVehicleValue
	if totalAssetValue >= 50000000 then
		self.Flags.billionaire_lifestyle = true
		self.Flags.ultra_wealthy = true
	elseif totalAssetValue >= 10000000 then
		self.Flags.ultra_wealthy = true
		self.Flags.multi_millionaire = true
	elseif totalAssetValue >= 1000000 then
		self.Flags.millionaire = true
	elseif totalAssetValue >= 500000 then
		self.Flags.wealthy = true
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- FAME AND STATUS BONUSES FROM ASSETS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Apply fame bonus (capped annual increase)
	if totalFameBonus > 0 then
		-- CRITICAL FIX: Ensure values are numbers for math operations
		local totalFameBonusNum = tonumber(totalFameBonus) or 0
		local yearlyFameGain = math.min(5, math.ceil(totalFameBonusNum / 5))
		local currentFame = tonumber(self.Fame) or 0
		self.Fame = math.min(100, currentFame + yearlyFameGain)
	end
	
	-- Apply status to looks (high status improves perceived looks)
	if totalStatusBonus > 0 and self.ModifyStat then
		if totalStatusBonus >= 20 then
			self:ModifyStat("Looks", 1)  -- Ultra-status gives looks boost
		end
	end
	
	-- Legacy fame boost from luxury assets
	if hasLuxuryVehicle or hasLuxuryProperty then
		if totalAssetValue > 1000000 then
			-- CRITICAL FIX: Ensure values are numbers for math.min
			local currentFame = tonumber(self.Fame) or 0
			self.Fame = math.min(100, currentFame + 1)
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- DEDUCT MAINTENANCE COSTS + FUEL COSTS
	-- ═══════════════════════════════════════════════════════════════════════════════
	local totalAnnualCosts = totalMaintenanceCost + totalFuelCost
	
	if totalAnnualCosts > 0 and self.Money then
		-- If player can't afford maintenance, happiness penalty and asset stress
		if self.Money < totalAnnualCosts then
			self.Flags.asset_financial_stress = true
			if self.ModifyStat then
				self:ModifyStat("Happiness", -5)  -- Increased penalty for not affording assets
			end
			-- Only deduct what they have (lose 50% of remaining money to partial payments)
			self.Money = math.max(0, self.Money - self.Money * 0.5)
			
			-- Add feed about financial struggle
			if self.AddFeed then
				self:AddFeed("💸 You're struggling to afford your assets! Consider selling some.")
			end
		else
			self.Money = self.Money - totalAnnualCosts
			self.Flags.asset_financial_stress = nil
		end
		
		-- Track total asset costs for year summary
		self.AssetCosts = self.AssetCosts or {}
		self.AssetCosts.lastYearMaintenance = totalMaintenanceCost
		self.AssetCosts.lastYearFuel = totalFuelCost
		self.AssetCosts.totalAnnualCosts = totalAnnualCosts
	end
	
	-- Store comprehensive asset summary for UI display
	self.AssetSummary = {
		totalVehicleValue = totalVehicleValue,
		totalPropertyValue = totalPropertyValue,
		totalAssetValue = totalVehicleValue + totalPropertyValue,
		annualMaintenanceCost = totalMaintenanceCost,
		annualFuelCost = totalFuelCost,
		totalAnnualCosts = totalAnnualCosts,
		happinessBonus = happinessEffect,
		fameBonus = totalFameBonus,
		statusBonus = totalStatusBonus,
		hasLuxuryAssets = hasLuxuryVehicle or hasLuxuryProperty,
		vehicleCount = self.Assets.Vehicles and #self.Assets.Vehicles or 0,
		propertyCount = self.Assets.Properties and #self.Assets.Properties or 0,
		itemCount = self.Assets.Items and #self.Assets.Items or 0,
	}
	
	-- Update net worth
	self.cachedNetWorth = self:GetNetWorth()
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #411-412: RETIREMENT PENSION CALCULATIONS
-- Proper pension based on career history
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:CalculateRetirementPension()
	local pension = 0
	
	-- Base social security
	local socialSecurity = 12000
	
	-- Work history bonus
	local yearsWorked = self.CareerInfo and self.CareerInfo.yearsAtJob or 0
	if self.CareerInfo and self.CareerInfo.careerHistory then
		yearsWorked = #self.CareerInfo.careerHistory * 3 + yearsWorked
	end
	
	-- Cap at 40 years of work
	-- CRITICAL FIX: Ensure values are numbers for math.min
	yearsWorked = math.min(40, tonumber(yearsWorked) or 0)
	
	-- More years = higher pension
	local workBonus = yearsWorked * 500
	
	-- Final salary matters
	local lastSalary = 0
	if self.CurrentJob and self.CurrentJob.salary then
		lastSalary = self.CurrentJob.salary
	end
	
	-- Pension is ~40% of final salary + social security
	local salaryPension = lastSalary * 0.40
	
	-- 401k/savings contribution (if wealthy)
	local savingsBonus = 0
	if self.Money and self.Money > 500000 then
		savingsBonus = self.Money * 0.04 -- 4% withdrawal rate
	end
	
	pension = socialSecurity + workBonus + salaryPension + savingsBonus
	
	-- Government pensions for certain careers
	if self.Flags.was_military then
		pension = pension * 1.5
	end
	if self.Flags.was_government then
		pension = pension * 1.3
	end
	
	return math.floor(pension)
end

function LifeState:Retire()
	if self.Age < 50 then
		return false, "Too young to retire"
	end
	
	-- Calculate pension
	local pension = self:CalculateRetirementPension()
	
	-- Set retirement flags
	self.Flags = self.Flags or {}
	self.Flags.retired = true
	self.Flags.pension_amount = pension
	self.Flags.retirement_age = self.Age
	
	-- Clear job
	if self.CurrentJob then
		-- Track final career for history
		self.CareerInfo = self.CareerInfo or {}
		self.CareerInfo.careerHistory = self.CareerInfo.careerHistory or {}
		table.insert(self.CareerInfo.careerHistory, {
			job = self.CurrentJob.name,
			company = self.CurrentJob.company,
			salary = self.CurrentJob.salary,
			endReason = "retired",
			endAge = self.Age,
		})
	end
	
	self.CurrentJob = nil
	self.Flags.employed = nil
	self.Flags.has_job = nil
	
	return true, pension
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #413-414: CRIMINAL RECORD EFFECTS
-- Criminal records affect job prospects, relationships, etc.
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:GetCriminalRecordEffects()
	local effects = {
		jobPenalty = 0,
		relationshipPenalty = 0,
		housingPenalty = 0,
		loanPenalty = 0,
		travelRestricted = false,
	}
	
	if not self.Flags then return effects end
	
	-- Felony record has major effects
	if self.Flags.felony_record or self.Flags.convicted_felon then
		effects.jobPenalty = 0.50 -- 50% less likely to get jobs
		effects.relationshipPenalty = 0.30
		effects.housingPenalty = 0.40
		effects.loanPenalty = 0.60
		effects.travelRestricted = true
	-- Misdemeanor has moderate effects
	elseif self.Flags.misdemeanor_record then
		effects.jobPenalty = 0.20
		effects.relationshipPenalty = 0.10
		effects.housingPenalty = 0.15
		effects.loanPenalty = 0.25
	-- Arrest but no conviction has minor effects
	elseif self.Flags.arrested then
		effects.jobPenalty = 0.05
	end
	
	-- Specific crimes have additional effects
	if self.Flags.sex_offender then
		effects.jobPenalty = 0.80
		effects.relationshipPenalty = 0.70
		effects.housingPenalty = 0.90
		effects.travelRestricted = true
	end
	
	if self.Flags.financial_crimes then
		effects.loanPenalty = 0.80
		effects.jobPenalty = math.max(effects.jobPenalty, 0.60)
	end
	
	-- Time reduces effects
	if self.Flags.years_since_conviction then
		local years = tonumber(self.Flags.years_since_conviction) or 0
		local reduction = math.min(0.5, years * 0.05) -- 5% per year, max 50%
		
		effects.jobPenalty = effects.jobPenalty * (1 - reduction)
		effects.relationshipPenalty = effects.relationshipPenalty * (1 - reduction)
		effects.housingPenalty = effects.housingPenalty * (1 - reduction)
		effects.loanPenalty = effects.loanPenalty * (1 - reduction)
	end
	
	return effects
end

function LifeState:TickCriminalRecord()
	-- Track years since conviction
	if self.Flags and (self.Flags.felony_record or self.Flags.misdemeanor_record) then
		self.Flags.years_since_conviction = (self.Flags.years_since_conviction or 0) + 1
		
		-- After enough time, can get record expunged (except serious crimes)
		if self.Flags.years_since_conviction >= 10 and not self.Flags.sex_offender and not self.Flags.violent_felony then
			self.Flags.can_expunge_record = true
		end
	end
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #415-416: HEALTH INSURANCE SYSTEM
-- Track health insurance and medical costs
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:SetHealthInsurance(insuranceData)
	self.HealthInsurance = insuranceData or {
		type = "none",
		premium = 0,
		deductible = 0,
		coverage = 0,
	}
	
	self.Flags = self.Flags or {}
	self.Flags.has_health_insurance = insuranceData and insuranceData.type ~= "none"
	
	return self
end

function LifeState:GetMedicalCostMultiplier()
	if not self.HealthInsurance or self.HealthInsurance.type == "none" then
		return 1.0 -- Full cost
	end
	
	local coverage = self.HealthInsurance.coverage or 0
	return 1.0 - (coverage / 100) -- e.g., 80% coverage = 0.20 multiplier
end

function LifeState:PayMedicalBill(baseCost)
	local multiplier = self:GetMedicalCostMultiplier()
	local actualCost = math.floor(baseCost * multiplier)
	
	-- Apply deductible if not met
	local deductible = self.HealthInsurance and self.HealthInsurance.deductible or 0
	local deductibleMet = self.HealthInsurance and self.HealthInsurance.deductibleMet or 0
	
	if deductibleMet < deductible then
		local deductibleRemaining = deductible - deductibleMet
		-- CRITICAL FIX: Ensure values are numbers for math.min
		local deductiblePayment = math.min(tonumber(deductibleRemaining) or 0, tonumber(baseCost) or 0)
		actualCost = deductiblePayment + (baseCost - deductiblePayment) * multiplier
		
		if self.HealthInsurance then
			self.HealthInsurance.deductibleMet = deductibleMet + deductiblePayment
		end
	end
	
	self.Money = math.max(0, (self.Money or 0) - actualCost)
	
	return actualCost
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #417: COMPREHENSIVE YEARLY TICK
-- Calls all yearly update functions in the correct order
-- ════════════════════════════════════════════════════════════════════════════
function LifeState:TickYear()
	-- Disease progression
	self:TickDiseases()
	
	-- Addiction progression
	self:TickAddictions()
	
	-- Sobriety tracking
	self:TickSobriety()
	
	-- Relationship aging
	self:TickRelationships()
	
	-- Pet lifecycle
	self:TickPets()
	
	-- Asset depreciation
	self:TickAssets()
	
	-- Criminal record effects
	self:TickCriminalRecord()
	
	-- Update GPA if in school
	self:UpdateGPA()
	
	-- Pay health insurance premium
	if self.HealthInsurance and self.HealthInsurance.premium then
		self.Money = math.max(0, (self.Money or 0) - self.HealthInsurance.premium)
		
		-- Reset deductible at start of year
		self.HealthInsurance.deductibleMet = 0
	end
	
	-- Clear recently_ flags
	local recentFlags = {"recently_promoted", "recently_married", "recently_divorced"}
	for _, flag in ipairs(recentFlags) do
		self.Flags[flag] = nil
	end
	
	-- Sync stats
	self:EnsureStatSync()
	
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #504-508: SAFE MONEY OPERATIONS
-- Prevents money from going negative and validates expensive operations
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:CanAfford(amount)
	return (self.Money or 0) >= amount
end

function LifeState:SafeSubtractMoney(amount, description)
	local currentMoney = self.Money or 0
	if currentMoney >= amount then
		self.Money = currentMoney - amount
		return true, amount
	else
		-- Can't afford full amount - take what's available
		local actualDeduction = currentMoney
		self.Money = 0
		return false, actualDeduction
	end
end

function LifeState:GetAffordableAmount(desiredAmount)
	-- CRITICAL FIX: Ensure values are numbers for math.min
	local currentMoney = tonumber(self.Money) or 0
	local desired = tonumber(desiredAmount) or 0
	return math.min(desired, currentMoney)
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #509-512: SAFE RELATIONSHIP OPERATIONS
-- Ensures relationships are properly created and validated
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:HasPartner()
	if not self.Relationships then return false end
	-- CRITICAL FIX: Check partner first
	if self.Relationships.partner and self.Relationships.partner.alive ~= false then
		return true
	end
	-- CRITICAL FIX: Also check spouse (partner becomes spouse after marriage!)
	if self.Relationships.spouse and self.Relationships.spouse.alive ~= false then
		return true
	end
	-- Check for partner/spouse in other locations
	for _, rel in pairs(self.Relationships) do
		if type(rel) == "table" and (rel.role == "Partner" or rel.role == "Spouse" or rel.role == "Boyfriend" or rel.role == "Girlfriend" or rel.role == "Wife" or rel.role == "Husband") and rel.alive ~= false then
			return true
		end
	end
	return false
end

function LifeState:GetPartner()
	if not self.Relationships then return nil end
	-- CRITICAL FIX: Check partner first
	if self.Relationships.partner and self.Relationships.partner.alive ~= false then
		return self.Relationships.partner
	end
	-- CRITICAL FIX: Also check spouse (partner becomes spouse after marriage!)
	if self.Relationships.spouse and self.Relationships.spouse.alive ~= false then
		return self.Relationships.spouse
	end
	-- Check for partner/spouse in other locations
	for _, rel in pairs(self.Relationships) do
		if type(rel) == "table" and (rel.role == "Partner" or rel.role == "Spouse" or rel.role == "Boyfriend" or rel.role == "Girlfriend" or rel.role == "Wife" or rel.role == "Husband") and rel.alive ~= false then
			return rel
		end
	end
	return nil
end

function LifeState:CreatePartner(partnerData)
	self.Relationships = self.Relationships or {}

	if self:IsInPrison() then
		return nil, "Cannot date while in prison"
	end
	
	-- Validate partner data
	local partner = {
		id = partnerData.id or "partner",
		name = partnerData.name or "Unknown",
		type = "romance",
		role = "Partner",
		relationship = partnerData.relationship or 65,
		age = partnerData.age or (self.Age + math.random(-5, 5)),
		-- CRITICAL FIX: Case-insensitive gender check - Gender is stored as "Male"/"Female" not "male"/"female"
		gender = partnerData.gender or ((self.Gender == "Male" or self.Gender == "male") and "female" or "male"),
		alive = true,
	}
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Validate partner age - no dating minors
	-- User bug: "Add validation for relationship age (can't date minors)"
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- Partner can't be younger than 18 if player is 18+
	if partner.age < 18 and self.Age >= 18 then
		partner.age = 18
	end
	-- If player is a teen (14-17), partner age should be within 2 years
	if self.Age >= 14 and self.Age < 18 then
		local minPartnerAge = math.max(14, self.Age - 2)
		local maxPartnerAge = math.min(18, self.Age + 2)
		partner.age = math.max(minPartnerAge, math.min(maxPartnerAge, partner.age))
	end
	-- No dating if under 14
	if self.Age < 14 then
		return nil, "Too young to date"
	end
	
	self.Relationships.partner = partner
	
	-- Set flags
	self.Flags = self.Flags or {}
	self.Flags.has_partner = true
	self.Flags.dating = true
	
	return partner
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Safe relationship access with error handling
-- User bug: "Add proper error handling for missing relationships"
-- ═══════════════════════════════════════════════════════════════════════════════
function LifeState:GetRelationshipSafe(relId)
	if not self.Relationships then
		return nil, "No relationships exist"
	end
	
	local rel = self.Relationships[relId]
	if not rel then
		-- Try to find by name or role
		for id, r in pairs(self.Relationships) do
			if type(r) == "table" then
				if r.name == relId or r.role == relId then
					return r, nil
				end
			end
		end
		return nil, string.format("Relationship '%s' not found", tostring(relId))
	end
	
	return rel, nil
end

function LifeState:ModifyRelationship(relId, delta, reason)
	local rel, err = self:GetRelationshipSafe(relId)
	if not rel then
		return false, err
	end
	
	if type(rel) ~= "table" then
		return false, "Invalid relationship data"
	end
	
	-- Apply the delta
	local oldValue = rel.relationship or 50
	rel.relationship = math.max(0, math.min(100, oldValue + delta))
	
	-- Track the change
	rel.lastChangeReason = reason or "interaction"
	rel.lastChangeAge = self.Age
	
	-- Check for relationship status changes
	if rel.relationship >= 90 and not rel.bestFriend and rel.type == "friend" then
		rel.bestFriend = true
		self.Flags = self.Flags or {}
		self.Flags.has_best_friend = true
	elseif rel.relationship <= 10 and rel.type == "friend" then
		-- Friend became enemy
		rel.type = "enemy"
		rel.role = "Former Friend"
	end
	
	return true, rel.relationship
end

function LifeState:GetAllRelationshipsByType(relType)
	local results = {}
	if not self.Relationships then return results end
	
	for id, rel in pairs(self.Relationships) do
		if type(rel) == "table" then
			local matchType = (rel.type or ""):lower() == (relType or ""):lower()
			local matchRole = (rel.role or ""):lower():find((relType or ""):lower())
			if matchType or matchRole then
				table.insert(results, rel)
			end
		end
	end
	
	return results
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Generate feed messages for important events
-- User bug: "Add missing feed messages for important events"
-- ═══════════════════════════════════════════════════════════════════════════════
function LifeState:GenerateFeedMessage(eventType, data)
	data = data or {}
	local messages = {
		-- Relationship events
		new_partner = string.format("💕 You started dating %s!", data.name or "someone special"),
		breakup = string.format("💔 You and %s broke up.", data.name or "your partner"),
		marriage = string.format("💒 You married %s!", data.name or "the love of your life"),
		divorce = string.format("📜 You divorced %s.", data.name or "your spouse"),
		child_born = string.format("👶 Welcome to the world, %s!", data.name or "your baby"),
		
		-- Career events
		got_job = string.format("💼 You got hired as a %s at %s!", data.job or "employee", data.company or "a company"),
		fired = "📦 You were fired from your job.",
		quit_job = "👋 You quit your job.",
		promotion = string.format("🎉 Promoted to %s!", data.title or "a new position"),
		raise = string.format("💰 You got a raise! New salary: %s", data.salary or "more money"),
		
		-- Education events
		graduated = string.format("🎓 You graduated from %s!", data.school or "school"),
		enrolled = string.format("📚 You enrolled at %s!", data.school or "school"),
		dropped_out = "📕 You dropped out of school.",
		
		-- Major life events
		moved = string.format("🏠 You moved to %s!", data.location or "a new place"),
		bought_house = string.format("🏡 You bought a %s!", data.property or "new home"),
		bought_car = string.format("🚗 You bought a %s!", data.vehicle or "new car"),
		had_accident = "🚑 You were in an accident!",
		got_sick = string.format("🤒 You were diagnosed with %s.", data.illness or "an illness"),
		recovered = "💪 You made a full recovery!",
		
		-- Financial events
		won_lottery = string.format("🎰 You won %s in the lottery!", data.amount or "money"),
		inheritance = string.format("📜 You inherited %s from %s.", data.amount or "money", data.from or "a relative"),
		went_broke = "💸 You went bankrupt.",
		
		-- Legal events
		arrested = string.format("🚔 You were arrested for %s.", data.crime or "a crime"),
		released = "🆓 You were released from prison!",
		
		-- Pet events
		got_pet = string.format("🐾 You adopted %s, a %s!", data.name or "a pet", data.species or "pet"),
		pet_died = string.format("🌈 %s crossed the rainbow bridge.", data.name or "Your pet"),
	}
	
	return messages[eventType] or ""
end

function LifeState:AddImportantFeed(eventType, data)
	local message = self:GenerateFeedMessage(eventType, data)
	if message and message ~= "" then
		self:AddFeed(message)
		
		-- Also log in year log for summary
		self.YearLog = self.YearLog or {}
		table.insert(self.YearLog, {
			type = eventType,
			message = message,
			age = self.Age,
			data = data,
		})
	end
	return self
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Activity cooldown validation for repeatable activities
-- User bug: "Add cooldown validation for repeatable activities"
-- ═══════════════════════════════════════════════════════════════════════════════
function LifeState:CanDoActivity(activityId, cooldownYears)
	self.ActivityHistory = self.ActivityHistory or {}
	
	-- No cooldown specified = can always do it
	if not cooldownYears or cooldownYears <= 0 then
		return true
	end
	
	local lastDone = self.ActivityHistory[activityId]
	if not lastDone then
		return true  -- Never done before
	end
	
	local yearsSinceLast = (self.Age or 0) - (lastDone.age or 0)
	if yearsSinceLast >= cooldownYears then
		return true
	end
	
	return false, string.format("You need to wait %d more year(s) before doing this again.", cooldownYears - yearsSinceLast)
end

function LifeState:RecordActivity(activityId)
	self.ActivityHistory = self.ActivityHistory or {}
	
	self.ActivityHistory[activityId] = {
		age = self.Age or 0,
		year = self.Year or 2025,
		count = (self.ActivityHistory[activityId] and self.ActivityHistory[activityId].count or 0) + 1,
	}
	
	return self
end

function LifeState:GetActivityCount(activityId)
	self.ActivityHistory = self.ActivityHistory or {}
	local record = self.ActivityHistory[activityId]
	return record and record.count or 0
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Education progress reset when dropping out or starting new program
-- User bug: "Fix education progress not resetting properly"
-- ═══════════════════════════════════════════════════════════════════════════════
function LifeState:ResetEducationProgress()
	if not self.EducationData then return self end
	
	-- Preserve debt if any
	local existingDebt = self.EducationData.Debt or 0
	
	-- Reset education tracking
	self.EducationData.Status = nil
	self.EducationData.Progress = 0
	self.EducationData.Year = 0
	self.EducationData.GPA = nil
	self.EducationData.CreditsEarned = 0
	self.EducationData.Institution = nil
	self.EducationData.Level = nil
	
	-- Keep the debt
	self.EducationData.Debt = existingDebt
	
	-- Clear enrollment flags but keep completion flags
	self.Flags = self.Flags or {}
	self.Flags.in_school = nil
	self.Flags.in_college = nil
	self.Flags.college_student = nil
	self.Flags.enrolled_college = nil
	self.Flags.college_bound = nil
	self.Flags.college_athlete = nil
	self.Flags.college_basketball = nil
	self.Flags.college_basketball_player = nil
	self.Flags.college_football = nil
	self.Flags.college_football_player = nil
	self.Flags.college_baseball = nil
	self.Flags.college_soccer = nil
	
	return self
end

function LifeState:DropOutOfEducation(reason)
	if not self.EducationData or self.EducationData.Status ~= "enrolled" then
		return false, "Not currently enrolled"
	end
	
	local level = self.EducationData.Level or "unknown"
	local institution = self.EducationData.Institution or "school"
	
	-- Mark as dropped out
	self.EducationData.Status = "dropped_out"
	self.Flags = self.Flags or {}
	self.Flags["dropped_out_" .. level] = true
	self.Flags.dropout = true
	
	-- Reset progress
	self:ResetEducationProgress()
	
	-- Generate feed message
	self:AddImportantFeed("dropped_out", { school = institution, reason = reason })
	
	return true
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Validate pregnancy - males can't get pregnant
-- User bug: "Add validation for pregnancy (males can't get pregnant)"
-- ═══════════════════════════════════════════════════════════════════════════════
function LifeState:CanGetPregnant()
	-- Only females can get pregnant
	local gender = (self.Gender or ""):lower()
	if gender ~= "female" then
		return false, "Males cannot get pregnant"
	end
	
	-- Age limits for pregnancy (16-50 for females)
	if self.Age < 16 then
		return false, "Too young for pregnancy"
	end
	if self.Age > 50 then
		return false, "Past childbearing age"
	end
	
	-- Already pregnant check
	if self.Flags and self.Flags.pregnant then
		return false, "Already pregnant"
	end
	
	return true
end

function LifeState:CanMakePartnerPregnant()
	-- Only males can make someone pregnant
	local gender = (self.Gender or ""):lower()
	if gender ~= "male" then
		return false, "Females cannot make others pregnant"
	end
	
	-- Need a partner
	if not self:HasPartner() then
		return false, "Need a partner"
	end
	
	-- Partner must be female and of childbearing age
	local partner = self:GetPartner()
	if partner then
		local partnerGender = (partner.gender or ""):lower()
		if partnerGender ~= "female" then
			return false, "Partner cannot get pregnant"
		end
		local partnerAge = partner.age or 25
		if partnerAge < 16 or partnerAge > 50 then
			return false, "Partner is not of childbearing age"
		end
	end
	
	return true
end

function LifeState:SetPregnant(isPregnant)
	-- Validate first
	if isPregnant then
		local canPregnant, reason = self:CanGetPregnant()
		if not canPregnant then
			return false, reason
		end
	end
	
	self.Flags = self.Flags or {}
	if isPregnant then
		self.Flags.pregnant = true
		self.Flags.expecting = true
		self.Flags.pregnancy_announced = false
	else
		self.Flags.pregnant = nil
		self.Flags.expecting = nil
		self.Flags.pregnancy_announced = nil
	end
	
	return true
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Reset state when starting new life
-- User bug: "Add proper cleanup when starting new life"
-- ═══════════════════════════════════════════════════════════════════════════════
function LifeState:ResetForNewLife(keepPermanent)
	-- Store permanent unlocks if needed
	local permanentData = nil
	if keepPermanent then
		permanentData = {
			GamepassOwnership = self.GamepassOwnership,
			Achievements = self.Achievements,
			TotalLivesPlayed = (self.TotalLivesPlayed or 0) + 1,
		}
	end
	
	-- Clear all data
	self.Age = 0
	self.Year = 2025
	self.Name = nil
	self.Gender = nil
	self.Country = nil
	
	-- Reset stats to initial values
	self.Stats = {
		Happiness = 75 + math.random(-10, 10),
		Health = 100,
		Smarts = 50 + math.random(-15, 15),
		Looks = 50 + math.random(-15, 15),
	}
	self.Happiness = self.Stats.Happiness
	self.Health = self.Stats.Health
	self.Smarts = self.Stats.Smarts
	self.Looks = self.Stats.Looks
	
	-- Clear money and assets
	self.Money = 0
	self.Assets = { properties = {}, vehicles = {}, items = {} }
	
	-- Clear relationships
	self.Relationships = {}
	
	-- Clear flags (except permanent ones)
	self.Flags = {}
	
	-- Clear education
	self.Education = "none"
	self.EducationData = {}
	
	-- Clear career
	self.CurrentJob = nil
	self.CareerInfo = {
		careerHistory = {},
		startAge = nil,
		yearsAtJob = 0,
		performance = 50,
		promotionProgress = 0,
	}
	self.Career = { track = nil }
	
	-- Clear other state
	self.Fame = 0
	self.FameState = {}
	self.MobState = {}
	self.RoyalState = {}
	self.PetData = {}
	self.Addictions = {}
	self.ChildCount = 0
	self.YearLog = {}
	self.IsDead = false
	self.DeathReason = nil
	
	-- Clear prison state
	self.InJail = false
	self.JailYearsLeft = 0
	self.PrisonState = nil
	
	-- Restore permanent data
	if permanentData then
		self.GamepassOwnership = permanentData.GamepassOwnership
		self.Achievements = permanentData.Achievements
		self.TotalLivesPlayed = permanentData.TotalLivesPlayed
	end
	
	return self
end

function LifeState:EndRelationship(relationshipId)
	relationshipId = relationshipId or "partner"
	
	-- CRITICAL FIX: Clear both partner AND spouse relationships when ending romantic relationship
	-- User bug: "broke up with my boyfriend but he still was on the romantic list"
	-- User bug: "when I divorce it still says I'm in a relationship"
	if self.Relationships then
		-- Store as ex for potential "ex returns" events
		if relationshipId == "partner" or relationshipId == "spouse" then
			if self.Relationships.partner then
				self.Relationships.last_ex = self.Relationships.partner
				self.Relationships.last_ex.breakupAge = self.Age
				self.Relationships.partner = nil
			end
			if self.Relationships.spouse then
				self.Relationships.ex_spouse = self.Relationships.spouse
				self.Relationships.ex_spouse.divorceAge = self.Age
				self.Relationships.spouse = nil
			end
		elseif self.Relationships[relationshipId] then
			self.Relationships[relationshipId] = nil
		end
	end
	
	-- CRITICAL FIX: Clear ALL romantic relationship flags comprehensively
	-- User bug: "broke up but still says I'm in a relationship when trying to find love"
	if (relationshipId == "partner" or relationshipId == "spouse") and self.Flags then
		-- Clear ALL relationship-related flags
		self.Flags.has_partner = nil
		self.Flags.has_spouse = nil
		self.Flags.dating = nil
		self.Flags.engaged = nil
		self.Flags.married = nil
		self.Flags.committed_relationship = nil
		self.Flags.lives_with_partner = nil
		self.Flags.long_distance = nil
		self.Flags.office_romance = nil
		self.Flags.dating_royalty = nil
		self.Flags.royal_romance = nil
		self.Flags.back_with_ex = nil
		self.Flags.met_through_friend = nil
		self.Flags.great_first_date = true
		-- Set recently single flag
		self.Flags.recently_single = true
	end
end

-- CRITICAL FIX: New function to comprehensively clear ALL romantic relationship state
-- Call this when breaking up or divorcing to ensure clean state
function LifeState:ClearRomanticRelationship(reason)
	reason = reason or "breakup"
	
	-- Store ex for potential future events
	if self.Relationships then
		if self.Relationships.partner then
			self.Relationships.last_ex = self.Relationships.partner
			self.Relationships.last_ex.breakupAge = self.Age
			self.Relationships.last_ex.breakupReason = reason
			self.Relationships.partner = nil
		end
		if self.Relationships.spouse then
			self.Relationships.ex_spouse = self.Relationships.spouse
			self.Relationships.ex_spouse.divorceAge = self.Age
			self.Relationships.ex_spouse.divorceReason = reason
			self.Relationships.spouse = nil
		end
	end
	
	-- Clear ALL relationship flags
	self.Flags = self.Flags or {}
	self.Flags.has_partner = nil
	self.Flags.has_spouse = nil
	self.Flags.dating = nil
	self.Flags.engaged = nil
	self.Flags.married = nil
	self.Flags.committed_relationship = nil
	self.Flags.lives_with_partner = nil
	self.Flags.long_distance = nil
	self.Flags.office_romance = nil
	self.Flags.dating_royalty = nil
	self.Flags.royal_romance = nil
	self.Flags.back_with_ex = nil
	self.Flags.met_through_friend = nil
	self.Flags.met_cute = true
	self.Flags.great_first_date = nil
	self.Flags.years_engaged = nil
	
	-- Set post-breakup flags
	if reason == "divorce" then
		self.Flags.divorced = true
		self.Flags.recently_divorced = true
	end
	self.Flags.recently_single = true
	
	return true
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #513-516: CHILD AND FAMILY OPERATIONS
-- Proper child tracking and family validation
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:GetChildCount()
	local count = 0
	if self.Relationships then
		for _, rel in pairs(self.Relationships) do
			if type(rel) == "table" and (rel.isChild or rel.role == "Child" or rel.role == "Son" or rel.role == "Daughter") then
				count = count + 1
			end
		end
	end
	-- Also check ChildCount field
	return math.max(count, self.ChildCount or 0)
end

function LifeState:HasChildren()
	return self:GetChildCount() > 0
end

function LifeState:AddChild(childData)
	self.Relationships = self.Relationships or {}
	
	local childId = childData.id or ("child_" .. tostring(os.clock()):gsub("%.", ""))
	local isBoy = childData.gender == "male" or (childData.gender == nil and math.random() > 0.5)
	
	local child = {
		id = childId,
		name = childData.name or "Baby",
		type = "family",
		role = isBoy and "Son" or "Daughter",
		relationship = childData.relationship or 100,
		age = childData.age or 0,
		gender = isBoy and "male" or "female",
		alive = true,
		isChild = true,
		isFamily = true,
		birthYear = self.Year or 2025,
	}
	
	self.Relationships[childId] = child
	self.ChildCount = (self.ChildCount or 0) + 1
	
	-- Set flags
	self.Flags = self.Flags or {}
	self.Flags.parent = true
	self.Flags.has_child = true
	
	return child
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #517-520: CAREER VALIDATION
-- Ensures career operations are properly validated
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:HasJob()
	return self.CurrentJob ~= nil and self.CurrentJob.name ~= nil
end

function LifeState:GetJobCategory()
	if self.CurrentJob and self.CurrentJob.category then
		return self.CurrentJob.category
	end
	return nil
end

function LifeState:MatchesJobCategory(category)
	local currentCategory = self:GetJobCategory()
	if not currentCategory then return false end
	return currentCategory:lower() == category:lower()
end

function LifeState:ClearCareer(reason)
	local wasEntertainmentCareer = false
	local wasFameCareer = false
	
	if self.CurrentJob then
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #JOBHIST-3: Update the existing career history entry instead of adding duplicate
		-- The entry was already added at hire time in SetCareer, now we just update it
		-- ═══════════════════════════════════════════════════════════════════════════════
		self.CareerInfo = self.CareerInfo or {}
		self.CareerInfo.careerHistory = self.CareerInfo.careerHistory or {}
		
		-- CRITICAL FIX: Track if this was an entertainment/fame career
		local category = (self.CurrentJob.category or ""):lower()
		local jobId = (self.CurrentJob.id or ""):lower()
		wasEntertainmentCareer = category == "entertainment" or category == "music" or 
			category == "acting" or category == "streaming"
		wasFameCareer = jobId:find("rapper") or jobId:find("singer") or jobId:find("actor") or 
			jobId:find("streamer") or jobId:find("influencer") or jobId:find("musician") or
			jobId:find("celebrity") or jobId:find("star")
		
		-- Find and update the most recent entry for this job (the one without endAge)
		local found = false
		for i = #self.CareerInfo.careerHistory, 1, -1 do
			local entry = self.CareerInfo.careerHistory[i]
			if entry and entry.endAge == nil and entry.jobId == self.CurrentJob.id then
				entry.endAge = self.Age
				entry.endYear = self.Year
				entry.endReason = reason or "quit"
				found = true
				break
			end
		end
		
		-- Fallback: if not found (legacy data), add new entry
		if not found then
			table.insert(self.CareerInfo.careerHistory, {
				job = self.CurrentJob.name,
				jobId = self.CurrentJob.id,
				company = self.CurrentJob.company,
				salary = self.CurrentJob.salary,
				startAge = self.CareerInfo.startAge,
				endAge = self.Age,
				endYear = self.Year,
				endReason = reason or "quit",
			})
		end
	end
	
	self.CurrentJob = nil
	
	-- Clear job flags
	self.Flags = self.Flags or {}
	self.Flags.employed = nil
	self.Flags.has_job = nil
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Clear fame/celebrity active career flags when leaving entertainment
	-- User bug: "fame/celebrity flags persisting after career ends"
	-- Note: Keep permanent achievement flags like "was_famous", clear active ones
	-- ═══════════════════════════════════════════════════════════════════════════════
	if wasEntertainmentCareer or wasFameCareer then
		-- Clear active fame career flags (but keep achievement flags)
		self.Flags.fame_career = nil
		self.Flags.active_entertainer = nil
		self.Flags.currently_famous = nil
		self.Flags.streaming_career = nil
		self.Flags.music_career = nil
		self.Flags.acting_career = nil
		
		-- Set "was famous" achievement flags
		if self.Fame and self.Fame > 50 then
			self.Flags.was_famous = true
			self.Flags.former_celebrity = true
		end
		
		-- Update FameState to reflect retired status
		if self.FameState then
			self.FameState.isRetired = true
			self.FameState.retiredAge = self.Age
			-- Keep career history but mark as inactive
			self.FameState.isFamous = false
		end
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Validate and sync career state
-- User bug: "I would get hired at jobs and it would say that I'm unemployed"
-- This ensures CurrentJob and employed flags are always in sync
-- ═══════════════════════════════════════════════════════════════════════════════════
function LifeState:ValidateCareerState()
	self.Flags = self.Flags or {}
	
	-- CRITICAL FIX: If we have a CurrentJob, ensure employed flags are set
	if self.CurrentJob and self.CurrentJob.id and self.CurrentJob.name then
		self.Flags.employed = true
		self.Flags.has_job = true
		return true
	end
	
	-- CRITICAL FIX: If we don't have a CurrentJob, clear employed flags
	if not self.CurrentJob or not self.CurrentJob.id then
		self.Flags.employed = nil
		self.Flags.has_job = nil
		return false
	end
	
	return self.Flags.employed == true
end

-- CRITICAL FIX: Force-set career with validation
-- Use this when hiring from events to ensure proper state sync
function LifeState:ForceSetCareer(jobData)
	-- Call normal SetCareer
	self:SetCareer(jobData)
	
	-- Validate that it was set correctly
	self:ValidateCareerState()
	
	-- Double-check: if CurrentJob exists, flags MUST be set
	if self.CurrentJob and self.CurrentJob.id then
		self.Flags.employed = true
		self.Flags.has_job = true
	end
	
	return self.CurrentJob
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #521-524: ELIGIBILITY HELPERS
-- Common eligibility checks for events
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:IsInPrison()
	return self.InJail == true or (self.Flags and self.Flags.in_prison)
end

function LifeState:IsSingle()
	return not self:HasPartner()
end

function LifeState:IsMarried()
	return self.Flags and self.Flags.married == true
end

function LifeState:IsEmployed()
	return self:HasJob() or (self.Flags and self.Flags.employed)
end

function LifeState:IsAdult()
	return (self.Age or 0) >= 18
end

function LifeState:IsSenior()
	return (self.Age or 0) >= 65
end

function LifeState:IsInMob()
	return self.MobState and self.MobState.inMob == true
end

function LifeState:IsRoyal()
	return self.RoyalState and self.RoyalState.isRoyal == true
end

function LifeState:IsFamous()
	return self.FameState and self.FameState.isFamous == true
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #525-528: STAT BOUNDS VALIDATION
-- Ensures stats stay within valid bounds
-- ════════════════════════════════════════════════════════════════════════════

function LifeState:ValidateStats()
	self.Stats = self.Stats or {}
	
	for stat, value in pairs(self.Stats) do
		if type(value) == "number" then
			self.Stats[stat] = math.clamp(value, 0, 100)
		end
	end
	
	-- Sync shortcuts
	self.Happiness = self.Stats.Happiness
	self.Health = self.Stats.Health
	self.Smarts = self.Stats.Smarts
	self.Looks = self.Stats.Looks
	
	-- Validate money
	self.Money = math.max(0, self.Money or 0)
	
	-- Validate fame
	self.Fame = math.clamp(self.Fame or 0, 0, 100)
end

function LifeState:ValidateAll()
	self:ValidateStats()
	
	-- Validate age
	self.Age = math.max(0, self.Age or 0)
	
	-- Validate education data
	if self.EducationData then
		self.EducationData.Debt = math.max(0, self.EducationData.Debt or 0)
		self.EducationData.Progress = math.clamp(self.EducationData.Progress or 0, 0, 100)
	end
	
	-- Validate mob state
	if self.MobState then
		self.MobState.respect = math.max(0, self.MobState.respect or 0)
		self.MobState.heat = math.clamp(self.MobState.heat or 0, 0, 100)
		self.MobState.loyalty = math.clamp(self.MobState.loyalty or 0, 0, 100)
	end
	
	-- Validate royal state
	if self.RoyalState then
		self.RoyalState.popularity = math.clamp(self.RoyalState.popularity or 0, 0, 100)
	end
	
	-- Validate fame state
	if self.FameState then
		self.FameState.followers = math.max(0, self.FameState.followers or 0)
	end
	
	return self
end

return LifeState
