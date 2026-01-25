--[[
	GovernmentCareerEvents.lua
	AAA-quality BitLife-style career events for Government/Public Service paths.
	Randomized outcomes. Player choices affect probabilities, but outcomes are still uncertain.

	Covers:
	- Postal Worker
	- DMV Clerk
	- Social Worker
	- Firefighter / Fire Captain
	- City Council / Mayor / Senator / President
	- Diplomat
	- Government Administrator

	NOTE: Police/FBI/CIA are covered by PoliceEvents and IntelligenceCareerEvents

	EXPECTED STATE API (supports both styles):
	- state:ModifyStat(statName, delta)   (optional)
	- state:AddFeed(text)                 (optional)
	- state.Flags table
	- state.Money number
	- state.CurrentJob { id, name, category, salary, company }

	Module shape:
	GovernmentCareerEvents.events = { ... }
	return GovernmentCareerEvents
]]

local GovernmentCareerEvents = {}

-- ═══════════════════════════════════════════════════════════════════════════════
-- SAFE HELPERS (so events can't crash backend)
-- ═══════════════════════════════════════════════════════════════════════════════

local RANDOM = Random.new()

local function ensureFlags(state)
	state.Flags = state.Flags or {}
	return state.Flags
end

local function clamp(v, a, b)
	if v < a then return a end
	if v > b then return b end
	return v
end

local function getStatsTable(state)
	state.Stats = state.Stats or {}
	return state.Stats
end

local function addStat(state, key, delta)
	local stats = getStatsTable(state)
	local current = stats[key]
	if type(current) ~= "number" then
		current = state[key]
	end
	if type(current) ~= "number" then
		current = 50
	end
	local nextVal = clamp(current + delta, 0, 100)
	stats[key] = nextVal
	state[key] = nextVal
end

local function addMoney(state, amount)
	state.Money = (state.Money or 0) + amount
end

local function addFeed(state, msg)
	if not msg or msg == "" then return end
	if state.AddFeed then
		state:AddFeed(msg)
	else
		state.PendingFeed = state.PendingFeed and (state.PendingFeed .. " " .. msg) or msg
	end
end

local function modStatIfPossible(state, key, delta)
	if state.ModifyStat then
		state:ModifyStat(key, delta)
	else
		addStat(state, key, delta)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- JOB CATEGORY CHECKS
-- ═══════════════════════════════════════════════════════════════════════════════

local GOVT_JOB_IDS = {
	postal_worker = true,
	dmv_clerk = true,
	social_worker = true,
	probation_officer = true,
	firefighter = true,
	fire_captain = true,
	city_council = true,
	mayor = true,
	senator = true,
	president = true,
	diplomat = true,
	government_admin = true,
}

-- Police jobs are handled by PoliceEvents
local POLICE_JOB_IDS = {
	police_officer = true,
	detective = true,
	police_chief = true,
	fbi_agent = true,
	cia_agent = true,
}

local function isGovernmentJob(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	-- Exclude police (handled separately)
	if POLICE_JOB_IDS[jobId] then return false end
	if GOVT_JOB_IDS[jobId] then return true end
	-- Check category
	local cat = state.CurrentJob.category
	if cat == "government" then
		-- But exclude police
		return not POLICE_JOB_IDS[jobId]
	end
	return false
end

local function isFirefighter(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "firefighter" or jobId == "fire_captain"
end

local function isPolitician(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "city_council" or jobId == "mayor" or jobId == "senator" or jobId == "president"
end

local function isPostalWorker(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "postal_worker"
end

local function isSocialWorker(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "social_worker" or jobId == "probation_officer"
end

local function isDiplomat(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "diplomat"
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- EVENTS
-- ═══════════════════════════════════════════════════════════════════════════════

GovernmentCareerEvents.events = {
	-- ══════════════════════════════════════════════════════════════════════════════
	-- FIREFIGHTER EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "firefighter_building_fire",
		emoji = "🔥",
		title = "Structure Fire",
		text = "A three-story apartment building is ablaze. Residents are trapped on the upper floors. Flames are spreading fast.",
		question = "What's your approach?",
		category = "career_government",
		weight = 10,
		minAge = 18,
		maxAge = 55,
		baseChance = 0.5,
		cooldown = 3,
		eligibility = isFirefighter,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Lead the charge into the building",
				effects = { Happiness = 10 },
				feedText = "You rushed into the flames...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.7 then
						flags.lives_saved = (flags.lives_saved or 0) + 3
						addFeed(state, "🦸 You saved THREE families! The community calls you a hero!")
						modStatIfPossible(state, "Happiness", 25)
						flags.firefighter_commendation = (flags.firefighter_commendation or 0) + 1
					elseif roll < 0.9 then
						flags.lives_saved = (flags.lives_saved or 0) + 1
						addFeed(state, "🏃 You got one family out before the floor collapsed. Close call!")
						modStatIfPossible(state, "Happiness", 15)
					else
						addFeed(state, "🚑 A beam fell on you. You're injured but will recover.")
						modStatIfPossible(state, "Health", -20)
					end
				end,
			},
			{
				index = 2,
				text = "Coordinate rescue from outside with ladder truck",
				effects = { Happiness = 5 },
				feedText = "You organized an external rescue...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.8 then
						flags.lives_saved = (flags.lives_saved or 0) + 2
						addFeed(state, "🚒 Ladder rescue successful! Two families safe!")
						modStatIfPossible(state, "Happiness", 15)
					else
						addFeed(state, "😔 The ladder couldn't reach the top floor in time. One fatality.")
						modStatIfPossible(state, "Happiness", -15)
					end
				end,
			},
			{
				index = 3,
				text = "Wait for backup - the building is too unstable",
				effects = { Happiness = -5 },
				feedText = "You assessed the risk and waited...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.4 then
						addFeed(state, "✅ Backup arrived quickly. Everyone was rescued safely.")
					else
						addFeed(state, "😞 The delay cost lives. The captain is questioning your judgment.")
						modStatIfPossible(state, "Happiness", -20)
						flags.firefighter_reputation = (flags.firefighter_reputation or 0) - 1
					end
				end,
			},
		},
	},
	
	{
		id = "firefighter_hazmat",
		emoji = "☢️",
		title = "Hazmat Situation",
		text = "A chemical plant has a leak. Unknown toxic substance. Workers are collapsing. Your team is called in.",
		question = "How do you handle this dangerous situation?",
		category = "career_government",
		weight = 8,
		minAge = 21,
		maxAge = 55,
		baseChance = 0.35,
		cooldown = 5,
		eligibility = isFirefighter,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Full hazmat gear and go in immediately",
				effects = { Happiness = 8 },
				feedText = "You suited up and entered the danger zone...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.75 then
						flags.lives_saved = (flags.lives_saved or 0) + 5
						addFeed(state, "☢️ All workers evacuated! Your quick action saved lives!")
						flags.firefighter_commendation = (flags.firefighter_commendation or 0) + 1
						modStatIfPossible(state, "Happiness", 20)
					else
						addFeed(state, "⚠️ Your suit had a small tear. Minor exposure - monitoring required.")
						modStatIfPossible(state, "Health", -10)
					end
				end,
			},
			{
				index = 2,
				text = "Establish a perimeter and wait for specialists",
				effects = { Happiness = 2 },
				feedText = "You secured the area for specialists...",
				onResolve = function(state)
					addFeed(state, "🔬 Hazmat specialists handled it. Safer approach, fewer heroics.")
				end,
			},
		},
	},
	
	{
		id = "firefighter_promotion",
		emoji = "🎖️",
		title = "Captain Consideration",
		text = "A Fire Captain position has opened up. You're one of three candidates being considered.",
		question = "How do you position yourself for the promotion?",
		category = "career_government",
		weight = 9,
		minAge = 28,
		maxAge = 55,
		baseChance = 0.25,
		cooldown = 8,
		eligibility = function(state)
			if not isFirefighter(state) then return false end
			local flags = ensureFlags(state)
			return (flags.firefighter_commendation or 0) >= 1
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Highlight your rescue record",
				effects = { Happiness = 5 },
				feedText = "You emphasized your heroic saves...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local saves = flags.lives_saved or 0
					if saves >= 5 and RANDOM:NextNumber() < 0.7 then
						flags.fire_captain = true
						addMoney(state, 20000)
						addFeed(state, "🎖️ PROMOTED TO FIRE CAPTAIN! Your rescue record spoke for itself!")
						modStatIfPossible(state, "Happiness", 25)
					else
						addFeed(state, "😐 Another candidate had more administrative experience.")
					end
				end,
			},
			{
				index = 2,
				text = "Focus on your leadership and training contributions",
				effects = { Happiness = 3 },
				feedText = "You emphasized your leadership skills...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						flags.fire_captain = true
						addMoney(state, 20000)
						addFeed(state, "🎖️ PROMOTED! They valued your ability to train new firefighters!")
						modStatIfPossible(state, "Happiness", 25)
					else
						addFeed(state, "📋 'We need someone with more field experience,' they said.")
					end
				end,
			},
		},
	},
	
	{
		id = "firefighter_emotional_toll",
		emoji = "💔",
		title = "Tragic Call",
		text = "You responded to a house fire. Despite your best efforts, you couldn't save a child. The memory haunts you.",
		question = "How do you cope?",
		category = "career_government",
		weight = 7,
		minAge = 18,
		maxAge = 60,
		baseChance = 0.25,
		cooldown = 8,
		eligibility = isFirefighter,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Seek counseling through the department",
				effects = { Happiness = 5 },
				feedText = "You reached out for help...",
				onResolve = function(state)
					addFeed(state, "🧠 The counselor helped you process the trauma. You're stronger for it.")
					modStatIfPossible(state, "Happiness", 10)
				end,
			},
			{
				index = 2,
				text = "Bury it and focus on work",
				effects = { Happiness = -10 },
				feedText = "You pushed the feelings down...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "😔 The nightmares started. Work performance is suffering.")
						modStatIfPossible(state, "Health", -10)
						flags.ptsd_symptoms = true
					else
						addFeed(state, "📊 You threw yourself into training. Coping, but for how long?")
					end
				end,
			},
			{
				index = 3,
				text = "Talk to fellow firefighters who understand",
				effects = { Happiness = 8 },
				feedText = "You opened up to your crew...",
				onResolve = function(state)
					addFeed(state, "🤝 Your brothers and sisters in the department lifted you up. You're not alone.")
					modStatIfPossible(state, "Happiness", 15)
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- POSTAL WORKER EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "postal_suspicious_package",
		emoji = "📦",
		title = "Suspicious Package",
		text = "While sorting mail, you notice a package that's ticking. Your training kicks in.",
		question = "What do you do?",
		category = "career_government",
		weight = 8,
		minAge = 18,
		maxAge = 65,
		baseChance = 0.2,
		cooldown = 10,
		eligibility = isPostalWorker,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Follow protocol - evacuate and call bomb squad",
				effects = { Happiness = 5 },
				feedText = "You followed the book...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.7 then
						addFeed(state, "💣 It was a clock someone mailed! False alarm, but you did the right thing.")
					else
						addFeed(state, "🎖️ It WAS a bomb! Your quick action saved the entire facility!")
						flags.postal_hero = true
						addMoney(state, 10000)
						modStatIfPossible(state, "Happiness", 30)
					end
				end,
			},
			{
				index = 2,
				text = "Investigate it more closely first",
				effects = { Happiness = 2 },
				feedText = "You examined it carefully...",
				onResolve = function(state)
					if RANDOM:NextNumber() < 0.9 then
						addFeed(state, "📻 It was just an old radio someone shipped. Crisis averted!")
					else
						addFeed(state, "💥 It exploded in your hands! You're seriously injured!")
						modStatIfPossible(state, "Health", -40)
					end
				end,
			},
		},
	},
	
	{
		id = "postal_dog_attack",
		emoji = "🐕",
		title = "Aggressive Dog",
		text = "On your route, a large dog breaks free from its yard and charges at you. No owner in sight.",
		question = "How do you handle this?",
		category = "career_government",
		weight = 7,
		minAge = 18,
		maxAge = 65,
		baseChance = 0.4,
		cooldown = 4,
		eligibility = isPostalWorker,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Use your postal bag as a shield",
				effects = { Happiness = 3 },
				feedText = "You blocked with your bag...",
				onResolve = function(state)
					if RANDOM:NextNumber() < 0.7 then
						addFeed(state, "📬 The dog bit your bag instead of you! Owner came running to apologize.")
					else
						addFeed(state, "🩹 The dog got your arm. Minor bite, but you're filing a report.")
						modStatIfPossible(state, "Health", -10)
					end
				end,
			},
			{
				index = 2,
				text = "Pepper spray and retreat",
				effects = { Happiness = 2 },
				feedText = "You defended yourself...",
				onResolve = function(state)
					addFeed(state, "😤 The dog backed off. You reported the incident to animal control.")
				end,
			},
			{
				index = 3,
				text = "Skip this house today",
				effects = { Happiness = -2 },
				feedText = "You avoided the confrontation...",
				onResolve = function(state)
					addFeed(state, "📝 You left a notice. Supervisor wasn't happy, but you're unharmed.")
				end,
			},
		},
	},
	
	{
		id = "postal_elderly_concern",
		emoji = "👵",
		title = "Welfare Check",
		text = "You notice an elderly customer's mail has been piling up for a week. No sign of them.",
		question = "What do you do?",
		category = "career_government",
		weight = 6,
		minAge = 18,
		maxAge = 65,
		baseChance = 0.35,
		cooldown = 5,
		eligibility = isPostalWorker,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Call for a welfare check",
				effects = { Happiness = 5 },
				feedText = "You reported your concern...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						addFeed(state, "🚑 They had fallen! Your call got them medical help in time. You saved a life!")
						flags.lives_saved = (flags.lives_saved or 0) + 1
						modStatIfPossible(state, "Happiness", 20)
					else
						addFeed(state, "😊 Turns out they were just on vacation! They appreciated your concern.")
					end
				end,
			},
			{
				index = 2,
				text = "Keep delivering - not your responsibility",
				effects = { Happiness = -3 },
				feedText = "You stayed on your route...",
				onResolve = function(state)
					if RANDOM:NextNumber() < 0.3 then
						addFeed(state, "😔 You later heard they passed away. Could you have done something?")
						modStatIfPossible(state, "Happiness", -15)
					else
						addFeed(state, "📬 They came back from vacation. Everything was fine.")
					end
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- SOCIAL WORKER EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "social_child_endangerment",
		emoji = "👶",
		title = "Child at Risk",
		text = "During a home visit, you see signs of child neglect. The parents seem hostile. The child looks scared.",
		question = "How do you proceed?",
		category = "career_government",
		weight = 10,
		minAge = 22,
		maxAge = 65,
		baseChance = 0.4,
		cooldown = 4,
		eligibility = isSocialWorker,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Remove the child immediately",
				effects = { Happiness = 5 },
				feedText = "You made the call...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.6 then
						flags.children_saved = (flags.children_saved or 0) + 1
						addFeed(state, "👶 The investigation confirmed abuse. The child is now in a safe foster home.")
						modStatIfPossible(state, "Happiness", 20)
					elseif roll < 0.85 then
						addFeed(state, "📋 Further investigation found less severe issues. Family gets counseling.")
					else
						addFeed(state, "⚠️ The parents sued. You're being investigated for overreach.")
						flags.under_investigation = true
						modStatIfPossible(state, "Happiness", -15)
					end
				end,
			},
			{
				index = 2,
				text = "Document everything and arrange follow-up visits",
				effects = { Happiness = 3 },
				feedText = "You gathered more evidence...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "📊 Your documentation built a strong case. Child was safely removed.")
						flags.children_saved = (flags.children_saved or 0) + 1
					else
						addFeed(state, "😔 Between visits, the situation escalated. The child was hospitalized.")
						modStatIfPossible(state, "Happiness", -20)
					end
				end,
			},
			{
				index = 3,
				text = "Offer family support services first",
				effects = { Happiness = 2 },
				feedText = "You tried rehabilitation first...",
				onResolve = function(state)
					if RANDOM:NextNumber() < 0.4 then
						addFeed(state, "❤️ The support worked! Family is doing much better.")
						modStatIfPossible(state, "Happiness", 15)
					else
						addFeed(state, "😞 They declined services. You'll need to escalate.")
					end
				end,
			},
		},
	},
	
	{
		id = "social_burnout",
		emoji = "😩",
		title = "Compassion Fatigue",
		text = "Case after case of abuse, neglect, and tragedy. You feel empty. Your caseload is overwhelming.",
		question = "How do you cope?",
		category = "career_government",
		weight = 7,
		minAge = 22,
		maxAge = 65,
		baseChance = 0.35,
		cooldown = 6,
		eligibility = isSocialWorker,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Take a mental health leave",
				effects = { Health = 10, Happiness = 10 },
				feedText = "You stepped back to recover...",
				onResolve = function(state)
					addMoney(state, -5000) -- Reduced pay during leave
					addFeed(state, "🧘 The time off helped you recover your compassion and energy.")
				end,
			},
			{
				index = 2,
				text = "Push through - the kids need you",
				effects = { Health = -10, Happiness = -10 },
				feedText = "You kept working...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.4 then
						addFeed(state, "😞 You made a mistake on a case due to exhaustion. Supervisor is concerned.")
						flags.performance_warning = true
					else
						addFeed(state, "💪 You survived another month. But at what cost?")
					end
				end,
			},
			{
				index = 3,
				text = "Transfer to a less intense department",
				effects = { Happiness = 5 },
				feedText = "You requested a transfer...",
				onResolve = function(state)
					addFeed(state, "📋 Approved! You're now in adult services. Less traumatic, more paperwork.")
					addMoney(state, -5000) -- Slightly lower pay
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- POLITICIAN EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "politics_scandal",
		emoji = "📰",
		title = "Political Scandal",
		text = "A reporter is about to publish a story about something from your past. It could end your career.",
		question = "How do you handle this?",
		category = "career_government",
		weight = 9,
		minAge = 30,
		maxAge = 80,
		baseChance = 0.3,
		cooldown = 6,
		eligibility = isPolitician,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Get ahead of it - hold a press conference and own it",
				effects = { Happiness = 3 },
				feedText = "You faced the media head-on...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						addFeed(state, "🎤 Your honesty was refreshing! Approval ratings actually went UP!")
						flags.political_reputation = (flags.political_reputation or 0) + 2
						modStatIfPossible(state, "Happiness", 15)
					else
						addFeed(state, "📉 The confession backfired. Opponents are calling for resignation.")
						flags.political_reputation = (flags.political_reputation or 0) - 3
					end
				end,
			},
			{
				index = 2,
				text = "Attack the reporter's credibility",
				effects = { Happiness = -5 },
				feedText = "You went on the offensive...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.4 then
						addFeed(state, "📰 The story fizzled. People questioned the reporter's motives.")
					else
						addFeed(state, "💥 It backfired! Now you look dishonest AND vindictive.")
						flags.political_reputation = (flags.political_reputation or 0) - 4
					end
				end,
			},
			{
				index = 3,
				text = "Try to kill the story with favors/threats",
				effects = { Happiness = -10 },
				feedText = "You tried to suppress the story...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.3 then
						addFeed(state, "🤐 The story never ran. But you owe some dangerous favors now.")
						flags.political_debt = (flags.political_debt or 0) + 1
					else
						addFeed(state, "🚨 Your coverup attempt became the BIGGER story! Facing investigation!")
						flags.under_investigation = true
						modStatIfPossible(state, "Happiness", -25)
					end
				end,
			},
		},
	},
	
	{
		id = "politics_lobbyist_offer",
		emoji = "💰",
		title = "Lobbyist Proposition",
		text = "A wealthy lobbyist offers significant campaign contributions in exchange for your vote on a controversial bill.",
		question = "What do you do?",
		category = "career_government",
		weight = 8,
		minAge = 30,
		maxAge = 80,
		baseChance = 0.35,
		cooldown = 5,
		eligibility = isPolitician,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Refuse - your integrity is not for sale",
				effects = { Happiness = 10 },
				feedText = "You stood firm on principles...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "✊ Word spread about your integrity. Grassroots donors flooded in!")
						addMoney(state, 50000)
						flags.political_reputation = (flags.political_reputation or 0) + 3
					else
						addFeed(state, "😐 Your opponent got the money instead. Campaign is struggling.")
						flags.political_reputation = (flags.political_reputation or 0) + 1
					end
				end,
			},
			{
				index = 2,
				text = "Take the money - politics is expensive",
				effects = { Happiness = -5 },
				feedText = "You made the deal...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					addMoney(state, 200000)
					flags.corruption = (flags.corruption or 0) + 1
					if RANDOM:NextNumber() < 0.3 then
						addFeed(state, "🚨 An FBI informant was in the room. You're being charged with bribery!")
						flags.indicted = true
						modStatIfPossible(state, "Happiness", -30)
					else
						addFeed(state, "💰 The money helped your campaign. Your vote helped their bill pass.")
					end
				end,
			},
			{
				index = 3,
				text = "Negotiate - you'll consider it for the right price",
				effects = { Happiness = -3 },
				feedText = "You played hardball...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					addMoney(state, 100000)
					flags.corruption = (flags.corruption or 0) + 1
					addFeed(state, "💼 You got more money but your soul feels a little dirtier.")
				end,
			},
		},
	},
	
	{
		id = "politics_election_night",
		emoji = "🗳️",
		title = "Election Night",
		text = "The votes are being counted. It's too close to call. Your entire political future hangs in the balance.",
		question = "How do you spend these tense hours?",
		category = "career_government",
		weight = 10,
		minAge = 30,
		maxAge = 80,
		baseChance = 0.3,
		cooldown = 8,
		eligibility = isPolitician,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Stay with supporters - maintain a positive attitude",
				effects = { Happiness = 5 },
				feedText = "You kept the faith...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local rep = flags.political_reputation or 0
					local roll = RANDOM:NextNumber()
					if rep >= 3 or roll < 0.5 then
						addFeed(state, "🎉 VICTORY! You won by a razor-thin margin!")
						flags.elections_won = (flags.elections_won or 0) + 1
						modStatIfPossible(state, "Happiness", 30)
					else
						addFeed(state, "😞 You lost by just 500 votes. So close...")
						modStatIfPossible(state, "Happiness", -20)
					end
				end,
			},
			{
				index = 2,
				text = "Pace alone - you can't handle the pressure publicly",
				effects = { Happiness = -5 },
				feedText = "You waited in isolation...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "🎉 You won! Now you can finally breathe!")
						flags.elections_won = (flags.elections_won or 0) + 1
						modStatIfPossible(state, "Happiness", 25)
					else
						addFeed(state, "😞 Defeat. At least no one saw you break down.")
					end
				end,
			},
		},
	},
	
	{
		id = "politics_major_legislation",
		emoji = "📜",
		title = "Landmark Bill",
		text = "You have a chance to sponsor legislation that could define your legacy - but it's politically risky.",
		question = "Do you take the risk?",
		category = "career_government",
		weight = 8,
		minAge = 30,
		maxAge = 80,
		baseChance = 0.3,
		cooldown = 6,
		eligibility = isPolitician,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Champion the bill - history will judge you favorably",
				effects = { Happiness = 8 },
				feedText = "You put your name on it...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "🏛️ THE BILL PASSED! Schools may be named after you someday!")
						flags.legacy_legislation = true
						flags.political_reputation = (flags.political_reputation or 0) + 5
						modStatIfPossible(state, "Happiness", 25)
					else
						addFeed(state, "📉 The bill failed. Opponents are running attack ads against you.")
						flags.political_reputation = (flags.political_reputation or 0) - 2
					end
				end,
			},
			{
				index = 2,
				text = "Play it safe - let someone else take the lead",
				effects = { Happiness = -3 },
				feedText = "You stayed on the sidelines...",
				onResolve = function(state)
					addFeed(state, "📰 The bill passed with another's name on it. They're getting the credit.")
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- DIPLOMAT EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "diplomat_international_crisis",
		emoji = "🌍",
		title = "International Crisis",
		text = "Tensions are escalating between two nations. A diplomatic incident could spiral into something worse. You're called in.",
		question = "How do you approach these delicate negotiations?",
		category = "career_government",
		weight = 9,
		minAge = 30,
		maxAge = 70,
		baseChance = 0.25,
		cooldown = 7,
		eligibility = isDiplomat,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Shuttle diplomacy - meet with both sides separately",
				effects = { Happiness = 5 },
				feedText = "You mediated carefully...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						addFeed(state, "🕊️ Crisis averted! Both sides agreed to de-escalate. You're a hero!")
						flags.diplomatic_wins = (flags.diplomatic_wins or 0) + 1
						modStatIfPossible(state, "Happiness", 25)
					else
						addFeed(state, "😐 Talks stalled. No resolution, but at least no war.")
					end
				end,
			},
			{
				index = 2,
				text = "Public pressure - call for international intervention",
				effects = { Happiness = 3 },
				feedText = "You brought in the international community...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.4 then
						addFeed(state, "🌐 The UN stepped in. Crisis contained through multilateral pressure.")
						flags.diplomatic_wins = (flags.diplomatic_wins or 0) + 1
					else
						addFeed(state, "😤 Both sides resented outside interference. Situation worsened.")
						modStatIfPossible(state, "Happiness", -10)
					end
				end,
			},
		},
	},
	
	{
		id = "diplomat_hostage",
		emoji = "🚨",
		title = "Hostage Situation",
		text = "Citizens from your country are being held hostage abroad. The government is asking you to negotiate their release.",
		question = "What approach do you take?",
		category = "career_government",
		weight = 10,
		minAge = 30,
		maxAge = 70,
		baseChance = 0.2,
		cooldown = 8,
		eligibility = isDiplomat,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Negotiate directly with the captors",
				effects = { Happiness = 5 },
				feedText = "You entered dangerous negotiations...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.5 then
						flags.hostages_freed = (flags.hostages_freed or 0) + 3
						addFeed(state, "🎉 ALL HOSTAGES FREED! You're a national hero!")
						modStatIfPossible(state, "Happiness", 35)
					elseif roll < 0.8 then
						flags.hostages_freed = (flags.hostages_freed or 0) + 1
						addFeed(state, "😐 Partial success. Some hostages released, but negotiations continue.")
					else
						addFeed(state, "😞 Negotiations collapsed. One hostage was harmed. Your career may be over.")
						modStatIfPossible(state, "Happiness", -25)
					end
				end,
			},
			{
				index = 2,
				text = "Coordinate with special forces for a rescue",
				effects = { Happiness = 3 },
				feedText = "You worked with the military...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						flags.hostages_freed = (flags.hostages_freed or 0) + 3
						addFeed(state, "🎖️ The raid was successful! All hostages rescued!")
						modStatIfPossible(state, "Happiness", 30)
					else
						addFeed(state, "💔 The raid failed. There were casualties. International incident.")
						modStatIfPossible(state, "Happiness", -30)
					end
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- GENERAL GOVERNMENT WORKER EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "govt_budget_cuts",
		emoji = "✂️",
		title = "Budget Cuts",
		text = "The department is facing severe budget cuts. Layoffs are coming. Your job may be at risk.",
		question = "How do you respond?",
		category = "career_government",
		weight = 7,
		minAge = 18,
		maxAge = 65,
		baseChance = 0.3,
		cooldown = 5,
		eligibility = isGovernmentJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Volunteer for extra responsibilities to prove value",
				effects = { Health = -5, Happiness = 3 },
				feedText = "You made yourself indispensable...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.7 then
						addFeed(state, "✅ Your job is safe! Management noticed your dedication.")
						flags.govt_reputation = (flags.govt_reputation or 0) + 1
					else
						addFeed(state, "😞 Despite your efforts, seniority rules. You're being let go.")
						-- Job loss would be handled by main game
					end
				end,
			},
			{
				index = 2,
				text = "Start looking for jobs in the private sector",
				effects = { Happiness = 2 },
				feedText = "You explored options...",
				onResolve = function(state)
					addFeed(state, "📋 You have some leads. Hopefully you won't need them.")
				end,
			},
			{
				index = 3,
				text = "Organize with coworkers to fight the cuts",
				effects = { Happiness = 5 },
				feedText = "You rallied your colleagues...",
				onResolve = function(state)
					if RANDOM:NextNumber() < 0.4 then
						addFeed(state, "✊ The union negotiated! Fewer layoffs than expected!")
						modStatIfPossible(state, "Happiness", 10)
					else
						addFeed(state, "😔 Management didn't budge. Cuts are happening as planned.")
					end
				end,
			},
		},
	},
	
	{
		id = "govt_whistleblower",
		emoji = "🔔",
		title = "Whistleblower Decision",
		text = "You've discovered evidence of fraud and waste in your department. Millions of taxpayer dollars misused.",
		question = "What do you do with this information?",
		category = "career_government",
		weight = 8,
		minAge = 22,
		maxAge = 65,
		baseChance = 0.2,
		cooldown = 8,
		eligibility = isGovernmentJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Report it through official channels",
				effects = { Happiness = 5 },
				feedText = "You filed the proper reports...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.4 then
						addFeed(state, "🎖️ Investigation confirmed the fraud! You're being recognized for integrity!")
						flags.whistleblower_hero = true
						modStatIfPossible(state, "Happiness", 20)
					elseif roll < 0.7 then
						addFeed(state, "📋 Investigation ongoing. Things are tense at work.")
					else
						addFeed(state, "😞 The report was buried. Your boss knows you're the source. Retaliation begins.")
						flags.workplace_retaliation = true
					end
				end,
			},
			{
				index = 2,
				text = "Go to the media anonymously",
				effects = { Happiness = 3 },
				feedText = "You leaked the information...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "📰 The scandal broke wide open! Officials are being investigated!")
						flags.anonymous_hero = true
					else
						addFeed(state, "🔍 They traced the leak back to you. FBI is investigating YOU for the leak.")
						flags.under_investigation = true
					end
				end,
			},
			{
				index = 3,
				text = "Keep quiet - it's not your problem",
				effects = { Happiness = -5 },
				feedText = "You looked the other way...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.complicit = true
					addFeed(state, "😶 You stayed silent. The waste continues. Your conscience bothers you.")
				end,
			},
		},
	},
	
	{
		id = "govt_pension_decision",
		emoji = "💰",
		title = "Pension Milestone",
		text = "You've hit 20 years of service. You could retire now with a partial pension, or stay for full benefits.",
		question = "What do you decide?",
		category = "career_government",
		weight = 7,
		minAge = 45,
		maxAge = 70,
		baseChance = 0.4,
		cooldown = 10,
		eligibility = isGovernmentJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Retire now - you've earned it",
				effects = { Happiness = 15 },
				feedText = "You put in your papers...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.retired_govt = true
					addFeed(state, "🎉 Congratulations on your retirement! You'll receive 50% pension for life!")
					addMoney(state, 30000) -- Signing bonus / payout
				end,
			},
			{
				index = 2,
				text = "Stay 10 more years for full pension",
				effects = { Happiness = -3 },
				feedText = "You decided to keep working...",
				onResolve = function(state)
					addFeed(state, "📅 The pension will be worth it. You hope your health holds up.")
				end,
			},
		},
	},
	
	{
		id = "govt_public_recognition",
		emoji = "🏆",
		title = "Public Service Award",
		text = "You've been nominated for a Public Servant of the Year award for your dedication and service.",
		question = "How do you feel about this recognition?",
		category = "career_government",
		weight = 6,
		minAge = 25,
		maxAge = 70,
		baseChance = 0.2,
		cooldown = 8,
		eligibility = function(state)
			if not isGovernmentJob(state) then return false end
			local flags = ensureFlags(state)
			-- Need some positive track record
			return (flags.lives_saved or 0) >= 1 or 
				   (flags.children_saved or 0) >= 1 or
				   (flags.whistleblower_hero) or
				   (flags.diplomatic_wins or 0) >= 1
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Accept graciously",
				effects = { Happiness = 15 },
				feedText = "You accepted the honor...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.public_service_award = true
					addFeed(state, "🏆 You received the award at a ceremony! Your family was so proud!")
					modStatIfPossible(state, "Happiness", 20)
				end,
			},
			{
				index = 2,
				text = "Deflect credit to your team",
				effects = { Happiness = 10 },
				feedText = "You shared the spotlight...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.team_player = true
					addFeed(state, "🤝 Your team was moved by your humility. They respect you even more.")
					modStatIfPossible(state, "Happiness", 15)
				end,
			},
		},
	},
}

return GovernmentCareerEvents
