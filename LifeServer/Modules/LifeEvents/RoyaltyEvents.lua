--[[
	RoyaltyEvents.lua
	
	Comprehensive royalty system for BitLife-style game.
	Handles all aspects of royal life including:
	- Being born as prince/princess
	- Royal duties and responsibilities
	- Throne inheritance and succession
	- Royal scandals and drama
	- Abdication and exile
	- Royal marriages and alliances
	- State affairs and diplomacy
	
	REQUIRES: Royalty gamepass (ID: 1626378001)
	
	This is a PREMIUM feature - full 1000+ line implementation
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoyaltyEvents = {}

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #8: Helper functions for royalty eligibility
-- ═══════════════════════════════════════════════════════════════════════════════
local function hasRoyaltyGamepass(state)
	return state.Flags and state.Flags.royalty_gamepass == true
end

local function isRoyal(state)
	-- CRITICAL FIX: Must have royalty gamepass AND be royal!
	-- Royalty is PREMIUM content - free users cannot be royalty!
	if not hasRoyaltyGamepass(state) then return false end
	-- Check BOTH is_royal AND is_royalty flags for consistency
	-- Some code uses is_royal, others use is_royalty - both should work!
	return state.Flags and (state.Flags.is_royal == true or state.Flags.is_royalty == true or state.Flags.born_royal == true)
end

local function isMonarch(state)
	if not state.Flags then return false end
	return state.Flags.is_monarch == true or state.Flags.became_monarch == true
		or state.Flags.crowned == true
end

local function isHeirToThrone(state)
	if not state.Flags then return false end
	return state.Flags.heir_to_throne == true or state.Flags.crown_prince == true
		or state.Flags.crown_princess == true
end

local function getRoyalPopularity(state)
	if not state.Flags then return 50 end
	return state.Flags.royal_popularity or 50
end

-- CRITICAL FIX #9: Prevent royal events for non-royals
local function canHaveRoyalEvents(state)
	if not hasRoyaltyGamepass(state) then return false end
	if not isRoyal(state) then return false end
	return true
end

-- CRITICAL FIX #10: Check if player is exiled or abdicated
local function isActiveRoyal(state)
	if not isRoyal(state) then return false end
	if state.Flags and state.Flags.abdicated then return false end
	if state.Flags and state.Flags.exiled then return false end
	return true
end

-- ════════════════════════════════════════════════════════════════════════════
-- ROYAL COUNTRIES AND TITLES
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.RoyalCountries = {
	{
		id = "uk",
		name = "United Kingdom",
		emoji = "🇬🇧",
		palace = "Buckingham Palace",
		currency = "GBP",
		titles = {
			male = { heir = "Prince", monarch = "King" },
			female = { heir = "Princess", monarch = "Queen" },
		},
		traditions = { "Trooping the Colour", "State Opening of Parliament", "Royal Ascot", "Garden Parties" },
		startingWealth = { min = 50000000, max = 500000000 },
	},
	{
		id = "spain",
		name = "Spain",
		emoji = "🇪🇸",
		palace = "Royal Palace of Madrid",
		currency = "EUR",
		titles = {
			male = { heir = "Príncipe", monarch = "Rey" },
			female = { heir = "Princesa", monarch = "Reina" },
		},
		traditions = { "La Pascua Militar", "Día de la Hispanidad", "Easter Celebrations" },
		startingWealth = { min = 30000000, max = 200000000 },
	},
	{
		id = "sweden",
		name = "Sweden",
		emoji = "🇸🇪",
		palace = "Stockholm Palace",
		currency = "SEK",
		titles = {
			male = { heir = "Prins", monarch = "Kung" },
			female = { heir = "Prinsessa", monarch = "Drottning" },
		},
		traditions = { "Nobel Prize Ceremony", "National Day", "Lucia Day" },
		startingWealth = { min = 20000000, max = 150000000 },
	},
	{
		id = "japan",
		name = "Japan",
		emoji = "🇯🇵",
		palace = "Imperial Palace",
		currency = "JPY",
		titles = {
			male = { heir = "Prince", monarch = "Emperor" },
			female = { heir = "Princess", monarch = "Empress" },
		},
		traditions = { "New Year Greeting", "Emperor's Birthday", "Cherry Blossom Viewing" },
		startingWealth = { min = 100000000, max = 800000000 },
	},
	{
		id = "monaco",
		name = "Monaco",
		emoji = "🇲🇨",
		palace = "Prince's Palace",
		currency = "EUR",
		titles = {
			male = { heir = "Prince", monarch = "Sovereign Prince" },
			female = { heir = "Princess", monarch = "Sovereign Princess" },
		},
		traditions = { "Monaco Grand Prix", "Rose Ball", "National Day" },
		startingWealth = { min = 200000000, max = 1000000000 },
	},
	{
		id = "saudi",
		name = "Saudi Arabia",
		emoji = "🇸🇦",
		palace = "Al-Yamamah Palace",
		currency = "SAR",
		titles = {
			male = { heir = "Prince", monarch = "King" },
			female = { heir = "Princess", monarch = "Queen" },
		},
		traditions = { "Eid Celebrations", "Camel Racing", "Falconry" },
		startingWealth = { min = 500000000, max = 5000000000 },
	},
	{
		id = "thailand",
		name = "Thailand",
		emoji = "🇹🇭",
		palace = "Grand Palace",
		currency = "THB",
		titles = {
			male = { heir = "Prince", monarch = "King" },
			female = { heir = "Princess", monarch = "Queen" },
		},
		traditions = { "Royal Ploughing Ceremony", "King's Birthday", "Coronation Day" },
		startingWealth = { min = 100000000, max = 600000000 },
	},
	{
		id = "morocco",
		name = "Morocco",
		emoji = "🇲🇦",
		palace = "Royal Palace of Rabat",
		currency = "MAD",
		titles = {
			male = { heir = "Prince", monarch = "King" },
			female = { heir = "Princess", monarch = "Queen" },
		},
		traditions = { "Throne Day", "Green March", "Youth Day" },
		startingWealth = { min = 80000000, max = 400000000 },
	},
	{
		id = "jordan",
		name = "Jordan",
		emoji = "🇯🇴",
		palace = "Al-Husseiniya Palace",
		currency = "JOD",
		titles = {
			male = { heir = "Prince", monarch = "King" },
			female = { heir = "Princess", monarch = "Queen" },
		},
		traditions = { "Independence Day", "King's Birthday", "Arab Revolt Day" },
		startingWealth = { min = 50000000, max = 300000000 },
	},
	{
		id = "belgium",
		name = "Belgium",
		emoji = "🇧🇪",
		palace = "Royal Palace of Brussels",
		currency = "EUR",
		titles = {
			male = { heir = "Prince", monarch = "King" },
			female = { heir = "Princess", monarch = "Queen" },
		},
		traditions = { "National Day", "King's Feast", "Te Deum" },
		startingWealth = { min = 25000000, max = 180000000 },
	},
	{
		id = "netherlands",
		name = "Netherlands",
		emoji = "🇳🇱",
		palace = "Royal Palace Amsterdam",
		currency = "EUR",
		titles = {
			male = { heir = "Prins", monarch = "Koning" },
			female = { heir = "Prinses", monarch = "Koningin" },
		},
		traditions = { "King's Day", "Prinsjesdag", "Liberation Day" },
		startingWealth = { min = 30000000, max = 200000000 },
	},
	{
		id = "norway",
		name = "Norway",
		emoji = "🇳🇴",
		palace = "Royal Palace Oslo",
		currency = "NOK",
		titles = {
			male = { heir = "Prins", monarch = "Kong" },
			female = { heir = "Prinsesse", monarch = "Dronning" },
		},
		traditions = { "Constitution Day", "Nobel Peace Prize", "Christmas Speech" },
		startingWealth = { min = 25000000, max = 150000000 },
	},
	{
		id = "denmark",
		name = "Denmark",
		emoji = "🇩🇰",
		palace = "Amalienborg Palace",
		currency = "DKK",
		titles = {
			male = { heir = "Prins", monarch = "Konge" },
			female = { heir = "Prinsesse", monarch = "Dronning" },
		},
		traditions = { "Queen's Birthday", "Constitution Day", "New Year's Address" },
		startingWealth = { min = 25000000, max = 150000000 },
	},
}

-- ════════════════════════════════════════════════════════════════════════════
-- ROYAL DUTIES - Things royals must do
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.RoyalDuties = {
	-- CEREMONIAL DUTIES
	{
		id = "state_visit",
		name = "State Visit",
		emoji = "🤝",
		category = "diplomatic",
		description = "Welcome a foreign head of state",
		popularityEffect = { min = 2, max = 8 },
		wealthCost = 50000,
		minAge = 18,
		frequency = "yearly",
	},
	{
		id = "ribbon_cutting",
		name = "Ribbon Cutting Ceremony",
		emoji = "✂️",
		category = "ceremonial",
		description = "Open a new hospital, school, or building",
		popularityEffect = { min = 1, max = 5 },
		wealthCost = 5000,
		minAge = 10,
		frequency = "monthly",
	},
	{
		id = "charity_gala",
		name = "Host Charity Gala",
		emoji = "🎭",
		category = "charity",
		description = "Raise money for a good cause",
		popularityEffect = { min = 3, max = 10 },
		wealthCost = 100000,
		charityCost = 500000,
		minAge = 18,
		frequency = "quarterly",
	},
	{
		id = "military_parade",
		name = "Attend Military Parade",
		emoji = "🎖️",
		category = "military",
		description = "Review the troops and show national pride",
		popularityEffect = { min = 2, max = 6 },
		wealthCost = 10000,
		minAge = 16,
		frequency = "yearly",
	},
	{
		id = "parliament_opening",
		name = "State Opening of Parliament",
		emoji = "🏛️",
		category = "political",
		description = "Give the important royal speech",
		popularityEffect = { min = 1, max = 5 },
		wealthCost = 25000,
		minAge = 21,
		requiresMonarch = true,
		frequency = "yearly",
	},
	{
		id = "diplomatic_reception",
		name = "Welcome Party for Visitors",
		emoji = "🍾",
		category = "diplomatic",
		description = "Host important guests from other countries at the palace",
		popularityEffect = { min = 1, max = 4 },
		wealthCost = 75000,
		minAge = 21,
		frequency = "quarterly",
	},
	{
		id = "hospital_visit",
		name = "Hospital Visit",
		emoji = "🏥",
		category = "charity",
		description = "Visit sick children and wounded veterans",
		popularityEffect = { min = 3, max = 8 },
		wealthCost = 2000,
		minAge = 8,
		frequency = "monthly",
	},
	{
		id = "school_visit",
		name = "School Visit",
		emoji = "🏫",
		category = "education",
		description = "Inspire young students and promote education",
		popularityEffect = { min = 2, max = 6 },
		wealthCost = 3000,
		minAge = 12,
		frequency = "monthly",
	},
	{
		id = "knighting_ceremony",
		name = "Knighting Ceremony",
		emoji = "⚔️",
		category = "ceremonial",
		description = "Award knighthoods to deserving citizens",
		popularityEffect = { min = 2, max = 5 },
		wealthCost = 15000,
		minAge = 21,
		requiresMonarch = true,
		frequency = "quarterly",
	},
	{
		id = "royal_wedding_guest",
		name = "Attend Royal Wedding",
		emoji = "💒",
		category = "social",
		description = "Attend a royal wedding in another country",
		popularityEffect = { min = 1, max = 4 },
		wealthCost = 50000,
		minAge = 16,
		frequency = "rare",
	},
	{
		id = "environmental_campaign",
		name = "Environmental Campaign",
		emoji = "🌍",
		category = "charity",
		description = "Champion environmental causes",
		popularityEffect = { min = 2, max = 7 },
		wealthCost = 200000,
		minAge = 18,
		frequency = "yearly",
	},
	{
		-- CRITICAL FIX: Renamed from sports_event to royal_sports_event for unique ID
		id = "royal_sports_event",
		name = "Sports Event Appearance",
		emoji = "🏆",
		category = "sports",
		description = "Present trophies at major sporting events",
		popularityEffect = { min = 2, max = 5 },
		wealthCost = 10000,
		minAge = 12,
		frequency = "quarterly",
	},
	{
		id = "arts_patronage",
		name = "Arts Patronage Event",
		emoji = "🎨",
		category = "culture",
		description = "Support the arts and attend exhibitions",
		popularityEffect = { min = 1, max = 4 },
		wealthCost = 25000,
		minAge = 16,
		frequency = "monthly",
	},
	{
		id = "religious_ceremony",
		name = "Religious Ceremony",
		emoji = "⛪",
		category = "religious",
		description = "Attend important religious services",
		popularityEffect = { min = 1, max = 3 },
		wealthCost = 5000,
		minAge = 10,
		frequency = "quarterly",
	},
	{
		-- CRITICAL FIX: Renamed from "disaster_relief" to avoid duplicate ID
		id = "royal_disaster_relief_visit",
		name = "Disaster Relief Visit",
		emoji = "🆘",
		category = "emergency",
		description = "Visit areas affected by natural disasters",
		popularityEffect = { min = 5, max = 15 },
		wealthCost = 10000,
		donationAmount = 1000000,
		minAge = 16,
		frequency = "rare",
	},
}

-- ════════════════════════════════════════════════════════════════════════════
-- ROYAL SCANDALS - Bad things that can happen
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.RoyalScandals = {
	{
		id = "secret_vacation",
		name = "Secret Vacation Exposed",
		emoji = "🏖️",
		severity = "medium",
		popularityLoss = { min = 10, max = 25 },
		description = "Tabloids reveal you took a secret vacation while citizens struggle",
		canDeny = true,
		denySuccessChance = 40,
	},
	{
		id = "leaked_photos",
		name = "Unflattering Photos",
		emoji = "📸",
		severity = "high",
		popularityLoss = { min = 15, max = 35 },
		description = "Unflattering photos leaked to the press",
		canSue = true,
		sueSuccessChance = 60,
		suePayout = { min = 500000, max = 5000000 },
	},
	{
		id = "tax_evasion",
		name = "Tax Controversy",
		emoji = "💰",
		severity = "severe",
		popularityLoss = { min = 20, max = 40 },
		description = "Questions raised about royal finances",
		canInvestigate = true,
		investigationCost = 1000000,
	},
	{
		id = "embarrassing_incident",
		name = "Embarrassing Public Moment",
		emoji = "😳",
		severity = "medium",
		popularityLoss = { min = 8, max = 20 },
		description = "Had an embarrassing moment at a public event",
		canApologize = true,
		apologyRecovery = { min = 5, max = 15 },
	},
	{
		id = "political_comment",
		name = "Political Controversy",
		emoji = "🗣️",
		severity = "medium",
		popularityLoss = { min = 10, max = 25 },
		description = "Made controversial political statements",
		canRetract = true,
		retractRecovery = { min = 3, max = 10 },
	},
	{
		id = "servant_abuse",
		name = "Staff Mistreatment Claims",
		emoji = "😠",
		severity = "high",
		popularityLoss = { min = 15, max = 35 },
		description = "Former staff claim mistreatment",
		canSettle = true,
		settlementCost = { min = 500000, max = 2000000 },
	},
	{
		id = "racist_remark",
		name = "Racist Remark Scandal",
		emoji = "🤬",
		severity = "severe",
		popularityLoss = { min = 25, max = 50 },
		description = "Accused of making racist comments",
		canApologize = true,
		apologyRecovery = { min = 5, max = 15 },
		requiresRehab = true,
	},
	{
		id = "nazi_costume",
		name = "Offensive Costume",
		emoji = "👔",
		severity = "severe",
		popularityLoss = { min = 20, max = 45 },
		description = "Photographed wearing offensive costume",
		canApologize = true,
		apologyRecovery = { min = 3, max = 10 },
	},
	{
		id = "wedding_crash",
		name = "Wedding Drama",
		emoji = "💒",
		severity = "low",
		popularityLoss = { min = 3, max = 10 },
		description = "Minor incident at a royal wedding",
		autoRecover = true,
		recoveryTime = 2,
	},
	{
		id = "family_feud",
		name = "Family Feud Goes Public",
		emoji = "👨‍👩‍👧‍👦",
		severity = "high",
		popularityLoss = { min = 10, max = 30 },
		description = "Internal family disputes leaked to media",
		canReconcile = true,
		reconcileChance = 50,
	},
	{
		id = "hunting_controversy",
		name = "Hunting Controversy",
		emoji = "🦌",
		severity = "medium",
		popularityLoss = { min = 8, max = 20 },
		description = "Criticized for hunting endangered animals",
		canDonate = true,
		donationAmount = 500000,
		donationRecovery = { min = 5, max = 12 },
	},
	{
		id = "extravagant_spending",
		name = "Extravagant Spending",
		emoji = "💎",
		severity = "medium",
		popularityLoss = { min = 5, max = 15 },
		description = "Criticized for lavish spending during economic hardship",
		canDonate = true,
		donationAmount = 1000000,
		donationRecovery = { min = 3, max = 8 },
	},
}

-- ════════════════════════════════════════════════════════════════════════════
-- ROYAL LIFE EVENTS - Major life milestones for royals
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.LifeEvents = {
	-- BIRTH AND CHILDHOOD
	-- CRITICAL FIX #288: Added oneTime to birth announcement
	{
		id = "royal_birth_announcement",
		title = "👶 Royal Birth Announcement",
		emoji = "👶",
		text = "The kingdom celebrates your birth! Crowds gather outside the palace, bells ring across the land, and congratulations pour in from around the world.",
		question = "How do you feel about your royal destiny?",
		minAge = 0,
		maxAge = 0,
		isRoyalOnly = true,
		isBirthEvent = true,
		oneTime = true,
		maxOccurrences = 1,
		priority = "critical",
		-- CRITICAL FIX: Eligibility function to block non-royals!
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Born to rule! (Embrace destiny)",
				effects = { Happiness = 10 },
				setFlags = { embraced_royalty = true, confident_royal = true },
				feed = "You were born to wear the crown!",
			},
			{
				text = "It's just a title... (Humble)",
				effects = { Happiness = 5, Smarts = 3 },
				setFlags = { humble_royal = true },
				feed = "You were born with a humble spirit.",
			},
		},
	},
	-- CRITICAL FIX #286: Added oneTime to christening event
	{
		id = "royal_christening",
		title = "⛪ Royal Christening",
		emoji = "⛪",
		text = "Your christening ceremony is held at the Royal Chapel. World leaders and foreign royalty attend this grand occasion.",
		question = "The ceremony proceeds smoothly...",
		minAge = 0,
		maxAge = 1,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { christened = true } },
		-- CRITICAL FIX: Eligibility function to block non-royals!
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Sleep through the whole thing",
				effects = { Happiness = 5 },
				setFlags = { peaceful_baby = true, christened = true },
				feed = "You slept peacefully through your christening.",
			},
			{
				text = "Cry during the ceremony",
				effects = { Happiness = -2 },
				setFlags = { fussy_baby = true, christened = true },
				feed = "Your cries echoed through the chapel!",
			},
		},
	},
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-1: Royal first steps in the palace!
	-- Age 1 event - replaces normal first_steps for royalty
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_first_steps",
		title = "👑 Royal First Steps",
		emoji = "👶",
		text = "In the grand halls of the palace, you take your very first steps! Royal nannies and palace staff gasp in delight as you wobble across the ornate carpet. The Queen Mother herself witnesses this momentous occasion!",
		question = "How do you take your first royal steps?",
		minAge = 0,
		maxAge = 1,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		priority = "high",
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Walk towards the golden throne",
				effects = { Happiness = 10 },
				setFlags = { royal_first_steps = true, destined_ruler = true },
				feed = "👑 You walked straight towards the throne! A born ruler!",
			},
			{
				text = "Toddle to your royal nanny",
				effects = { Happiness = 8 },
				setFlags = { royal_first_steps = true, affectionate_royal = true },
				feed = "👑 You walked to your loving nanny. The palace staff adored you!",
			},
			{
				text = "Fall gracefully on the royal carpet",
				effects = { Happiness = 5 },
				setFlags = { royal_first_steps = true, determined_spirit = true },
				feed = "👑 You fell, but got right back up! True royal determination!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-2: Royal potty training with nannies!
	-- Age 2 event - replaces normal potty_training for royalty
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_potty_training",
		title = "👑 Royal Potty Milestone",
		emoji = "🚽",
		text = "Your team of royal nannies has been working with you on a very important milestone - using the royal potty! Even a prince or princess must learn this skill. The palace nursery has a special gold-trimmed training seat just for you!",
		question = "How does your royal potty training go?",
		minAge = 1,
		maxAge = 2,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Master it quickly like a true royal",
				effects = { Happiness = 8, Smarts = 3 },
				setFlags = { royal_potty_trained = true, quick_learner = true, potty_trained = true },
				feed = "👑 You mastered this milestone with royal grace! The nannies are impressed!",
			},
			{
				text = "Take your time - royalty isn't rushed",
				effects = { Happiness = 5 },
				setFlags = { royal_potty_trained = true, patient_royal = true, potty_trained = true },
				feed = "👑 In your own royal time, you achieved this milestone!",
			},
			{
				text = "Have a few royal accidents",
				effects = { Happiness = 2 },
				setFlags = { royal_potty_trained = true, potty_trained = true },
				feed = "👑 Even royals have accidents! The palace laundry understands.",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-3: Royal learning to read with private tutors!
	-- Age 3-4 event - replaces normal learning_to_read for royalty
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_learning_to_read",
		title = "👑 Royal Reading Lessons",
		emoji = "📚",
		text = "Your private teacher, a famous expert, starts teaching you to read in the palace library. Surrounded by old royal books and special first-edition stories, you begin learning to read. Reading is very important for someone who might rule the kingdom one day!",
		question = "How do your royal reading lessons progress?",
		minAge = 3,
		maxAge = 4,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		priority = "high",
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Read ahead of schedule - natural scholar!",
				effects = { Smarts = 10, Happiness = 8 },
				setFlags = { royal_reader = true, can_read = true, advanced_reader = true, scholarly_royal = true },
				feed = "👑 You're reading above your age level! Your tutors are amazed!",
			},
			{
				text = "Learn at a steady royal pace",
				effects = { Smarts = 6, Happiness = 5 },
				setFlags = { royal_reader = true, can_read = true },
				feed = "👑 You're progressing well with your reading. The library awaits!",
			},
			{
				text = "Prefer picture books about royal history",
				effects = { Smarts = 4, Happiness = 7 },
				setFlags = { royal_reader = true, can_read = true, history_buff = true },
				feed = "👑 You love the pictures of your royal ancestors! Reading will come!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-4: Royal losing tooth - fancy tooth fairy!
	-- Age 5-6 event - replaces normal losing_tooth for royalty
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_losing_tooth",
		title = "👑 Royal Tooth Fairy Visit",
		emoji = "🦷",
		text = "Your first baby tooth has fallen out! In the palace, this is a special occasion. Tradition says the Royal Tooth Fairy visits young royals and leaves something truly special under the silk pillow. The palace staff is buzzing with excitement!",
		question = "What do you do with your royal baby tooth?",
		minAge = 5,
		maxAge = 6,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Place it in the royal tooth box",
				effects = { Happiness = 10, Money = 500 },
				setFlags = { royal_tooth_lost = true, follows_tradition = true },
				feed = "👑 The Royal Tooth Fairy left you a golden coin worth $500!",
			},
			{
				text = "Keep it as a royal keepsake",
				effects = { Happiness = 7 },
				setFlags = { royal_tooth_lost = true, sentimental_royal = true },
				feed = "👑 You added it to your collection of precious memories!",
			},
			{
				text = "Show it off to palace visitors",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 3, favor = 2 },
				setFlags = { royal_tooth_lost = true, sociable_royal = true },
				feed = "👑 Everyone thought your gap-toothed royal smile was adorable!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-5: Royal learning to ride (pony first!)
	-- Age 5-6 event - replaces normal learned_bike for royalty
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_first_bike",
		title = "👑 Royal Cycling Lessons",
		emoji = "🚲",
		text = "In the palace gardens, your personal instructor teaches you to ride a beautiful custom bicycle. The palace grounds provide the perfect setting - no cars, no strangers, just manicured paths and cheering staff. Your bike even has the royal crest!",
		question = "How do you approach learning to ride?",
		minAge = 5,
		maxAge = 7,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Take to it naturally - born athlete!",
				effects = { Happiness = 10, Health = 5 },
				setFlags = { royal_cyclist = true, bike_rider = true, athletic_royal = true },
				feed = "👑 You rode through the palace gardens like the wind! Natural talent!",
			},
			{
				text = "Learn carefully with royal patience",
				effects = { Happiness = 6, Smarts = 3 },
				setFlags = { royal_cyclist = true, bike_rider = true, cautious_royal = true },
				feed = "👑 With patience befitting royalty, you mastered the bicycle!",
			},
			{
				text = "Fall a few times but never give up",
				effects = { Happiness = 5, Health = -2 },
				setFlags = { royal_cyclist = true, bike_rider = true, determined_royal = true },
				feed = "👑 Even royals fall! But you showed true determination!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-6: Royal passion discovery
	-- Age 6-7 event - replaces normal discovered_passion for royalty
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_passion_discovery",
		title = "👑 Royal Passion Emerges",
		emoji = "⭐",
		text = "Your tutors and the palace staff have noticed you have a special interest! As a young royal, your passions will be nurtured with the finest resources. What captures your royal imagination?",
		question = "What is your royal passion?",
		minAge = 6,
		maxAge = 8,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Equestrian sports - horses are magnificent!",
				effects = { Happiness = 10, Health = 5 },
				setFlags = { discovered_passion = true, equestrian_passion = true, loves_horses = true },
				feed = "👑 Your love of horses is very royal! Polo lessons await!",
			},
			{
				text = "Arts and culture - music, painting, theatre!",
				effects = { Happiness = 8, Smarts = 5 },
				setFlags = { discovered_passion = true, artistic_royal = true, patron_of_arts = true },
				feed = "👑 You'll be a great patron of the arts! The finest teachers are summoned!",
			},
			{
				text = "Sciences and discovery - how things work!",
				effects = { Smarts = 12, Happiness = 5 },
				setFlags = { discovered_passion = true, scientific_royal = true, curious_mind = true },
				feed = "👑 A scientific royal! The palace laboratory will be your playground!",
			},
			{
				text = "Sports and athletics - competition excites me!",
				effects = { Health = 10, Happiness = 8 },
				setFlags = { discovered_passion = true, athletic_royal = true, competitive_spirit = true },
				feed = "👑 An athletic royal! Personal trainers from around the world await!",
			},
			{
				text = "Charity work - helping people matters!",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { discovered_passion = true, charitable_royal = true, loves_charity = true },
				feed = "👑 Your compassionate heart will make you a beloved royal!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-7: Royal nursery adventures (age 0-1)
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_nursery_life",
		title = "👑 Royal Nursery Days",
		emoji = "🍼",
		text = "Life in the royal nursery is very special! You have nannies taking care of you all the time, the fanciest toys, and important visitors from other countries who all want to see the adorable little prince or princess!",
		question = "How do you spend your days in the royal nursery?",
		minAge = 0,
		maxAge = 1,
		isRoyalOnly = true,
		oneTime = true,
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Play with expensive royal toys",
				effects = { Happiness = 8 },
				setFlags = { pampered_royal = true },
				feed = "👑 Your toys are fit for a future king or queen!",
			},
			{
				text = "Charm all the palace visitors",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 5, favor = 3 },
				setFlags = { charming_baby = true },
				feed = "👑 Everyone who visits the nursery falls in love with you!",
			},
			{
				text = "Cry at the worst possible times during important visits",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = -2, favor = 1 },
				setFlags = { fussy_royal_baby = true },
				feed = "👑 You interrupted an important meeting with your cries! Babies will be babies.",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-8: Royal toddler tantrums (age 2-3)
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_toddler_tantrum",
		title = "👑 Royal Tantrum",
		emoji = "😤",
		text = "Even royal toddlers have tantrums! You want something and you want it NOW. The palace nannies exchange worried glances as you start to fuss. A prince/princess throwing a fit could make the papers!",
		question = "How do you handle your royal frustration?",
		minAge = 2,
		maxAge = 3,
		isRoyalOnly = true,
		oneTime = true,
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Throw a magnificent royal tantrum",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = -3, favor = 1 },
				setFlags = { royal_tantrum = true, strong_willed = true },
				feed = "👑 The palace echoed with your royal displeasure! Nannies scrambled!",
			},
			{
				text = "Pout regally but maintain composure",
				effects = { Happiness = 5, Smarts = 2 },
				setFlags = { dignified_even_young = true },
				feed = "👑 Even at this age, you showed royal restraint. Impressive!",
			},
			{
				text = "Get distracted by a shiny crown",
				effects = { Happiness = 7 },
				setFlags = { easily_pleased = true, loves_crowns = true },
				feed = "👑 The sparkly crown made everything better! Crisis averted!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-9: Royal palace exploration (age 3-4)
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_palace_exploration",
		title = "👑 Exploring the Palace",
		emoji = "🏰",
		text = "The palace is HUGE and full of wonders! Today you managed to slip away from your nanny and explore the grand halls. Secret passages, ancient armor, forbidden rooms - so much to discover!",
		question = "What do you discover in your royal exploration?",
		minAge = 3,
		maxAge = 5,
		isRoyalOnly = true,
		oneTime = true,
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Find a secret passage!",
				effects = { Happiness = 12, Smarts = 3 },
				setFlags = { found_secret_passage = true, adventurous_royal = true },
				feed = "👑 You discovered a secret passage in the palace! Your own private shortcut!",
			},
			{
				text = "Visit the royal kitchens for snacks",
				effects = { Happiness = 10, Health = 2 },
				setFlags = { kitchen_friend = true, loves_food = true },
				feed = "👑 The royal chefs spoiled you with treats! You're always welcome in the kitchens now!",
			},
			{
				text = "Get lost and cause a palace-wide search",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 2, favor = 2 },
				setFlags = { caused_panic = true, adventurous_royal = true },
				feed = "👑 The palace guard searched everywhere! You were found napping in the throne room!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-BABY-10: Royal media attention (age 4-5)
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_media_debut",
		title = "👑 Media Fascination",
		emoji = "📷",
		text = "The media is OBSESSED with you! Photographers camp outside the palace gates hoping for a glimpse of the young royal. Magazines want to write about your every move. You're a tiny celebrity!",
		question = "How do you handle the media attention?",
		minAge = 4,
		maxAge = 6,
		isRoyalOnly = true,
		oneTime = true,
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Wave and smile - you love the cameras!",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 8, favor = 4 },
				setFlags = { media_darling = true, photogenic = true },
				feed = "👑 Your photos go viral! The public adores you!",
			},
			{
				text = "Hide from the cameras - it's scary!",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = 2, favor = 2 },
				setFlags = { camera_shy = true, private_royal = true },
				feed = "👑 Your shyness makes the media want pictures even more!",
			},
			{
				text = "Make silly faces at the paparazzi",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 5, favor = 3 },
				setFlags = { playful_with_media = true, funny_royal = true },
				feed = "👑 Your silly face became a meme! The internet thinks you're hilarious!",
			},
		},
	},
	
	-- CRITICAL FIX #289: Added oneTime to first public appearance
	{
		id = "first_public_appearance",
		title = "📸 First Public Appearance",
		emoji = "📸",
		-- CRITICAL FIX #102/#109: Use {{AGE}} placeholder instead of %d for dynamic text
		text = "At {{AGE}} years old, you make your first official public appearance. The world's media captures every moment as you wave to the crowds.",
		minAge = 3,
		maxAge = 5,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { first_appearance_done = true } },
		-- CRITICAL FIX: Block non-royals!
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Wave enthusiastically to the crowd",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { natural_public_speaker = true, first_appearance_done = true },
				feed = "The crowd loved your enthusiastic wave!",
			},
			{
				text = "Hide behind your parent shyly",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = 2, favor = 2 },
				setFlags = { shy_royal = true, first_appearance_done = true },
				feed = "You were adorably shy at your first appearance.",
			},
		{
			text = "Make a funny face at the cameras",
			effects = { Happiness = 10 },
			royaltyEffect = { popularity = 3, scandals = 0, favor = 3 },
			setFlags = { first_appearance_done = true, playful_royal = true },
			feed = "Your funny face became a viral meme!",
		},
		},
	},
	-- CRITICAL FIX #287: Added oneTime to royal education choice
	{
		id = "royal_education_choice",
		title = "🎓 Royal Education",
		emoji = "🎓",
		text = "It's time to decide your education. Will you attend the prestigious royal academies or break tradition?",
		minAge = 6,
		maxAge = 8,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { elite_education = true, palace_tutors = true, normal_school = true } },
		-- CRITICAL FIX: Block non-royals!
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Attend Eton/exclusive boarding school",
				effects = { Smarts = 10, Happiness = -5 },
				setFlags = { elite_education = true, boarding_school = true },
				feed = "You enrolled at the most prestigious boarding school.",
			},
			{
				text = "Private tutors at the palace",
				effects = { Smarts = 8, Happiness = 5 },
				setFlags = { palace_educated = true, home_schooled = true },
				feed = "World-class tutors came to teach you at the palace.",
			},
			{
				text = "Public school (break tradition)",
				effects = { Smarts = 5, Happiness = 8 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { public_school_royal = true, common_touch = true },
				feed = "You made history by attending public school!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #106/#118: ROYAL CHILDHOOD EVENTS (Ages 8-12)
	-- These events fill the gap between royal education and coming of age
	-- Without these, royal players had NO royal events from age 8 to 18!
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_playmate",
		title = "👑 Royal Playmates",
		emoji = "👑",
		text = "As a young royal, you're surrounded by children from noble families. Who do you want to be friends with?",
		-- CRITICAL FIX #40: Eligibility check for royal events
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		minAge = 8,
		maxAge = 12,
		isRoyalOnly = true,
		cooldown = 3,
		choices = {
			{
				text = "Play with the Duke's children",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 3, favor = 2 },
				setFlags = { noble_friends = true },
				feed = "You made friends with other noble children.",
			},
			{
				text = "Sneak out to play with commoner kids",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 5, favor = 3 },
				setFlags = { commoner_friends = true, adventurous_royal = true },
				feed = "You had the best day playing with regular kids!",
			},
			{
				text = "Focus on your royal studies instead",
				effects = { Smarts = 8, Happiness = -3 },
				setFlags = { studious_royal = true },
				feed = "You chose education over play. Very princely.",
			},
		},
	},
	{
		id = "royal_pony_lesson",
		title = "🐴 Royal Horse Riding",
		emoji = "🐴",
		text = "Every royal must learn to ride! Your riding instructor says you're ready for the stables.",
		minAge = 8,
		maxAge = 12,
		isRoyalOnly = true,
		oneTime = true,
		-- CRITICAL FIX #41: Eligibility check for royal horse riding
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Mount up and ride like the wind!",
				effects = { Happiness = 10, Health = 5 },
				royaltyEffect = { popularity = 5, favor = 3 },
				setFlags = { horse_rider = true, equestrian = true },
				feed = "You're a natural in the saddle!",
			},
			{
				text = "Approach the horse cautiously",
				effects = { Happiness = 5, Smarts = 3 },
				setFlags = { horse_rider = true, cautious = true },
				feed = "You learned to ride slowly but safely.",
			},
			{
				text = "Fall off but get back on",
				effects = { Happiness = 3, Health = -5 },
				setFlags = { horse_rider = true, resilient = true },
				feed = "You fell but showed true royal determination!",
			},
		},
	},
	{
		id = "royal_christmas_speech",
		title = "🎄 Christmas at the Palace",
		emoji = "🎄",
		-- CRITICAL FIX: Added text variations to prevent spam feeling
		textVariants = {
			"Christmas is a magical time at the palace! The nation watches as your family celebrates.",
			"The palace is decorated beautifully for the holidays. Lights twinkle everywhere and carol singers perform in the halls.",
			"It's Christmas morning! Presents, family time, and royal traditions await.",
			"The annual Christmas celebration at the palace is in full swing. Important guests, family, and festive cheer!",
			"Snow blankets the palace grounds as Christmas arrives. The whole kingdom feels the holiday spirit.",
		},
		text = "Christmas is a magical time at the palace! The nation watches as your family celebrates.",
		minAge = 6,
		maxAge = 14,
		isRoyalOnly = true,
		cooldown = 5, -- CRITICAL FIX: Increased from 2 to 5 to prevent spam
		-- CRITICAL FIX #42: Eligibility for Christmas events
		eligibility = function(state) return isActiveRoyal(state) end,
		choices = {
			{
				text = "Wave to the crowds from the balcony",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 5, favor = 3 },
				feed = "The crowds loved seeing you!",
			},
			{
				text = "Help give out gifts to charity children",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 8, favor = 4 },
				setFlags = { charitable_spirit = true },
				feed = "Your kindness touched many hearts.",
			},
			{
				text = "Stay inside with family",
				effects = { Happiness = 8 },
				feed = "A quiet family Christmas. Perfect.",
			},
		},
	},
	{
		id = "royal_tutor_problem",
		title = "📖 Trouble with Tutors",
		emoji = "📖",
		text = "Your private tutor is being particularly strict today. Latin verbs, French etiquette, mathematics...",
		minAge = 8,
		maxAge = 14,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		-- CRITICAL FIX #43: Eligibility for tutor events
		eligibility = function(state) return isActiveRoyal(state) end,
		choices = {
			{
				text = "Study hard and impress them",
				effects = { Smarts = 8, Happiness = -2 },
				royaltyEffect = { popularity = 2, favor = 2 },
				setFlags = { excellent_student = true },
				feed = "Your tutor praised your dedication!",
			},
			{
				text = "Pull a prank on the tutor",
				effects = { Happiness = 8, Smarts = -2 },
				royaltyEffect = { popularity = -3, favor = 1 },
				setFlags = { prankster = true },
				feed = "The tutor was NOT amused... but the staff laughed!",
			},
			{
				text = "Pretend to be sick to skip lessons",
				effects = { Happiness = 5 },
				setFlags = { plays_sick = true },
				feed = "You escaped lessons for the day!",
			},
		},
	},
	{
		id = "royal_summer_vacation",
		title = "🏰 Royal Summer Holiday",
		emoji = "🏰",
		text = "Summer vacation! Where will the royal family spend the holidays?",
		minAge = 6,
		maxAge = 16,
		isRoyalOnly = true,
		cooldown = 3,
		-- CRITICAL FIX #44: Eligibility for summer vacation events
		eligibility = function(state) return isActiveRoyal(state) end,
		choices = {
			{
				text = "The countryside estate",
				effects = { Happiness = 8, Health = 5 },
				feed = "A peaceful summer in the countryside.",
			},
			{
				text = "The royal yacht",
				effects = { Happiness = 10 },
				feed = "Sailing the Mediterranean in style!",
			},
			{
				text = "Visit other royals abroad",
				effects = { Happiness = 6, Smarts = 5 },
				royaltyEffect = { popularity = 5, favor = 4 },
				setFlags = { well_traveled_royal = true },
				feed = "You made connections with foreign royals.",
			},
			{
				text = "Stay at the palace (boring!)",
				effects = { Happiness = -3, Smarts = 3 },
				feed = "A long, quiet summer at the palace...",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #119: ROYAL TEEN EVENTS (Ages 13-17)
	-- These events keep the royal experience alive during teenage years
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_school_life",
		title = "🏫 Royal School Life",
		emoji = "🏫",
		text = "Life at your exclusive boarding school is full of privilege... and pressure.",
		minAge = 13,
		maxAge = 17,
		isRoyalOnly = true,
		requiresFlags = { in_boarding_school = true },
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		-- CRITICAL FIX #45: Eligibility for school events
		eligibility = function(state) return isActiveRoyal(state) end,
		choices = {
			{
				text = "Excel at academics",
				effects = { Smarts = 8, Happiness = 3 },
				royaltyEffect = { popularity = 3, favor = 2 },
				setFlags = { top_student = true },
				feed = "Your grades are the talk of the school!",
			},
			{
				text = "Become captain of a sports team",
				effects = { Health = 8, Happiness = 8 },
				royaltyEffect = { popularity = 5, favor = 3 },
				setFlags = { sports_captain = true },
				feed = "You led your team with royal spirit!",
			},
			{
				text = "Focus on making influential friends",
				effects = { Happiness = 6 },
				royaltyEffect = { popularity = 3, favor = 2 },
				setFlags = { social_climber = true },
				feed = "You built connections that will last a lifetime.",
			},
			{
				text = "Stay low-key and avoid attention",
				effects = { Happiness = 4, Smarts = 2 },
				setFlags = { modest_royal = true },
				feed = "You tried to be just another student.",
			},
		},
	},
	{
		id = "royal_teen_scandal",
		title = "📱 Caught on Camera!",
		emoji = "📱",
		text = "Someone snapped a photo of you at a party. The tabloids are going crazy!",
		minAge = 15,
		maxAge = 19,
		isRoyalOnly = true,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		-- CRITICAL FIX #46: Eligibility for teen scandal events
		eligibility = function(state) return isActiveRoyal(state) end,
		choices = {
			{
				text = "Apologize publicly",
				effects = { Happiness = -5 },
				royaltyEffect = { popularity = -5, scandals = 1 },
				setFlags = { apologized_scandal = true },
				feed = "You apologized. The scandal will blow over.",
			},
			{
				text = "Deny everything",
				effects = { Happiness = -3 },
				royaltyEffect = { popularity = -10, scandals = 1 },
				setFlags = { denied_scandal = true },
				feed = "Your denial only made things worse...",
			},
			{
				text = "Own it with confidence",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 5, scandals = 1 },
				setFlags = { owned_scandal = true, rebel_royal = true },
				feed = "You turned the scandal into a personality win!",
			},
		},
	},
	{
		id = "royal_charity_work",
		title = "❤️ First Charity Patron",
		emoji = "❤️",
		text = "You're old enough to become patron of a charity. Which cause speaks to you?",
		minAge = 14,
		maxAge = 18,
		isRoyalOnly = true,
		oneTime = true,
		-- CRITICAL FIX #47: Eligibility for charity patron events
		eligibility = function(state) return isActiveRoyal(state) end,
		choices = {
			{
				text = "Children's hospital",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { charity_patron = true, helps_children = true },
				feed = "You became patron of a children's hospital.",
			},
			{
				text = "Environmental conservation",
				effects = { Happiness = 8, Smarts = 3 },
				royaltyEffect = { popularity = 8, favor = 4 },
				setFlags = { charity_patron = true, environmentalist = true },
				feed = "You're fighting for the planet!",
			},
			{
				text = "Mental health awareness",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 12, favor = 6 },
				setFlags = { charity_patron = true, mental_health_advocate = true },
				feed = "Your openness about mental health inspired many.",
			},
			{
				text = "Arts and culture",
				effects = { Happiness = 6, Smarts = 5 },
				royaltyEffect = { popularity = 6, favor = 3 },
				setFlags = { charity_patron = true, arts_supporter = true },
				feed = "You became a patron of the arts.",
			},
		},
	},
	{
		id = "royal_first_interview",
		title = "🎤 Your First Interview",
		emoji = "🎤",
		text = "A major news outlet wants your first-ever solo interview. The world wants to know: who is the young royal?",
		minAge = 16,
		maxAge = 20,
		isRoyalOnly = true,
		oneTime = true,
		isMilestone = true,
		-- CRITICAL FIX #48: Eligibility for interview events
		eligibility = function(state) return isActiveRoyal(state) end,
		choices = {
			{
				text = "Be polished and professional",
				effects = { Smarts = 5, Happiness = 5 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { first_interview = true, professional_image = true },
				feed = "You came across as mature beyond your years.",
			},
			{
				text = "Be yourself - relatable and honest",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 15, favor = 8 },
				setFlags = { first_interview = true, peoples_royal = true },
				feed = "The public fell in love with your authenticity!",
			},
			{
				text = "Refuse the interview",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = -5, favor = 1 },
				setFlags = { avoids_media = true },
				feed = "You value your privacy. Fair enough.",
			},
		},
	},
	{
		id = "royal_gap_year_decision",
		title = "✈️ Gap Year Plans",
		emoji = "✈️",
		text = "Many royals take a gap year before university. What are your plans?",
		minAge = 17,
		maxAge = 19,
		isRoyalOnly = true,
		oneTime = true,
		choices = {
			{
				text = "Charity work in Africa",
				effects = { Happiness = 10, Health = 3 },
				royaltyEffect = { popularity = 15, favor = 8 },
				setFlags = { gap_year = true, charity_gap_year = true },
				feed = "Your humanitarian gap year made headlines!",
			},
			{
				text = "Travel the world incognito",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 5, favor = 3 },
				setFlags = { gap_year = true, world_traveler = true },
				feed = "You experienced the world like a normal person!",
			},
			{
				text = "Military training",
				effects = { Health = 10, Happiness = 3 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { gap_year = true, military_training = true },
				feed = "You started your military training early.",
			},
			{
				text = "Go straight to university",
				effects = { Smarts = 8 },
				setFlags = { no_gap_year = true },
				feed = "No time to waste - education first!",
			},
		},
	},
	-- CRITICAL FIX #292: Added oneTime to coming of age (only happens once at 18)
	{
		id = "coming_of_age",
		title = "🎂 Royal Coming of Age",
		emoji = "🎂",
		text = "You've reached the age of majority! A grand celebration is held in your honor. You now have official royal duties.",
		minAge = 18,
		maxAge = 18,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		maxOccurrences = 1,
		priority = "critical",
		conditions = { blockedFlags = { came_of_age = true } },
		-- CRITICAL FIX: Block non-royals!
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Embrace your new responsibilities",
				effects = { Happiness = 5, Smarts = 5 },
				royaltyEffect = { popularity = 10, favor = 10 },
				setFlags = { dutiful_royal = true, came_of_age = true },
				feed = "You embraced your royal duties with grace.",
			},
			{
				text = "Party like there's no tomorrow",
				effects = { Happiness = 15, Health = -5 },
				royaltyEffect = { popularity = -5, favor = 2 },
				setFlags = { party_royal = true, came_of_age = true },
				feed = "Your coming-of-age party was legendary!",
			},
			{
				text = "Give a speech about your vision for the future",
				effects = { Happiness = 5, Smarts = 8 },
				royaltyEffect = { popularity = 15, favor = 8 },
				setFlags = { visionary_royal = true, public_speaker = true, came_of_age = true },
				feed = "Your speech inspired the nation!",
			},
		},
	},
	-- CRITICAL FIX #293: Added oneTime to military service
	-- CRITICAL FIX: Actually enlist the player in military job!
	-- User complaint: "for royal military service ensure it actually puts u in"
	{
		id = "military_service",
		title = "🎖️ Royal Military Service",
		emoji = "🎖️",
		text = "Following royal tradition, you're expected to serve in the military. This will be your first taste of discipline and duty.",
		minAge = 18,
		maxAge = 25,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { military_service = true, declined_service = true } },
		-- CRITICAL FIX: Block non-royals!
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "🪖 Join the Army",
				effects = { Health = 10, Happiness = 5 },
				royaltyEffect = { popularity = 8, favor = 10 },
				setFlags = { military_service = true, army_veteran = true, is_military = true, in_military = true, soldier = true },
				feed = "You proudly serve in the Royal Army!",
				onResolve = function(state)
					-- CRITICAL FIX: Actually give them a military job!
					state.Flags = state.Flags or {}
					state.Flags.military_service = true
					state.Flags.is_military = true
					state.Flags.in_military = true
					state.Flags.military = true
					state.Flags.soldier = true
					state.Flags.army_royal = true
					state.Flags.military_branch = "Royal Army"
					state.Flags.employed = true
					state.Flags.has_job = true
					state.Flags.basic_training_complete = true
					state.Flags.active_duty = true
					
					-- Create the military job
					state.CurrentJob = {
						id = "royal_army_officer",
						name = "Royal Army Officer",
						title = "Lieutenant (Royal Commission)",
						company = "Royal Army",
						emoji = "🪖",
						salary = 55000,
						category = "military"
					}
					
					if state.AddFeed then
						state:AddFeed("🪖 You've been commissioned as a Lieutenant in the Royal Army! Your military career begins.")
					end
				end,
			},
			{
				text = "⚓ Join the Navy",
				effects = { Health = 8, Smarts = 5 },
				royaltyEffect = { popularity = 8, favor = 10 },
				setFlags = { military_service = true, navy_veteran = true, is_military = true, in_military = true },
				feed = "You serve honorably in the Royal Navy!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.military_service = true
					state.Flags.is_military = true
					state.Flags.in_military = true
					state.Flags.military = true
					state.Flags.navy_royal = true
					state.Flags.military_branch = "Royal Navy"
					state.Flags.employed = true
					state.Flags.has_job = true
					state.Flags.basic_training_complete = true
					state.Flags.active_duty = true
					
					state.CurrentJob = {
						id = "royal_navy_officer",
						name = "Royal Navy Officer",
						title = "Sub-Lieutenant (Royal Commission)",
						company = "Royal Navy",
						emoji = "⚓",
						salary = 55000,
						category = "military"
					}
					
					if state.AddFeed then
						state:AddFeed("⚓ You've been commissioned as a Sub-Lieutenant in the Royal Navy! Life at sea awaits.")
					end
				end,
			},
			{
				text = "✈️ Join the Air Force (become a pilot)",
				effects = { Health = 5, Smarts = 8, Happiness = 10 },
				royaltyEffect = { popularity = 10, favor = 10 },
				setFlags = { military_service = true, pilot = true, air_force_veteran = true, is_military = true, in_military = true },
				feed = "You've earned your wings as a Royal Air Force pilot!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.military_service = true
					state.Flags.is_military = true
					state.Flags.in_military = true
					state.Flags.military = true
					state.Flags.pilot = true
					state.Flags.pilot_royal = true
					state.Flags.military_branch = "Royal Air Force"
					state.Flags.employed = true
					state.Flags.has_job = true
					state.Flags.basic_training_complete = true
					state.Flags.active_duty = true
					
					state.CurrentJob = {
						id = "royal_raf_pilot",
						name = "RAF Pilot",
						title = "Flying Officer (Royal Commission)",
						company = "Royal Air Force",
						emoji = "✈️",
						salary = 65000,
						category = "military"
					}
					
					if state.AddFeed then
						state:AddFeed("✈️ You've earned your wings! Flying Officer in the Royal Air Force. The sky is yours!")
					end
				end,
			},
			{
				text = "❌ Decline military service",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = -15, favor = -5 },
				setFlags = { declined_service = true, avoided_military = true },
				feed = "You broke tradition by declining military service.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.declined_service = true
					state.Flags.avoided_military = true
					if state.AddFeed then
						state:AddFeed("❌ You declined military service. The press isn't pleased with your decision.")
					end
				end,
			},
		},
	},
	-- CRITICAL FIX #294: Added oneTime to first solo engagement
	{
		id = "first_solo_engagement",
		title = "✨ First Solo Engagement",
		emoji = "✨",
		text = "Today marks your first solo royal engagement! You'll represent the crown without your parents' guidance.",
		minAge = 18,
		maxAge = 22,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { solo_success = true, learned_from_mistake = true, public_disaster = true } },
		-- CRITICAL FIX: Block non-royals!
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{
				text = "Nail it with charm and grace",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 12, favor = 8 },
				setFlags = { solo_success = true },
				feed = "Your first solo engagement was a resounding success!",
			},
			{
				text = "Make a small mistake but recover",
				effects = { Happiness = 3, Smarts = 3 },
				royaltyEffect = { popularity = 5, favor = 4 },
				setFlags = { learned_from_mistake = true },
				feed = "A minor gaffe, but you handled it with grace.",
			},
			{
				text = "Totally mess it up",
				effects = { Happiness = -10 },
				royaltyEffect = { popularity = -10, favor = -3 },
				setFlags = { engagement_disaster = true },
				feed = "Your first solo engagement was... memorable for the wrong reasons.",
			},
		},
	},
	
	-- ROMANCE AND MARRIAGE
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-VARS: Added text variations for variety!
	-- User complaint: "royalty events need more variations"
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_courtship",
		title = "💕 Royal Romance",
		emoji = "💕",
		textVariants = {
			"You've fallen in love! But royal relationships come with scrutiny. The whole world is watching.",
			"Love has found you, even within the palace walls. The press is already writing stories about your mystery partner.",
			"Your heart flutters every time they enter the room. But as royalty, every relationship is political.",
			"They say royals can't marry for love. But looking into their eyes, you know you'll try anyway.",
			"Whispers spread through the court - you've been seen with someone special. What happens next is your choice.",
		},
		text = "You've fallen in love! But royal relationships come with scrutiny. The whole world is watching.",
		minAge = 18,
		maxAge = 40,
		isRoyalOnly = true,
		oneTime = true,
		cooldown = 4,
		maxOccurrences = 1,
		conditions = {
			-- CRITICAL FIX: Removed "married = nil" (doesn't work in Lua tables)
			-- blockedFlags handles the "not married" requirement
			-- CRITICAL FIX: Can't date while in prison!
			blockedByFlags = { royal_courtship_done = true, engaged = true, married = true, in_prison = true, incarcerated = true }
		},
		choices = {
			{
				text = "Date someone from nobility",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 5, favor = 3 },
				-- CRITICAL FIX: Dating is NOT engaged! Removed engaged = true
				setFlags = { dating_noble = true, traditional_romance = true, royal_courtship_done = true, dating = true, has_partner = true },
				feed = "You began courting someone from a noble family.",
				-- CRITICAL FIX: Create partner relationship
				onResolve = function(state)
					state.Relationships = state.Relationships or {}
					-- CRITICAL FIX: Partner should be OPPOSITE gender by default!
					-- BUG FIX: Normalize gender to lowercase for case-insensitive comparison
					local playerGender = (state.Gender or "male"):lower()
					local partnerIsMale = (playerGender == "female")  -- If player is female, partner is male
					local nobleNames = partnerIsMale 
						and {"Lord Sebastian", "Duke Edward", "Earl William", "Viscount James", "Baron Frederick"}
						or {"Lady Victoria", "Duchess Amelia", "Countess Elizabeth", "Baroness Catherine", "Lady Margaret"}
					local partnerName = nobleNames[math.random(1, #nobleNames)]
					state.Relationships.partner = {
						id = "partner_noble",
						name = partnerName,
						type = "romantic",
						role = partnerIsMale and "Boyfriend" or "Girlfriend",
						relationship = 70,
						age = (state.Age or 25) + math.random(-3, 3),
						gender = partnerIsMale and "male" or "female",
						alive = true,
					}
				end,
			},
			{
				text = "Date a commoner (break tradition!)",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 15, favor = 6 },
				-- CRITICAL FIX: Dating is NOT engaged! Removed engaged = true
				setFlags = { dating_commoner = true, modern_royal = true, royal_courtship_done = true, dating = true, has_partner = true },
				feed = "The public loves your down-to-earth romance!",
				-- CRITICAL FIX: Create partner relationship
				onResolve = function(state)
					state.Relationships = state.Relationships or {}
					-- CRITICAL FIX: Partner should be OPPOSITE gender by default!
					-- BUG FIX: Normalize gender to lowercase for case-insensitive comparison
					local playerGender = (state.Gender or "male"):lower()
					local partnerIsMale = (playerGender == "female")  -- If player is female, partner is male
					local commonerNames = partnerIsMale 
						and {"Marcus", "Oliver", "Thomas", "Benjamin", "Christopher"}
						or {"Emma", "Sophie", "Kate", "Jessica", "Rachel"}
					local partnerName = commonerNames[math.random(1, #commonerNames)]
					state.Relationships.partner = {
						id = "partner_commoner",
						name = partnerName,
						type = "romantic",
						role = partnerIsMale and "Boyfriend" or "Girlfriend",
						relationship = 80,
						age = (state.Age or 25) + math.random(-5, 5),
						gender = partnerIsMale and "male" or "female",
						alive = true,
					}
				end,
			},
			{
				text = "Date a foreign royal (alliance)",
				effects = { Happiness = 6 },
				royaltyEffect = { popularity = 3, favor = 4 },
				-- CRITICAL FIX: Dating is NOT engaged! Removed engaged = true
				setFlags = { dating_foreign_royal = true, diplomatic_romance = true, royal_courtship_done = true, dating = true, has_partner = true },
				feed = "Your relationship could unite two kingdoms!",
				-- CRITICAL FIX: Create partner relationship
				onResolve = function(state)
					state.Relationships = state.Relationships or {}
					-- CRITICAL FIX: Partner should be OPPOSITE gender by default!
					-- BUG FIX: Normalize gender to lowercase for case-insensitive comparison
					local playerGender = (state.Gender or "male"):lower()
					local partnerIsMale = (playerGender == "female")  -- If player is female, partner is male
					local royalNames = partnerIsMale 
						and {"Prince Albert", "Prince Henrik", "Prince Guillaume", "Prince Frederik", "Prince Carl"}
						or {"Princess Madeleine", "Princess Elisabeth", "Princess Mary", "Princess Maxima", "Princess Victoria"}
					local partnerName = royalNames[math.random(1, #royalNames)]
					state.Relationships.partner = {
						id = "partner_royal",
						name = partnerName,
						type = "romantic",
						role = partnerIsMale and "Prince Consort" or "Princess Consort",
						relationship = 65,
						age = (state.Age or 25) + math.random(-3, 3),
						gender = partnerIsMale and "male" or "female",
						alive = true,
					}
				end,
			},
			{
				text = "Keep your relationship secret",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 0, favor = 2 },
				setFlags = { secret_romance = true, royal_courtship_done = true, dating = true, has_partner = true },
				feed = "You're keeping your love life private... for now.",
				-- CRITICAL FIX: Create secret partner relationship
				onResolve = function(state)
					state.Relationships = state.Relationships or {}
					-- CRITICAL FIX: Partner should be OPPOSITE gender by default!
					-- BUG FIX: Normalize gender to lowercase for case-insensitive comparison
					local playerGender = (state.Gender or "male"):lower()
					local partnerIsMale = (playerGender == "female")  -- If player is female, partner is male
					local secretNames = partnerIsMale 
						and {"Alex", "Jordan", "Morgan", "Taylor", "Casey"}
						or {"Sam", "Jordan", "Morgan", "Taylor", "Casey"}  -- Different names for female partners
					local partnerName = secretNames[math.random(1, #secretNames)]
					-- CRITICAL FIX: Use unique ID to avoid conflict with event ID "partner_secret"
					state.Relationships.partner = {
						id = "royal_secret_lover",
						name = partnerName,
						type = "romantic",
						role = "Secret Lover",
						relationship = 75,
						age = (state.Age or 25) + math.random(-5, 5),
						gender = partnerIsMale and "male" or "female",
						alive = true,
					}
				end,
			},
		},
	},
	{
		id = "royal_wedding_planning",
		title = "💒 Royal Wedding Preparations",
		emoji = "💒",
		text = "Wedding bells are ringing! Your royal wedding will be watched by millions around the world. How extravagant will it be?",
		minAge = 21,
		maxAge = 50,
		isRoyalOnly = true,
		oneTime = true, -- CRITICAL FIX #306: Only one wedding planning event
		conditions = { requiresFlags = { engaged = true } },
		choices = {
			{
				text = "Traditional grand ceremony ($50 million)",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { grand_wedding = true, married = true },
				feed = "Your fairy-tale wedding captivated the world!",
				-- CRITICAL FIX #540: Royal treasury covers wedding costs with overflow protection
				onResolve = function(state)
					local cost = 50000000
					-- Royal treasury can go into debt for state events, but cap deduction
					state.Money = math.max(0, (state.Money or 0) - cost)
					if state.AddFeed then
						state:AddFeed("💒 Your grand royal wedding cost $50 million!")
					end
				end,
			},
			{
				text = "Modern intimate wedding ($10 million)",
				effects = { Happiness = 18 },
				royaltyEffect = { popularity = 25, favor = 5 },
				setFlags = { intimate_wedding = true, relatable_royal = true, married = true },
				feed = "Your intimate wedding touched hearts everywhere!",
				-- CRITICAL FIX #541: Prevent negative money
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 10000000)
					if state.AddFeed then
						state:AddFeed("💒 Your intimate royal wedding cost $10 million.")
					end
				end,
			},
			{
				text = "Lavish destination wedding ($100 million)",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = -10, favor = 5 },
				setFlags = { extravagant_wedding = true, married = true },
				feed = "Your extravagant wedding drew criticism for its cost.",
				-- CRITICAL FIX #542: Prevent negative money
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 100000000)
					if state.AddFeed then
						state:AddFeed("💒 Your lavish royal wedding cost $100 million!")
					end
				end,
			},
			{
				text = "Elope secretly",
				effects = { Happiness = 20 },
				royaltyEffect = { popularity = 10, scandals = 1 },
				setFlags = { eloped = true, rebellious_royal = true, married = true },
				feed = "You shocked the world by eloping!",
				-- CRITICAL FIX #543: Prevent negative money
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 100000)
					if state.AddFeed then
						state:AddFeed("💒 You eloped and saved millions!")
					end
				end,
			},
		},
	},
	-- CRITICAL FIX #295: Added cooldown to heir birth event
	{
		id = "royal_heir_birth",
		title = "👶 An Heir is Born",
		emoji = "👶",
		text = "Congratulations! You've welcomed a new member to the royal family. The nation celebrates the birth of an heir!",
		minAge = 22,
		maxAge = 45,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 4,
		conditions = { requiresFlags = { married = true } },
		choices = {
			{
				text = "Traditional royal announcement",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { royal_parent = true },
				feed = "The birth was announced in traditional royal fashion!",
			},
			{
				text = "Share on social media first",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 25, favor = 5 },
				setFlags = { royal_parent = true, modern_royal = true },
				feed = "Your personal touch on the announcement went viral!",
			},
			{
				text = "Keep it private initially",
				effects = { Happiness = 18 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { royal_parent = true, private_royal = true },
				feed = "You enjoyed private moments before the public announcement.",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #ROYAL-PARENTING: Events for royals with children
	-- Personalized events that trigger when royals have kids
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_child_question",
		title = "👶 Press Questions About Your Child",
		emoji = "👶",
		text = "The press keeps asking about your royal child during an interview. They want to know about their education, upbringing, and future role.",
		minAge = 25,
		maxAge = 60,
		isRoyalOnly = true,
		cooldown = 4,
		maxOccurrences = 5,
		requiresFlags = { royal_parent = true },
		choices = {
			{
				text = "Share proudly - they're doing wonderfully!",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 15, favor = 5 },
				feed = "The nation loved hearing about the young royal!",
			},
			{
				text = "Keep it vague - protect their privacy",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { protective_parent = true },
				feed = "You skillfully deflected while remaining charming.",
			},
			{
				text = "Change the subject - no comment on family",
				effects = { Happiness = 2 },
				royaltyEffect = { popularity = -5, favor = 5 },
				feed = "The press noted you seemed guarded about your children.",
			},
		},
	},
	{
		id = "royal_child_milestone",
		title = "👑 Your Child's Royal Milestone",
		emoji = "👑",
		text = "Your royal child has reached an important milestone! The palace wants to organize a public celebration.",
		minAge = 25,
		maxAge = 70,
		isRoyalOnly = true,
		cooldown = 5,
		maxOccurrences = 4,
		requiresFlags = { royal_parent = true },
		choices = {
			{
				text = "Grand celebration with the nation!",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 20, favor = 5 },
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 500000)
					if state.AddFeed then
						state:AddFeed("👑 The celebration was magnificent! The whole country celebrated!")
					end
				end,
			},
			{
				text = "Intimate family gathering only",
				effects = { Happiness = 18 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { family_focused_royal = true },
				feed = "A beautiful private moment with your family.",
			},
			{
				text = "Virtual celebration - modern approach",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 12, favor = 5 },
				setFlags = { modern_royal = true },
				feed = "The livestream got millions of views!",
			},
		},
	},
	{
		id = "royal_child_school_choice",
		title = "📚 Choosing Your Child's Education",
		emoji = "📚",
		text = "It's time to decide where your royal child will be educated. This decision will shape their future and public image.",
		minAge = 30,
		maxAge = 55,
		isRoyalOnly = true,
		cooldown = 8,
		maxOccurrences = 2,
		requiresFlags = { royal_parent = true },
		choices = {
			{
				text = "Elite private boarding school",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 10, favor = 5 },
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 200000)
					if state.AddFeed then
						state:AddFeed("📚 Traditional royal education at the finest institution!")
					end
				end,
			},
			{
				text = "Public school - be relatable!",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 25, favor = 5 },
				setFlags = { progressive_royal = true },
				feed = "The public loves your modern approach to parenting!",
			},
			{
				text = "Private tutors at the palace",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 5, favor = 5 },
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 300000)
					if state.AddFeed then
						state:AddFeed("📚 The finest tutors in the world for your heir!")
					end
				end,
			},
		},
	},
	{
		id = "royal_quality_time",
		title = "👪 Royal Family Time",
		emoji = "👪",
		text = "You have a rare free weekend from royal duties. Time to spend quality time with your children!",
		minAge = 25,
		maxAge = 60,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 10,
		requiresFlags = { royal_parent = true },
		choices = {
			{
				text = "Private yacht trip 🛥️",
				effects = { Happiness = 20 },
				royaltyEffect = { popularity = 0, favor = 5 },
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 50000)
					if state.AddFeed then
						state:AddFeed("🛥️ Perfect family bonding on the royal yacht!")
					end
				end,
			},
			{
				text = "Picnic on palace grounds",
				effects = { Happiness = 15, Health = 3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				feed = "Simple pleasures with your royal family!",
			},
			{
				text = "Visit an amusement park (disguised!)",
				effects = { Happiness = 18 },
				royaltyEffect = { popularity = 0, favor = 5 },
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 5000)
					local roll = math.random()
					if roll < 0.3 then
						if state.ModifyStat then state:ModifyStat("Happiness", 5) end
						state.Flags = state.Flags or {}
						state.Flags.spotted_incognito = true
						if state.AddFeed then
							state:AddFeed("🎢 You got recognized but the fans were respectful!")
						end
					else
						if state.AddFeed then
							state:AddFeed("🎢 Perfect day! Nobody recognized you!")
						end
					end
				end,
			},
			{
				text = "Movie night at the palace cinema",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 0, favor = 5 },
				feed = "Cozy family movie night in the private cinema!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #191: Fixed throne succession spam
	-- Made oneTime and added proper blocking flags
	-- CRITICAL FIX #500: This event should NOT set throne_ready = true!
	-- User complaint: "BECOMING RULER triggered but my parent hasn't died!"
	-- The throne_succession event represents the monarch's FAILING health, not death
	-- Only the monarch's actual death (in advanceYearly) should set throne_ready!
	-- THRONE AND SUCCESSION
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "throne_succession",
		title = "👑 Getting Ready to Rule",
		emoji = "👑",
		textVariants = {
			"The King/Queen is getting older and not feeling well. As the next one to become ruler, you need to get ready for the big responsibility ahead. It could be soon, or it could be years - but your time is coming.",
			"Your royal parent has been sick lately. Everyone at the palace is talking quietly about who will be ruler next. You can feel that big changes are coming.",
			"News that the ruler is getting weaker has spread. Important visitors from other countries are wondering what will happen next. Are you ready to lead when it's your turn?",
			"The ruler had another health scare. The leaders want to meet with you privately about what happens next. It's becoming very real now.",
			"Your teachers and advisors are spending more time with you, teaching you important things. Nobody says it out loud, but everyone knows why - the ruler's health is getting worse.",
		},
		text = "The King/Queen is not feeling well. As the next one to become ruler, you must prepare for the responsibility of leading.",
		minAge = 25,
		maxAge = 80,
		isRoyalOnly = true,
		oneTime = true, -- CRITICAL FIX: Only happens once
		maxOccurrences = 1,
		cooldown = 40,
		conditions = { 
			requiresFlags = { is_royalty = true },
			blockedFlags = { is_monarch = true, throne_ready = true, succession_approached = true, parent_monarch_deceased = true },
		},
		-- CRITICAL: Add eligibility to ensure player is actually in line of succession
		eligibility = function(state)
			if not state.RoyalState then return false end
			local rs = state.RoyalState
			-- Must be in line of succession (not just any royal)
			if (rs.lineOfSuccession or 99) > 3 then
				return false, "Too far from throne to receive this event"
			end
			-- Parent monarch must still be alive!
			if rs.parentMonarchDeceased then
				return false, "Parent monarch already deceased"
			end
			return true
		end,
		choices = {
			{
				text = "I'm ready to become ruler someday!",
				effects = { Happiness = 5, Smarts = 5 },
				royaltyEffect = { popularity = 10, favor = 5 },
				-- CRITICAL FIX: Do NOT set throne_ready! Only set mental preparedness flags
				setFlags = { prepared_for_succession = true, ready_for_throne = true, succession_approached = true },
				feed = "You're preparing yourself for your future duties. When the time comes, you'll be ready!",
			},
			{
				text = "I'm scared... it's such a big job!",
				effects = { Happiness = -10 },
				royaltyEffect = { popularity = 0, favor = 5 },
				-- CRITICAL FIX: Do NOT set throne_ready!
				setFlags = { prepared_for_succession = true, reluctant_heir = true, succession_approached = true },
				feed = "Being ruler is a huge responsibility. It's okay to be nervous about it.",
			},
			{
				text = "Maybe I don't want to be ruler...",
				effects = { Happiness = 0 },
				royaltyEffect = { popularity = -20, favor = 5 },
				setFlags = { considering_abdication = true, succession_approached = true },
				feed = "People are saying you might not want to become ruler when the time comes.",
			},
		},
	},
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #187: Fixed coronation event spam
	-- CRITICAL FIX: Added parent death requirement!
	-- User complaint: "IT SAYS YOU'RE BECOMING A RULER BUT MY PARENT HASNT DIED!"
	-- Coronation should ONLY happen when parent monarch has actually passed away!
	-- CRITICAL FIX #501: Strengthened eligibility - REQUIRES parent_monarch_deceased flag
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "coronation",
		title = "👑 Your Crowning Day!",
		emoji = "👑",
		-- CRITICAL FIX: Dynamic personalized text based on player's country and title
		-- CRITICAL FIX: Rewording to be kid-friendly
		text = function(state)
			local rs = state.RoyalState or {}
			local countryName = rs.countryName or "the kingdom"
			local palace = rs.palace or "the palace"
			local gender = (state.Gender or "Male"):lower()
			
			-- Get appropriate title based on country
			local titles = {
				uk = { male = "King", female = "Queen" },
				japan = { male = "Emperor", female = "Empress" },
				monaco = { male = "Sovereign Prince", female = "Sovereign Princess" },
				spain = { male = "Rey", female = "Reina" },
				sweden = { male = "Kung", female = "Drottning" },
				thailand = { male = "King", female = "Queen" },
				saudi = { male = "King", female = "Queen" },
				qatar = { male = "Emir", female = "Emira" },
				brunei = { male = "Sultan", female = "Sultana" },
			}
			
			local countryId = rs.country or "uk"
			local countryTitles = titles[countryId] or titles.uk
			local newTitle = (gender == "male") and countryTitles.male or countryTitles.female
			local name = state.Name or "Your Highness"
			
			return string.format(
				"This is the big day! After the previous ruler passed away, you, %s %s, are about to become the new %s of %s! The special ceremony at %s will be watched by millions of people. This is what you were born for!",
				(gender == "male") and "Prince" or "Princess",
				name,
				newTitle,
				countryName,
				palace
			)
		end,
		minAge = 18, -- Can be crowned younger in some kingdoms
		maxAge = 95,
		isRoyalOnly = true,
		isMilestone = true,
		oneTime = true,
		maxOccurrences = 1,
		cooldown = 50,
		priority = "critical",
		conditions = { 
			requiresFlags = { throne_ready = true },
			blockedFlags = { is_monarch = true, crowned = true, coronation_completed = true },
		},
		eligibility = function(state)
			local flags = state.Flags or {}
			
			if not flags.throne_ready then 
				return false, "Not ready for throne"
			end
			
			if not flags.parent_monarch_deceased then
				return false, "Parent monarch has not died yet"
			end
			
			if state.RoyalState then
				local rs = state.RoyalState
				if (rs.lineOfSuccession or 99) > 2 then
					return false, "Not in direct line of succession"
				end
				if not rs.parentMonarchDeceased then
					return false, "Parent monarch status doesn't confirm death"
				end
			else
				return false, "No RoyalState"
			end
			
			return true
		end,
		-- CRITICAL FIX: Dynamic choices based on country
		choices = function(state)
			local rs = state.RoyalState or {}
			local countryName = rs.countryName or "the kingdom"
			local gender = (state.Gender or "Male"):lower()
			local countryId = rs.country or "uk"
			
			local titles = {
				uk = { male = "King", female = "Queen" },
				japan = { male = "Emperor", female = "Empress" },
				monaco = { male = "Sovereign Prince", female = "Sovereign Princess" },
				spain = { male = "Rey", female = "Reina" },
				sweden = { male = "Kung", female = "Drottning" },
				thailand = { male = "King", female = "Queen" },
				qatar = { male = "Emir", female = "Emira" },
				brunei = { male = "Sultan", female = "Sultana" },
			}
			local countryTitles = titles[countryId] or titles.uk
			local newTitle = (gender == "male") and countryTitles.male or countryTitles.female
			local name = state.Name or "Your Majesty"
			
			return {
				{
					text = string.format("Accept the crown proudly! Long live %s %s! 👑", newTitle, name),
					effects = { Happiness = 25, Smarts = 5 },
					royaltyEffect = { popularity = 30, becomeMonarch = true },
					setFlags = { is_monarch = true, became_monarch = true, crowned = true, coronation_completed = true },
					feedText = string.format("Long live %s %s of %s! Your reign begins!", newTitle, name, countryName),
				},
				{
					text = "Host a modern, inclusive ceremony! 🎉",
					effects = { Happiness = 20 },
					royaltyEffect = { popularity = 35, becomeMonarch = true },
					setFlags = { is_monarch = true, became_monarch = true, crowned = true, modern_monarch = true, coronation_completed = true },
					feedText = string.format("A new era begins! %s %s promises a modern reign.", newTitle, name),
				},
				{
					text = "Keep it traditional and solemn",
					effects = { Happiness = 15, Smarts = 3 },
					royaltyEffect = { popularity = 25, becomeMonarch = true },
					setFlags = { is_monarch = true, became_monarch = true, crowned = true, traditional_monarch = true, coronation_completed = true },
					feedText = string.format("%s %s was crowned in a beautiful traditional ceremony.", newTitle, name),
				},
				{
					text = "I'm not ready... refuse the crown",
					effects = { Happiness = -25 },
					royaltyEffect = { popularity = -40, favor = -20, abdicated = true },
					setFlags = { abdicated = true, coronation_declined = true, refused_throne = true, coronation_completed = true },
					feedText = string.format("Shocking! %s refused the throne of %s!", name, countryName),
				},
			}
		end,
	},
	{
		id = "first_speech_as_monarch",
		title = "🎤 Address to the Nation",
		emoji = "🎤",
		text = "As the new monarch, you must address your nation for the first time. What message will you send?",
		minAge = 25,
		maxAge = 90,
		isRoyalOnly = true,
		-- CRITICAL FIX: Split into requiresFlags and blockedByFlags (nil doesn't work in Lua tables)
		conditions = {
			requiresFlags = { is_monarch = true },
			blockedByFlags = { gave_first_speech = true }
		},
		choices = {
			{
				text = "Promise to serve the people",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { gave_first_speech = true, servant_monarch = true },
				feed = "Your humble promise resonated with the people.",
			},
			{
				text = "Outline ambitious reforms",
				effects = { Happiness = 5, Smarts = 5 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { gave_first_speech = true, reformer_monarch = true },
				feed = "Your vision for change excited the nation!",
			},
			{
				text = "Honor tradition and continuity",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 12, favor = 5 },
				setFlags = { gave_first_speech = true, traditional_monarch = true },
				feed = "Your respect for tradition earned praise.",
			},
			{
				text = "Make it personal and emotional",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { gave_first_speech = true, emotional_monarch = true },
				feed = "Tears flowed as you shared your personal story.",
			},
		},
	},
	
	-- SCANDALS AND CRISES
	{
		id = "scandal_response",
		title = "📰 Royal Scandal!",
		emoji = "📰",
		text = "A scandal has rocked the palace! The tabloids are running explosive stories about you. How do you respond?",
		minAge = 16,
		maxAge = 90,
		isRoyalOnly = true,
		-- CRITICAL FIX #440: Add cooldown and maxOccurrences to prevent spam
		cooldown = 4,  -- At least 10 years between major scandals
		maxOccurrences = 3,  -- Max 3 major scandals per lifetime
		choices = {
			{
				text = "Issue a formal denial",
				effects = { Happiness = -5 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { denied_scandal = true },
				feed = "You denied the allegations through official channels.",
			},
			{
				text = "Ignore it and let it blow over",
				effects = { Happiness = -8 },
				royaltyEffect = { popularity = -10, favor = 5 },
				setFlags = { ignored_scandal = true },
				feed = "Your silence spoke volumes to some.",
			},
			{
				text = "Confess and apologize publicly",
				effects = { Happiness = -15 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { confessed_scandal = true, honest_royal = true },
				feed = "Your honesty was appreciated by many.",
			},
			{
				text = "Sue the tabloids",
				effects = { Happiness = -5 },
				royaltyEffect = { popularity = 0, legalAction = true },
				setFlags = { sued_press = true },
				feed = "You took legal action against the press.",
			},
		},
	},
	{
		id = "paparazzi_incident",
		title = "📸 Paparazzi Incident",
		emoji = "📸",
		text = "Paparazzi have been following you relentlessly. One of them just got too close for comfort.",
		minAge = 14,
		maxAge = 90,
		isRoyalOnly = true,
		-- CRITICAL FIX #439: Add cooldown and maxOccurrences to prevent spam
		cooldown = 3,  -- At least 8 years between paparazzi incidents
		maxOccurrences = 4,  -- Max 4 times per lifetime
		choices = {
			{
				text = "Smile and wave professionally",
				effects = { Happiness = -3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { graceful_under_pressure = true },
				feed = "You handled the paparazzi with grace.",
			},
			{
				text = "Confront them angrily",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = -15, favor = 5 },
				setFlags = { lost_temper = true },
				feed = "Your angry outburst was caught on camera!",
			},
			{
				text = "Have security handle it",
				effects = { Happiness = 0 },
				royaltyEffect = { popularity = 0, favor = 5 },
				feed = "Security cleared the paparazzi.",
			},
			{
				text = "Flee through a back exit",
				effects = { Happiness = -5 },
				royaltyEffect = { popularity = -5, favor = 5 },
				feed = "You escaped the paparazzi through a back door.",
			},
		},
	},
	{
		id = "royal_feud",
		title = "👨‍👩‍👧‍👦 Family Disagreement",
		emoji = "👨‍👩‍👧‍👦",
		-- CRITICAL FIX #315: Simplified text and added cooldown to prevent spam
		text = "There's some tension in the royal family. A relative is upset and might cause problems if this gets out to the public.",
		minAge = 18,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3, -- CRITICAL FIX #315: 8 year cooldown to prevent spam
		maxOccurrences = 3, -- CRITICAL FIX: Limit to 3 family feuds per lifetime
		choices = {
			{
				text = "Try to resolve it privately",
				effects = { Happiness = -5, Smarts = 3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { family_mediator = true },
				feed = "You attempted to heal the family rift in private.",
			},
			{
				text = "Take your side to the media",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = -20, scandals = 1 },
				setFlags = { went_public_feud = true },
				feed = "The family feud exploded into the public eye!",
			},
			{
				text = "Distance yourself completely",
				effects = { Happiness = 0 },
				royaltyEffect = { popularity = 0, favor = 5 },
				setFlags = { family_distant = true },
				feed = "You stepped back from the family drama.",
			},
			{
				text = "Support the troublemaker",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = -10, favor = 5 },
				setFlags = { supported_rebel = true },
				feed = "You stood by your troubled relative.",
			},
		},
	},
	
	-- GIVING UP THE THRONE
	{
		id = "abdication_consideration",
		-- CRITICAL FIX: Kid-friendly wording
		title = "⚠️ Thinking About Quitting",
		emoji = "⚠️",
		textVariants = {
			-- CRITICAL FIX: Kid-friendly wording
			"Being a ruler is really hard and stressful. You're thinking about giving up and living a normal life.",
			"Late at night in your room, you dream about having a simpler life. Is being ruler really worth it?",
			"Being in charge feels harder every day. People notice you've been sad lately. Maybe it's time to make a big decision.",
			"A little voice in your head asks: do you even want this job anymore? The palace feels more like a jail than a home.",
			"You've done a lot for your country, but you're so tired. The idea of walking away is starting to sound really nice.",
		},
		text = "Being a ruler is really hard and stressful. You're thinking about stepping back from your royal job.",
		minAge = 25,
		maxAge = 90,
		isRoyalOnly = true,
		conditions = { requiresFlags = { is_monarch = true } },
		choices = {
			{
				text = "Give up the throne and live a normal life",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = -30, favor = -15, abdicated = true },
				setFlags = { abdicated = true, private_life = true },
				feed = "You shocked the world by giving up being ruler!",
			},
			{
				text = "Give up ruling but stay in the royal family",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = -15, favor = -5, stepDown = true },
				setFlags = { stepped_down = true },
				feed = "You stopped being ruler but still stay with the royal family.",
			},
			{
				text = "Stay and push through",
				effects = { Happiness = -5, Health = -5 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { persevered = true },
				feed = "You chose duty over personal happiness.",
			},
			{
				text = "Take extended leave for mental health",
				effects = { Happiness = 10, Health = 10 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { royal_leave = true, mental_health_advocate = true },
				feed = "Your honesty about mental health won praise.",
			},
		},
	},
	{
		id = "exile_option",
		title = "✈️ Leave the Country",
		emoji = "✈️",
		text = "After recent events, you're considering leaving the country and starting fresh somewhere else.",
		minAge = 21,
		maxAge = 90,
		isRoyalOnly = true,
		conditions = { requiresFlags = { wants_to_leave = true } },
		choices = {
			{
				text = "Move to America and start anew",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = -40, favor = -20, exiled = true },
				setFlags = { exiled = true, lives_in_usa = true },
				feed = "You left the royal life behind for America!",
			},
			{
				text = "Move to a private island",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = -30, favor = -15, exiled = true, wealthCost = 50000000 },
				setFlags = { exiled = true, island_life = true },
				feed = "You retreated to your own private island!",
			},
			{
				text = "Stay and fight for your place",
				effects = { Happiness = -5 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { stood_ground = true },
				feed = "You refused to be driven from your homeland.",
			},
		},
	},
	
	-- LATE LIFE AND LEGACY
	-- CRITICAL FIX #284: Added oneTime and blockedFlags to legacy event
	{
		id = "royal_legacy",
		title = "📜 Your Royal Legacy",
		emoji = "📜",
		textVariants = {
			"As you enter your later years, historians are already writing about your reign. What will you be remembered for?",
			"A biographer approaches you for interviews. They're writing 'the definitive account' of your life. What story will they tell?",
			"Museums are planning exhibits about your era. What will the plaques say about your reign?",
			"Your grandchildren ask you about your life. Looking back across the decades, what matters most to you?",
			"A documentary is being made about the royal family. The producer asks: how do you want to be remembered?",
		},
		text = "As you enter your later years, historians are already writing about your reign. What will you be remembered for?",
		minAge = 65,
		maxAge = 90,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { 
			requiresFlags = { is_monarch = true },
			blockedFlags = { legacy_charity = true, legacy_reform = true, reign_to_death = true, considers_abolition = true },
		},
		choices = {
			{
				text = "Charity work and compassion",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { legacy_charity = true },
				feed = "You will be remembered as a compassionate monarch.",
			},
			{
				-- CRITICAL FIX: Kid-friendly wording
				text = "Making the royal family more modern",
				effects = { Happiness = 10, Smarts = 5 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { legacy_modernizer = true },
				-- CRITICAL FIX: Kid-friendly wording
				feed = "You brought the royal family into the modern age.",
			},
			{
				text = "Preserving tradition",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { legacy_traditionalist = true },
				feed = "You upheld centuries of royal tradition.",
			},
			{
				text = "The scandals and drama",
				effects = { Happiness = -10 },
				royaltyEffect = { popularity = -10, favor = 5 },
				setFlags = { legacy_controversial = true },
				feed = "Your reign will be remembered as... eventful.",
			},
		},
	},
	{
		id = "succession_planning",
		title = "👑 Planning Who Rules Next",
		emoji = "👑",
		text = "It's time to think about who will become the next ruler after you. The future of the royal family depends on this decision.",
		minAge = 60,
		maxAge = 95,
		isRoyalOnly = true,
		conditions = { requiresFlags = { is_monarch = true } },
		choices = {
			{
				text = "Teach my oldest child to be the next ruler",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { traditional_succession = true },
				feed = "You're teaching your child everything they need to know about being ruler.",
			},
			{
				text = "Pick the child who would be the best ruler (even if not oldest)",
				effects = { Happiness = 3, Smarts = 5 },
				royaltyEffect = { popularity = -5, scandals = 1 },
				setFlags = { merit_succession = true },
				feed = "You broke tradition by choosing skill over age order!",
			},
			{
				text = "Keep ruling until I pass away",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { reign_to_death = true },
				feed = "You'll stay as ruler for as long as you live.",
			},
			{
				text = "Maybe the country shouldn't have a royal family anymore",
				effects = { Happiness = 0 },
				royaltyEffect = { popularity = -25, favor = 5 },
				setFlags = { considers_abolition = true },
				feed = "People were shocked to hear you say this!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #110: EXPANDED ROYAL EVENTS
	-- Additional royal events for more comprehensive gameplay
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #276: Added cooldown and oneTime to fashion event
	{
		id = "royal_fashion_icon",
		title = "👗 Fashion Trendsetter",
		emoji = "👗",
		text = "Your fashion choices are making headlines! Designers are desperate to dress you and the public copies your every outfit.",
		minAge = 16,
		maxAge = 60,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { fashion_icon = true, traditional_dresser = true } },
		choices = {
			{
				text = "Embrace high fashion and bold choices",
				effects = { Happiness = 10, Looks = 5 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { fashion_icon = true },
				feed = "You've become a global fashion icon!",
			},
			{
				text = "Stick to traditional royal attire",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { traditional_dresser = true },
				feed = "Your classic style is timeless elegance.",
			},
			{
				text = "Support local designers exclusively",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 12, favor = 5 },
				setFlags = { supports_local = true },
				feed = "Your patriotic fashion choices boosted the local industry!",
			},
		},
	},
	-- CRITICAL FIX #277: Added cooldown and oneTime to documentary event
	{
		id = "royal_documentary",
		title = "🎥 Royal Documentary",
		emoji = "🎥",
		-- CRITICAL FIX: Kid-friendly wording
		text = "A big TV company wants to make a show about your life! This could make people like the royal family more... or show secrets that should stay private.",
		minAge = 25,
		maxAge = 90,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { documentary_open = true, documentary_controlled = true, declined_documentary = true } },
		choices = {
			{
				text = "Allow full access - nothing to hide",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { documentary_open = true },
				feed = "The documentary was a huge success! People loved seeing the real you.",
			},
			{
				text = "Strictly controlled access only",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { documentary_controlled = true },
				feed = "The documentary showed a polished version of royal life.",
			},
			{
				text = "Decline - maintain the mystique",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { declined_documentary = true },
				feed = "You value your privacy over publicity.",
			},
		},
	},
	-- CRITICAL FIX #285: Added oneTime to social media event
	{
		id = "royal_social_media",
		title = "📱 Royal Social Media",
		emoji = "📱",
		-- CRITICAL FIX: Kid-friendly wording
		text = "Should you get on social media? It could make the royal family seem more cool and modern, but people might also say mean things about you.",
		minAge = 18,
		maxAge = 50,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { has_social_media = true, no_social_media = true } },
		choices = {
			{
				text = "Launch official accounts on all platforms",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { has_social_media = true, social_media_savvy = true },
				feed = "Your social media presence took off! Millions of followers.",
			},
			{
				text = "Start with just one platform (Instagram)",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { has_social_media = true },
				feed = "Your Instagram is carefully curated and very popular.",
			},
			{
				text = "Stay off social media entirely",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = -3, favor = 5 },
				setFlags = { no_social_media = true },
				feed = "You prefer to remain mysterious.",
			},
		},
	},
	-- CRITICAL FIX #278: Added cooldown to humanitarian mission
	{
		id = "royal_humanitarian_mission",
		title = "🌍 Humanitarian Mission",
		emoji = "🌍",
		text = "A devastating disaster has struck a foreign nation. You have the opportunity to lead a royal humanitarian mission.",
		minAge = 21,
		maxAge = 70,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		maxOccurrences = 3,
		choices = {
			{
				text = "Lead the mission personally",
				effects = { Happiness = 15, Health = -5 },
				royaltyEffect = { popularity = 25, favor = 5 },
				setFlags = { humanitarian_leader = true },
				feed = "Your hands-on approach inspired the world!",
			},
		{
			text = "Donate significantly and send representatives ($5M)",
			effects = { Happiness = 8, Money = -5000000 },
			royaltyEffect = { popularity = 15, favor = 5 },
			setFlags = { generous_royal = true },
			feed = "Your generous donation made a real difference.",
			eligibility = function(state) return (state.Money or 0) >= 5000000, "💸 Need $5M for significant donation" end,
		},
			{
				text = "Make a public statement of support",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				feed = "Your words were appreciated, though some hoped for more.",
			},
		},
	},
	-- CRITICAL FIX #279: Added cooldown and oneTime to modernization debate
	{
		id = "royal_modernization_debate",
		title = "⚖️ Changing the Royal Family",
		emoji = "⚖️",
		-- CRITICAL FIX: Kid-friendly wording
		text = "People are talking about whether the royal family should change to be more modern. Some want more openness, others want to keep things the traditional way.",
		minAge = 30,
		maxAge = 90,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { 
			requiresFlags = { is_monarch = true },
			blockedFlags = { modernizer = true, careful_reformer = true, traditionalist = true },
		},
		choices = {
			{
				text = "Push for significant modernization",
				effects = { Happiness = 10, Smarts = 5 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { modernizer = true },
				-- CRITICAL FIX: Kid-friendly wording
				feed = "Your changes are starting a new era for the royal family!",
			},
			{
				text = "Make small, careful changes",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { careful_reformer = true },
				feed = "Gradual change keeps everyone happy.",
			},
			{
				text = "Defend tradition staunchly",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { traditionalist = true },
				feed = "Your dedication to tradition is unwavering.",
			},
		},
	},
	-- CRITICAL FIX #280: Added cooldown to sibling rivalry
	{
		id = "royal_sibling_rivalry",
		title = "👨‍👩‍👧‍👦 Sibling Dynamics",
		emoji = "👨‍👩‍👧‍👦",
		text = "Your royal sibling is making waves. Are they supportive or competitive? The media loves a good sibling story.",
		minAge = 18,
		maxAge = 70,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		maxOccurrences = 3,
		choices = {
			{
				text = "Present a united front publicly",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { united_family = true },
				feed = "The world admires your family unity.",
			},
			{
				text = "Compete for the spotlight",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = -5, scandals = 1 },
				setFlags = { sibling_rivalry = true },
				feed = "The rivalry makes headlines but hurts the family image.",
			},
			{
				text = "Support their independent path",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { supportive_sibling = true },
				feed = "Your support shows true royal grace.",
			},
		},
	},
	-- CRITICAL FIX #281: Added cooldown to security threat event
	-- CRITICAL FIX: Added text variations and context - User complaint: "doesn't explain the threat"
	{
		id = "royal_security_threat",
		title = "🚨 Security Threat",
		emoji = "🚨",
		textVariants = {
			-- CRITICAL FIX: Kid-friendly wording
			"Secret agents have found out about a plan to hurt you. There's a group of bad people who don't like the royal family. Your bodyguards are keeping a close watch on everything.",
			"A disgruntled former palace employee has made credible threats online. They claim to know your schedules and routines. The police are investigating but haven't made an arrest yet.",
			"Anonymous letters containing explicit threats have been received at several royal residences. The handwriting analysis suggests someone educated, possibly with insider knowledge.",
			"A car was spotted multiple times outside your residence with occupants photographing your movements. When approached, they fled. The license plate traces to a known radical organization.",
			"During a routine security sweep, your team discovered surveillance equipment had been planted near your private quarters. Someone has been watching you. Who, and for how long?",
			"Social media chatter has spiked about you in concerning ways. Specific plans are being discussed in encrypted channels. Your cyber security team is working to identify the source.",
			"A member of your household staff was caught selling information about your whereabouts. The buyer's identity is unknown. How deep does this breach go?",
			"International intelligence agencies have shared warnings about a potential attack during your upcoming public appearance. The threat is considered serious and credible.",
		},
		text = "Your security team has uncovered a credible threat against you. How do you handle this frightening situation?",
		minAge = 18,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 3,
		choices = {
			{
				text = "Increase security dramatically",
				effects = { Happiness = -10, Health = 5 },
				royaltyEffect = { popularity = 0, favor = 5 },
				setFlags = { high_security = true },
				feed = "Your security is now fortress-level. Armed guards, armored vehicles, and 24/7 surveillance. You're safe but it feels like living in a prison.",
			},
			{
				text = "Continue normal duties to show strength",
				effects = { Happiness = 5, Health = -5 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { brave_royal = true },
				feed = "Your courage in the face of threats impressed everyone! Headlines praise your bravery. But the risk was real - your security team was terrified.",
			},
			{
				text = "Take a temporary break from public life",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { took_break = true },
				feed = "Safety first. You retreated to a secure location until the threat was neutralized. Some called it wise, others called it cowardly.",
			},
			{
				text = "Address it publicly - transparency wins",
				effects = { Happiness = 0, Health = -2 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { transparent_royal = true },
				feed = "You held a press conference acknowledging the threat and reassuring the public. Your honesty was refreshing, though some worried it showed vulnerability.",
			},
		},
	},
	-- CRITICAL FIX #282: Added oneTime and blockedFlags to book deal
	{
		id = "royal_book_deal",
		title = "📚 Royal Memoirs",
		emoji = "📚",
		text = "A publisher is offering a massive advance for your memoirs. What will you reveal?",
		minAge = 35,
		maxAge = 90,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { wrote_tellall = true, wrote_memoirs = true, declined_memoirs = true } },
		choices = {
			{
				text = "Write a tell-all explosive memoir",
				effects = { Happiness = 10, Money = 20000000 },
				royaltyEffect = { popularity = -20, scandals = 2 },
				setFlags = { wrote_tellall = true },
				feed = "Your tell-all shocked the world and topped bestseller lists!",
			},
			{
				text = "Write a dignified, measured account",
				effects = { Happiness = 8, Money = 10000000 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { wrote_memoirs = true },
				feed = "Your graceful memoirs were well-received.",
			},
			{
				text = "Decline - some things should stay private",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 3, favor = 5 },
				setFlags = { declined_memoirs = true },
				feed = "You chose discretion over disclosure.",
			},
		},
	},
	-- CRITICAL FIX #283: Added cooldown to commonwealth tour
	{
		id = "royal_commonwealth_tour",
		title = "🌐 Commonwealth Tour",
		emoji = "🌐",
		text = "It's time for a major tour of Commonwealth nations. These tours are exhausting but vital for diplomatic relations.",
		minAge = 21,
		maxAge = 75,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		maxOccurrences = 5,
		choices = {
			{
				text = "Embrace every engagement enthusiastically",
				effects = { Happiness = 5, Health = -10 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { touring_royal = true },
				feed = "Your energy and warmth won hearts across nations!",
			},
			{
				text = "Focus on key diplomatic moments",
				effects = { Happiness = 3, Health = -5 },
				royaltyEffect = { popularity = 12, favor = 5 },
				feed = "Strategic engagement was efficient and effective.",
			},
			{
				text = "Cut the tour short due to health",
				effects = { Happiness = -5, Health = 5 },
				royaltyEffect = { popularity = -8, favor = 5 },
				setFlags = { cut_tour_short = true },
				feed = "Some were disappointed, but health comes first.",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #226-240: MASSIVE ROYALTY EVENT EXPANSION
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "milestone_royal_birthday",
		title = "🎂 Milestone Birthday",
		emoji = "🎂",
		text = "You're celebrating a milestone birthday! The nation wants to celebrate with you.",
		minAge = 18,
		maxAge = 100,
		isRoyalOnly = true,
		cooldown = 4,
		choices = {
		{ text = "Grand public celebration ($500K)", effects = { Happiness = 15, Money = -500000 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "The nation celebrated!", eligibility = function(state) return (state.Money or 0) >= 500000, "💸 Need $500K for celebration" end },
		{ text = "Intimate family gathering", effects = { Happiness = 20 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "A private celebration." },
		{ text = "Charitable donation instead ($1M)", effects = { Happiness = 15, Money = -1000000 }, royaltyEffect = { popularity = 20, favor = 5 }, feed = "You asked for charity donations!", eligibility = function(state) return (state.Money or 0) >= 1000000, "💸 Need $1M for charitable donation" end },
		},
	},
	{
		id = "royal_patronage_request",
		title = "🎗️ Patronage Request",
		emoji = "🎗️",
		text = "A charity has asked you to become their patron.",
		minAge = 21,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3,
		choices = {
			{ text = "Accept and champion", effects = { Happiness = 10 }, royaltyEffect = { popularity = 12, favor = 5 }, feed = "You became a passionate advocate!" },
			{ text = "Accept ceremonially", effects = { Happiness = 5 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "You lent your name." },
			{ text = "Decline", effects = { Happiness = 0 }, royaltyEffect = { popularity = -3, favor = 5 }, feed = "Too many commitments." },
		},
	},
	{
		id = "royal_scandal_erupts",
		title = "📰 Scandal Erupts!",
		emoji = "📰",
		text = "The tabloids are running an embarrassing story about you!",
		minAge = 18,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		choices = {
		{ text = "Issue dignified denial", effects = { Happiness = -10 }, royaltyEffect = { popularity = -5, scandals = 1 }, feed = "Your denial was measured." },
		{ text = "Sue for defamation ($500K)", effects = { Happiness = -15, Money = -500000 }, royaltyEffect = { popularity = -3, scandals = 1 }, feed = "You took legal action.", eligibility = function(state) return (state.Money or 0) >= 500000, "💸 Need $500K for legal fees" end },
			{ text = "Ignore it", effects = { Happiness = -5 }, royaltyEffect = { popularity = -10, scandals = 1 }, feed = "Your silence spoke volumes." },
			{ text = "Address with humor", effects = { Happiness = 5 }, royaltyEffect = { popularity = 10, favor = 5 }, feed = "Your wit won the day!" },
		},
	},
	{
		id = "christmas_speech",
		title = "📺 Annual Address",
		emoji = "📺",
		-- CRITICAL FIX: Added text variations for variety
		textVariants = {
			"Time for your annual address to the nation.",
			"The cameras are ready. Millions await your words of hope and reflection.",
			"Christmas Day. The nation gathers around their screens to hear your annual message.",
			"Your speech writers have prepared remarks, but the delivery is all you.",
			"It's broadcast time. Your Christmas message will be heard by millions worldwide.",
		},
		text = "Time for your annual address to the nation.",
		minAge = 25,
		maxAge = 100,
		isRoyalOnly = true,
		cooldown = 5, -- CRITICAL FIX: Increased from 2 to 5 to prevent spam
		conditions = { requiresFlags = { is_monarch = true } },
		choices = {
			{ text = "Uplifting and hopeful", effects = { Happiness = 10 }, royaltyEffect = { popularity = 12, favor = 5 }, feed = "Your message resonated." },
			{ text = "Serious and reflective", effects = { Happiness = 5 }, royaltyEffect = { popularity = 8, favor = 5 }, feed = "Your address was thoughtful." },
			{ text = "Personal and vulnerable", effects = { Happiness = 15 }, royaltyEffect = { popularity = 20, favor = 5 }, feed = "Your sharing touched millions!" },
		},
	},
	{
		id = "your_royal_wedding",
		title = "💒 Your Royal Wedding!",
		emoji = "💒",
		text = "Your wedding day has arrived! The world is watching!",
		minAge = 21,
		maxAge = 60,
		isRoyalOnly = true,
		oneTime = true,
		conditions = { blockedFlags = { married = true } },
		-- CRITICAL FIX: Add onComplete to properly convert partner to spouse!
		onComplete = function(state)
			state.Flags = state.Flags or {}
			state.Flags.engaged = nil
			state.Flags.has_partner = true
			if state.Relationships and state.Relationships.partner then
				local partnerGender = state.Relationships.partner.gender or "female"
				state.Relationships.partner.role = (partnerGender == "female") and "Wife" or "Husband"
				state.Relationships.partner.type = "spouse"
				state.Relationships.partner.married = true
				state.Relationships.partner.marriedYear = state.Year
			end
		end,
		choices = {
			{ text = "Traditional grand ceremony ($5M)", effects = { Happiness = 25, Money = -5000000 }, royaltyEffect = { popularity = 30, favor = 5 }, setFlags = { married = true }, feed = "A fairy tale wedding!", eligibility = function(state) return (state.Money or 0) >= 5000000, "💸 Need $5M for grand ceremony" end },
			{ text = "Modern celebration ($2M)", effects = { Happiness = 22, Money = -2000000 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { married = true }, feed = "A modern royal wedding!", eligibility = function(state) return (state.Money or 0) >= 2000000, "💸 Need $2M for modern wedding" end },
			{ text = "Private ceremony ($500K)", effects = { Happiness = 20, Money = -500000 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { married = true }, feed = "Beautifully intimate.", eligibility = function(state) return (state.Money or 0) >= 500000, "💸 Need $500K for private ceremony" end },
			-- CRITICAL FIX: FREE option to prevent hard lock!
			{ text = "Simple state-funded ceremony", effects = { Happiness = 18 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { married = true }, feed = "💒 A modest royal wedding. Some call it refreshingly modern, others disappointed." },
		},
	},
	{
		id = "royal_heir_born",
		title = "👶 Royal Heir Born!",
		emoji = "👶",
		-- Store baby gender for use in onResolve
		_babyGender = nil, -- Will be set in text function
		-- CRITICAL FIX: Personalized text based on player's country and title
		text = function(state)
			local rs = state.RoyalState or {}
			local countryName = rs.countryName or "the kingdom"
			local palace = rs.palace or "the palace"
			local gender = (state.Gender or "Male"):lower()
			local name = state.Name or "Your Highness"
			local isMonarch = state.Flags and state.Flags.is_monarch
			
			-- Random baby gender - store for later use in onResolve
			local babyGender = math.random() > 0.5 and "son" or "daughter"
			local babyTitle = (babyGender == "son") and "Prince" or "Princess"
			
			-- CRITICAL FIX #CONTINUE-21: Store baby gender in state for onResolve
			state._pendingBabyGender = (babyGender == "son") and "male" or "female"
			
			if isMonarch then
				return string.format(
					"Wonderful news from %s! You and your spouse have welcomed a beautiful baby %s into the world. The new %s will be celebrated across %s! Crowds are already gathering outside %s!",
					palace, babyGender, babyTitle, countryName, palace
				)
			else
				return string.format(
					"Congratulations! Your family has grown with the birth of a new baby %s. As a member of the royal family of %s, your child will be a %s!",
					babyGender, countryName, babyTitle
				)
			end
		end,
		minAge = 22,
		maxAge = 50,
		isRoyalOnly = true,
		maxOccurrences = 4, -- Allow up to 4 children
		cooldown = 4, -- L-024: Increased from 2 to prevent spam
		conditions = { requiresFlags = { married = true } },
		eligibility = function(state) return canHaveRoyalEvents(state) and state.Flags and state.Flags.married end,
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #CONTINUE-22: Actually CREATE the baby in relationships!
		-- Previous bug: Event just displayed text but never created the child
		-- This caused Continue as Kid to not work because there were no children!
		-- ═══════════════════════════════════════════════════════════════════════════════
		onResolve = function(state, choiceIndex)
			state.Relationships = state.Relationships or {}
			state.Flags = state.Flags or {}
			
			-- Get baby gender from stored value or random
			local babyGender = state._pendingBabyGender or (math.random() > 0.5 and "male" or "female")
			state._pendingBabyGender = nil -- Clear temp storage
			
			-- Increment child count
			state.Flags.child_count = (type(state.Flags.child_count) == "number" and state.Flags.child_count or 0) + 1
			local childNum = state.Flags.child_count
			local babyId = "child_" .. tostring(childNum)
			local babyRole = babyGender == "male" and "Son" or "Daughter"
			
			-- Royal baby names
			local boyNames = {"William", "George", "Alexander", "Charles", "Edward", "James", "Arthur", "Philip", "Henry", "Albert"}
			local girlNames = {"Charlotte", "Elizabeth", "Victoria", "Alexandra", "Catherine", "Margaret", "Diana", "Anne", "Mary", "Beatrice"}
			local namePool = babyGender == "male" and boyNames or girlNames
			
			-- Avoid duplicate names
			local existingNames = {}
			for _, rel in pairs(state.Relationships) do
				if type(rel) == "table" and rel.name then
					existingNames[rel.name:lower()] = true
				end
			end
			
			local babyName = nil
			for _, name in ipairs(namePool) do
				if not existingNames[name:lower()] then
					babyName = name
					break
				end
			end
			babyName = babyName or namePool[math.random(1, #namePool)]
			
			-- Create the royal baby with all required fields for Continue as Kid!
			state.Relationships[babyId] = {
				id = babyId,
				name = babyName,
				type = "child",
				Type = "Child",
				role = babyRole,
				isFamily = true,
				isChild = true, -- CRITICAL: Required for Continue as Kid!
				relationship = 100,
				age = 0,
				gender = babyGender,
				alive = true,
				bornAt = state.Age or 25,
				isRoyal = true,
				royalTitle = babyGender == "male" and "Prince" or "Princess",
			}
			
			-- Set parent flags
			state.Flags.has_children = true
			state.Flags.has_heir = true
			state.Flags.royal_parent = true
		end,
		choices = function(state)
			local rs = state.RoyalState or {}
			local countryName = rs.countryName or "the kingdom"
			
			return {
				{ 
					text = string.format("Grand royal announcement to all of %s!", countryName), 
					effects = { Happiness = 30 }, 
					royaltyEffect = { popularity = 25, favor = 5 }, 
					setFlags = { has_heir = true, royal_parent = true }, 
					feedText = string.format("All of %s celebrates the royal birth!", countryName),
				},
				{ 
					text = "Private bonding time with the baby first", 
					effects = { Happiness = 35 }, 
					royaltyEffect = { popularity = 15, favor = 5 }, 
					setFlags = { has_heir = true, royal_parent = true, private_birth = true }, 
					feedText = "Precious private moments with your newborn.",
				},
				{
					text = "Modern, low-key announcement on social media",
					effects = { Happiness = 25 },
					royaltyEffect = { popularity = 20, favor = 5 },
					setFlags = { has_heir = true, royal_parent = true, social_media_royal = true },
					feedText = "Your cute baby announcement broke the internet!",
				},
			}
		end,
	},
	{
		id = "constitutional_crisis",
		-- CRITICAL FIX: Kid-friendly wording
		title = "⚠️ Country in Trouble!",
		emoji = "⚠️",
		-- CRITICAL FIX: Kid-friendly wording
		text = "There's a big problem in the country and people are arguing. As the ruler, you can help!",
		minAge = 30,
		maxAge = 90,
		isRoyalOnly = true,
		oneTime = true,
		conditions = { requiresFlags = { is_monarch = true } },
		choices = {
			-- CRITICAL FIX: Kid-friendly wording
			{ text = "Stay out of it and be fair to everyone", effects = { Happiness = -10 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "You stayed neutral and didn't pick sides." },
			{ text = "Help both sides talk to each other secretly", effects = { Happiness = 5, Smarts = 10 }, royaltyEffect = { popularity = 20, favor = 5 }, feed = "Your secret help made them work things out!" },
			{ text = "Tell everyone to work together", effects = { Happiness = 10 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "Your message of teamwork touched everyone." },
		},
	},
	{
		id = "royal_philanthropy_initiative",
		title = "❤️ Philanthropy Initiative",
		emoji = "❤️",
		text = "You can make a real difference. What cause will you champion?",
		minAge = 25,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		choices = {
			{ text = "Mental health ($2M)", effects = { Happiness = 15, Money = -2000000 }, royaltyEffect = { popularity = 20, favor = 5 }, feed = "Your campaign saved lives!", eligibility = function(state) return (state.Money or 0) >= 2000000, "💸 Need $2M for mental health initiative" end },
			{ text = "Environment ($3M)", effects = { Happiness = 12, Money = -3000000 }, royaltyEffect = { popularity = 18, favor = 5 }, feed = "You're protecting the planet!", eligibility = function(state) return (state.Money or 0) >= 3000000, "💸 Need $3M for environment initiative" end },
			{ text = "Youth empowerment ($1.5M)", effects = { Happiness = 15, Money = -1500000 }, royaltyEffect = { popularity = 22, favor = 5 }, feed = "Inspiring young leaders!", eligibility = function(state) return (state.Money or 0) >= 1500000, "💸 Need $1.5M for youth initiative" end },
			-- CRITICAL FIX: FREE options to prevent hard lock!
			{ text = "Raise awareness through speeches", effects = { Happiness = 10, Smarts = 5 }, royaltyEffect = { popularity = 12, favor = 5 }, feed = "❤️ Your passionate advocacy is inspiring change! Words matter!" },
			{ text = "Volunteer your time personally", effects = { Happiness = 12, Health = -2 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "❤️ Rolling up your sleeves! The public loves seeing you in the trenches!" },
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #321: EXPANDED ROYAL PROGRESSION EVENTS
	-- More immersive royal life events for better gameplay
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "royal_council_meeting",
		title = "👑 Royal Council Meeting",
		emoji = "👑",
		text = "The royal council has convened to discuss important matters of state. Your input is requested on several key issues.",
		minAge = 21,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3,
		conditions = { requiresFlags = { is_monarch = true } },
		choices = {
			{ text = "Focus on economic reforms", effects = { Smarts = 5 }, royaltyEffect = { popularity = 8, favor = 5 }, feed = "Your economic vision impressed the council." },
			{ text = "Prioritize social welfare programs", effects = { Happiness = 8 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "The people appreciate your compassion." },
			{ text = "Strengthen military and defense", effects = { Smarts = 3, Health = 2 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "The kingdom is secure under your leadership." },
			{ text = "Delegate to your advisors", effects = { Happiness = 5 }, royaltyEffect = { popularity = -3, favor = 5 }, feed = "You trust your council to handle affairs." },
		},
	},
	{
		id = "royal_scandal_tabloids",
		title = "📰 Tabloid Attack!",
		emoji = "📰",
		text = "A tabloid newspaper has published embarrassing photos and rumors about you. The palace is in damage control mode!",
		minAge = 18,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		baseChance = 0.55,
		choices = {
			{ text = "Sue the tabloid for defamation ($500K)", effects = { Happiness = -5, Money = -500000 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "You fought back legally!", eligibility = function(state) return (state.Money or 0) >= 500000, "💸 Need $500K for legal fees" end },
			{ text = "Issue a dignified statement", effects = { Happiness = -3 }, royaltyEffect = { popularity = 8, favor = 5 }, feed = "Your grace under pressure impressed many." },
			{ text = "Ignore it completely", effects = { Happiness = -8 }, royaltyEffect = { popularity = -10, favor = 5 }, feed = "Your silence let rumors spread." },
			{ text = "Turn it into a joke on social media", effects = { Happiness = 10 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "Your sense of humor won the day!" },
		},
	},
	{
		id = "royal_investment_opportunity",
		title = "💎 Royal Investment",
		emoji = "💎",
		text = "Your financial advisors present several investment opportunities to grow the royal fortune.",
		minAge = 25,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		choices = {
			{
				text = "Invest in sustainable energy",
				effects = { Smarts = 3 },
				royaltyEffect = { popularity = 10, favor = 5 },
				feed = "A forward-thinking investment!",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.6 then
						state.Money = (state.Money or 0) + 5000000
						state:AddFeed("💰 Your green investment paid off! +$5M")
					else
						-- CRITICAL FIX #544: Prevent negative money
						state.Money = math.max(0, (state.Money or 0) - 2000000)
						state:AddFeed("📉 The investment underperformed. -$2M")
					end
				end,
			},
			{
				text = "Acquire a luxury resort",
				effects = { Happiness = 8 },
				feed = "A new vacation spot for the family!",
				onResolve = function(state)
					-- CRITICAL FIX #545: Prevent negative money on large purchase
					state.Money = math.max(0, (state.Money or 0) - 20000000)
					local roll = math.random()
					if roll < 0.5 then
						state.Money = (state.Money or 0) + 8000000
						state:AddFeed("🏖️ The resort is profitable! Annual income increased.")
					end
				end,
			},
		{
			text = "Start a charitable foundation ($10M)",
			effects = { Happiness = 15, Money = -10000000 },
			royaltyEffect = { popularity = 25, favor = 5 },
			setFlags = { royal_foundation = true },
			feed = "Your foundation will help millions!",
			eligibility = function(state) return (state.Money or 0) >= 10000000, "💸 Need $10M to start a foundation" end,
		},
			{
				text = "Keep the money in stable bonds",
				effects = { Happiness = 3 },
				feed = "Safe and steady wealth management.",
			},
		},
	},
	{
		id = "royal_pet_drama",
		title = "🐕 Royal Pet Situation",
		emoji = "🐕",
		text = "Your beloved royal pet is causing quite a stir! The palace staff have concerns.",
		minAge = 10,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		choices = {
		{ text = "The pet stays - hire more staff ($50K)", effects = { Happiness = 10, Money = -50000 }, feed = "Your loyalty to your pet is admirable!", eligibility = function(state) return (state.Money or 0) >= 50000, "💸 Need $50K for staff" end },
		{ text = "Get professional training ($20K)", effects = { Happiness = 5, Money = -20000 }, feed = "Your pet is now palace-worthy.", eligibility = function(state) return (state.Money or 0) >= 20000, "💸 Need $20K for training" end },
		{ text = "Find a loving new home", effects = { Happiness = -15 }, royaltyEffect = { popularity = -5, favor = 5 }, feed = "A hard decision but necessary." },
		{ text = "Add MORE pets! ($100K)", effects = { Happiness = 15, Money = -100000 }, royaltyEffect = { popularity = 8, favor = 5 }, feed = "The palace is now a zoo! The public loves it.", eligibility = function(state) return (state.Money or 0) >= 100000, "💸 Need $100K for more pets" end },
		},
	},
	{
		id = "royal_university_degree",
		title = "🎓 Royal Education Decision",
		emoji = "🎓",
		text = "You have the opportunity to pursue higher education at one of the world's most prestigious universities.",
		minAge = 18,
		maxAge = 25,
		isRoyalOnly = true,
		oneTime = true,
		conditions = { blockedFlags = { royal_degree = true } },
		choices = {
			{ text = "Oxford - History and Politics", effects = { Smarts = 15, Happiness = 5 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { royal_degree = true, oxford_grad = true }, feed = "You graduated from Oxford with honors!" },
			{ text = "Cambridge - Economics", effects = { Smarts = 12, Happiness = 3 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { royal_degree = true, cambridge_grad = true }, feed = "A Cambridge economist on the throne!" },
			{ text = "Harvard - International Relations", effects = { Smarts = 10, Happiness = 8 }, royaltyEffect = { popularity = 8, favor = 5 }, setFlags = { royal_degree = true, harvard_grad = true }, feed = "You expanded your global perspective." },
			{ text = "Skip university - learn through royal duties", effects = { Happiness = 5 }, royaltyEffect = { popularity = -5, favor = 5 }, setFlags = { no_university = true }, feed = "Some lessons can't be taught in classrooms." },
		},
	},
	{
		id = "royal_love_triangle",
		title = "💔 Royal Love Complications",
		emoji = "💔",
		text = "Rumors are swirling about a love triangle involving you and two eligible nobles. The tabloids are having a field day!",
		minAge = 20,
		maxAge = 40,
		isRoyalOnly = true,
		oneTime = true,
		conditions = { blockedFlags = { married = true, love_triangle_resolved = true } },
		choices = {
			{ text = "Choose the one your heart desires", effects = { Happiness = 20 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { love_triangle_resolved = true, passionate_royal = true }, feed = "Love wins! The public adores your romance." },
			{ text = "Choose the politically advantageous match", effects = { Happiness = -5, Smarts = 5 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { love_triangle_resolved = true, strategic_royal = true }, feed = "A wise choice for the kingdom." },
			{ text = "Reject both and focus on yourself", effects = { Happiness = 5 }, royaltyEffect = { popularity = -3, favor = 5 }, setFlags = { love_triangle_resolved = true, independent_royal = true }, feed = "You're not ready to settle down." },
			{ text = "Try to keep seeing both secretly", effects = { Happiness = 10 }, royaltyEffect = { popularity = -15, scandals = 1 }, setFlags = { love_triangle_resolved = true, scandalous_royal = true }, feed = "This can only end badly..." },
		},
	},
	{
		id = "royal_balcony_appearance",
		title = "👋 Balcony Appearance",
		emoji = "👋",
		text = "Thousands have gathered outside the palace for a royal occasion. Time for the famous balcony wave!",
		minAge = 12, -- CRITICAL FIX #323: Was 5, now 12 - babies shouldn't wave to crowds independently
		maxAge = 100,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		choices = {
			{ text = "Wave enthusiastically and blow kisses", effects = { Happiness = 12 }, royaltyEffect = { popularity = 10, favor = 5 }, feed = "The crowd went wild!" },
			{ text = "Maintain dignified composure", effects = { Happiness = 5 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "Regal and refined as always." },
			{ text = "Make funny faces at the kids below", effects = { Happiness = 15 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "You're the people's favorite!" },
			{ text = "Quickly retreat inside", effects = { Happiness = -5 }, royaltyEffect = { popularity = -8, favor = 5 }, feed = "The crowd was disappointed." },
		},
	},
	{
		id = "royal_state_dinner",
		title = "🍽️ State Dinner",
		emoji = "🍽️",
		text = "A foreign leader is visiting for an important state dinner. Every word and action will be scrutinized.",
		minAge = 18,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3,
		choices = {
			{ text = "Be warm and personally engaging", effects = { Happiness = 8 }, royaltyEffect = { popularity = 12, favor = 5 }, feed = "You charmed the diplomatic delegation!" },
			{ text = "Stick strictly to protocol", effects = { Smarts = 3 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "A flawless diplomatic performance." },
			{ text = "Make a bold political statement", effects = { Happiness = 5, Smarts = 5 }, royaltyEffect = { popularity = -5, favor = 5 }, feed = "Controversial but memorable." },
			{ text = "Focus on learning about their culture", effects = { Smarts = 8, Happiness = 5 }, royaltyEffect = { popularity = 10, favor = 5 }, feed = "Your cultural curiosity impressed everyone." },
		},
	},
	{
		id = "royal_hunting_trip",
		title = "🦌 Royal Hunt",
		emoji = "🦌",
		text = "The royal hunting party is being organized. Traditional sport or modern controversy?",
		minAge = 16,
		maxAge = 75,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		choices = {
			{ text = "Lead the traditional hunt", effects = { Health = 5, Happiness = 8 }, royaltyEffect = { popularity = -10, favor = 5 }, feed = "Traditionalists approved, activists didn't." },
			{ text = "Convert it to a photography safari", effects = { Happiness = 10, Smarts = 3 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "Modern and environmentally conscious!" },
			{ text = "Cancel the hunt entirely", effects = { Happiness = -3 }, royaltyEffect = { popularity = 12, favor = 5 }, feed = "Animal rights groups praised your decision." },
			{ text = "Make it a conservation education event", effects = { Happiness = 8, Smarts = 5 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { conservation_royal = true }, feed = "You turned tradition into progress!" },
		},
	},
	{
		id = "royal_secret_revealed",
		title = "🤫 Royal Secret Exposed",
		emoji = "🤫",
		text = "A palace insider has leaked information about a royal secret to the press. How do you handle this crisis?",
		minAge = 20,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3,
		baseChance = 0.45,
		choices = {
			{ text = "Get ahead of the story - own it publicly", effects = { Happiness = -10 }, royaltyEffect = { popularity = 10, favor = 5 }, feed = "Your honesty was respected." },
			{ text = "Deny everything through official channels", effects = { Happiness = -5 }, royaltyEffect = { popularity = -15, favor = 5 }, feed = "The cover-up made it worse." },
			{ text = "Fire the leaker and tighten security", effects = { Happiness = -8 }, royaltyEffect = { popularity = -5, favor = 5 }, feed = "Trust in the palace is broken." },
			{ text = "Address it with humor on social media", effects = { Happiness = 8 }, royaltyEffect = { popularity = 20, favor = 5 }, feed = "Your relatability won the day!" },
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #451: MASSIVE ROYALTY EVENT EXPANSION
	-- 25+ new events for deeper royal gameplay
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- ROYAL WEDDING DRAMA
	{
		id = "wedding_planning_crisis",
		title = "💍 Wedding Drama",
		emoji = "💍",
		text = "Your wedding planning has hit a major snag. The tabloids are calling it the 'Royal Wedding Disaster'.",
		minAge = 18,
		maxAge = 45,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { 
			requiresFlags = { engaged = true },
			blockedFlags = { married = true },
		},
		choices = {
			{ text = "Scale it back to intimate ceremony", effects = { Happiness = 10 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { intimate_wedding = true }, feed = "The simple elegance won hearts worldwide." },
			{ text = "Double down and go bigger", effects = { Happiness = 5 }, royaltyEffect = { popularity = -5, favor = 3, wealthCost = 10000000 }, setFlags = { extravagant_wedding = true }, feed = "The most expensive royal wedding in history!" },
			{ text = "Postpone until things calm down", effects = { Happiness = -10 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { postponed_wedding = true }, feed = "A wise decision to wait." },
			{ text = "Elope secretly", effects = { Happiness = 25 }, royaltyEffect = { popularity = -20, scandals = 1 }, setFlags = { eloped = true }, feed = "You shocked the world with a secret wedding!" },
		},
	},
	
	-- ROYAL BABY ANNOUNCEMENT
	{
		id = "royal_baby_announcement",
		title = "👶 Heir Announcement",
		emoji = "👶",
		text = "You're expecting a royal baby! The world awaits the announcement of the future heir.",
		minAge = 20,
		maxAge = 45,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		maxOccurrences = 4,
		conditions = { 
			requiresFlags = { married = true },
		},
		choices = {
			{ text = "Grand palace balcony announcement", effects = { Happiness = 20 }, royaltyEffect = { popularity = 25, favor = 5 }, setFlags = { traditional_announcement = true }, feed = "The nation celebrates the royal baby!" },
			{ text = "Simple social media post", effects = { Happiness = 15 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { modern_parents = true }, feed = "The tweet broke the internet!" },
			{ text = "Keep it private as long as possible", effects = { Happiness = 10 }, royaltyEffect = { popularity = -5, favor = 5 }, setFlags = { private_parents = true }, feed = "You protected your privacy." },
			{ text = "Exclusive magazine deal", effects = { Happiness = 8 }, royaltyEffect = { popularity = -10, favor = 2, wealthGain = 5000000 }, setFlags = { sold_story = true }, feed = "Selling royal news? The public is divided." },
		},
	},
	
	-- VISITING DISASTER ZONES
	{
		id = "disaster_relief_visit",
		title = "🌊 Disaster Response",
		emoji = "🌊",
		text = "A terrible natural disaster has struck. The palace wants you to visit affected areas and show support.",
		minAge = 16,
		maxAge = 85,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		maxOccurrences = 5,
		choices = {
			{ text = "Roll up sleeves and help personally", effects = { Happiness = 15, Health = -5 }, royaltyEffect = { popularity = 30, favor = 5 }, setFlags = { hands_on_royal = true }, feed = "Photos of you helping went viral!" },
			{ text = "Make a large personal donation", effects = { Happiness = 8 }, royaltyEffect = { popularity = 20, favor = 10, wealthCost = 1000000 }, setFlags = { generous_royal = true }, feed = "Your generosity was praised." },
			{ text = "Brief photo-op visit only", effects = { Happiness = 3 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "Critics called it performative." },
			{ text = "Stay away - too dangerous", effects = { Happiness = -10 }, royaltyEffect = { popularity = -25, favor = 5 }, setFlags = { absent_royal = true }, feed = "The public was disappointed by your absence." },
		},
	},
	
	-- ROYAL INVESTMENT SCANDAL
	-- CRITICAL FIX: Only triggers if player actually made risky/controversial investments!
	{
		id = "investment_scandal",
		title = "💸 Investment Controversy",
		emoji = "💸",
		text = "Journalists discovered your investments in controversial industries. This could be a PR nightmare.",
		minAge = 25,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 5,
		maxOccurrences = 2,
		-- CRITICAL FIX: Only trigger if player actually made controversial investments!
		requiresAnyFlags = { 
			risky_investor = true, 
			aggressive_investor = true,
			gambling_habit = true,
			gambling_loss = true,
			invested_crypto = true,
			invested_stocks = true,
			day_trader = true,
			high_risk_portfolio = true,
			speculative_investor = true,
		},
		-- Block if already handled this or became ethical investor
		blockedByFlags = { ethical_investor = true, ethical_investing = true },
		choices = {
			{ text = "Divest immediately and apologize", effects = { Happiness = -5 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { ethical_investor = true }, feed = "Your swift action was praised." },
			{ text = "Defend the investments as legal", effects = { Happiness = 0 }, royaltyEffect = { popularity = -15, favor = 5 }, feed = "Technically legal, but the optics were bad." },
			{ text = "Create an ethical investment fund", effects = { Happiness = 10, Smarts = 5 }, royaltyEffect = { popularity = 25, favor = 5 }, setFlags = { created_ethical_fund = true, ethical_investor = true }, feed = "You turned controversy into opportunity!" },
			{ text = "Blame your financial advisors", effects = { Happiness = -5 }, royaltyEffect = { popularity = -10, favor = 5 }, setFlags = { blamed_staff = true }, feed = "Passing the buck didn't go over well." },
		},
	},
	
	-- ROYAL SPORT EVENT
	{
		id = "major_sporting_event",
		title = "🏆 Royal Box Appearance",
		emoji = "🏆",
		text = "The national team is in the finals! Your presence in the royal box would mean everything to the players.",
		minAge = 12,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 8,
		choices = {
			{ text = "Attend and cheer enthusiastically", effects = { Happiness = 15 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "Your passion matched the crowd's!" },
			{ text = "Attend with diplomatic neutrality", effects = { Happiness = 5 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "Professional as always." },
			{ text = "Meet the team in the locker room", effects = { Happiness = 10 }, royaltyEffect = { popularity = 12, favor = 5 }, setFlags = { team_supporter = true }, feed = "The players were thrilled to meet you!" },
			{ text = "Skip it for a scheduled duty", effects = { Happiness = -8 }, royaltyEffect = { popularity = -5, favor = 5 }, feed = "Duty before fun." },
		},
	},
	
	-- ROYAL RIVALRY WITH SIBLING
	{
		id = "sibling_rivalry_public",
		title = "👥 Sibling Rivalry",
		emoji = "👥",
		text = "The tabloids have noticed tension between you and your royal sibling. They're turning it into a public feud.",
		minAge = 16,
		maxAge = 60,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		maxOccurrences = 3,
		conditions = { blockedFlags = { only_child = true } },
		choices = {
			{ text = "Public joint appearance to show unity", effects = { Happiness = 8 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { united_siblings = true }, feed = "You silenced the rumors together." },
			{ text = "Ignore the press entirely", effects = { Happiness = -5 }, royaltyEffect = { popularity = -5, favor = 5 }, feed = "The speculation continued." },
			{ text = "Leak your side of the story", effects = { Happiness = 5 }, royaltyEffect = { popularity = -10, scandals = 1 }, setFlags = { tabloid_source = true }, feed = "Playing the media game has consequences." },
			{ text = "Address it honestly in interview", effects = { Happiness = 10 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { honest_royal = true }, feed = "Your openness resonated with the public." },
		},
	},
	
	-- ROYAL INTERNATIONAL TROUBLE
	{
		id = "diplomatic_incident",
		title = "🌍 International Mix-Up",
		emoji = "🌍",
		text = "Something you said during an official visit was understood the wrong way. Now it's causing problems between countries!",
		minAge = 21,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 2,
		choices = {
			{ text = "Say sorry officially", effects = { Happiness = -10 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { apologized_diplomatically = true }, feed = "You fixed the problem by apologizing." },
			{ text = "Stand by what you said", effects = { Happiness = 5 }, royaltyEffect = { popularity = -15, favor = 5 }, setFlags = { stubborn_royal = true }, feed = "Some people admired you for not backing down, others didn't." },
			{ text = "Blame the translator", effects = { Happiness = 0 }, royaltyEffect = { popularity = 0, favor = 5 }, feed = "A handy excuse, but did anyone really believe it?" },
			{ text = "Call the other country's leader personally", effects = { Happiness = 5, Smarts = 8 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { personal_diplomacy = true }, feed = "Your personal phone call fixed everything!" },
		},
	},
	
	-- ROYAL HEALTH SCARE
	{
		id = "royal_health_scare",
		title = "🏥 Health Crisis",
		emoji = "🏥",
		text = "Rumors are spreading about your health. The palace must decide how to handle public concerns.",
		minAge = 30,
		maxAge = 95,
		isRoyalOnly = true,
		cooldown = 4,
		maxOccurrences = 2,
		choices = {
			{ text = "Full transparency about your condition", effects = { Happiness = 10, Health = 10 }, royaltyEffect = { popularity = 25, favor = 5 }, setFlags = { health_transparent = true }, feed = "The public sent overwhelming support." },
			{ text = "Brief statement, no details", effects = { Happiness = 0 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "Privacy maintained." },
			{ text = "Deny any health issues", effects = { Happiness = -10 }, royaltyEffect = { popularity = -10, favor = 5 }, feed = "The cover-up raised more questions." },
			{ text = "Advocate for the condition publicly", effects = { Happiness = 15, Health = 5 }, royaltyEffect = { popularity = 35, favor = 5 }, setFlags = { health_advocate = true }, feed = "You became a champion for awareness!" },
		},
	},
	
	-- ROYAL ARTS PATRONAGE
	{
		id = "arts_patronage_choice",
		title = "🎨 Arts Patronage",
		emoji = "🎨",
		text = "You've been asked to become patron of a major arts institution. This will shape your cultural legacy.",
		minAge = 21,
		maxAge = 80,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { arts_patron = true, music_patron = true, theater_patron = true, literature_patron = true } },
		choices = {
			{ text = "Patron of the National Gallery", effects = { Happiness = 10, Smarts = 5 }, royaltyEffect = { popularity = 12, favor = 5 }, setFlags = { arts_patron = true }, feed = "Your love of visual arts is now official." },
			{ text = "Patron of the Royal Opera", effects = { Happiness = 8, Smarts = 3 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { music_patron = true }, feed = "High culture becomes your domain." },
			{ text = "Patron of the National Theatre", effects = { Happiness = 12 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { theater_patron = true }, feed = "The stage is now your world!" },
			{ text = "Champion emerging artists instead", effects = { Happiness = 15 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { modern_patron = true }, feed = "You're bringing fresh talent to the spotlight!" },
		},
	},
	
	-- ROYAL SECURITY THREAT
	{
		id = "security_threat",
		title = "🚨 Security Breach",
		emoji = "🚨",
		text = "Security has uncovered a credible threat against you. This requires immediate action.",
		minAge = 18,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 2,
		choices = {
			{ text = "Increase security and continue duties", effects = { Happiness = -5, Health = -5 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { brave_royal = true }, feed = "Your courage under pressure impressed the nation." },
			{ text = "Temporary retreat to safe location", effects = { Happiness = -15 }, royaltyEffect = { popularity = -5, favor = 5 }, feed = "Safety first. The public understood." },
			{ text = "Address the threat publicly", effects = { Happiness = 5 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { defiant_royal = true }, feed = "You refused to be intimidated!" },
			{ text = "Make no changes - refuse to show fear", effects = { Happiness = 10, Health = -10 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { fearless_royal = true }, feed = "Brave? Or reckless? Time will tell." },
		},
	},
	
	-- ROYAL ENVIRONMENTAL CAUSE
	{
		id = "environmental_champion",
		title = "🌍 Environmental Cause",
		emoji = "🌍",
		text = "The climate crisis needs powerful voices. You could become a major advocate for the environment.",
		minAge = 16,
		maxAge = 70,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { climate_champion = true, stays_neutral = true } },
		choices = {
			{ text = "Become a global climate ambassador", effects = { Happiness = 15, Smarts = 8 }, royaltyEffect = { popularity = 25, favor = 5 }, setFlags = { climate_champion = true }, feed = "You're now a face of the climate movement!" },
			{ text = "Start with your own estates going green", effects = { Happiness = 10 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { eco_estates = true }, feed = "Leading by example with green palaces." },
			{ text = "Focus on ocean conservation", effects = { Happiness = 12, Smarts = 5 }, royaltyEffect = { popularity = 18, favor = 5 }, setFlags = { ocean_advocate = true }, feed = "The seas have a royal protector now!" },
			{ text = "Stay politically neutral on this", effects = { Happiness = -5 }, royaltyEffect = { popularity = -10, favor = 5 }, setFlags = { stays_neutral = true }, feed = "Critics called you out of touch." },
		},
	},
	
	-- ROYAL MEMOIR OFFER
	{
		id = "memoir_offer",
		title = "📚 Memoir Deal",
		emoji = "📚",
		text = "A major publisher offers millions for your memoir. But what secrets might you reveal?",
		minAge = 35,
		maxAge = 80,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { wrote_memoir = true } },
		choices = {
			{ text = "Tell everything - no secrets!", effects = { Happiness = 20 }, royaltyEffect = { popularity = -30, favor = 5, wealthGain = 20000000, scandals = 2 }, setFlags = { wrote_memoir = true, tell_all = true }, feed = "Your explosive book shocked the royal family!" },
			{ text = "Write a carefully curated story", effects = { Happiness = 10 }, royaltyEffect = { popularity = 10, favor = 3, wealthGain = 8000000 }, setFlags = { wrote_memoir = true, careful_memoir = true }, feed = "A bestseller that revealed nothing too damaging." },
			{ text = "Donate proceeds to charity", effects = { Happiness = 15 }, royaltyEffect = { popularity = 25, favor = 8, wealthGain = 0 }, setFlags = { wrote_memoir = true, charitable_memoir = true }, feed = "Your selfless gesture won hearts." },
			{ text = "Decline - some things should stay private", effects = { Happiness = 5 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { no_memoir = true }, feed = "You value privacy over profit." },
		},
	},
	
	-- ROYAL CORONATION
	{
		id = "coronation_ceremony",
		title = "👑 Coronation Day",
		emoji = "👑",
		text = "The day has finally come. Your coronation will be watched by billions around the world.",
		minAge = 18,
		maxAge = 90,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { 
			requiresFlags = { is_monarch = true },
			blockedFlags = { coronation_complete = true },
		},
		choices = {
			{ text = "Full traditional ceremony", effects = { Happiness = 25 }, royaltyEffect = { popularity = 20, favor = 25, wealthCost = 50000000 }, setFlags = { coronation_complete = true, traditional_coronation = true }, feed = "A coronation for the ages!" },
			{ text = "Modernized slimmed-down ceremony", effects = { Happiness = 20 }, royaltyEffect = { popularity = 25, favor = 25, wealthCost = 10000000 }, setFlags = { coronation_complete = true, modern_coronation = true }, feed = "A new kind of monarch for a new era." },
			{ text = "Include multicultural elements", effects = { Happiness = 22, Smarts = 5 }, royaltyEffect = { popularity = 30, favor = 30, wealthCost = 30000000 }, setFlags = { coronation_complete = true, inclusive_coronation = true }, feed = "Your inclusive ceremony united the nation!" },
			{ text = "Private ceremony - reject the spectacle", effects = { Happiness = 10 }, royaltyEffect = { popularity = -15, favor = 10, wealthCost = 1000000 }, setFlags = { coronation_complete = true, private_coronation = true }, feed = "A monarch without fanfare. Unusual but respected by some." },
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #464: ADDITIONAL ROYALTY EVENTS FOR DEEPER GAMEPLAY
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- ROYAL MILITARY SERVICE
	-- CRITICAL FIX: Actually enlist the royal in a military job!
	-- User complaint: "for royal military service ensure it actually puts u in"
	{
		id = "royal_military_service",
		title = "⚔️ Military Service",
		emoji = "⚔️",
		text = function(state)
			local name = (state.FirstName or state.Name or "Your Highness")
			return "The nation expects royals to serve in the military, " .. name .. ". It's time to decide your path. Will you follow in the footsteps of generations of royal warriors?"
		end,
		minAge = 18,
		maxAge = 25,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { military_service = true, avoided_military = true } },
		eligibility = function(state) return isRoyal(state) end,
		choices = {
			{ 
				text = "🪖 Join the Army - Ground forces!", 
				effects = { Happiness = 10, Health = 15 }, 
				royaltyEffect = { popularity = 20, favor = 5 }, 
				setFlags = { military_service = true, army_royal = true, is_military = true, in_military = true }, 
				feed = "You trained with the Army. Respected.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.military_service = true
					state.Flags.is_military = true
					state.Flags.in_military = true
					state.Flags.military = true
					state.Flags.soldier = true
					state.Flags.army_royal = true
					state.Flags.military_branch = "Royal Army"
					state.Flags.employed = true
					state.Flags.has_job = true
					state.Flags.basic_training_complete = true
					state.Flags.active_duty = true
					
					state.CurrentJob = {
						id = "royal_army_officer",
						name = "Royal Army Officer",
						title = "Lieutenant (Royal Commission)",
						company = "Royal Army",
						emoji = "🪖",
						salary = 55000,
						category = "military"
					}
					
					if state.AddFeed then
						state:AddFeed("🪖 Lieutenant " .. (state.LastName or "Royal") .. " reporting for duty! Your military career in the Royal Army begins.")
					end
				end,
			},
			{ 
				text = "⚓ Join the Navy - Rule the seas!", 
				effects = { Happiness = 12, Health = 12 }, 
				royaltyEffect = { popularity = 18, favor = 5 }, 
				setFlags = { military_service = true, navy_royal = true, is_military = true, in_military = true }, 
				feed = "A seafaring royal. Traditional and noble.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.military_service = true
					state.Flags.is_military = true
					state.Flags.in_military = true
					state.Flags.military = true
					state.Flags.navy_royal = true
					state.Flags.military_branch = "Royal Navy"
					state.Flags.employed = true
					state.Flags.has_job = true
					state.Flags.basic_training_complete = true
					state.Flags.active_duty = true
					
					state.CurrentJob = {
						id = "royal_navy_officer",
						name = "Royal Navy Officer",
						title = "Sub-Lieutenant (Royal Commission)",
						company = "Royal Navy",
						emoji = "⚓",
						salary = 55000,
						category = "military"
					}
					
					if state.AddFeed then
						state:AddFeed("⚓ Sub-Lieutenant " .. (state.LastName or "Royal") .. " sets sail! Your naval career begins.")
					end
				end,
			},
			{ 
				text = "✈️ Join the Air Force - Become a pilot!", 
				effects = { Happiness = 15, Smarts = 5 }, 
				royaltyEffect = { popularity = 22, favor = 5 }, 
				setFlags = { military_service = true, pilot_royal = true, pilot = true, is_military = true, in_military = true }, 
				feed = "A royal pilot! The photos are incredible.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.military_service = true
					state.Flags.is_military = true
					state.Flags.in_military = true
					state.Flags.military = true
					state.Flags.pilot = true
					state.Flags.pilot_royal = true
					state.Flags.military_branch = "Royal Air Force"
					state.Flags.employed = true
					state.Flags.has_job = true
					state.Flags.basic_training_complete = true
					state.Flags.active_duty = true
					
					state.CurrentJob = {
						id = "royal_raf_pilot",
						name = "RAF Pilot",
						title = "Flying Officer (Royal Commission)",
						company = "Royal Air Force",
						emoji = "✈️",
						salary = 65000,
						category = "military"
					}
					
					if state.AddFeed then
						state:AddFeed("✈️ Flying Officer " .. (state.LastName or "Royal") .. " earns their wings! The sky is yours!")
					end
				end,
			},
			{ 
				text = "❌ Skip military service", 
				effects = { Happiness = 5 }, 
				royaltyEffect = { popularity = -15, favor = 5 }, 
				setFlags = { avoided_military = true, declined_service = true }, 
				feed = "Critics questioned your patriotism.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.avoided_military = true
					state.Flags.declined_service = true
					if state.AddFeed then
						state:AddFeed("❌ You declined to serve. Tradition-breaker or modern royal? The debate rages.")
					end
				end,
			},
		},
	},
	
	-- ROYAL TOUR
	{
		id = "royal_world_tour",
		title = "🌍 World Tour",
		emoji = "🌍",
		text = "You're going on an official world tour to represent the royal family in other countries!",
		minAge = 21,
		maxAge = 70,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 4,
		choices = {
			{ text = "Focus on charity and humanitarian causes", effects = { Happiness = 15 }, royaltyEffect = { popularity = 25, favor = 5 }, setFlags = { humanitarian_tour = true }, feed = "Your compassion touched millions worldwide." },
			{ text = "Emphasize trade and diplomacy", effects = { Happiness = 8, Smarts = 8 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { diplomatic_tour = true }, feed = "You strengthened international ties." },
			{ text = "Connect with the diaspora", effects = { Happiness = 12 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { diaspora_champion = true }, feed = "Expats felt connected to home through you." },
			{ text = "Make it a low-key private tour", effects = { Happiness = 10 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "Less fanfare, more genuine connections." },
		},
	},
	
	-- ARRANGED MARRIAGE PROPOSAL
	{
		id = "arranged_marriage_proposal",
		title = "💍 Arranged Match",
		emoji = "💍",
		text = "Your family wants you to meet someone special. Marrying them could help the royal family make new friends with other countries!",
		minAge = 21,
		maxAge = 40,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { blockedFlags = { married = true } },
		choices = {
			{ text = "Accept for duty to the crown", effects = { Happiness = -5 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { arranged_marriage = true }, feed = "A match made for politics, not passion." },
			{ text = "Decline and marry for love", effects = { Happiness = 20 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { married_for_love = true }, feed = "You chose your heart over politics." },
			{ text = "Request time to get to know them", effects = { Happiness = 5 }, royaltyEffect = { popularity = 8, favor = 5 }, setFlags = { considering_match = true }, feed = "A modern approach to an old tradition." },
			{ text = "Cause a scandal by dating someone else", effects = { Happiness = 15 }, royaltyEffect = { popularity = -20, scandals = 1 }, setFlags = { rebellious_royal = true }, feed = "The tabloids are having a field day!" },
		},
	},
	
	-- ROYAL ILLNESS PUBLIC ANNOUNCEMENT
	{
		id = "royal_illness_announcement",
		title = "🏥 Health Announcement",
		emoji = "🏥",
		text = "You're facing a health challenge. The palace must decide whether to inform the public.",
		minAge = 35,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 5,
		maxOccurrences = 1,
		choices = {
			{ text = "Full transparency about your condition", effects = { Happiness = 10, Health = 10 }, royaltyEffect = { popularity = 30, favor = 5 }, setFlags = { health_advocate = true }, feed = "Your courage inspired millions." },
			{ text = "Brief statement, minimal details", effects = { Happiness = 0 }, royaltyEffect = { popularity = 10, favor = 5 }, feed = "Privacy maintained, concern addressed." },
			{ text = "Complete media blackout", effects = { Happiness = -10 }, royaltyEffect = { popularity = -15, favor = 5 }, feed = "Rumors spread. The silence was worse." },
		},
	},
	
	-- ROYAL SCANDAL RESPONSE
	{
		id = "major_royal_scandal",
		title = "📰 Major Scandal",
		emoji = "📰",
		text = "A significant scandal involving you has erupted. How do you respond?",
		minAge = 18,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 4,
		maxOccurrences = 2,
		choices = {
			{ text = "Address it head-on in a public interview", effects = { Happiness = 5 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { faced_scandal = true }, feed = "Your honesty helped contain the damage." },
			{ text = "Let lawyers handle everything", effects = { Happiness = -5 }, royaltyEffect = { popularity = -10, favor = 2, wealthCost = 5000000 }, feed = "Legal but cold. People wanted humanity." },
			{ text = "Retreat and wait for it to blow over", effects = { Happiness = -15 }, royaltyEffect = { popularity = -20, favor = 5 }, feed = "It didn't blow over. The story grew." },
			{ text = "Apologize and commit to change", effects = { Happiness = 10 }, royaltyEffect = { popularity = 25, favor = 5 }, setFlags = { apologized_royal = true }, feed = "Your humility won back public support." },
		},
	},
	
	-- ROYAL PET
	{
		id = "royal_pet_moment",
		title = "🐕 Royal Pet",
		emoji = "🐕",
		text = "Your beloved royal pet has become famous! The public loves seeing your furry companion.",
		minAge = 10,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		maxOccurrences = 3,
		choices = {
		{ text = "Feature them in official photos", effects = { Happiness = 15 }, royaltyEffect = { popularity = 12, favor = 5 }, setFlags = { pet_parent = true }, feed = "The nation has a new favorite royal pet!" },
		{ text = "Start a pet charity in their name ($50K)", effects = { Happiness = 12, Money = -50000 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { animal_advocate = true }, feed = "Your charity helps animals nationwide.", eligibility = function(state) return (state.Money or 0) >= 50000, "💸 Need $50K for charity" end },
			{ text = "Keep your pet life private", effects = { Happiness = 8 }, royaltyEffect = { popularity = 3, favor = 5 }, feed = "Some things are just for you." },
		},
	},
	
	-- PALACE RENOVATION
	{
		id = "palace_renovation",
		title = "🏰 Palace Renovation",
		emoji = "🏰",
		text = "The palace needs major renovations. The cost will be debated publicly.",
		minAge = 25,
		maxAge = 85,
		isRoyalOnly = true,
		oneTime = true,
		maxOccurrences = 1,
		conditions = { requiresFlags = { is_monarch = true } },
		choices = {
			{ text = "Use public funds - it's national heritage", effects = { Happiness = 5 }, royaltyEffect = { popularity = -15, favor = 3, wealthCost = 0 }, setFlags = { used_public_funds = true }, feed = "Taxpayers weren't happy about the cost." },
			{ text = "Pay from personal fortune", effects = { Happiness = 10 }, royaltyEffect = { popularity = 25, favor = 12, wealthCost = 100000000 }, setFlags = { paid_personally = true }, feed = "Your generosity impressed the nation." },
			{ text = "Open the palace to tourists to fund it", effects = { Happiness = 8, Smarts = 5 }, royaltyEffect = { popularity = 20, favor = 10, wealthCost = 20000000 }, setFlags = { tourist_palace = true }, feed = "Crowds can now see the royal home!" },
			{ text = "Delay indefinitely", effects = { Happiness = -5 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "The palace crumbles a bit more." },
		},
	},
}

-- ════════════════════════════════════════════════════════════════════════════
-- UTILITY FUNCTIONS
-- ════════════════════════════════════════════════════════════════════════════

function RoyaltyEvents.getCountryById(countryId)
	for _, country in ipairs(RoyaltyEvents.RoyalCountries) do
		if country.id == countryId then
			return country
		end
	end
	return RoyaltyEvents.RoyalCountries[1] -- Default to UK
end

function RoyaltyEvents.getRandomCountry()
	return RoyaltyEvents.RoyalCountries[math.random(1, #RoyaltyEvents.RoyalCountries)]
end

function RoyaltyEvents.getRoyalTitle(countryId, gender, isMonarch)
	local country = RoyaltyEvents.getCountryById(countryId)
	local genderKey = (gender or "Male"):lower()
	if genderKey ~= "male" and genderKey ~= "female" then
		genderKey = "male"
	end
	
	if isMonarch then
		return country.titles[genderKey].monarch
	else
		return country.titles[genderKey].heir
	end
end

function RoyaltyEvents.getRandomDuty(age, isMonarch)
	local availableDuties = {}
	for _, duty in ipairs(RoyaltyEvents.RoyalDuties) do
		if age >= (duty.minAge or 0) then
			if duty.requiresMonarch then
				if isMonarch then
					table.insert(availableDuties, duty)
				end
			else
				table.insert(availableDuties, duty)
			end
		end
	end
	
	if #availableDuties == 0 then
		return nil
	end
	
	return availableDuties[math.random(1, #availableDuties)]
end

function RoyaltyEvents.getRandomScandal()
	return RoyaltyEvents.RoyalScandals[math.random(1, #RoyaltyEvents.RoyalScandals)]
end

function RoyaltyEvents.getEventsForAge(age, flags)
	local availableEvents = {}
	
	for _, event in ipairs(RoyaltyEvents.LifeEvents) do
		local meetsAge = age >= (event.minAge or 0) and age <= (event.maxAge or 999)
		local meetsConditions = true
		
		if event.conditions then
			if event.conditions.requiresFlags then
				for flag, value in pairs(event.conditions.requiresFlags) do
					if value == nil then
						-- Flag must not exist
						if flags[flag] then
							meetsConditions = false
							break
						end
					elseif flags[flag] ~= value then
						meetsConditions = false
						break
					end
				end
			end
			if event.conditions.blockedFlags then
				for flag, value in pairs(event.conditions.blockedFlags) do
					if flags[flag] == value then
						meetsConditions = false
						break
					end
				end
			end
		end
		
		if meetsAge and meetsConditions then
			table.insert(availableEvents, event)
		end
	end
	
	return availableEvents
end

function RoyaltyEvents.initializeRoyalState(lifeState, countryId, gender)
	local country = RoyaltyEvents.getCountryById(countryId)
	local title = RoyaltyEvents.getRoyalTitle(countryId, gender, false)
	
	-- Calculate starting wealth
	local wealthRange = country.startingWealth or { min = 10000000, max = 100000000 }
	local startingWealth = math.random(wealthRange.min, wealthRange.max)
	
	-- CRITICAL FIX: Most royalty gamepass players want to BE the heir, not #5 in line!
	-- Set default lineOfSuccession to 1 (direct heir) for better gameplay
	-- User complaint: "IM ROYALTY BUT NEVER BECOME KING STUCK AT #4"
	local startingLineOfSuccession = 1 -- Default to direct heir (best gameplay experience)
	-- 30% chance to be 2nd in line (realistic - could have an older sibling)
	if math.random(100) <= 30 then
		startingLineOfSuccession = 2
	end
	
	lifeState.RoyalState = {
		isRoyal = true,
		isMonarch = false,
		country = country.id,
		countryName = country.name,
		countryEmoji = country.emoji,
		palace = country.palace,
		title = title,
		lineOfSuccession = startingLineOfSuccession,
		popularity = 75 + math.random(-10, 10),
		scandals = 0,
		dutiesCompleted = 0,
		dutyStreak = 0,
		reignYears = 0,
		wealth = startingWealth,
		awards = {},
		charitiesPatronized = {},
		stateVisits = {},
		parentAgeGap = math.random(25, 35), -- CRITICAL FIX: Set parent age gap at birth!
	}
	
	-- Set player money
	lifeState.Money = startingWealth
	
	-- Set flags
	-- CRITICAL FIX: Set BOTH is_royalty AND is_royal for consistency!
	-- Some helper functions check is_royal, others check is_royalty
	lifeState.Flags = lifeState.Flags or {}
	lifeState.Flags.is_royalty = true
	lifeState.Flags.is_royal = true  -- CRITICAL FIX: Also set is_royal!
	lifeState.Flags.born_royal = true  -- CRITICAL FIX: Born into royalty flag
	lifeState.Flags.royal_birth = true
	lifeState.Flags.royal_country = country.id
	lifeState.Flags.wealthy_family = true
	lifeState.Flags.upper_class = true
	lifeState.Flags.famous_family = true
	
	return true, string.format("Born as %s of %s!", title, country.name)
end

function RoyaltyEvents.processYearlyRoyalUpdates(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return {}
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #CRASH-1: Initialize ALL numeric fields with defaults!
	-- User complaint: "attempt to compare number < nil" crashes every year after becoming royalty
	-- Problem: When becoming royalty via marriage, many fields are never set, causing nil compares
	-- Solution: Ensure EVERY numeric field has a default value BEFORE any comparisons
	-- ═══════════════════════════════════════════════════════════════════════════════
	royalState.popularity = tonumber(royalState.popularity) or 50
	royalState.lineOfSuccession = tonumber(royalState.lineOfSuccession) or 99  -- Far from throne by default (consort)
	royalState.reignYears = tonumber(royalState.reignYears) or 0
	royalState.dutiesCompleted = tonumber(royalState.dutiesCompleted) or 0
	royalState.dutyStreak = tonumber(royalState.dutyStreak) or 0
	royalState.scandals = tonumber(royalState.scandals) or 0
	royalState.wealth = tonumber(royalState.wealth) or 0
	royalState.parentAgeGap = tonumber(royalState.parentAgeGap) or 28
	royalState.isMonarch = royalState.isMonarch or false
	royalState.isRoyal = true  -- Ensure this is set
	
	-- Boolean field defaults
	royalState.cameOfAge = royalState.cameOfAge or false
	royalState.fullyAdult = royalState.fullyAdult or false
	
	local events = {}
	local age = lifeState.Age or 0
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #29: Age-based title progression
	-- Update royal title based on age (e.g., Prince → Crown Prince at age 18)
	-- ═══════════════════════════════════════════════════════════════════════════════
	local oldTitle = royalState.title
	RoyaltyEvents.updateRoyalTitle(lifeState)
	if royalState.title ~= oldTitle and royalState.title then
		table.insert(events, {
			type = "title_change",
			message = string.format("👑 Your title has changed! You are now %s!", royalState.title),
		})
	end
	
	-- CRITICAL FIX #29: Coming of age milestones
	if age == 18 and not royalState.cameOfAge then
		royalState.cameOfAge = true
		royalState.popularity = math.min(100, royalState.popularity + 5)
		table.insert(events, {
			type = "coming_of_age",
			message = "🎂 You have come of age! You can now perform adult royal duties.",
		})
		lifeState.Flags = lifeState.Flags or {}
		lifeState.Flags.royal_adult = true
	elseif age == 21 and not royalState.fullyAdult then
		royalState.fullyAdult = true
		royalState.popularity = math.min(100, royalState.popularity + 3)
		table.insert(events, {
			type = "full_adulthood",
			message = "🎉 At 21, you are now a full adult member of the royal family!",
		})
	end
	
	-- Passive popularity decay
	-- CRITICAL FIX #304: Only show this message occasionally (25% chance) to prevent spam
	-- Also only apply decay if popularity is above 30 (prevents kicking players when already low)
	-- CRITICAL FIX #324: Only show advisor message for age 12+ (babies don't get advisor suggestions!)
	if royalState.dutiesCompleted == 0 and royalState.popularity > 30 and age >= 12 then
		royalState.popularity = math.max(0, royalState.popularity - 2)
		-- Only show the message 25% of the time to prevent annoying spam
		if math.random(100) <= 25 then
			table.insert(events, {
				type = "popularity_decay",
				message = "💭 A royal advisor suggests making more public appearances to maintain popularity.",
			})
		end
	elseif age < 12 and royalState.popularity > 30 then
		-- CRITICAL FIX #324: For young royals, popularity naturally stays stable (they're cute!)
		-- No decay for children under 12 - they don't need to do public duties
	end
	
	-- Reset yearly counters
	royalState.dutiesCompleted = 0
	
	-- Reign years for monarchs
	if royalState.isMonarch then
		royalState.reignYears = royalState.reignYears + 1
		
		-- Long reign bonuses
		if royalState.reignYears == 25 then
			royalState.popularity = math.min(100, royalState.popularity + 10)
			table.insert(events, {
				type = "jubilee",
				message = "🎉 Silver Jubilee! 25 years on the throne!",
			})
		elseif royalState.reignYears == 50 then
			royalState.popularity = math.min(100, royalState.popularity + 15)
			table.insert(events, {
				type = "jubilee",
				message = "🎉 Golden Jubilee! 50 years on the throne!",
			})
		elseif royalState.reignYears == 70 then
			royalState.popularity = math.min(100, royalState.popularity + 20)
			table.insert(events, {
				type = "jubilee",
				message = "🎉 Platinum Jubilee! 70 years on the throne!",
			})
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Improved succession advancement for better gameplay!
	-- User complaint: "progression into king/prince is pretty buggy"
	-- Increased chances significantly so players don't wait decades
	-- ═══════════════════════════════════════════════════════════════════════════════
	if not royalState.isMonarch and royalState.lineOfSuccession > 1 then
		-- IMPROVED: Much higher chances to move up!
		local advanceChance = 8 -- base chance (was 5)
		if royalState.lineOfSuccession == 2 then
			advanceChance = 25 -- 2nd in line has 25% chance (was 15) - fast path to crown!
		elseif royalState.lineOfSuccession == 3 then
			advanceChance = 18 -- 3rd in line has 18% chance (was 12)
		elseif royalState.lineOfSuccession <= 5 then
			advanceChance = 14 -- 4th-5th has 14% chance (was 10)
		end
		
		-- BONUS: Older heirs advance faster (older siblings more likely to pass/abdicate)
		if age >= 40 then advanceChance = advanceChance + 5 end
		if age >= 50 then advanceChance = advanceChance + 5 end
		
		if math.random(100) <= advanceChance then
			local oldLine = royalState.lineOfSuccession
			royalState.lineOfSuccession = royalState.lineOfSuccession - 1
			-- CRITICAL FIX #29: Update title after succession change
			RoyaltyEvents.updateRoyalTitle(lifeState)
			
			-- Varied reasons for succession
			local reasons = {
				" Your older sibling has passed away unexpectedly.",
				" The royal ahead of you renounced their claim.",
				" A succession scandal removed the heir before you.",
				-- CRITICAL FIX: Kid-friendly wording
				" Your sibling has given up their place in line.",
				" The previous heir married a commoner and lost their place.",
				" A constitutional change altered the line of succession.",
			}
			local reason = reasons[math.random(#reasons)]
			
			table.insert(events, {
				type = "succession",
				message = string.format("👑 You moved up to #%d in line for the throne!%s You are now %s.", royalState.lineOfSuccession, reason, royalState.title),
			})
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Improved coronation timing for better gameplay!
	-- User complaint: "progression into king/prince is pretty buggy"
	-- Problem: Parent death chances were TOO LOW (3% at 60+, waiting 30+ years)
	-- Solution: Increased chances AND added abdication possibility
	-- ═══════════════════════════════════════════════════════════════════════════════
	if not royalState.isMonarch and royalState.lineOfSuccession == 1 and age >= 21 then
		-- Get parent monarch's estimated age (player age + ~25-30 years)
		local parentMonarchAge = age + (royalState.parentAgeGap or 28)
		
		-- IMPROVED: Higher chances for better gameplay experience!
		-- Still realistic, but won't make players wait 40+ years
		local deathChance = 0
		local abdicationChance = 0  -- New: parent can abdicate too!
		
		if parentMonarchAge >= 95 then
			deathChance = 70 -- Very high at 95+
		elseif parentMonarchAge >= 90 then
			deathChance = 50 -- High at 90+
			abdicationChance = 10  -- May choose to abdicate
		elseif parentMonarchAge >= 85 then
			deathChance = 35 -- Moderate-high at 85+
			abdicationChance = 15  -- More likely to abdicate
		elseif parentMonarchAge >= 80 then
			deathChance = 25 -- Moderate at 80+
			abdicationChance = 10
		elseif parentMonarchAge >= 75 then
			deathChance = 15 -- Decent chance at 75+
			abdicationChance = 8
		elseif parentMonarchAge >= 70 then
			deathChance = 10 -- Some chance at 70+
			abdicationChance = 5
		elseif parentMonarchAge >= 65 then
			deathChance = 6  -- Small chance at 65+
		elseif parentMonarchAge >= 60 then
			deathChance = 3  -- Rare at 60+
		end
		
		-- Check for death first
		if deathChance > 0 and math.random(100) <= deathChance then
			lifeState.Flags = lifeState.Flags or {}
			lifeState.Flags.throne_ready = true
			lifeState.Flags.is_heir = true
			lifeState.Flags.parent_monarch_deceased = true
			royalState.parentMonarchDeceased = true
			table.insert(events, {
				type = "monarch_death",
				message = "👑 The monarch has passed away. You are now heir to the throne and coronation awaits!",
			})
		-- Check for abdication (alternative path!)
		elseif abdicationChance > 0 and not lifeState.Flags.parent_abdicated and math.random(100) <= abdicationChance then
			lifeState.Flags = lifeState.Flags or {}
			lifeState.Flags.throne_ready = true
			lifeState.Flags.is_heir = true
			lifeState.Flags.parent_abdicated = true
			lifeState.Flags.parent_monarch_deceased = true  -- Flag for coronation eligibility
			royalState.parentMonarchDeceased = true
			table.insert(events, {
				type = "monarch_abdication",
				-- CRITICAL FIX: Kid-friendly wording - "abdicate" -> "step down"
				message = "👑 The ruler has decided to step down! They have chosen to pass the crown to you. Your crowning ceremony awaits!",
			})
		-- Health warning (teaser)
		elseif parentMonarchAge >= 70 and not lifeState.Flags.monarch_health_warned and math.random(100) <= 20 then
			lifeState.Flags = lifeState.Flags or {}
			lifeState.Flags.monarch_health_warned = true
			table.insert(events, {
				type = "succession_warning",
				message = "👑 The current monarch's health is declining. You may need to prepare for the throne.",
			})
		end
	end
	
	-- Random scandal chance
	if math.random(100) <= 3 then
		local scandal = RoyaltyEvents.getRandomScandal()
		if scandal then
			royalState.scandals = royalState.scandals + 1
			local popLoss = math.random(scandal.popularityLoss.min, scandal.popularityLoss.max)
			royalState.popularity = math.max(0, royalState.popularity - popLoss)
			table.insert(events, {
				type = "scandal",
				message = "📰 SCANDAL: " .. scandal.name .. " - " .. scandal.description,
				scandalId = scandal.id,
			})
		end
	end
	
	return events
end

function RoyaltyEvents.completeDuty(lifeState, dutyId)
	local royalState = lifeState.RoyalState
	if not royalState then
		return false, "Not royalty"
	end
	
	local duty = nil
	for _, d in ipairs(RoyaltyEvents.RoyalDuties) do
		if d.id == dutyId then
			duty = d
			break
		end
	end
	
	if not duty then
		return false, "Unknown duty"
	end
	
	-- Check age requirement
	if lifeState.Age < (duty.minAge or 0) then
		return false, "Too young for this duty"
	end
	
	-- Check monarch requirement
	if duty.requiresMonarch and not royalState.isMonarch then
		return false, "Only the monarch can perform this duty"
	end
	
	-- Apply costs
	if duty.wealthCost then
		if lifeState.Money < duty.wealthCost then
			return false, "Not enough money"
		end
		lifeState.Money = lifeState.Money - duty.wealthCost
	end
	
	if duty.charityCost then
		lifeState.Money = lifeState.Money - duty.charityCost
	end
	
	if duty.donationAmount then
		lifeState.Money = lifeState.Money - duty.donationAmount
	end
	
	-- Apply popularity effect
	local popGain = math.random(duty.popularityEffect.min, duty.popularityEffect.max)
	royalState.popularity = math.min(100, royalState.popularity + popGain)
	royalState.dutiesCompleted = royalState.dutiesCompleted + 1
	royalState.dutyStreak = royalState.dutyStreak + 1
	
	-- Streak bonus
	if royalState.dutyStreak >= 5 then
		royalState.popularity = math.min(100, royalState.popularity + 5)
	end
	
	return true, string.format("✅ Completed: %s (+%d popularity)", duty.name, popGain)
end

function RoyaltyEvents.becomeMonarch(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState then
		return false, "Not royalty"
	end
	
	if royalState.isMonarch then
		return false, "Already a monarch"
	end
	
	local country = RoyaltyEvents.getCountryById(royalState.country)
	local gender = lifeState.Gender or "Male"
	local monarchTitle = RoyaltyEvents.getRoyalTitle(royalState.country, gender, true)
	
	royalState.isMonarch = true
	royalState.title = monarchTitle
	royalState.lineOfSuccession = 0
	royalState.reignYears = 0
	royalState.popularity = math.min(100, royalState.popularity + 20)
	
	-- Set flags
	lifeState.Flags.is_monarch = true
	lifeState.Flags.crowned = true
	
	return true, string.format("👑 Long live %s %s of %s!", monarchTitle, lifeState.Name or "Your Majesty", country.name)
end

function RoyaltyEvents.abdicate(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState then
		return false, "Not royalty"
	end
	
	royalState.isMonarch = false
	royalState.popularity = math.max(0, royalState.popularity - 30)
	
	lifeState.Flags.abdicated = true
	lifeState.Flags.is_monarch = nil
	lifeState.Flags.former_monarch = true
	
	-- CRITICAL FIX: Kid-friendly wording
	return true, "You have given up the throne."
end

-- ════════════════════════════════════════════════════════════════════════════
-- SERIALIZATION
-- ════════════════════════════════════════════════════════════════════════════

function RoyaltyEvents.serializeRoyalState(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState then
		return {
			isRoyal = false,
		}
	end
	
	return {
		isRoyal = royalState.isRoyal,
		isMonarch = royalState.isMonarch,
		country = royalState.country,
		countryName = royalState.countryName,
		countryEmoji = royalState.countryEmoji,
		palace = royalState.palace,
		title = royalState.title,
		lineOfSuccession = royalState.lineOfSuccession,
		popularity = royalState.popularity,
		scandals = royalState.scandals,
		dutiesCompleted = royalState.dutiesCompleted,
		reignYears = royalState.reignYears,
		wealth = royalState.wealth,
	}
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #15: ROYAL RANK/TITLE PROGRESSION SYSTEM
-- Handles progression from Prince/Princess → Crown Prince/Princess → King/Queen
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.TitleProgression = {
	male = {
		{ title = "Prince", lineOfSuccession = 6, ageMin = 0 },
		{ title = "Prince", lineOfSuccession = 5, ageMin = 0 },
		{ title = "Prince", lineOfSuccession = 4, ageMin = 0 },
		{ title = "Prince", lineOfSuccession = 3, ageMin = 0 },
		{ title = "Crown Prince", lineOfSuccession = 2, ageMin = 16 },
		{ title = "Crown Prince", lineOfSuccession = 1, ageMin = 18 },
		{ title = "King", lineOfSuccession = 0, ageMin = 21, isMonarch = true },
	},
	female = {
		{ title = "Princess", lineOfSuccession = 6, ageMin = 0 },
		{ title = "Princess", lineOfSuccession = 5, ageMin = 0 },
		{ title = "Princess", lineOfSuccession = 4, ageMin = 0 },
		{ title = "Princess", lineOfSuccession = 3, ageMin = 0 },
		{ title = "Crown Princess", lineOfSuccession = 2, ageMin = 16 },
		{ title = "Crown Princess", lineOfSuccession = 1, ageMin = 18 },
		{ title = "Queen", lineOfSuccession = 0, ageMin = 21, isMonarch = true },
	},
}

function RoyaltyEvents.updateRoyalTitle(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return nil
	end
	
	local gender = (lifeState.Gender or "Male"):lower()
	local progression = RoyaltyEvents.TitleProgression[gender] or RoyaltyEvents.TitleProgression.male
	local age = lifeState.Age or 0
	local line = royalState.lineOfSuccession or 99
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Handle consorts (people who married INTO royalty)
	-- User bug: "I married royalty but my title never changes"
	-- Consorts (lineOfSuccession = 99) need special title handling
	-- ═══════════════════════════════════════════════════════════════════════════════
	if royalState.marriedIntoRoyalty or line >= 99 then
		-- Check if spouse is monarch - if so, player becomes King/Queen Consort
		local partner = lifeState.Relationships and (lifeState.Relationships.spouse or lifeState.Relationships.partner)
		if partner and partner.isMonarch then
			royalState.title = (gender == "male") and "King Consort" or "Queen Consort"
			return royalState.title
		end
		-- Otherwise, consort title based on who they married
		if royalState.title == nil or royalState.title == "" then
			royalState.title = (gender == "male") and "Prince Consort" or "Princess Consort"
		end
		return royalState.title
	end
	
	-- Find appropriate title for born royals
	for _, rank in ipairs(progression) do
		if line <= rank.lineOfSuccession and age >= rank.ageMin then
			royalState.title = rank.title
			if rank.isMonarch and not royalState.isMonarch and line == 0 then
				-- They should be monarch but aren't yet - coronation pending
				lifeState.Flags = lifeState.Flags or {}
				lifeState.Flags.throne_ready = true
			end
			return rank.title
		end
	end
	
	return royalState.title
end

function RoyaltyEvents.advanceSuccession(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return false, nil
	end
	
	-- Already monarch
	if royalState.isMonarch then
		return false, nil
	end
	
	local oldLine = royalState.lineOfSuccession
	
	-- Move up in succession
	if oldLine > 1 then
		royalState.lineOfSuccession = oldLine - 1
		RoyaltyEvents.updateRoyalTitle(lifeState)
		
		return true, string.format("You moved up to #%d in the line of succession! You are now %s.", royalState.lineOfSuccession, royalState.title)
	elseif oldLine == 1 then
		-- Ready for coronation
		lifeState.Flags = lifeState.Flags or {}
		lifeState.Flags.throne_ready = true
		lifeState.Flags.is_heir = true
		
		return true, "The monarch has passed. The crown will soon be yours..."
	end
	
	return false, nil
end

function RoyaltyEvents.triggerCoronation(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return false, "Not royalty"
	end
	
	if royalState.isMonarch then
		return false, "Already a monarch"
	end
	
	local gender = (lifeState.Gender or "Male"):lower()
	local monarchTitle = gender == "female" and "Queen" or "King"
	
	royalState.isMonarch = true
	royalState.title = monarchTitle
	royalState.lineOfSuccession = 0
	royalState.reignYears = 0
	royalState.popularity = math.min(100, royalState.popularity + 20)
	
	lifeState.Flags = lifeState.Flags or {}
	lifeState.Flags.is_monarch = true
	lifeState.Flags.crowned = true
	lifeState.Flags.throne_ready = nil
	
	return true, string.format("👑 Long live %s %s! You have been crowned!", monarchTitle, lifeState.Name or "Your Majesty")
end

-- ════════════════════════════════════════════════════════════════════════════
-- ROYAL DUTY COMPLETION SYSTEM
-- ════════════════════════════════════════════════════════════════════════════

function RoyaltyEvents.getAvailableDuties(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return {}
	end
	
	local age = lifeState.Age or 0
	local isMonarch = royalState.isMonarch
	local available = {}
	
	for _, duty in ipairs(RoyaltyEvents.RoyalDuties) do
		local meetsReqs = true
		
		if age < (duty.minAge or 0) then
			meetsReqs = false
		end
		
		if duty.requiresMonarch and not isMonarch then
			meetsReqs = false
		end
		
		if meetsReqs then
			table.insert(available, duty)
		end
	end
	
	return available
end

function RoyaltyEvents.performDuty(lifeState, dutyId)
	local royalState = lifeState.RoyalState
	if not royalState then
		return false, "Not royalty", nil
	end
	
	local duty = nil
	for _, d in ipairs(RoyaltyEvents.RoyalDuties) do
		if d.id == dutyId then
			duty = d
			break
		end
	end
	
	if not duty then
		return false, "Unknown duty", nil
	end
	
	-- Check requirements
	if lifeState.Age < (duty.minAge or 0) then
		return false, "Too young for this duty", nil
	end
	
	if duty.requiresMonarch and not royalState.isMonarch then
		return false, "Only the monarch can perform this duty", nil
	end
	
	local totalCost = (duty.wealthCost or 0) + (duty.charityCost or 0) + (duty.donationAmount or 0)
	if lifeState.Money < totalCost then
		return false, "Not enough funds", nil
	end
	
	-- Apply costs
	lifeState.Money = lifeState.Money - totalCost
	
	-- Apply popularity gain
	local popGain = math.random(duty.popularityEffect.min, duty.popularityEffect.max)
	royalState.popularity = math.min(100, royalState.popularity + popGain)
	royalState.dutiesCompleted = (royalState.dutiesCompleted or 0) + 1
	royalState.dutyStreak = (royalState.dutyStreak or 0) + 1
	
	-- Streak bonus
	if royalState.dutyStreak >= 5 then
		popGain = popGain + 5
		royalState.popularity = math.min(100, royalState.popularity + 5)
	end
	
	local result = {
		dutyId = duty.id,
		dutyName = duty.name,
		dutyEmoji = duty.emoji,
		popularityGain = popGain,
		cost = totalCost,
		newPopularity = royalState.popularity,
	}
	
	return true, string.format("%s Completed: %s (+%d popularity)", duty.emoji, duty.name, popGain), result
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #441-445: ROYAL WEALTH MANAGEMENT SYSTEM
-- Track royal finances, allowances, estates, and expenses
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.WealthSources = {
	crown_estate = {
		name = "Crown Estate Income",
		description = "Revenue from royal lands and properties",
		baseIncome = 5000000,
		monarchMultiplier = 3.0,
		heirMultiplier = 1.0,
		otherMultiplier = 0.3,
	},
	government_stipend = {
		name = "Sovereign Grant",
		description = "Government funding for official duties",
		baseIncome = 2000000,
		monarchMultiplier = 5.0,
		heirMultiplier = 1.5,
		otherMultiplier = 0.5,
	},
	private_investments = {
		name = "Private Investments",
		description = "Personal investment portfolio returns",
		baseIncome = 1000000,
		percentageOfWealth = 0.04, -- 4% annual return
	},
	royal_properties = {
		name = "Royal Property Income",
		description = "Rental income from royal properties",
		baseIncome = 500000,
		monarchMultiplier = 2.0,
		heirMultiplier = 0.5,
		otherMultiplier = 0.2,
	},
}

RoyaltyEvents.WealthExpenses = {
	palace_maintenance = {
		name = "Palace Maintenance",
		baseExpense = 2000000,
		monarchMultiplier = 2.0,
		heirMultiplier = 0.5,
		otherMultiplier = 0.2,
	},
	staff_salaries = {
		name = "Royal Staff",
		baseExpense = 1500000,
		monarchMultiplier = 3.0,
		heirMultiplier = 1.0,
		otherMultiplier = 0.3,
	},
	security = {
		name = "Security Detail",
		baseExpense = 3000000,
		monarchMultiplier = 2.0,
		heirMultiplier = 1.0,
		otherMultiplier = 0.5,
	},
	official_functions = {
		name = "Official Functions",
		baseExpense = 1000000,
		monarchMultiplier = 3.0,
		heirMultiplier = 1.0,
		otherMultiplier = 0.3,
	},
	charitable_giving = {
		name = "Royal Charities",
		baseExpense = 500000,
		monarchMultiplier = 2.0,
		heirMultiplier = 1.0,
		otherMultiplier = 0.5,
	},
}

function RoyaltyEvents.calculateYearlyIncome(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return 0
	end
	
	local isMonarch = royalState.isMonarch
	local isHeir = (royalState.lineOfSuccession or 99) == 1
	local totalIncome = 0
	
	for sourceId, source in pairs(RoyaltyEvents.WealthSources) do
		local multiplier = source.otherMultiplier or 1.0
		if isMonarch then
			multiplier = source.monarchMultiplier or 1.0
		elseif isHeir then
			multiplier = source.heirMultiplier or 1.0
		end
		
		local income = source.baseIncome * multiplier
		
		-- Add percentage-based income
		if source.percentageOfWealth then
			income = income + ((royalState.wealth or 0) * source.percentageOfWealth)
		end
		
		totalIncome = totalIncome + income
	end
	
	-- Popularity affects income
	local popularity = royalState.popularity or 50
	local popularityMultiplier = 0.5 + (popularity / 100) -- 0.5 to 1.5
	totalIncome = math.floor(totalIncome * popularityMultiplier)
	
	return totalIncome
end

function RoyaltyEvents.calculateYearlyExpenses(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return 0
	end
	
	local isMonarch = royalState.isMonarch
	local isHeir = (royalState.lineOfSuccession or 99) == 1
	local totalExpenses = 0
	
	for expenseId, expense in pairs(RoyaltyEvents.WealthExpenses) do
		local multiplier = expense.otherMultiplier or 1.0
		if isMonarch then
			multiplier = expense.monarchMultiplier or 1.0
		elseif isHeir then
			multiplier = expense.heirMultiplier or 1.0
		end
		
		totalExpenses = totalExpenses + (expense.baseExpense * multiplier)
	end
	
	return math.floor(totalExpenses)
end

function RoyaltyEvents.processYearlyRoyalFinances(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return nil
	end
	
	local income = RoyaltyEvents.calculateYearlyIncome(lifeState)
	local expenses = RoyaltyEvents.calculateYearlyExpenses(lifeState)
	local netIncome = income - expenses
	
	-- Update money
	lifeState.Money = (lifeState.Money or 0) + netIncome
	
	-- Update royal wealth tracking
	royalState.wealth = (royalState.wealth or lifeState.Money)
	royalState.yearlyIncome = income
	royalState.yearlyExpenses = expenses
	
	-- Track reign finances for monarchs
	if royalState.isMonarch then
		royalState.reignYears = (royalState.reignYears or 0) + 1
		royalState.totalReignIncome = (royalState.totalReignIncome or 0) + income
		royalState.totalReignExpenses = (royalState.totalReignExpenses or 0) + expenses
	end
	
	return {
		income = income,
		expenses = expenses,
		netIncome = netIncome,
		newBalance = lifeState.Money,
	}
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #446-448: ROYAL ESTATE MANAGEMENT
-- Buy, sell, and manage royal properties
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.RoyalEstates = {
	{ id = "countryside_estate", name = "Countryside Estate", price = 15000000, income = 200000, prestige = 10, emoji = "🏰" },
	{ id = "beach_villa", name = "Royal Beach Villa", price = 25000000, income = 300000, prestige = 15, emoji = "🏖️" },
	{ id = "hunting_lodge", name = "Royal Hunting Lodge", price = 8000000, income = 50000, prestige = 8, emoji = "🦌" },
	{ id = "ski_chalet", name = "Alpine Ski Chalet", price = 20000000, income = 250000, prestige = 12, emoji = "⛷️" },
	{ id = "yacht", name = "Royal Yacht", price = 100000000, income = 0, prestige = 25, emoji = "🛥️" },
	{ id = "private_island", name = "Private Island", price = 200000000, income = 500000, prestige = 40, emoji = "🏝️" },
	{ id = "vineyard", name = "Royal Vineyard", price = 30000000, income = 800000, prestige = 15, emoji = "🍷" },
	{ id = "castle", name = "Historic Castle", price = 50000000, income = 400000, prestige = 30, emoji = "🏯" },
}

function RoyaltyEvents.purchaseEstate(lifeState, estateId)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return false, "Not royalty"
	end
	
	-- Find estate
	local estate = nil
	for _, e in ipairs(RoyaltyEvents.RoyalEstates) do
		if e.id == estateId then
			estate = e
			break
		end
	end
	
	if not estate then
		return false, "Unknown estate"
	end
	
	-- Check if already own
	royalState.estates = royalState.estates or {}
	for _, owned in ipairs(royalState.estates) do
		if owned.id == estateId then
			return false, "Already own this estate"
		end
	end
	
	-- Check funds
	if (lifeState.Money or 0) < estate.price then
		return false, "Insufficient funds"
	end
	
	-- Purchase
	lifeState.Money = lifeState.Money - estate.price
	
	table.insert(royalState.estates, {
		id = estate.id,
		name = estate.name,
		emoji = estate.emoji,
		purchasePrice = estate.price,
		purchaseYear = lifeState.Year,
		income = estate.income,
		prestige = estate.prestige,
	})
	
	-- Fame boost from prestige
	local fameBoost = math.floor(estate.prestige / 5)
	lifeState.Fame = math.min(100, (lifeState.Fame or 0) + fameBoost)
	
	return true, string.format("%s Acquired %s! (+%d prestige)", estate.emoji, estate.name, estate.prestige)
end

function RoyaltyEvents.getEstateIncome(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.estates then
		return 0
	end
	
	local total = 0
	for _, estate in ipairs(royalState.estates) do
		total = total + (estate.income or 0)
	end
	
	return total
end

function RoyaltyEvents.getTotalPrestige(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState then
		return 0
	end
	
	local prestige = 0
	
	-- Base prestige from title
	if royalState.isMonarch then
		prestige = prestige + 100
	elseif (royalState.lineOfSuccession or 99) == 1 then
		prestige = prestige + 50
	else
		prestige = prestige + 20
	end
	
	-- Estate prestige
	if royalState.estates then
		for _, estate in ipairs(royalState.estates) do
			prestige = prestige + (estate.prestige or 0)
		end
	end
	
	-- Duties completed prestige
	prestige = prestige + ((royalState.dutiesCompleted or 0) * 2)
	
	-- Scandal penalty
	prestige = prestige - ((royalState.scandals or 0) * 10)
	
	return math.max(0, prestige)
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #449-451: ROYAL CHARITY AND PUBLIC IMAGE
-- Manage charitable works and public perception
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.RoyalCharities = {
	{ id = "childrens_hospital", name = "Children's Hospital", focus = "health", minDonation = 100000, popularityGain = 5, emoji = "🏥" },
	{ id = "wildlife_conservation", name = "Wildlife Conservation", focus = "environment", minDonation = 50000, popularityGain = 4, emoji = "🦁" },
	{ id = "arts_foundation", name = "Arts Foundation", focus = "culture", minDonation = 75000, popularityGain = 3, emoji = "🎨" },
	{ id = "veterans_fund", name = "Veterans Support", focus = "military", minDonation = 100000, popularityGain = 6, emoji = "🎖️" },
	{ id = "disaster_relief", name = "Disaster Relief", focus = "humanitarian", minDonation = 200000, popularityGain = 8, emoji = "🆘" },
	{ id = "education_fund", name = "Education Fund", focus = "education", minDonation = 80000, popularityGain = 5, emoji = "📚" },
	{ id = "mental_health", name = "Mental Health Awareness", focus = "health", minDonation = 60000, popularityGain = 7, emoji = "🧠" },
	{ id = "climate_action", name = "Climate Action Fund", focus = "environment", minDonation = 150000, popularityGain = 6, emoji = "🌍" },
}

function RoyaltyEvents.donateToCharity(lifeState, charityId, amount)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.isRoyal then
		return false, "Not royalty"
	end
	
	-- Find charity
	local charity = nil
	for _, c in ipairs(RoyaltyEvents.RoyalCharities) do
		if c.id == charityId then
			charity = c
			break
		end
	end
	
	if not charity then
		return false, "Unknown charity"
	end
	
	-- Check minimum
	if amount < charity.minDonation then
		return false, string.format("Minimum donation is $%d", charity.minDonation)
	end
	
	-- Check funds
	if (lifeState.Money or 0) < amount then
		return false, "Insufficient funds"
	end
	
	-- Make donation
	lifeState.Money = lifeState.Money - amount
	
	-- Track donations
	royalState.charitiesPatronized = royalState.charitiesPatronized or {}
	local found = false
	for _, patronized in ipairs(royalState.charitiesPatronized) do
		if patronized.id == charityId then
			patronized.totalDonated = (patronized.totalDonated or 0) + amount
			patronized.donations = (patronized.donations or 0) + 1
			found = true
			break
		end
	end
	
	if not found then
		table.insert(royalState.charitiesPatronized, {
			id = charity.id,
			name = charity.name,
			emoji = charity.emoji,
			focus = charity.focus,
			totalDonated = amount,
			donations = 1,
			firstDonationYear = lifeState.Year,
		})
	end
	
	-- Popularity gain (scaled by donation size)
	local baseGain = charity.popularityGain
	local sizeMultiplier = math.min(3, amount / charity.minDonation)
	local popGain = math.floor(baseGain * sizeMultiplier)
	
	royalState.popularity = math.min(100, (royalState.popularity or 50) + popGain)
	
	-- Set flags
	lifeState.Flags = lifeState.Flags or {}
	lifeState.Flags.charitable_royal = true
	lifeState.Flags["supports_" .. charity.focus] = true
	
	return true, string.format("%s Donated $%s to %s! (+%d popularity)", 
		charity.emoji, 
		RoyaltyEvents.formatMoney(amount), 
		charity.name, 
		popGain)
end

function RoyaltyEvents.getTotalCharitableDonations(lifeState)
	local royalState = lifeState.RoyalState
	if not royalState or not royalState.charitiesPatronized then
		return 0
	end
	
	local total = 0
	for _, charity in ipairs(royalState.charitiesPatronized) do
		total = total + (charity.totalDonated or 0)
	end
	
	return total
end

function RoyaltyEvents.formatMoney(amount)
	if amount >= 1000000000 then
		return string.format("%.1fB", amount / 1000000000)
	elseif amount >= 1000000 then
		return string.format("%.1fM", amount / 1000000)
	elseif amount >= 1000 then
		return string.format("%.1fK", amount / 1000)
	else
		return tostring(amount)
	end
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #546-560: ROYAL EDUCATION SYSTEM
-- Royals do NOT attend normal public schools!
-- They have private tutors, elite boarding schools, and prestigious academies
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.RoyalEducation = {
	-- Childhood Education (Ages 5-13)
	childhood = {
		{
			id = "royal_tutors_childhood",
			name = "Palace Tutors",
			emoji = "👨‍🏫",
			description = "Private tutors at the palace",
			smartsGain = { min = 3, max = 6 },
			cost = 50000,
			prestige = 60,
			socialSkills = 30,
		},
		{
			id = "elite_prep_school",
			name = "Elite Preparatory School",
			emoji = "🏫",
			description = "Exclusive private day school for nobility",
			smartsGain = { min = 4, max = 7 },
			cost = 75000,
			prestige = 70,
			socialSkills = 60,
			famousPrepSchools = { "Hill House", "Wetherby", "Thomas's Battersea" },
		},
		{
			id = "junior_boarding_school",
			name = "Junior Boarding School",
			emoji = "🏰",
			description = "Elite boarding school for young royals",
			smartsGain = { min = 5, max = 8 },
			cost = 100000,
			prestige = 80,
			socialSkills = 70,
			independence = 50,
			famousSchools = { "Ludgrove", "Papplewick", "Summer Fields" },
		},
	},
	
	-- Teen Education (Ages 13-18)
	secondary = {
		{
			id = "elite_boarding_school",
			name = "Elite Boarding School",
			emoji = "🎓",
			description = "World-renowned boarding school",
			smartsGain = { min = 6, max = 10 },
			cost = 150000,
			prestige = 90,
			socialSkills = 80,
			connections = 90,
			famousSchools = { "Eton College", "Harrow", "Westminster", "Gordonstoun", "Le Rosey", "Andover", "Exeter" },
		},
		{
			id = "royal_military_academy",
			name = "Royal Military Academy",
			emoji = "🎖️",
			description = "Military training for future monarchs",
			smartsGain = { min = 5, max = 8 },
			healthGain = { min = 5, max = 10 },
			cost = 100000,
			prestige = 85,
			discipline = 95,
			leadership = 80,
			famousAcademies = { "Sandhurst", "West Point", "Saint-Cyr" },
		},
		{
			id = "swiss_finishing_school",
			name = "Swiss Finishing School",
			emoji = "🇨🇭",
			description = "Elite Swiss school focused on etiquette and refinement",
			smartsGain = { min = 4, max = 7 },
			looksGain = { min = 3, max = 6 },
			cost = 200000,
			prestige = 95,
			etiquette = 100,
			languages = 80,
			famousSchools = { "Institut Le Rosey", "Institut auf dem Rosenberg", "Aiglon College" },
		},
		{
			id = "palace_private_tutoring",
			name = "Palace Private Tutoring",
			emoji = "👑",
			description = "World-class tutors at the palace",
			smartsGain = { min = 6, max = 9 },
			cost = 125000,
			prestige = 75,
			privacy = 100,
			flexibility = 95,
		},
	},
	
	-- University Education (Ages 18+)
	university = {
		{
			id = "oxbridge",
			name = "Oxford/Cambridge",
			emoji = "🎓",
			description = "Britain's most prestigious universities",
			smartsGain = { min = 10, max = 15 },
			cost = 50000,
			prestige = 100,
			connections = 95,
			careerBoost = 90,
			duration = 3,
			famousCampuses = { "Oxford", "Cambridge" },
		},
		{
			id = "ivy_league",
			name = "Ivy League University",
			emoji = "🏛️",
			description = "America's elite universities",
			smartsGain = { min = 10, max = 15 },
			cost = 75000,
			prestige = 95,
			connections = 90,
			careerBoost = 85,
			duration = 4,
			famousCampuses = { "Harvard", "Yale", "Princeton", "Columbia" },
		},
		{
			id = "european_elite",
			name = "Elite European University",
			emoji = "🇪🇺",
			description = "Prestigious continental universities",
			smartsGain = { min = 9, max = 13 },
			cost = 40000,
			prestige = 85,
			connections = 80,
			careerBoost = 75,
			duration = 3,
			famousCampuses = { "Sciences Po", "ETH Zurich", "Leiden" },
		},
		{
			id = "military_officer_training",
			name = "Military Officer Training",
			emoji = "⚔️",
			description = "Commissioned officer training",
			smartsGain = { min = 6, max = 10 },
			healthGain = { min = 8, max = 15 },
			cost = 0,
			prestige = 80,
			discipline = 100,
			leadership = 95,
			duration = 2,
		},
	},
}

-- CRITICAL FIX #561: Royal Education Events
RoyaltyEvents.RoyalEducationEvents = {
	-- CHILDHOOD ROYAL EDUCATION (replaces normal elementary/middle school)
	{
		id = "royal_childhood_education_start",
		title = "👑 Royal Education Begins",
		emoji = "👑",
		text = "As a young royal, you won't attend ordinary school like other children. Your education will be befitting of your status. The palace advisors present options for your early education.",
		minAge = 5,
		maxAge = 6,
		oneTime = true,
		isRoyalOnly = true,
		priority = "high",
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true, royalty_gamepass = true } },
		blockedByFlags = { royal_education_started = true },
		choices = {
			{
				text = "Palace tutors - Learn at home with the best educators",
				effects = { Smarts = 5, Happiness = 8 },
				royaltyEffect = { popularity = 3, favor = 5 },
				setFlags = { royal_education_started = true, palace_educated = true, has_royal_tutors = true },
				feed = "You begin your education with world-class private tutors at the palace.",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = "Royal Palace Tutors"
					state.EducationData.Level = "royal_private"
					state.EducationData.Status = "enrolled"
					state.EducationData.Duration = 8  -- CRITICAL FIX: Until boarding school at 13
					state.EducationData.Progress = 0
					state.EducationData.EnrollmentAge = state.Age
					state.EducationData.isRoyalEducation = true
					state.EducationData.isEarlyEducation = true  -- Mark as early education
					state.Flags = state.Flags or {}
					state.Flags.in_school = true
					state.Flags.private_education = true
					if state.AddFeed then
						state:AddFeed("👨‍🏫 Your private tutors arrive at the palace! Only the finest education for royalty.")
					end
				end,
			},
			{
				text = "Elite preparatory school - Mix with other noble children",
				effects = { Smarts = 4, Happiness = 6, Looks = 2 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { royal_education_started = true, prep_school_student = true },
				feed = "You'll attend an exclusive preparatory school for children of nobility.",
				onResolve = function(state)
					local schools = { "Hill House", "Wetherby School", "Thomas's Battersea" }
					local school = schools[math.random(1, #schools)]
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = school
					state.EducationData.Level = "royal_prep"
					state.EducationData.Status = "enrolled"
					state.EducationData.Duration = 8  -- CRITICAL FIX: Until boarding school at 13
					state.EducationData.Progress = 0
					state.EducationData.EnrollmentAge = state.Age
					state.EducationData.isRoyalEducation = true
					state.EducationData.isEarlyEducation = true  -- Mark as early education
					state.Flags = state.Flags or {}
					state.Flags.in_school = true
					state.Flags.private_education = true
					if state.AddFeed then
						state:AddFeed(string.format("🏫 You begin at %s, one of the most exclusive schools in the world!", school))
					end
				end,
			},
		},
	},
	
	-- BOARDING SCHOOL TRANSITION
	{
		id = "royal_boarding_school",
		title = "🏰 Elite Boarding School",
		emoji = "🏰",
		text = "At 13, it's tradition for young royals to attend an elite boarding school. This will prepare you for your future duties and build connections with other influential families.",
		minAge = 13,
		maxAge = 14,
		oneTime = true,
		isRoyalOnly = true,
		priority = "high",
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true, royalty_gamepass = true } },
		blockedByFlags = { in_boarding_school = true, declined_boarding_school = true },
		choices = {
			{
				text = "Eton College - Britain's most famous school",
				effects = { Smarts = 8, Happiness = 5 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { in_boarding_school = true, eton_student = true, elite_connections = true },
				feed = "You'll join the ranks of kings, prime ministers, and leaders at Eton!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = "Eton College"
					state.EducationData.Level = "royal_boarding"
					state.EducationData.Status = "enrolled"
					state.EducationData.Duration = 5
					state.EducationData.Progress = 0  -- CRITICAL FIX: Reset progress for new education
					state.EducationData.EnrollmentAge = state.Age  -- CRITICAL FIX: Track enrollment age
					state.EducationData.isRoyalEducation = true
					state.EducationData.isBoarding = true
					state.Flags = state.Flags or {}
					state.Flags.in_high_school = true -- For compatibility
					state.Flags.private_education = true
					state.Flags.boarding_student = true
					state.Money = math.max(0, (state.Money or 0) - 150000)
					if state.AddFeed then
						state:AddFeed("🎓 You arrive at Eton College! Centuries of tradition await.")
					end
				end,
			},
			{
				text = "Le Rosey (Switzerland) - The 'School of Kings'",
				effects = { Smarts = 7, Happiness = 8, Looks = 3 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { in_boarding_school = true, le_rosey_student = true, international_connections = true },
				feed = "The most expensive and exclusive school in the world awaits!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = "Institut Le Rosey"
					state.EducationData.Level = "royal_boarding"
					state.EducationData.Status = "enrolled"
					state.EducationData.Duration = 5
					state.EducationData.Progress = 0  -- CRITICAL FIX: Reset progress for new education
					state.EducationData.EnrollmentAge = state.Age  -- CRITICAL FIX: Track enrollment age
					state.EducationData.isRoyalEducation = true
					state.EducationData.isBoarding = true
					state.Flags = state.Flags or {}
					state.Flags.in_high_school = true
					state.Flags.private_education = true
					state.Flags.boarding_student = true
					state.Flags.speaks_french = true
					state.Money = math.max(0, (state.Money or 0) - 200000)
					if state.AddFeed then
						state:AddFeed("🇨🇭 You jet off to Switzerland to attend the legendary Le Rosey!")
					end
				end,
			},
			{
				text = "Gordonstoun - Where Prince Charles and Prince Philip went",
				effects = { Smarts = 6, Health = 5, Happiness = 3 },
				royaltyEffect = { popularity = 6, favor = 5 },
				setFlags = { in_boarding_school = true, gordonstoun_student = true, outdoor_trained = true },
				feed = "A rigorous outdoor education in the Scottish Highlands!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = "Gordonstoun"
					state.EducationData.Level = "royal_boarding"
					state.EducationData.Status = "enrolled"
					state.EducationData.Duration = 5
					state.EducationData.Progress = 0  -- CRITICAL FIX: Reset progress for new education
					state.EducationData.EnrollmentAge = state.Age  -- CRITICAL FIX: Track enrollment age
					state.EducationData.isRoyalEducation = true
					state.EducationData.isBoarding = true
					state.Flags = state.Flags or {}
					state.Flags.in_high_school = true
					state.Flags.private_education = true
					state.Flags.boarding_student = true
					state.Flags.outdoor_survival = true
					state.Money = math.max(0, (state.Money or 0) - 120000)
					if state.AddFeed then
						state:AddFeed("🏴󠁧󠁢󠁳󠁣󠁴󠁿 You arrive at Gordonstoun! Cold showers and character building await!")
					end
				end,
			},
			{
				text = "Continue with palace tutors - Stay close to family",
				effects = { Smarts = 5, Happiness = 10 },
				royaltyEffect = { popularity = -2, favor = 5 },
				setFlags = { declined_boarding_school = true, palace_educated = true },
				feed = "You'll continue your private education at the palace.",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = "Royal Palace Academy"
					state.EducationData.Level = "royal_private_secondary"
					state.EducationData.Status = "enrolled"
					state.EducationData.isRoyalEducation = true
					state.Flags = state.Flags or {}
					state.Flags.in_high_school = true
					state.Flags.private_education = true
					if state.AddFeed then
						state:AddFeed("👨‍🏫 Your private tutors will continue your secondary education at the palace.")
					end
				end,
			},
		},
	},
	
	-- ROYAL UNIVERSITY
	{
		id = "royal_university_choice",
		title = "🎓 Royal University Decision",
		emoji = "🎓",
		text = "As you complete your elite secondary education, it's time to choose your university path. Where will the next chapter of your royal education take place?",
		minAge = 18,
		maxAge = 19,
		oneTime = true,
		isRoyalOnly = true,
		priority = "high",
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true, royalty_gamepass = true } },
		blockedByFlags = { royal_university_chosen = true },
		choices = {
			{
				text = "Oxford University - History and tradition",
				effects = { Smarts = 12, Happiness = 7 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { royal_university_chosen = true, oxford_student = true, in_university = true },
				feed = "Oxford University welcomes you!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = "University of Oxford"
					state.EducationData.Level = "royal_university"
					state.EducationData.Status = "enrolled"
					state.EducationData.Duration = 3
					state.EducationData.Progress = 0  -- CRITICAL FIX: Reset progress for new education
					state.EducationData.EnrollmentAge = state.Age  -- CRITICAL FIX: Track enrollment age
					state.EducationData.isRoyalEducation = true
					state.Flags = state.Flags or {}
					state.Flags.college_bound = true
					state.Flags.in_college = true
					if state.AddFeed then
						state:AddFeed("🎓 You walk through the ancient halls of Oxford! Generations of royals have studied here.")
					end
				end,
			},
			{
				text = "University of St Andrews - Meet your future spouse?",
				effects = { Smarts = 10, Happiness = 10, Looks = 2 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { royal_university_chosen = true, st_andrews_student = true, in_university = true },
				feed = "St Andrews - where Prince William met Kate!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = "University of St Andrews"
					state.EducationData.Level = "royal_university"
					state.EducationData.Status = "enrolled"
					state.EducationData.Duration = 4
					state.EducationData.Progress = 0  -- CRITICAL FIX: Reset progress for new education
					state.EducationData.EnrollmentAge = state.Age  -- CRITICAL FIX: Track enrollment age
					state.EducationData.isRoyalEducation = true
					state.Flags = state.Flags or {}
					state.Flags.college_bound = true
					state.Flags.in_college = true
					state.Flags.might_find_love = true
					if state.AddFeed then
						state:AddFeed("🏴󠁧󠁢󠁳󠁣󠁴󠁿 You arrive at St Andrews! This is where royal love stories begin...")
					end
				end,
			},
			{
				text = "Royal Military Academy Sandhurst - Serve your country",
				effects = { Smarts = 6, Health = 12, Happiness = 5 },
				royaltyEffect = { popularity = 12, favor = 5 },
				setFlags = { royal_university_chosen = true, sandhurst_cadet = true, military_training = true },
				feed = "You'll train as a military officer!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Institution = "Royal Military Academy Sandhurst"
					state.EducationData.Level = "royal_military"
					state.EducationData.Status = "enrolled"
					state.EducationData.Duration = 1
					state.EducationData.Progress = 0  -- CRITICAL FIX: Reset progress for new education
					state.EducationData.EnrollmentAge = state.Age  -- CRITICAL FIX: Track enrollment age
					state.EducationData.isRoyalEducation = true
					state.Flags = state.Flags or {}
					state.Flags.military_training = true
					state.Flags.officer_candidate = true
					if state.AddFeed then
						state:AddFeed("🎖️ You begin officer training at Sandhurst! Many royals have served before you.")
					end
				end,
			},
			{
				text = "Gap year - Royal duties and travel first",
				effects = { Happiness = 12, Looks = 3 },
				royaltyEffect = { popularity = 5, dutiesCompleted = 3 },
				setFlags = { royal_university_chosen = true, gap_year = true },
				feed = "A royal gap year awaits!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.traveled_world = true
					state.Flags.royal_gap_year = true
					if state.AddFeed then
						state:AddFeed("🌍 You'll spend a year on royal tours and charitable work before university!")
					end
				end,
			},
		},
	},
	
	-- BOARDING SCHOOL EXPERIENCES
	{
		id = "boarding_school_experience",
		title = "🏫 Boarding School Life",
		emoji = "🏫",
		text = "Life at boarding school is unique for a royal. Everyone knows who you are, but you're expected to fit in.",
		minAge = 14,
		maxAge = 17,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		conditions = { requiresFlags = { in_boarding_school = true } },
		choices = {
			{
				text = "Become a prefect - Show leadership",
				effects = { Smarts = 3, Happiness = 5 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { school_prefect = true, natural_leader = true },
				feed = "You're appointed as a school prefect!",
			},
			{
				text = "Join the sports team - Excel athletically",
				effects = { Health = 5, Happiness = 6, Looks = 2 },
				royaltyEffect = { popularity = 4, favor = 5 },
				setFlags = { school_athlete = true },
				feed = "You become a star athlete at school!",
			},
			{
				text = "Focus on academics - Top of the class",
				effects = { Smarts = 7, Happiness = 3 },
				setFlags = { top_student = true, academic_excellence = true },
				feed = "Your grades are exceptional!",
			},
			{
				text = "Sneak out for adventures - Break the rules",
				effects = { Happiness = 8, Smarts = -2 },
				royaltyEffect = { popularity = -3, scandals = 1 },
				setFlags = { rebellious_teen = true, broke_school_rules = true },
				feed = "You got caught sneaking out! The tabloids are having a field day.",
			},
		},
	},
	
	-- ROYAL GRADUATION
	{
		id = "royal_graduation",
		title = "🎓 Royal Graduation Day",
		emoji = "🎓",
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Royal graduation now works for ALL royalty, not just boarding school!
		-- User bug: "AT 18 I DIDNT GET ASKED GO TO COLLEGE" - graduation wasn't triggering!
		-- Royalty who didn't go to boarding school still need a graduation event!
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Updated royal graduation text with more variety and detail
		-- User bug: "IM ROYALTY AND IT SAYS HIGH SCHOOL GRADUATION BLABLA"
		-- ═══════════════════════════════════════════════════════════════════════════════
		text = function(state)
			local flags = state.Flags or {}
			local title = (state.RoyalState and state.RoyalState.title) or "Your Royal Highness"
			
			if flags.in_boarding_school then
				return "Graduation day at the prestigious royal boarding school! The press and cameras are everywhere as " .. title .. " completes their elite education. The entire royal family has gathered to celebrate this milestone. The nation watches as you receive your diploma with honors."
			else
				return "A momentous day for the royal family! " .. title .. " has completed their exceptional education - whether through private tutors at the palace, exclusive day schools, or the finest academies in the land. The kingdom celebrates as you prepare for the next chapter of your royal life. What path will you choose?"
			end
		end,
		-- Extended range: if graduation event failed at 17-19 (jail, etc.), keep trying
		minAge = 17,
		maxAge = 22,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		priority = "critical",  -- CRITICAL FIX: Ensure this triggers before other events
		mustTrigger = true,  -- CRITICAL FIX: Force trigger for royalty
		-- CRITICAL FIX: Removed in_boarding_school requirement! Royalty can graduate without it!
		eligibility = function(state)
			local flags = state.Flags or {}
			
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Cannot graduate while in jail!
			-- User bug: "WHEN I GOT OUT OF JAIL I LEGIT GRADUATED INSTANTLY"
			-- ═══════════════════════════════════════════════════════════════════════════════
			if state.InJail or flags.in_prison or flags.incarcerated then
				return false, "Cannot graduate while incarcerated"
			end
			
			-- CRITICAL BUG FIX #14: Cannot graduate if education is suspended!
			if flags.education_suspended_by_jail then
				return false, "Education suspended due to incarceration"
			end
			local eduData = state.EducationData or {}
			if eduData.Status == "suspended" then
				return false, "Education is suspended"
			end
			
			-- Already graduated? Don't trigger again
			if flags.royal_graduated or flags.graduated_high_school or flags.high_school_graduate then
				return false, "Already graduated"
			end
			-- Must be royalty
			if not (flags.is_royalty or flags.born_royal) then
				return false, "Not royalty"
			end
			return true
		end,
		blockedByFlags = { royal_graduated = true, graduated_high_school = true },
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Royal graduation now includes university/next step choices!
		-- User bug: "AT 18 I DIDNT GET ASKED GO TO COLLEGE" - must offer university path!
		-- ═══════════════════════════════════════════════════════════════════════════════
		choices = {
			{
				text = "🎓 Graduate and attend Oxford/Cambridge - Royal treasury funds it!",
				effects = { Smarts = 8, Happiness = 15 },
				royaltyEffect = { popularity = 12, favor = 5 },
				setFlags = { 
					royal_graduated = true, 
					graduated_with_honors = true, 
					in_college = true, 
					elite_university = true,
					plans_for_college = true,
					higher_education_path = true
				},
				feed = "You're off to the world's most prestigious university!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Status = "enrolled"
					state.EducationData.Level = "university"
					state.EducationData.Institution = "Royal University"
					state.EducationData.Duration = 4
					state.EducationData.Progress = 0
					state.EducationData.EnrollmentAge = state.Age  -- CRITICAL FIX: Track enrollment age
					state.EducationData.isRoyalEducation = true
					state.Education = "university"
					state.Flags = state.Flags or {}
					state.Flags.high_school_graduate = true
					state.Flags.private_education = true
					state.Flags.in_boarding_school = nil
					if state.AddFeed then
						state:AddFeed("🎓 You've enrolled at an elite university! Your education is fully funded by the royal treasury.")
					end
				end,
			},
			{
				text = "🎖️ Graduate and join the Royal Military Academy",
				effects = { Health = 8, Smarts = 4, Happiness = 10 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { 
					royal_graduated = true, 
					military_training = true,
					royal_military = true,
					officer_candidate = true
				},
				feed = "Following royal tradition, you join the military!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Status = "enrolled"
					state.EducationData.Level = "military_academy"
					state.EducationData.Institution = "Royal Military Academy"
					state.EducationData.Duration = 2
					state.EducationData.Progress = 0  -- CRITICAL FIX: Reset progress for new education
					state.EducationData.EnrollmentAge = state.Age  -- CRITICAL FIX: Track enrollment age
					state.EducationData.isRoyalEducation = true
					state.Flags = state.Flags or {}
					state.Flags.high_school_graduate = true
					state.Flags.in_boarding_school = nil
					if state.AddFeed then
						state:AddFeed("🎖️ You're training to become a military officer - a noble royal tradition!")
					end
				end,
			},
			{
				text = "✈️ Graduate and take a gap year - Travel and charity work",
				effects = { Happiness = 18, Looks = 3 },
				royaltyEffect = { popularity = 10, dutiesCompleted = 3 },
				setFlags = { 
					royal_graduated = true, 
					gap_year = true,
					charity_work = true,
					world_traveler = true
				},
				feed = "A year of adventure and giving back before university!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.high_school_graduate = true
					state.Flags.in_boarding_school = nil
					state.Flags.royal_gap_year = true
					if state.AddFeed then
						state:AddFeed("✈️ You'll spend a year traveling and doing charity work around the world!")
					end
				end,
			},
			{
				text = "👑 Graduate and focus on royal duties - Serve the crown now",
				effects = { Smarts = 3, Happiness = 8 },
				royaltyEffect = { popularity = 8, dutiesCompleted = 5 },
				setFlags = { 
					royal_graduated = true, 
					full_time_royal = true,
					dedicated_to_crown = true
				},
				feed = "You dedicate yourself fully to royal service!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.high_school_graduate = true
					state.Flags.in_boarding_school = nil
					state.Flags.working_royal = true
					if state.AddFeed then
						state:AddFeed("👑 You've chosen to skip university and serve the crown immediately! A noble sacrifice.")
					end
				end,
			},
		},
	},
}

-- Add royal education events to the main events list
for _, event in ipairs(RoyaltyEvents.RoyalEducationEvents) do
	table.insert(RoyaltyEvents.LifeEvents, event)
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #562-575: MORE ROYAL LIFE EVENTS
-- Expanded royal experiences, duties, and drama
-- ════════════════════════════════════════════════════════════════════════════

RoyaltyEvents.ExpandedRoyalEvents = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: ROYAL CHILDHOOD EXPERIENCES
	-- User complaint: "THE ROYALTY BARELY CHANGES STUFF BRUH"
	-- Royals need events for EVERY age from birth onwards!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- AGE 7: Royal siblings and etiquette
	{
		id = "royal_siblings_lessons",
		title = "👨‍👩‍👧‍👦 Royal Siblings",
		emoji = "👨‍👩‍👧‍👦",
		text = "As a young royal, you're expected to take lessons with your siblings or cousins from other noble families.",
		minAge = 6,
		maxAge = 10,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Be the responsible older sibling",
				effects = { Happiness = 5, Smarts = 3 },
				setFlags = { responsible_royal = true },
				feed = "You showed maturity beyond your years!",
			},
			{
				text = "Be competitive and try to outshine them",
				effects = { Happiness = 3, Smarts = 5 },
				setFlags = { competitive_royal = true },
				feed = "Your competitive spirit impressed the tutors!",
			},
			{
				text = "Play pranks and make mischief",
				effects = { Happiness = 8, Smarts = -2 },
				setFlags = { mischievous_royal = true },
				feed = "The palace staff has their hands full with you!",
			},
		},
	},
	
	{
		id = "royal_etiquette_lessons",
		title = "🎩 Royal Etiquette",
		emoji = "🎩",
		text = "A strict etiquette instructor arrives at the palace. Time to learn proper royal behavior!",
		minAge = 5,
		maxAge = 12,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Pay attention and learn proper manners",
				effects = { Happiness = 2, Smarts = 5 },
				setFlags = { proper_manners = true, etiquette_trained = true },
				feed = "You mastered the art of royal etiquette!",
			},
			{
				text = "Pretend to pay attention while daydreaming",
				effects = { Happiness = 4, Smarts = 2 },
				setFlags = { daydreamer = true },
				feed = "The instructor didn't notice your wandering mind.",
			},
			{
				text = "Deliberately misbehave",
				effects = { Happiness = 6, Smarts = -3 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { rebellious_royal = true },
				feed = "The palace is abuzz with gossip about your behavior!",
			},
		},
	},
	
	-- AGE 8: Pony/Horse lessons
	{
		id = "royal_pony_lessons",
		title = "🐴 Royal Riding Lessons",
		emoji = "🐴",
		text = "Every royal must learn to ride! Your first pony, a beautiful creature, awaits in the royal stables.",
		minAge = 6,
		maxAge = 10,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Embrace it - You're a natural rider!",
				effects = { Happiness = 10, Health = 5 },
				setFlags = { equestrian = true, loves_horses = true },
				feed = "You and your pony form an instant bond!",
			},
			{
				text = "Try cautiously - A bit nervous but determined",
				effects = { Happiness = 5, Health = 3 },
				setFlags = { cautious_rider = true },
				feed = "With practice, you're becoming a competent rider!",
			},
			{
				text = "Refuse at first - Horses are scary!",
				effects = { Happiness = -2, Health = 2 },
				setFlags = { afraid_of_horses = true },
				feed = "It took some time, but eventually you gave it a try.",
			},
		},
	},
	
	-- AGE 9: Royal charity visit
	{
		id = "royal_charity_visit",
		title = "💝 First Charity Visit",
		emoji = "💝",
		text = "It's time for your first official charity visit! Your parents are taking you to a children's hospital.",
		minAge = 7,
		maxAge = 12,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Connect with the children genuinely",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { charitable_heart = true, loves_charity = true },
				feed = "The children adored you and so did the media! You're a natural philanthropist.",
			},
			{
				text = "Be polite but formal",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { formal_royal = true },
				feed = "You performed your duties with proper decorum.",
			},
			{
				text = "Feel overwhelmed by the experience",
				effects = { Happiness = -5 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { sensitive_soul = true },
				feed = "The experience left a deep impression on you.",
			},
		},
	},
	
	-- AGE 10: Royal friends
	{
		id = "royal_friends",
		title = "👑 Noble Companions",
		emoji = "👑",
		text = "As a young royal, your friendships are carefully curated. Children from noble families are invited to the palace.",
		minAge = 8,
		maxAge = 12,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Become best friends with a duke's child",
				effects = { Happiness = 10 },
				setFlags = { noble_friend = true, social_royal = true },
				feed = "You and your noble friend are inseparable!",
			},
			{
				text = "Prefer the company of palace staff's children",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { down_to_earth = true },
				feed = "Your choice of friends shows your humble character.",
			},
			{
				text = "Prefer to be alone - Books are your friends",
				effects = { Happiness = 3, Smarts = 8 },
				setFlags = { solitary_royal = true, bookworm = true },
				feed = "You find more comfort in the palace library than in playmates.",
			},
		},
	},
	
	-- AGE 12: Coming of age prep
	{
		id = "royal_coming_of_age_prep",
		title = "🌟 Preparing for Adulthood",
		emoji = "🌟",
		text = "As you approach your teenage years, the palace begins preparing you for your future royal responsibilities.",
		minAge = 11,
		maxAge = 13,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Embrace your destiny as future royalty",
				effects = { Happiness = 8, Smarts = 5 },
				setFlags = { embraced_duty = true, mature_royal = true },
				feed = "You accept your royal destiny with grace and determination!",
			},
			{
				text = "Feel the weight of expectations",
				effects = { Happiness = -5, Smarts = 3 },
				setFlags = { burdened_royal = true },
				feed = "The crown feels heavy even before you wear it...",
			},
			{
				text = "Dream of a normal life",
				effects = { Happiness = 3 },
				setFlags = { dreams_of_normalcy = true },
				feed = "Sometimes you wonder what life would be like as a regular kid...",
			},
		},
	},
	
	-- AGE 13: First solo engagement
	{
		id = "royal_first_solo_engagement",
		title = "🎤 First Solo Appearance",
		emoji = "🎤",
		text = "For the first time, you'll attend an official event WITHOUT your parents! A school opening ceremony awaits.",
		minAge = 12,
		maxAge = 15,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Nail it - Give a small speech confidently",
				effects = { Happiness = 12, Smarts = 3 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { confident_speaker = true, solo_debut_success = true },
				feed = "Your first solo engagement was a massive success! The press loves you!",
			},
			{
				text = "Manage adequately - A bit nervous but okay",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { nervous_performer = true },
				feed = "You got through it! Experience will build confidence.",
			},
			{
				text = "Struggle - Stage fright hits hard",
				effects = { Happiness = -8 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { stage_fright = true },
				feed = "The experience was overwhelming... but you survived.",
			},
		},
	},
	
	-- AGE 14: Royal boarding school option
	{
		-- CRITICAL FIX: Renamed from "royal_boarding_school" to avoid duplicate ID
		id = "royal_elite_education_choice",
		title = "🏫 Elite Education",
		emoji = "🏫",
		text = "Your parents discuss your education future. Will you attend an elite boarding school or continue private palace tutoring?",
		minAge = 13,
		maxAge = 16,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Elite boarding school - Meet other nobles",
				effects = { Happiness = 8, Smarts = 10 },
				setFlags = { boarding_school = true, elite_education = true },
				feed = "You're off to one of the world's most exclusive schools!",
			},
			{
				text = "Continue palace tutoring - Stay home",
				effects = { Happiness = 5, Smarts = 8 },
				setFlags = { palace_educated = true },
				feed = "Your tutors continue to provide world-class education at home.",
			},
			{
				text = "Military academy - Build discipline",
				effects = { Happiness = 2, Health = 10, Smarts = 5 },
				setFlags = { military_education = true, disciplined = true },
				feed = "The military academy will shape you into a leader!",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- AGE 15: Royal Driving Training
	-- CRITICAL FIX: Must set ALL driver license flags so vehicle purchase works!
	-- User bug: "THE ROYALTY LEARNING TO DRIVE DOSENT EVEN GIVE U DRIVER LICENCE"
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_drivers_training",
		title = "🚗 Royal Driving Lessons",
		emoji = "🚗",
		text = "Even royals must learn to drive! Your private instructor arrives at the palace with a fleet of luxury vehicles. Though you'll usually have a chauffeur, driving is an essential royal skill - security protocols, emergency situations, and the freedom to drive yourself when desired.",
		minAge = 15,
		maxAge = 17,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		-- CRITICAL FIX: Block if already has license
		blockedByFlags = { driver_license = true, has_license = true, drivers_license = true },
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "🏎️ Learn in a luxury vehicle (Bentley, Rolls-Royce)",
				effects = { Happiness = 12 },
				-- CRITICAL FIX: Set ALL license flags so vehicle purchase works!
				setFlags = { 
					can_drive = true, 
					learned_in_luxury = true,
					driver_license = true,
					has_license = true,
					drivers_license = true,
					royal_driving_trained = true
				},
				feed = "🚗 You earned your royal driver's license in a Bentley! You can now drive and purchase vehicles.",
			},
			{
				text = "🛡️ Learn defensive/security driving techniques",
				effects = { Happiness = 8, Health = 5 },
				-- CRITICAL FIX: Set ALL license flags so vehicle purchase works!
				setFlags = { 
					can_drive = true, 
					defensive_driver = true,
					driver_license = true,
					has_license = true,
					drivers_license = true,
					royal_driving_trained = true,
					advanced_driver = true
				},
				feed = "🚗 You learned advanced evasive driving techniques! License earned. You can now drive and purchase vehicles.",
			},
			{
				text = "🎩 Let the chauffeur handle driving (still get license)",
				effects = { Happiness = 5 },
				-- CRITICAL FIX: Still give license even if they prefer chauffeur!
				setFlags = { 
					prefers_chauffeur = true,
					driver_license = true,
					has_license = true,
					drivers_license = true,
					royal_driving_trained = true
				},
				feed = "🚗 You passed your test but prefer the chauffeur. License earned anyway - you never know when you'll need it!",
			},
			{
				text = "❌ Skip driving lessons entirely (no license)",
				effects = { Happiness = 2 },
				setFlags = { 
					refused_driving = true,
					prefers_chauffeur = true
				},
				feed = "You declined to learn driving. The chauffeur will always be available, but you won't be able to drive or purchase vehicles yourself.",
			},
		},
	},
	
	-- AGE 16: Sweet sixteen royal style
	{
		id = "royal_sixteenth_birthday",
		title = "🎂 Royal Sweet Sixteen",
		emoji = "🎂",
		text = "Your sixteenth birthday is a major celebration! The palace is planning an extravagant event.",
		minAge = 16,
		maxAge = 16,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Grand ball with nobility from around the world",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { sweet_sixteen_ball = true },
				feed = "A magnificent celebration worthy of a future monarch!",
			},
			{
				text = "Intimate celebration with close friends",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { private_celebration = true },
				feed = "A wonderful birthday surrounded by those who truly know you.",
			},
			{
				text = "Charity gala in your honor",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 25, favor = 5 },
				setFlags = { charitable_birthday = true, loves_charity = true },
				feed = "Your birthday raised millions for charity! What a noble gesture!",
			},
		},
	},
	
	-- AGE 17: Gap year decision
	{
		-- CRITICAL FIX: Renamed from "royal_gap_year_decision" to avoid duplicate ID
		id = "royal_gap_year_adventure",
		title = "🌍 Gap Year Adventure?",
		emoji = "🌍",
		text = "Before university, many royals take a gap year. What will you do with this time?",
		minAge = 17,
		maxAge = 18,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "World tour with charitable work",
				effects = { Happiness = 15, Smarts = 5 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { gap_year_charity = true, world_traveler = true },
				feed = "Your gap year combined adventure with meaningful service!",
			},
			{
				text = "Military service to serve the nation",
				effects = { Happiness = 5, Health = 15 },
				setFlags = { gap_year_military = true, military_service = true },
				feed = "Following royal tradition, you serve in the armed forces!",
			},
			{
				text = "Skip it - Straight to university",
				effects = { Happiness = 3, Smarts = 8 },
				setFlags = { no_gap_year = true },
				feed = "You're eager to begin your higher education!",
			},
		},
	},
	
	{
		id = "royal_first_public_appearance",
		title = "👶 First Public Appearance",
		emoji = "👶",
		text = "The palace announces your first official public appearance! The world wants to see the young royal.",
		minAge = 1,
		maxAge = 3,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Wave to the crowd adorably",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { first_appearance = true, adorable_royal = true },
				feed = "The world falls in love with the adorable young royal!",
			},
			{
				text = "Cry and hide - Too overwhelming",
				effects = { Happiness = -3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { first_appearance = true, shy_child = true },
				feed = "You cried, but the public found it endearing anyway!",
			},
		},
	},
	
	{
		id = "royal_christmas_broadcast",
		title = "🎄 Royal Christmas",
		emoji = "🎄",
		-- CRITICAL FIX: Added text variations and blocked by royal_christmas_speech to prevent double christmas
		textVariants = {
			"It's Christmas at the palace! The royal family gathers for celebrations and traditions.",
			"Christmas morning arrives with all the pomp and circumstance of royal tradition!",
			"The palace Christmas tree is magnificent! Family traditions and festive cheer fill every room.",
			"Another magical Christmas surrounded by family, tradition, and the warmth of the palace.",
			"Royal Christmas is here! The nation celebrates alongside your family.",
		},
		text = "It's Christmas at the palace! The royal family gathers for celebrations and traditions.",
		minAge = 3,
		maxAge = 100,
		isRoyalOnly = true,
		cooldown = 5, -- CRITICAL FIX: Increased from 3 to 5 to prevent spam
		blockedByFlags = { had_royal_christmas_this_year = true }, -- CRITICAL FIX: Prevent double christmas events
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Join in all the royal traditions",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 3, favor = 5 },
				setFlags = { loves_traditions = true },
				feed = "A magical royal Christmas with the whole family!",
			},
			{
				text = "Appear in the Christmas photo",
				effects = { Happiness = 6, Looks = 1 },
				royaltyEffect = { popularity = 5, favor = 5 },
				feed = "The official Christmas photo is shared worldwide!",
			},
			{
				text = "Skip some events - Need private time",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = -2, favor = 5 },
				setFlags = { values_privacy = true },
				feed = "You took some time for yourself amid the festivities.",
			},
		},
	},
	
	-- ROYAL TEEN EXPERIENCES
	{
		-- CRITICAL FIX: Renamed from "royal_first_solo_engagement" to avoid duplicate ID
		id = "royal_solo_hospital_visit",
		title = "👑 First Solo Engagement",
		emoji = "👑",
		text = "At last! Your first official royal engagement without your parents. A hospital visit to meet young patients.",
		minAge = 16,
		maxAge = 18,
		oneTime = true,
		isRoyalOnly = true,
		isMilestone = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Charm everyone with natural warmth",
				effects = { Happiness = 8, Smarts = 2 },
				royaltyEffect = { popularity = 12, favor = 5 },
				setFlags = { natural_charmer = true, good_with_public = true },
				feed = "Your natural warmth wins hearts! A future star of the royal family!",
			},
			{
				text = "Follow protocol perfectly",
				effects = { Happiness = 5, Smarts = 3 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { follows_protocol = true },
				feed = "You handled everything with perfect royal composure.",
			},
			{
				text = "Nervous but get through it",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { nervous_in_public = true },
				feed = "It was nerve-wracking, but you did it!",
			},
		},
	},
	
	{
		id = "royal_media_training",
		title = "📺 Royal Media Training",
		emoji = "📺",
		text = "The palace has arranged media training for you. You'll learn how to handle interviews, speeches, and the ever-present cameras.",
		minAge = 14,
		maxAge = 20,
		oneTime = true,
		isRoyalOnly = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Take it seriously - Master the skills",
				effects = { Smarts = 5, Happiness = 3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { media_trained = true, polished_speaker = true },
				feed = "You've become an expert at handling the media!",
			},
			{
				text = "Learn the basics, nothing more",
				effects = { Smarts = 2 },
				setFlags = { basic_media_skills = true },
				feed = "You learned enough to get by.",
			},
			{
				text = "Reject all the PR coaching",
				effects = { Happiness = 5, Smarts = -1 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { unpolished = true, authentic = true },
				feed = "You want to be yourself, not a PR creation.",
			},
		},
	},
	
	-- ROYAL ADULT EXPERIENCES
	{
		id = "royal_charity_patron",
		title = "🎗️ Become Charity Patron",
		emoji = "🎗️",
		text = "You've been asked to become the official patron of a major charity. This will be your signature cause.",
		minAge = 21,
		maxAge = 50,
		isRoyalOnly = true,
		oneTime = true,
		conditions = { requiresFlags = { is_royalty = true, royal_adult = true } },
		choices = {
			{
				text = "Children's charity - Help the young",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { charity_patron = true, childrens_advocate = true },
				feed = "You become patron of a major children's charity!",
			},
			{
				text = "Mental health charity - Break stigma",
				effects = { Happiness = 8, Smarts = 2 },
				royaltyEffect = { popularity = 12, favor = 5 },
				setFlags = { charity_patron = true, mental_health_advocate = true },
				feed = "You champion mental health awareness!",
			},
			{
				text = "Environmental charity - Save the planet",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { charity_patron = true, environmental_advocate = true },
				feed = "You dedicate yourself to environmental causes!",
			},
			{
				text = "Military charity - Support veterans",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 12, favor = 5 },
				setFlags = { charity_patron = true, military_supporter = true },
				feed = "You honor those who served!",
			},
		},
	},
	
	{
		-- CRITICAL FIX: Renamed from "royal_world_tour" to avoid duplicate ID
		id = "royal_official_tour",
		title = "🌍 Royal World Tour",
		emoji = "🌍",
		text = "You're embarking on an official royal tour! Multiple countries, weeks of engagements, and global media attention.",
		minAge = 21,
		maxAge = 70,
		isRoyalOnly = true,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		conditions = { requiresFlags = { is_royalty = true, royal_adult = true } },
		choices = {
			{
				text = "Commonwealth tour - Strengthen ties",
				effects = { Happiness = 8, Health = -5 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { completed_royal_tour = true, commonwealth_ambassador = true },
				feed = "A successful tour through Commonwealth nations!",
				onResolve = function(state)
					state.RoyalState = state.RoyalState or {}
					state.RoyalState.stateVisits = state.RoyalState.stateVisits or {}
					table.insert(state.RoyalState.stateVisits, {
						type = "commonwealth",
						year = state.Year,
						success = true,
					})
				end,
			},
			{
				text = "Diplomatic tour - Important meetings",
				effects = { Smarts = 5, Happiness = 5, Health = -3 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { completed_royal_tour = true, diplomatic_experience = true },
				feed = "You met world leaders and discussed important matters!",
			},
			{
				text = "Charity-focused tour - Help those in need",
				effects = { Happiness = 12, Health = -4 },
				royaltyEffect = { popularity = 18, favor = 5 },
				setFlags = { completed_royal_tour = true, humanitarian_royal = true },
				feed = "You brought attention to important causes around the world!",
			},
		},
	},
	
	-- ROYAL SENIOR EVENTS
	{
		id = "royal_memoir",
		title = "📚 Royal Memoir",
		emoji = "📚",
		text = "A publisher has offered a massive advance for your memoirs. But what will you reveal?",
		minAge = 50,
		maxAge = 90,
		isRoyalOnly = true,
		oneTime = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
			{
				text = "Write a dignified, careful memoir",
				effects = { Happiness = 8, Money = 5000000 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { wrote_memoir = true, dignified_author = true },
				feed = "Your tasteful memoir becomes a bestseller!",
			},
			{
				text = "Tell ALL the secrets - Explosive revelations!",
				effects = { Happiness = 10, Money = 20000000 },
				royaltyEffect = { popularity = -20, scandals = 3 },
				setFlags = { wrote_memoir = true, tell_all_author = true, family_outcast = true },
				feed = "Your explosive memoir rocks the royal family! Millions sold!",
			},
			{
				text = "Decline - Some things are private",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { refused_memoir = true, maintains_dignity = true },
				feed = "You choose to keep royal secrets private.",
			},
		},
	},
	
	{
		id = "royal_legacy_foundation",
		title = "🏛️ Royal Legacy",
		emoji = "🏛️",
		text = "As a senior royal, you want to establish your lasting legacy. What will you be remembered for?",
		minAge = 60,
		maxAge = 100,
		isRoyalOnly = true,
		oneTime = true,
		conditions = { requiresFlags = { is_royalty = true } },
		choices = {
		{
			text = "Establish a major foundation ($10M)",
			effects = { Happiness = 12, Money = -10000000 },
			royaltyEffect = { popularity = 20, favor = 5 },
			setFlags = { established_foundation = true, philanthropist = true },
			feed = "Your foundation will help millions for generations!",
			eligibility = function(state) return (state.Money or 0) >= 10000000, "💸 Need $10M for foundation" end,
		},
		{
			text = "Commission a lasting monument ($5M)",
			effects = { Happiness = 8, Money = -5000000 },
			royaltyEffect = { popularity = 10, favor = 5 },
			setFlags = { commissioned_monument = true },
			feed = "A beautiful monument will bear your name forever!",
			eligibility = function(state) return (state.Money or 0) >= 5000000, "💸 Need $5M for monument" end,
		},
			{
				text = "Focus on family - Your children are your legacy",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { family_focused_legacy = true },
				feed = "Your greatest legacy is the family you've raised.",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- NEW SENIOR ROYAL EVENTS (Ages 55+)
	-- CRITICAL FIX: All events MUST have eligibility function to prevent non-royals from seeing them!
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_grandchildren_celebration",
		title = "👶 Royal Grandchildren",
		emoji = "👶",
		text = "Your child has had a baby! A new generation of royals. The nation celebrates!",
		minAge = 50,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4,
		-- CRITICAL FIX: Eligibility function REQUIRED to block non-royals!
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Host a grand celebration", effects = { Happiness = 20, Money = -500000 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { proud_grandparent = true }, feed = "The palace celebrations were spectacular!", eligibility = function(state) return (state.Money or 0) >= 500000, "💸 Need $500K for celebration" end },
			{ text = "Welcome them with a private family gathering", effects = { Happiness = 15 }, royaltyEffect = { popularity = 8, favor = 5 }, feed = "A warm, intimate family moment." },
			{ text = "Establish a trust fund for them ($2M)", effects = { Happiness = 12, Money = -2000000 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { generous_grandparent = true }, feed = "You've secured their future!", eligibility = function(state) return (state.Money or 0) >= 2000000, "💸 Need $2M for trust fund" end },
		},
	},
	{
		id = "royal_stepping_back_duties",
		title = "👑 Stepping Back",
		emoji = "👑",
		text = "The demands of royal life are weighing on you. Perhaps it's time to reduce your official duties?",
		minAge = 65,
		maxAge = 100,
		isRoyalOnly = true,
		oneTime = true,
		-- CRITICAL FIX: Eligibility function REQUIRED!
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Reduce duties but remain active", effects = { Happiness = 10, Health = 5 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { semi_retired_royal = true }, feed = "A graceful transition to fewer responsibilities." },
			{ text = "Continue at full capacity", effects = { Happiness = -5, Health = -10 }, royaltyEffect = { popularity = 12, favor = 5 }, setFlags = { dedicated_royal = true }, feed = "Your dedication to duty is admirable." },
			-- CRITICAL FIX: Kid-friendly wording - "monarchy" -> "royal family"
			{ text = "Pass major duties to the next generation", effects = { Happiness = 15, Health = 8 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { wise_elder = true }, feed = "The transition strengthens the royal family." },
		},
	},
	{
		id = "royal_wisdom_speech_event",
		title = "📢 Words of Wisdom",
		emoji = "📢",
		text = "You've been asked to give a major speech reflecting on your years of service. The world is listening.",
		minAge = 60,
		maxAge = 100,
		isRoyalOnly = true,
		cooldown = 6,
		-- CRITICAL FIX: Eligibility function REQUIRED!
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Reflect on tradition and continuity", effects = { Happiness = 8, Smarts = 3 }, royaltyEffect = { popularity = 12, favor = 5 }, feed = "Your respect for history resonated deeply." },
			{ text = "Call for unity and hope", effects = { Happiness = 12 }, royaltyEffect = { popularity = 18, favor = 5 }, feed = "Your message of hope inspired the nation." },
			{ text = "Share personal stories and lessons", effects = { Happiness = 15 }, royaltyEffect = { popularity = 22, favor = 5 }, feed = "Your authenticity touched millions of hearts." },
			{ text = "Focus on the achievements of your reign", effects = { Happiness = 5 }, royaltyEffect = { popularity = 8, favor = 5 }, feed = "A proud look back at your accomplishments." },
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- NEW MID-LIFE ROYAL EVENTS (Ages 35-55)
	-- CRITICAL FIX: All events MUST have eligibility function!
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "royal_midlife_reflection",
		title = "💭 Royal Reflection",
		emoji = "💭",
		text = "You're at a crossroads in your royal life. The weight of expectation is heavy. What does the future hold?",
		minAge = 35,
		maxAge = 50,
		isRoyalOnly = true,
		oneTime = true,
		-- CRITICAL FIX: Eligibility function REQUIRED!
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Recommit to royal duty with vigor", effects = { Happiness = 8, Health = 5 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { renewed_purpose = true }, feed = "You found renewed purpose in service." },
			{ text = "Take a sabbatical to find yourself", effects = { Happiness = 15, Health = 8 }, royaltyEffect = { popularity = -10, favor = 5 }, setFlags = { royal_sabbatical = true }, feed = "Time away gave you clarity." },
			{ text = "Focus on a passion project ($3M)", effects = { Happiness = 20, Money = -3000000 }, royaltyEffect = { popularity = 18, favor = 5 }, setFlags = { passion_project = true }, feed = "Your passion project became a legacy!", eligibility = function(state) return (state.Money or 0) >= 3000000, "💸 Need $3M for passion project" end },
		},
	},
	{
		id = "royal_commerce_decision",
		title = "💼 Royal Business",
		emoji = "💼",
		text = "You have an opportunity to invest in a business venture. But should royalty be involved in commerce?",
		minAge = 30,
		maxAge = 60,
		isRoyalOnly = true,
		cooldown = 5,
		-- CRITICAL FIX: Eligibility function REQUIRED!
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ 
				text = "Invest quietly through a trust ($5M)", 
				effects = { Happiness = 5 }, 
				setFlags = { royal_investor = true }, 
				feed = "A discrete investment for the future.",
				eligibility = function(state) return (state.Money or 0) >= 5000000, "💸 Need $5M to invest" end,
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.6 then
						state.Money = (state.Money or 0) + 3000000
						state:AddFeed("💰 The investment paid off! +$3M return.")
					else
						state:AddFeed("📉 The investment didn't pan out as hoped.")
					end
				end,
			},
			{ text = "Publicly champion a green business ($2M)", effects = { Happiness = 10, Money = -2000000 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { eco_entrepreneur = true }, feed = "Your eco-investment makes headlines!", eligibility = function(state) return (state.Money or 0) >= 2000000, "💸 Need $2M to invest" end },
			{ text = "Decline - Royalty shouldn't do business", effects = { Happiness = 3 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "Traditional values preserved." },
		},
	},
	{
		id = "royal_extended_family_gathering",
		title = "👪 Royal Family Reunion",
		emoji = "👪",
		text = "Extended family from across the globe is gathering at the palace. It's a rare moment of togetherness.",
		minAge = 25,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 5,
		-- CRITICAL FIX: Eligibility function REQUIRED!
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Host an extravagant celebration ($1M)", effects = { Happiness = 20, Money = -1000000 }, royaltyEffect = { popularity = 12, favor = 5 }, setFlags = { family_host = true }, feed = "A magnificent family gathering!", eligibility = function(state) return (state.Money or 0) >= 1000000, "💸 Need $1M for celebration" end },
			{ text = "Keep it intimate and private", effects = { Happiness = 15 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "Precious private family time." },
			{ text = "Use it for a charity event - combine family and philanthropy", effects = { Happiness = 12, Money = -500000 }, royaltyEffect = { popularity = 20, favor = 5 }, feed = "Family and charity made a powerful combination!", eligibility = function(state) return (state.Money or 0) >= 500000, "💸 Need $500K for charity event" end },
		},
	},
	{
		id = "royal_residence_choice",
		title = "🏰 Palace Life",
		emoji = "🏰",
		text = "Living in the palace can be isolating. Should you spend more time in a smaller royal residence?",
		minAge = 25,
		maxAge = 70,
		isRoyalOnly = true,
		oneTime = true,
		-- CRITICAL FIX: Eligibility function REQUIRED!
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Stay in the main palace - duty first", effects = { Happiness = -5 }, royaltyEffect = { popularity = 8, favor = 5 }, setFlags = { palace_resident = true }, feed = "Duty before comfort." },
			{ text = "Move to a country estate - peace and privacy", effects = { Happiness = 15, Health = 5 }, royaltyEffect = { popularity = -5, favor = 5 }, setFlags = { country_royal = true }, feed = "Fresh air and freedom at last!" },
			{ text = "Split time between both locations", effects = { Happiness = 10 }, royaltyEffect = { popularity = 3, favor = 5 }, setFlags = { flexible_royal = true }, feed = "Best of both worlds." },
		},
	},
	{
		id = "royal_media_gaffe",
		title = "🎙️ Royal Slip of Tongue",
		emoji = "🎙️",
		text = "A microphone caught you making an off-the-cuff comment. It's been taken out of context and is trending online!",
		minAge = 18,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4,
		baseChance = 0.4,
		-- CRITICAL FIX: Eligibility function REQUIRED!
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Issue a formal apology immediately", effects = { Happiness = -5 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { apologized_gaffe = true }, feed = "Your quick apology limited the damage." },
			{ text = "Explain the context - double down", effects = { Happiness = 3 }, royaltyEffect = { popularity = -10, favor = 5 }, setFlags = { defiant_royal = true }, feed = "Some appreciated your honesty, others didn't." },
			{ text = "Laugh it off with humor", effects = { Happiness = 10 }, royaltyEffect = { popularity = 15, favor = 5 }, feed = "Your sense of humor won the day!" },
			{ text = "Stay silent and let it blow over", effects = { Happiness = -3 }, royaltyEffect = { popularity = -5, favor = 5 }, feed = "The controversy eventually faded." },
		},
	},
}

-- Add expanded events to main list
for _, event in ipairs(RoyaltyEvents.ExpandedRoyalEvents) do
	table.insert(RoyaltyEvents.LifeEvents, event)
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: ADDITIONAL PERSONALIZED ROYAL EVENTS
-- User feedback: "expand more variety" and "have stuff actually personalized"
-- ═══════════════════════════════════════════════════════════════════════════════

local AdditionalRoyalEvents = {
	-- LINE OF SUCCESSION EVENTS
	{
		id = "royal_succession_rivalry",
		title = "👑 Sibling Rivalry",
		emoji = "👑",
		text = function(state)
			local rs = state.RoyalState or {}
			local linePos = rs.lineOfSuccession or 1
			if linePos == 1 then
				return "Your younger sibling is envious of your position as heir to the throne. Rumors of palace intrigue are spreading."
			else
				return "As the spare, you sometimes wonder what life would be like if you were first in line. Your older sibling seems to get all the attention."
			end
		end,
		minAge = 16,
		maxAge = 40,
		isRoyalOnly = true,
		cooldown = 5,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "Maintain a close bond", effects = { Happiness = 10 }, royaltyEffect = { popularity = 8, favor = 5 }, setFlags = { close_siblings = true }, feedText = "Family unity wins the day." },
			{ text = "Focus on your own path", effects = { Happiness = 5, Smarts = 5 }, royaltyEffect = { popularity = 3, favor = 5 }, feedText = "You're carving your own identity." },
			{ text = "Compete for attention", effects = { Happiness = -5 }, royaltyEffect = { popularity = -10, favor = 5 }, setFlags = { competitive_royal = true }, feedText = "The rivalry becomes public knowledge." },
		},
	},
	
	-- MONARCH DAILY LIFE
	{
		id = "royal_morning_routine",
		title = "☀️ A Day in Royal Life",
		emoji = "☀️",
		text = function(state)
			local rs = state.RoyalState or {}
			local palace = rs.palace or "the palace"
			local country = rs.countryName or "the kingdom"
			local isMonarch = state.Flags and state.Flags.is_monarch
			
			if isMonarch then
				return string.format("Another day as ruler of %s. Your schedule at %s is packed with meetings, ceremonies, and official duties. How do you approach the day?", country, palace)
			else
				return string.format("Life at %s has its routines. As a member of the royal family of %s, you have some flexibility in how you spend your time.", palace, country)
			end
		end,
		minAge = 18,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 4, -- L-024: Increased from 2 to prevent spam
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Embrace every duty with energy", effects = { Happiness = 5, Health = -3 }, royaltyEffect = { popularity = 10, favor = 5 }, feedText = "Your dedication is admired." },
			{ text = "Balance work and personal time", effects = { Happiness = 10 }, royaltyEffect = { popularity = 5, favor = 5 }, feedText = "A healthy balance keeps you going." },
			{ text = "Delegate to staff and relax", effects = { Happiness = 15, Health = 5 }, royaltyEffect = { popularity = -5, favor = 5 }, feedText = "Some call it lazy, you call it self-care." },
			{ text = "Skip duties for a secret adventure", effects = { Happiness = 20 }, royaltyEffect = { popularity = -15, favor = 5 }, setFlags = { rebellious_royal = true }, feedText = "What happens outside the palace stays outside!" },
		},
	},
	
	-- INTERNATIONAL RELATIONS
	{
		id = "royal_diplomatic_visit",
		title = "🌍 Diplomatic Visit",
		emoji = "🌍",
		text = function(state)
			local rs = state.RoyalState or {}
			local country = rs.countryName or "your country"
			local destinations = { "France", "Germany", "Japan", "the United States", "Brazil", "India", "South Korea" }
			local destination = destinations[math.random(#destinations)]
			
			return string.format("You're representing %s on an official visit to %s! This diplomatic trip could strengthen international relations.", country, destination)
		end,
		minAge = 21,
		maxAge = 85,
		isRoyalOnly = true,
		cooldown = 3,
		eligibility = function(state) return canHaveRoyalEvents(state) and isActiveRoyal(state) end,
		choices = {
			{ text = "Focus on formal diplomacy", effects = { Smarts = 5 }, royaltyEffect = { popularity = 15, favor = 5 }, feedText = "Your diplomatic skills impressed world leaders." },
			{ text = "Connect with local people", effects = { Happiness = 10 }, royaltyEffect = { popularity = 20, favor = 5 }, feedText = "The locals loved meeting you!" },
			{ text = "Promote trade and business", effects = { Money = 500000 }, royaltyEffect = { popularity = 10, favor = 5 }, feedText = "Your economic diplomacy paid off!" },
			{ text = "Have too much fun and cause a scandal", effects = { Happiness = 15 }, royaltyEffect = { popularity = -25, favor = 5 }, setFlags = { diplomatic_scandal = true }, feedText = "The tabloids have a field day!" },
		},
	},
	
	-- ROYAL FASHION
	{
		id = "royal_fashion_moment",
		title = "👗 Fashion Statement",
		emoji = "👗",
		text = function(state)
			local gender = (state.Gender or "Male"):lower()
			if gender == "male" then
				return "A major royal event is coming up. Your choice of outfit will be analyzed by fashion critics worldwide!"
			else
				return "All eyes will be on you at the upcoming state event. Your fashion choice could set trends across the world!"
			end
		end,
		minAge = 18,
		maxAge = 70,
		isRoyalOnly = true,
		cooldown = 4, -- L-024: Increased from 2 to prevent spam
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "Wear a classic, timeless outfit", effects = { Looks = 3 }, royaltyEffect = { popularity = 10, favor = 5 }, feedText = "Elegant and sophisticated!" },
			{ text = "Take a fashion risk with bold choices", effects = { Looks = 5, Happiness = 5 }, royaltyEffect = { popularity = 15, favor = 5 }, feedText = "Fashion magazines are obsessed!" },
			{ text = "Support a local designer", effects = { Happiness = 8, Money = -50000 }, royaltyEffect = { popularity = 20, favor = 5 }, feedText = "Your patriotic fashion choice wins hearts!", eligibility = function(state) return (state.Money or 0) >= 50000 end },
			{ text = "Repeat an outfit to reduce waste", effects = { Happiness = 5 }, royaltyEffect = { popularity = 12, favor = 5 }, feedText = "Sustainable royalty! The eco-conscious love it." },
		},
	},
	
	-- ROYAL PARENTING (for royals with children)
	{
		id = "royal_parenting_choice",
		title = "👨‍👩‍👧 Royal Parenting",
		emoji = "👨‍👩‍👧",
		text = "As a royal parent, you must balance tradition with modern parenting. How will you raise your children?",
		minAge = 25,
		maxAge = 60,
		isRoyalOnly = true,
		oneTime = true,
		conditions = { requiresFlags = { has_heir = true } },
		eligibility = function(state) return canHaveRoyalEvents(state) and state.Flags and state.Flags.has_heir end,
		choices = {
			{ text = "Traditional royal upbringing", effects = { Smarts = 3 }, royaltyEffect = { popularity = 8, favor = 5 }, setFlags = { traditional_parent = true }, feedText = "Maintaining centuries of tradition." },
			{ text = "Send them to regular school", effects = { Happiness = 10 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { modern_parent = true }, feedText = "A more normal childhood for the next generation." },
			{ text = "Homeschool with the best tutors", effects = { Smarts = 5, Money = -200000 }, royaltyEffect = { popularity = 5, favor = 5 }, feedText = "The finest education money can buy!", eligibility = function(state) return (state.Money or 0) >= 200000 end },
			{ text = "Let them choose their own path", effects = { Happiness = 8 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { relaxed_parent = true }, feedText = "Freedom within the palace walls." },
		},
	},
	
	-- ROYAL AGING
	{
		id = "royal_milestone_birthday",
		title = "🎂 Royal Milestone Birthday",
		emoji = "🎂",
		text = function(state)
			local age = state.Age or 50
			local rs = state.RoyalState or {}
			local country = rs.countryName or "the nation"
			
			if age >= 70 then
				return string.format("Your %dth birthday! %s honors your long life and service. How will you celebrate?", age, country)
			elseif age >= 50 then
				return string.format("Your %dth birthday! A significant milestone. %s watches to see how you mark this occasion.", age, country)
			else
				return string.format("Your %dth birthday is approaching! As royalty, even your birthday is a public affair.", age)
			end
		end,
		minAge = 30,
		maxAge = 100,
		isRoyalOnly = true,
		cooldown = 10,
		eligibility = function(state) 
			local age = state.Age or 0
			return canHaveRoyalEvents(state) and (age == 30 or age == 40 or age == 50 or age == 60 or age == 70 or age == 80 or age == 90)
		end,
		choices = {
			{ text = "Grand national celebration", effects = { Happiness = 20, Money = -5000000 }, royaltyEffect = { popularity = 25, favor = 5 }, feedText = "An unforgettable celebration!", eligibility = function(state) return (state.Money or 0) >= 5000000 end },
			{ text = "Charity gala in your honor", effects = { Happiness = 15, Money = -1000000 }, royaltyEffect = { popularity = 30, favor = 5 }, feedText = "Celebrating by giving back!", eligibility = function(state) return (state.Money or 0) >= 1000000 end },
			{ text = "Private family gathering", effects = { Happiness = 15 }, royaltyEffect = { popularity = 5, favor = 5 }, feedText = "Precious time with loved ones." },
			{ text = "Work as usual - no fuss", effects = { Happiness = 5 }, royaltyEffect = { popularity = 10, favor = 5 }, feedText = "Your humility is admired." },
		},
	},
	
	-- ROYAL LEGACY
	{
		id = "royal_legacy_planning",
		title = "📜 Planning Your Legacy",
		emoji = "📜",
		text = function(state)
			local rs = state.RoyalState or {}
			local reignYears = rs.reignYears or 0
			local isMonarch = state.Flags and state.Flags.is_monarch
			
			if isMonarch and reignYears >= 10 then
				return string.format("After %d years on the throne, you're thinking about your legacy. What do you want to be remembered for?", reignYears)
			else
				return "As a member of the royal family, you wonder how history will remember you. What mark will you leave?"
			end
		end,
		minAge = 50,
		maxAge = 95,
		isRoyalOnly = true,
		oneTime = true,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "Champion modernization", effects = { Smarts = 10 }, royaltyEffect = { popularity = 15, favor = 5 }, setFlags = { legacy_modernizer = true }, feedText = "A monarch of progress!" },
			{ text = "Preserve traditions", effects = { Happiness = 5 }, royaltyEffect = { popularity = 12, favor = 5 }, setFlags = { legacy_traditionalist = true }, feedText = "Guardian of heritage." },
			{ text = "Focus on charitable works", effects = { Happiness = 15 }, royaltyEffect = { popularity = 25, favor = 5 }, setFlags = { legacy_philanthropist = true }, feedText = "A legacy of compassion." },
			{ text = "Build monuments and institutions", effects = { Money = -10000000 }, royaltyEffect = { popularity = 20, favor = 5 }, setFlags = { legacy_builder = true }, feedText = "Your name will endure in stone!", eligibility = function(state) return (state.Money or 0) >= 10000000 end },
		},
	},
}

-- Add additional personalized events to main list
for _, event in ipairs(AdditionalRoyalEvents) do
	table.insert(RoyaltyEvents.LifeEvents, event)
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #ROYAL-6: ROYAL RECOGNITION EVENTS
-- User bug: "I don't think I become royal because it just seems I am a normal person"
-- These events make royalty feel SPECIAL - people recognize and treat you differently!
-- ═══════════════════════════════════════════════════════════════════════════════
local RoyalRecognitionEvents = {
	{
		id = "royal_public_outing",
		title = "👑 Recognized in Public",
		emoji = "👑",
		text = function(state)
			local title = (state.RoyalState and state.RoyalState.title) or "Your Highness"
			local country = (state.RoyalState and state.RoyalState.countryName) or "the Kingdom"
			return string.format("While out in public, someone spots you and bows respectfully. 'Is that %s %s?!' Soon a small crowd gathers, phones out, wanting photos with royalty from %s!", title, state.Name or "Your Highness", country)
		end,
		question = "How do you handle the attention?",
		minAge = 5,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4, -- L-024: Increased from 2 to prevent spam
		maxOccurrences = 15,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "Wave gracefully and pose for photos", effects = { Happiness = 8 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { photogenic_royal = true }, feed = "You handled the attention like a true royal! The photos will be all over social media." },
			{ text = "Stop and chat with your subjects warmly", effects = { Happiness = 10, Looks = 2 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { people_person_royal = true }, feed = "Your warmth and accessibility made everyone's day! 'The royal actually talked to me!'" },
			{ text = "Politely excuse yourself - duty calls", effects = { Happiness = 3 }, royaltyEffect = { popularity = -2, favor = 5 }, feed = "You maintained your privacy but seemed a bit aloof." },
			{ text = "Security escorts you away quickly", effects = { Happiness = -2 }, royaltyEffect = { popularity = -5, favor = 5 }, setFlags = { privacy_focused = true }, feed = "Your security team swept you away. 'Too good for us commoners?' some muttered." },
		},
	},
	{
		id = "royal_vip_treatment",
		title = "✨ VIP Royal Treatment",
		emoji = "✨",
		text = function(state)
			local title = (state.RoyalState and state.RoyalState.title) or "Your Highness"
			local venues = { "a luxury restaurant", "an exclusive nightclub", "a high-end boutique", "a five-star hotel", "a premiere event" }
			local venue = venues[math.random(1, #venues)]
			return string.format("You arrive at %s and immediately the staff recognizes you. 'Your %s! Right this way!' They clear the VIP area instantly.", venue, title)
		end,
		question = "How do you enjoy this royal privilege?",
		minAge = 16,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 12,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "Accept the VIP treatment graciously", effects = { Happiness = 12 }, royaltyEffect = { popularity = 3, favor = 5 }, feed = "Being royalty has its perks! The VIP treatment was divine." },
			{ text = "Invite some regular people to join you", effects = { Happiness = 10 }, royaltyEffect = { popularity = 8, favor = 5 }, setFlags = { generous_royal = true }, feed = "You made some lucky commoners' night by inviting them to the VIP section!" },
			{ text = "Leave a massive tip for the staff", effects = { Happiness = 8, Money = -5000 }, royaltyEffect = { popularity = 5, favor = 5 }, feed = "Your generosity will be talked about for weeks!" },
			{ text = "Ask to be treated like everyone else", effects = { Happiness = 5 }, royaltyEffect = { popularity = 10, favor = 5 }, setFlags = { humble_royal = true }, feed = "Your humility impressed everyone. 'A royal who wants to be normal!'" },
		},
	},
	{
		id = "royal_child_encounter",
		title = "👧 Child Asks for Royal Blessing",
		emoji = "👧",
		text = function(state)
			local title = (state.RoyalState and state.RoyalState.title) or "Your Highness"
			return string.format("A small child approaches you with wide eyes. 'Are you a REAL %s?!' Their parent looks mortified but the child is awestruck.", title)
		end,
		question = "How do you respond to the child?",
		minAge = 10,
		maxAge = 85,
		isRoyalOnly = true,
		cooldown = 4,
		maxOccurrences = 8,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "Kneel down and chat with them warmly", effects = { Happiness = 15 }, royaltyEffect = { popularity = 12, favor = 5 }, setFlags = { loves_children = true }, feed = "The child was speechless with joy! This moment will be a core memory for them." },
			{ text = "Give them a royal pin or small gift", effects = { Happiness = 12, Money = -100 }, royaltyEffect = { popularity = 10, favor = 5 }, feed = "The child screamed with joy! 'I got a gift from royalty!'" },
			{ text = "Pose for a photo with them", effects = { Happiness = 10 }, royaltyEffect = { popularity = 8, favor = 5 }, feed = "That photo is going to be framed on their wall forever!" },
			{ text = "Have security move them along", effects = { Happiness = -3 }, royaltyEffect = { popularity = -8, favor = 5 }, feed = "The child burst into tears. The parent gave you a dirty look. Not your finest moment." },
		},
	},
	{
		id = "royal_media_attention",
		title = "📰 Royal News Coverage",
		emoji = "📰",
		text = function(state)
			local title = (state.RoyalState and state.RoyalState.title) or "Your Highness"
			local country = (state.RoyalState and state.RoyalState.countryName) or "the Kingdom"
			local topics = { "your fashion choices", "your recent outing", "your charitable work", "your love life speculation", "your future royal duties" }
			local topic = topics[math.random(1, #topics)]
			return string.format("The tabloids and news are buzzing about %s! As %s of %s, your every move is scrutinized.", topic, title, country)
		end,
		question = "How do you handle the media attention?",
		minAge = 13,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4, -- L-024: Increased from 2 to prevent spam
		maxOccurrences = 20,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "Embrace it - post more on royal social media", effects = { Happiness = 5 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { media_savvy = true }, feed = "Your social media engagement is through the roof!" },
			{ text = "Give an exclusive interview", effects = { Happiness = 3 }, royaltyEffect = { popularity = 8, favor = 5 }, feed = "The interview humanized you. Public approval rises." },
			{ text = "No comment - maintain royal mystery", effects = { Happiness = 2 }, royaltyEffect = { popularity = 0, favor = 5 }, feed = "The mystery continues. Some respect it, others want more." },
			{ text = "Release a stern statement demanding privacy", effects = { Happiness = -2 }, royaltyEffect = { popularity = -5, favor = 5 }, feed = "Your statement backfired. 'They chose to be royal!'" },
		},
	},
	{
		id = "royal_staff_interaction",
		title = "🧹 Palace Staff Moment",
		emoji = "🧹",
		text = function(state)
			local palace = (state.RoyalState and state.RoyalState.palace) or "the Palace"
			return string.format("One of the loyal staff members at %s approaches you with a nervous request. They've served the royal family for decades.", palace)
		end,
		question = "What do they want?",
		minAge = 8,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 5,
		maxOccurrences = 6,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "They want a photo with you - grant it warmly", effects = { Happiness = 8 }, royaltyEffect = { popularity = 5, favor = 5 }, setFlags = { kind_to_staff = true }, feed = "The staff member was overjoyed! 'The royal family are so kind!'" },
			{ text = "They need help with a family medical bill - help them", effects = { Happiness = 12, Money = -10000 }, royaltyEffect = { popularity = 8, favor = 5 }, setFlags = { generous_employer = true }, feed = "You changed their life. Word spread about your generosity." },
			{ text = "They have a suggestion for improving palace operations - listen", effects = { Happiness = 5, Smarts = 3 }, royaltyEffect = { popularity = 3, favor = 5 }, feed = "Their suggestion was actually brilliant! Staff feel valued." },
			{ text = "Tell them to go through proper channels", effects = { Happiness = -2 }, royaltyEffect = { popularity = -3, favor = 5 }, feed = "Bureaucracy wins. The staff member looked disappointed." },
		},
	},
	{
		id = "royal_luxury_car",
		title = "🚗 Royal Motorcade",
		emoji = "🚗",
		text = function(state)
			local title = (state.RoyalState and state.RoyalState.title) or "Your Highness"
			return string.format("Your royal motorcade speeds through the city. People stop on sidewalks, pointing and waving as the %s passes!", title)
		end,
		question = "How do you handle the motorcade experience?",
		minAge = 5,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 3,
		maxOccurrences = 10,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{ text = "Wave regally to the crowds from the window", effects = { Happiness = 10 }, royaltyEffect = { popularity = 8, favor = 5 }, setFlags = { loves_motorcades = true }, feed = "The crowds went wild when you waved! Photos everywhere!" },
			{ text = "Roll down the window and really connect with people", effects = { Happiness = 12 }, royaltyEffect = { popularity = 12, favor = 5 }, feed = "Security was nervous but the people LOVED your accessibility!" },
			{ text = "Read a book - it's just transport", effects = { Happiness = 2, Smarts = 3 }, royaltyEffect = { popularity = -2, favor = 5 }, feed = "Efficient use of time, but missed an opportunity to connect." },
			{ text = "Ask the driver to take a scenic detour", effects = { Happiness = 6 }, royaltyEffect = { popularity = 3, favor = 5 }, feed = "You got to see parts of the kingdom you'd never noticed before!" },
		},
	},
}

-- Add royal recognition events to main list
for _, event in ipairs(RoyalRecognitionEvents) do
	table.insert(RoyaltyEvents.LifeEvents, event)
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #ROYAL-EXPAND: MASSIVE ROYAL EVENT EXPANSION
-- User complaint: "royalty needs way more variety and personalization"
-- Added 20+ new events with dynamic text, text variants, and flag-based personalization
-- ═══════════════════════════════════════════════════════════════════════════════

local ExpandedRoyalVariety = {
	-- ROYAL SHOPPING EXPERIENCE
	{
		id = "royal_shopping_experience",
		title = "👑 Royal Shopping",
		emoji = "🛍️",
		textVariants = {
			"The finest boutiques in the city have been closed to the public for your private shopping experience!",
			"You've requested a personal viewing at an exclusive jewelry store. The pieces being shown are worth millions.",
			"Fashion designers are competing for your attention, offering custom pieces for the next royal gala.",
			"A luxury car dealership has prepared a private showing of their most exclusive vehicles just for you.",
		},
		text = "As royalty, shopping isn't just shopping - it's an exclusive experience with the world's finest goods.",
		question = "How do you approach this royal shopping experience?",
		minAge = 18,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 4,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Buy something extravagant ($100,000+)",
				effects = { Happiness = 15, Money = -150000 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { luxury_shopper = true },
				feed = "You purchased an incredible piece! The tabloids will have opinions about this...",
				eligibility = function(state) return (state.Money or 0) >= 150000, "💸 Need $150K" end,
			},
			{
				text = "Browse and appreciate but buy nothing",
				effects = { Happiness = 8, Smarts = 2 },
				royaltyEffect = { popularity = 5, favor = 5 },
				feed = "You showed restraint and class. 'A wise royal!' the staff whispered.",
			},
			{
				text = "Buy gifts for the staff who served you",
				effects = { Happiness = 12, Money = -5000 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { generous_royal = true },
				feed = "The staff were moved to tears! Word of your generosity spread quickly.",
			},
			{
				text = "Request items be sent to a charity auction",
				effects = { Happiness = 10 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { charitable_shopper = true },
				feed = "Your charitable thinking impressed everyone! Headlines praised your philanthropy.",
			},
		},
	},
	-- ROYAL HEALTH CHECKUP
	{
		id = "royal_health_checkup",
		title = "👑 Royal Health Assessment",
		emoji = "🏥",
		text = function(state)
			local age = state.Age or 30
			if age < 30 then
				return "The royal physician arrives for your annual health assessment. As a young royal, you're expected to maintain peak condition for your duties."
			elseif age < 50 then
				return "Time for your comprehensive royal health screening. The nation watches your health closely - you represent stability."
			else
				return "The royal medical team has scheduled an extensive examination. At your age, the succession must be carefully considered."
			end
		end,
		question = "The royal physician has recommendations...",
		minAge = 20,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 5,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Follow all medical advice strictly",
				effects = { Health = 10, Happiness = -3 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { health_conscious_royal = true },
				feed = "You're taking your royal responsibility to stay healthy seriously!",
			},
			{
				text = "Hire additional private specialists",
				effects = { Health = 15, Money = -50000, Happiness = 5 },
				royaltyEffect = { popularity = 3, favor = 5 },
				feed = "The best doctors in the world are now monitoring your health!",
				eligibility = function(state) return (state.Money or 0) >= 50000, "💸 Need $50K" end,
			},
			{
				text = "Politely ignore the recommendations",
				effects = { Health = -5, Happiness = 5 },
				royaltyEffect = { popularity = -2, favor = 5 },
				feed = "You'll live your royal life your way, health be damned!",
			},
		},
	},
	-- ROYAL SCANDAL AVERTED
	{
		id = "royal_scandal_averted",
		title = "👑 Scandal Narrowly Avoided",
		emoji = "😰",
		textVariants = {
			"A photographer almost caught you in an embarrassing situation! Your security intervened just in time.",
			"Someone tried to sell fake 'royal secrets' to the tabloids. The palace legal team stopped it.",
			"An old acquaintance threatened to reveal unflattering stories. The situation needs handling.",
			"A distant relative is making claims about the royal family. This could get messy.",
		},
		text = "A potential scandal threatens your royal reputation! Quick action is needed.",
		question = "How do you handle this delicate situation?",
		minAge = 18,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 6,
		baseChance = 0.3,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Pay for their silence ($200,000)",
				effects = { Money = -200000, Happiness = -5 },
				royaltyEffect = { popularity = 0, favor = 5 },
				setFlags = { paid_for_silence = true },
				feed = "The scandal was buried. But at what cost to your integrity?",
				eligibility = function(state) return (state.Money or 0) >= 200000, "💸 Need $200K" end,
			},
			{
				text = "Let the palace PR team handle it",
				effects = { Happiness = 2 },
				royaltyEffect = { popularity = -5, favor = 5 },
				feed = "The official response was... bureaucratic. Some believed it, some didn't.",
			},
			{
				text = "Get ahead of it - address it publicly",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { transparent_royal = true },
				feed = "Your honesty was refreshing! The public appreciated your transparency.",
			},
			{
				text = "Have palace security investigate",
				effects = { Happiness = -2 },
				royaltyEffect = { popularity = -3, favor = 5 },
				setFlags = { paranoid_royal = true },
				feed = "The investigation found nothing concrete, but rumors persist.",
			},
		},
	},
	-- ROYAL CULTURAL EVENT
	{
		id = "royal_cultural_event",
		title = "👑 Royal Cultural Patronage",
		emoji = "🎭",
		textVariants = {
			"The Royal Opera House is premiering a new production in your honor!",
			"A famous artist wants to paint your official portrait.",
			"The national museum is unveiling a new wing and wants you as guest of honor.",
			"A world-renowned orchestra is performing a piece composed specifically for you.",
		},
		text = "As a patron of the arts, you're invited to a significant cultural event.",
		question = "How do you engage with this cultural moment?",
		minAge = 12,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Fully immerse yourself and learn",
				effects = { Happiness = 12, Smarts = 5 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { cultured_royal = true },
				feed = "Your genuine interest in the arts impressed everyone! A true patron!",
			},
			{
				text = "Make a substantial donation ($500,000)",
				effects = { Happiness = 10, Money = -500000 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { arts_benefactor = true },
				feed = "Your donation will support the arts for years! Buildings may be named after you!",
				eligibility = function(state) return (state.Money or 0) >= 500000, "💸 Need $500K" end,
			},
			{
				text = "Attend but stay for minimum time",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = 2, favor = 5 },
				feed = "You showed up. That's what matters... technically.",
			},
		},
	},
	-- ROYAL TRAVEL EXPERIENCE
	{
		id = "royal_travel_experience",
		title = "👑 Royal Journey",
		emoji = "✈️",
		textVariants = {
			"The royal jet is prepared for your diplomatic visit abroad. Nations are eager to host you.",
			"Your yacht is ready for a Mediterranean cruise. Privacy and luxury await.",
			"The Orient Express has a private carriage reserved exclusively for you.",
			"A safari lodge in Africa has been secured for your private use.",
		},
		text = "As royalty, you have access to the most exclusive travel experiences in the world.",
		question = "What kind of royal journey appeals to you?",
		minAge = 18,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 5,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Diplomatic state visit (official)",
				effects = { Happiness = 8, Smarts = 5 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { diplomatic_traveler = true },
				feed = "Your state visit strengthened international relations! A royal success!",
			},
			{
				text = "Private luxury vacation ($300,000)",
				effects = { Happiness = 20, Health = 5, Money = -300000 },
				royaltyEffect = { popularity = -8, favor = 5 },
				setFlags = { jet_setter = true },
				feed = "Pure relaxation! But tabloids criticized your 'extravagance'.",
				eligibility = function(state) return (state.Money or 0) >= 300000, "💸 Need $300K" end,
			},
			{
				text = "Humanitarian mission abroad",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = 25, favor = 5 },
				setFlags = { humanitarian_royal = true },
				feed = "Your visit to crisis zones moved the nation. You're truly making a difference!",
			},
			{
				text = "Stay home and enjoy palace life",
				effects = { Happiness = 5 },
				royaltyEffect = { popularity = 0, favor = 5 },
				feed = "Sometimes the best trip is no trip at all. Palace comforts await.",
			},
		},
	},
	-- ROYAL PET
	{
		id = "royal_pet_life",
		title = "👑 Royal Pet",
		emoji = "🐕",
		textVariants = {
			"Your beloved royal corgis are the stars of the palace! They have their own staff.",
			"The royal stables house some of the finest horses in the world.",
			"Your pet falcon is ready for the traditional royal hunt.",
			"The palace gardens are home to rare and exotic animals.",
		},
		text = "Royal pets live lives most people can only dream of. Your animal companions are treated like... well, royalty!",
		question = "How do you spend time with your royal pets today?",
		minAge = 8,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Take them on an official appearance",
				effects = { Happiness = 12 },
				royaltyEffect = { popularity = 10, favor = 5 },
				setFlags = { pet_loving_royal = true },
				feed = "The public went crazy for your adorable pets! 'Best royal moment ever!'",
			},
			{
				text = "Spend quiet time in the gardens together",
				effects = { Happiness = 15, Health = 3 },
				royaltyEffect = { popularity = 3, favor = 5 },
				feed = "Peaceful moments like these are priceless. Pure royal relaxation.",
			},
			{
				text = "Commission a portrait of your pet ($50,000)",
				effects = { Happiness = 10, Money = -50000 },
				royaltyEffect = { popularity = -2, favor = 5 },
				setFlags = { pet_portrait = true },
				feed = "A master artist has immortalized your beloved companion!",
				eligibility = function(state) return (state.Money or 0) >= 50000, "💸 Need $50K" end,
			},
		},
	},
	-- ROYAL TECHNOLOGY
	{
		id = "royal_technology_upgrade",
		title = "👑 Royal Modernization",
		emoji = "💻",
		text = function(state)
			local age = state.Age or 30
			if age < 35 then
				return "As a younger royal, you understand social media and technology better than the old guard. The palace needs modernizing!"
			else
				-- CRITICAL FIX: Kid-friendly wording
				return "Technology is changing how the royal family connects with people. Should the palace use more technology?"
			end
		end,
		question = "How should the royal family approach technology?",
		minAge = 18,
		maxAge = 60,
		isRoyalOnly = true,
		cooldown = 6,
		oneTime = true,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Launch a modern royal social media presence",
				effects = { Happiness = 10, Smarts = 3 },
				royaltyEffect = { popularity = 20, favor = 5 },
				setFlags = { tech_savvy_royal = true },
				-- CRITICAL FIX: Kid-friendly wording
				feed = "The royal accounts went viral! Young people are actually interested in the royal family now!",
			},
			{
				text = "Keep traditions - no major changes",
				effects = { Happiness = 3 },
				royaltyEffect = { popularity = -5, favor = 5 },
				setFlags = { traditional_royal = true },
				feed = "Critics say you're out of touch. But some appreciate the stability.",
			},
			{
				text = "Hire a young tech-savvy advisor",
				effects = { Money = -100000, Happiness = 8 },
				royaltyEffect = { popularity = 12, favor = 5 },
				-- CRITICAL FIX: Kid-friendly wording
				feed = "The advisor's ideas are transforming how people see the royal family!",
				eligibility = function(state) return (state.Money or 0) >= 100000, "💸 Need $100K" end,
			},
		},
	},
	-- ROYAL BIRTHDAY CELEBRATION
	{
		id = "royal_birthday_grand",
		title = "👑 Royal Birthday Celebration",
		emoji = "🎂",
		text = function(state)
			local age = state.Age or 30
			local country = (state.RoyalState and state.RoyalState.countryName) or "the Kingdom"
			if age == 18 then
				return string.format("Your 18th birthday is a national event! All of %s prepares to celebrate your coming of age.", country)
			elseif age == 21 then
				return string.format("Your 21st birthday! %s celebrates as you reach full legal adulthood.", country)
			elseif age % 10 == 0 then
				return string.format("Your %dth birthday is a major milestone! %s plans grand celebrations.", age, country)
			else
				return string.format("Another royal birthday! How will %s celebrate you this year?", country)
			end
		end,
		question = "How do you want to celebrate your royal birthday?",
		minAge = 16,
		maxAge = 90,
		isRoyalOnly = true,
		cooldown = 4, -- L-024: Increased from 1 to prevent spam
		maxOccurrences = 75,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Grand public celebration ($2,000,000)",
				effects = { Happiness = 25, Money = -2000000 },
				royaltyEffect = { popularity = 30, favor = 5 },
				setFlags = { grand_birthday = true },
				feed = "The celebration was magnificent! Streets filled with well-wishers!",
				eligibility = function(state) return (state.Money or 0) >= 2000000, "💸 Need $2M" end,
			},
			{
				text = "Intimate palace celebration ($100,000)",
				effects = { Happiness = 20, Money = -100000 },
				royaltyEffect = { popularity = 10, favor = 5 },
				feed = "A beautiful celebration with close family and friends.",
				eligibility = function(state) return (state.Money or 0) >= 100000, "💸 Need $100K" end,
			},
			{
				text = "Charity gala in your honor",
				effects = { Happiness = 18 },
				royaltyEffect = { popularity = 25, favor = 5 },
				setFlags = { charitable_birthday = true },
				feed = "Your birthday raised millions for charity! Headlines praised your generosity.",
			},
			{
				text = "Private day - just for you",
				effects = { Happiness = 15, Health = 5 },
				royaltyEffect = { popularity = 5, favor = 5 },
				feed = "A quiet day of reflection. Sometimes royalty needs peace too.",
			},
		},
	},
	-- ROYAL INVESTMENT
	{
		id = "royal_wealth_opportunity",
		title = "👑 Royal Investment",
		emoji = "💰",
		textVariants = {
			"The royal financial advisors present a portfolio of investment opportunities.",
			"A promising startup wants the prestige of royal investment backing.",
			"Agricultural land bordering royal estates is available for purchase.",
			"A historic castle is on the market - perfect for royal acquisition.",
		},
		text = "The royal portfolio managers have identified investment opportunities.",
		question = "How should you grow the royal wealth?",
		minAge = 21,
		maxAge = 80,
		isRoyalOnly = true,
		cooldown = 5,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Make a bold investment ($5,000,000)",
				effects = { Money = -5000000 },
				royaltyEffect = { popularity = -3, favor = 5 },
				feedText = "Investing...",
				eligibility = function(state) return (state.Money or 0) >= 5000000, "💸 Need $5M" end,
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.6 then
						state.Money = (state.Money or 0) + 8000000
						state:ModifyStat("Happiness", 20)
						state:AddFeed("💰 INCREDIBLE RETURN! Your $5M became $8M! The royal fortune grows!")
					elseif roll < 0.9 then
						state.Money = (state.Money or 0) + 5000000
						state:ModifyStat("Happiness", 5)
						state:AddFeed("💰 Investment broke even. Not bad, not great.")
					else
						state:ModifyStat("Happiness", -15)
						state:AddFeed("💰 Investment failed. $5M lost. Even royals make bad calls sometimes...")
					end
				end,
			},
			{
				text = "Conservative investment ($1,000,000)",
				effects = { Money = -1000000 },
				royaltyEffect = { popularity = 0, favor = 5 },
				feedText = "Playing it safe...",
				eligibility = function(state) return (state.Money or 0) >= 1000000, "💸 Need $1M" end,
				onResolve = function(state)
					local returns = math.random(50000, 200000)
					state.Money = (state.Money or 0) + 1000000 + returns
					state:ModifyStat("Happiness", 8)
					state:AddFeed(string.format("💰 Safe and steady! Made $%d in returns.", returns))
				end,
			},
			{
				text = "Invest in sustainable/ethical causes",
				effects = { Money = -500000, Happiness = 10 },
				royaltyEffect = { popularity = 15, favor = 5 },
				setFlags = { ethical_investor = true },
				feed = "Your ethical investments make a statement! The public loves socially conscious royalty.",
				eligibility = function(state) return (state.Money or 0) >= 500000, "💸 Need $500K" end,
			},
			{
				text = "Leave it to the advisors",
				effects = { Happiness = 3 },
				feed = "The professionals will handle it. Less stress, less reward.",
			},
		},
	},
	-- ROYAL ROMANTIC LIFE
	{
		id = "royal_dating_pressure",
		title = "👑 Royal Love Life",
		emoji = "💕",
		text = function(state)
			local flags = state.Flags or {}
			if flags.married then
				return "The palace is buzzing about the state of your royal marriage. Tabloids speculate constantly about your relationship."
			else
				return "Everyone from the palace staff to tabloid readers wants to know: who will capture the royal heart? The pressure to find a suitable match is immense."
			end
		end,
		question = "How do you handle your romantic life as royalty?",
		minAge = 18,
		maxAge = 50,
		isRoyalOnly = true,
		cooldown = 5,
		eligibility = function(state) return canHaveRoyalEvents(state) end,
		choices = {
			{
				text = "Date whoever you want - protocol be damned",
				effects = { Happiness = 15 },
				royaltyEffect = { popularity = -10, favor = 5 },
				setFlags = { rebellious_romantic = true },
				feed = "Your choice of partner shocked the traditionalists! But love is love.",
			},
			{
				text = "Only consider 'suitable' matches",
				effects = { Happiness = -5, Smarts = 2 },
				royaltyEffect = { popularity = 5, favor = 5 },
				setFlags = { traditional_romantic = true },
				feed = "Playing by the rules. Your options are limited but 'appropriate'.",
			},
			{
				text = "Focus on royal duties, not romance",
				effects = { Happiness = -3 },
				royaltyEffect = { popularity = 8, favor = 5 },
				setFlags = { duty_first = true },
				feed = "Crown before heart. Some admire your dedication, others pity you.",
			},
			{
				text = "Keep your private life completely secret",
				effects = { Happiness = 8 },
				royaltyEffect = { popularity = 0, favor = 5 },
				setFlags = { private_romantic = true },
				feed = "The mystery only makes people more curious! But you have peace.",
			},
		},
	},
}

-- Add expanded variety events to main list
for _, event in ipairs(ExpandedRoyalVariety) do
	table.insert(RoyaltyEvents.LifeEvents, event)
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #576: Helper function to check if education is royal
-- Prevents royals from getting normal school events
-- ════════════════════════════════════════════════════════════════════════════
function RoyaltyEvents.isRoyalEducation(state)
	if not state then return false end
	
	-- Check if player is royalty
	if state.Flags and state.Flags.is_royalty then
		return true
	end
	
	if state.RoyalState and state.RoyalState.isRoyal then
		return true
	end
	
	-- Check education data
	if state.EducationData and state.EducationData.isRoyalEducation then
		return true
	end
	
	return false
end

-- CRITICAL FIX #577: Block normal school for royals
function RoyaltyEvents.shouldBlockNormalSchool(state)
	return RoyaltyEvents.isRoyalEducation(state)
end

-- ════════════════════════════════════════════════════════════════════════════
-- EXPANDED ROYAL EVENTS
-- ════════════════════════════════════════════════════════════════════════════

local ExpandedRoyalEvents = {
	{
		id = "royal_treasury_decision",
		title = "👑 The Royal Treasury",
		text = function(state)
			local name = state.Name or "Your Majesty"
			return "The Chancellor of the Exchequer has brought a report to your attention. The royal treasury has a surplus this year. The Prime Minister suggests several ways to use the funds, but your advisors are divided."
		end,
		emoji = "💰",
		category = "royalty",
		minAge = 21,
		isRoyalOnly = true,
		requiresGamepass = "ROYALTY",
		eligibility = function(state)
			return state.RoyalState and state.RoyalState.isMonarch
		end,
		cooldown = 3,
		weight = 7,
		choices = {
			{
				text = "🏥 Fund a new hospital wing",
				effects = { Happiness = 10 },
				feedText = "You funded a new hospital wing. The people praise your generosity!",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 500000
					if state.RoyalState then state.RoyalState.popularity = math.min(100, (state.RoyalState.popularity or 50) + 8) end
				end,
			},
			{
				text = "🎨 Commission a grand palace renovation",
				effects = { Happiness = 15 },
				feedText = "The palace renovation is underway! Marble floors and golden chandeliers — fit for a monarch.",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 2000000
				end,
			},
			{
				text = "💵 Lower taxes for the people",
				effects = { Happiness = 5 },
				feedText = "You lowered taxes! Your popularity soared across the kingdom.",
				onResolve = function(state)
					if state.RoyalState then state.RoyalState.popularity = math.min(100, (state.RoyalState.popularity or 50) + 15) end
				end,
			},
			{
				text = "🏦 Save it for the kingdom's future",
				effects = { Smarts = 3 },
				feedText = "A wise and measured decision. The treasury grows stronger.",
			},
		},
	},
	{
		id = "royal_foreign_dignitary",
		title = "🌍 Foreign Dignitary Visit",
		text = function(state)
			local countries = {"France", "Japan", "the United States", "Germany", "India", "Brazil", "South Korea", "Australia"}
			local country = countries[math.random(#countries)]
			return "The head of state from " .. country .. " is visiting your palace for a diplomatic meeting. Cameras are rolling and the world is watching how you handle this crucial meeting."
		end,
		emoji = "🤝",
		category = "royalty",
		minAge = 18,
		isRoyalOnly = true,
		requiresGamepass = "ROYALTY",
		cooldown = 2,
		weight = 8,
		choices = {
			{
				text = "🎭 Host a grand state banquet",
				effects = { Happiness = 10, Smarts = 2 },
				feedText = "The state banquet was magnificent! International press praised your hospitality.",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 100000
					if state.RoyalState then state.RoyalState.popularity = math.min(100, (state.RoyalState.popularity or 50) + 5) end
				end,
			},
			{
				text = "📝 Focus on trade negotiations",
				effects = { Smarts = 5, Happiness = 3 },
				feedText = "You secured a beneficial trade deal! The economy will benefit for years.",
			},
			{
				text = "🪖 Discuss military alliance",
				effects = { Smarts = 3 },
				feedText = "A new defense pact was signed. Your kingdom is better protected.",
			},
		},
	},
	{
		id = "royal_charity_foundation",
		title = "💝 Start a Royal Foundation",
		text = "Your advisors suggest you could create a lasting legacy by establishing a royal charitable foundation. It would bear your name and support causes close to your heart. The question is: what should it focus on?",
		emoji = "🏛️",
		category = "royalty",
		minAge = 21,
		isRoyalOnly = true,
		requiresGamepass = "ROYALTY",
		oneTime = true,
		weight = 6,
		choices = {
			{
				text = "🏥 Healthcare for underprivileged children",
				effects = { Happiness = 15 },
				feedText = "The Royal Foundation for Children's Health was established! Millions will benefit.",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 1000000
					state.Flags = state.Flags or {}
					state.Flags.royal_foundation = true
					if state.RoyalState then state.RoyalState.popularity = math.min(100, (state.RoyalState.popularity or 50) + 10) end
				end,
			},
			{
				text = "🌿 Environmental conservation",
				effects = { Happiness = 12, Smarts = 2 },
				feedText = "Your environmental foundation launched to worldwide acclaim!",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 800000
					state.Flags = state.Flags or {}
					state.Flags.royal_foundation = true
					state.Flags.environmentalist = true
				end,
			},
			{
				text = "🎓 Education scholarships",
				effects = { Happiness = 10, Smarts = 3 },
				feedText = "Thousands of students will attend university thanks to your foundation!",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 600000
					state.Flags = state.Flags or {}
					state.Flags.royal_foundation = true
				end,
			},
			{
				text = "🙅 Not right now",
				effects = { Happiness = -2 },
				feedText = "You decided to wait. Perhaps another time.",
			},
		},
	},
	{
		id = "royal_coronation_anniversary",
		title = "👑 Coronation Anniversary",
		text = function(state)
			local years = state.RoyalState and state.RoyalState.reignYears or 1
			return "It's the " .. years .. "-year anniversary of your coronation! The nation is celebrating. How do you want to mark this historic milestone?"
		end,
		emoji = "🎉",
		category = "royalty",
		minAge = 25,
		isRoyalOnly = true,
		requiresGamepass = "ROYALTY",
		eligibility = function(state)
			return state.RoyalState and state.RoyalState.isMonarch
		end,
		cooldown = 5,
		weight = 7,
		choices = {
			{
				text = "🎆 Grand national celebration with fireworks",
				effects = { Happiness = 20 },
				feedText = "The entire nation celebrated your coronation anniversary! Fireworks lit up every city!",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 5000000
					if state.RoyalState then state.RoyalState.popularity = math.min(100, (state.RoyalState.popularity or 50) + 10) end
				end,
			},
			{
				text = "📺 Televised address reflecting on your reign",
				effects = { Happiness = 10, Smarts = 3 },
				feedText = "Your heartfelt address moved the nation to tears. Commentators called it 'historic.'",
				onResolve = function(state)
					if state.RoyalState then state.RoyalState.popularity = math.min(100, (state.RoyalState.popularity or 50) + 7) end
				end,
			},
			{
				text = "🎁 Pardon prisoners and give to charity",
				effects = { Happiness = 12 },
				feedText = "Your acts of mercy and generosity on your anniversary won hearts across the world.",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 500000
					if state.RoyalState then state.RoyalState.popularity = math.min(100, (state.RoyalState.popularity or 50) + 12) end
				end,
			},
		},
	},
	{
		id = "royal_heir_education",
		title = "📚 Heir's Education",
		text = "Your heir is approaching school age. The decision of where to educate a future monarch is one of the most important you'll make. Every option has its advocates and critics.",
		emoji = "🎓",
		category = "royalty",
		minAge = 25,
		isRoyalOnly = true,
		requiresGamepass = "ROYALTY",
		eligibility = function(state)
			return state.Flags and state.Flags.has_heir
		end,
		oneTime = true,
		weight = 8,
		choices = {
			{
				text = "🏰 Private royal tutors at the palace",
				effects = { Happiness = 5 },
				feedText = "The heir will be educated by the finest tutors in the kingdom, just as monarchs have been for centuries.",
			},
			{
				text = "🏫 Elite boarding school (Eton / Le Rosey)",
				effects = { Happiness = 3, Smarts = 3 },
				feedText = "Your heir was accepted to one of the world's most prestigious boarding schools!",
				onResolve = function(state)
					state.Money = (state.Money or 0) - 200000
				end,
			},
			{
				text = "🏫 Normal public school (like the commoners)",
				effects = { Happiness = 8 },
				feedText = "A bold, modern choice! The press calls you 'the People's Monarch.' Some traditionalists are horrified.",
				onResolve = function(state)
					if state.RoyalState then state.RoyalState.popularity = math.min(100, (state.RoyalState.popularity or 50) + 8) end
				end,
			},
		},
	},
}

for _, event in ipairs(ExpandedRoyalEvents) do
	table.insert(RoyaltyEvents.LifeEvents, event)
end

-- ════════════════════════════════════════════════════════════════════════════
-- EXPANDED ROYAL EVENTS
-- ════════════════════════════════════════════════════════════════════════════
local ExpandedRoyalEvents = {
	{
		id = "royal_treasury_crisis",
		title = "👑 Royal Treasury Crisis",
		emoji = "💰",
		text = function(state)
			local country = (state.RoyalState and state.RoyalState.country) or "the Kingdom"
			return "The Royal Treasurer has urgent news: " .. country .. "'s finances are in trouble. The crown estates are losing money, and public pressure is mounting to cut the royal budget. Parliament is demanding answers."
		end,
		question = "How do you respond to the treasury crisis?",
		category = "royalty",
		minAge = 21,
		isRoyalOnly = true,
		cooldown = 5,
		weight = 7,
		choices = {
			{ index = 1, text = "💸 Open the palaces to tourism to raise revenue", effects = { Happiness = 5, Money = 250000 }, feedText = "You opened the royal palaces to tourism. Revenue poured in and the public loved the transparency!", setFlags = { royal_entrepreneur = true } },
			{ index = 2, text = "✂️ Voluntarily cut the royal budget by 30%", effects = { Happiness = -5 }, feedText = "You voluntarily cut the royal budget. The austerity was painful but earned enormous public respect.", setFlags = { fiscally_responsible_royal = true } },
			{ index = 3, text = "🗣️ Address the nation about the royal family's value", effects = { Happiness = 3 }, feedText = "Your speech about duty, service, and the crown's charitable work swayed public opinion back in your favor." },
		},
	},
	{
		id = "royal_diplomatic_crisis",
		title = "🌍 International Diplomatic Crisis",
		emoji = "🌍",
		text = function(_state)
			local countries = {"France", "Spain", "Germany", "Japan", "China", "Russia", "the United States", "India", "Brazil", "Australia"}
			local country = countries[math.random(#countries)]
			return "A diplomatic incident with " .. country .. " threatens to escalate into a serious international crisis. The ambassador has been recalled. As a royal figure, you have unique soft power to help resolve this."
		end,
		question = "What's your approach to the crisis?",
		category = "royalty",
		minAge = 25,
		isRoyalOnly = true,
		cooldown = 4,
		weight = 6,
		choices = {
			{ index = 1, text = "🤝 Arrange a private meeting with their head of state", effects = { Happiness = 8, Smarts = 3 }, feedText = "Your personal diplomacy worked! The private meeting defused tensions and a new agreement was reached.", setFlags = { royal_peacemaker = true } },
			{ index = 2, text = "📺 Make a public statement calling for peace", effects = { Happiness = 5 }, feedText = "Your televised appeal for peace resonated worldwide. The crisis de-escalated as both nations stepped back from the brink." },
			{ index = 3, text = "🏰 Stay out of it — politics is not the crown's business", effects = { Happiness = -3 }, feedText = "You stayed neutral, but some criticized the crown for silence during a time of crisis." },
		},
	},
	{
		id = "royal_coronation_day",
		title = "👑 Your Coronation Day",
		emoji = "👑",
		text = "The day has finally arrived. The ancient cathedral is filled with heads of state, dignitaries, and millions are watching on television. The Archbishop holds the crown aloft. This is the moment your entire life has led to.",
		question = "How do you feel as the crown is placed upon your head?",
		category = "royalty",
		minAge = 18,
		isRoyalOnly = true,
		oneTime = true,
		weight = 10,
		requiresFlags = { coronation_complete = true },
		blockedByFlags = { coronation_event_seen = true },
		choices = {
			{ index = 1, text = "👑 Embrace the weight of the crown with pride", effects = { Happiness = 25 }, feedText = "The crown settled on your head and the cathedral erupted in cheers. 'God save the King!' echoed through the halls. You are now the sovereign.", setFlags = { coronation_event_seen = true, proud_monarch = true } },
			{ index = 2, text = "🙏 Bow in humility and pray for wisdom to rule well", effects = { Happiness = 20, Smarts = 5 }, feedText = "You knelt in silent prayer before rising as monarch. The humility of the moment touched the entire nation. Commentators called it 'the most moving coronation in centuries.'", setFlags = { coronation_event_seen = true, humble_monarch = true } },
		},
	},
	{
		id = "royal_palace_intrigue_deep",
		title = "🏰 Palace Conspiracy",
		emoji = "🗡️",
		text = function(state)
			local title = (state.RoyalState and state.RoyalState.title) or "Your Highness"
			return "A trusted advisor pulls you aside in the palace corridor. '" .. title .. ", I've discovered a plot among the courtiers. Several senior members of the household are conspiring to undermine your authority and leak damaging stories to the press.'"
		end,
		question = "How do you handle the palace conspiracy?",
		category = "royalty",
		minAge = 21,
		isRoyalOnly = true,
		cooldown = 6,
		weight = 7,
		choices = {
			{ index = 1, text = "🔍 Launch a discreet investigation", effects = { Smarts = 5, Happiness = -3 }, feedText = "Your investigation uncovered the conspirators. They were quietly dismissed. The palace runs smoother now, and your authority is unquestioned.", setFlags = { palace_investigator = true } },
			{ index = 2, text = "👥 Call a meeting and confront them directly", effects = { Happiness = 5 }, feedText = "You confronted the conspirators in the throne room. Some denied it, but your evidence was irrefutable. The message was clear: loyalty to the crown is non-negotiable." },
			{ index = 3, text = "🕊️ Forgive them and offer a fresh start", effects = { Happiness = 8 }, feedText = "You chose mercy over punishment. The conspirators were moved but given a chance to prove their loyalty. Some became your most devoted supporters." },
			{ index = 4, text = "📰 Leak the story yourself to control the narrative", effects = { Happiness = -5 }, feedText = "You preemptively leaked the story, framing yourself as the victim. The press sympathized, but the palace became a more paranoid place." },
		},
	},
	{
		id = "royal_charity_foundation",
		title = "💝 Royal Foundation Launch",
		emoji = "💝",
		text = "Your advisors propose launching a major royal charity foundation. With your platform, you could make a real difference in the world. Several causes compete for your patronage.",
		question = "What cause will your foundation champion?",
		category = "royalty",
		minAge = 21,
		isRoyalOnly = true,
		oneTime = true,
		weight = 8,
		choices = {
			{ index = 1, text = "🧠 Mental health awareness and support", effects = { Happiness = 15 }, feedText = "Your mental health foundation launched to overwhelming support. By speaking openly about mental health, you shattered stigma and helped millions seek help.", setFlags = { royal_foundation = true, mental_health_champion = true } },
			{ index = 2, text = "🌍 Environmental conservation and climate action", effects = { Happiness = 12 }, feedText = "Your environmental foundation planted millions of trees and protected endangered habitats. You were hailed as 'the Green Monarch' by the press.", setFlags = { royal_foundation = true, environmental_champion = true } },
			{ index = 3, text = "👶 Children's welfare and education", effects = { Happiness = 15 }, feedText = "Your children's foundation built schools and funded scholarships in underprivileged communities. The gratitude of the families you helped made it all worthwhile.", setFlags = { royal_foundation = true, childrens_champion = true } },
			{ index = 4, text = "🎖️ Veterans' support and rehabilitation", effects = { Happiness = 10, Health = 3 }, feedText = "Your veterans' foundation provided housing, therapy, and job training for service members. The military community embraced you as one of their own.", setFlags = { royal_foundation = true, veterans_champion = true } },
		},
	},
	{
		id = "royal_engagement_announcement",
		title = "💍 Royal Engagement Announcement",
		emoji = "💍",
		text = "The palace has drafted the official announcement of your engagement. The entire world is about to learn that you're getting married. The press office is ready to send it out.",
		question = "How do you announce your engagement?",
		category = "royalty",
		minAge = 18,
		isRoyalOnly = true,
		oneTime = true,
		weight = 9,
		requiresFlags = { engaged = true },
		blockedByFlags = { engagement_announced = true },
		choices = {
			{ index = 1, text = "📺 Grand televised announcement from the palace", effects = { Happiness = 20 }, feedText = "You appeared on the palace balcony together, showing the ring to the world. The crowd below roared with joy. Trending worldwide within seconds!", setFlags = { engagement_announced = true } },
			{ index = 2, text = "📸 Intimate photoshoot and quiet press release", effects = { Happiness = 15 }, feedText = "A beautiful engagement photo was released along with a heartfelt statement. The understated elegance charmed the public and the photos went viral.", setFlags = { engagement_announced = true } },
		},
	},
}

for _, event in ipairs(ExpandedRoyalEvents) do
	table.insert(RoyaltyEvents.LifeEvents, event)
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #43: Export events in standard format for LifeEvents loader
-- The init.lua module loader expects .events, .Events, or .LifeEvents array
-- ════════════════════════════════════════════════════════════════════════════
RoyaltyEvents.events = RoyaltyEvents.LifeEvents

return RoyaltyEvents
