--[[
	PremiumIntegratedEvents.lua
	
	Events that tastefully integrate premium gamepasses as optional choices.
	All players can play these events - premium options enhance the experience
	but are NOT required. These are NOT forced purchases or spammy popups.
	
	GAMEPASS INTEGRATIONS:
	- God Mode (⚡): Edit stats, fix problems instantly
	- Mafia (🔫): Criminal organization options  
	- Celebrity (⭐): Fame and entertainment options
	- Royalty (👑): Royal lifestyle options
	
	All events work for everyone - premium choices are just bonuses!
]]

local PremiumIntegratedEvents = {}

local STAGE = "random"

-- ═══════════════════════════════════════════════════════════════════════════════
-- HELPER FUNCTIONS (CRITICAL FIX: Nil-safe operations)
-- ═══════════════════════════════════════════════════════════════════════════════
local function safeModifyStat(state, stat, amount)
	if not state then return end
	if state.ModifyStat then
		state:ModifyStat(stat, amount)
	elseif state.Stats then
		state.Stats[stat] = math.clamp((state.Stats[stat] or 50) + amount, 0, 100)
	else
		state[stat] = math.clamp((state[stat] or 50) + amount, 0, 100)
	end
end

local function safeAddFeed(state, message)
	if state and state.AddFeed then
		state:AddFeed(message)
	end
end

local function safeAddMoney(state, amount)
	if state then
		state.Money = math.max(0, (state.Money or 0) + amount)
	end
end

local function safeSubtractMoney(state, amount)
	if state then
		state.Money = math.max(0, (state.Money or 0) - amount)
	end
end

-- CRITICAL FIX: Check if player can do activities (not in prison)
local function canDoActivities(state)
	if not state then return false end
	local flags = state.Flags or {}
	return not (flags.in_prison or flags.incarcerated or flags.in_jail)
end

-- CRITICAL FIX: Check if player has required money for choices
local function hasMinMoney(state, amount)
	return (state.Money or 0) >= amount
end

-- CRITICAL FIX: Initialize MobState safely
local function ensureMobState(state)
	if not state then return end
	state.MobState = state.MobState or {}
	state.MobState.heat = state.MobState.heat or 0
	state.MobState.respect = state.MobState.respect or 0
end

-- CRITICAL FIX: Initialize Flags safely
local function ensureFlags(state)
	if not state then return end
	state.Flags = state.Flags or {}
end

-- Safe numeric flag getter (handles boolean corruption)
local function safeNumFlag(state, flagName, default)
	default = default or 0
	if not state or not state.Flags then return default end
	local val = state.Flags[flagName]
	if type(val) == "number" then return val end
	return default
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- PREMIUM CHOICE ROTATION SYSTEM
-- Ensures ALL gamepasses get exposure while keeping max 5 visible choices.
-- Royalty (#1 seller) and Celebrity (#2 seller) are prioritized.
-- Remaining gamepasses (Mafia, God Mode, Superhero) rotate based on player age.
-- If a player OWNS a gamepass, that choice ALWAYS shows (they paid for it).
-- SUPERHERO added to priority: 2nd most expensive pass (150R) was getting
-- ~50% visibility vs ~66% for others, contributing to 38 vs 108+ sales gap.
-- ═══════════════════════════════════════════════════════════════════════════════

local PRIORITY_GAMEPASSES = { "ROYALTY", "GOD_MODE", "CELEBRITY", "SUPERHERO" }
local MAX_CHOICES = 6

local GP_TO_OWNERSHIP = {
	MAFIA = "mafia", GOD_MODE = "godMode", CELEBRITY = "celebrity",
	ROYALTY = "royalty", SUPERHERO = "superhero",
}
local GP_TO_FLAG = {
	MAFIA = "mafia_gamepass", GOD_MODE = "god_mode_gamepass",
	CELEBRITY = "celebrity_gamepass", ROYALTY = "royalty_gamepass",
	SUPERHERO = "superhero_gamepass",
}

local function playerOwnsGamepass(state, gpKey)
	local flags = (state and state.Flags) or {}
	local ownership = (state and state.GamepassOwnership) or {}
	return ownership[GP_TO_OWNERSHIP[gpKey] or ""] or flags[GP_TO_FLAG[gpKey] or ""]
end

local function tableContains(tbl, val)
	for _, v in ipairs(tbl) do
		if v == val then return true end
	end
	return false
end

local function applyChoiceRotation(allChoices, state)
	local age = (state and state.Age) or 0
	local freeChoices = {}
	local premiumByGP = {}
	local premiumOrder = {}

	for _, choice in ipairs(allChoices) do
		if choice.requiresGamepass then
			local gp = choice.requiresGamepass
			if not premiumByGP[gp] then
				premiumByGP[gp] = choice
				table.insert(premiumOrder, gp)
			end
		else
			table.insert(freeChoices, choice)
		end
	end

	local maxPremium = MAX_CHOICES - #freeChoices
	if maxPremium < 1 then maxPremium = 1 end

	if #premiumOrder <= maxPremium then
		return allChoices
	end

	local selectedGPs = {}

	local function addGP(gp)
		if not selectedGPs[gp] and premiumByGP[gp] then
			selectedGPs[gp] = true
		end
	end

	local function countSelected()
		local n = 0
		for _ in pairs(selectedGPs) do n = n + 1 end
		return n
	end

	local ownedGPs = {}
	local unownedGPs = {}
	for _, gp in ipairs(premiumOrder) do
		if playerOwnsGamepass(state, gp) then
			table.insert(ownedGPs, gp)
		else
			table.insert(unownedGPs, gp)
		end
	end

	if #ownedGPs <= maxPremium and #unownedGPs == 0 then
		for _, gp in ipairs(ownedGPs) do addGP(gp) end
	elseif #ownedGPs > maxPremium then
		local startIdx = age % #ownedGPs
		for i = 1, maxPremium do
			local idx = ((startIdx + i - 1) % #ownedGPs) + 1
			addGP(ownedGPs[idx])
		end
	else
		for _, gp in ipairs(ownedGPs) do addGP(gp) end

		local nonPriority = {}
		for _, gp in ipairs(unownedGPs) do
			local isPriority = false
			for _, p in ipairs(PRIORITY_GAMEPASSES) do
				if gp == p then isPriority = true; break end
			end
			if not isPriority then
				table.insert(nonPriority, gp)
			end
		end

		local reserveForRotation = #nonPriority > 0 and 1 or 0
		local priorityCap = maxPremium - reserveForRotation

		local availablePriority = {}
		for _, gp in ipairs(PRIORITY_GAMEPASSES) do
			if premiumByGP[gp] and not selectedGPs[gp] then
				table.insert(availablePriority, gp)
			end
		end
		if #availablePriority <= priorityCap then
			for _, gp in ipairs(availablePriority) do addGP(gp) end
		else
			local startIdx = age % #availablePriority
			for i = 1, priorityCap do
				local idx = ((startIdx + i - 1) % #availablePriority) + 1
				addGP(availablePriority[idx])
			end
		end

		local rotating = {}
		for _, gp in ipairs(premiumOrder) do
			if not selectedGPs[gp] then
				table.insert(rotating, gp)
			end
		end

		if countSelected() < maxPremium and #rotating > 0 then
			local slotsLeft = maxPremium - countSelected()
			local startIdx = age % #rotating
			for i = 1, math.min(slotsLeft, #rotating) do
				local idx = ((startIdx + i - 1) % #rotating) + 1
				addGP(rotating[idx])
			end
		end
	end

	local result = {}
	for _, c in ipairs(freeChoices) do
		table.insert(result, c)
	end
	for _, c in ipairs(allChoices) do
		if c.requiresGamepass and selectedGPs[c.requiresGamepass] then
			table.insert(result, c)
		end
	end

	return result
end

PremiumIntegratedEvents.events = {
	-- ══════════════════════════════════════════════════════════════════════════════
	-- LIFE CRISIS EVENTS - God Mode Integration
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_health_crisis",
		title = "Health Scare",
		emoji = "🏥",
		textVariants = {
			"Your doctor found elevated blood pressure and early signs of hypertension. Left untreated, this could lead to serious heart problems.",
			"Blood tests revealed abnormal thyroid levels. Your metabolism has been off and now you know why.",
			"An MRI scan found a small benign cyst that needs monitoring. The doctor says it's not dangerous yet, but requires attention.",
			"Your cholesterol levels are dangerously high. The doctor is concerned about your cardiovascular health.",
			"Persistent back pain led to a diagnosis of degenerative disc disease. It's manageable but changes everything.",
			"An allergy test revealed you have a severe food allergy you never knew about. This explains a lot of your recent symptoms.",
		},
		text = "After running some tests, your doctor has found a concerning health issue that needs attention.",
		question = "The doctor says it's treatable but will require lifestyle changes. How do you handle this?",
		minAge = 25, maxAge = 70,
		baseChance = 0.455,
		cooldown = 3,
		oneTime = false,
		maxOccurrences = 3,
		stage = STAGE,
		category = "health",
		tags = { "health", "medical", "life_change" },
		
		choices = {
			{
				-- CRITICAL FIX: Show price!
				text = "Follow treatment plan ($500)",
				effects = { Health = 15, Happiness = 5, Money = -500 },
				setFlags = { health_conscious = true },
				feedText = "You committed to the treatment. Slow but steady recovery!",
				eligibility = function(state) return (state.Money or 0) >= 500, "💸 Need $500 for treatment" end,
			},
			{
				text = "Try alternative medicine",
				effects = {},
				feedText = "Going the natural route...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Health", 10)
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏥 Alternative treatment worked! Feeling better!")
					elseif roll < 0.70 then
						state:ModifyStat("Health", 3)
						state:AddFeed("🏥 Some improvement but not a miracle cure.")
					else
						state:ModifyStat("Health", -10)
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏥 Should've stuck with real medicine. Condition worsened.")
					end
				end,
			},
			{
				text = "Ignore it and hope for the best",
				effects = { Health = -15, Happiness = -5 },
				feedText = "Denial isn't a treatment plan. Things got worse.",
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Fix it instantly",
				effects = { Health = 30, Happiness = 10 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode activated! Health fully restored!",
				setFlags = { god_mode_healed = true },
			},
			-- 🦸 SUPERHERO PREMIUM OPTION
			{
				text = "🦸 [Premium Power] Your body heals itself!",
				effects = { Health = 25, Happiness = 15 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 Something inside you activated - your body healed at superhuman speed! Maybe you have hidden powers...",
				setFlags = { strange_healing = true, power_interest = true },
			},
		},
	},
	{
		id = "premium_financial_crisis",
		title = "Financial Emergency",
		emoji = "💸",
		text = "You're facing a serious financial crisis. Bills are piling up and you're not sure how to make ends meet.",
		question = "How do you handle the money troubles?",
		minAge = 20, maxAge = 70,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		category = "finance",
		tags = { "money", "crisis", "debt" },
		
		eligibility = function(state)
			local money = state.Money or 0
			return money < 5000, "Need low money for financial crisis"
		end,
		
		choices = {
			{
				-- CRITICAL FIX: Changed from "Get a second job" - user complained "I DONT EVEN HAVE A JOB IN FIRST PLACE"
				-- Now checks if player has a job and changes text accordingly
				text = "Work extra hours/Get a job",
				effects = { Money = 800, Health = -8, Happiness = -5 },
				setFlags = { overworked = true },
				feedText = "Working hard. Exhausting but the bills are paid.",
				onResolve = function(state)
					if state.CurrentJob then
						state:AddFeed("💸 Working overtime and double shifts. Exhausting but necessary.")
					else
						state.Flags = state.Flags or {}
						state.Flags.looking_for_work = true
						state:AddFeed("💸 You scrambled for odd jobs and gig work. Got by for now.")
					end
				end,
			},
		{
			-- CRITICAL FIX: Shortened text to prevent truncation on mobile
			-- User complaint: "THE TEXT GETS CUT OFF AT your ....) AND DOESNT FINISH"
			text = "Ask family for help",
			effects = {},
			feedText = "Swallowing your pride...",
			-- CRITICAL FIX: Can't ask family for help if already living with them!
			eligibility = function(state)
				local flags = state.Flags or {}
				if flags.lives_with_parents or flags.living_with_family or flags.boomerang_kid then
					return false, "Already living with family"
				end
				return true
			end,
			onResolve = function(state)
				local roll = math.random()
				if roll < 0.60 then
					local help = math.random(500, 2000)
					state.Money = (state.Money or 0) + help
					state:ModifyStat("Happiness", 5)
					state:AddFeed(string.format("💸 Family came through! Got $%d in help.", help))
				else
					state:ModifyStat("Happiness", -8)
					state:AddFeed("💸 Family couldn't help. You're on your own.")
				end
			end,
		},
			{
				text = "File for bankruptcy",
				effects = { Happiness = -15 },
				setFlags = { bankrupt = true, bad_credit = true },
				feedText = "Rock bottom. Starting fresh but credit is destroyed.",
				onResolve = function(state)
					state.Money = 0
				end,
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] Borrow from the family",
				effects = { Money = 5000, Happiness = 5 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 The family helped you out. But remember... debts must be repaid.",
				setFlags = { owes_mob_money = true },
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.mob_debt = 5000
				end,
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Manifest wealth",
				effects = { Money = 10000, Happiness = 15 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode activated! Financial troubles solved instantly!",
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CAREER OPPORTUNITIES - Celebrity Integration
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_talent_discovered",
		title = "Talent Discovered!",
		emoji = "🌟",
		textVariants = {
			"A talent scout spotted you at a local event and pulls you aside. 'You've got something special,' they say, handing you a business card.",
			"Someone filmed you doing your thing and the video is getting traction online. A talent agency reached out via DM!",
			"At a friend's party, a music/talent exec overheard you and nearly spit out their drink. 'Are you signed? You NEED to be signed.'",
			"A casting director saw your social media and wants to bring you in for an audition. This could be your big break.",
			"Your natural charisma caught someone's eye. A manager approaches you: 'I think I can make you famous.'",
		},
		text = "Someone noticed you have a special talent! A talent scout approaches you with an interesting proposition.",
		question = "What do you do?",
		minAge = 16, maxAge = 35,
		baseChance = 0.4,
		cooldown = 4,
		oneTime = true,
		stage = STAGE,
		category = "career",
		tags = { "opportunity", "talent", "fame" },
		
		eligibility = function(state)
			local looks = (state.Stats and state.Stats.Looks) or state.Looks or 50
			return looks >= 50 or math.random() < 0.3
		end,
		
		choices = {
			{
				text = "Politely decline - not interested",
				effects = { Happiness = 2 },
				feedText = "Fame isn't for you. Back to normal life.",
			},
			{
				text = "Take their card - maybe later",
				effects = { Happiness = 5 },
				setFlags = { talent_scout_card = true },
				feedText = "Keeping your options open. You never know!",
			},
			{
				text = "Try out but fail",
				effects = {},
				feedText = "You gave it a shot...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.30 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🌟 Wait, they actually liked you! Minor local fame!")
						state.Fame = math.min(100, (state.Fame or 0) + 5) -- CRITICAL FIX: Cap fame at 100
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🌟 Didn't make the cut. At least you tried!")
					end
				end,
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] Start your fame career!",
				effects = { Happiness = 20, Fame = 25 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ You got noticed! Your talent is recognized! (+Fame boost)",
				setFlags = { fame_boost = true, talent_discovered = true },
			},
		},
	},
	{
		id = "premium_viral_moment",
		title = "Viral Moment!",
		emoji = "📱",
		textVariants = {
			"Someone filmed you without you knowing and it went VIRAL. 2 million views and counting. Your phone won't stop buzzing.",
			"You posted something random and woke up to 500K likes. Celebrities are reposting it. WHAT IS HAPPENING.",
			"A video of you at a restaurant is trending #1. Everyone at school/work has seen it. You're internet famous overnight.",
			"Your reaction to something got screen-recorded and turned into a MEME. It's everywhere. You're THE meme of the week.",
			"A clip of you went viral on TikTok. News outlets are reaching out for interviews. This is surreal.",
		},
		text = "Something you did accidentally went viral online! Your phone is blowing up with notifications.",
		question = "How do you handle sudden internet fame?",
		minAge = 13, maxAge = 50,
		baseChance = 0.1,
		cooldown = 5,
		oneTime = true,
		stage = STAGE,
		category = "social_media",
		tags = { "viral", "fame", "internet" },
		
		choices = {
			{
				text = "Enjoy your 15 minutes of fame",
				effects = { Happiness = 10, Fame = 5 },
				feedText = "It was fun while it lasted! Back to obscurity.",
			},
			{
				text = "Delete everything - hate the attention",
				effects = { Happiness = -5, Fame = 0 },
				setFlags = { privacy_conscious = true },
				feedText = "Went dark. Too much unwanted attention.",
			},
			{
				text = "Try to monetize it",
				effects = {},
				feedText = "Attempting to capitalize on the moment...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.25 then
						state.Money = (state.Money or 0) + math.random(1000, 5000)
						state:ModifyStat("Happiness", 10)
						state.Fame = math.min(100, (state.Fame or 0) + 10) -- CRITICAL FIX: Cap fame at 100
						state:AddFeed("📱 Made some money from brand deals! Nice!")
					elseif roll < 0.60 then
						state.Money = (state.Money or 0) + math.random(100, 500)
						state:ModifyStat("Happiness", 5)
						state:AddFeed("📱 Made a little cash. The algorithm moved on.")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("📱 Tried too hard to stay relevant. Cringe.")
					end
				end,
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] Turn this into stardom!",
				effects = { Happiness = 15, Fame = 35, Money = 5000 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Celebrity gamepass! Turned viral fame into a real career!",
				setFlags = { influencer_career = true, viral_star = true },
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- POWER & INFLUENCE - Royalty/Mafia Integration
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_power_opportunity",
		title = "An Interesting Offer",
		emoji = "🤝",
		text = "You've been approached by some influential people who see potential in you. They have an... opportunity.",
		question = "What kind of power interests you?",
		minAge = 21, maxAge = 45,
		baseChance = 0.08,
		cooldown = 20,
		oneTime = true,
		stage = STAGE,
		category = "career",
		tags = { "power", "opportunity", "influence" },
		
		choices = {
			{
				text = "Just looking for an honest job",
				effects = { Happiness = 5, Smarts = 2 },
				feedText = "You prefer to earn success the traditional way.",
			},
			{
				text = "Interested in politics",
				effects = { Happiness = 3, Smarts = 3 },
				setFlags = { politically_connected = true },
				feedText = "Made some political connections. Might be useful someday.",
			},
			{
				text = "Business networking sounds good",
				effects = { Happiness = 5, Money = 500 },
				setFlags = { business_networked = true },
				feedText = "Joined some exclusive business circles. Opportunities incoming!",
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] The 'other' kind of family",
				effects = { Happiness = 5, Money = 2000 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 You've made some powerful connections. They owe you a favor. (+Money)",
				setFlags = { mob_connections = true, knows_family = true },
			},
			-- 👑 ROYALTY PREMIUM OPTION (if married into royalty)
			{
				text = "👑 [Royalty] Royal connections",
				effects = { Happiness = 10, Fame = 20, Money = 50000 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 Royal connections established! Aristocratic doors open to you.",
				setFlags = { royal_connections = true, aristocrat_ally = true },
			},
		},
	},
	{
		id = "premium_enemy_confrontation",
		title = "Confrontation",
		emoji = "😤",
		text = "Someone who has wronged you in the past has reappeared in your life. They're successful now and seem to have forgotten what they did.",
		question = "How do you handle seeing them?",
		minAge = 20, maxAge = 60,
		baseChance = 0.45,
		cooldown = 4,
		stage = STAGE,
		category = "social",
		tags = { "revenge", "confrontation", "past" },
		
		choices = {
			{
				text = "Take the high road - ignore them",
				effects = { Happiness = 5, Smarts = 3 },
				setFlags = { forgiveness_practiced = true },
				feedText = "You're bigger than petty revenge. Peace of mind is priceless.",
			},
			{
				text = "Confront them publicly",
				effects = {},
				feedText = "Calling them out...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("😤 They apologized! Closure at last!")
					elseif roll < 0.70 then
						state:ModifyStat("Happiness", -3)
						state:AddFeed("😤 They denied everything. At least you spoke up.")
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("😤 Made a scene. Others think YOU'RE the problem now.")
					end
				end,
			},
			{
				text = "Plot quiet revenge through success",
				effects = { Smarts = 2, Happiness = 3 },
				setFlags = { revenge_motivated = true },
				feedText = "Living well is the best revenge. Working harder now.",
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] Have the family 'handle' it",
				effects = { Happiness = 15 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				requiresFlags = { in_mob = true },
				feedText = "🔫 The family made sure they won't bother you again.",
				setFlags = { used_mob_connections = true },
				onResolve = function(state)
					state.MobState = state.MobState or {}
					state.MobState.heat = (state.MobState.heat or 0) + 10
				end,
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Make them fail spectacularly",
				effects = { Happiness = 20 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Their business mysteriously failed. Karma!",
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- RELATIONSHIP EVENTS - Multiple Gamepass Integration
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_dream_wedding",
		title = "Wedding Planning",
		emoji = "💒",
		text = "You're engaged and planning your wedding! What kind of celebration do you want?",
		question = "How do you want your wedding?",
		minAge = 18, maxAge = 70,
		baseChance = 1.0,
		cooldown = 40,
		oneTime = true,
		stage = STAGE,
		category = "relationships",
		tags = { "wedding", "marriage", "celebration" },
		
		eligibility = function(state)
			local flags = state.Flags or {}
			if not (flags.engaged or flags.getting_married) then
				return false, "Not engaged"
			end
			-- CRITICAL FIX: Verify partner exists before wedding!
			local hasPartner = false
			if state.Relationships then
				for _, rel in pairs(state.Relationships) do
					if type(rel) == "table" and (rel.type == "romantic" or rel.type == "partner" or rel.type == "spouse" or rel.type == "fiance") then
						hasPartner = true
						break
					end
				end
			end
			if not hasPartner and not flags.has_partner then
				return false, "No partner to marry"
			end
			return true
		end,
		
		choices = {
			{
				-- CRITICAL FIX: Show price!
				text = "Simple courthouse wedding ($200)",
				effects = { Happiness = 8, Money = -200 },
				setFlags = { married = true, has_partner = true, engaged = false },
				feedText = "Simple but meaningful. You're married!",
				eligibility = function(state) return (state.Money or 0) >= 200, "💸 Need $200 for wedding" end,
				-- CRITICAL FIX: Ensure spouse relationship exists
				onResolve = function(state)
					-- Convert partner to spouse
					if state.Relationships and state.Relationships.partner then
						state.Relationships.spouse = state.Relationships.partner
						state.Relationships.spouse.type = "spouse"
						state.Relationships.partner = nil
					elseif state.Relationships then
						-- Find any romantic relationship and convert to spouse
						for key, rel in pairs(state.Relationships) do
							if type(rel) == "table" and (rel.type == "romantic" or rel.type == "partner" or rel.type == "fiance") then
								rel.type = "spouse"
								state.Relationships.spouse = rel
								if key ~= "spouse" then state.Relationships[key] = nil end
								break
							end
						end
					end
					-- Clear engagement flags
					state.Flags = state.Flags or {}
					state.Flags.engaged = nil
					state.Flags.getting_married = nil
				end,
			},
			{
				text = "Traditional ceremony ($5,000)",
				effects = { Happiness = 12, Money = -5000 },
				setFlags = { married = true, has_partner = true, traditional_wedding = true, engaged = false },
				feedText = "Beautiful ceremony with family and friends!",
				-- CRITICAL FIX: Add eligibility check for affordability
				eligibility = function(state)
					if (state.Money or 0) < 5000 then
						return false, "Can't afford $5,000 ceremony"
					end
					return true
				end,
				-- CRITICAL FIX: Ensure spouse relationship exists
				onResolve = function(state)
					-- Convert partner to spouse
					if state.Relationships and state.Relationships.partner then
						state.Relationships.spouse = state.Relationships.partner
						state.Relationships.spouse.type = "spouse"
						state.Relationships.partner = nil
					elseif state.Relationships then
						for key, rel in pairs(state.Relationships) do
							if type(rel) == "table" and (rel.type == "romantic" or rel.type == "partner" or rel.type == "fiance") then
								rel.type = "spouse"
								state.Relationships.spouse = rel
								if key ~= "spouse" then state.Relationships[key] = nil end
								break
							end
						end
					end
					state.Flags = state.Flags or {}
					state.Flags.engaged = nil
					state.Flags.getting_married = nil
				end,
			},
			{
				text = "Big expensive wedding ($10,000)",
				effects = { Money = -10000, Happiness = 18 },
				setFlags = { married = true, has_partner = true, engaged = false, lavish_wedding = true },
				eligibility = function(state) return (state.Money or 0) >= 10000, "💸 Need $10,000 for big wedding" end,
				feedText = "💒 SPECTACULAR wedding! Everyone will remember it!",
				onResolve = function(state)
					if state.Relationships and state.Relationships.partner then
						state.Relationships.spouse = state.Relationships.partner
						state.Relationships.spouse.type = "spouse"
						state.Relationships.partner = nil
					elseif state.Relationships then
						for key, rel in pairs(state.Relationships) do
							if type(rel) == "table" and (rel.type == "romantic" or rel.type == "partner" or rel.type == "fiance") then
								rel.type = "spouse"
								state.Relationships.spouse = rel
								if key ~= "spouse" then state.Relationships[key] = nil end
								break
							end
						end
					end
					state.Flags.engaged = nil
					state.Flags.getting_married = nil
				end,
			},
			-- 👑 ROYALTY PREMIUM OPTION
			{
				text = "👑 [Royalty] Royal wedding extravaganza",
				effects = { Happiness = 25, Fame = 30 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 A ROYAL-STYLE WEDDING! Fit for a king!",
				setFlags = { married = true, has_partner = true, royal_wedding = true, engaged = false },
				-- CRITICAL FIX: Convert partner to spouse
				onResolve = function(state)
					if state.Relationships and state.Relationships.partner then
						state.Relationships.spouse = state.Relationships.partner
						state.Relationships.spouse.type = "spouse"
						state.Relationships.partner = nil
					elseif state.Relationships then
						for key, rel in pairs(state.Relationships) do
							if type(rel) == "table" and (rel.type == "romantic" or rel.type == "partner" or rel.type == "fiance") then
								rel.type = "spouse"
								state.Relationships.spouse = rel
								if key ~= "spouse" then state.Relationships[key] = nil end
								break
							end
						end
					end
					state.Flags = state.Flags or {}
					state.Flags.engaged = nil
					state.Flags.getting_married = nil
				end,
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] Televised celebrity wedding!",
				effects = { Happiness = 20, Fame = 25, Money = 50000 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Your wedding was on TV! Sponsors paid for everything!",
				setFlags = { married = true, has_partner = true, celebrity_wedding = true, engaged = false },
				-- CRITICAL FIX: Convert partner to spouse
				onResolve = function(state)
					if state.Relationships and state.Relationships.partner then
						state.Relationships.spouse = state.Relationships.partner
						state.Relationships.spouse.type = "spouse"
						state.Relationships.partner = nil
					elseif state.Relationships then
						for key, rel in pairs(state.Relationships) do
							if type(rel) == "table" and (rel.type == "romantic" or rel.type == "partner" or rel.type == "fiance") then
								rel.type = "spouse"
								state.Relationships.spouse = rel
								if key ~= "spouse" then state.Relationships[key] = nil end
								break
							end
						end
					end
					state.Flags = state.Flags or {}
					state.Flags.engaged = nil
					state.Flags.getting_married = nil
				end,
			},
			{
				text = "🦸 [Premium Power] A LEGENDARY wedding!",
				effects = { Happiness = 25, Fame = 10 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 Your wedding was LEGENDARY! During the vows, something INCREDIBLE happened that nobody can explain. The video has 10 MILLION views!",
				setFlags = { married = true, has_partner = true, superhero_wedding = true, engaged = false },
				onResolve = function(state)
					if state.Relationships and state.Relationships.partner then
						state.Relationships.spouse = state.Relationships.partner
						state.Relationships.spouse.type = "spouse"
						state.Relationships.partner = nil
					elseif state.Relationships then
						for key, rel in pairs(state.Relationships) do
							if type(rel) == "table" and (rel.type == "romantic" or rel.type == "partner" or rel.type == "fiance") then
								rel.type = "spouse"
								state.Relationships.spouse = rel
								if key ~= "spouse" then state.Relationships[key] = nil end
								break
							end
						end
					end
					state.Flags = state.Flags or {}
					state.Flags.engaged = nil
					state.Flags.getting_married = nil
				end,
			},
		},
	},
	{
		id = "premium_family_feud",
		title = "Family Drama",
		emoji = "👨‍👩‍👧‍👦",
		text = "There's major drama in your family. Two relatives are fighting and everyone is being forced to take sides.",
		question = "How do you handle the family feud?",
		minAge = 16, maxAge = 80,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		category = "family",
		tags = { "family", "drama", "conflict" },
		
		choices = {
			{
				text = "Try to mediate",
				effects = {},
				feedText = "Attempting to be the peacemaker...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random() + (smarts / 200)
					if roll > 0.6 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("👨‍👩‍👧‍👦 You helped them make up! Family healer!")
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("👨‍👩‍👧‍👦 Made it worse somehow. Both sides mad at you now.")
					end
				end,
			},
			{
				text = "Pick a side",
				effects = { Happiness = -5 },
				feedText = "You chose. Half the family isn't speaking to you now.",
			},
			{
				text = "Stay completely out of it",
				effects = { Happiness = 2 },
				feedText = "Not your circus, not your monkeys. Wise choice.",
			},
			-- 👑 ROYALTY PREMIUM OPTION
			-- CRITICAL FIX: Kid-friendly wording - "decree" is confusing
			{
				text = "👑 [Royalty] Order them to make peace",
				effects = { Happiness = 15 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 You're royalty! You told them to stop fighting and they had to listen!",
				setFlags = { royal_authority_used = true },
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Make everyone get along",
				effects = { Happiness = 20 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Everyone suddenly forgave each other. Magic!",
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- LIFE DECISION EVENTS - Major Choices
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_life_crossroads",
		title = "Life Crossroads",
		emoji = "🔀",
		text = "You're at a major crossroads in life. Everything could change based on your next move.",
		question = "Which path do you choose?",
		minAge = 25, maxAge = 50,
		baseChance = 0.25, -- CRITICAL FIX: Reduced from 0.4 to prevent spam
		cooldown = 15, -- CRITICAL FIX: Increased from 5 to prevent spam
		oneTime = true,
		maxOccurrences = 1, -- CRITICAL FIX: Ensure only once per life
		stage = STAGE,
		category = "milestone",
		tags = { "decision", "life_change", "important" },
		
		-- CRITICAL FIX: Block if already shown premium opportunities or chose a path
		blockedByFlags = { premium_opportunity_shown = true, is_royalty = true, in_mob = true, is_famous = true },
		
		choices = {
			{
				text = "Play it safe - focus on stability",
				effects = { Happiness = 5, Smarts = 2 },
				setFlags = { chose_stability = true },
				feedText = "Safe and steady. Nothing wrong with that!",
			},
			{
				text = "Take a BIG risk! 🎲",
				effects = {},
				feedText = "Rolling the dice on life...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.35 then
						state.Money = (state.Money or 0) + math.random(10000, 50000)
						safeModifyStat(state, "Happiness", 20)
						safeAddFeed(state, "🔀 THE RISK PAID OFF! Life changed!")
						ensureFlags(state)
						state.Flags.risk_taker_success = true
					else
						state.Money = math.max(0, (state.Money or 0) - math.random(1000, 5000))
						safeModifyStat(state, "Happiness", -5)
						safeAddFeed(state, "🔀 Didn't quite work out. Lesson learned.")
					end
				end,
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] Take the underground path",
				effects = { Money = 15000, Happiness = 5 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 You took the underground deal. Easy money! (+$15,000)",
				setFlags = { took_shady_deal = true, crime_connections = true },
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] Chase fame and fortune!",
				effects = { Fame = 20, Happiness = 15 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ You're going to be a STAR! Fame awaits!",
				setFlags = { fame_career = true, chose_fame_life = true },
			},
		-- 👑 ROYALTY PREMIUM OPTION
		-- CRITICAL FIX: This choice should only be available to players who ARE ALREADY royalty
		-- Buying the gamepass does NOT make you royalty - you must be born royal or marry into it
		{
			text = "👑 [Royalty] Embrace your royal duties",
			effects = { Fame = 15, Happiness = 10 },
			requiresGamepass = "ROYALTY",
			requiresFlags = { is_royalty = true }, -- CRITICAL: Must already BE royalty!
			gamepassEmoji = "👑",
			feedText = "👑 You've embraced your royal responsibilities!",
			setFlags = { royal_duties = true, embraced_royalty = true },
			onResolve = function(state)
				-- Only update royal state, don't CREATE it
				if state.RoyalState and state.RoyalState.isRoyal then
					state.RoyalState.dutiesCompleted = (state.RoyalState.dutiesCompleted or 0) + 1
				end
			end,
		},
		},
	},
	{
		id = "premium_mysterious_inheritance",
		title = "Mysterious Inheritance",
		emoji = "📜",
		text = "You've received a mysterious letter about an inheritance from a distant relative you never knew existed. There's a catch - you must choose how to claim it.",
		question = "What do you do?",
		minAge = 25, maxAge = 70,
		baseChance = 0.1,
		cooldown = 40,
		oneTime = true,
		stage = STAGE,
		category = "inheritance",
		tags = { "money", "mystery", "family" },
		
		choices = {
			{
				text = "Accept whatever it is",
				effects = {},
				feedText = "Opening the mystery box...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.30 then
						local amount = math.random(50000, 200000)
						state.Money = (state.Money or 0) + amount
						state:ModifyStat("Happiness", 20)
						state:AddFeed(string.format("📜 JACKPOT! Inherited $%d! Life changing!", amount))
					elseif roll < 0.55 then
						local amount = math.random(5000, 25000)
						state.Money = (state.Money or 0) + amount
						state:ModifyStat("Happiness", 10)
						state:AddFeed(string.format("📜 Nice! Inherited $%d!", amount))
					elseif roll < 0.80 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("📜 Inherited some family heirlooms. Sentimental value.")
						state.Flags = state.Flags or {}
						state.Flags.has_heirloom = true
					else
						state.Money = math.max(0, (state.Money or 0) - math.random(5000, 15000))
						state:ModifyStat("Happiness", -10)
						state:AddFeed("📜 Inherited... their debts. Great. Thanks, dead relative.")
					end
				end,
			},
			{
				text = "Investigate first",
				effects = { Smarts = 3 },
				feedText = "You hired a lawyer to investigate. Smart move.",
				onResolve = function(state)
					-- Safer outcome since you investigated
					local roll = math.random()
					if roll < 0.40 then
						local amount = math.random(20000, 80000)
						state.Money = (state.Money or 0) + amount - 2000 -- lawyer fees
						state:ModifyStat("Happiness", 12)
						state:AddFeed(string.format("📜 After lawyer fees, inherited $%d!", amount - 2000))
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("📜 Lawyer found issues. Avoided a scam. Worth the fee.")
					end
				end,
			},
			{
				text = "Reject it - sounds like a scam",
				effects = { Happiness = 2 },
				feedText = "Better safe than sorry. You declined.",
			},
			-- 👑 ROYALTY PREMIUM OPTION
			{
				text = "👑 [Royalty] Claim your royal lineage",
				effects = { Fame = 40, Money = 500000, Happiness = 25 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 The inheritance revealed royal ancestry in your bloodline! (+Fame, +Money)",
				setFlags = { discovered_royal_heritage = true, has_royal_blood = true },
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- DANGER & CONFLICT EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_mugged",
		title = "Robbery!",
		emoji = "🔪",
		text = "You're being robbed! Someone with a weapon demands your valuables.",
		question = "How do you respond?",
		minAge = 16, maxAge = 70,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		category = "crime",
		tags = { "danger", "crime", "robbery" },
		-- CRITICAL FIX: Can't be mugged on the street while in prison!
		blockedByFlags = { in_prison = true, incarcerated = true },
		
		choices = {
			{
				text = "Hand over everything",
				effects = { Happiness = -10, Health = 5 },
				feedText = "You gave them what they wanted. Alive is what matters.",
				onResolve = function(state)
					-- CRITICAL FIX: Ensure values are numbers for math.min
					local currentMoney = tonumber(state.Money) or 0
					local loss = math.min(currentMoney, math.random(100, 500))
					state.Money = currentMoney - loss
					state:AddFeed(string.format("🔪 Lost $%d but you're safe.", loss))
				end,
			},
			{
				text = "Try to run away",
				effects = {},
				feedText = "Running for your life...",
				onResolve = function(state)
					local health = (state.Stats and state.Stats.Health) or 50
					local roll = math.random() + (health / 200)
					if roll > 0.5 then
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Health", -5)
						state:AddFeed("🔪 Escaped! Heart pounding but safe!")
					else
						-- CRITICAL FIX: Ensure values are numbers for math.min
						local currentMoney = tonumber(state.Money) or 0
						local loss = math.min(currentMoney, math.random(200, 800))
						state.Money = currentMoney - loss
						state:ModifyStat("Health", -20)
						state:ModifyStat("Happiness", -15)
						state:AddFeed(string.format("🔪 Caught and beaten. Lost $%d and your pride.", loss))
					end
				end,
			},
			{
				text = "Fight back",
				effects = {},
				feedText = "Standing your ground...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.25 then
						state:ModifyStat("Happiness", 15)
						state:ModifyStat("Health", -10)
						state:AddFeed("🔪 You WON! Beat them off! Feeling invincible!")
						state.Flags = state.Flags or {}
						state.Flags.fought_off_robber = true
					elseif roll < 0.50 then
						state:ModifyStat("Health", -25)
						state:AddFeed("🔪 Survived but badly hurt. Was it worth it?")
					else
						-- CRITICAL FIX: Ensure values are numbers for math.min
						local currentMoney = tonumber(state.Money) or 0
						local loss = math.min(currentMoney, math.random(300, 1000))
						state.Money = currentMoney - loss
						state:ModifyStat("Health", -40)
						state:ModifyStat("Happiness", -20)
						state:AddFeed(string.format("🔪 Beaten badly. Lost $%d. Hospital bound.", loss))
						state.Flags = state.Flags or {}
						state.Flags.hospitalized = true
					end
				end,
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] Show them who they messed with",
				effects = { Happiness = 20 },
				requiresGamepass = "MAFIA",
				requiresFlags = { in_mob = true },
				gamepassEmoji = "🔫",
				feedText = "🔫 They saw your family tattoo and ran. Nobody robs the family.",
				onResolve = function(state)
					state.MobState = state.MobState or {}
					state.MobState.respect = (state.MobState.respect or 0) + 5
				end,
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Freeze time and walk away",
				effects = { Happiness = 15, Health = 10 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Time froze. You casually walked away untouched.",
			},
			{
				text = "🦸 [Premium Power] Something inside you SNAPS!",
				effects = { Happiness = 25, Health = 5 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 In the moment of danger, something AWAKENED inside you! The robber stumbled back in terror and fled!",
				setFlags = { near_death_experience = true, power_interest = true, traumatic_event = true },
			},
		},
	},
	{
		id = "premium_court_case",
		title = "Day in Court",
		emoji = "⚖️",
		text = "You're involved in a legal case. The outcome could significantly impact your life.",
		question = "How do you approach the case?",
		minAge = 18, maxAge = 80,
		baseChance = 0.45,
		cooldown = 3,
		stage = STAGE,
		category = "legal",
		tags = { "legal", "court", "law" },
		
		choices = {
			{
				text = "Hire an expensive lawyer ($5,000)",
				effects = { Money = -5000 },
				eligibility = function(state) return (state.Money or 0) >= 5000, "💸 Need $5,000 for lawyer" end,
				feedText = "Getting professional representation...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.70 then
						state:ModifyStat("Happiness", 15)
						state:AddFeed("⚖️ WON the case! Expensive lawyer was worth it!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("⚖️ Lost despite the expensive lawyer. System is broken.")
					end
				end,
			},
			{
				text = "Defend yourself (risky!)",
				effects = {},
				feedText = "Going to trial...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					if math.random() + (smarts / 200) > 0.6 then
						safeModifyStat(state, "Happiness", 15)
						safeAddFeed(state, "⚖️ WON the case! Not bad!")
					else
						safeModifyStat(state, "Happiness", -10)
						state.Money = math.max(0, (state.Money or 0) - math.random(2000, 8000))
						safeAddFeed(state, "⚖️ Lost the case. Expensive lesson.")
					end
				end,
			},
			{
				text = "Settle out of court ($2,000)",
				effects = { Money = -2000, Happiness = 5 },
				feedText = "Reached a settlement. Not ideal but it's over.",
				-- CRITICAL FIX: Add eligibility check for affordability
				eligibility = function(state)
					if (state.Money or 0) < 2000 then
						return false, "Can't afford $2,000 settlement"
					end
					return true
				end,
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] Have witnesses 'persuaded'",
				effects = { Happiness = 10 },
				requiresGamepass = "MAFIA",
				requiresFlags = { in_mob = true },
				gamepassEmoji = "🔫",
				feedText = "🔫 Witnesses mysteriously changed their testimony. Case dismissed.",
				onResolve = function(state)
					state.MobState = state.MobState or {}
					state.MobState.heat = (state.MobState.heat or 0) + 15
				end,
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Judge rules in your favor",
				effects = { Happiness = 20, Money = 10000 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Judge inexplicably ruled completely in your favor!",
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- SOCIAL STATUS EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_exclusive_party",
		title = "Exclusive Party Invite",
		emoji = "🎉",
		text = "You've been invited to an exclusive party with important people. This could be a networking goldmine.",
		question = "How do you approach the party?",
		minAge = 21, maxAge = 55,
		baseChance = 0.45,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		category = "social",
		tags = { "party", "networking", "social" },
		
		choices = {
			{
				text = "Network strategically",
				effects = { Happiness = 5, Smarts = 3 },
				setFlags = { well_connected = true },
				feedText = "Made some valuable connections!",
			},
			{
				text = "Just enjoy the party",
				effects = { Happiness = 10, Health = -2 },
				feedText = "Had a great time! No regrets.",
			},
			{
				text = "Feel out of place and leave early",
				effects = { Happiness = -5 },
				feedText = "Not your scene. Left before dessert.",
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] Become the star of the party!",
				effects = { Happiness = 15, Fame = 10 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ You were the TALK of the party! Everyone wants to know you now!",
				setFlags = { party_star = true, social_elite = true },
			},
			-- 👑 ROYALTY PREMIUM OPTION
			{
				text = "👑 [Royalty] Arrive fashionably late as royalty",
				effects = { Happiness = 20, Fame = 15 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 Your royal presence made it THE event of the season!",
			},
			{
				text = "🦸 [Premium Power] Make a GRAND entrance!",
				effects = { Happiness = 18, Fame = 8 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 You walked in and the room went SILENT. People couldn't stop staring. There's something about you that screams POWERFUL!",
				setFlags = { mysterious_presence = true, power_interest = true },
			},
		},
	},
	{
		id = "premium_business_opportunity",
		title = "Business Opportunity",
		emoji = "💼",
		text = "Someone approaches you with a business opportunity. It sounds promising but risky.",
		question = "Do you invest?",
		minAge = 25, maxAge = 60,
		baseChance = 0.455,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		category = "finance",
		tags = { "business", "investment", "opportunity" },
		
		eligibility = function(state)
			local money = state.Money or 0
			if money < 1000 then
				return false, "💸 You need at least $1,000 to see this opportunity"
			end
			return true
		end,
		
		choices = {
			{
				text = "Invest small amount ($1,000)",
				effects = {},
				feedText = "Small investment, small risk...",
				-- CRITICAL FIX: Add eligibility check for affordability
				eligibility = function(state)
					if (state.Money or 0) < 1000 then
						return false, "Need at least $1,000 to invest"
					end
					return true
				end,
				onResolve = function(state)
					-- CRITICAL FIX: Prevent negative money
					state.Money = math.max(0, (state.Money or 0) - 1000)
					local roll = math.random()
					if roll < 0.35 then
						local profit = math.random(2000, 5000)
						state.Money = (state.Money or 0) + profit
						state:ModifyStat("Happiness", 10)
						state:AddFeed(string.format("💼 Investment paid off! Made $%d profit!", profit - 1000))
					elseif roll < 0.65 then
						state.Money = (state.Money or 0) + 1200
						state:ModifyStat("Happiness", 3)
						state:AddFeed("💼 Small profit. Better than nothing!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("💼 Lost the investment. Expensive lesson.")
					end
				end,
			},
			{
				text = "Go all in",
				effects = {},
				feedText = "High risk, high reward...",
				-- CRITICAL FIX: Add eligibility check - need some money to go all in
				eligibility = function(state)
					if (state.Money or 0) < 100 then
						return false, "Need some money to invest"
					end
					return true
				end,
				onResolve = function(state)
					local investment = math.floor((state.Money or 0) * 0.8)
					-- CRITICAL FIX: Prevent negative money
					state.Money = math.max(0, (state.Money or 0) - investment)
					local roll = math.random()
					if roll < 0.25 then
						local multiplier = math.random(3, 10)
						local profit = investment * multiplier
						state.Money = (state.Money or 0) + profit
						state:ModifyStat("Happiness", 25)
						state:AddFeed(string.format("💼 MASSIVE SUCCESS! Turned into $%d!", profit))
						state.Flags = state.Flags or {}
						state.Flags.successful_investor = true
					elseif roll < 0.45 then
						state.Money = (state.Money or 0) + investment * 2
						state:ModifyStat("Happiness", 12)
						state:AddFeed("💼 Doubled your money! Great bet!")
					else
						state:ModifyStat("Happiness", -20)
						state:AddFeed("💼 Lost almost everything. Devastating.")
					end
				end,
			},
			{
				text = "Decline politely",
				effects = { Happiness = 2 },
				feedText = "You passed. Maybe smart, maybe missed out.",
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] Make it a 'family' investment",
				effects = { Money = 10000, Happiness = 10 },
				requiresGamepass = "MAFIA",
				requiresFlags = { in_mob = true },
				gamepassEmoji = "🔫",
				feedText = "🔫 The family's 'investment' always pays off. No questions asked.",
				onResolve = function(state)
					state.MobState = state.MobState or {}
					state.MobState.heat = (state.MobState.heat or 0) + 10
				end,
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Guarantee it succeeds",
				effects = { Money = 50000, Happiness = 20 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Investment success was guaranteed!",
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- YOUNG PERSON EVENTS (Teen Focus)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_teen_future",
		title = "Thinking About the Future",
		emoji = "🎯",
		text = "You're thinking about what you want to do with your life. Adults keep asking about your plans.",
		question = "What's your dream?",
		minAge = 15, maxAge = 18,
		baseChance = 0.4,
		cooldown = 3,
		stage = "teen",
		category = "teen",
		tags = { "future", "dreams", "career" },
		
		choices = {
			{
				text = "I want a stable, normal job",
				effects = { Smarts = 3, Happiness = 2 },
				setFlags = { practical_dreams = true },
				feedText = "Practical goals. Nothing wrong with that!",
			},
			{
				text = "I'm going to be rich",
				effects = { Happiness = 5 },
				setFlags = { ambitious_teen = true },
				feedText = "Big dreams! Hope you achieve them!",
			},
			{
				text = "I have no idea",
				effects = { Happiness = -2 },
				feedText = "Join the club. Most people don't know either.",
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] I'm going to be FAMOUS!",
				effects = { Happiness = 10, Fame = 5 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ With Celebrity access, fame is within reach!",
				setFlags = { fame_dreams = true, future_star = true },
			},
			-- 👑 ROYALTY PREMIUM OPTION
			{
				text = "👑 [Royalty] I was born for greatness",
				effects = { Happiness = 8, Fame = 3 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 Perhaps royalty runs in your blood...",
				setFlags = { royal_aspirations = true },
			},
			{
				text = "🦸 [Premium Power] Unlock my TRUE potential!",
				effects = { Happiness = 12 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 You can't stop thinking about it. What if you could FLY? What if you were INVINCIBLE? What if those dreams were actually... real?",
				setFlags = { superhero_dreams = true, power_interest = true },
			},
		},
	},
	{
		id = "premium_school_bully",
		title = "Bully Trouble",
		emoji = "😠",
		text = "Someone at school has been bullying you. Today they pushed you too far.",
		question = "How do you handle the bully?",
		minAge = 10, maxAge = 17,
		baseChance = 0.555,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "teen",
		category = "teen",
		tags = { "bully", "school", "conflict" },
		
		choices = {
			{
				text = "Tell a teacher or parent",
				effects = { Happiness = 3, Smarts = 2 },
				feedText = "The adults handled it. Bully got in trouble.",
			},
			{
				text = "Stand up to them!",
				effects = {},
				feedText = "Confronting the bully...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					if math.random() + (smarts / 200) > 0.5 then
						safeModifyStat(state, "Happiness", 10)
						ensureFlags(state)
						state.Flags.stood_up_to_bully = true
						safeAddFeed(state, "😠 They backed down! Respect!")
					else
						safeModifyStat(state, "Happiness", -8)
						safeModifyStat(state, "Health", -10)
						safeAddFeed(state, "😠 Got roughed up. Ouch.")
					end
				end,
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] Family connections help",
				effects = { Happiness = 15 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 Your 'uncle' had a word with the bully's parents. Problem solved.",
				setFlags = { mob_protected = true },
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Make them leave you alone",
				effects = { Happiness = 15 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Bully suddenly decided to be nice. Weird!",
			},
			-- 🦸 SUPERHERO PREMIUM OPTION
			{
				text = "🦸 [Premium Power] Something SNAPS inside you!",
				effects = { Happiness = 20 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 You felt a SURGE of energy! The bully's eyes went wide and they backed away fast. What just happened?!",
				setFlags = { bully_power_awakening = true, power_interest = true },
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- ADDITIONAL EXPANDED EVENTS - More Variety
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_lottery_jackpot",
		title = "Lottery Dreams",
		emoji = "🎰",
		text = "You bought a lottery ticket on a whim. The jackpot is huge this week!",
		question = "Check your numbers?",
		minAge = 18, maxAge = 90,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		category = "luck",
		tags = { "money", "luck", "gambling" },
		
		choices = {
			{
				text = "Check the numbers",
				effects = {},
				feedText = "Checking the winning numbers...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.01 then -- 1% jackpot
						local jackpot = math.random(100000, 1000000)
						state.Money = (state.Money or 0) + jackpot
						state:ModifyStat("Happiness", 50)
						state:AddFeed(string.format("🎰 JACKPOT!!! You won $%d!!! LIFE CHANGING!", jackpot))
						state.Flags = state.Flags or {}
						state.Flags.lottery_winner = true
					elseif roll < 0.10 then -- 9% small win
						local win = math.random(100, 1000)
						state.Money = (state.Money or 0) + win
						state:ModifyStat("Happiness", 10)
						state:AddFeed(string.format("🎰 Won $%d! Not bad!", win))
					else -- 90% nothing
						state:ModifyStat("Happiness", -2)
						state:AddFeed("🎰 No luck this time. That's gambling!")
					end
				end,
			},
			{
				text = "Give the ticket away",
				effects = { Happiness = 2 },
				feedText = "You gave the ticket to someone else. Maybe they'll win!",
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Win the jackpot",
				effects = { Money = 500000, Happiness = 50 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! You won $500,000! Numbers matched perfectly!",
				setFlags = { lottery_winner = true },
			},
		},
	},
	{
		id = "premium_job_interview",
		title = "Big Job Interview",
		emoji = "💼",
		text = "You have an interview for your dream job. This could change everything!",
		question = "How do you prepare?",
		minAge = 18, maxAge = 60,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased cooldown - don't spam job interviews
		maxOccurrences = 5, -- CRITICAL FIX: Limit total occurrences
		stage = STAGE,
		category = "career",
		tags = { "job", "interview", "career" },
		-- CRITICAL FIX: Job interview should only fire if player is unemployed
		-- or has been in a low-paying job for a while
		blockedByFlags = { in_prison = true, homeless = true },
		eligibility = function(state)
			local hasJob = state.CurrentJob ~= nil
			local flags = state.Flags or {}
			
			-- If unemployed, eligible (great use case!)
			if not hasJob then
				return true
			end
			
			-- If employed but at a low-paying/entry-level job for 2+ years, eligible
			local yearsAtJob = state.CurrentJob and state.CurrentJob.yearsAtJob or 0
			local salary = state.CurrentJob and state.CurrentJob.salary or 0
			
			-- Low-paying job AND been there a while = looking for upgrade
			if salary < 40000 and yearsAtJob >= 2 then
				return true
			end
			
			-- Stuck in same job for 5+ years = career change opportunity
			if yearsAtJob >= 5 then
				return true
			end
			
			-- Has "looking_for_job" flag
			if flags.looking_for_job or flags.job_hunting or flags.career_change then
				return true
			end
			
			-- Otherwise, don't show random job interviews to people with good jobs
			return false
		end,
		
		choices = {
			{
				text = "Prepare extensively",
				effects = {},
				feedText = "Research, practice, dress sharp...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random() + (smarts / 200)
					if roll > 0.5 then
						state:ModifyStat("Happiness", 15)
						local jobPool = {
							{ id = "office_assistant", name = "Office Assistant", company = "Business Solutions Inc.", salary = 35000, category = "office" },
							{ id = "retail", name = "Retail Associate", company = "MegaMart", salary = 26000, category = "entry" },
							{ id = "receptionist", name = "Receptionist", company = "Corporate Office", salary = 32000, category = "office" },
							{ id = "customer_service", name = "Customer Service Rep", company = "CallCenter Pro", salary = 30000, category = "service" },
							{ id = "data_entry", name = "Data Entry Clerk", company = "DataWorks", salary = 33000, category = "office" },
							{ id = "warehouse", name = "Warehouse Associate", company = "QuickShip Logistics", salary = 28000, category = "entry" },
							{ id = "bank_teller", name = "Bank Teller", company = "First National Bank", salary = 34000, category = "finance" },
							{ id = "sales_associate", name = "Sales Associate", company = "TechMart", salary = 31000, category = "entry" },
						}
						local job = jobPool[math.random(1, #jobPool)]
						if smarts >= 70 then
							local betterJobs = {
								{ id = "junior_analyst", name = "Junior Analyst", company = "Data Insights Corp", salary = 45000, category = "office" },
								{ id = "marketing_assistant", name = "Marketing Assistant", company = "BrandWave Agency", salary = 42000, category = "office" },
								{ id = "junior_developer", name = "Junior Developer", company = "TechStartup Inc.", salary = 55000, category = "tech" },
							}
							job = betterJobs[math.random(1, #betterJobs)]
						end
						state.CurrentJob = { id = job.id, name = job.name, title = job.name, company = job.company, salary = job.salary, category = job.category }
						state.Flags = state.Flags or {}
						state.Flags.employed = true
						state.Flags.has_job = true
						state.Flags.recently_hired = true
						state.Flags.got_first_real_job = true
						state.CareerInfo = state.CareerInfo or {}
						state.CareerInfo.yearsAtJob = 0
						state.CareerInfo.performance = 50
						state:AddFeed(string.format("💼 HIRED as %s at %s! Salary: $%s/year!", job.name, job.company, tostring(job.salary)))
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("💼 Didn't get it. They went with someone else.")
					end
				end,
			},
			{
				text = "Wing it",
				effects = {},
				feedText = "How hard can it be?",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.25 then
						state:ModifyStat("Happiness", 12)
						local job = { id = "retail", name = "Retail Associate", company = "QuickMart", salary = 25000, category = "entry" }
						state.CurrentJob = { id = job.id, name = job.name, title = job.name, company = job.company, salary = job.salary, category = job.category }
						state.Flags = state.Flags or {}
						state.Flags.employed = true
						state.Flags.has_job = true
						state.Flags.recently_hired = true
						state.Flags.got_first_real_job = true
						state.CareerInfo = state.CareerInfo or {}
						state.CareerInfo.yearsAtJob = 0
						state.CareerInfo.performance = 50
						state:AddFeed(string.format("💼 Somehow got the job at %s! Natural talent!", job.company))
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("💼 Should've prepared. Complete disaster.")
					end
				end,
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] Use your fame to get hired!",
				effects = { Happiness = 15 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Your celebrity status impressed them! Hired on the spot!",
				setFlags = { recently_hired = true, employed = true, has_job = true, got_first_real_job = true },
				onResolve = function(state)
					local job = { id = "marketing_assistant", name = "Marketing Assistant", company = "StarBrand Agency", salary = 45000, category = "office" }
					state.CurrentJob = { id = job.id, name = job.name, title = job.name, company = job.company, salary = job.salary, category = job.category }
					state.CareerInfo = state.CareerInfo or {}
					state.CareerInfo.yearsAtJob = 0
					state.CareerInfo.performance = 60
				end,
			},
			-- 🔫 MAFIA PREMIUM OPTION
			{
				text = "🔫 [Mafia] The family has connections",
				effects = { Happiness = 12 },
				requiresGamepass = "MAFIA",
				requiresFlags = { in_mob = true },
				gamepassEmoji = "🔫",
				feedText = "🔫 The family made some calls. You're hired.",
				setFlags = { recently_hired = true, employed = true, has_job = true, got_first_real_job = true },
				onResolve = function(state)
					local job = { id = "warehouse", name = "Warehouse Manager", company = "Import Solutions LLC", salary = 38000, category = "entry" }
					state.CurrentJob = { id = job.id, name = job.name, title = job.name, company = job.company, salary = job.salary, category = job.category }
					state.CareerInfo = state.CareerInfo or {}
					state.CareerInfo.yearsAtJob = 0
					state.CareerInfo.performance = 55
				end,
			},
		},
	},
	{
		id = "premium_health_checkup",
		title = "Annual Checkup",
		emoji = "🏥",
		text = "Time for your annual health checkup. The doctor has some news.",
		question = "What did they find?",
		minAge = 30, maxAge = 90,
		baseChance = 0.555,
		cooldown = 3,
		stage = STAGE,
		category = "health",
		tags = { "health", "doctor", "medical" },
		
		choices = {
			{
				text = "Get the results",
				effects = {},
				feedText = "The doctor reviews your results...",
				onResolve = function(state)
					local health = (state.Stats and state.Stats.Health) or 50
					local roll = math.random()
					if roll < 0.60 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏥 All clear! You're healthy!")
					elseif roll < 0.85 then
						state:ModifyStat("Health", -5)
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏥 Some concerns. Doctor recommends lifestyle changes.")
					else
						state:ModifyStat("Health", -15)
						state:ModifyStat("Happiness", -15)
						state:AddFeed("🏥 Bad news. You need treatment.")
						state.Flags = state.Flags or {}
						state.Flags.needs_treatment = true
					end
				end,
			},
			{
				text = "Skip the checkup",
				effects = { Happiness = 2 },
				feedText = "You rescheduled. Ignorance is bliss... right?",
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				text = "⚡ [God Mode] Perfect health guaranteed",
				effects = { Health = 30, Happiness = 15 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Doctor says you're in perfect health! Peak condition!",
			},
		},
	},
	{
		id = "premium_inheritance_discovery",
		title = "Hidden Treasure",
		emoji = "🗝️",
		text = "While cleaning out your late relative's house, you find a hidden safe!",
		question = "What's inside?",
		minAge = 20, maxAge = 80,
		baseChance = 0.08,
		cooldown = 5,
		oneTime = true,
		stage = STAGE,
		category = "inheritance",
		tags = { "money", "discovery", "family" },
		
		choices = {
			{
				text = "Open the safe",
				effects = {},
				feedText = "The combination works...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.25 then
						local cash = math.random(50000, 200000)
						state.Money = (state.Money or 0) + cash
						state:ModifyStat("Happiness", 30)
						state:AddFeed(string.format("🗝️ TREASURE! Found $%d in cash! Incredible!", cash))
					elseif roll < 0.50 then
						local cash = math.random(5000, 25000)
						state.Money = (state.Money or 0) + cash
						state:ModifyStat("Happiness", 15)
						state:AddFeed(string.format("🗝️ Nice! Found $%d and some jewelry!", cash))
					elseif roll < 0.75 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🗝️ Old family photos and letters. Priceless memories.")
						state.Flags = state.Flags or {}
						state.Flags.has_heirloom = true
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🗝️ Empty. Someone got here first.")
					end
				end,
			},
			{
				text = "Leave it sealed",
				effects = { Happiness = -2 },
				feedText = "Some mysteries are best left unsolved.",
			},
			-- 👑 ROYALTY PREMIUM OPTION
			{
				text = "👑 [Royalty] Royal heirlooms revealed",
				effects = { Money = 500000, Fame = 20, Happiness = 25 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 Royal artifacts! Worth a fortune and proves your noble lineage!",
				setFlags = { discovered_royal_heritage = true },
			},
		},
	},
	{
		id = "premium_friendship_test",
		title = "Friendship Tested",
		emoji = "🤝",
		text = "Your best friend needs a big favor. They're asking for $5,000 to help with an emergency.",
		question = "What do you do?",
		minAge = 18, maxAge = 70,
		baseChance = 0.45,
		cooldown = 3,
		stage = STAGE,
		category = "relationships",
		tags = { "friend", "money", "loyalty" },
		
		eligibility = function(state)
			local money = state.Money or 0
			if money < 1000 then
				return false, "💸 You don't have enough money to help"
			end
			return true
		end,
		
		choices = {
			{
				text = "Loan them $5,000",
				effects = { Money = -5000 },
				eligibility = function(state) return (state.Money or 0) >= 5000, "💸 Need $5,000 to lend" end,
				feedText = "🤝 Helping a friend in need...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.60 then
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🤝 They paid you back! True friend!")
						state.Money = (state.Money or 0) + 5000
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🤝 Never saw that money again. Lesson learned.")
					end
				end,
			},
			{
				text = "Give them $1,000",
				effects = { Money = -1000, Happiness = 3 },
				eligibility = function(state) return (state.Money or 0) >= 1000, "💸 Need $1,000 to give" end,
				feedText = "🤝 You gave $1,000. They appreciated it.",
			},
			{
				text = "Say no",
				effects = { Happiness = -5 },
				feedText = "You can't help right now. They understood... sort of.",
			},
			-- ⚡ GOD MODE PREMIUM OPTION
			{
				-- CRITICAL FIX: Show price!
				text = "⚡ [God Mode] Give generously ($5,000)",
				effects = { Money = -5000, Happiness = 20 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Your generosity changed their life! They'll always remember.",
				setFlags = { generous_friend = true },
				eligibility = function(state) return (state.Money or 0) >= 5000, "💸 Need $5,000 to give" end,
			},
		},
	},
	{
		id = "premium_public_speech",
		title = "Public Speaking",
		emoji = "🎤",
		text = "You've been asked to give a speech at a major event. Hundreds will be watching.",
		question = "How do you handle it?",
		minAge = 20, maxAge = 70,
		baseChance = 0.45,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		category = "social",
		tags = { "public", "speech", "confidence" },
		
		choices = {
			{
				text = "Practice and nail it",
				effects = {},
				feedText = "Standing at the podium...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random() + (smarts / 200)
					if roll > 0.5 then
						state:ModifyStat("Happiness", 15)
						state.Fame = math.min(100, (state.Fame or 0) + 5) -- CRITICAL FIX: Cap fame at 100
						state:AddFeed("🎤 STANDING OVATION! You crushed it!")
						state.Flags = state.Flags or {}
						state.Flags.great_speaker = true
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🎤 Some stumbles but got through it. Not terrible.")
					end
				end,
			},
			{
				text = "Decline the invitation",
				effects = { Happiness = -3 },
				feedText = "Public speaking isn't for everyone.",
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] Deliver a legendary speech!",
				effects = { Happiness = 20, Fame = 15 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Your celebrity charisma made it unforgettable! Trending!",
				setFlags = { legendary_speaker = true, viral_speech = true },
			},
			-- 👑 ROYALTY PREMIUM OPTION
			{
				text = "👑 [Royalty] Deliver a royal address",
				effects = { Happiness = 18, Fame = 20 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 Your royal address moved the nation. Historic moment!",
			},
			-- 🦸 SUPERHERO PREMIUM OPTION
			{
				text = "🦸 [Premium Power] Reveal yourself to the WORLD!",
				effects = { Happiness = 25, Fame = 15 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 You stepped up and showed the crowd something IMPOSSIBLE. Jaws dropped. Phones came out. The video went VIRAL. The world knows you exist now!",
				setFlags = { public_reveal = true, power_interest = true },
			},
		},
	},
	{
		id = "premium_romantic_gesture",
		title = "Grand Romantic Gesture",
		emoji = "💕",
		text = "You want to do something special for your partner. Time for a grand gesture!",
		question = "What do you plan?",
		minAge = 18, maxAge = 70,
		baseChance = 0.455,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		category = "relationships",
		tags = { "romance", "love", "partner" },
		
		eligibility = function(state)
			return state.Flags and (state.Flags.has_partner or state.Flags.married)
		end,
		
		choices = {
			{
				text = "Surprise dinner date ($200)",
				effects = { Money = -200, Happiness = 12 },
				feedText = "💕 The surprise dinner was perfect! Your partner loved it!",
				eligibility = function(state) return (state.Money or 0) >= 200, "Need $200" end,
			},
			{
				text = "Write a heartfelt letter (free!)",
				effects = { Happiness = 8 },
				feedText = "💕 Words from the heart. Your partner was moved to tears.",
			},
			{
				text = "Plan an epic trip ($3,000)",
				effects = { Money = -3000, Happiness = 20 },
				feedText = "💕 The trip was AMAZING! Memories for a lifetime!",
				eligibility = function(state) return (state.Money or 0) >= 3000, "Need $3,000" end,
			},
			-- ⭐ CELEBRITY PREMIUM OPTION
			{
				text = "⭐ [Celebrity] Televised romantic gesture!",
				effects = { Happiness = 30, Fame = 20, Money = 10000 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Your romantic gesture went viral! Sponsors paid for everything!",
			},
			-- 👑 ROYALTY PREMIUM OPTION
			{
				text = "👑 [Royalty] Royal ball in their honor",
				effects = { Happiness = 25, Fame = 15 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 A royal ball! The kingdom celebrated your love!",
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Early-Game Gamepass Opportunities
	-- User complaint: "ONLY TIMES THEY CAN PURCHASE GAMEPASSES IS IN BEGINNING OF LIFE"
	-- These events appear during childhood/teen years to show premium options
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_dream_big",
		title = "Dream Big",
		emoji = "✨",
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #DREAMBIG-1: Added textVariants to prevent "always saying same thing"
		-- User complaint: "its spamming that dream big card every time i hit age 9"
		-- CRITICAL FIX #DREAMBIG-2: Changed minAge from 8 to 10 for better timing
		-- CRITICAL FIX #DREAMBIG-3: ALL choices now set dream_big_complete flag to GUARANTEE once-per-life
		-- CRITICAL FIX #DREAMBIG-4: Reduced baseChance from 0.85 to 0.65
		-- ═══════════════════════════════════════════════════════════════════════════════
		textVariants = {
			"You're lying on your bed, staring at the ceiling, thinking about your future. What will you become?",
			"While looking at the clouds, you imagine what your life could be like when you grow up.",
			"Your teacher asks everyone to write about their dreams. You start to really think about it...",
			"A career day at school has you thinking about all the possibilities in life.",
			"You just watched a movie that made you imagine an exciting future. What path calls to you?",
			"{{PARENT_NAME}} asks what you want to be when you grow up. It's a good question...",
			"While playing with friends, you all talk about your dreams for the future.",
			"A famous person came to your school! It got you thinking about what you could achieve.",
		},
		questionVariants = {
			"What do you dream about?",
			"What future do you imagine?",
			"What kind of life do you want?",
			"Which dream feels most real to you?",
		},
		text = "You're daydreaming about what you want to be when you grow up. The possibilities seem endless!",
		question = "What do you dream about?",
		minAge = 10, maxAge = 15,  -- CHANGED: Was 8-14, now 10-15 for better story timing
		baseChance = 0.65,         -- CHANGED: Was 0.85, reduced to prevent spam
		cooldown = 99,             -- CHANGED: Was 5, now 99 to effectively make it once-per-life
		oneTime = true,
		stage = "childhood",
		category = "dream",
		tags = { "dream", "aspiration", "early" },
		
		-- CRITICAL FIX: Block if player already saw this event OR made a premium wish
		blockedByFlags = { dream_big_complete = true, primary_wish_type = true },
		
		-- CRITICAL FIX: This onResolve runs BEFORE choices, sets the blocking flag no matter what
		onEventStart = function(state)
			state.Flags = state.Flags or {}
			state.Flags.dream_big_complete = true  -- Flag that this event was shown
		end,
		
		choices = {
			{
				text = "💰 Being rich and successful!",
				effects = { Happiness = 5, Smarts = 2 },
				setFlags = { dreams_of_fame = true, dreams_of_adventure = true, dream_big_complete = true },
				feedText = "You dream of mansions, fast cars, and the good life!",
			},
			{
				text = "❤️ Helping people and making a difference!",
				effects = { Happiness = 8, Health = 2 },
				setFlags = { dreams_of_helping = true, dreams_of_science = true, dream_big_complete = true },
				feedText = "You want to change the world for the better!",
			},
			{
				text = "⭐ [Celebrity] Be a famous superstar!",
				effects = { Happiness = 15, Fame = 5 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ You're destined for STARDOM! The spotlight awaits!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.star_dreamer = true
					state.Flags.fame_destiny = true
					state.Flags.fame_wish = true
					state.Flags.primary_wish_type = "celebrity"
					state.Flags.dream_big_complete = true
					-- Clear conflicting wishes
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.power_wish = nil
					state.Flags.fascinated_by_power = nil
				end,
			},
			{
				text = "🔫 [Mafia] Running the underground...",
				effects = { Happiness = 10 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 You're fascinated by crime movies and gangster stories...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.mob_fascination = true
					state.Flags.power_wish = true
					state.Flags.primary_wish_type = "mafia"
					state.Flags.dream_big_complete = true
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
				end,
			},
			{
				text = "👑 [Royalty] Living like a king or queen!",
				effects = { Happiness = 10, Looks = 2 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 You imagine palaces, crowns, and royal balls!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.royal_fantasies = true
					state.Flags.palace_wish = true
					state.Flags.primary_wish_type = "royalty"
					state.Flags.dream_big_complete = true
					state.Flags.power_wish = nil
					state.Flags.fascinated_by_power = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
				end,
			},
			{
				text = "🦸 [Premium Power] Unleash hidden power!",
				effects = { Happiness = 15, Health = 3 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 You dream of flying, super strength, saving the world - or ruling it! Something tells you this dream might actually come TRUE...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.superhero_dreams = true
					state.Flags.power_interest = true
					state.Flags.pursuing_powers = true
					state.Flags.superhero_path_started = true
					state.Flags.superhero_aspirant = true
					state.Flags.primary_wish_type = "superhero"
					state.Flags.dream_big_complete = true
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
					state.Paths = state.Paths or {}
					if not state.Paths.active or state.Paths.active == "" then
						state.Paths.active = "superhero"
						state.Paths.superhero = 0
					end
					state.ActivePath = state.ActivePath or "superhero"
				end,
			},
		},
	},
	{
		id = "premium_turning_point",
		title = "Turning Point",
		emoji = "🛤️",
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #TURNPOINT-1: Added textVariants for variety
		-- CRITICAL FIX #TURNPOINT-2: ALL choices set turning_point_complete flag
		-- CRITICAL FIX #TURNPOINT-3: Block if dream_big already set a premium path
		-- ═══════════════════════════════════════════════════════════════════════════════
		textVariants = {
			"You feel like you're at a turning point in your young life. Different paths are opening up before you.",
			"High school is almost over. The real world is calling, and you have decisions to make.",
			"You wake up one day realizing you're not a kid anymore. What kind of person will you become?",
			"Your friends are all making plans for the future. It's time to think about yours.",
			"Senior year is a strange time. You're excited but scared about what comes next.",
			"Looking at college brochures, job listings, and life ahead, you feel the weight of choice.",
			"Everyone keeps asking what your plans are. Time to really think about it.",
			"As your teen years wind down, you sense that the path you choose now matters.",
		},
		questionVariants = {
			"Which direction calls to you?",
			"What path will you take?",
			"How will you shape your future?",
			"What's your next move?",
		},
		text = "You feel like you're at a turning point in your young life. Different paths are opening up before you.",
		question = "Which direction calls to you?",
		minAge = 16, maxAge = 19,
		baseChance = 0.60,  -- CHANGED: Was 0.8, reduced
		cooldown = 99,      -- CHANGED: Was 5, effectively once-per-life
		oneTime = true,
		stage = "teen",
		category = "milestone",
		tags = { "decision", "youth", "turning_point" },
		
		-- CRITICAL FIX: Block if already completed
		blockedByFlags = { turning_point_complete = true },
		
		choices = {
			{
				text = "📚 Focus on school and self-improvement",
				effects = { Smarts = 5, Health = 3, Happiness = 3 },
				setFlags = { studious_teen = true, self_improver = true, turning_point_complete = true },
				feedText = "You buckle down - studying, working out, becoming your best self!",
			},
			{
				text = "💵 Get a job and start earning!",
				effects = { Money = 1500, Happiness = 8 },
				setFlags = { young_earner = true, turning_point_complete = true, has_part_time_job = true },
				feedText = "First paycheck feels AMAZING! You're making your own money!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.employed = true
					state.Flags.has_part_time_job = true
					state.Flags.first_job = true
					state.CurrentJob = state.CurrentJob or {
						id = "part_time_retail",
						name = "Retail Associate (Part-Time)",
						category = "service",
						salary = 15000,
						isPartTime = true,
						yearsInJob = 0,
					}
				end,
			},
			-- GAMEPASS OPTIONS
			{
				text = "⭐ [Celebrity] Chase your dreams of fame!",
				effects = { Fame = 10, Happiness = 15 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				setFlags = { young_star = true, fame_path = true, turning_point_complete = true },
				feedText = "⭐ You start building your personal brand. The fame journey begins!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.primary_wish_type = state.Flags.primary_wish_type or "celebrity"
					state.Flags.turning_point_complete = true
				end,
			},
		{
			text = "🔫 [Mafia] Ditch school and join the streets",
			effects = { Money = 5000, Happiness = 5 },
			requiresGamepass = "MAFIA",
			gamepassEmoji = "🔫",
			setFlags = { early_mob_contact = true, turning_point_complete = true },
			feedText = "🔫 School's out - permanently. You're running with a different crowd now.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.primary_wish_type = state.Flags.primary_wish_type or "mafia"
					state.Flags.turning_point_complete = true
				end,
			},
			{
				text = "🦸 [Premium Power] Something inside you is WAKING UP!",
				effects = { Happiness = 15, Health = 5 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				setFlags = { power_awakening_teen = true, turning_point_complete = true },
				feedText = "🦸 You've been feeling strange lately. Stronger. Faster. Different. Something is CHANGING inside you. Hero or villain - YOUR choice!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.primary_wish_type = state.Flags.primary_wish_type or "superhero"
					state.Flags.power_interest = true
					state.Flags.pursuing_powers = true
					state.Flags.superhero_path_started = true
					state.Flags.superhero_aspirant = true
					state.Flags.turning_point_complete = true
					state.Paths = state.Paths or {}
					if not state.Paths.active or state.Paths.active == "" then
						state.Paths.active = "superhero"
						state.Paths.superhero = 0
					end
					state.ActivePath = state.ActivePath or "superhero"
				end,
			},
		},
	},
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Premium opportunity events now track when shown to prevent spam
	-- Also reduced base chance and increased cooldown significantly
	-- CRITICAL FIX #2: This event should NOT show if player already made a childhood wish
	-- The childhood wish events are the proper way to enter premium paths
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_special_opportunity",
		title = "Life-Changing Opportunity",
		emoji = "🌟",
		text = "Something unusual is happening! You've caught the attention of some important people, and there's an opportunity to change your life's direction completely.",
		question = "What do you do with this opportunity?",
		minAge = 20, maxAge = 28,
		baseChance = 0.25, -- CRITICAL FIX: Further reduced to prevent spam
		cooldown = 30, -- CRITICAL FIX: Further increased
		oneTime = true,
		maxOccurrences = 1, -- CRITICAL FIX: Ensure it only happens once per life
		stage = "adult",
		category = "opportunity",
		tags = { "opportunity", "special", "life_changing" },
		
		-- CRITICAL FIX: Block if player already chose ANY premium path via childhood wish
		-- Also block if they're already in a premium state
		blockedByFlags = { 
			is_royalty = true, 
			in_mob = true, 
			is_famous = true, 
			celebrity = true, 
			premium_opportunity_shown = true,
			primary_wish_type = true, -- CRITICAL: Block if ANY childhood wish was made!
			dating_royalty = true,
			fame_career = true,
		},
		
		choices = {
			{
				text = "Play it safe - stick to the normal path",
				effects = { Happiness = 3 },
				setFlags = { played_safe = true, premium_opportunity_shown = true },
				feedText = "Sometimes the safe choice is the smart choice.",
			},
			{
				text = "Take a calculated risk",
				effects = {},
				feedText = "Rolling the dice on opportunity...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.premium_opportunity_shown = true
					local roll = math.random()
					if roll < 0.5 then
						state.Money = (state.Money or 0) + math.random(5000, 20000)
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🌟 The risk paid off! Great reward!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🌟 Didn't work out, but at least you tried!")
					end
				end,
			},
			-- PREMIUM OPTIONS - Only for players who DIDN'T make a childhood wish
			-- These set primary_wish_type to ensure no conflicts
			{
				-- CRITICAL FIX: Clearer text explaining this is a PREMIUM path
				text = "⭐ [Celebrity] Pursue fame and stardom!",
				effects = { Fame = 25, Happiness = 15 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ You've been discovered! Hollywood here you come!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.entertainment_career = true
					state.Flags.premium_opportunity_shown = true
					state.Flags.chose_celebrity_path = true
					state.Flags.primary_wish_type = "celebrity" -- CRITICAL: Set to prevent conflicts
				end,
			},
			{
				text = "🔫 [Mafia] Join the family business...",
				effects = { Money = 25000, Happiness = 10 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 You're in! Welcome to the family. Now the REAL money starts rolling in!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.in_mob = true
					state.Flags.premium_opportunity_shown = true
					state.Flags.chose_mafia_path = true
					state.Flags.primary_wish_type = "mafia"
					state.MobState = state.MobState or {}
					state.MobState.inMob = true
					state.MobState.familyName = "La Famiglia"
					state.MobState.rankLevel = 1
					state.MobState.rankName = "Associate"
					state.MobState.respect = 10
				end,
			},
			{
				text = "👑 [Royalty] Discover your royal lineage!",
				effects = { Fame = 20, Happiness = 20 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 Turns out you have royal blood! A distant connection to nobility!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.royal_bloodline = true
					state.Flags.noble_ancestry = true
					state.Flags.premium_opportunity_shown = true
					state.Flags.chose_royalty_path = true
					state.Flags.primary_wish_type = "royalty"
				end,
			},
			{
				text = "⚡ [God Mode] Seize this moment with supernatural force!",
				effects = { Money = 50000, Happiness = 20, Health = 20 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				setFlags = { premium_opportunity_shown = true },
				feedText = "⚡ God Mode activated! You seized the opportunity!",
			},
			{
				text = "🦸 [Premium Power] A strange energy is building inside you!",
				effects = { Happiness = 20, Health = 10 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 Something INCREDIBLE is happening to you! Energy surges through your body. You feel POWERFUL. Is this the start of something amazing?",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.power_interest = true
					state.Flags.pursuing_powers = true
					state.Flags.superhero_path_started = true
					state.Flags.superhero_aspirant = true
					state.Flags.premium_opportunity_shown = true
					state.Flags.chose_superhero_path = true
					state.Flags.primary_wish_type = state.Flags.primary_wish_type or "superhero"
					state.Paths = state.Paths or {}
					if not state.Paths.active or state.Paths.active == "" then
						state.Paths.active = "superhero"
						state.Paths.superhero = 0
					end
					state.ActivePath = state.ActivePath or "superhero"
				end,
			},
		},
	},
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: VERY EARLY GAME PREMIUM TEASERS (Ages 5-7)
	-- User complaint: "Make first 5 minutes engaging, fun ASF"
	-- These events show premium content early but still give great options for free players
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_career_day_dream",
		title = "Career Day Dreams",
		emoji = "💭",
		text = "It's career day at school! Everyone's talking about what they want to be when they grow up. What sounds exciting to you?",
		question = "What catches your imagination?",
		minAge = 5, maxAge = 7,
		baseChance = 0.6, -- CRITICAL FIX: Reduced from 0.9 - still good chance but not guaranteed
		cooldown = 99,
		oneTime = true,
		stage = "childhood",
		category = "dream",
		priority = "high",
		tags = { "career_day", "dream", "early", "engaging" },
		
		-- CRITICAL FIX: Block if player already made a premium wish
		blockedByFlags = { primary_wish_type = true },
		
		choices = {
			{
				text = "🩺 A doctor or astronaut!",
				effects = { Smarts = 3, Happiness = 6 },
				setFlags = { dreams_medical = true, dreams_space = true, big_imagination = true },
				feedText = "🩺🚀 You dream of helping people AND exploring space! The world needs smart people like you!",
			},
			{
				text = "🚒 A firefighter or athlete!",
				effects = { Health = 3, Happiness = 7 },
				setFlags = { dreams_hero = true, brave_spirit = true, creative_spirit = true },
				feedText = "🚒 You pretend to rescue people and run really fast! Everyone claps!",
			},
			{
				text = "⭐ [Celebrity] A famous movie star!",
				effects = { Happiness = 12, Fame = 8, Looks = 2 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ 'And the award goes to... YOU!' You practice your acceptance speech while everyone laughs and claps!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					-- Set primary wish type and specific flags
					state.Flags.star_dreams = true
					state.Flags.performer = true
					state.Flags.primary_wish_type = "celebrity"
					-- Clear conflicting wishes
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.power_wish = nil
					state.Flags.fascinated_by_power = nil
				end,
			},
			{
				text = "🔫 [Mafia] A mysterious powerful boss...",
				effects = { Happiness = 10, Smarts = 3 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 You've been watching too many movies... but the idea of being powerful is exciting!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.fascinated_by_power = true
					state.Flags.primary_wish_type = "mafia"
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
				end,
			},
			{
				text = "👑 [Royalty] A real-life king or queen!",
				effects = { Happiness = 12, Looks = 3 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 You make a paper crown and declare yourself ruler of the playground! Long live the king/queen!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.royal_fantasies = true
					state.Flags.primary_wish_type = "royalty"
					state.Flags.power_wish = nil
					state.Flags.fascinated_by_power = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
				end,
			},
			{
				text = "🦸 [Premium Power] Become something EXTRAORDINARY!",
				effects = { Happiness = 15, Health = 3 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 You tie a blanket around your neck as a cape and ZOOM around! 'I'm a superhero!' Something tells you this might not just be pretend...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.superhero_dreams = true
					state.Flags.power_interest = true
					state.Flags.pursuing_powers = true
					state.Flags.superhero_aspirant = true
					state.Flags.primary_wish_type = "superhero"
					state.Paths = state.Paths or {}
					if not state.Paths.active or state.Paths.active == "" then
						state.Paths.active = "superhero"
						state.Paths.superhero = 0
					end
					state.ActivePath = state.ActivePath or "superhero"
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
				end,
			},
		},
	},
	{
		id = "premium_magic_wish",
		title = "Make a Wish!",
		emoji = "🌠",
		text = "You're blowing out your birthday candles! Everyone says if you make a wish without telling anyone, it might come true!",
		question = "What do you wish for?",
		minAge = 6, maxAge = 10,
		baseChance = 0.4, -- CRITICAL FIX: Reduced from 0.85 to prevent guaranteed trigger
		cooldown = 99,
		oneTime = true,
		stage = "childhood",
		category = "wish",
		priority = "high",
		tags = { "birthday", "wish", "early", "engaging" },
		
		-- CRITICAL FIX: Block if player already made a premium wish
		blockedByFlags = { primary_wish_type = true },
		
	choices = {
		{
			text = "For my family to be happy and healthy!",
			effects = { Happiness = 6, Health = 3, Smarts = 2 },
			setFlags = { wished_family = true, caring_heart = true },
			feedText = "🎂 The sweetest wish! Your parents would be so proud!",
		},
		{
			text = "For a puppy!",
			effects = { Happiness = 8 },
			setFlags = { wants_pet = true },
			feedText = "🎂 A classic wish! You look at your parents with hopeful eyes...",
		},
			-- PREMIUM OPTIONS
			-- CRITICAL FIX: Premium wishes now set primary_wish_type to prevent conflicts
			{
				text = "⭐ [Celebrity] To be famous!",
				effects = { Fame = 15, Happiness = 12 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ 'I wanna be FAMOUS!' Your parents laugh, but maybe dreams do come true...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					-- Set primary wish type and specific flag
					state.Flags.fame_wish = true
					state.Flags.primary_wish_type = "celebrity"
					-- Clear conflicting wishes
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.power_wish = nil
					state.Flags.fascinated_by_power = nil
				end,
			},
			{
				text = "🔫 [Mafia] For unlimited power!",
				effects = { Happiness = 10, Smarts = 4 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 An interesting wish for a kid. You've been watching those crime shows with dad!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.power_wish = true
					state.Flags.primary_wish_type = "mafia"
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
				end,
			},
			{
				text = "👑 [Royalty] To live in a palace!",
				effects = { Happiness = 12, Looks = 4 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 Castles, crowns, and royal balls! Every kid's fantasy! Maybe someday...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.palace_wish = true
					state.Flags.primary_wish_type = "royalty"
					state.Flags.power_wish = nil
					state.Flags.fascinated_by_power = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
				end,
			},
			{
				text = "🦸 [Premium Power] Awaken something inside you!",
				effects = { Happiness = 15, Health = 3 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 'I wish I had SUPERPOWERS!' You close your eyes and concentrate. Did your hand just glow for a second?! Maybe wishes DO come true...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.superhero_wish = true
					state.Flags.power_interest = true
					state.Flags.pursuing_powers = true
					state.Flags.superhero_aspirant = true
					state.Flags.primary_wish_type = "superhero"
					state.Paths = state.Paths or {}
					if not state.Paths.active or state.Paths.active == "" then
						state.Paths.active = "superhero"
						state.Paths.superhero = 0
					end
					state.ActivePath = state.ActivePath or "superhero"
					state.Flags.palace_wish = nil
					state.Flags.royal_fantasies = nil
					state.Flags.fame_wish = nil
					state.Flags.star_dreams = nil
				end,
			},
		},
	},

	-- ══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: WISH FOLLOW-UP EVENTS
	-- These events trigger when the player made a premium wish as a child
	-- and actually make their dreams come true!
	-- ══════════════════════════════════════════════════════════════════════════════

	-- ROYALTY PATH: Childhood wish leads to meeting royalty!
	{
		id = "premium_wish_royalty_encounter",
		title = "👑 Dreams Come True!",
		emoji = "👑",
		text = "Remember that birthday wish you made as a child? You wished to live in a palace... and today, at a charity gala, you lock eyes with a REAL prince/princess from a European kingdom. They seem captivated by you!",
		question = "Your childhood dream might be coming true! What do you do?",
		minAge = 18, maxAge = 35,
		baseChance = 0.85, -- High chance if you have the flags!
		cooldown = 50, -- Once per life
		oneTime = true,
		maxOccurrences = 1,
		stage = "random",
		category = "romance",
		priority = "high",
		tags = { "royalty", "romance", "wish_fulfillment", "fairy_tale" },

		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #MUTEX-1: Strict premium path mutex enforcement
		-- User complaint: "wished for mafia stuff royalty popped up"
		-- This event MUST ONLY trigger for players who chose ROYALTY path specifically
		-- ═══════════════════════════════════════════════════════════════════════════════
		blockedByFlags = { 
			married = true, 
			dating_royalty = true, 
			is_royalty = true,
			in_mob = true,
			mafia_member = true,
			is_famous = true,
			fame_career = true,
			mob_fascination = true,     -- CRITICAL: Block if chose mafia path
			power_wish = true,          -- CRITICAL: Block if chose mafia power wish
			star_dreamer = true,        -- CRITICAL: Block if chose celebrity path
			fame_destiny = true,        -- CRITICAL: Block if chose fame path
		},
		-- CRITICAL FIX: Must have ROYALTY wish flags - need ANY of these (not ALL)
		-- BUG FIX: Had both requiresFlags={palace_wish=true} AND requiresAnyFlags
		-- requiresFlags forces palace_wish to be REQUIRED, making requiresAnyFlags
		-- redundant. Player with ONLY royal_fantasies (no palace_wish) would be blocked.
		-- FIX: Only use requiresAnyFlags so EITHER flag works.
		requiresAnyFlags = { palace_wish = true, royal_fantasies = true },
		requiresGamepass = "ROYALTY",

		eligibility = function(state)
			-- CRITICAL FIX #MUTEX-2: STRICT check - primary_wish_type MUST be "royalty" or nil
			local primaryWish = state.Flags and state.Flags.primary_wish_type
			
			-- If player has ANY primary wish type set and it's NOT royalty, BLOCK
			if primaryWish and primaryWish ~= "royalty" then
				return false, "Player chose a different primary wish type: " .. tostring(primaryWish)
			end
			
			-- If player has mafia OR celebrity wish flags, BLOCK (double-check)
			if state.Flags then
				if state.Flags.mob_fascination or state.Flags.power_wish or state.Flags.fascinated_by_power then
					return false, "Player has mafia wish flags - cannot get royalty encounter"
				end
				if state.Flags.star_dreamer or state.Flags.fame_destiny or state.Flags.fame_wish then
					return false, "Player has celebrity wish flags - cannot get royalty encounter"
				end
			end
			
			-- Check for EITHER palace_wish OR royal_fantasies flag (required!)
			local hasWish = state.Flags and (state.Flags.palace_wish or state.Flags.royal_fantasies)
			if not hasWish then
				return false, "Player has no royalty wish flags"
			end
			
			local looks = (state.Stats and state.Stats.Looks) or 50
			return looks >= 40, "Need decent looks (40+) for royal romance"
		end,

		choices = {
			{
				text = "💕 Walk up and introduce yourself (be charming!)",
				effects = { Happiness = 20 },
				feedText = "Taking your shot at royalty...",
				onResolve = function(state)
					-- Helper functions for safe state manipulation
					local function modifyStat(statName, delta)
						if state.ModifyStat and type(state.ModifyStat) == "function" then
							state:ModifyStat(statName, delta)
						else
							state.Stats = state.Stats or {}
							local currentVal = tonumber(state.Stats[statName]) or 50
							local newVal = currentVal + (tonumber(delta) or 0)
							state.Stats[statName] = math.max(0, math.min(100, newVal))
						end
					end
					local function addFeed(text)
						if state.AddFeed and type(state.AddFeed) == "function" then
							state:AddFeed(text)
						else
							state.PendingFeed = text
						end
					end
					
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random()
					-- Very high success chance since this is a wish-fulfillment event!
					local successChance = 0.65 + (looks / 200)

					if roll < successChance then
						modifyStat("Happiness", 25)
						state.Flags = state.Flags or {}
						state.Flags.has_partner = true
						state.Flags.dating_royalty = true
						state.Flags.royal_romance = true
						state.Flags.wish_came_true = true
						state.Money = (state.Money or 0) + 100000 -- Royal gifts!

						-- Create royal partner
						-- CRITICAL FIX: Normalize gender to lowercase for case-insensitive comparison
						local playerGender = (state.Gender or "male"):lower()
						local partnerGender = (playerGender == "female") and "male" or "female"
						local title = partnerGender == "male" and "Prince" or "Princess"
						local royalNames_male = {"Alexander", "William", "Henrik", "Frederik", "Carl", "Philippe", "Guillaume"}
						local royalNames_female = {"Victoria", "Madeleine", "Mary", "Maxima", "Elisabeth", "Charlotte", "Leonor"}
						local royalCountries = {"Monaco", "Sweden", "Denmark", "Netherlands", "Belgium", "Luxembourg", "Norway"}
						local names = partnerGender == "male" and royalNames_male or royalNames_female
						local country = royalCountries[math.random(1, #royalCountries)]
						local name = names[math.random(1, #names)]

						state.Relationships = state.Relationships or {}
						state.Relationships.partner = {
							id = "royal_partner_wish",
							name = title .. " " .. name .. " of " .. country,
							type = "romantic",
							role = "Royal Partner",
							relationship = 85,
							gender = partnerGender,
							age = (state.Age or 25) + math.random(-3, 5),
							alive = true,
							metAge = state.Age,
							isRoyalty = true,
							royalCountry = country,
							royalTitle = title,
						}

						addFeed("👑✨ YOUR CHILDHOOD WISH CAME TRUE! You're dating " .. title .. " " .. name .. " of " .. country .. "! This is a FAIRY TALE come to life!")
					else
						modifyStat("Happiness", 8)
						state.Flags = state.Flags or {}
						state.Flags.met_royalty = true
						addFeed("👑 They were charming but had to leave. You exchanged numbers though - maybe next time!")
					end
				end,
			},
			{
				text = "🙈 Too nervous - just admire from afar",
				effects = { Happiness = -5 },
				feedText = "👑 You froze up. The royalty left, and with them, your chance. But dreams don't give up easily...",
				setFlags = { missed_royal_chance = true },
			},
			{
				text = "📱 Casually 'accidentally' bump into them",
				effects = { Happiness = 15 },
				feedText = "Playing it smooth...",
				onResolve = function(state)
					-- Helper functions for safe state manipulation
					local function modifyStat(statName, delta)
						if state.ModifyStat and type(state.ModifyStat) == "function" then
							state:ModifyStat(statName, delta)
						else
							state.Stats = state.Stats or {}
							local currentVal = tonumber(state.Stats[statName]) or 50
							local newVal = currentVal + (tonumber(delta) or 0)
							state.Stats[statName] = math.max(0, math.min(100, newVal))
						end
					end
					local function addFeed(text)
						if state.AddFeed and type(state.AddFeed) == "function" then
							state:AddFeed(text)
						else
							state.PendingFeed = text
						end
					end
					
					local roll = math.random()
					if roll < 0.5 then
						modifyStat("Happiness", 20)
						state.Flags = state.Flags or {}
						state.Flags.has_partner = true
						state.Flags.dating_royalty = true
						state.Flags.royal_romance = true
						state.Flags.wish_came_true = true
						state.Money = (state.Money or 0) + 75000
						
						-- Also create a partner relationship for this path
						-- CRITICAL FIX: Normalize gender to lowercase for case-insensitive comparison
						local playerGender = (state.Gender or "male"):lower()
						local partnerGender = (playerGender == "female") and "male" or "female"
						local title = partnerGender == "male" and "Prince" or "Princess"
						local royalNames_male = {"Alexander", "William", "Henrik", "Frederik", "Carl", "Philippe"}
						local royalNames_female = {"Victoria", "Madeleine", "Mary", "Maxima", "Elisabeth", "Charlotte"}
						local royalCountries = {"Monaco", "Sweden", "Denmark", "Netherlands", "Belgium", "Luxembourg"}
						local names = partnerGender == "male" and royalNames_male or royalNames_female
						local country = royalCountries[math.random(1, #royalCountries)]
						local name = names[math.random(1, #names)]
						
						state.Relationships = state.Relationships or {}
						state.Relationships.partner = {
							id = "royal_partner_bump",
							name = title .. " " .. name .. " of " .. country,
							type = "romantic",
							role = "Royal Partner",
							relationship = 80,
							gender = partnerGender,
							age = (state.Age or 25) + math.random(-3, 5),
							alive = true,
							metAge = state.Age,
							isRoyalty = true,
							royalCountry = country,
							royalTitle = title,
						}
						
						addFeed("👑💕 Your 'accident' worked! They found it adorable. You're now dating " .. title .. " " .. name .. "! Childhood dreams do come true!")
					else
						modifyStat("Happiness", 5)
						state.Flags = state.Flags or {}
						state.Flags.met_royalty = true
						addFeed("👑 The bump was awkward but they were gracious. You got their assistant's card!")
					end
				end,
			},
		},
	},

	-- ROYALTY PROPOSAL - Follows the encounter event
	{
		id = "premium_wish_royal_proposal",
		title = "👑💍 A Royal Proposal!",
		emoji = "👑",
		text = "Your royal partner kneels before you with a stunning ring. 'You've changed my life,' they say. 'I want to make you part of my world - forever. The kingdom awaits their new prince/princess!'",
		question = "This is the ultimate fairy tale moment! What do you say?",
		minAge = 19, maxAge = 50,
		baseChance = 0.9, -- Almost guaranteed if you have the flags
		cooldown = 99,
		oneTime = true,
		maxOccurrences = 1,
		stage = "random",
		category = "romance",
		priority = "critical",
		tags = { "royalty", "proposal", "marriage", "fairy_tale" },

		requiresFlags = { dating_royalty = true, royal_romance = true },
		-- CRITICAL FIX: Block ALL conflicting premium paths to prevent state corruption!
		blockedFlags = { married = true, is_royalty = true, in_mob = true, fame_career = true, is_famous = true, in_prison = true },
		requiresGamepass = "ROYALTY",

		choices = {
			{
				text = "💍 YES! I'll be royalty!",
				effects = { Happiness = 50 },
				feedText = "The fairy tale is complete...",
				onResolve = function(state)
					-- Helper functions for safe state manipulation
					local function modifyStat(statName, delta)
						if state.ModifyStat and type(state.ModifyStat) == "function" then
							state:ModifyStat(statName, delta)
						else
							state.Stats = state.Stats or {}
							local currentVal = tonumber(state.Stats[statName]) or 50
							local newVal = currentVal + (tonumber(delta) or 0)
							state.Stats[statName] = math.max(0, math.min(100, newVal))
						end
					end
					local function addFeed(text)
						if state.AddFeed and type(state.AddFeed) == "function" then
							state:AddFeed(text)
						else
							state.PendingFeed = text
						end
					end
					
					modifyStat("Happiness", 30)
					state.Flags = state.Flags or {}
					-- CRITICAL FIX: Set ALL royal flags for consistency!
					state.Flags.is_royalty = true
					state.Flags.is_royal = true
					state.Flags.royal_by_marriage = true
					state.Flags.married = true
					state.Flags.engaged = nil
					state.Flags.dating_royalty = nil
					state.Flags.fairy_tale_complete = true

					-- Massive wealth from marrying into royalty!
					state.Money = (state.Money or 0) + 25000000
					
					-- Update partner to spouse
					if state.Relationships and state.Relationships.partner then
						state.Relationships.partner.role = "Royal Spouse"
					end

					-- Initialize royal state
					state.RoyalState = state.RoyalState or {}
					state.RoyalState.isRoyal = true
					-- CRITICAL FIX: Normalize gender to lowercase for case-insensitive comparison
					local playerGender = (state.Gender or "male"):lower()
					state.RoyalState.title = (playerGender == "female") and "Princess Consort" or "Prince Consort"
					state.RoyalState.popularity = 75
					state.RoyalState.royalDuties = 0
					state.RoyalState.scandals = 0
					state.RoyalState.royalCountry = state.Relationships and state.Relationships.partner and state.Relationships.partner.royalCountry or "Monaco"

					addFeed("👑💍✨ YOU MARRIED INTO ROYALTY! Your childhood wish to live in a palace has COMPLETELY COME TRUE! You are now a member of the royal family with $25 million in royal gifts!")
				end,
			},
			{
				text = "🤔 I need time to think...",
				effects = { Happiness = 5 },
				setFlags = { considering_royal_proposal = true },
				feedText = "👑 They understand. 'Take all the time you need, my love.'",
			},
			{
				text = "💔 I can't handle royal life",
				effects = { Happiness = -20 },
				feedText = "👑💔 You declined. The world might not understand, but it was your choice. The prince/princess left heartbroken...",
				setFlags = { rejected_royalty = true },
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.dating_royalty = nil
					state.Flags.royal_romance = nil
					state.Flags.has_partner = nil
					-- Clear partner relationship
					if state.Relationships then
						state.Relationships.partner = nil
					end
				end,
			},
		},
	},

	-- MAFIA PATH: Childhood wish leads to mob recruitment!
	{
		id = "premium_wish_mafia_approach",
		title = "🔫 An Offer You Can't Refuse",
		emoji = "🔫",
		text = "Remember wishing for 'unlimited power' as a kid? A well-dressed man approaches you at a café. 'I've been watching you,' he says. 'You remind me of myself when I was young. I can offer you power, money, respect... but once you're in, you're family for life.'",
		question = "The mob is recruiting YOU! Your childhood wish for power might come true...",
		minAge = 18, maxAge = 35,
		baseChance = 0.85,
		cooldown = 50,
		oneTime = true,
		maxOccurrences = 1,
		stage = "random",
		-- CRITICAL FIX: Use category "mafia" for mafia-specific events!
		category = "mafia",
		priority = "high",
		tags = { "mafia", "recruitment", "wish_fulfillment", "power" },
		isMafiaOnly = true, -- CRITICAL: Use init.lua's strict filtering

		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #MUTEX-3: Strict premium path mutex enforcement for MAFIA
		-- This event MUST ONLY trigger for players who chose MAFIA path specifically
		-- ═══════════════════════════════════════════════════════════════════════════════
		blockedByFlags = { 
			in_mob = true, 
			refused_mob = true, 
			is_royalty = true, 
			dating_royalty = true, 
			royal_romance = true,
			is_famous = true,
			fame_career = true,
			palace_wish = true,         -- CRITICAL: Block if chose royalty path
			royal_fantasies = true,     -- CRITICAL: Block if chose royalty path
			star_dreamer = true,        -- CRITICAL: Block if chose celebrity path
			fame_destiny = true,        -- CRITICAL: Block if chose fame path
			fame_wish = true,           -- CRITICAL: Block if chose fame path
		},
		-- CRITICAL FIX: Must have MAFIA wish flags
		requiresAnyFlags = { power_wish = true, fascinated_by_power = true, mob_fascination = true },
		requiresGamepass = "MAFIA",

		eligibility = function(state)
			-- CRITICAL FIX #MUTEX-4: STRICT check - primary_wish_type MUST be "mafia" or nil
			local primaryWish = state.Flags and state.Flags.primary_wish_type
			
			-- If player has ANY primary wish type set and it's NOT mafia, BLOCK
			if primaryWish and primaryWish ~= "mafia" then
				return false, "Player chose a different primary wish type: " .. tostring(primaryWish)
			end
			
			-- If player has royalty OR celebrity wish flags, BLOCK (double-check)
			if state.Flags then
				if state.Flags.palace_wish or state.Flags.royal_fantasies then
					return false, "Player has royalty wish flags - cannot get mafia approach"
				end
				if state.Flags.star_dreamer or state.Flags.fame_destiny or state.Flags.fame_wish then
					return false, "Player has celebrity wish flags - cannot get mafia approach"
				end
			end
			
			-- Check for mafia wish flags (required!)
			local hasWish = state.Flags and (state.Flags.power_wish or state.Flags.fascinated_by_power or state.Flags.mob_fascination)
			if not hasWish then
				return false, "Player has no mafia wish flags"
			end
			
			return true, "Eligible for mafia approach"
		end,

		choices = {
			{
				text = "🔫 Accept - join the family",
				effects = { Happiness = 15, Smarts = 5 },
				feedText = "Becoming part of the family...",
				onResolve = function(state)
					-- Helper functions for safe state manipulation
					local function modifyStat(statName, delta)
						if state.ModifyStat and type(state.ModifyStat) == "function" then
							state:ModifyStat(statName, delta)
						else
							state.Stats = state.Stats or {}
							local currentVal = tonumber(state.Stats[statName]) or 50
							local newVal = currentVal + (tonumber(delta) or 0)
							state.Stats[statName] = math.max(0, math.min(100, newVal))
						end
					end
					local function addFeed(text)
						if state.AddFeed and type(state.AddFeed) == "function" then
							state:AddFeed(text)
						else
							state.PendingFeed = text
						end
					end
					
					modifyStat("Happiness", 20)
					state.Flags = state.Flags or {}
					state.Flags.in_mob = true
					state.Flags.mafia_member = true
					state.Flags.power_wish_granted = true
					state.Money = (state.Money or 0) + 50000 -- Welcome bonus

					-- Initialize mob state
					state.MobState = state.MobState or {}
					state.MobState.inMob = true
					state.MobState.familyId = "italian"
					state.MobState.familyName = "La Cosa Nostra"
					state.MobState.familyEmoji = "🇮🇹"
					state.MobState.rankLevel = 1
					state.MobState.rankName = "Associate"
					state.MobState.rankEmoji = "🔰"
					state.MobState.respect = 10
					state.MobState.heat = 0
					state.MobState.loyalty = 60
					state.MobState.successfulOps = 0
					state.MobState.failedOps = 0

					addFeed("🔫✨ YOUR CHILDHOOD WISH FOR POWER CAME TRUE! You've been initiated into La Cosa Nostra! You received $50,000 as a welcome 'gift'. The life of crime awaits!")
				end,
			},
			{
				text = "🤔 I need to think about it...",
				effects = { Happiness = 0 },
				setFlags = { considering_mob = true },
				feedText = "🔫 'Smart. Take a week. But don't take too long - opportunities like this don't come twice.' He slides a card across the table with just a phone number.",
			},
			{
				text = "❌ No thanks - I'm not cut out for this",
				effects = { Happiness = 5 },
				setFlags = { refused_mob = true },
				feedText = "🔫 He nods slowly. 'Wise choice for some. Cowardly for others. We won't ask again.' He walks away, and the door to that world closes forever.",
			},
			{
				text = "🏃 This is terrifying - RUN!",
				effects = { Happiness = -10, Health = 5 },
				setFlags = { fled_mob = true, refused_mob = true },
				feedText = "🔫 You bolted out the back door. Smart? Maybe. But some opportunities only knock once...",
			},
		},
	},

	-- MAFIA RISE: Follow-up for mob members to rise in ranks
	{
		id = "premium_mafia_big_opportunity",
		title = "🔫 Your Big Chance",
		emoji = "🔫",
		text = "The Don himself summons you. 'You've proven yourself loyal,' he says. 'There's a big job coming up. Pull this off, and you'll be made - a full member of the family. Fail, and...' He doesn't finish the sentence.",
		question = "This is your chance to rise in the mafia! What do you do?",
		minAge = 20, maxAge = 50,
		baseChance = 0.7,
		cooldown = 3,
		oneTime = true,
		maxOccurrences = 1,
		stage = "random",
		-- CRITICAL FIX: Use category "mafia" for mafia-specific events!
		category = "mafia",
		priority = "high",
		tags = { "mafia", "promotion", "crime" },
		isMafiaOnly = true, -- CRITICAL: Require mafia gamepass

		requiresFlags = { in_mob = true },
		requiresGamepass = "MAFIA",

		choices = {
			{
				text = "🎯 Take the job - time to prove myself",
				effects = {},
				feedText = "Taking on the big job...",
				onResolve = function(state)
					-- Helper functions for safe state manipulation
					local function modifyStat(statName, delta)
						if state.ModifyStat and type(state.ModifyStat) == "function" then
							state:ModifyStat(statName, delta)
						else
							state.Stats = state.Stats or {}
							local currentVal = tonumber(state.Stats[statName]) or 50
							local newVal = currentVal + (tonumber(delta) or 0)
							state.Stats[statName] = math.max(0, math.min(100, newVal))
						end
					end
					local function addFeed(text)
						if state.AddFeed and type(state.AddFeed) == "function" then
							state:AddFeed(text)
						else
							state.PendingFeed = text
						end
					end
					
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					local successChance = 0.4 + (smarts / 200)

					if roll < successChance then
						modifyStat("Happiness", 30)
						state.Money = (state.Money or 0) + 200000
						state.MobState = state.MobState or {}
						state.MobState.rankLevel = (state.MobState.rankLevel or 1) + 2
						state.MobState.rankName = "Made Man"
						state.MobState.rankEmoji = "🔫"
						state.MobState.respect = (state.MobState.respect or 0) + 50
						state.Flags = state.Flags or {}
						state.Flags.made_man = true
						addFeed("🔫🎉 THE JOB WAS A SUCCESS! You've been 'made' - a full member of the family! You received $200,000 and massive respect. You're now a Made Man!")
					else
						modifyStat("Happiness", -20)
						modifyStat("Health", -15)
						state.MobState = state.MobState or {}
						state.MobState.heat = (state.MobState.heat or 0) + 30
						state.MobState.respect = math.max(0, (state.MobState.respect or 0) - 20)
						addFeed("🔫💀 The job went sideways! You barely escaped. The family is disappointed, and you've got heat on you now.")
					end
				end,
			},
			{
				text = "🙏 Ask for more time to prepare",
				effects = { Happiness = -5 },
				setFlags = { delayed_mob_job = true },
				feedText = "🔫 'Time is a luxury in our business. But fine - one week. Don't disappoint me.'",
			},
			{
				text = "😰 I'm not ready for this level",
				effects = { Happiness = -10 },
				feedText = "🔫 The Don's face hardens. 'Disappointing. I had hopes for you.' Your standing in the family drops...",
				onResolve = function(state)
					state.MobState = state.MobState or {}
					state.MobState.respect = math.max(0, (state.MobState.respect or 0) - 30)
					state.MobState.loyalty = math.max(0, (state.MobState.loyalty or 50) - 20)
				end,
			},
		},
	},

	-- CELEBRITY WISH FOLLOW-UP
	{
		id = "premium_wish_fame_discovery",
		title = "⭐ Discovered!",
		emoji = "⭐",
		text = "Remember wishing to be famous? A talent scout approaches you! 'You've got IT - that star quality! I want to make you famous. Movie auditions, TV shows, the whole package. What do you say?'",
		question = "Your childhood dream of fame might come true!",
		minAge = 16, maxAge = 30,
		baseChance = 0.85,
		cooldown = 50,
		oneTime = true,
		maxOccurrences = 1,
		stage = "random",
		category = "career",
		priority = "high",
		tags = { "celebrity", "fame", "wish_fulfillment" },

		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #MUTEX-5: Strict premium path mutex enforcement for CELEBRITY
		-- This event MUST ONLY trigger for players who chose CELEBRITY path specifically
		-- ═══════════════════════════════════════════════════════════════════════════════
		blockedByFlags = { 
			is_famous = true,
			celebrity_career_chosen = true,
			palace_wish = true,
			royal_fantasies = true,
			is_royalty = true,
			dating_royalty = true,
			power_wish = true,
			mob_fascination = true,
			in_mob = true,
		},
		-- CRITICAL FIX: Must have CELEBRITY wish flags
		requiresAnyFlags = { fame_wish = true, star_dreams = true, star_dreamer = true, fame_destiny = true },
		requiresGamepass = "CELEBRITY",

		eligibility = function(state)
			-- CRITICAL FIX #MUTEX-6: STRICT check - primary_wish_type MUST be "celebrity" or nil
			local primaryWish = state.Flags and state.Flags.primary_wish_type
			
			-- If player has ANY primary wish type set and it's NOT celebrity, BLOCK
			if primaryWish and primaryWish ~= "celebrity" then
				return false, "Player chose a different primary wish type: " .. tostring(primaryWish)
			end
			
			-- If player has royalty OR mafia wish flags, BLOCK (double-check)
			if state.Flags then
				if state.Flags.palace_wish or state.Flags.royal_fantasies then
					return false, "Player has royalty wish flags - cannot get fame discovery"
				end
				if state.Flags.power_wish or state.Flags.mob_fascination or state.Flags.fascinated_by_power then
					return false, "Player has mafia wish flags - cannot get fame discovery"
				end
			end
			
			-- Check for celebrity wish flags (required!)
			local hasWish = state.Flags and (state.Flags.fame_wish or state.Flags.star_dreams or state.Flags.star_dreamer or state.Flags.fame_destiny or state.Flags.performer)
			if not hasWish then
				return false, "Player has no celebrity wish flags"
			end
			
			return true, "Eligible for fame discovery"
		end,

		choices = {
			{
				text = "⭐ YES! Make me a star!",
				effects = { Happiness = 30, Fame = 25 },
				feedText = "Starting your journey to stardom...",
				onResolve = function(state)
					-- Helper functions for safe state manipulation
					local function modifyStat(statName, delta)
						if state.ModifyStat and type(state.ModifyStat) == "function" then
							state:ModifyStat(statName, delta)
						else
							state.Stats = state.Stats or {}
							local currentVal = tonumber(state.Stats[statName]) or 50
							local newVal = currentVal + (tonumber(delta) or 0)
							state.Stats[statName] = math.max(0, math.min(100, newVal))
						end
					end
					local function addFeed(text)
						if state.AddFeed and type(state.AddFeed) == "function" then
							state:AddFeed(text)
						else
							state.PendingFeed = text
						end
					end
					
					modifyStat("Happiness", 25)
					-- Handle Fame specially since it's not a standard stat
					state.Fame = math.min(100, (state.Fame or 0) + 30) -- CRITICAL FIX: Cap fame at 100
					state.Flags = state.Flags or {}
					state.Flags.is_famous = true
					state.Flags.celebrity = true
					state.Flags.discovered = true
					state.Flags.fame_wish_granted = true
					state.Flags.talent_discovered = true
					state.Money = (state.Money or 0) + 100000 -- Signing bonus
					
					-- Initialize fame state for proper celebrity handling
					state.FameState = state.FameState or {}
					state.FameState.careerPath = "entertainment"
					state.FameState.talent = "acting"
					state.FameState.discovered = true

					addFeed("⭐✨ YOUR CHILDHOOD WISH TO BE FAMOUS CAME TRUE! You signed with a major talent agency! You received $100,000 signing bonus and your career has LAUNCHED!")
				end,
			},
			{
				text = "🤔 What's the catch?",
				effects = { Happiness = 5 },
				setFlags = { cautious_about_fame = true },
				feedText = "⭐ 'Smart question! Nothing's free - hard work, long hours, public scrutiny. But the rewards...' They hand you their card.",
			},
			{
				text = "❌ Fame isn't for me anymore",
				effects = { Happiness = 0 },
				setFlags = { rejected_fame = true },
				feedText = "⭐ 'Your loss, kid. Some people dream their whole lives for this chance.' They walk away, shaking their head.",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #539: Premium Teaser Events - Show free players what they're missing!
	-- These events give everyone a FUN experience but make premium look amazing
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "premium_teaser_viral_video",
		title = "🎥 Your Video Went Viral!",
		emoji = "🎥",
		text = "You posted a video online and it BLEW UP! Millions of views! Brands are reaching out!",
		question = "What do you do with this moment of fame?",
		minAge = 13, maxAge = 40,
		baseChance = 0.3,
		cooldown = 10,
		oneTime = true,
		stage = STAGE,
		category = "random",
		tags = { "fame", "social_media", "viral", "teaser" },
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #601: Viral video REQUIRES player to have actually posted content!
		-- User complaint: "Video went viral but I never posted any videos"
		-- This event should ONLY fire if player has content creator flags!
		-- ═══════════════════════════════════════════════════════════════════════════════
		eligibility = function(state)
			local flags = state.Flags or {}
			-- CRITICAL: Must NOT have celebrity gamepass (this is a teaser event)
			if flags.celebrity_gamepass or flags.celebrity_career_chosen then
				return false
			end
			-- CRITICAL FIX: Player MUST have actually created content!
			-- Check for any flag indicating they've posted videos/content
			local hasCreatedContent = flags.content_creator or flags.streamer or flags.influencer
				or flags.first_video_posted or flags.first_video_uploaded or flags.youtube_started
				or flags.youtube_channel or flags.pursuing_streaming or flags.social_media_active
				or flags.gaming_content or flags.vlog_content or flags.vlogger or flags.daily_uploader
			if not hasCreatedContent then
				return false, "Player hasn't created any content yet"
			end
			return true
		end,
		choices = {
			{
				text = "Try to capitalize on it! 💰",
				effects = { Happiness = 10, Money = 500 },
				feedText = "🎥 You made a few bucks from sponsors... but the fame faded quickly.",
			},
			{
				text = "⭐ [Celebrity] Pursue REAL fame!",
				effects = { Happiness = 15 },
				requiresGamepass = "CELEBRITY",
				setFlags = { celebrity_gamepass = true, content_creator = true },
				feedText = "⭐ With the Celebrity Gamepass, you can turn this into a CAREER!",
			},
			{
				text = "Enjoy the moment and move on 🤷",
				effects = { Happiness = 5 },
				feedText = "🎥 Nice while it lasted!",
			},
		},
	},
	
	{
		id = "premium_teaser_overwhelming_problems",
		title = "😩 Everything Is Going Wrong!",
		emoji = "😩",
		text = "Your health is declining, you're stressed, nothing seems right. If only you could just FIX everything!",
		question = "How do you handle this?",
		minAge = 18, maxAge = 80,
		baseChance = 0.3,
		cooldown = 5,
		oneTime = false,
		maxOccurrences = 2,
		stage = STAGE,
		category = "random",
		tags = { "stress", "problems", "godmode", "teaser" },
		eligibility = function(state)
			local flags = state.Flags or {}
			if flags.god_mode_gamepass then return false end
			local health = (state.Stats and state.Stats.Health) or 50
			local happiness = (state.Stats and state.Stats.Happiness) or 50
			return health < 50 or happiness < 40
		end,
		choices = {
			{
				text = "Try to fix things one at a time... 😤",
				effects = { Happiness = 3, Health = 2, Smarts = 1 },
				feedText = "😤 You're working on it slowly...",
			},
			{
				text = "⚡ Take TOTAL Control! (God Mode Gamepass)",
				effects = { Happiness = 25, Health = 25, Smarts = 5, Looks = 5 },
				requiresGamepass = "GOD_MODE",
				setFlags = { god_mode_gamepass = true },
				feedText = "⚡ With GOD MODE, you have COMPLETE CONTROL! Edit your stats - everything!",
			},
			{
				text = "Accept life as it is 😔",
				effects = { Happiness = -5 },
				feedText = "😔 Sometimes life is just hard...",
			},
		},
	},
	-- ══════════════════════════════════════════════════════════════════════════════
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PREMIUM EXPANSION BATCH 2 - 30+ NEW EVENTS for better monetization
	-- All events work for free players with premium options as bonuses
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ══════════════════════════════════════════════════════════════════════════════
	
	-- SCHOOL EVENTS WITH PREMIUM OPTIONS
	{
		id = "premium_school_talent_show",
		title = "School Talent Show!",
		emoji = "🎤",
		text = "The school talent show is next week! Everyone will be watching. This is your moment to shine... or embarrass yourself in front of the whole school!",
		question = "Do you perform?",
		minAge = 8, maxAge = 17,
		baseChance = 0.5,
		cooldown = 3,
		oneTime = false,
		maxOccurrences = 3,
		stage = STAGE,
		category = "school",
		tags = { "school", "talent", "performance" },
		choices = {
			{
				text = "Sing your heart out",
				effects = {},
				feedText = "Taking the stage...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.35 then
						state:ModifyStat("Happiness", 20)
						state:AddFeed("🎤 STANDING OVATION! You brought the house DOWN! Everyone's talking about it!")
						state.Flags = state.Flags or {}
						state.Flags.school_star = true
					elseif roll < 0.70 then
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🎤 Solid performance! People clapped genuinely!")
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🎤 Voice crack in front of everyone. Mortifying. Someone recorded it...")
					end
				end,
			},
			{
				text = "Do a comedy routine",
				effects = {},
				feedText = "Comedy time...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 18)
						state:AddFeed("😂 KILLED IT! Everyone was crying laughing! You're the school comedian!")
						state.Flags = state.Flags or {}
						state.Flags.class_clown = true
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("😬 Crickets. Nobody laughed. Painful silence.")
					end
				end,
			},
			{
				text = "Watch from the audience",
				effects = { Happiness = 3 },
				feedText = "Played it safe. Enjoyed watching others perform.",
			},
			{
				text = "⭐ [Celebrity] Blow everyone away!",
				effects = { Happiness = 30, Fame = 10 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Your performance was LEGENDARY! Video went viral locally! Future star!",
				setFlags = { school_superstar = true, talent_discovered = true },
			},
		},
	},
	{
		id = "premium_school_bully_showdown",
		title = "Bully Confrontation!",
		emoji = "😤",
		text = "The school bully has been targeting you for weeks. Today they pushed you in front of everyone. The whole cafeteria is watching. What do you do?",
		question = "How do you respond?",
		minAge = 8, maxAge = 17,
		baseChance = 0.45,
		cooldown = 3,
		stage = STAGE,
		category = "conflict",
		tags = { "school", "bully", "conflict" },
		choices = {
			{
				text = "Stand up to them verbally",
				effects = {},
				feedText = "Standing your ground...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.50 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("😤 You stood up to them and they backed down! Respect earned!")
						state.Flags = state.Flags or {}
						state.Flags.stood_up_to_bully = true
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("😤 They didn't back down. Tension escalated. Teacher intervened.")
					end
				end,
			},
			{
				text = "Report to a teacher",
				effects = { Happiness = 2 },
				feedText = "The adult way to handle it. Teacher took action.",
			},
			{
				text = "Fight back!",
				effects = {},
				feedText = "Fists flying...",
				triggersCombat = true,
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 10)
						state:ModifyStat("Health", -5)
						state:AddFeed("👊 You won the fight! Bully won't mess with you again! But detention...")
					else
						state:ModifyStat("Happiness", -15)
						state:ModifyStat("Health", -15)
						state:AddFeed("👊 You lost the fight AND got suspended. Bad day.")
					end
				end,
			},
			{
				text = "⚡ [God Mode] Make them regret everything",
				effects = { Happiness = 25 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! The bully suddenly tripped and fell in front of everyone. Karma!",
			},
		},
	},
	{
		id = "premium_surprise_party",
		title = "Surprise Birthday Party!",
		emoji = "🎂",
		text = "Your friends threw you a surprise birthday party! Everyone you know is here!",
		question = "How do you react?",
		minAge = 10, maxAge = 70,
		baseChance = 0.3,
		cooldown = 5,
		oneTime = false,
		maxOccurrences = 3,
		stage = STAGE,
		category = "social",
		tags = { "birthday", "friends", "celebration" },
		choices = {
			{
				text = "Party all night! 🎉",
				effects = { Happiness = 20, Health = -3 },
				feedText = "🎂 Best birthday EVER! Dancing, cake, and amazing memories!",
			},
			{
				text = "Give a heartfelt speech",
				effects = { Happiness = 15 },
				feedText = "🎂 You thanked everyone. Some people teared up. Beautiful moment.",
			},
			{
				text = "👑 [Royalty] Throw a royal-scale celebration!",
				effects = { Happiness = 30, Fame = 5 },
				requiresGamepass = "ROYALTY",
				gamepassEmoji = "👑",
				feedText = "👑 A birthday fit for royalty! Catered, entertainment, fireworks!",
			},
			{
				text = "⭐ [Celebrity] Live-stream the party!",
				effects = { Happiness = 20, Fame = 15, Money = 2000 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ 100K people watched your birthday party live! Brand deals incoming!",
			},
			{
				text = "🦸 [Premium Power] Make the party UNFORGETTABLE!",
				effects = { Happiness = 25, Fame = 5 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 While blowing out the candles, something WEIRD happened - the flames danced around you! Everyone gasped! Do you have... powers?!",
				setFlags = { birthday_power_hint = true, power_interest = true },
			},
		},
	},
	{
		id = "premium_neighborhood_dispute",
		title = "Neighbor Dispute!",
		emoji = "🏠",
		text = "Your neighbor is doing renovations at 6 AM on a Saturday. The noise is unbearable! They refuse to stop.",
		question = "How do you handle this?",
		minAge = 20, maxAge = 70,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		category = "social",
		tags = { "neighbors", "conflict", "home" },
		choices = {
			{
				text = "Talk to them calmly",
				effects = {},
				feedText = "Approaching diplomatically...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.50 then
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🏠 They apologized and agreed to start later! Good neighbors!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏠 They said 'deal with it.' No progress.")
					end
				end,
			},
			{
				text = "Call noise complaint",
				effects = { Happiness = 3 },
				feedText = "🏠 Filed a complaint. They got a warning. Passive-aggressive tension now.",
			},
			{
				text = "🔫 [Mafia] Have the family 'persuade' them",
				effects = { Happiness = 15 },
				requiresGamepass = "MAFIA",
				requiresFlags = { in_mob = true },
				gamepassEmoji = "🔫",
				feedText = "🔫 Two guys in suits had a chat with your neighbor. Renovations now happen at reasonable hours.",
				onResolve = function(state)
					ensureMobState(state)
					state.MobState.heat = (state.MobState.heat or 0) + 5
				end,
			},
			{
				text = "⚡ [God Mode] Soundproof your house instantly",
				effects = { Happiness = 20, Money = -500 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ Your house is now perfectly soundproofed! Peace and quiet!",
			},
		},
	},
	{
		id = "premium_lottery_near_miss",
		title = "ALMOST Won the Lottery!",
		emoji = "🎰",
		text = "You bought a lottery ticket and... ONE NUMBER OFF from the jackpot! $50 million was RIGHT THERE!",
		question = "How do you cope?",
		minAge = 18, maxAge = 80,
		baseChance = 0.2,
		cooldown = 5,
		oneTime = true,
		stage = STAGE,
		category = "finance",
		tags = { "money", "lottery", "luck" },
		choices = {
			{
				text = "Scream into a pillow",
				effects = { Happiness = -10 },
				feedText = "🎰 SO CLOSE! The pain of what could have been...",
			},
			{
				text = "Buy another ticket",
				effects = { Money = -20, Happiness = 3 },
				feedText = "🎰 Lightning doesn't strike twice... right? Right?!",
			},
			{
				text = "⚡ [God Mode] Redo the numbers",
				effects = { Happiness = 30, Money = 500000 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! You 'adjusted' the numbers. $500,000 WINNER!",
			},
			{
				text = "👑 [Royalty] Laugh it off - you're already rich",
				effects = { Happiness = 10 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 As royalty, $50 million is pocket change. But still... so close!",
			},
		},
	},
	{
		id = "premium_job_interview_disaster",
		title = "Interview Gone Wrong!",
		emoji = "💼",
		text = "You're in a job interview and accidentally called the interviewer by the WRONG NAME. Now you're sweating bullets.",
		question = "How do you recover?",
		minAge = 18, maxAge = 55,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		category = "career",
		tags = { "job", "interview", "awkward" },
		eligibility = function(state)
			return not state.CurrentJob or (state.Flags and state.Flags.looking_for_work)
		end,
		choices = {
			{
				text = "Apologize and power through",
				effects = {},
				feedText = "Trying to recover...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("💼 They laughed it off! You got the job!")
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("💼 The awkwardness never recovered. 'We'll call you.' They won't.")
					end
				end,
			},
			{
				text = "Make a joke about it",
				effects = {},
				feedText = "Using humor...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.55 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("💼 They cracked up! 'We need someone with humor!' Hired!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("💼 Joke didn't land. Interview over early.")
					end
				end,
			},
			{
				text = "⚡ [God Mode] Rewind time and nail it",
				effects = { Happiness = 20 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Perfect interview! They offered you MORE than advertised!",
			},
			{
				text = "⭐ [Celebrity] They recognize you instead!",
				effects = { Happiness = 15 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ 'Wait, aren't you famous?!' Interview became a fan moment!",
			},
		},
	},
	{
		id = "premium_pet_emergency",
		title = "Pet Emergency!",
		emoji = "🐕",
		text = "Your pet is acting strange and lethargic. The vet says emergency surgery is needed - $3,000!",
		question = "What do you do?",
		minAge = 10, maxAge = 80,
		baseChance = 0.35,
		cooldown = 5,
		stage = STAGE,
		category = "pets",
		tags = { "pet", "emergency", "medical" },
		eligibility = function(state)
			local flags = state.Flags or {}
			return flags.has_pet or flags.dog_owner or flags.cat_owner or flags.pet_owner
		end,
		choices = {
			{
				text = "Pay for the surgery ($3,000)",
				effects = {},
				feedText = "Paying for surgery...",
				onResolve = function(state)
					if (state.Money or 0) < 3000 then
						state:ModifyStat("Happiness", -15)
						state:AddFeed("🐕 Can't afford the surgery... this is heartbreaking.")
						return
					end
					state.Money = math.max(0, (state.Money or 0) - 3000)
					local roll = math.random()
					if roll < 0.80 then
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🐕 Surgery was successful! Your pet is recovering!")
					else
						state:ModifyStat("Happiness", -20)
						state:AddFeed("🐕 The surgery had complications... your pet didn't make it.")
						state.Flags = state.Flags or {}
						state.Flags.lost_pet = true
					end
				end,
			},
			{
				text = "Start a GoFundMe",
				effects = {},
				feedText = "Asking for help...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.35 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🐕 People donated enough! Surgery covered! Faith in humanity!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🐕 Only raised $400. Not enough. Searching for other options...")
					end
				end,
			},
			{
				text = "⚡ [God Mode] Heal your pet instantly",
				effects = { Happiness = 25 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Your pet made a miraculous recovery! Good as new!",
			},
			{
				text = "👑 [Royalty] Summon the royal veterinarian",
				effects = { Happiness = 20 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 The royal vet performed surgery in your palace. Best care money can buy!",
			},
		},
	},
	{
		id = "premium_caught_in_rain",
		title = "Caught in a Storm!",
		emoji = "🌧️",
		text = "You're caught outside in a massive thunderstorm! Lightning, flooding, the works!",
		question = "What's your move?",
		minAge = 8, maxAge = 80,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		category = "random",
		tags = { "weather", "adventure", "random" },
		choices = {
			{
				text = "Run for shelter!",
				effects = { Health = -3, Happiness = -2 },
				feedText = "🌧️ Soaked but safe! Your phone survived... barely.",
			},
			{
				text = "Dance in the rain!",
				effects = { Happiness = 10, Health = -5 },
				feedText = "🌧️ Who cares about getting wet?! Life is beautiful!",
				setFlags = { free_spirit = true },
			},
			{
				text = "⚡ [God Mode] Stop the rain",
				effects = { Happiness = 15 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ You looked up and the clouds parted. Sun appeared. People stared in awe.",
			},
		},
	},
	{
		id = "premium_random_act_of_kindness",
		title = "Witnessing Kindness",
		emoji = "💝",
		text = "You see someone struggling to carry heavy bags. They look exhausted and about to give up.",
		question = "Do you help?",
		minAge = 8, maxAge = 80,
		baseChance = 0.4,
		cooldown = 3,
		stage = STAGE,
		category = "social",
		tags = { "kindness", "community", "social" },
		choices = {
			{
				text = "Help them carry bags",
				effects = { Happiness = 10, Health = -2 },
				feedText = "💝 They were so grateful! Turns out they were moving in next door. New friend!",
				setFlags = { kind_person = true },
			},
			{
				text = "Buy them an Uber/taxi",
				effects = { Happiness = 8, Money = -20 },
				feedText = "💝 'God bless you!' they said. $20 well spent.",
			},
			{
				text = "Keep walking",
				effects = { Happiness = -3 },
				feedText = "💝 You feel guilty for not helping...",
			},
			{
				text = "👑 [Royalty] Have your staff help them",
				effects = { Happiness = 15, Fame = 3 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 Your royal staff carried everything AND gave them a gift basket!",
			},
		},
	},
	{
		id = "premium_cooking_disaster",
		title = "Kitchen Catastrophe!",
		emoji = "🔥",
		text = "You tried cooking a fancy dinner and... the kitchen is now on fire. Smoke alarms screaming!",
		question = "WHAT DO YOU DO?!",
		minAge = 16, maxAge = 70,
		baseChance = 0.35,
		cooldown = 5,
		stage = STAGE,
		category = "random",
		tags = { "cooking", "disaster", "home" },
		choices = {
			{
				text = "Grab the fire extinguisher!",
				effects = {},
				feedText = "Fighting the fire...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.70 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🔥 Fire's out! Kitchen is a mess but no real damage!")
					else
						state.Money = math.max(0, (state.Money or 0) - math.random(500, 2000))
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🔥 Kitchen damage. Repair costs incoming...")
					end
				end,
			},
			{
				text = "Order pizza instead",
				effects = { Happiness = 5, Money = -30 },
				feedText = "🍕 You know what? Pizza was the right call all along.",
			},
			{
				text = "⚡ [God Mode] Reverse time and order takeout",
				effects = { Happiness = 15 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ What kitchen fire? You've been eating takeout the whole time!",
			},
		},
	},
	{
		id = "premium_social_media_drama",
		title = "Social Media Blow-up!",
		emoji = "📱",
		text = "Someone screenshot your old embarrassing post from years ago and it's going VIRAL for all the wrong reasons! People are quote-tweeting and roasting you!",
		question = "How do you handle cancel culture?",
		minAge = 14, maxAge = 45,
		baseChance = 0.3,
		cooldown = 5,
		stage = STAGE,
		category = "social_media",
		tags = { "social_media", "drama", "cancel" },
		choices = {
			{
				text = "Apologize sincerely",
				effects = {},
				feedText = "Posting an apology...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.50 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("📱 People accepted your apology. 'Growth is beautiful' trending.")
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("📱 Apology made it worse. 'Clout chasing!' 'Not genuine!' Ouch.")
					end
				end,
			},
			{
				text = "Go private and wait it out",
				effects = { Happiness = -5 },
				feedText = "📱 Went dark. In a week, everyone forgot about it. Internet memory is short.",
			},
			{
				text = "Double down with humor",
				effects = {},
				feedText = "Responding with jokes...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.45 then
						state:ModifyStat("Happiness", 15)
						state:AddFeed("📱 Your response was HILARIOUS! People are now fans! Turned haters into supporters!")
					else
						state:ModifyStat("Happiness", -12)
						state:AddFeed("📱 Humor didn't help. Trending for all the wrong reasons.")
					end
				end,
			},
			{
				text = "⭐ [Celebrity] PR team handles it perfectly",
				effects = { Happiness = 20, Fame = 5 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Your PR team turned it into a redemption story! More followers than before!",
			},
		},
	},
	{
		id = "premium_road_trip_adventure",
		title = "Spontaneous Road Trip!",
		emoji = "🚗",
		text = "Your best friend calls at midnight: 'Pack a bag, we're driving to the coast!' An impromptu road trip adventure!",
		question = "Do you go?",
		minAge = 16, maxAge = 50,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		category = "random",
		tags = { "adventure", "friends", "travel" },
		choices = {
			{
				text = "ABSOLUTELY! Let's GO!",
				effects = {},
				feedText = "Road trip time!",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.60 then
						state:ModifyStat("Happiness", 25)
						state:AddFeed("🚗 BEST ROAD TRIP EVER! Sunrise on the beach, gas station snacks, singing in the car! Core memory!")
					elseif roll < 0.85 then
						state:ModifyStat("Happiness", 10)
						state.Money = math.max(0, (state.Money or 0) - math.random(100, 300))
						state:AddFeed("🚗 Fun trip but car broke down halfway. Had to get towed. Still a good story!")
					else
						state:ModifyStat("Happiness", -5)
						state:ModifyStat("Health", -5)
						state:AddFeed("🚗 Terrible weather. Got sick. Car got a flat. Never again.")
					end
				end,
			},
			{
				text = "Can't - have responsibilities",
				effects = { Happiness = -5 },
				feedText = "🚗 You watched their Instagram stories from bed. FOMO is painful.",
			},
			{
				text = "⚡ [God Mode] Teleport there instantly!",
				effects = { Happiness = 30 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ Skipped the boring drive! Already on the beach! Perfect vacation!",
			},
		},
	},
	{
		id = "premium_startup_idea",
		title = "Million Dollar Idea!",
		emoji = "💡",
		text = "You just had an INCREDIBLE business idea in the shower! It could genuinely change everything... or fail spectacularly.",
		question = "What do you do with this idea?",
		minAge = 18, maxAge = 55,
		baseChance = 0.3,
		cooldown = 5,
		oneTime = false,
		maxOccurrences = 2,
		stage = STAGE,
		category = "career",
		tags = { "business", "entrepreneurship", "startup" },
		choices = {
			{
				text = "Quit your job and go ALL IN",
				effects = {},
				feedText = "Taking the leap...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.20 then
						local profit = math.random(100000, 500000)
						state.Money = (state.Money or 0) + profit
						state:ModifyStat("Happiness", 30)
						state:AddFeed(string.format("💡 YOUR STARTUP BLEW UP! Made $%d in the first year! You're an entrepreneur!", profit))
						state.Flags = state.Flags or {}
						state.Flags.entrepreneur = true
						state.Flags.startup_success = true
					elseif roll < 0.50 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("💡 Breaking even. Not a failure but not a success... yet. Keep grinding!")
					else
						state.Money = math.max(0, (state.Money or 0) - math.random(5000, 20000))
						state:ModifyStat("Happiness", -15)
						state:AddFeed("💡 Startup failed. Lost money. Back to job searching. Expensive lesson.")
					end
				end,
			},
			{
				text = "Build it as a side project",
				effects = { Happiness = 5, Smarts = 3 },
				feedText = "💡 Working on it nights and weekends. Slow but safe approach!",
				setFlags = { side_project = true },
			},
			{
				text = "🔫 [Mafia] Get 'investors' from the family",
				effects = { Money = 50000, Happiness = 10 },
				requiresGamepass = "MAFIA",
				requiresFlags = { in_mob = true },
				gamepassEmoji = "🔫",
				feedText = "🔫 The family invested $50K. No questions asked. But they expect returns...",
				setFlags = { mob_funded_business = true },
				onResolve = function(state)
					ensureMobState(state)
					state.MobState.heat = (state.MobState.heat or 0) + 15
				end,
			},
			{
				text = "⭐ [Celebrity] Use your fame to promote it!",
				effects = { Happiness = 20, Money = 100000 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Posted about it to your followers and SOLD OUT in 24 hours! $100K revenue!",
			},
		},
	},
	{
		id = "premium_dream_vacation",
		title = "Dream Vacation Opportunity!",
		emoji = "✈️",
		text = "You found an incredible deal on your dream vacation! But it's leaving tomorrow and costs $5,000.",
		question = "Do you go?",
		minAge = 18, maxAge = 70,
		baseChance = 0.3,
		cooldown = 5,
		stage = STAGE,
		category = "random",
		tags = { "travel", "vacation", "adventure" },
		choices = {
			{
				text = "Book it! YOLO! ($5,000)",
				effects = {},
				feedText = "Packing bags...",
				eligibility = function(state) return (state.Money or 0) >= 5000, "Need $5,000" end,
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 5000)
					state:ModifyStat("Happiness", 25)
					state:ModifyStat("Health", 10)
					state:AddFeed("✈️ BEST VACATION EVER! Crystal blue water, incredible food, life-changing experience!")
					state.Flags = state.Flags or {}
					state.Flags.world_traveler = true
				end,
			},
			{
				text = "Can't afford it right now",
				effects = { Happiness = -8 },
				feedText = "✈️ Watched travel vlogs from your couch instead. Someday...",
			},
			{
				text = "👑 [Royalty] Fly first class on a private jet!",
				effects = { Happiness = 30, Fame = 5 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 Private royal jet to a private island! The commoners can dream!",
			},
			{
				text = "⚡ [God Mode] Teleport there for free!",
				effects = { Happiness = 30, Health = 15 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ Blinked and you were there! No flight, no cost, pure paradise!",
			},
			{
				text = "🦸 [Premium Power] Get there in SECONDS!",
				effects = { Happiness = 28, Health = 5 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 While everyone else dealt with airports, you were already there! Powers make EVERYTHING better. Best vacation EVER!",
				setFlags = { world_traveler = true },
			},
		},
	},
	{
		id = "premium_identity_crisis",
		title = "Identity Stolen!",
		emoji = "🔒",
		text = "Someone has stolen your identity! Credit cards opened in your name, bank accounts drained, your credit score is tanking!",
		question = "How do you fight back?",
		minAge = 18, maxAge = 70,
		baseChance = 0.25,
		cooldown = 8,
		oneTime = true,
		stage = STAGE,
		category = "crime",
		tags = { "identity_theft", "crime", "money" },
		blockedByFlags = { in_prison = true },
		choices = {
			{
				text = "File police report and freeze credit",
				effects = {},
				feedText = "Taking official action...",
				onResolve = function(state)
					local roll = math.random()
					local loss = math.random(2000, 10000)
					state.Money = math.max(0, (state.Money or 0) - loss)
					if roll < 0.40 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed(string.format("🔒 Police caught the thief! But you still lost $%d in the process.", loss))
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed(string.format("🔒 Case open but no leads. Lost $%d. Long road to recovery.", loss))
					end
				end,
			},
			{
				text = "Hire a cybersecurity expert ($1,000)",
				effects = { Money = -1000, Smarts = 3 },
				eligibility = function(state) return (state.Money or 0) >= 1000 end,
				feedText = "🔒 Expert tracked down the breach and locked everything down!",
			},
			{
				text = "🔫 [Mafia] Have the family find them",
				effects = { Happiness = 15 },
				requiresGamepass = "MAFIA",
				requiresFlags = { in_mob = true },
				gamepassEmoji = "🔫",
				feedText = "🔫 The family found the thief. They'll never steal again. Your money was returned... plus interest.",
				onResolve = function(state)
					state.Money = (state.Money or 0) + math.random(5000, 20000)
					ensureMobState(state)
					state.MobState.heat = (state.MobState.heat or 0) + 10
				end,
			},
			{
				text = "⚡ [God Mode] Reverse all damage instantly",
				effects = { Happiness = 20, Money = 5000 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Identity restored, credit fixed, and extra $5K as compensation!",
			},
		},
	},
	{
		id = "premium_gym_transformation",
		title = "Fitness Transformation Challenge!",
		emoji = "💪",
		text = "A friend challenged you to a 90-day fitness transformation. Social media accountability and everything!",
		question = "Do you accept the challenge?",
		minAge = 16, maxAge = 60,
		baseChance = 0.35,
		cooldown = 5,
		stage = STAGE,
		category = "health",
		tags = { "fitness", "health", "challenge" },
		choices = {
			{
				text = "Accept and go HARD!",
				effects = {},
				feedText = "Day 1 of 90...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.45 then
						state:ModifyStat("Health", 20)
						state:ModifyStat("Looks", 10)
						state:ModifyStat("Happiness", 15)
						state:AddFeed("💪 TRANSFORMATION COMPLETE! You look and feel AMAZING! Before/after is insane!")
						state.Flags = state.Flags or {}
						state.Flags.fitness_transformation = true
					elseif roll < 0.75 then
						state:ModifyStat("Health", 10)
						state:ModifyStat("Happiness", 5)
						state:AddFeed("💪 Didn't finish all 90 days but still improved! Progress is progress!")
					else
						state:ModifyStat("Health", 3)
						state:ModifyStat("Happiness", -5)
						state:AddFeed("💪 Quit after 2 weeks. The couch was calling...")
					end
				end,
			},
			{
				text = "Decline - not ready yet",
				effects = { Happiness = -3 },
				feedText = "💪 Maybe someday. Today is not that day.",
			},
			{
				text = "⚡ [God Mode] Get fit instantly!",
				effects = { Health = 30, Looks = 20, Happiness = 20 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Skipped the pain, got the gains! Perfect physique!",
			},
			{
				text = "⭐ [Celebrity] Get a personal trainer + document it",
				effects = { Health = 25, Looks = 15, Happiness = 15, Fame = 10 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Celebrity trainer got you shredded! The transformation video got 10M views!",
			},
		},
	},
	{
		id = "premium_haunted_house",
		title = "Haunted House Visit!",
		emoji = "👻",
		text = "Your friends dared you to spend a night in the town's 'haunted' mansion. Strange noises, cold spots, and flickering lights...",
		question = "How do you handle the scare?",
		minAge = 13, maxAge = 45,
		baseChance = 0.3,
		cooldown = 5,
		oneTime = true,
		stage = STAGE,
		category = "random",
		tags = { "horror", "adventure", "dare" },
		choices = {
			{
				text = "Stay the whole night!",
				effects = {},
				feedText = "Settling in for a long night...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.50 then
						state:ModifyStat("Happiness", 15)
						state:AddFeed("👻 You survived! Nothing actually happened. Bragging rights EARNED!")
						state.Flags = state.Flags or {}
						state.Flags.brave = true
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("👻 A door SLAMMED on its own at 3 AM! You RAN! Still shaking!")
					end
				end,
			},
			{
				text = "Leave after an hour",
				effects = { Happiness = -3 },
				feedText = "👻 'I have work tomorrow' is a valid excuse. Right? RIGHT?!",
			},
			{
				text = "⚡ [God Mode] Talk to the ghosts",
				effects = { Happiness = 25 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! You communicated with the spirits! They're actually pretty chill!",
				setFlags = { ghost_whisperer = true },
			},
		},
	},
	{
		id = "premium_secret_admirer",
		title = "Secret Admirer!",
		emoji = "💌",
		text = "You found a mysterious love letter in your locker/mailbox! Someone has a HUGE crush on you but won't reveal themselves!",
		question = "What do you do?",
		minAge = 13, maxAge = 50,
		baseChance = 0.3,
		cooldown = 5,
		stage = STAGE,
		category = "romance",
		tags = { "romance", "mystery", "crush" },
		choices = {
			{
				text = "Try to figure out who it is!",
				effects = {},
				feedText = "Playing detective...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 20)
						state:AddFeed("💌 Found them! It's someone really attractive! You went on a date!")
					elseif roll < 0.70 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("💌 Never figured it out. The mystery remains... kind of romantic actually.")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("💌 Turns out it was a prank from your friends. Hilarious. Not.")
					end
				end,
			},
			{
				text = "Write a letter back",
				effects = { Happiness = 8 },
				feedText = "💌 Left a response. Now you wait... this is exciting!",
			},
			{
				text = "⭐ [Celebrity] Post about it - make it content!",
				effects = { Happiness = 10, Fame = 5 },
				requiresGamepass = "CELEBRITY",
				gamepassEmoji = "⭐",
				feedText = "⭐ Fans went CRAZY trying to figure out who it was! 'Secret Admirer' is trending!",
			},
			{
				text = "👑 [Royalty] Have your guards investigate",
				effects = { Happiness = 12 },
				requiresGamepass = "ROYALTY",
				requiresFlags = { is_royalty = true },
				gamepassEmoji = "👑",
				feedText = "👑 Royal intelligence traced it to a member of a noble family! A proper courtship begins!",
			},
		},
	},
	{
		id = "premium_technology_disaster",
		title = "Phone Destroyed!",
		emoji = "📱",
		text = "Your phone just fell into water/concrete/the toilet! The screen is cracked and it won't turn on. Your ENTIRE LIFE was on that phone!",
		question = "What now?",
		minAge = 13, maxAge = 60,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		category = "random",
		tags = { "technology", "disaster", "phone" },
		choices = {
			{
				text = "Try rice trick + repair shop ($200)",
				effects = {},
				feedText = "Attempting rescue...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state.Money = math.max(0, (state.Money or 0) - 200)
						state:ModifyStat("Happiness", 10)
						state:AddFeed("📱 IT LIVES! Repair shop saved it! $200 well spent!")
					else
						state.Money = math.max(0, (state.Money or 0) - 800)
						state:ModifyStat("Happiness", -10)
						state:AddFeed("📱 Dead. Had to buy a new phone. $800 gone. Photos are lost forever.")
					end
				end,
			},
			{
				text = "Enjoy being phone-free",
				effects = { Happiness = 5, Health = 3 },
				feedText = "📱 A week without your phone. Turns out the world is... beautiful?!",
				setFlags = { digital_detox = true },
			},
			{
				text = "⚡ [God Mode] Unbreak it",
				effects = { Happiness = 15 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ Phone reassembled itself perfectly! Even the scratches are gone!",
			},
		},
	},
	{
		id = "premium_investment_opportunity",
		title = "Hot Investment Tip!",
		emoji = "📈",
		text = "A friend swears they have insider info on the next big stock/crypto. 'Trust me, it's going to the MOON!' they say.",
		question = "Do you invest?",
		minAge = 18, maxAge = 70,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		category = "finance",
		tags = { "investment", "money", "risk" },
		choices = {
			{
				text = "Invest $1,000",
				effects = {},
				feedText = "Putting money in...",
				eligibility = function(state) return (state.Money or 0) >= 1000, "Need $1,000" end,
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 1000)
					local roll = math.random()
					if roll < 0.25 then
						local profit = math.random(5000, 20000)
						state.Money = (state.Money or 0) + profit
						state:ModifyStat("Happiness", 25)
						state:AddFeed(string.format("📈 TO THE MOON! Your $1K turned into $%d! Your friend was RIGHT!", profit))
					elseif roll < 0.50 then
						state.Money = (state.Money or 0) + 2500
						state:ModifyStat("Happiness", 10)
						state:AddFeed("📈 Nice! Made $1,500 profit! Not bad!")
					else
						state:ModifyStat("Happiness", -15)
						state:AddFeed("📈 Aaand it crashed to zero. Your friend is no longer your friend.")
					end
				end,
			},
			{
				text = "Hard pass - sounds like a scam",
				effects = { Happiness = 2, Smarts = 3 },
				feedText = "📈 Wise choice. Most 'hot tips' are garbage.",
			},
			{
				text = "🔫 [Mafia] Insider trade with family connections",
				effects = { Money = 25000, Happiness = 15 },
				requiresGamepass = "MAFIA",
				requiresFlags = { in_mob = true },
				gamepassEmoji = "🔫",
				feedText = "🔫 The family has REAL insider info. Made $25K. Don't tell the SEC.",
				onResolve = function(state)
					ensureMobState(state)
					state.MobState.heat = (state.MobState.heat or 0) + 20
				end,
			},
			{
				text = "⚡ [God Mode] See the future first",
				effects = { Money = 50000, Happiness = 25 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ God Mode! Saw exactly which stocks would moon! Made $50K!",
			},
		},
	},
	-- ══════════════════════════════════════════════════════════════════════════════
	-- PRISON SUPERHERO EVENT - Premium upsell for incarcerated players
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_prison_yard_trouble",
		title = "⛓️ Trouble in the Yard",
		emoji = "⛓️",
		textVariants = {
			"Some tough inmates cornered you in the prison yard. They want your food rations and they're NOT asking nicely.",
			"The biggest guy in prison decided you looked at him wrong. He's coming your way with his crew. This is bad.",
			"A group of inmates surrounded you during yard time. 'Fresh meat,' one of them sneered. You're about to get jumped.",
		},
		text = "You're in serious danger in the prison yard. Several inmates are closing in on you.",
		question = "How do you survive this?",
		minAge = 16, maxAge = 99,
		baseChance = 0.5,
		cooldown = 3,
		stage = STAGE,
		category = "prison",
		tags = { "prison", "danger", "conflict" },
		requiresAnyFlags = { in_prison = true, incarcerated = true, in_jail = true },

		choices = {
			{
				text = "Try to talk your way out",
				effects = { Smarts = 3 },
				feedText = "Negotiating...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					if math.random(1, 100) <= (30 + math.floor(smarts / 3)) then
						safeAddFeed(state, "⛓️ Smooth talking! They backed off... for now.")
						safeModifyStat(state, "Happiness", 5)
					else
						safeAddFeed(state, "⛓️ They didn't buy it. Took a beating.")
						safeModifyStat(state, "Health", -15)
						safeModifyStat(state, "Happiness", -10)
					end
				end,
			},
			{
				text = "Fight back!",
				effects = {},
				feedText = "Throwing hands...",
				onResolve = function(state)
					if math.random(1, 100) <= 35 then
						safeAddFeed(state, "⛓️ You WON! They backed off. Respect earned!")
						safeModifyStat(state, "Happiness", 10)
						safeModifyStat(state, "Health", -10)
						ensureFlags(state)
						state.Flags.prison_respect = true
					else
						safeAddFeed(state, "⛓️ Outnumbered. Infirmary time.")
						safeModifyStat(state, "Health", -25)
						safeModifyStat(state, "Happiness", -15)
					end
				end,
			},
			{
				text = "🔫 [Mafia] Your crew handles it",
				effects = { Happiness = 12 },
				requiresGamepass = "MAFIA",
				gamepassEmoji = "🔫",
				feedText = "🔫 The family has people inside. Nobody touches you.",
			},
			{
				text = "🦸 [Premium Power] Your body reacts on its own!",
				effects = { Happiness = 20, Health = 5 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 You moved impossibly fast! They all missed! 'What ARE you?!' they gasped. Maybe you have hidden powers...",
				setFlags = { prison_powers_shown = true, power_interest = true },
			},
			{
				text = "⚡ [God Mode] They change their minds",
				effects = { Happiness = 15 },
				requiresGamepass = "GOD_MODE",
				gamepassEmoji = "⚡",
				feedText = "⚡ They suddenly stopped and walked away. Weird!",
			},
		},
	},
	-- ══════════════════════════════════════════════════════════════════════════════
	-- SUPERHERO INTEGRATION EVENTS - Upsell for free superhero players
	-- These show up for players with powers who DON'T have the gamepass
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "premium_power_surge",
		title = "⚡ Strange Power Surge!",
		emoji = "⚡",
		textVariants = {
			"Your powers just did something WEIRD. For a split second, you felt a completely different ability - like there's MORE inside you waiting to come out.",
			"During training, your powers glitched. Instead of your normal ability, something ELSE happened. Something bigger. Something you've never felt before.",
			"You had a dream about your powers. In the dream, you could do things you NEVER could before - control time, warp reality, command shadows. It felt so REAL.",
			"A strange sensation washes over you. Your powers are GROWING. You can feel untapped potential deep inside, like there's a whole other level you haven't reached yet.",
		},
		text = "Something inside you is changing. Your powers feel like they're on the edge of EVOLVING into something incredible.",
		question = "What do you do about this power surge?",
		minAge = 10, maxAge = 99,
		baseChance = 0.5,
		cooldown = 5,
		stage = STAGE,
		category = "superhero",
		tags = { "powers", "superhero", "upgrade" },
		eligibility = function(state)
			if not state or not state.Flags then return false end
			if not state.Flags.has_powers then return false end
			if not state.Flags.first_alignment_choice then return false end
			return safeNumFlag(state, "power_progress", 0) >= 5
		end,
		blockedByFlags = { in_prison = true },

		choices = {
			{
				text = "🧘 Meditate and try to understand it",
				effects = { Happiness = 5, Smarts = 3 },
				feedText = "Meditating on your powers...",
				onResolve = function(state)
					ensureFlags(state)
					state.Flags.power_progress = math.min(100, safeNumFlag(state, "power_progress", 0) + 2)
					state.Flags.superhero_progress = state.Flags.power_progress
					state.Flags.felt_power_surge = true
					state.Flags.prompt_superhero_purchase = true
					safeAddFeed(state, "🧘 You meditated deeply. The surge faded, but you feel slightly stronger. There's definitely more potential inside you...")
				end,
			},
			{
				text = "💪 Push through it - train harder!",
				effects = { Health = -3, Happiness = 8 },
				feedText = "Training through the surge...",
				onResolve = function(state)
					ensureFlags(state)
					state.Flags.power_progress = math.min(100, safeNumFlag(state, "power_progress", 0) + 3)
					state.Flags.superhero_progress = state.Flags.power_progress
					state.Flags.training_sessions = safeNumFlag(state, "training_sessions", 0) + 1
					state.Flags.prompt_superhero_purchase = true
					safeAddFeed(state, "💪 You trained hard through the surge! Your powers stabilized at a slightly higher level. But you KNOW there's WAY more potential locked inside!")
				end,
			},
			{
				text = "🦸 [Premium Power] Unlock TRUE power!",
				effects = { Happiness = 25 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 You feel a MASSIVE surge of energy! Your powers just leveled up to something INSANE! You're stronger than ever!",
				setFlags = { power_surge_unlocked = true, premium_power_path = true },
				onResolve = function(state)
					ensureFlags(state)
					state.Flags.power_progress = math.min(100, safeNumFlag(state, "power_progress", 0) + 5)
					state.Flags.superhero_progress = state.Flags.power_progress
					safeAddFeed(state, "🦸 You've unlocked your TRUE potential! Exclusive powers, nemesis system, and epic events are now part of your story!")
				end,
			},
		},
	},
	{
		id = "premium_hero_rival_appears",
		title = "😈 A Rival Appears!",
		emoji = "😈",
		textVariants = {
			"Someone with powers JUST like yours has been spotted in the city. But they're using their abilities for the OPPOSITE of what you believe in. This could get intense.",
			"News reports are talking about a new powered individual. They're powerful, they're dangerous, and they seem to be targeting areas YOU protect.",
			"You feel it before you see them - another powered person, watching you from across the city. They smile. It's not a friendly smile.",
		},
		text = "A powerful rival has appeared. They have abilities that mirror yours, but they stand for everything you oppose.",
		question = "A rival is emerging. What do you do?",
		minAge = 14, maxAge = 99,
		baseChance = 0.4,
		cooldown = 8,
		oneTime = true,
		stage = STAGE,
		category = "superhero",
		tags = { "powers", "superhero", "nemesis", "rival" },
		eligibility = function(state)
			if not state or not state.Flags then return false end
			if not state.Flags.has_powers then return false end
			if state.Flags.has_nemesis then return false end
			return safeNumFlag(state, "power_progress", 0) >= 15
		end,
		blockedByFlags = { in_prison = true },

		choices = {
			{
				text = "🔍 Investigate who they are",
				effects = { Smarts = 5, Happiness = 3 },
				feedText = "Investigating the rival...",
				onResolve = function(state)
					ensureFlags(state)
					state.Flags.rival_awareness = true
					state.Flags.power_progress = math.min(100, safeNumFlag(state, "power_progress", 0) + 2)
					state.Flags.superhero_progress = state.Flags.power_progress
					state.Flags.prompt_superhero_purchase = true
					safeAddFeed(state, "🔍 You did some digging. This rival is REAL and they're getting stronger. You need to be ready for when you finally meet face to face.")
				end,
			},
			{
				text = "💪 Train harder - I need to be ready",
				effects = { Health = -5, Happiness = 5 },
				feedText = "Preparing for the confrontation...",
				onResolve = function(state)
					ensureFlags(state)
					state.Flags.power_progress = math.min(100, safeNumFlag(state, "power_progress", 0) + 4)
					state.Flags.superhero_progress = state.Flags.power_progress
					state.Flags.training_sessions = safeNumFlag(state, "training_sessions", 0) + 1
					state.Flags.rival_awareness = true
					safeAddFeed(state, "💪 You trained like your life depends on it - because it might. When you meet this rival, you'll be READY.")
				end,
			},
			{
				text = "🦸 [Premium Power] Get a Nemesis!",
				effects = { Happiness = 20 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 This rival is OBSESSED with you! They won't stop until one of you is finished. The ultimate showdown is coming!",
				setFlags = { rival_awareness = true },
				onResolve = function(state)
					ensureFlags(state)
					state.Flags.power_progress = math.min(100, safeNumFlag(state, "power_progress", 0) + 5)
					state.Flags.superhero_progress = state.Flags.power_progress
					state.Flags.nemesis_system_teased = true
					safeAddFeed(state, "🦸 Your nemesis is out there. They HATE you. This rivalry will define your story!")
				end,
			},
		},
	},
	{
		id = "premium_team_opportunity",
		title = "🦸‍♂️ Powered People Unite!",
		emoji = "🦸‍♂️",
		text = function(state)
			local flags = state and state.Flags or {}
			if flags.hero_path or flags.is_hero then
				return "Other heroes have been watching your work. They're impressed. A group of powered individuals wants to form a TEAM with you as a founding member. Together, you could protect the entire region!"
			elseif flags.villain_path or flags.is_villain then
				return "Other powered criminals have noticed your operations. They want to form an ALLIANCE. Together, you could control the entire city. No hero could stop you."
			else
				return "Other powered people have reached out. They want to form a group - whether for good or for personal gain, having allies with powers changes EVERYTHING."
			end
		end,
		question = "Other powered people want to join forces with you!",
		minAge = 16, maxAge = 99,
		baseChance = 0.4,
		cooldown = 10,
		oneTime = true,
		stage = STAGE,
		category = "superhero",
		tags = { "powers", "superhero", "team" },
		eligibility = function(state)
			if not state or not state.Flags then return false end
			if not state.Flags.has_powers then return false end
			if state.Flags.has_team then return false end
			return safeNumFlag(state, "power_progress", 0) >= 35
		end,
		blockedByFlags = { in_prison = true },

		choices = {
			{
				text = "🤝 Meet with them - see what they want",
				effects = { Happiness = 8, Smarts = 3 },
				feedText = "Meeting potential allies...",
				onResolve = function(state)
					ensureFlags(state)
					state.Flags.met_other_powered = true
					state.Flags.power_progress = math.min(100, safeNumFlag(state, "power_progress", 0) + 3)
					state.Flags.superhero_progress = state.Flags.power_progress
					state.Flags.prompt_superhero_purchase = true
					safeAddFeed(state, "🤝 You met with them. They're legit - real powers, real skills. Having a team could change everything. But can you trust them?")
				end,
			},
			{
				text = "❌ I work alone - always have, always will",
				effects = { Happiness = -3 },
				setFlags = { lone_wolf = true },
				feedText = "Staying solo...",
				onResolve = function(state)
					safeAddFeed(state, "❌ You turned them down. Some are disappointed, others respect it. You fly solo. For now.")
				end,
			},
			{
				text = "🦸 [Premium Power] Build a Team!",
				effects = { Happiness = 20 },
				requiresGamepass = "SUPERHERO",
				gamepassEmoji = "🦸",
				feedText = "🦸 They have powers too! Together you could be UNSTOPPABLE! Time to build a team and a secret headquarters!",
				setFlags = { met_other_powered = true },
				onResolve = function(state)
					ensureFlags(state)
					state.Flags.power_progress = math.min(100, safeNumFlag(state, "power_progress", 0) + 5)
					state.Flags.superhero_progress = state.Flags.power_progress
					state.Flags.team_system_teased = true
					safeAddFeed(state, "🦸 Your team is forming! Together you're UNSTOPPABLE. Time to build a secret HQ!")
				end,
			},
		},
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- POST-PROCESSOR: Wrap SPECIFIC events with rotation system.
-- ONLY events where premium choices were restored (previously removed to fit
-- the 5-choice mobile limit) get rotation. Other events stay untouched.
-- ═══════════════════════════════════════════════════════════════════════════════
local ROTATION_EVENTS = {
	premium_dream_big = true,
	premium_career_day_dream = true,
	premium_magic_wish = true,
	premium_special_opportunity = true,
	premium_dream_wedding = true,
	premium_mugged = true,
	premium_exclusive_party = true,
	premium_teen_future = true,
}

for _, event in ipairs(PremiumIntegratedEvents.events) do
	if ROTATION_EVENTS[event.id] then
		local choices = event.choices
		if type(choices) == "table" and #choices > MAX_CHOICES then
			local frozenChoices = choices
			event.choices = function(state)
				return applyChoiceRotation(frozenChoices, state)
			end
		end
	end
end

return PremiumIntegratedEvents
