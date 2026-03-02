--[[
	MafiaSystem.lua
	
	Organized crime/Mafia system for BitLife-style game.
	Allows players to join crime families and rise through the ranks.
	
	REQUIRES: Mafia gamepass (ID: 1626238769)
	
	CRITICAL FIX #101: This is the CANONICAL mafia module
	CRITICAL FIX #241: Removed duplicate MobSystem.lua (was identical copy)
	
	NOTE: The old MobSystem.lua was an exact duplicate of this file.
	All mafia/mob functionality should use this MafiaSystem module.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MafiaSystem = {}
MafiaSystem.__index = MafiaSystem

-- ════════════════════════════════════════════════════════════════════════════
-- CRIME FAMILY DEFINITIONS
-- ════════════════════════════════════════════════════════════════════════════

MafiaSystem.Families = {
	italian = {
		id = "italian",
		name = "Italian Mafia",
		fullName = "La Cosa Nostra",
		emoji = "🇮🇹",
		description = "The traditional organized crime family. Honor, loyalty, and family above all.",
		color = Color3.fromRGB(239, 68, 68),
		colorDark = Color3.fromRGB(185, 28, 28),
		ranks = {
			{ id = "associate", name = "Associate", level = 1, respect = 0, emoji = "👤" },
			{ id = "soldier", name = "Soldier", level = 2, respect = 100, emoji = "🔫" },
			{ id = "capo", name = "Caporegime", level = 3, respect = 500, emoji = "💰" },
			{ id = "underboss", name = "Underboss", level = 4, respect = 2000, emoji = "🎩" },
			{ id = "boss", name = "Boss", level = 5, respect = 10000, emoji = "👑" },
		},
		operations = {
			{ id = "protection", name = "Protection Racket", emoji = "🛡️", risk = 20, reward = { min = 500, max = 2000 }, respect = 5, description = "Collect envelopes from local businesses.", rankRequired = 1, category = "income" },
			{ id = "numbers", name = "Numbers Game", emoji = "🎲", risk = 25, reward = { min = 1200, max = 4000 }, respect = 8, description = "Rig a neighborhood lottery.", rankRequired = 1, category = "income" },
			{ id = "gambling", name = "Run Gambling Ring", emoji = "🎰", risk = 30, reward = { min = 1000, max = 5000 }, respect = 10, description = "Operate an underground casino night.", rankRequired = 2, category = "income" },
			{ id = "loan_shark", name = "Shylock Loans", emoji = "💵", risk = 35, reward = { min = 3000, max = 12000 }, respect = 18, description = "Collect interest from desperate borrowers.", rankRequired = 2, category = "finance" },
			{ id = "smuggling", name = "Smuggle Goods", emoji = "📦", risk = 40, reward = { min = 2000, max = 10000 }, respect = 20, description = "Sneak contraband through the docks.", rankRequired = 3, category = "logistics" },
			{ id = "heist", name = "Plan a Heist", emoji = "🏦", risk = 60, reward = { min = 10000, max = 100000 }, respect = 50, description = "Coordinate a high-stakes robbery.", rankRequired = 4, category = "score" },
			-- CRITICAL FIX: Added hitjob to match client fallback operations
			{ id = "hitjob", name = "Hit Job", emoji = "🎯", risk = 80, reward = { min = 15000, max = 50000 }, respect = 80, description = "Take out a rival target.", rankRequired = 4, category = "enforcement" },
			{ id = "silencer", name = "Silence a Witness", emoji = "🎯", risk = 80, reward = { min = 5000, max = 25000 }, respect = 100, description = "Make sure someone can't testify.", rankRequired = 5, category = "enforcement" },
		},
		initiation = "You must prove your loyalty by completing a task for the family.",
	},
	
	russian = {
		id = "russian",
		name = "Russian Bratva",
		fullName = "Bratva (The Brotherhood)",
		emoji = "🇷🇺",
		description = "The ruthless eastern European syndicate. Strength and fear are your weapons.",
		color = Color3.fromRGB(59, 130, 246),
		colorDark = Color3.fromRGB(29, 78, 216),
		ranks = {
			{ id = "shestyorka", name = "Shestyorka", level = 1, respect = 0, emoji = "👤" },
			{ id = "bratok", name = "Bratok", level = 2, respect = 100, emoji = "🔫" },
			{ id = "brigadier", name = "Brigadier", level = 3, respect = 500, emoji = "💰" },
			{ id = "avtoritet", name = "Avtoritet", level = 4, respect = 2000, emoji = "🎩" },
			{ id = "pakhan", name = "Pakhan", level = 5, respect = 10000, emoji = "👑" },
		},
		operations = {
			{ id = "intimidation", name = "Street Intimidation", emoji = "🤐", risk = 25, reward = { min = 800, max = 3000 }, respect = 8, description = "Shake down kiosks for protection cash.", rankRequired = 1, category = "income" },
			{ id = "black_market", name = "Black Market Deal", emoji = "🛰️", risk = 35, reward = { min = 2000, max = 9000 }, respect = 15, description = "Move counterfeit goods through the ports.", rankRequired = 1, category = "logistics" },
			{ id = "cyber", name = "Data Theft", emoji = "💻", risk = 30, reward = { min = 2000, max = 20000 }, respect = 15, description = "Steal valuable business data.", rankRequired = 2, category = "tech" },
			{ id = "weapons", name = "Arms Dealing", emoji = "🔫", risk = 45, reward = { min = 3000, max = 15000 }, respect = 25, description = "Broker a weapons shipment.", rankRequired = 3, category = "logistics" },
			-- CRITICAL FIX: Added heist operation so client fallback works!
			{ id = "heist", name = "Bank Heist", emoji = "🏦", risk = 60, reward = { min = 10000, max = 100000 }, respect = 50, description = "Coordinate a high-stakes bank robbery.", rankRequired = 4, category = "score" },
			-- CRITICAL FIX: Added hitjob to match client fallback operations
			{ id = "hitjob", name = "Hit Job", emoji = "🎯", risk = 80, reward = { min = 15000, max = 50000 }, respect = 80, description = "Take out a rival target.", rankRequired = 4, category = "enforcement" },
			{ id = "ransom", name = "High-Value Ransom", emoji = "💼", risk = 70, reward = { min = 15000, max = 75000 }, respect = 60, description = "Grab a VIP and negotiate ransom.", rankRequired = 4, category = "score" },
			{ id = "enforcer_hit", name = "Enforcer Job", emoji = "🕶️", risk = 85, reward = { min = 10000, max = 50000 }, respect = 120, description = "Handle a problem for the boss.", rankRequired = 5, category = "enforcement" },
		},
		initiation = "To join the Bratva, you must show no fear. Complete an act of violence.",
	},
	
	yakuza = {
		id = "yakuza",
		name = "Japanese Yakuza",
		fullName = "The Yamaguchi-gumi",
		emoji = "🇯🇵",
		description = "Honor and tradition guide the way. The path of the samurai lives on.",
		color = Color3.fromRGB(139, 92, 246),
		colorDark = Color3.fromRGB(109, 40, 217),
		ranks = {
			{ id = "shatei", name = "Shatei", level = 1, respect = 0, emoji = "👤" },
			{ id = "wakashu", name = "Wakashu", level = 2, respect = 100, emoji = "🔫" },
			{ id = "shateigashira", name = "Shateigashira", level = 3, respect = 500, emoji = "💰" },
			{ id = "wakagashira", name = "Wakagashira", level = 4, respect = 2000, emoji = "🎩" },
			{ id = "oyabun", name = "Oyabun", level = 5, respect = 10000, emoji = "👑" },
		},
		operations = {
			{ id = "pachinko", name = "Pachinko Parlors", emoji = "🎰", risk = 15, reward = { min = 1000, max = 5000 }, respect = 8, description = "Siphon coins from arcades.", rankRequired = 1, category = "income" },
			{ id = "night_market", name = "Night Market Fees", emoji = "🀄", risk = 20, reward = { min = 1500, max = 6000 }, respect = 10, description = "Tax the street vendors.", rankRequired = 1, category = "income" },
			{ id = "corporate_leverage", name = "Corporate Leverage", emoji = "📂", risk = 35, reward = { min = 5000, max = 25000 }, respect = 20, description = "Use sensitive information for business deals.", rankRequired = 2, category = "finance" },
			{ id = "construction", name = "Construction Bid Rigging", emoji = "🏗️", risk = 25, reward = { min = 3000, max = 15000 }, respect = 15, description = "Control major contracts.", rankRequired = 3, category = "logistics" },
			-- CRITICAL FIX: Added heist operation so client fallback works!
			{ id = "heist", name = "Casino Heist", emoji = "🏦", risk = 60, reward = { min = 10000, max = 100000 }, respect = 50, description = "Hit a casino vault for major score.", rankRequired = 4, category = "score" },
			-- CRITICAL FIX: Added hitjob to match client fallback operations
			{ id = "hitjob", name = "Hit Job", emoji = "🎯", risk = 80, reward = { min = 15000, max = 50000 }, respect = 80, description = "Take out a rival target.", rankRequired = 4, category = "enforcement" },
			{ id = "art_smuggling", name = "Art Smuggling", emoji = "🖼️", risk = 45, reward = { min = 7000, max = 30000 }, respect = 35, description = "Move stolen art overseas.", rankRequired = 4, category = "logistics" },
			{ id = "international_smuggling", name = "International Smuggling", emoji = "🚢", risk = 75, reward = { min = 20000, max = 100000 }, respect = 80, description = "Massive contraband operation overseas.", rankRequired = 5, category = "score" },
			{ id = "yubitsume", name = "Enforce Loyalty", emoji = "🩸", risk = 50, reward = { min = 0, max = 0 }, respect = 150, description = "Make an example with yubitsume.", rankRequired = 5, category = "discipline" },
		},
		initiation = "You must get the traditional irezumi tattoo and swear the oath of loyalty.",
	},
	
	cartel = {
		id = "cartel",
		name = "Mexican Cartel",
		fullName = "El Cartel de Sinaloa",
		emoji = "🇲🇽",
		description = "Control the smuggling empire. Money flows like water, but so does blood.",
		color = Color3.fromRGB(34, 197, 94),
		colorDark = Color3.fromRGB(22, 163, 74),
		ranks = {
			{ id = "halcon", name = "Halcon", level = 1, respect = 0, emoji = "👤" },
			{ id = "sicario", name = "Sicario", level = 2, respect = 100, emoji = "🔫" },
			{ id = "lugarteniente", name = "Lugarteniente", level = 3, respect = 500, emoji = "💰" },
			{ id = "capo", name = "Capo", level = 4, respect = 2000, emoji = "🎩" },
			{ id = "jefe", name = "El Jefe", level = 5, respect = 10000, emoji = "👑" },
		},
		operations = {
			{ id = "lookout", name = "Lookout Duty", emoji = "👀", risk = 10, reward = { min = 200, max = 800 }, respect = 3, description = "Watch the border crossings.", rankRequired = 1, category = "support" },
			{ id = "mule_run", name = "Courier Run", emoji = "🧳", risk = 25, reward = { min = 2000, max = 7000 }, respect = 10, description = "Move product across town.", rankRequired = 1, category = "logistics" },
			{ id = "transport", name = "Cargo Transport", emoji = "🚛", risk = 40, reward = { min = 5000, max = 20000 }, respect = 20, description = "Escort a major shipment.", rankRequired = 2, category = "logistics" },
			{ id = "production", name = "Run Operations", emoji = "⚗️", risk = 50, reward = { min = 10000, max = 50000 }, respect = 35, description = "Oversee the production facility.", rankRequired = 3, category = "finance" },
			-- CRITICAL FIX: Added heist operation so client fallback works!
			{ id = "heist", name = "Border Heist", emoji = "🏦", risk = 60, reward = { min = 10000, max = 100000 }, respect = 50, description = "Hit a border facility for major score.", rankRequired = 4, category = "score" },
			-- CRITICAL FIX: Added hitjob to match client fallback operations
			{ id = "hitjob", name = "Hit Job", emoji = "🎯", risk = 80, reward = { min = 15000, max = 50000 }, respect = 80, description = "Take out a rival target.", rankRequired = 4, category = "enforcement" },
			{ id = "distribution", name = "Distribution Network", emoji = "📦", risk = 35, reward = { min = 8000, max = 30000 }, respect = 25, description = "Expand the regional network.", rankRequired = 4, category = "logistics" },
			{ id = "facility_expansion", name = "Facility Expansion", emoji = "🏭", risk = 55, reward = { min = 12000, max = 60000 }, respect = 40, description = "Build a new hidden facility.", rankRequired = 4, category = "finance" },
			{ id = "territorial", name = "Territory Takeover", emoji = "🌎", risk = 90, reward = { min = 25000, max = 150000 }, respect = 100, description = "Seize a rival's territory.", rankRequired = 5, category = "enforcement" },
		},
		initiation = "Prove yourself by making a successful run across the border.",
	},
	
	triad = {
		id = "triad",
		name = "Chinese Triad",
		fullName = "The 14K Triad",
		emoji = "🇨🇳",
		description = "The Heaven and Earth Society. Ancient traditions meet modern crime.",
		color = Color3.fromRGB(249, 115, 22),
		colorDark = Color3.fromRGB(194, 65, 12),
		ranks = {
			{ id = "lantern", name = "Blue Lantern", level = 1, respect = 0, emoji = "👤" },
			{ id = "fortyNiner", name = "49er", level = 2, respect = 100, emoji = "🔫" },
			{ id = "redPole", name = "Red Pole", level = 3, respect = 500, emoji = "💰" },
			{ id = "deputy", name = "Deputy", level = 4, respect = 2000, emoji = "🎩" },
			{ id = "dragonHead", name = "Dragon Head", level = 5, respect = 10000, emoji = "👑" },
		},
		operations = {
			{ id = "counterfeiting", name = "Counterfeit Bills", emoji = "💷", risk = 25, reward = { min = 1500, max = 6000 }, respect = 10, description = "Print stacks of fake cash.", rankRequired = 1, category = "income" },
			{ id = "piracy", name = "Bootleg Sales", emoji = "💾", risk = 20, reward = { min = 2000, max = 10000 }, respect = 8, description = "Sell knockoff goods and copies.", rankRequired = 1, category = "tech" },
			{ id = "loan_sharking", name = "Loan Sharking", emoji = "📉", risk = 30, reward = { min = 3000, max = 12000 }, respect = 15, description = "Collect brutal interest payments.", rankRequired = 2, category = "finance" },
			{ id = "nightclub_take", name = "Nightclub Takeover", emoji = "🎤", risk = 35, reward = { min = 5000, max = 22000 }, respect = 22, description = "Seize control of a nightclub.", rankRequired = 3, category = "violence" },
			-- CRITICAL FIX: Added heist operation so client fallback works!
			{ id = "heist", name = "Vault Heist", emoji = "🏦", risk = 60, reward = { min = 10000, max = 100000 }, respect = 50, description = "Hit a bank vault for major score.", rankRequired = 4, category = "score" },
			-- CRITICAL FIX: Added hitjob to match client fallback operations
			{ id = "hitjob", name = "Hit Job", emoji = "🎯", risk = 80, reward = { min = 15000, max = 50000 }, respect = 80, description = "Take out a rival target.", rankRequired = 4, category = "enforcement" },
			{ id = "smuggling", name = "Smuggling Ring", emoji = "🚢", risk = 55, reward = { min = 15000, max = 60000 }, respect = 40, description = "Move contraband along the coast.", rankRequired = 4, category = "logistics" },
			{ id = "ritual", name = "Blood Oath Ceremony", emoji = "🩸", risk = 40, reward = { min = 0, max = 0 }, respect = 200, description = "Enforce loyalty through ritual.", rankRequired = 5, category = "discipline" },
		},
		initiation = "You must undergo the traditional 36 oaths ceremony and blood oath.",
	},
}

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #319: OPERATION SCENARIOS - Choice-based events for immersive gameplay
-- Each operation can have multiple scenario steps with branching choices
-- ════════════════════════════════════════════════════════════════════════════

MafiaSystem.OperationScenarios = {
	-- STREET INTIMIDATION (Bratva)
	intimidation = {
		{
			id = "intimidation_approach",
			title = "🤐 STREET INTIMIDATION",
			text = "The Bratva needs you to collect 'protection money' from local businesses. You approach a small electronics kiosk run by an older man.",
			choices = {
				{
					text = "Walk up calmly and explain the 'arrangement'",
					successMod = 1.1,
					riskMod = 0.8,
					next = "intimidation_negotiate",
				},
				{
					text = "Bring a baseball bat and look menacing",
					successMod = 1.0,
					riskMod = 1.2,
					rewardMod = 1.2,
					next = "intimidation_force",
				},
				{
					text = "Wait until closing time to approach",
					successMod = 1.2,
					riskMod = 0.6,
					next = "intimidation_private",
				},
			},
		},
		{
			id = "intimidation_negotiate",
			title = "💬 THE NEGOTIATION",
			text = "The shop owner looks nervous. He says he can't afford protection money - business has been slow.",
			choices = {
				{
					text = "Lower the amount, keep him as a regular payer",
					successMod = 1.1,
					riskMod = 0.7,
					rewardMod = 0.6,
					final = true,
				},
				{
					text = "Insist on the full amount or there'll be problems",
					successMod = 0.9,
					riskMod = 1.1,
					final = true,
				},
				{
					text = "Offer 'protection' services - you'll watch out for his shop",
					successMod = 1.3,
					riskMod = 0.5,
					rewardMod = 0.8,
					final = true,
				},
			},
		},
		{
			id = "intimidation_force",
			title = "👊 SHOW OF FORCE",
			text = "You smash a display case to make your point. The owner's hands are shaking as he reaches for his cash register.",
			choices = {
				{
					text = "Take what he gives and leave quickly",
					successMod = 1.0,
					riskMod = 1.0,
					rewardMod = 0.9,
					final = true,
				},
				{
					text = "Demand everything in the register",
					successMod = 0.7,
					riskMod = 1.5,
					rewardMod = 1.4,
					final = true,
				},
				{
					text = "Stop - apologize and set up a reasonable payment plan",
					successMod = 1.2,
					riskMod = 0.6,
					rewardMod = 0.5,
					respectBonus = 5, -- Shows restraint
					final = true,
				},
			},
		},
		{
			id = "intimidation_private",
			title = "🌙 AFTER HOURS",
			text = "The shop is closed. The owner is alone, counting the day's earnings. He looks up, startled.",
			choices = {
				{
					text = "Introduce yourself professionally as 'local security'",
					successMod = 1.2,
					riskMod = 0.5,
					final = true,
				},
				{
					text = "Block the door and make your demands clear",
					successMod = 1.0,
					riskMod = 1.0,
					rewardMod = 1.1,
					final = true,
				},
			},
		},
	},
	
	-- BLACK MARKET DEAL
	black_market = {
		{
			id = "black_market_contact",
			title = "🛰️ BLACK MARKET DEAL",
			text = "A contact has a shipment of counterfeit electronics that need to move through the port. You need to handle the logistics.",
			choices = {
				{
					text = "Bribe the dock workers to look the other way",
					successMod = 1.2,
					riskMod = 0.7,
					costMod = 0.15, -- 15% of potential reward as bribe
					next = "black_market_delivery",
				},
				{
					text = "Use a front company's shipping containers",
					successMod = 1.1,
					riskMod = 0.8,
					next = "black_market_delivery",
				},
				{
					text = "Move the goods at night through the back entrance",
					successMod = 0.9,
					riskMod = 1.2,
					next = "black_market_risky",
				},
			},
		},
		{
			id = "black_market_delivery",
			title = "📦 THE DELIVERY",
			text = "The goods are ready to move. Your buyer is waiting at a warehouse across town. How do you transport them?",
			choices = {
				{
					text = "Rent a legitimate delivery truck with fake paperwork",
					successMod = 1.1,
					riskMod = 0.8,
					final = true,
				},
				{
					text = "Split into smaller packages across multiple cars",
					successMod = 1.2,
					riskMod = 0.6,
					rewardMod = 0.9, -- Extra logistics cost
					final = true,
				},
				{
					text = "One fast run with armed escort",
					successMod = 0.9,
					riskMod = 1.3,
					rewardMod = 1.0,
					final = true,
				},
			},
		},
		{
			id = "black_market_risky",
			title = "⚠️ COMPLICATIONS",
			text = "Security spotted movement near the port! They're doing a sweep.",
			choices = {
				{
					text = "Hide the goods and abort for tonight",
					successMod = 0.7,
					riskMod = 0.4,
					rewardMod = 0.0, -- No reward this time
					final = true,
				},
				{
					text = "Create a distraction and rush the goods through",
					successMod = 0.6,
					riskMod = 1.5,
					rewardMod = 1.0,
					final = true,
				},
				{
					text = "Bribe the security guard on the spot",
					successMod = 0.8,
					riskMod = 0.9,
					costMod = 0.25,
					final = true,
				},
			},
		},
	},
	
	-- CYBER CRIME
	cyber = {
		{
			id = "cyber_target",
			title = "💻 CYBER OPERATION",
			text = "The tech team has identified a vulnerable target - a regional hospital network. Ransomware could be devastating.",
			choices = {
				{
					text = "Target the hospital - maximum pressure for ransom",
					successMod = 1.0,
					riskMod = 1.5, -- High heat
					rewardMod = 1.5,
					next = "cyber_execution",
				},
				{
					text = "Switch to a less sensitive target - a logistics company",
					successMod = 1.2,
					riskMod = 0.7,
					rewardMod = 0.8,
					next = "cyber_execution",
				},
				{
					text = "Cryptocurrency exchange hack instead - higher skill needed",
					successMod = 0.7,
					riskMod = 1.0,
					rewardMod = 2.0, -- High reward if successful
					next = "cyber_execution",
				},
			},
		},
		{
			id = "cyber_execution",
			title = "🖥️ DEPLOYING PAYLOAD",
			text = "The malware is ready. Your hacker is waiting for the go-ahead.",
			choices = {
				{
					text = "Execute now during business hours",
					successMod = 1.0,
					riskMod = 1.1,
					final = true,
				},
				{
					text = "Wait until Friday night - IT staff will be minimal",
					successMod = 1.3,
					riskMod = 0.8,
					final = true,
				},
				{
					text = "Deploy and immediately demand ransom",
					successMod = 0.9,
					riskMod = 1.2,
					rewardMod = 1.1,
					final = true,
				},
			},
		},
	},
	
	-- ARMS DEALING
	weapons = {
		{
			id = "weapons_source",
			title = "🔫 ARMS DEAL",
			text = "A shipment of military-grade weapons needs to move from the supplier to your buyer. The Bratva is counting on you.",
			choices = {
				{
					text = "Meet the supplier alone to inspect the merchandise",
					successMod = 1.0,
					riskMod = 1.1,
					next = "weapons_transfer",
				},
				{
					text = "Send trusted soldiers to verify and transport",
					successMod = 1.1,
					riskMod = 0.9,
					next = "weapons_transfer",
				},
				{
					text = "Arrange simultaneous exchange at neutral location",
					successMod = 1.2,
					riskMod = 0.7,
					costMod = 0.1, -- Extra logistics
					next = "weapons_transfer",
				},
			},
		},
		{
			id = "weapons_transfer",
			title = "📦 THE HANDOFF",
			text = "The weapons are ready. Your buyer's men are approaching the meeting point.",
			choices = {
				{
					text = "Show the merchandise, get the cash, professional handoff",
					successMod = 1.1,
					riskMod = 0.8,
					final = true,
				},
				{
					text = "Demand payment first before revealing location",
					successMod = 1.0,
					riskMod = 1.0,
					rewardMod = 1.1,
					final = true,
				},
				{
					text = "Keep some weapons as 'insurance' for future business",
					successMod = 0.9,
					riskMod = 1.2,
					rewardMod = 0.8,
					respectBonus = 10, -- Power move
					final = true,
				},
			},
		},
	},
	
	-- HIGH VALUE RANSOM
	ransom = {
		{
			id = "ransom_target",
			title = "💼 HIGH VALUE TARGET",
			text = "Intelligence has identified a wealthy businessman's son. The family is worth millions. This is your big score.",
			choices = {
				{
					text = "Grab him at the nightclub tonight",
					successMod = 1.0,
					riskMod = 1.2,
					next = "ransom_capture",
				},
				{
					text = "Pose as a taxi driver and pick him up",
					successMod = 1.2,
					riskMod = 0.8,
					next = "ransom_capture",
				},
				{
					text = "Infiltrate his security team first",
					successMod = 1.3,
					riskMod = 0.6,
					costMod = 0.15,
					next = "ransom_capture",
				},
			},
		},
		{
			id = "ransom_capture",
			title = "🚐 THE GRAB",
			text = "The target is in your van. He's scared but cooperating. Time to make the ransom demand.",
			choices = {
				{
					text = "Demand $500,000 in 48 hours",
					successMod = 1.1,
					riskMod = 0.9,
					next = "ransom_negotiate",
				},
				{
					text = "Demand $1 million - they can afford it",
					successMod = 0.8,
					riskMod = 1.2,
					rewardMod = 1.5,
					next = "ransom_negotiate",
				},
				{
					text = "Send a message with proof of life, negotiate from there",
					successMod = 1.2,
					riskMod = 0.7,
					next = "ransom_negotiate",
				},
			},
		},
		{
			id = "ransom_negotiate",
			title = "📞 THE NEGOTIATION",
			text = "The family wants to negotiate. They claim they can't pay the full amount immediately.",
			choices = {
				{
					text = "Accept their counter-offer - half now, half on release",
					successMod = 1.3,
					riskMod = 0.6,
					rewardMod = 0.7,
					final = true,
				},
				{
					text = "Hold firm - full amount or consequences",
					successMod = 0.8,
					riskMod = 1.4,
					final = true,
				},
				{
					text = "Demand crypto payment - harder to trace",
					successMod = 1.1,
					riskMod = 0.8,
					final = true,
				},
			},
		},
	},
	
	-- ENFORCER HIT
	enforcer_hit = {
		{
			id = "enforcer_briefing",
			title = "🕶️ ENFORCER JOB",
			text = "The boss has a problem that needs to disappear. A rival who's been causing trouble. This is a test of your loyalty.",
			choices = {
				{
					text = "Accept the job without question",
					successMod = 1.0,
					riskMod = 1.0,
					respectBonus = 20,
					next = "enforcer_method",
				},
				{
					text = "Ask for details about the target first",
					successMod = 1.1,
					riskMod = 0.9,
					next = "enforcer_method",
				},
				{
					text = "Request additional payment for the risk",
					successMod = 0.9,
					riskMod = 1.1,
					rewardMod = 1.3,
					next = "enforcer_method",
				},
			},
		},
		{
			id = "enforcer_method",
			title = "🎯 THE APPROACH",
			text = "You've tracked the target to his usual haunts. How do you want to handle this?",
			choices = {
				{
					text = "Quick and clean - professional hit",
					successMod = 1.0,
					riskMod = 1.0,
					final = true,
				},
				{
					text = "Make it look like an accident",
					successMod = 0.8,
					riskMod = 0.5,
					final = true,
				},
				{
					text = "Send a message to others - make it public",
					successMod = 1.0,
					riskMod = 1.8,
					respectBonus = 30,
					final = true,
				},
			},
		},
	},
	
	-- PROTECTION RACKET (Italian)
	protection = {
		{
			id = "protection_rounds",
			title = "🛡️ COLLECTION DAY",
			text = "It's time to make the rounds. Three businesses owe protection money this week. Where do you start?",
			choices = {
				{
					text = "Start with the restaurant - they always pay",
					successMod = 1.2,
					riskMod = 0.6,
					rewardMod = 0.8,
					final = true,
				},
				{
					text = "Go to the struggling deli - they're behind on payments",
					successMod = 0.9,
					riskMod = 0.9,
					rewardMod = 0.7,
					final = true,
				},
				{
					text = "Hit the new jewelry store - time to expand",
					successMod = 0.8,
					riskMod = 1.2,
					rewardMod = 1.3,
					final = true,
				},
			},
		},
	},
	
	-- GAMBLING RING (Italian)
	gambling = {
		{
			id = "gambling_setup",
			title = "🎰 CASINO NIGHT",
			text = "You're running tonight's underground poker game. High rollers are expected. How do you want to play it?",
			choices = {
				{
					text = "Run it straight - house edge is enough",
					successMod = 1.2,
					riskMod = 0.6,
					rewardMod = 0.8,
					final = true,
				},
				{
					text = "Rig a few games for big winners who complain",
					successMod = 1.0,
					riskMod = 1.0,
					rewardMod = 1.1,
					final = true,
				},
				{
					text = "Let a VIP win big - he'll bring more whales next time",
					successMod = 1.1,
					riskMod = 0.7,
					rewardMod = 0.5,
					respectBonus = 15, -- Long-term thinking
					final = true,
				},
			},
		},
	},
}

-- ════════════════════════════════════════════════════════════════════════════
-- MOB STATE (per player)
-- ════════════════════════════════════════════════════════════════════════════

MafiaSystem.DefaultMobState = {
	inMob = false,
	familyId = nil,
	rankIndex = 1,
	respect = 0,
	notoriety = 0, -- Police awareness
	kills = 0,
	earnings = 0,
	yearsInMob = 0,
	operationsCompleted = 0,
	operationsFailed = 0,
	betrayals = 0,
	loyalty = 100,
	territories = {},
	crew = {}, -- NPCs under your command
	heat = 0, -- Current wanted level
	lastEvent = nil,
}

-- ════════════════════════════════════════════════════════════════════════════
-- CONSTRUCTOR
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem.new()
	local self = setmetatable({}, MafiaSystem)
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- MOB STATE MANAGEMENT
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:initMobState(lifeState)
	if not lifeState.MobState then
		lifeState.MobState = {}
		for k, v in pairs(self.DefaultMobState) do
			if type(v) == "table" then
				lifeState.MobState[k] = {}
			else
				lifeState.MobState[k] = v
			end
		end
	end
	return lifeState.MobState
end

function MafiaSystem:getMobState(lifeState)
	return self:initMobState(lifeState)
end

-- ════════════════════════════════════════════════════════════════════════════
-- JOIN/LEAVE MOB
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:canJoinMob(lifeState)
	local mobState = self:getMobState(lifeState)
	
	-- Already in a mob
	if mobState.inMob then
		return false, "You're already in a crime family!"
	end
	
	-- Age requirement
	if lifeState.Age < 18 then
		return false, "You must be at least 18 to join the mob."
	end
	
	-- Not in jail
	if lifeState.InJail then
		return false, "You can't join from jail!"
	end
	
	return true, nil
end

function MafiaSystem:joinFamily(lifeState, familyId)
	local canJoin, reason = self:canJoinMob(lifeState)
	if not canJoin then
		return false, reason
	end
	
	local family = self.Families[familyId]
	if not family then
		return false, "Unknown crime family."
	end
	
	local mobState = self:getMobState(lifeState)
	-- CRITICAL FIX #7: Set all state fields that client expects
	mobState.inMob = true
	mobState.familyId = familyId
	mobState.familyName = family.name
	mobState.familyEmoji = family.emoji
	mobState.rankIndex = 1
	mobState.rankLevel = 1
	mobState.rankName = family.ranks[1].name
	mobState.rankEmoji = family.ranks[1].emoji
	mobState.respect = 0
	mobState.loyalty = 100
	mobState.heat = 0
	mobState.yearsInMob = 0
	mobState.joinedAt = lifeState.Age or 18  -- CRITICAL FIX: Track when player joined for time machine reset
	mobState.operationsCompleted = 0
	mobState.operationsFailed = 0
	mobState.earnings = 0
	mobState.kills = 0
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MAF-1: Set lifeState.Flags for event eligibility!
	-- This was MISSING - joining via MafiaScreen didn't set proper flags
	-- Events use Flags.in_mob and Flags.mafia_member for eligibility checks!
	-- ═══════════════════════════════════════════════════════════════════════════════
	lifeState.Flags = lifeState.Flags or {}
	lifeState.Flags.in_mob = true
	lifeState.Flags.mafia_member = true
	lifeState.Flags.mafia_gamepass = true  -- CRITICAL: Mark they have gamepass
	lifeState.Flags.primary_wish_type = "mafia"  -- CRITICAL: Set primary wish type
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #RANK-FLAGS-INIT: Set initial rank flag for new members!
	-- MafiaEvents.lua uses getMobRank() which checks these flags for eligibility
	-- Without this, events checking for rank requirements would fail incorrectly
	-- User complaint: "mafia events pop up randomly, doesn't progress nicely"
	-- ═══════════════════════════════════════════════════════════════════════════════
	lifeState.Flags.mob_associate = true
	lifeState.Flags.mob_respect = 0
	
	return true, "You've joined " .. family.name .. " as a " .. family.ranks[1].name .. "!"
end

function MafiaSystem:leaveFamily(lifeState)
	local mobState = self:getMobState(lifeState)
	
	if not mobState.inMob then
		return false, "You're not in a crime family."
	end
	
	local family = self.Families[mobState.familyId]
	
	-- Leaving has consequences!
	local consequences = {}
	
	-- High rank = harder to leave
	if mobState.rankIndex >= 3 then
		-- Risk of being killed
		local deathRisk = mobState.rankIndex * 15
		if math.random(100) <= deathRisk then
			return false, "The family doesn't let high-ranking members leave alive... You've been eliminated!", { death = true }
		end
		table.insert(consequences, "A hit has been put out on you!")
	end
	
	-- Reset mob state
	mobState.inMob = false
	mobState.familyId = nil
	mobState.rankIndex = 1
	mobState.respect = 0
	mobState.loyalty = 0
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #MAF-2: Clear lifeState.Flags when leaving mafia!
	-- This was MISSING - events still thought player was in mob after leaving!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if lifeState.Flags then
		lifeState.Flags.in_mob = nil
		lifeState.Flags.mafia_member = nil
		lifeState.Flags.primary_wish_type = nil  -- Clear primary wish
		-- NOTE: Keep mafia_gamepass - they still own it, can rejoin later
		
		-- CRITICAL FIX #RANK-FLAGS-CLEAR: Clear rank flags when leaving mafia!
		-- Prevents mafia events from firing after player left the family
		lifeState.Flags.mob_associate = nil
		lifeState.Flags.mob_soldier = nil
		lifeState.Flags.mob_capo = nil
		lifeState.Flags.mob_underboss = nil
		lifeState.Flags.mob_boss = nil
		lifeState.Flags.mob_respect = nil
		lifeState.Flags.made_member = nil
		lifeState.Flags.initiated = nil
	end
	
	return true, "You've left " .. family.name .. ". Watch your back...", consequences
end

-- ════════════════════════════════════════════════════════════════════════════
-- OPERATIONS (Criminal Activities)
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:getAvailableOperations(lifeState)
	local mobState = self:getMobState(lifeState)
	
	if not mobState.inMob then
		return {}
	end
	
	local family = self.Families[mobState.familyId]
	local available = {}
	
	-- Higher ranks unlock more operations
	local rankGate = mobState.rankIndex + 1
	for i, op in ipairs(family.operations) do
		local required = op.rankRequired or i
		if required <= rankGate then
			table.insert(available, op)
		end
	end
	
	return available
end

function MafiaSystem:doOperation(lifeState, operationId)
	local mobState = self:getMobState(lifeState)
	
	if not mobState.inMob then
		return false, "You're not in a crime family!", nil
	end
	
	if lifeState.InJail then
		return false, "You can't do operations from jail!", nil
	end
	
	local family = self.Families[mobState.familyId]
	local operation = nil
	
	for _, op in ipairs(family.operations) do
		if op.id == operationId then
			operation = op
			break
		end
	end
	
	if not operation then
		return false, "Unknown operation.", nil
	end
	
	-- Calculate success
	local baseChance = 100 - operation.risk
	local rankBonus = mobState.rankIndex * 5
	local successChance = math.min(95, baseChance + rankBonus)
	
	local roll = math.random(100)
	local success = roll <= successChance
	
	local result = {
		operation = operation.name,
		success = success,
		money = 0,
		respect = 0,
		heat = 0,
		message = "",
	}
	
	if success then
		-- Calculate rewards
		result.money = math.random(operation.reward.min, operation.reward.max)
		result.respect = operation.respect + math.random(0, 10)
		result.heat = math.floor(operation.risk / 10)
		
		-- Apply rewards
		lifeState.Money = (lifeState.Money or 0) + result.money
		mobState.respect = mobState.respect + result.respect
		mobState.heat = math.min(100, mobState.heat + result.heat)
		mobState.earnings = mobState.earnings + result.money
		mobState.operationsCompleted = mobState.operationsCompleted + 1
		
		result.message = string.format(
			"Operation successful! You earned $%s and gained %d respect.",
			self:formatMoney(result.money),
			result.respect
		)
		
		-- Check for rank up
		local rankUpMsg = self:checkRankUp(lifeState)
		if rankUpMsg then
			result.message = result.message .. "\n\n" .. rankUpMsg
			result.promoted = true
		end
	else
		-- Failed operation
		result.heat = math.floor(operation.risk / 5)
		mobState.heat = math.min(100, mobState.heat + result.heat)
		mobState.operationsFailed = mobState.operationsFailed + 1
		
		-- Risk of arrest
		local arrestChance = operation.risk / 2
		if math.random(100) <= arrestChance then
			local jailYears = math.ceil(operation.risk / 20)
			lifeState.InJail = true
			lifeState.JailYearsLeft = jailYears
			result.message = string.format(
				"Operation failed! You got caught and sentenced to %d years in prison!",
				jailYears
			)
			result.arrested = true
		else
			result.message = "Operation failed! You barely escaped, but the heat is on."
		end
	end
	
	return true, result.message, result
end

-- ════════════════════════════════════════════════════════════════════════════
-- RANK SYSTEM
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:getCurrentRank(lifeState)
	local mobState = self:getMobState(lifeState)
	
	if not mobState or not mobState.inMob then
		return nil
	end
	
	-- CRITICAL FIX #121: Nil safety for family lookup
	local family = mobState.familyId and self.Families[mobState.familyId]
	if not family then
		return nil
	end
	
	-- CRITICAL FIX #122: Nil safety for rank index lookup
	local rankIndex = mobState.rankIndex or 1
	if not family.ranks or not family.ranks[rankIndex] then
		return nil
	end
	
	return family.ranks[rankIndex]
end

function MafiaSystem:getNextRank(lifeState)
	local mobState = self:getMobState(lifeState)
	
	if not mobState or not mobState.inMob then
		return nil
	end
	
	-- CRITICAL FIX #123: Nil safety for family and ranks lookup
	local family = mobState.familyId and self.Families[mobState.familyId]
	if not family or not family.ranks then
		return nil
	end
	
	local rankIndex = mobState.rankIndex or 1
	if rankIndex >= #family.ranks then
		return nil -- Already at top
	end
	
	return family.ranks[rankIndex + 1]
end

function MafiaSystem:checkRankUp(lifeState)
	local mobState = self:getMobState(lifeState)
	
	if not mobState.inMob then
		return nil
	end
	
	local family = self.Families[mobState.familyId]
	local nextRank = self:getNextRank(lifeState)
	
	if not nextRank then
		return nil -- Already at top
	end
	
	if mobState.respect >= nextRank.respect then
		-- CRITICAL FIX #9: Update all rank fields for client consistency
		mobState.rankIndex = mobState.rankIndex + 1
		mobState.rankLevel = mobState.rankIndex
		mobState.rankName = nextRank.name
		mobState.rankEmoji = nextRank.emoji
		
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #RANK-FLAGS: Sync rank flags for MafiaEvents eligibility checks!
		-- MafiaEvents.lua uses flags like mob_boss, mob_underboss, mob_capo, mob_soldier
		-- to determine which events can fire. These MUST be set when rank changes!
		-- User complaint: "mafia events pop up randomly, doesn't progress nicely"
		-- ═══════════════════════════════════════════════════════════════════════════════
		local flags = lifeState.Flags or {}
		lifeState.Flags = flags
		
		-- Clear old rank flags
		flags.mob_associate = nil
		flags.mob_soldier = nil
		flags.mob_capo = nil
		flags.mob_underboss = nil
		flags.mob_boss = nil
		
		-- Set new rank flag based on rank level
		local rankIdLower = (nextRank.id or ""):lower()
		if rankIdLower:find("boss") or rankIdLower:find("oyabun") or rankIdLower:find("pakhan") or rankIdLower:find("dragonhead") or rankIdLower:find("jefe") then
			flags.mob_boss = true
		elseif rankIdLower:find("underboss") or rankIdLower:find("wakagashira") or rankIdLower:find("brigadier") or rankIdLower:find("incense") or rankIdLower:find("segundo") then
			flags.mob_underboss = true
		elseif rankIdLower:find("capo") or rankIdLower:find("shateigashira") or rankIdLower:find("authority") or rankIdLower:find("vanguard") or rankIdLower:find("teniente") or rankIdLower:find("redpole") or rankIdLower:find("deputy") then
			flags.mob_capo = true
		elseif rankIdLower:find("soldier") or rankIdLower:find("wakashu") or rankIdLower:find("bratok") or rankIdLower:find("fortyniner") or rankIdLower:find("sicario") then
			flags.mob_soldier = true
		elseif rankIdLower:find("avtoritet") then
			flags.mob_underboss = true
		else
			flags.mob_associate = true
		end
		
		-- Set mob_respect flag for MafiaEvents eligibility
		flags.mob_respect = mobState.respect
		
		return string.format(
			"🎉 You've been promoted to %s %s!",
			nextRank.emoji,
			nextRank.name
		)
	end
	
	return nil
end

-- ════════════════════════════════════════════════════════════════════════════
-- YEARLY UPDATE
-- ════════════════════════════════════════════════════════════════════════════

-- CRITICAL FIX #311-320: MAFIA HEAT AND RESPECT CALCULATION FIXES
function MafiaSystem:calculateHeat(lifeState, baseHeat, riskMod)
	local mobState = self:getMobState(lifeState)
	if not mobState then return baseHeat end
	
	-- Higher ranks attract more heat
	local rankMod = 1 + ((mobState.rankIndex or 1) * 0.1)
	-- More operations = more attention
	local opsMod = 1 + ((mobState.operationsCompleted or 0) * 0.01)
	-- Risk modifier from operation
	riskMod = riskMod or 1.0
	
	local finalHeat = math.floor(baseHeat * rankMod * opsMod * riskMod)
	return math.max(0, math.min(100, finalHeat))
end

function MafiaSystem:calculateRespect(baseRespect, mobState, successMod)
	if not mobState then return baseRespect end
	
	-- Loyalty bonus
	local loyaltyMod = 1 + ((mobState.loyalty or 100) / 500)
	-- Success modifier from operation
	successMod = successMod or 1.0
	-- Years in mob bonus
	local experienceMod = 1 + ((mobState.yearsInMob or 0) * 0.02)
	
	local finalRespect = math.floor(baseRespect * loyaltyMod * successMod * experienceMod)
	return math.max(0, finalRespect)
end

function MafiaSystem:addHeat(lifeState, amount)
	local mobState = self:getMobState(lifeState)
	if not mobState then return end
	
	mobState.heat = math.min(100, math.max(0, (mobState.heat or 0) + amount))
	
	-- High heat consequences
	if mobState.heat >= 80 then
		lifeState.Flags = lifeState.Flags or {}
		lifeState.Flags.high_heat = true
		lifeState.Flags.feds_watching = true
	elseif mobState.heat < 50 then
		if lifeState.Flags then
			lifeState.Flags.high_heat = nil
			lifeState.Flags.feds_watching = nil
		end
	end
end

function MafiaSystem:addRespect(lifeState, amount)
	local mobState = self:getMobState(lifeState)
	if not mobState then return end
	
	mobState.respect = math.max(0, (mobState.respect or 0) + amount)
	
	-- Check for rank up
	local rankUpMsg = self:checkRankUp(lifeState)
	return rankUpMsg
end

function MafiaSystem:onYearPass(lifeState)
	local mobState = self:getMobState(lifeState)
	local events = {}
	
	if not mobState.inMob then
		return events
	end
	
	mobState.yearsInMob = mobState.yearsInMob + 1
	
	-- CRITICAL FIX #321: Heat decays based on rank (bosses have more scrutiny)
	local baseDecay = 15 - (mobState.rankIndex or 1) * 2 -- Higher rank = slower decay
	mobState.heat = math.max(0, mobState.heat - math.max(5, baseDecay))
	
	-- Random mob events
	local roll = math.random(100)
	
	if roll <= 5 then
		-- Family war
		table.insert(events, {
			type = "war",
			message = "⚔️ Your family is at war with a rival organization!",
		})
	elseif roll <= 10 then
		-- Police crackdown
		if mobState.heat > 50 then
			table.insert(events, {
				type = "crackdown",
				message = "🚔 Police are cracking down on organized crime. Lay low!",
			})
			mobState.heat = math.min(100, mobState.heat + 20)
		end
	elseif roll <= 15 then
		-- Loyalty test
		table.insert(events, {
			type = "loyalty",
			message = "🤫 The family is testing your loyalty...",
		})
	elseif roll <= 20 then
		-- Tribute payment
		local tribute = math.floor(mobState.respect * 10)
		if lifeState.Money >= tribute then
			lifeState.Money = lifeState.Money - tribute
			mobState.loyalty = math.min(100, mobState.loyalty + 5)
			table.insert(events, {
				type = "tribute",
				message = string.format("💰 You paid $%s in tribute to the boss.", self:formatMoney(tribute)),
			})
		else
			mobState.loyalty = math.max(0, mobState.loyalty - 20)
			table.insert(events, {
				type = "tribute_failed",
				message = "😰 You couldn't pay tribute. The family is not pleased...",
			})
		end
	end
	
	-- Low loyalty consequences
	if mobState.loyalty < 30 then
		local betrayalChance = 100 - mobState.loyalty
		if math.random(100) <= betrayalChance / 2 then
			table.insert(events, {
				type = "betrayal",
				message = "⚠️ The family suspects you might be disloyal...",
			})
		end
	end
	
	if #events > 0 then
		mobState.lastEvent = events[#events].message
	end
	
	return events
end

-- ════════════════════════════════════════════════════════════════════════════
-- SERIALIZATION
-- ════════════════════════════════════════════════════════════════════════════

-- CRITICAL FIX #322-330: ENHANCED SERIALIZATION WITH PROPER COLOR HANDLING
function MafiaSystem:serialize(lifeState)
	local mobState = self:getMobState(lifeState)
	
	-- CRITICAL FIX #14: Handle nil or empty mobState
	if not mobState or not mobState.inMob then
		return { 
			inMob = false,
			familyId = nil,
			familyName = nil,
			familyEmoji = nil,
			familyColor = nil,
			familyColorHex = nil,
			rankLevel = 1,
			rankName = nil,
			rankEmoji = nil,
			respect = 0,
			loyalty = 100,
			heat = 0,
			yearsInMob = 0,
			operationsCompleted = 0,
			operationsFailed = 0,
			earnings = 0,
			kills = 0,
			operations = {},
		}
	end
	
	local family = self.Families[mobState.familyId]
	if not family then
		return { inMob = false, operations = {} }
	end
	
	local currentRank = family.ranks[mobState.rankIndex or 1]
	local nextRank = self:getNextRank(lifeState)
	local operationsSummary = {}
	local rankGate = (mobState.rankIndex or 1) + 1
	for idx, op in ipairs(family.operations) do
		local required = op.rankRequired or idx
		if required <= rankGate then
			table.insert(operationsSummary, {
				id = op.id,
				name = op.name,
				emoji = op.emoji,
				description = op.description,
				category = op.category,
				risk = op.risk,
				respect = op.respect,
				minReward = op.reward.min,
				maxReward = op.reward.max,
				rankRequired = required,
				-- CRITICAL FIX #323: Add scenario flag for operations with scenarios
				hasScenarios = self:hasScenarios(op.id),
			})
		end
	end
	
	-- CRITICAL FIX #324: Properly serialize color for client
	local familyColorArray = nil
	local familyColorHex = nil
	local familyColorDark = nil
	
	if family.color then
		-- Serialize as array [R, G, B] values 0-1
		familyColorArray = { family.color.R, family.color.G, family.color.B }
		-- Also provide hex string for easier CSS usage
		familyColorHex = string.format("#%02X%02X%02X", 
			math.floor(family.color.R * 255),
			math.floor(family.color.G * 255),
			math.floor(family.color.B * 255))
	end
	if family.colorDark then
		familyColorDark = { family.colorDark.R, family.colorDark.G, family.colorDark.B }
	end
	
	-- CRITICAL FIX #325: Calculate progress to next rank
	local progressToNextRank = 0
	if nextRank then
		local currentRespect = mobState.respect or 0
		local currentRankRespect = currentRank.respect or 0
		local nextRankRespect = nextRank.respect or 100
		local needed = nextRankRespect - currentRankRespect
		local progress = currentRespect - currentRankRespect
		if needed > 0 then
			progressToNextRank = math.min(100, math.floor((progress / needed) * 100))
		end
	else
		progressToNextRank = 100 -- At max rank
	end
	
	-- CRITICAL FIX: Show "Made Man" status if player completed blood oath
	-- User complaint: "It says Soldier but I did made man ceremony"
	-- The rank is based on respect, but we show Made Man status separately
	local displayRankName = currentRank.name
	local displayRankEmoji = currentRank.emoji
	local isMadeMan = (lifeState.Flags and lifeState.Flags.made_member) or (mobState.rankIndex >= 2 and lifeState.Flags and lifeState.Flags.blood_oath_taken)
	
	-- If made man but still at Soldier rank, show "Made Man" instead of just "Soldier"
	if isMadeMan and mobState.rankIndex == 2 then
		displayRankName = "Made Man"
		displayRankEmoji = "💀"
	end
	
	return {
		inMob = true,
		familyId = mobState.familyId,
		familyName = family.name,
		familyFullName = family.fullName,
		familyEmoji = family.emoji,
		familyDescription = family.description,
		familyColor = familyColorArray,
		familyColorHex = familyColorHex,
		familyColorDark = familyColorDark,
		rankName = displayRankName,
		rankEmoji = displayRankEmoji,
		rankLevel = mobState.rankIndex,
		isMadeMan = isMadeMan,
		maxRank = #family.ranks,
		respect = mobState.respect,
		respectDisplay = self:formatMoney(mobState.respect), -- CRITICAL FIX: Formatted display
		nextRankRespect = nextRank and nextRank.respect or nil,
		nextRankName = nextRank and nextRank.name or nil,
		progressToNextRank = progressToNextRank,
		notoriety = mobState.notoriety,
		heat = mobState.heat,
		heatLevel = mobState.heat >= 80 and "EXTREME" or (mobState.heat >= 60 and "HIGH" or (mobState.heat >= 40 and "MODERATE" or (mobState.heat >= 20 and "LOW" or "NONE"))),
		loyalty = mobState.loyalty,
		kills = mobState.kills,
		earnings = mobState.earnings,
		earningsDisplay = self:formatMoney(mobState.earnings),
		yearsInMob = mobState.yearsInMob,
		operationsCompleted = mobState.operationsCompleted,
		operationsFailed = mobState.operationsFailed or 0,
		lastEvent = mobState.lastEvent,
		operations = operationsSummary,
		-- CRITICAL FIX #326: Add flags for client to know player's status
		isBoss = mobState.rankIndex >= 5,
		isUnderboss = mobState.rankIndex >= 4,
		isCaptain = mobState.rankIndex >= 3,
		isMade = mobState.rankIndex >= 2,
	}
end

-- ════════════════════════════════════════════════════════════════════════════
-- UTILITIES
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:formatMoney(amount)
	if amount >= 1000000 then
		return string.format("%.1fM", amount / 1000000)
	elseif amount >= 1000 then
		return string.format("%.1fK", amount / 1000)
	else
		return tostring(amount)
	end
end

function MafiaSystem:getFamilyList()
	local list = {}
	for id, family in pairs(self.Families) do
		table.insert(list, {
			id = id,
			name = family.name,
			fullName = family.fullName,
			emoji = family.emoji,
			description = family.description,
			color = { family.color.R, family.color.G, family.color.B },
			colorDark = { family.colorDark.R, family.colorDark.G, family.colorDark.B },
		})
	end
	return list
end

-- CRITICAL FIX #13: Removed duplicate serialize function
-- The comprehensive serialize function is defined above (lines 558-610)

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #319: SCENARIO-BASED OPERATION SYSTEM
-- Returns scenario steps for immersive, choice-based operations
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:getOperationScenarios(operationId)
	return self.OperationScenarios[operationId]
end

function MafiaSystem:hasScenarios(operationId)
	return self.OperationScenarios[operationId] ~= nil
end

function MafiaSystem:getScenarioStep(operationId, stepId)
	local scenarios = self.OperationScenarios[operationId]
	if not scenarios then return nil end
	
	for _, step in ipairs(scenarios) do
		if step.id == stepId then
			return step
		end
	end
	
	-- Return first step if no ID matches
	return scenarios[1]
end

-- Process a scenario-based operation with accumulated modifiers
function MafiaSystem:doScenarioOperation(lifeState, operationId, accumulatedMods)
	local mobState = self:getMobState(lifeState)
	
	if not mobState.inMob then
		return false, "You're not in a crime family!", nil
	end
	
	if lifeState.InJail then
		return false, "You can't do operations from jail!", nil
	end
	
	local family = self.Families[mobState.familyId]
	local operation = nil
	
	for _, op in ipairs(family.operations) do
		if op.id == operationId then
			operation = op
			break
		end
	end
	
	if not operation then
		return false, "Unknown operation.", nil
	end
	
	-- Apply accumulated modifiers from scenario choices
	local mods = accumulatedMods or {}
	local successMod = mods.successMod or 1.0
	local riskMod = mods.riskMod or 1.0
	local rewardMod = mods.rewardMod or 1.0
	local costMod = mods.costMod or 0
	local respectBonus = mods.respectBonus or 0
	
	-- Calculate success with modifiers
	local baseChance = 100 - (operation.risk * riskMod)
	local rankBonus = mobState.rankIndex * 5
	local successChance = math.min(95, (baseChance + rankBonus) * successMod)
	
	local roll = math.random(100)
	local success = roll <= successChance
	
	local result = {
		operation = operation.name,
		operationEmoji = operation.emoji,
		success = success,
		money = 0,
		respect = 0,
		heat = 0,
		message = "",
		scenarioEvent = true, -- Flag for client to know this came from scenarios
	}
	
	if success then
		-- Calculate rewards with modifiers
		local baseReward = math.random(operation.reward.min, operation.reward.max)
		result.money = math.floor(baseReward * rewardMod * (1 - costMod))
		result.respect = math.floor((operation.respect + math.random(0, 10) + respectBonus) * successMod)
		result.heat = math.floor((operation.risk / 10) * riskMod)
		
		-- Apply rewards
		lifeState.Money = (lifeState.Money or 0) + result.money
		mobState.respect = mobState.respect + result.respect
		mobState.heat = math.min(100, mobState.heat + result.heat)
		mobState.earnings = mobState.earnings + result.money
		mobState.operationsCompleted = mobState.operationsCompleted + 1
		
		result.message = string.format(
			"%s Operation successful! You earned $%s and gained %d respect.",
			operation.emoji,
			self:formatMoney(result.money),
			result.respect
		)
		
		-- Check for rank up
		local rankUpMsg = self:checkRankUp(lifeState)
		if rankUpMsg then
			result.message = result.message .. "\n\n" .. rankUpMsg
			result.promoted = true
		end
	else
		-- Failed operation
		result.heat = math.floor((operation.risk / 5) * riskMod)
		mobState.heat = math.min(100, mobState.heat + result.heat)
		mobState.operationsFailed = mobState.operationsFailed + 1
		
		-- Risk of arrest based on modified risk
		local arrestChance = (operation.risk * riskMod) / 2
		if math.random(100) <= arrestChance then
			local jailYears = math.ceil((operation.risk * riskMod) / 20)
			lifeState.InJail = true
			lifeState.JailYearsLeft = jailYears
			result.message = string.format(
				"%s Operation failed! You got caught and sentenced to %d years!",
				operation.emoji,
				jailYears
			)
			result.arrested = true
		else
			result.message = string.format("%s Operation failed! You barely escaped, but the heat is on.", operation.emoji)
		end
	end
	
	return true, result.message, result
end

-- Generate an event card for mafia operations (for LifeClient to display)
function MafiaSystem:generateOperationEvent(lifeState, operationId)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.inMob then
		return nil
	end
	
	local scenarios = self:getOperationScenarios(operationId)
	if not scenarios or #scenarios == 0 then
		return nil
	end
	
	local firstStep = scenarios[1]
	local family = self.Families[mobState.familyId]
	
	-- Convert to event card format
	return {
		id = "mafia_op_" .. operationId,
		title = firstStep.title,
		emoji = (family and family.emoji) or "🔫",
		text = firstStep.text,
		isMafiaOperation = true,
		operationId = operationId,
		scenarioStepId = firstStep.id,
		choices = firstStep.choices,
		familyName = family and family.name,
		familyColor = family and { family.color.R, family.color.G, family.color.B },
	}
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #418-420: RANK-BASED OPERATION REWARD MULTIPLIERS
-- Higher ranks get better cuts from operations
-- ════════════════════════════════════════════════════════════════════════════

MafiaSystem.RankRewardMultipliers = {
	[1] = 1.0,   -- Associate - standard cut
	[2] = 1.25,  -- Soldier - 25% bonus
	[3] = 1.5,   -- Caporegime - 50% bonus
	[4] = 2.0,   -- Underboss - double rewards
	[5] = 3.0,   -- Boss - triple rewards
}

function MafiaSystem:getRankRewardMultiplier(lifeState)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.inMob then
		return 1.0
	end
	
	local rankIndex = mobState.rankIndex or 1
	return self.RankRewardMultipliers[rankIndex] or 1.0
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #421-422: MAFIA TERRITORY SYSTEM
-- Control territories for passive income and influence
-- ════════════════════════════════════════════════════════════════════════════

MafiaSystem.TerritoryTypes = {
	{ id = "docks", name = "The Docks", income = 5000, control = 0, emoji = "🚢" },
	{ id = "downtown", name = "Downtown", income = 8000, control = 0, emoji = "🏙️" },
	{ id = "chinatown", name = "Chinatown", income = 6000, control = 0, emoji = "🏮" },
	{ id = "suburbs", name = "The Suburbs", income = 3000, control = 0, emoji = "🏡" },
	{ id = "industrial", name = "Industrial District", income = 4000, control = 0, emoji = "🏭" },
	{ id = "entertainment", name = "Entertainment District", income = 10000, control = 0, emoji = "🎰" },
}

function MafiaSystem:getTerritoryIncome(lifeState)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.inMob then
		return 0
	end
	
	local totalIncome = 0
	local territories = mobState.territories or {}
	
	for _, territory in ipairs(territories) do
		local control = territory.control or 0
		local baseIncome = territory.income or 0
		-- Income scales with control percentage
		totalIncome = totalIncome + math.floor(baseIncome * (control / 100))
	end
	
	-- Apply rank multiplier
	local rankMultiplier = self:getRankRewardMultiplier(lifeState)
	return math.floor(totalIncome * rankMultiplier)
end

function MafiaSystem:claimTerritory(lifeState, territoryId)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.inMob then
		return false, "Not in a mob"
	end
	
	-- Must be at least Caporegime (rank 3) to claim territory
	if (mobState.rankIndex or 1) < 3 then
		return false, "Must be Caporegime or higher to claim territory"
	end
	
	-- Find territory
	local territory = nil
	for _, t in ipairs(self.TerritoryTypes) do
		if t.id == territoryId then
			territory = {
				id = t.id,
				name = t.name,
				income = t.income,
				emoji = t.emoji,
				control = 25, -- Start with 25% control
				claimedYear = lifeState.Year,
			}
			break
		end
	end
	
	if not territory then
		return false, "Unknown territory"
	end
	
	-- Check if already controlling this territory
	mobState.territories = mobState.territories or {}
	for _, t in ipairs(mobState.territories) do
		if t.id == territoryId then
			return false, "Already controlling this territory"
		end
	end
	
	table.insert(mobState.territories, territory)
	return true, string.format("You've claimed %s %s!", territory.emoji, territory.name)
end

function MafiaSystem:expandTerritoryControl(lifeState, territoryId, amount)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.territories then
		return false, "No territories"
	end
	
	for _, t in ipairs(mobState.territories) do
		if t.id == territoryId then
			t.control = math.min(100, (t.control or 0) + amount)
			return true, string.format("Control of %s increased to %d%%", t.name, t.control)
		end
	end
	
	return false, "Territory not found"
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #423-425: MAFIA WAR SYSTEM
-- Handle family wars and conflicts
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:startWar(lifeState, rivalFamilyId)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.inMob then
		return false, "Not in a mob"
	end
	
	mobState.activeWar = {
		rivalFamily = rivalFamilyId,
		startYear = lifeState.Year,
		kills = 0,
		losses = 0,
		intensity = 50, -- 0-100
	}
	
	lifeState.Flags = lifeState.Flags or {}
	lifeState.Flags.mob_war = true
	
	return true, "War has begun!"
end

function MafiaSystem:tickWar(lifeState)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.activeWar then
		return nil
	end
	
	local war = mobState.activeWar
	local events = {}
	
	-- War can escalate or de-escalate
	local roll = math.random(100)
	
	if roll <= 20 then
		-- Casualties on your side
		war.losses = war.losses + 1
		table.insert(events, "💀 One of your soldiers was killed in the war.")
	elseif roll <= 40 then
		-- You score a hit
		war.kills = war.kills + 1
		mobState.respect = (mobState.respect or 0) + 25
		table.insert(events, "🎯 You took out an enemy soldier.")
	elseif roll <= 50 then
		-- War escalates
		war.intensity = math.min(100, war.intensity + 15)
		table.insert(events, "⚔️ The war is escalating!")
	elseif roll <= 60 then
		-- War de-escalates
		war.intensity = math.max(0, war.intensity - 10)
		if war.intensity <= 0 then
			-- War ends
			mobState.activeWar = nil
			lifeState.Flags.mob_war = nil
			table.insert(events, "🕊️ A truce has been called. The war is over.")
		end
	end
	
	-- High intensity increases heat
	if war and war.intensity >= 70 then
		mobState.heat = math.min(100, (mobState.heat or 0) + 5)
	end
	
	return events
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #426-427: MAFIA CREW SYSTEM
-- Recruit and manage crew members
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:recruitCrewMember(lifeState)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.inMob then
		return false, "Not in a mob"
	end
	
	-- Must be at least Soldier (rank 2) to recruit
	if (mobState.rankIndex or 1) < 2 then
		return false, "Must be at least Soldier to recruit crew"
	end
	
	-- Max crew size based on rank
	local maxCrew = (mobState.rankIndex or 1) * 2
	mobState.crew = mobState.crew or {}
	
	if #mobState.crew >= maxCrew then
		return false, "Crew is at maximum size for your rank"
	end
	
	-- Generate random crew member
	local names = {"Tony", "Vinnie", "Sal", "Joey", "Frankie", "Rico", "Marco", "Luca", "Nico", "Vito"}
	local skills = {"muscle", "driver", "tech", "smooth_talker", "hitman"}
	
	local member = {
		id = "crew_" .. tostring(tick()),
		name = names[math.random(#names)],
		skill = skills[math.random(#skills)],
		loyalty = 60 + math.random(30),
		experience = math.random(1, 10),
		alive = true,
	}
	
	table.insert(mobState.crew, member)
	
	return true, string.format("You recruited %s (Skill: %s)", member.name, member.skill)
end

function MafiaSystem:getCrewBonus(lifeState, operationType)
	local mobState = self:getMobState(lifeState)
	if not mobState or not mobState.crew then
		return 1.0, 1.0 -- No bonus
	end
	
	local successBonus = 1.0
	local rewardBonus = 1.0
	
	for _, member in ipairs(mobState.crew) do
		if member.alive then
			-- Each crew member adds small bonus
			successBonus = successBonus + 0.02
			
			-- Specific skills help specific operations
			if operationType == "heist" and member.skill == "tech" then
				successBonus = successBonus + 0.05
			elseif operationType == "protection" and member.skill == "muscle" then
				rewardBonus = rewardBonus + 0.10
			elseif operationType == "smuggling" and member.skill == "driver" then
				successBonus = successBonus + 0.05
			end
		end
	end
	
	return successBonus, rewardBonus
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #428-430: ENHANCED YEARLY MAFIA UPDATE
-- Comprehensive yearly update with all systems
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:onYearPassEnhanced(lifeState)
	local mobState = self:getMobState(lifeState)
	local events = {}
	
	if not mobState.inMob then
		return events
	end
	
	mobState.yearsInMob = mobState.yearsInMob + 1
	
	-- Heat decay (faster at lower ranks)
	local baseDecay = 15 - (mobState.rankIndex or 1) * 2
	mobState.heat = math.max(0, mobState.heat - math.max(5, baseDecay))
	
	-- Territory income
	local territoryIncome = self:getTerritoryIncome(lifeState)
	if territoryIncome > 0 then
		lifeState.Money = (lifeState.Money or 0) + territoryIncome
		mobState.earnings = (mobState.earnings or 0) + territoryIncome
		table.insert(events, {
			type = "income",
			message = string.format("💰 Your territories generated $%s this year.", self:formatMoney(territoryIncome)),
		})
	end
	
	-- War events
	if mobState.activeWar then
		local warEvents = self:tickWar(lifeState)
		if warEvents then
			for _, e in ipairs(warEvents) do
				table.insert(events, { type = "war", message = e })
			end
		end
	end
	
	-- Crew loyalty decay
	if mobState.crew then
		for _, member in ipairs(mobState.crew) do
			if member.alive then
				-- Loyalty slowly decreases
				member.loyalty = math.max(0, (member.loyalty or 100) - math.random(1, 5))
				
				-- Low loyalty members might betray
				if member.loyalty < 20 and math.random(100) <= 15 then
					member.alive = false
					table.insert(events, {
						type = "betrayal",
						message = string.format("😤 %s has betrayed you to the feds!", member.name),
					})
					mobState.heat = math.min(100, mobState.heat + 20)
				end
			end
		end
	end
	
	-- Random mob events
	local roll = math.random(100)
	
	if roll <= 5 then
		-- Family war starts
		if not mobState.activeWar then
			local rivalFamilies = {"italian", "russian", "yakuza", "cartel", "triad"}
			local rival = rivalFamilies[math.random(#rivalFamilies)]
			if rival ~= mobState.familyId then
				self:startWar(lifeState, rival)
				local rivalFamily = self.Families[rival]
				table.insert(events, {
					type = "war",
					message = string.format("⚔️ War has begun with the %s!", rivalFamily and rivalFamily.name or "rival family"),
				})
			end
		end
	elseif roll <= 10 then
		-- Police crackdown
		if mobState.heat > 50 then
			mobState.heat = math.min(100, mobState.heat + 20)
			table.insert(events, {
				type = "crackdown",
				message = "🚔 Police are cracking down on organized crime. Lay low!",
			})
		end
	elseif roll <= 15 then
		-- Opportunity to claim territory
		if (mobState.rankIndex or 1) >= 3 then
			table.insert(events, {
				type = "opportunity",
				message = "🏙️ A territory is available for the taking!",
			})
		end
	elseif roll <= 20 then
		-- Tribute payment
		local tribute = math.floor((mobState.respect or 0) * 10)
		if lifeState.Money >= tribute then
			lifeState.Money = lifeState.Money - tribute
			mobState.loyalty = math.min(100, (mobState.loyalty or 100) + 5)
			table.insert(events, {
				type = "tribute",
				message = string.format("💰 You paid $%s in tribute to the boss.", self:formatMoney(tribute)),
			})
		else
			mobState.loyalty = math.max(0, (mobState.loyalty or 100) - 20)
			table.insert(events, {
				type = "tribute_failed",
				message = "😰 You couldn't pay tribute. The family is not pleased...",
			})
		end
	elseif roll <= 25 then
		-- Respect bonus for loyalty
		if (mobState.loyalty or 100) >= 90 then
			local bonus = math.random(10, 50)
			mobState.respect = (mobState.respect or 0) + bonus
			table.insert(events, {
				type = "bonus",
				message = string.format("🤝 Your loyalty is rewarded with %d respect.", bonus),
			})
		end
	end
	
	-- Low loyalty consequences
	if (mobState.loyalty or 100) < 30 then
		local betrayalChance = 100 - (mobState.loyalty or 100)
		if math.random(100) <= betrayalChance / 2 then
			table.insert(events, {
				type = "warning",
				message = "⚠️ The family suspects you might be disloyal...",
			})
		end
	end
	
	-- Check for rank up
	local rankUpMsg = self:checkRankUp(lifeState)
	if rankUpMsg then
		table.insert(events, {
			type = "promotion",
			message = rankUpMsg,
		})
	end
	
	if #events > 0 then
		mobState.lastEvent = events[#events].message
	end
	
	return events
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #431: ENHANCED OPERATION WITH ALL BONUSES
-- Applies crew bonuses, rank multipliers, and territory effects
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:doEnhancedOperation(lifeState, operationId, scenarioMods)
	local mobState = self:getMobState(lifeState)
	
	if not mobState.inMob then
		return false, "You're not in a crime family!", nil
	end
	
	if lifeState.InJail then
		return false, "You can't do operations from jail!", nil
	end
	
	local family = self.Families[mobState.familyId]
	local operation = nil
	
	for _, op in ipairs(family.operations) do
		if op.id == operationId then
			operation = op
			break
		end
	end
	
	if not operation then
		return false, "Unknown operation.", nil
	end
	
	-- Apply all modifiers
	scenarioMods = scenarioMods or {}
	local rankMultiplier = self:getRankRewardMultiplier(lifeState)
	local crewSuccessBonus, crewRewardBonus = self:getCrewBonus(lifeState, operation.category)
	
	local successMod = (scenarioMods.successMod or 1.0) * crewSuccessBonus
	local riskMod = scenarioMods.riskMod or 1.0
	local rewardMod = (scenarioMods.rewardMod or 1.0) * rankMultiplier * crewRewardBonus
	local costMod = scenarioMods.costMod or 0
	local respectBonus = scenarioMods.respectBonus or 0
	
	-- Calculate success
	local baseChance = 100 - (operation.risk * riskMod)
	local rankBonus = mobState.rankIndex * 5
	local successChance = math.min(95, (baseChance + rankBonus) * successMod)
	
	local roll = math.random(100)
	local success = roll <= successChance
	
	local result = {
		operation = operation.name,
		operationEmoji = operation.emoji,
		success = success,
		money = 0,
		respect = 0,
		heat = 0,
		message = "",
		rankMultiplier = rankMultiplier,
		crewBonus = crewSuccessBonus > 1.0,
	}
	
	if success then
		-- Calculate enhanced rewards
		local baseReward = math.random(operation.reward.min, operation.reward.max)
		result.money = math.floor(baseReward * rewardMod * (1 - costMod))
		result.respect = math.floor((operation.respect + math.random(0, 10) + respectBonus) * successMod)
		result.heat = self:calculateHeat(lifeState, operation.risk / 10, riskMod)
		
		-- Apply rewards
		lifeState.Money = (lifeState.Money or 0) + result.money
		self:addRespect(lifeState, result.respect)
		self:addHeat(lifeState, result.heat)
		mobState.earnings = (mobState.earnings or 0) + result.money
		mobState.operationsCompleted = (mobState.operationsCompleted or 0) + 1
		
		result.message = string.format(
			"%s Operation successful! You earned $%s and gained %d respect.",
			operation.emoji,
			self:formatMoney(result.money),
			result.respect
		)
		
		if rankMultiplier > 1 then
			result.message = result.message .. string.format(" (%.0f%% rank bonus!)", (rankMultiplier - 1) * 100)
		end
		
		-- Check for rank up
		local rankUpMsg = self:checkRankUp(lifeState)
		if rankUpMsg then
			result.message = result.message .. "\n\n" .. rankUpMsg
			result.promoted = true
		end
	else
		-- Failed operation
		result.heat = self:calculateHeat(lifeState, operation.risk / 5, riskMod)
		self:addHeat(lifeState, result.heat)
		mobState.operationsFailed = (mobState.operationsFailed or 0) + 1
		
		-- Risk of arrest
		local arrestChance = (operation.risk * riskMod) / 2
		if math.random(100) <= arrestChance then
			local jailYears = math.ceil((operation.risk * riskMod) / 20)
			lifeState.InJail = true
			lifeState.JailYearsLeft = jailYears
			result.message = string.format(
				"%s Operation failed! You got caught and sentenced to %d years!",
				operation.emoji,
				jailYears
			)
			result.arrested = true
		else
			result.message = string.format("%s Operation failed! You barely escaped, but the heat is on.", operation.emoji)
		end
	end
	
	return true, result.message, result
end

-- ════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: OPERATION WITH FORCED RESULT
-- When a minigame (combat/heist) is completed, respect the minigame result
-- Don't re-roll success - the player already earned it through gameplay
-- ════════════════════════════════════════════════════════════════════════════

function MafiaSystem:doOperationWithForcedResult(lifeState, operationId, forcedSuccess, modifiers)
	local mobState = self:getMobState(lifeState)
	
	if not mobState.inMob then
		return false, "You're not in a crime family!", nil
	end
	
	if lifeState.InJail then
		return false, "You can't do operations from jail!", nil
	end
	
	local family = self.Families[mobState.familyId]
	-- CRITICAL FIX: Check family exists before accessing operations
	-- Error: "attempt to index nil with 'operations'" when family ID is invalid
	if not family then
		return false, "Your crime family could not be found. Try rejoining.", nil
	end
	local operation = nil
	
	for _, op in ipairs(family.operations or {}) do
		if op.id == operationId then
			operation = op
			break
		end
	end
	
	if not operation then
		return false, "Unknown operation.", nil
	end
	
	-- Apply modifiers from choices (if any)
	modifiers = modifiers or {}
	local rankMultiplier = self:getRankRewardMultiplier(lifeState)
	local crewSuccessBonus, crewRewardBonus = self:getCrewBonus(lifeState, operation.category)
	
	local rewardMod = (modifiers.rewardMod or 1.0) * rankMultiplier * crewRewardBonus
	local riskMod = modifiers.riskMod or 1.0
	local respectBonus = modifiers.respectBonus or 0
	
	local result = {
		operation = operation.name,
		operationEmoji = operation.emoji,
		success = forcedSuccess, -- CRITICAL: Use the forced result from minigame!
		money = 0,
		respect = 0,
		heat = 0,
		message = "",
		rankMultiplier = rankMultiplier,
	}
	
	if forcedSuccess then
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- SUCCESS! Player WON the minigame - they EARNED this success!
		-- CRITICAL FIX #541: GUARANTEED NO JAIL when minigame is won!
		-- User complaint: "crime successful but still went to jail"
		-- When player WINS combat minigame, they CANNOT go to jail!
		-- ═══════════════════════════════════════════════════════════════════════════════
		
		-- CRITICAL: Clear any jail state that might exist (safety check)
		lifeState.InJail = false
		lifeState.JailYearsLeft = 0
		if lifeState.Flags then
			lifeState.Flags.in_prison = nil
			lifeState.Flags.incarcerated = nil
		end
		
		local baseReward = math.random(operation.reward.min, operation.reward.max)
		result.money = math.floor(baseReward * rewardMod)
		result.respect = math.floor((operation.respect + math.random(0, 10) + respectBonus))
		result.heat = self:calculateHeat(lifeState, operation.risk / 10, riskMod)
		
		-- Apply rewards
		lifeState.Money = (lifeState.Money or 0) + result.money
		self:addRespect(lifeState, result.respect)
		self:addHeat(lifeState, result.heat)
		mobState.earnings = (mobState.earnings or 0) + result.money
		mobState.operationsCompleted = (mobState.operationsCompleted or 0) + 1
		
		result.message = string.format(
			"%s Operation successful! You earned $%s and gained %d respect.",
			operation.emoji,
			self:formatMoney(result.money),
			result.respect
		)
		
		if rankMultiplier > 1 then
			result.message = result.message .. string.format(" (%.0f%% rank bonus!)", (rankMultiplier - 1) * 100)
		end
		
		-- Check for rank up
		local rankUpMsg = self:checkRankUp(lifeState)
		if rankUpMsg then
			result.message = result.message .. "\n\n" .. rankUpMsg
			result.promoted = true
		end
		
		-- CRITICAL: Absolutely NO jail on minigame success!
		result.arrested = false
		result.success = true
		
		return true, result.message, result
	else
		-- FAILED! Player lost the minigame
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Combat loss = health damage!
		-- User complaint: "I GOT KNOCKED OUT AND IT SAID CRIME SUCCESSFUL"
		-- If you lose a combat operation, you take damage from getting beaten!
		-- ═══════════════════════════════════════════════════════════════════════════════
		
		result.heat = self:calculateHeat(lifeState, operation.risk / 5, riskMod)
		self:addHeat(lifeState, result.heat)
		mobState.operationsFailed = (mobState.operationsFailed or 0) + 1
		
		-- Combat operations deal health damage when lost
		local combatOperations = { hitjob = true, intimidation = true, assault = true, protection = true }
		local isCombatOp = combatOperations[operationId] or (modifiers and modifiers.combatCompleted)
		local healthLost = 0
		
		if isCombatOp then
			healthLost = math.random(10, 25)
			lifeState.Stats = lifeState.Stats or {}
			local currentHealth = lifeState.Stats.Health or lifeState.Health or 50
			lifeState.Stats.Health = math.max(0, currentHealth - healthLost)
			lifeState.Health = lifeState.Stats.Health
			
			-- Also lose some happiness from embarrassment
			local currentHappiness = lifeState.Stats.Happiness or lifeState.Happiness or 50
			lifeState.Stats.Happiness = math.max(0, currentHappiness - 15)
			lifeState.Happiness = lifeState.Stats.Happiness
		end
		
		result.healthLost = healthLost
		result.knockedOut = isCombatOp and healthLost > 0
		
		-- Risk of arrest - but lower than normal since they at least tried the minigame
		-- Only arrest if heat is very high or very unlucky
		local arrestChance = (operation.risk * riskMod) / 4 -- Lower chance than normal failure
		if mobState.heat >= 70 then
			arrestChance = arrestChance * 1.5 -- Higher chance if already hot
		end
		
		if math.random(100) <= arrestChance then
			local jailYears = math.max(1, math.ceil((operation.risk * riskMod) / 25))
			lifeState.InJail = true
			lifeState.JailYearsLeft = jailYears
			if isCombatOp then
				result.message = string.format(
					"😵 You got knocked out! Lost %d health. The cops found you and sentenced you to %d years!",
					healthLost,
					jailYears
				)
			else
				result.message = string.format(
					"%s Operation failed! You got caught and sentenced to %d years!",
					operation.emoji,
					jailYears
				)
			end
			result.arrested = true
		else
			if isCombatOp then
				result.message = string.format("😵 Embarrassing! They beat you down - lost %d health. You limped away before the cops came.", healthLost)
			else
				result.message = string.format("%s Operation failed! You barely escaped, but the heat is on.", operation.emoji)
			end
		end
		
		return false, result.message, result
	end
end

-- ════════════════════════════════════════════════════════════════════════════
-- SINGLETON INSTANCE
-- ════════════════════════════════════════════════════════════════════════════

local instance = MafiaSystem.new()

return instance
