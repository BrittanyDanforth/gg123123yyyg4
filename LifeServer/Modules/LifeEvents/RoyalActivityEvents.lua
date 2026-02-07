-- RoyalActivityEvents.lua
-- BitLife-style event cards for Royal activities
-- Premium events for Royalty gamepass holders

local RoyalActivityEvents = {}

-- ═══════════════════════════════════════════════════════════════════════════════
-- HELPER FUNCTIONS (CRITICAL FIX: Nil-safe operations)
-- ═══════════════════════════════════════════════════════════════════════════════
local function safeModifyStat(state, stat, amount)
	if state and state.ModifyStat then
		state:ModifyStat(stat, amount)
	elseif state and state.Stats then
		state.Stats[stat] = math.clamp((state.Stats[stat] or 50) + amount, 0, 100)
	elseif state then
		state[stat] = math.clamp((state[stat] or 50) + amount, 0, 100)
	end
end

local function safeAddFeed(state, message)
	if state and state.AddFeed then
		state:AddFeed(message)
	end
end

-- CRITICAL FIX: Check if player is actually royalty
local function isActiveRoyal(state)
	if not state then return false end
	
	-- Check flags for royalty status
	-- CRITICAL FIX: Also check royal_birth for consistency with other files!
	local flags = state.Flags or {}
	if flags.is_royalty or flags.royal_by_marriage or flags.born_royal or flags.royal_birth or flags.is_royal then
		return true
	end
	
	-- Check RoyalState
	if state.RoyalState and state.RoyalState.isRoyal then
		return true
	end
	
	return false
end

-- CRITICAL FIX: Check if player can do royal activities (not in prison!)
local function canDoRoyalActivities(state)
	if not state then return false end
	if not isActiveRoyal(state) then return false end
	
	local flags = state.Flags or {}
	-- Can't do royal duties from prison!
	if flags.in_prison or flags.incarcerated or flags.in_jail then
		return false
	end
	
	return true
end

-- CRITICAL FIX: Get royal rank for activity eligibility
local function getRoyalRank(state)
	if not state then return 0 end
	if state.RoyalState and state.RoyalState.rank then
		return state.RoyalState.rank
	end
	return state.RoyalRank or 1
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- ROYAL DUTIES
-- ═══════════════════════════════════════════════════════════════════════════════
RoyalActivityEvents.RoyalDuty = {
	-- CRITICAL FIX: Category-wide eligibility - must be royalty!
	eligibility = canDoRoyalActivities,
	blockedByFlags = { in_prison = true, incarcerated = true, in_jail = true, dead = true, is_dead = true },
	-- CRITICAL FIX: Use requiresAnyFlags, not requiresFlags!
	-- BUG FIX: requiresFlags requires ALL flags to be true (almost never happens!)
	-- A player will have ONE of these flags, not all four at once!
	requiresAnyFlags = { is_royalty = true, born_royal = true, royal_by_marriage = true, is_royal = true },
	minAge = 16, -- Must be at least 16 for royal duties
	{
		id = "royal_charity_gala",
		title = "👑 Royal Charity Party",
		emoji = "👑",
		weight = 25,
		texts = {
			"You went to a fancy charity party as the special guest!",
			"The royal family hosted a charity event and everyone was watching you.",
			"Important guests from around the world came to the royal charity event.",
		},
		effects = { Happiness = {5, 15}, Fame = {3, 8} },
		choices = {
			{ 
			text = "💰 Make a large donation ($10,000)", 
			feed = "Your generosity made headlines!", 
			cost = 10000, 
			effects = { Fame = 15, Happiness = 10 },
			royaltyEffect = { popularity = 10, favor = 8, dutiesCompleted = 1 },
			-- CRITICAL FIX: Money eligibility check with helpful message
			eligibility = function(state) return (state.Money or 0) >= 10000, "💸 Need $10,000 for donation" end,
		},
			{ text = "📢 Give a speech", feed = "Your speech moved the audience.", effects = { Fame = 8 }, royaltyEffect = { popularity = 5, favor = 5, dutiesCompleted = 1 } },
			{ text = "🤝 Make friends with other important people", feed = "You made valuable connections.", royaltyEffect = { popularity = 3, favor = 3, dutiesCompleted = 1 } },
		},
	},
	{
		id = "royal_state_visit",
		title = "🏰 Official Visit",
		emoji = "🏰",
		weight = 20,
		texts = {
			"You represented the royal family on an official country visit.",
			"Important guests from another country arrived and you were part of the welcome party.",
		},
		effects = { Happiness = {3, 10}, Fame = {5, 12} },
		choices = {
			{ text = "🎩 Be on your best behavior", feed = "You were the picture of royal grace.", effects = { Fame = 8 }, royaltyEffect = { popularity = 8, favor = 6, dutiesCompleted = 1 } },
			{ text = "😊 Be super friendly and welcoming", feed = "Your warmth impressed the visitors.", effects = { Happiness = 10 }, royaltyEffect = { popularity = 10, favor = 7, dutiesCompleted = 1 } },
			{ text = "😎 Show off your amazing country", feed = "You gave them an impressive tour.", royaltyEffect = { popularity = 5, favor = 5, dutiesCompleted = 1 } },
		},
	},
	{
		id = "royal_scandal_rumor",
		title = "📰 Royal Scandal!",
		emoji = "📰",
		weight = 15,
		texts = {
			"The tabloids published a scandalous story about you!",
			"Paparazzi caught something embarrassing on camera.",
			"Rumors are spreading through the royal court about your behavior.",
		},
		effects = { Happiness = {-10, -20}, Fame = {-5, 10} },
		category = "disaster",
		choices = {
			{ text = "🗞️ Issue a statement", feed = "You addressed the rumors directly.", effects = { Fame = 5 }, royaltyEffect = { popularity = 5, favor = 3 } },
			{ text = "🤫 Stay silent", feed = "You let the rumors die down on their own.", royaltyEffect = { popularity = -2, favor = 1 } },
			{ 
			text = "⚖️ Take them to court for lying ($50,000)", 
			feed = "Your lawyers are on it.", 
			cost = 50000, 
			effects = { Fame = 10 },
			royaltyEffect = { popularity = 8, favor = 4 },
			-- CRITICAL FIX: Money eligibility check with helpful message
			eligibility = function(state) return (state.Money or 0) >= 50000, "💸 Need $50,000 for lawyers" end,
		},
		},
	},
	{
		id = "royal_ceremony",
		title = "🎖️ Royal Ceremony",
		emoji = "🎖️",
		weight = 25,
		texts = {
			"You participated in an important royal ceremony.",
			"A traditional royal ritual required your presence.",
			"You bestowed honors on deserving citizens in a grand ceremony.",
		},
		effects = { Happiness = {8, 18}, Fame = {5, 12} },
		choices = {
			{ text = "👑 Embrace tradition", feed = "You performed flawlessly.", effects = { Fame = 8 }, royaltyEffect = { popularity = 8, favor = 6, dutiesCompleted = 1 } },
			{ text = "💭 Modernize it a bit", feed = "Your fresh approach was noticed.", effects = { Happiness = 5 }, royaltyEffect = { popularity = 5, favor = 4, dutiesCompleted = 1 } },
		},
	},
	{
		id = "royal_public_appearance",
		title = "👋 Public Appearance",
		emoji = "👋",
		weight = 30,
		texts = {
			"Crowds gathered to see you during a public walkabout.",
			"You made an appearance at a local community event.",
			"Citizens lined the streets to catch a glimpse of royalty.",
		},
		effects = { Happiness = {5, 12}, Fame = {2, 8} },
		choices = {
			{ text = "🤝 Shake hands with everyone", feed = "The people loved your accessibility!", effects = { Fame = 8, Happiness = 8 }, royaltyEffect = { popularity = 12, favor = 7, dutiesCompleted = 1 } },
			{ text = "👶 Hold a baby", feed = "The photo went viral!", effects = { Fame = 12 }, royaltyEffect = { popularity = 15, favor = 8, dutiesCompleted = 1 } },
			{ text = "🚗 Wave from the car", feed = "You maintained proper royal distance.", royaltyEffect = { popularity = 3, favor = 3, dutiesCompleted = 1 } },
		},
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- ROYAL LEISURE
-- ═══════════════════════════════════════════════════════════════════════════════
RoyalActivityEvents.RoyalLeisure = {
	-- CRITICAL FIX: Category-wide eligibility - must be royalty!
	eligibility = canDoRoyalActivities,
	blockedByFlags = { in_prison = true, incarcerated = true, in_jail = true, dead = true, is_dead = true },
	-- CRITICAL FIX: Use requiresAnyFlags - player has ONE of these flags, not all!
	requiresAnyFlags = { is_royalty = true, born_royal = true, royal_by_marriage = true, is_royal = true },
	minAge = 10, -- Leisure activities from age 10
	{
		id = "royal_polo",
		title = "🏇 Polo Match",
		emoji = "🏇",
		weight = 25,
		texts = {
			"You played polo with other nobles today.",
			"The annual royal polo tournament is happening.",
		},
		effects = { Happiness = {10, 20}, Health = {2, 8} },
		choices = {
			{ text = "🏆 Play to win", feed = "You showed impressive riding skills!", effects = { Fame = 5 }, royaltyEffect = { popularity = 5, favor = 3 } },
			{ text = "🤝 Play for fun", feed = "Everyone had a wonderful time.", effects = { Happiness = 10 }, royaltyEffect = { popularity = 3, favor = 2 } },
		},
	},
	{
		id = "royal_hunt",
		title = "🦊 Royal Hunt",
		emoji = "🦌",
		weight = 15,
		texts = {
			"A traditional royal hunt was organized on the palace grounds.",
			"Noble guests joined you for a day of hunting.",
		},
		effects = { Happiness = {5, 15}, Health = {3, 8} },
		choices = {
			{ text = "🎯 Hunt traditionally", feed = "A successful hunt!", effects = { Health = 5 }, royaltyEffect = { popularity = 3, favor = 2 } },
			{ text = "📷 Photo hunt only", feed = "You captured wildlife on camera instead.", effects = { Happiness = 8 }, royaltyEffect = { popularity = 5, favor = 3 } },
			{ text = "🦌 Release the animals", feed = "You're known as the compassionate royal.", effects = { Fame = 5 }, royaltyEffect = { popularity = 8, favor = 4 } },
		},
	},
	{
		id = "royal_yacht",
		title = "⛵ Royal Yacht",
		emoji = "⛵",
		weight = 20,
		texts = {
			"You spent the day on the royal yacht.",
			"The family took the yacht for a cruise around the coast.",
		},
		effects = { Happiness = {15, 25} },
		choices = {
			{ text = "🎉 Host a party", feed = "Quite the royal gathering!", effects = { Happiness = 15, Fame = 5 }, royaltyEffect = { popularity = 5, favor = 3 } },
			{ text = "☀️ Relax privately", feed = "Peace and quiet at last.", royaltyEffect = { popularity = 0, favor = 1 } },
		},
	},
	{
		id = "royal_ball",
		title = "💃 Royal Ball",
		emoji = "💃",
		weight = 20,
		texts = {
			"A magnificent ball was held at the palace.",
			"Nobles and diplomats from across the realm gathered for dancing.",
		},
		effects = { Happiness = {12, 22}, Fame = {3, 10} },
		choices = {
			{ text = "💃 Dance the night away", feed = "You were the belle of the ball!", effects = { Happiness = 15 }, royaltyEffect = { popularity = 8, favor = 4 } },
			{ text = "👑 Make royal observations", feed = "You watched and networked strategically.", effects = { Fame = 8 }, royaltyEffect = { popularity = 5, favor = 3 } },
			{ text = "💕 Find a dance partner", feed = "You shared several dances with someone special...", effects = { Happiness = 20 }, royaltyEffect = { popularity = 10, favor = 5 } },
		},
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- ROYAL POLITICS
-- ═══════════════════════════════════════════════════════════════════════════════
RoyalActivityEvents.RoyalPolitics = {
	-- CRITICAL FIX: Category-wide eligibility - must be royalty!
	eligibility = canDoRoyalActivities,
	blockedByFlags = { in_prison = true, incarcerated = true, in_jail = true, dead = true, is_dead = true },
	-- CRITICAL FIX: Use requiresAnyFlags - player has ONE of these flags, not all!
	requiresAnyFlags = { is_royalty = true, born_royal = true, royal_by_marriage = true, is_royal = true },
	minAge = 18, -- Must be adult for political activities
	{
		id = "royal_council",
		title = "🏛️ Royal Council",
		emoji = "🏛️",
		weight = 25,
		texts = {
			"The Royal Council convened to discuss important matters of state.",
			"Advisors gathered to brief you on political situations.",
		},
		effects = { Smarts = {3, 8}, Happiness = {-2, 5} },
		choices = {
			{ text = "📋 Listen carefully", feed = "You're well-informed on state matters.", effects = { Smarts = 5 }, royaltyEffect = { popularity = 3, favor = 4, dutiesCompleted = 1 } },
			{ text = "💬 Share your opinion", feed = "Your input was noted by the council.", effects = { Fame = 3 }, royaltyEffect = { popularity = 5, favor = 5, dutiesCompleted = 1 } },
			{ text = "😴 Zone out", feed = "Politics can be so boring...", effects = { Happiness = -5 }, royaltyEffect = { popularity = -2, favor = 1 } },
		},
	},
	{
		id = "royal_decree",
		-- CRITICAL FIX: Kid-friendly wording - "decree" is confusing
		title = "📜 Royal Order",
		emoji = "📜",
		weight = 15,
		-- CRITICAL FIX: Lower requirement to rank 1+ so new royalty can participate
		-- (Higher ranks get more impactful decrees)
		condition = function(state) return getRoyalRank(state) >= 1 end,
		minAge = 21, -- Must be adult to make royal orders
		texts = {
			-- CRITICAL FIX: Kid-friendly wording
			"You can make an official royal order that everyone must follow!",
			"The people are waiting to hear your royal announcement.",
			"Your helpers have some ideas for new rules you could make.",
		},
		effects = { Fame = {5, 15} },
		choices = {
			{ 
				text = "💰 Lower taxes", 
				feed = "The people rejoice at your generosity!", 
				effects = { Fame = 15, Happiness = 10 },
				royaltyEffect = { popularity = 15, favor = 10, dutiesCompleted = 1 },
				setFlags = { issued_tax_decree = true },
			},
			{ 
				text = "🏛️ Fund public works", 
				feed = "Infrastructure improves across the kingdom.", 
				effects = { Fame = 10 },
				royaltyEffect = { popularity = 10, favor = 8, dutiesCompleted = 1 },
				setFlags = { issued_public_works_decree = true },
			},
			{ 
				text = "🎉 Declare a holiday", 
				feed = "Everyone celebrates the new royal holiday!", 
				effects = { Fame = 12, Happiness = 15 },
				royaltyEffect = { popularity = 12, favor = 8, dutiesCompleted = 1 },
				setFlags = { issued_holiday_decree = true },
			},
			{
				text = "📚 Expand education access",
				feed = "New schools and scholarships for the people!",
				effects = { Fame = 12, Smarts = 3 },
				royaltyEffect = { popularity = 12, favor = 9, dutiesCompleted = 1 },
				setFlags = { issued_education_decree = true },
			},
		},
	},
	{
		id = "royal_succession_drama",
		title = "👑 Royal Drama!",
		emoji = "👑",
		weight = 10,
		texts = {
			"People at the palace are talking about who will become ruler next...",
			"A distant relative says they should be ruler instead of you!",
		},
		effects = { Happiness = {-10, -5} },
		category = "drama",
		choices = {
			{ text = "⚔️ Stand up for yourself", feed = "You made it clear you deserve your position.", effects = { Fame = 5 }, royaltyEffect = { popularity = 5, favor = 4 } },
			{ text = "🤝 Find friends to support you", feed = "You got people on your side.", royaltyEffect = { popularity = 3, favor = 3 } },
			{ text = "🙏 Stay calm and ignore it", feed = "You refused to get into silly arguments.", effects = { Happiness = 5 }, royaltyEffect = { popularity = 2, favor = 2 } },
		},
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- ROYAL EDUCATION
-- ═══════════════════════════════════════════════════════════════════════════════
RoyalActivityEvents.RoyalEducation = {
	-- CRITICAL FIX: Category-wide eligibility - must be royalty!
	eligibility = canDoRoyalActivities,
	blockedByFlags = { in_prison = true, incarcerated = true, in_jail = true, dead = true, is_dead = true },
	-- CRITICAL FIX: Use requiresAnyFlags - player has ONE of these flags, not all!
	requiresAnyFlags = { is_royalty = true, born_royal = true, royal_by_marriage = true, is_royal = true },
	minAge = 5, -- Education starts young for royalty
	maxAge = 25, -- Education activities until mid-20s
	{
		id = "royal_tutor",
		title = "📚 Royal Tutor Session",
		emoji = "📚",
		weight = 30,
		texts = {
			"Your royal tutor arrived for your private lessons.",
			"The finest educators in the kingdom are teaching you today.",
		},
		effects = { Smarts = {5, 12}, Happiness = {-2, 5} },
		choices = {
			{ text = "📖 Study diligently", feed = "You impressed your tutor.", effects = { Smarts = 8 }, royaltyEffect = { popularity = 3, favor = 4 } },
			{ text = "❓ Ask many questions", feed = "Your curiosity serves you well.", effects = { Smarts = 10, Happiness = 3 }, royaltyEffect = { popularity = 5, favor = 5 } },
			{ text = "😴 Daydream", feed = "Royal lessons can be tedious...", effects = { Happiness = -3 }, royaltyEffect = { popularity = -1, favor = 1 } },
		},
	},
	{
		id = "royal_languages",
		title = "🌍 Language Lessons",
		emoji = "🌍",
		weight = 20,
		texts = {
			"Time for your language lessons!",
			"Learning other languages helps you talk to people from different countries.",
			"Your royal language teacher has arrived for today's lesson.",
		},
		effects = { Smarts = {3, 8} },
		choices = {
			{ 
				text = "🇫🇷 Learn French", 
				feed = "Très bien! You're becoming fluent in the language of diplomacy.", 
				effects = { Smarts = 5 },
				royaltyEffect = { popularity = 3, favor = 3 },
				setFlags = { speaks_french = true, multilingual = true },
			},
			{ 
				text = "🇪🇸 Learn Spanish", 
				feed = "¡Excelente! Spanish will serve you well in many countries.", 
				effects = { Smarts = 5 },
				royaltyEffect = { popularity = 3, favor = 3 },
				setFlags = { speaks_spanish = true, multilingual = true },
			},
			{ 
				text = "🇯🇵 Learn Japanese", 
				feed = "素晴らしい! A challenging but rewarding language.", 
				effects = { Smarts = 6 },
				setFlags = { speaks_japanese = true, multilingual = true },
			},
			{
				text = "🇩🇪 Learn German",
				feed = "Wunderbar! German opens doors in business and diplomacy.",
				effects = { Smarts = 5 },
				setFlags = { speaks_german = true, multilingual = true },
			},
		},
	},
	{
		id = "royal_etiquette",
		title = "🎩 Royal Manners Training",
		emoji = "🎩",
		weight = 25,
		texts = {
			-- CRITICAL FIX: Kid-friendly wording
			"Your royal manners teacher is teaching you how to act properly.",
			"Table manners, how to greet people, and being polite are today's lessons.",
		},
		effects = { Smarts = {2, 5}, Looks = {1, 4} },
		choices = {
			{ text = "✨ Practice perfectly", feed = "You're the model of royal grace.", effects = { Fame = 3 } },
			{ text = "🙄 It's all so boring", feed = "You went through the motions.", effects = { Happiness = -3 } },
		},
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- HELPER FUNCTIONS
-- ═══════════════════════════════════════════════════════════════════════════════

function RoyalActivityEvents.getRandomEvent(activityType, state)
	local events = RoyalActivityEvents[activityType]
	if not events then return nil end
	
	-- Get player age for age-based filtering
	local playerAge = state and (state.Age or (state.Stats and state.Stats.Age) or 18) or 18
	
	-- CRITICAL FIX: Check category-wide eligibility first
	if events.eligibility and not events.eligibility(state) then
		return nil
	end
	
	-- CRITICAL FIX: Check category-wide blocked flags
	if events.blockedByFlags and state and state.Flags then
		for flag, _ in pairs(events.blockedByFlags) do
			if state.Flags[flag] then
				return nil -- Blocked by flag
			end
		end
	end
	
	-- CRITICAL FIX: Check category-wide age restrictions
	if events.minAge and playerAge < events.minAge then
		return nil -- Too young for this category
	end
	if events.maxAge and playerAge > events.maxAge then
		return nil -- Too old for this category
	end
	
	-- CRITICAL FIX: Check required flags (any of them)
	if events.requiresFlags and state then
		local flags = state.Flags or {}
		local hasRequired = false
		for flag, _ in pairs(events.requiresFlags) do
			if flags[flag] then
				hasRequired = true
				break
			end
		end
		-- Also check via isActiveRoyal helper
		if not hasRequired and not isActiveRoyal(state) then
			return nil
		end
	end
	
	local validEvents = {}
	local totalWeight = 0
	
	for _, event in ipairs(events) do
		local valid = true
		
		-- Check event-level condition function
		if event.condition and not event.condition(state) then
			valid = false
		end
		
		-- CRITICAL FIX: Check event-level age restrictions
		if valid and event.minAge and playerAge < event.minAge then
			valid = false
		end
		if valid and event.maxAge and playerAge > event.maxAge then
			valid = false
		end
		
		-- CRITICAL FIX: Check event-level blocked flags
		if valid and event.blockedByFlags and state and state.Flags then
			for flag, _ in pairs(event.blockedByFlags) do
				if state.Flags[flag] then
					valid = false
					break
				end
			end
		end
		
		-- CRITICAL FIX: Check event-level required flags
		if valid and event.requiresFlags and state and state.Flags then
			local hasFlag = false
			for flag, _ in pairs(event.requiresFlags) do
				if state.Flags[flag] then
					hasFlag = true
					break
				end
			end
			if not hasFlag then
				valid = false
			end
		end
		
		if valid then
			table.insert(validEvents, event)
			totalWeight = totalWeight + (event.weight or 10)
		end
	end
	
	if #validEvents == 0 then return nil end
	
	-- Weighted random selection
	local roll = math.random(totalWeight)
	local cumWeight = 0
	
	for _, event in ipairs(validEvents) do
		cumWeight = cumWeight + (event.weight or 10)
		if roll <= cumWeight then
			-- Return a copy with random text selected
			local eventCopy = {}
			for k, v in pairs(event) do
				eventCopy[k] = v
			end
			
			if eventCopy.texts and #eventCopy.texts > 0 then
				eventCopy.text = eventCopy.texts[math.random(#eventCopy.texts)]
			end
			
			return eventCopy
		end
	end
	
	return validEvents[1]
end

function RoyalActivityEvents.applyEffects(state, effects)
	if not effects or not state then return state end
	
	for stat, value in pairs(effects) do
		-- CRITICAL FIX: Handle different stat locations (Stats table vs direct)
		local currentValue = 50
		if state.Stats and state.Stats[stat] ~= nil then
			currentValue = state.Stats[stat]
		elseif state[stat] ~= nil then
			currentValue = state[stat]
		end
		
		local change = 0
		if type(value) == "table" then
			change = math.random(value[1], value[2])
		else
			change = value
		end
		
		-- CRITICAL FIX: Handle special stats like Fame and Money differently
		if stat == "Fame" then
			state.Fame = math.max(0, (state.Fame or 0) + change)
		elseif stat == "Money" then
			state.Money = math.max(0, (state.Money or 0) + change)
		elseif state.Stats then
			state.Stats[stat] = math.clamp((state.Stats[stat] or currentValue) + change, 0, 100)
		else
			state[stat] = math.clamp((state[stat] or currentValue) + change, 0, 100)
		end
	end
	
	return state
end

-- CRITICAL FIX: Process choice costs safely
function RoyalActivityEvents.processChoiceCost(state, choice)
	if not choice or not choice.cost then return true, nil end
	if not state then return false, "Invalid state" end
	
	local cost = choice.cost
	local money = state.Money or 0
	
	if money < cost then
		return false, string.format("You need $%s but only have $%s", 
			tostring(cost), tostring(math.floor(money)))
	end
	
	state.Money = money - cost
	return true, nil
end

-- CRITICAL FIX: Check if player can afford a choice (without deducting)
function RoyalActivityEvents.canAffordChoice(state, choice)
	if not choice or not choice.cost then return true end
	if not state then return false end
	
	local cost = choice.cost
	local money = state.Money or 0
	
	return money >= cost
end

-- CRITICAL FIX: Check choice eligibility with proper error messages
function RoyalActivityEvents.checkChoiceEligibility(state, choice)
	if not choice then return false, "Invalid choice" end
	if not state then return false, "Invalid state" end
	
	-- Check cost eligibility
	if choice.cost then
		local money = state.Money or 0
		if money < choice.cost then
			return false, string.format("💸 You need $%s (you have $%s)", 
				tostring(choice.cost), tostring(math.floor(money)))
		end
	end
	
	-- Check custom eligibility function
	if choice.eligibility then
		local eligible = choice.eligibility(state)
		if not eligible then
			return false, choice.eligibilityMessage or "You don't meet the requirements"
		end
	end
	
	-- Check required flags
	if choice.requiresFlags and state.Flags then
		for flag, _ in pairs(choice.requiresFlags) do
			if not state.Flags[flag] then
				return false, choice.requiresFlagsMessage or "Missing requirement"
			end
		end
	end
	
	-- Check blocked flags
	if choice.blockedByFlags and state.Flags then
		for flag, _ in pairs(choice.blockedByFlags) do
			if state.Flags[flag] then
				return false, choice.blockedMessage or "This option is not available"
			end
		end
	end
	
	-- Check age requirement
	local playerAge = state.Age or (state.Stats and state.Stats.Age) or 18
	if choice.minAge and playerAge < choice.minAge then
		return false, string.format("You must be at least %d years old", choice.minAge)
	end
	if choice.maxAge and playerAge > choice.maxAge then
		return false, string.format("You must be under %d years old", choice.maxAge)
	end
	
	return true, nil
end

-- CRITICAL FIX: Process choice and apply all effects
function RoyalActivityEvents.processChoice(state, choice)
	if not state or not choice then return false, "Invalid parameters" end
	
	-- Check eligibility first
	local eligible, errorMsg = RoyalActivityEvents.checkChoiceEligibility(state, choice)
	if not eligible then
		return false, errorMsg
	end
	
	-- Deduct cost if any
	if choice.cost then
		local success, costError = RoyalActivityEvents.processChoiceCost(state, choice)
		if not success then
			return false, costError
		end
	end
	
	-- Apply effects
	if choice.effects then
		RoyalActivityEvents.applyEffects(state, choice.effects)
	end
	
	-- Set flags
	if choice.setFlags and state.Flags then
		for flag, value in pairs(choice.setFlags) do
			state.Flags[flag] = value
		end
	end
	
	-- Apply royalty-specific effects
	if choice.royaltyEffect then
		state.RoyalState = state.RoyalState or {}
		state.Flags = state.Flags or {}
		
		if choice.royaltyEffect.popularity then
			state.RoyalState.popularity = (state.RoyalState.popularity or 50) + choice.royaltyEffect.popularity
		end
		if choice.royaltyEffect.dutiesCompleted then
			state.RoyalState.dutiesCompleted = (state.RoyalState.dutiesCompleted or 0) + choice.royaltyEffect.dutiesCompleted
		end
		-- CRITICAL FIX #502: Handle favor for stage progression!
		-- Bug: Royal activities never increased royal_favor so players couldn't progress!
		if choice.royaltyEffect.favor then
			state.Flags.royal_favor = (type(state.Flags.royal_favor) == "number" and state.Flags.royal_favor or 0) + choice.royaltyEffect.favor
			state.Flags.royal_progress = state.Flags.royal_favor
			state.RoyalState.favor = state.Flags.royal_favor
		end
		if choice.royaltyEffect.royal_favor then
			state.Flags.royal_favor = (type(state.Flags.royal_favor) == "number" and state.Flags.royal_favor or 0) + choice.royaltyEffect.royal_favor
			state.Flags.royal_progress = state.Flags.royal_favor
			state.RoyalState.favor = state.Flags.royal_favor
		end
	end
	
	return true, choice.feed or "Action completed."
end

return RoyalActivityEvents
