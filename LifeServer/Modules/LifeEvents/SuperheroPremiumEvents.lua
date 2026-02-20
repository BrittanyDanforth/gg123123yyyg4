--[[
	SuperheroPremiumEvents.lua
	
	Premium Superhero/Villain expansion content for BitLife-style game.
	Handles all GAMEPASS-EXCLUSIVE superhero features including:
	- Premium power types (Time Manipulation, Reality Warp, Shadow, Cosmic)
	- Nemesis system with recurring rival encounters
	- Corruption arcs (hero falls to darkness)
	- Redemption arcs (villain finds the light)
	- Team recruitment and headquarters management
	- Power evolution to ultimate forms
	- Secret identity drama and exposure
	- World-ending crisis events
	- Sidekick mentoring and betrayal
	- Government agency interactions
	- Connected multi-event mission chains
	
	REQUIRES: Superhero gamepass (ID: 1721447490)
	
	This is PREMIUM content - free users get the base superhero path,
	gamepass owners get ~5x more content with deeper progression.
	
	Follows the same patterns as RoyaltyEvents.lua for consistency.
]]

local SuperheroPremiumEvents = {}

local RANDOM = Random.new()

-- ═══════════════════════════════════════════════════════════════════════════════
-- HELPER FUNCTIONS
-- ═══════════════════════════════════════════════════════════════════════════════

local function hasSuperheroGamepass(state)
	if not state then return false end
	if state.Flags and state.Flags.superhero_gamepass == true then return true end
	if state.GamepassOwnership and state.GamepassOwnership.superhero == true then return true end
	return false
end

local function hasPowers(state)
	return state and state.Flags and state.Flags.has_powers == true
end

local function safeNumFlag(state, flagName, default)
	default = default or 0
	if not state or not state.Flags then return default end
	local val = state.Flags[flagName]
	if type(val) == "number" then return val end
	return default
end

local function isHeroPath(state)
	if not state or not state.Flags then return false end
	return state.Flags.hero_path == true or state.Flags.hero_mindset == true or state.Flags.is_hero == true
end

local function isVillainPath(state)
	if not state or not state.Flags then return false end
	return state.Flags.villain_path == true or state.Flags.villain_mindset == true or state.Flags.is_villain == true
end

local function getPowerType(state)
	if not state or not state.Flags then return nil end
	local flags = state.Flags
	if flags.strength_power then return "strength" end
	if flags.speed_power then return "speed" end
	if flags.telepathy_power then return "telepathy" end
	if flags.flight_power then return "flight" end
	if flags.invisibility_power then return "invisibility" end
	if flags.elemental_power then return "elemental" end
	if flags.healing_power then return "healing" end
	if flags.tech_power then return "tech" end
	if flags.time_manipulation_power then return "time_manipulation" end
	if flags.reality_warp_power then return "reality_warp" end
	if flags.shadow_power then return "shadow" end
	if flags.cosmic_power then return "cosmic" end
	return nil
end

local function getPowerEmoji(powerType)
	local emojis = {
		strength = "💪", speed = "⚡", telepathy = "🧠", flight = "🦅",
		invisibility = "👻", elemental = "🔥", healing = "💚", tech = "🤖",
		time_manipulation = "⏳", reality_warp = "🌀", shadow = "🌑", cosmic = "🌌",
	}
	return emojis[powerType] or "✨"
end

local function safeAddFeed(state, msg)
	if not state or not msg then return end
	if state.AddFeed then
		state:AddFeed(msg)
	else
		state.PendingFeed = msg
	end
end

local function requiresStage(state, minStage)
	if not state or not state.Flags then return false end
	local currentStage = state.Flags.superhero_stage or 0
	local progress = state.Flags.power_progress or 0
	if type(currentStage) ~= "number" then currentStage = 0 end
	if type(progress) ~= "number" then progress = 0 end
	local progressStage = 0
	if progress >= 100 then progressStage = 6
	elseif progress >= 60 then progressStage = 5
	elseif progress >= 35 then progressStage = 4
	elseif progress >= 15 then progressStage = 3
	elseif progress >= 5 then progressStage = 2
	elseif progress > 0 then progressStage = 1
	end
	return math.max(currentStage, progressStage) >= minStage
end

local function modifyAlignment(state, amount)
	if not state then return end
	state.Flags = state.Flags or {}
	local currentHero = safeNumFlag(state, "hero_alignment", 0)
	local currentVillain = safeNumFlag(state, "villain_alignment", 0)
	if amount > 0 then
		state.Flags.hero_alignment = currentHero + amount
	elseif amount < 0 then
		state.Flags.villain_alignment = currentVillain + math.abs(amount)
	end
	local progressGain = math.ceil(math.abs(amount) / 5)
	state.Flags.superhero_progress = safeNumFlag(state, "superhero_progress", 0) + progressGain
	state.Flags.power_progress = safeNumFlag(state, "power_progress", 0) + progressGain
	local heroVal = safeNumFlag(state, "hero_alignment", 0)
	local villainVal = safeNumFlag(state, "villain_alignment", 0)
	local alignment = heroVal - villainVal
	if alignment >= 20 then
		state.Flags.hero_path = true
		state.Flags.is_hero = true
		state.Flags.villain_path = nil
		state.Flags.is_villain = nil
	elseif alignment <= -20 then
		state.Flags.villain_path = true
		state.Flags.is_villain = true
		state.Flags.hero_path = nil
		state.Flags.is_hero = nil
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- TEEN POWER TRAINING EVENTS (ages 13-17, premium exclusive training montage)
-- ═══════════════════════════════════════════════════════════════════════════════
SuperheroPremiumEvents.TeenTrainingEvents = {
	{
		id = "premium_training_montage",
		title = "🎯 Intense Training Week!",
		emoji = "🎯",
		textVariants = {
			"You locked yourself in the basement for a WEEK and did nothing but train. School can wait - this is MORE important.",
			"You found a secret spot in the woods where nobody goes. Time to REALLY push your limits without anyone watching.",
			"You've been sneaking out every night to train. Your parents think you're sleeping, but you're getting STRONGER.",
			"A YouTube video (well, the powered-people version) showed a training technique that could DOUBLE your power. Time to try it!",
		},
		text = "You've been training harder than ever. Your powers are growing faster with these premium techniques!",
		question = "How do you train this week?",
		category = "superhero_training",
		weight = 20,
		minAge = 13,
		maxAge = 19,
		cooldown = 2,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			return requiresStage(state, 2)
		end,

		choices = function(state)
			local powerType = getPowerType(state) or "strength"
			local powerEmoji = getPowerEmoji(powerType)
			local isHero = isHeroPath(state)
			local isVillain = isVillainPath(state)

			local choices = {
				{
					text = powerEmoji .. " Push your power to the MAX!",
					effects = { Happiness = 10, Health = -5 },
					feedText = "Intense training session!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						local progress = safeNumFlag(s, "power_progress", 0)
						s.Flags.power_progress = math.min(100, progress + 5)
						s.Flags.superhero_progress = s.Flags.power_progress
						s.Flags.training_sessions = safeNumFlag(s, "training_sessions", 0) + 1
						local roll = math.random(1, 100)
						if roll <= 20 then
							safeAddFeed(s, powerEmoji .. " BREAKTHROUGH! You discovered a new way to use your powers! Progress jumped way up!")
							s.Flags.power_progress = math.min(100, s.Flags.power_progress + 3)
							s.Flags.superhero_progress = s.Flags.power_progress
						else
							safeAddFeed(s, powerEmoji .. " Hard training session! You can feel your powers getting stronger!")
						end
					end,
				},
				{
					text = "🧪 Experiment with your power in creative ways",
					effects = { Happiness = 12, Smarts = 5 },
					feedText = "Creative power experiments!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.power_progress = math.min(100, safeNumFlag(s, "power_progress", 0) + 4)
						s.Flags.superhero_progress = s.Flags.power_progress
						s.Flags.creative_power_use = true
						s.Flags.training_sessions = safeNumFlag(s, "training_sessions", 0) + 1
						safeAddFeed(s, "🧪 You found a totally new way to use your powers! Nobody else has thought of this!")
					end,
				},
			}

			if isHero then
				table.insert(choices, {
					text = "🏋️ Train by helping people around town",
					effects = { Happiness = 15 },
					feedText = "Training while helping others!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.power_progress = math.min(100, safeNumFlag(s, "power_progress", 0) + 3)
						s.Flags.superhero_progress = s.Flags.power_progress
						modifyAlignment(s, 5)
						safeAddFeed(s, "🏋️ You helped move furniture for neighbors, rescued a cat from a tree, and stopped a bike thief - all great practice!")
					end,
				})
			elseif isVillain then
				table.insert(choices, {
					text = "😈 Train by testing your power on obstacles",
					effects = { Happiness = 15 },
					feedText = "Destructive training!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.power_progress = math.min(100, safeNumFlag(s, "power_progress", 0) + 3)
						s.Flags.superhero_progress = s.Flags.power_progress
						modifyAlignment(s, -5)
						safeAddFeed(s, "😈 You destroyed abandoned cars, crumbled concrete walls, and shattered windows. Your power is SCARY now!")
					end,
				})
			end

			return choices
		end,
	},
	{
		id = "premium_power_combo_discovery",
		title = "💥 Power Combo Discovered!",
		emoji = "💥",
		textVariants = {
			"While training, you accidentally combined your power with something in the environment. The result was INCREDIBLE.",
			"You were goofing around with your powers and discovered something amazing - your power interacts with certain materials in unexpected ways!",
			"A science class taught you something that made you think... What if you applied that principle to your powers? The result blew your mind!",
		},
		text = "You've discovered that your power can do something NOBODY expected. A combo technique that changes everything!",
		question = "What kind of power combo did you discover?",
		category = "superhero_training",
		weight = 18,
		minAge = 14,
		maxAge = 25,
		oneTime = true,
		isMilestone = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not requiresStage(state, 3) then return false end
			if state.Flags and state.Flags.power_combo_discovered then return false end
			return true
		end,

		choices = function(state)
			local powerType = getPowerType(state) or "strength"
			local powerEmoji = getPowerEmoji(powerType)
			local combos = {
				strength = { text = "💪 Ground Slam - punch the ground to create shockwaves!", name = "Ground Slam" },
				speed = { text = "⚡ Speed Mirage - move so fast you leave afterimages!", name = "Speed Mirage" },
				telepathy = { text = "🧠 Mind Shield - create a psychic barrier no one can break!", name = "Mind Shield" },
				flight = { text = "🦅 Sonic Boom - fly so fast you break the sound barrier!", name = "Sonic Boom" },
				invisibility = { text = "👻 Phantom Strike - attack while invisible!", name = "Phantom Strike" },
				elemental = { text = "🔥 Element Storm - combine ALL your elements at once!", name = "Element Storm" },
				healing = { text = "💚 Life Pulse - heal everyone in a 50-foot radius!", name = "Life Pulse" },
				tech = { text = "🤖 Nano Swarm - your tech splits into a swarm of tiny bots!", name = "Nano Swarm" },
				time_manipulation = { text = "⏳ Time Loop - trap someone in a repeating 5-second loop!", name = "Time Loop" },
				reality_warp = { text = "🌀 Pocket Dimension - create your own mini-universe!", name = "Pocket Dimension" },
				shadow = { text = "🌑 Shadow Army - create shadow clones that fight for you!", name = "Shadow Army" },
				cosmic = { text = "🌌 Nova Blast - channel the energy of a STAR!", name = "Nova Blast" },
			}
			local combo = combos[powerType] or { text = "✨ Discover a unique combo move!", name = "Unique Combo" }

			return {
				{
					text = powerEmoji .. " " .. combo.text,
					effects = { Happiness = 20, Smarts = 5 },
					feedText = "New combo move discovered!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.power_combo_discovered = true
						s.Flags.power_combo_name = combo.name
						s.Flags.power_progress = math.min(100, safeNumFlag(s, "power_progress", 0) + 8)
						s.Flags.superhero_progress = s.Flags.power_progress
						safeAddFeed(s, powerEmoji .. " You discovered " .. combo.name .. "! This changes EVERYTHING! Your enemies won't know what hit them!")
					end,
				},
				{
					text = "🎯 Practice it until it's PERFECT",
					effects = { Happiness = 15, Health = -3 },
					feedText = "Mastering the combo!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.power_combo_discovered = true
						s.Flags.power_combo_name = combo.name
						s.Flags.power_combo_mastered = true
						s.Flags.power_progress = math.min(100, safeNumFlag(s, "power_progress", 0) + 10)
						s.Flags.superhero_progress = s.Flags.power_progress
						safeAddFeed(s, "🎯 You practiced " .. combo.name .. " until it was FLAWLESS! You can do it in your sleep now!")
					end,
				},
				{
					text = "📱 Show it off on social media!",
					effects = { Happiness = 18 },
					feedText = "The video went VIRAL!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.power_combo_discovered = true
						s.Flags.power_combo_name = combo.name
						s.Flags.power_progress = math.min(100, safeNumFlag(s, "power_progress", 0) + 6)
						s.Flags.superhero_progress = s.Flags.power_progress
						s.Fame = math.min(100, (s.Fame or 0) + 10)
						safeAddFeed(s, "📱 Your " .. combo.name .. " video got 10 MILLION views! Everyone's talking about your new move!")
					end,
				},
			}
		end,
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- REPUTATION / PUBLIC EVENTS (premium exclusive encounters)
-- ═══════════════════════════════════════════════════════════════════════════════
SuperheroPremiumEvents.ReputationEvents = {
	{
		id = "premium_fan_encounter",
		title = "🤩 Your Biggest Fan!",
		emoji = "🤩",
		textVariants = {
			"A kid ran up to you on the street with wide eyes. 'OH MY GOD! You're " .. "my FAVORITE! Can I get a selfie?!' They're wearing a homemade version of your outfit!",
			"Someone made a FAN ACCOUNT about you on social media. It has 50,000 followers. They post about your every heroic deed (or villainous scheme).",
			"You got REAL fan mail! Someone sent a letter saying you inspired them to be brave. It's the best feeling ever.",
		},
		text = "You have a superfan! Someone out there IDOLIZES you. This is what it feels like to make an impact.",
		question = "How do you handle your biggest fan?",
		category = "superhero_reputation",
		weight = 18,
		minAge = 14,
		maxAge = 99,
		cooldown = 4,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not requiresStage(state, 3) then return false end
			return isHeroPath(state) or isVillainPath(state)
		end,

		choices = function(state)
			local isHero = isHeroPath(state)
			if isHero then
				return {
					{
						text = "🤝 Meet them and take the selfie!",
						effects = { Happiness = 15 },
						feedText = "Meeting a fan!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Fame = math.min(100, (s.Fame or 0) + 5)
							s.Flags.has_fans = true
							safeAddFeed(s, "🤝 You met your biggest fan! Their face LIT UP. They said you inspired them to help others. This is why you do what you do!")
						end,
					},
					{
						text = "📸 Do an interview about your mission",
						effects = { Happiness = 10, Smarts = 3 },
						feedText = "Spreading the message!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Fame = math.min(100, (s.Fame or 0) + 8)
							s.Flags.public_speaker = true
							modifyAlignment(s, 5)
							safeAddFeed(s, "📸 The interview went viral! People are inspired by your story. You're not just a hero - you're a ROLE MODEL!")
						end,
					},
				}
			else
				return {
					{
						text = "😈 Use their loyalty - recruit them",
						effects = { Happiness = 10 },
						feedText = "Gaining a follower!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.has_followers = true
							s.Flags.cult_of_personality = true
							modifyAlignment(s, -5)
							safeAddFeed(s, "😈 Your fan worships you. They'll do anything you say. Having loyal followers is USEFUL for a villain.")
						end,
					},
					{
						text = "💀 Ignore them - I don't need fans, I need FEAR",
						effects = { Happiness = 5 },
						feedText = "Maintaining your image...",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							modifyAlignment(s, -3)
							safeAddFeed(s, "💀 You walked past without a word. They looked crushed. Good. Villains don't do autographs.")
						end,
					},
				}
			end
		end,
	},
	{
		id = "premium_costume_upgrade",
		title = "👔 Costume Upgrade!",
		emoji = "👔",
		textVariants = {
			"Your current look is... well, it's getting old. Time for an UPGRADE!",
			"Someone on social media roasted your outfit. 'Looking like a discount halloween costume!' Time to step up your game.",
			"A designer who specializes in powered-people outfits reached out. They want to create your SIGNATURE LOOK.",
		},
		text = "Your image matters. A proper costume or look could make you iconic. Every great hero (or villain) has a signature style!",
		question = "What's your new look?",
		category = "superhero_reputation",
		weight = 16,
		minAge = 14,
		maxAge = 99,
		oneTime = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not requiresStage(state, 2) then return false end
			if state.Flags and state.Flags.costume_chosen then return false end
			return isHeroPath(state) or isVillainPath(state)
		end,

		choices = function(state)
			local isHero = isHeroPath(state)

			if isHero then
				return {
					{
						text = "🦸 Classic hero look - bright colors, cape, mask!",
						effects = { Happiness = 15 },
						setFlags = { costume_chosen = true, costume_style = "classic" },
						feedText = "Classic hero outfit!",
						onResolve = function(s)
							s.Fame = math.min(100, (s.Fame or 0) + 5)
							safeAddFeed(s, "🦸 You look INCREDIBLE! Bright colors, flowing cape, domino mask. Classic hero vibes. People cheer when they see you coming!")
						end,
					},
					{
						text = "🥷 Sleek stealth suit - dark, tactical, modern",
						effects = { Happiness = 12, Smarts = 3 },
						setFlags = { costume_chosen = true, costume_style = "stealth" },
						feedText = "Stealth suit activated!",
						onResolve = function(s)
							s.Fame = math.min(100, (s.Fame or 0) + 3)
							safeAddFeed(s, "🥷 Your new stealth suit is SICK! Dark, tactical, high-tech. You move through the shadows like a ghost. Criminals never see you coming!")
						end,
					},
					{
						text = "⚡ Tech-enhanced armor - built-in gadgets!",
						effects = { Happiness = 15, Smarts = 5 },
						setFlags = { costume_chosen = true, costume_style = "tech" },
						feedText = "High-tech armor!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.power_progress = math.min(100, safeNumFlag(s, "power_progress", 0) + 3)
							s.Flags.superhero_progress = s.Flags.power_progress
							s.Fame = math.min(100, (s.Fame or 0) + 5)
							safeAddFeed(s, "⚡ Your tech armor is AMAZING! HUD display, comms system, power amplifiers. You look like you stepped out of a movie!")
						end,
					},
				}
			else
				return {
					{
						text = "🖤 Menacing dark look - all black, intimidating",
						effects = { Happiness = 15 },
						setFlags = { costume_chosen = true, costume_style = "dark" },
						feedText = "Intimidating new look!",
						onResolve = function(s)
							s.Fame = math.min(100, (s.Fame or 0) + 5)
							safeAddFeed(s, "🖤 Your new look is TERRIFYING! All black, sharp edges, glowing eyes. People cross the street when they see you. Perfect.")
						end,
					},
					{
						text = "👑 Royal villain style - expensive, commanding",
						effects = { Happiness = 15 },
						setFlags = { costume_chosen = true, costume_style = "royal_villain" },
						feedText = "Regal villain look!",
						onResolve = function(s)
							s.Fame = math.min(100, (s.Fame or 0) + 5)
							safeAddFeed(s, "👑 You look like a KING. Expensive fabrics, gold accents, commanding presence. You don't just look powerful - you look like you OWN the world.")
						end,
					},
					{
						text = "😈 Chaotic style - unpredictable, wild, scary",
						effects = { Happiness = 12 },
						setFlags = { costume_chosen = true, costume_style = "chaotic" },
						feedText = "Chaotic new look!",
						onResolve = function(s)
							s.Fame = math.min(100, (s.Fame or 0) + 3)
							modifyAlignment(s, -3)
							safeAddFeed(s, "😈 Your new style is WILD! Unpredictable, ever-changing, covered in symbols. People can't tell if you're a villain or a force of nature. That's the point.")
						end,
					},
				}
			end
		end,
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- SIDEKICK / MENTORING EVENTS
-- ═══════════════════════════════════════════════════════════════════════════════
SuperheroPremiumEvents.SidekickEvents = {
	{
		id = "premium_sidekick_discovery",
		title = "🌟 A Young Power Awakens",
		emoji = "🌟",
		textVariants = {
			"A teenager just manifested powers for the first time - in the middle of a crowded school. Cameras are everywhere. They're scared, confused, and the government is already mobilizing. You remember what that felt like.",
			"You spotted a kid using powers in an alley, trying to stop a mugging. They're untrained and reckless - they almost hurt themselves. But the intent was there. They remind you of yourself.",
			"A social media video went viral: a teenager accidentally lifted a car while angry. Now they're being hunted by both the government AND criminals who want to recruit them. They need guidance.",
		},
		text = "A young person with newly awakened powers needs help. They're scared and alone. You were in their shoes once.",
		question = "What do you do about this young powered individual?",
		category = "superhero_sidekick",
		weight = 18,
		minAge = 22,
		maxAge = 99,
		oneTime = true,
		isMilestone = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not requiresStage(state, 4) then return false end
			if state.Flags and state.Flags.has_sidekick then return false end
			return isHeroPath(state) or isVillainPath(state)
		end,

		choices = function(state)
			local isHero = isHeroPath(state)
			local powerEmoji = getPowerEmoji(getPowerType(state) or "strength")

			local sidekickNames
			if isHero then
				sidekickNames = {"Spark", "Flash Kid", "Echo", "Flicker", "Bolt", "Dash Jr", "Nimbus", "Ember"}
			else
				sidekickNames = {"Shade", "Fang", "Hex", "Ripple", "Slink", "Dagger", "Wisp", "Thorn"}
			end
			local sidekickName = sidekickNames[RANDOM:NextInteger(1, #sidekickNames)]

			return {
				{
					text = powerEmoji .. " Take them under your wing - train them!",
					effects = { Happiness = 15, Smarts = 5 },
					feedText = "You found a sidekick!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.has_sidekick = true
						s.Flags.sidekick_name = sidekickName
						s.Flags.sidekick_loyalty = 80
						s.Flags.sidekick_skill = 10
						s.Flags.mentor = true
						modifyAlignment(s, isHero and 15 or -10)
						safeAddFeed(s, powerEmoji .. " You took " .. sidekickName .. " under your wing! They're eager, raw, and look up to you with absolute trust. Time to shape the next generation of " .. (isHero and "heroes" or "powered individuals") .. "!")
					end,
				},
				{
					text = "🏫 Point them toward a safe place to learn on their own",
					effects = { Happiness = 5 },
					feedText = "Guiding from afar...",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.guided_young_hero = true
						modifyAlignment(s, 5)
						safeAddFeed(s, "🏫 You helped them find a safe place to develop their powers. You didn't take them on as a sidekick, but you made sure they had a chance. Sometimes that's enough.")
					end,
				},
				{
					text = "❌ Not my problem - I work alone",
					effects = { Happiness = -5 },
					feedText = "Walking away...",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.refused_sidekick = true
						local roll = math.random(1, 100)
						if roll <= 30 then
							s.Flags.sidekick_went_villain = true
							safeAddFeed(s, "❌ You walked away. Three months later, that kid made headlines - as a VILLAIN. They fell in with the wrong crowd. Could you have prevented that?")
						else
							safeAddFeed(s, "❌ You walked away. It's not your responsibility. You can barely handle your own life. Right? ...Right?")
						end
					end,
				},
			}
		end,
	},
	{
		id = "premium_sidekick_betrayal",
		title = "💔 Sidekick's Betrayal",
		emoji = "💔",
		textVariants = {
			"Your sidekick has been acting strange lately. Missed training sessions. Secretive phone calls. Today you found out why - they've been feeding information to your enemies.",
			"You trusted them with everything. Your identity. Your weaknesses. Your plans. And they used ALL of it. Your sidekick just sold you out.",
			"The person you mentored, trained, and protected just publicly denounced you. They called you a tyrant. A control freak. They're going solo - and they're taking your enemies' side.",
		},
		text = "Your sidekick has betrayed your trust. Everything you built together is crumbling.",
		question = "How do you handle this betrayal?",
		category = "superhero_sidekick",
		weight = 15,
		minAge = 24,
		maxAge = 99,
		oneTime = true,
		isMilestone = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not state or not state.Flags then return false end
			if not state.Flags.has_sidekick then return false end
			if state.Flags.sidekick_betrayed then return false end
			local loyalty = safeNumFlag(state, "sidekick_loyalty", 80)
			return loyalty < 40
		end,

		choices = {
			{
				text = "💔 Forgive them - everyone makes mistakes",
				effects = { Happiness = -10, Smarts = 5 },
				setFlags = { sidekick_forgiven = true },
				feedText = "Showing mercy...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					local roll = math.random(1, 100)
					if roll <= 50 then
						s.Flags.sidekick_loyalty = 90
						s.Flags.sidekick_returned = true
						modifyAlignment(s, 15)
						safeAddFeed(s, "💔 You forgave them. They broke down crying. 'I'm so sorry,' they whispered. Your mercy changed them forever. They're more loyal now than they ever were before.")
					else
						s.Flags.sidekick_betrayed = true
						s.Flags.has_sidekick = nil
						safeAddFeed(s, "💔 You tried to forgive, but they took your mercy as weakness. They're gone for good. The lesson: trust is a gamble.")
					end
				end,
			},
			{
				text = "😤 Cut them off completely - no second chances",
				effects = { Happiness = -5 },
				setFlags = { sidekick_betrayed = true },
				feedText = "Ending the partnership...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.has_sidekick = nil
					s.Flags.sidekick_betrayed = true
					s.Flags.sidekick_cut_off = true
					safeAddFeed(s, "😤 You cut them off. Changed your base codes, moved locations, severed all contact. They're dead to you. The partnership is OVER.")
				end,
			},
			{
				text = "⚔️ They know too much - they're a threat now",
				effects = { Happiness = 5 },
				setFlags = { sidekick_hunted = true },
				feedText = "They became the enemy...",
				eligibility = function(s) return isVillainPath(s), "Only villains hunt former allies" end,
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.has_sidekick = nil
					s.Flags.sidekick_betrayed = true
					s.Flags.hunting_former_ally = true
					modifyAlignment(s, -20)
					safeAddFeed(s, "⚔️ They know your identity, your plans, your weaknesses. You can't let that information walk around freely. The hunt begins. Former student. Current target.")
				end,
			},
		},
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- GOVERNMENT / AGENCY EVENTS (Premium)
-- ═══════════════════════════════════════════════════════════════════════════════
SuperheroPremiumEvents.GovernmentEvents = {
	{
		id = "premium_government_registration",
		title = "🏛️ The Powered Persons Registration Act",
		emoji = "🏛️",
		textVariants = {
			"The government has passed a law: ALL powered individuals must register their identity, powers, and address with a federal agency. Failure to comply is a felony. The debate is tearing the country apart.",
			"Breaking news: Congress passed the Superhuman Registration Act. Every powered person must register or face prison. Some heroes are complying. Others are going underground. Where do you stand?",
			"The President addressed the nation: 'Powered individuals must be accountable.' Registration centers are opening nationwide. The powered community is divided. Heroes are picking sides.",
		},
		text = "The government wants all powered individuals to register. This decision will define the powered community for generations.",
		question = "Do you register your powers with the government?",
		category = "superhero_government",
		weight = 20,
		minAge = 18,
		maxAge = 99,
		oneTime = true,
		isMilestone = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not requiresStage(state, 3) then return false end
			if not state.Flags then return false end
			if state.Flags.registration_decided then return false end
			if not (isHeroPath(state) or isVillainPath(state)) then return false end
			return true
		end,

		choices = {
			{
				text = "✅ Register - transparency builds trust",
				effects = { Happiness = -5, Smarts = 5 },
				setFlags = { registration_decided = true, registered_hero = true, government_ally = true },
				feedText = "Registering with the government...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.identity_public = true
					s.Fame = math.min(100, (s.Fame or 0) + 15)
					modifyAlignment(s, 10)
					safeAddFeed(s, "✅ You registered. Your identity is now on file. The government sees you as an ally. Some powered people see you as a traitor. But you believe in accountability. The public trusts you more than ever.")
				end,
			},
			{
				text = "❌ Refuse - this violates civil rights!",
				effects = { Happiness = 10 },
				setFlags = { registration_decided = true, unregistered = true, government_rebel = true },
				feedText = "Going underground...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.underground_hero = true
					s.Flags.wanted_by_government = true
					modifyAlignment(s, isHeroPath(s) and 5 or -5)
					safeAddFeed(s, "❌ You refused to register. Now you're technically a fugitive. But you stood up for what you believe in. The underground powered community sees you as a LEADER. The government sees you as a problem.")
				end,
			},
			{
				text = "🤝 Negotiate - propose a compromise",
				effects = { Smarts = 10, Happiness = 5 },
				setFlags = { registration_decided = true, registration_diplomat = true },
				feedText = "Proposing alternatives...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					local roll = math.random(1, 100)
					if roll <= 40 then
						s.Flags.government_compromise = true
						s.Flags.powered_ambassador = true
						s.Fame = math.min(100, (s.Fame or 0) + 20)
						safeAddFeed(s, "🤝 You proposed a compromise: voluntary registration with identity protections. The government accepted! You're now the official liaison between powered people and the government. A bridge between two worlds.")
					else
						s.Flags.compromise_failed = true
						s.Flags.wanted_by_government = true
						safeAddFeed(s, "🤝 You tried to negotiate, but the government wasn't interested in compromise. 'Register or face consequences.' Now you're in a difficult position.")
					end
				end,
			},
		},
	},
	{
		id = "premium_government_task_force",
		title = "🏛️ Government Task Force Invitation",
		emoji = "🏛️",
		text = function(state)
			local isHero = isHeroPath(state)
			if isHero then
				return "The Department of Defense has been watching your heroics. They want to recruit you for a classified task force of powered individuals. Government resources, military backing, international authority. But you'd answer to them."
			else
				return "A mysterious government agent has made you an offer: work for a secret division. They'll erase your past and pay extremely well. But you'd answer to THEM."
			end
		end,
		question = "Join the government's powered task force?",
		category = "superhero_government",
		weight = 18,
		minAge = 20,
		maxAge = 99,
		oneTime = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not requiresStage(state, 4) then return false end
			if not state.Flags then return false end
			if state.Flags.government_task_force then return false end
			if not (isHeroPath(state) or isVillainPath(state)) then return false end
			return true
		end,

		choices = {
			{
				text = "🎖️ Join the task force - serve your country",
				effects = { Happiness = 10, Money = 100000 },
				setFlags = { government_task_force = true, government_agent = true },
				feedText = "Joining the task force!",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.government_task_force = true
					s.Flags.has_government_clearance = true
					s.Flags.military_connections = true
					s.Money = (s.Money or 0) + 100000
					s.Fame = math.min(100, (s.Fame or 0) + 10)
					modifyAlignment(s, isHeroPath(s) and 10 or 5)
					safeAddFeed(s, "🎖️ You joined the government task force! Top-secret clearance, government resources, and a team of powered operatives. You're now officially a national asset. The missions are dangerous, but the resources are unmatched.")
				end,
			},
			{
				text = "🚫 Decline - I don't answer to politicians",
				effects = { Happiness = 5 },
				setFlags = { rejected_government = true, independent_hero = true },
				feedText = "Staying independent...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					modifyAlignment(s, isHeroPath(s) and 5 or -5)
					safeAddFeed(s, "🚫 You declined. 'I appreciate the offer, but I work better solo.' The agent wasn't happy. 'We'll be watching,' they said. You're on their radar now - for better or worse.")
				end,
			},
			{
				text = "🕵️ Accept but spy for the powered community",
				effects = { Smarts = 10 },
				setFlags = { government_task_force = true, double_agent = true },
				feedText = "Playing both sides...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.government_task_force = true
					s.Flags.has_government_clearance = true
					s.Flags.double_agent = true
					s.Money = (s.Money or 0) + 100000
					safeAddFeed(s, "🕵️ You joined... but you're playing both sides. Government clearance, classified intel, and you're feeding information back to the powered community. The most dangerous game. If they find out, it's treason.")
				end,
			},
		},
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- CONNECTED MISSION CHAINS (Premium - multi-event story arcs)
-- ═══════════════════════════════════════════════════════════════════════════════
SuperheroPremiumEvents.MissionChainEvents = {
	{
		id = "premium_underground_network_1",
		title = "🌐 The Underground Network",
		emoji = "🌐",
		textVariants = {
			"Encrypted messages have been circulating among powered individuals. Someone is building a network - a secret society of the superpowered. They want you in.",
			"A mysterious symbol has been appearing across the city - graffiti, digital codes, even carved into buildings. It's a signal. Powered people are organizing. And they want YOU.",
			"You received a blank envelope. Inside: coordinates, a time, and a symbol you've never seen before. But somehow, you KNOW it's meant for powered individuals only.",
		},
		text = "An underground network of powered individuals is forming. They want you to join their inner circle.",
		question = "Do you investigate the underground network?",
		category = "superhero_mission_chain",
		weight = 20,
		minAge = 18,
		maxAge = 99,
		oneTime = true,
		isMilestone = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not requiresStage(state, 3) then return false end
			if state.Flags and state.Flags.underground_network_decided then return false end
			return true
		end,

		choices = {
			{
				text = "🔍 Investigate cautiously - gather intel first",
				effects = { Smarts = 8, Happiness = 5 },
				setFlags = { underground_network_decided = true, investigating_network = true },
				feedText = "Investigating the network...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.underground_contact = true
					s.Flags.network_intel = 1
					s.Flags.pending_network_mission = true
					safeAddFeed(s, "🔍 You followed the trail carefully. Dead drops, encrypted communications, hidden meeting points. The network is REAL - and it's bigger than you imagined. Hundreds of powered individuals, organized. Now you need to decide: are they allies or threats?")
				end,
			},
			{
				text = "🤝 Join them - powered people need to stick together",
				effects = { Happiness = 15 },
				setFlags = { underground_network_decided = true, network_member = true },
				feedText = "Joining the network!",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.underground_contact = true
					s.Flags.network_rank = 1
					if not s.Flags.has_team then
						s.Flags.has_team = true
						s.Flags.team_size = 3
					else
						s.Flags.team_size = safeNumFlag(s, "team_size", 0) + 2
					end
					modifyAlignment(s, isHeroPath(s) and 10 or -10)
					safeAddFeed(s, "🤝 You joined the underground network! They call themselves 'The Circuit.' You've been given a rank, a codename, and access to resources you never knew existed. The powered community has your back now.")
				end,
			},
			{
				text = "🚫 Report them to the authorities",
				effects = { Happiness = -5, Smarts = 5 },
				setFlags = { underground_network_decided = true, reported_network = true },
				feedText = "Alerting the authorities...",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.government_informant = true
					modifyAlignment(s, 5)
					local roll = math.random(1, 100)
					if roll <= 60 then
						safeAddFeed(s, "🚫 You reported the network. The government made arrests, but the core leadership escaped. Now they know someone snitched. If they find out it was you... you've made powerful enemies.")
						s.Flags.network_enemy = true
					else
						safeAddFeed(s, "🚫 You reported the network, but the government bungled the operation. Nothing happened. Now the network knows someone tried to expose them, and the government thinks you gave them bad intel. Lose-lose.")
					end
				end,
			},
			{
				text = "❌ Ignore it - not my problem",
				effects = { Happiness = 0 },
				setFlags = { underground_network_decided = true, ignored_network = true },
				feedText = "Walking away...",
				onResolve = function(s)
					safeAddFeed(s, "❌ You ignored the invitation. Life goes on. But the network is still out there, growing. And they'll remember that you chose not to be part of it.")
				end,
			},
		},
	},
	{
		id = "premium_underground_network_2",
		title = "🌐 The Network's First Mission",
		emoji = "🌐",
		text = function(state)
			if state.Flags and state.Flags.network_member then
				return "The Circuit has given you your first official mission. A research lab is conducting illegal experiments on captured powered individuals. They're creating weapons from harvested abilities. The Circuit wants you to shut it down."
			else
				return "Your investigation into the underground network led you to something disturbing: a research lab is conducting experiments on CAPTURED powered individuals. They're being held against their will. Someone has to act."
			end
		end,
		question = "A lab is experimenting on powered people. What do you do?",
		category = "superhero_mission_chain",
		weight = 20,
		minAge = 19,
		maxAge = 99,
		oneTime = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not state.Flags then return false end
			return state.Flags.network_member or state.Flags.investigating_network
		end,

		choices = function(state)
			local powerType = getPowerType(state) or "strength"
			local powerEmoji = getPowerEmoji(powerType)

			return {
				{
					text = powerEmoji .. " Assault the lab - free everyone NOW!",
					effects = { Health = -15, Happiness = 15 },
					feedText = "Storming the facility!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						local roll = math.random(1, 100)
						local powerLevel = safeNumFlag(s, "power_progress", 0)
						local winChance = 40 + math.floor(powerLevel / 3) + (s.Flags.has_team and 15 or 0)
						if roll <= winChance then
							s.Flags.lab_destroyed = true
							s.Flags.freed_prisoners = true
							s.Money = (s.Money or 0) + math.random(20000, 80000)
							modifyAlignment(s, isHeroPath(s) and 20 or 10)
							s.Fame = math.min(100, (s.Fame or 0) + 10)
							safeAddFeed(s, powerEmoji .. " You stormed the lab and FREED every prisoner! The scientists fled. The evidence is secured. These people owe you their lives. You're a true " .. (isHeroPath(s) and "hero" or "liberator") .. "!")
						else
							s.Flags.lab_assault_failed = true
							if s.ModifyStat then s:ModifyStat("Health", -20) end
							safeAddFeed(s, powerEmoji .. " The lab had defenses you didn't expect - power dampeners! You barely escaped. The prisoners are still trapped. You need a better plan.")
						end
					end,
				},
				{
					text = "🕵️ Infiltrate quietly - gather evidence and plan",
					effects = { Smarts = 10, Happiness = 5 },
					feedText = "Going undercover...",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.lab_intel = true
						s.Flags.network_intel = safeNumFlag(s, "network_intel", 0) + 1
						safeAddFeed(s, "🕵️ You infiltrated the lab disguised as a new hire. What you found was horrifying - dozens of powered people in containment. You copied the files, mapped the layout, and got out. Now you have everything you need for a PERFECT rescue mission.")
					end,
				},
				{
					text = "📱 Expose it to the media - let the world see",
					effects = { Smarts = 5 },
					feedText = "Going public...",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.lab_exposed = true
						s.Fame = math.min(100, (s.Fame or 0) + 15)
						modifyAlignment(s, 10)
						safeAddFeed(s, "📱 You leaked everything to the press. The story exploded worldwide. '#FreePoweredPeople' trended for a week. The government was forced to shut down the lab. The prisoners were freed. But the people behind it? They're still out there.")
					end,
				},
			}
		end,
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- LEGACY / ENDGAME EVENTS (Premium)
-- ═══════════════════════════════════════════════════════════════════════════════
SuperheroPremiumEvents.LegacyEvents = {
	{
		id = "premium_hero_legacy",
		title = "🏛️ Your Legacy",
		emoji = "🏛️",
		text = function(state)
			local isHero = isHeroPath(state)
			local powerType = getPowerType(state) or "strength"
			if isHero then
				return "You've been a hero for decades now. The city you protect has named a park after you. Children dress up as you for Halloween. You're not just a hero anymore - you're an INSTITUTION. But you're getting older. The question that keeps you up at night: what happens when you're gone?"
			else
				return "Your name is whispered in fear across continents. Your empire spans the globe. You have more power, more wealth, and more influence than any single person in history. But even villains grow old. The question: what do you do with everything you've built?"
			end
		end,
		question = "What is your legacy?",
		category = "superhero_legacy",
		weight = 15,
		minAge = 45,
		maxAge = 99,
		oneTime = true,
		isMilestone = true,

		eligibility = function(state)
			if not hasSuperheroGamepass(state) then return false end
			if not hasPowers(state) then return false end
			if not requiresStage(state, 6) then return false end
			if state.Flags and state.Flags.legacy_decided then return false end
			return true
		end,

		choices = function(state)
			local isHero = isHeroPath(state)
			local hasSidekick = state.Flags and state.Flags.has_sidekick
			local sidekickName = state.Flags and state.Flags.sidekick_name or "your protégé"

			local choices = {}

			if hasSidekick then
				table.insert(choices, {
					text = "🌟 Pass the torch to " .. sidekickName,
					effects = { Happiness = 20 },
					setFlags = { legacy_decided = true, passed_torch = true },
					feedText = "Passing on the mantle!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.legacy_type = "successor"
						s.Flags.successor_name = sidekickName
						s.Fame = 100
						modifyAlignment(s, isHero and 15 or -5)
						safeAddFeed(s, "🌟 You passed the torch to " .. sidekickName .. ". They've grown from a scared kid into a " .. (isHero and "magnificent hero" or "formidable power") .. ". Your legacy lives on through them. The next generation is ready.")
					end,
				})
			end

			table.insert(choices, {
				text = "🏫 Found a school for powered individuals",
				effects = { Happiness = 18, Money = -500000 },
				setFlags = { legacy_decided = true, founded_school = true },
				feedText = "Building a school!",
				eligibility = function(s) return (s.Money or 0) >= 500000, "Need $500,000 to found a school" end,
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.legacy_type = "academy"
					s.Fame = 100
					modifyAlignment(s, 20)
					safeAddFeed(s, "🏫 You founded an academy for powered individuals! A place where young people with abilities can learn, grow, and choose their path. Your legacy isn't just what you did - it's everyone you helped become who THEY are.")
				end,
			})

			table.insert(choices, {
				text = "📖 Write your story - inspire future generations",
				effects = { Happiness = 15, Smarts = 10, Money = 2000000 },
				setFlags = { legacy_decided = true, wrote_memoir = true },
				feedText = "Writing your story!",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.legacy_type = "memoir"
					s.Fame = 100
					safeAddFeed(s, "📖 Your memoir became the best-selling book of all time. Every powered person who reads it sees themselves in your story. Your words will guide heroes and villains for centuries.")
				end,
			})

			if isHero then
				table.insert(choices, {
					text = "🛡️ Create a permanent peace between powered and normal people",
					effects = { Happiness = 25 },
					setFlags = { legacy_decided = true, peacemaker = true },
					feedText = "Building bridges...",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.legacy_type = "peace"
						s.Fame = 100
						modifyAlignment(s, 25)
						safeAddFeed(s, "🛡️ You spent your final years as a diplomat, building bridges between powered and non-powered communities. The world you leave behind is one where EVERYONE is accepted. The greatest heroic act wasn't fighting villains - it was fighting fear.")
					end,
				})
			else
				table.insert(choices, {
					text = "👑 Build an empire that outlasts you",
					effects = { Happiness = 20, Money = 10000000 },
					setFlags = { legacy_decided = true, empire_builder = true },
					feedText = "Building your empire!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.legacy_type = "empire"
						s.Fame = 100
						modifyAlignment(s, -20)
						safeAddFeed(s, "👑 Your empire will outlast you. The systems you built, the networks you created, the fear you instilled - they're self-sustaining now. Even after you're gone, the world will remember your name. And tremble.")
					end,
				})
			end

			return choices
		end,
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- YEARLY PROCESSING - Similar to RoyaltyEvents.processYearlyRoyalUpdates
-- ═══════════════════════════════════════════════════════════════════════════════

function SuperheroPremiumEvents.processYearlySuperheroUpdates(state)
	if not state then return {} end
	state.Flags = state.Flags or {}
	if not hasSuperheroGamepass(state) then return {} end
	if not hasPowers(state) then return {} end

	local events = {}
	local flags = state.Flags

	-- Sidekick skill growth (only if sidekick exists and hasn't been betrayed)
	if flags.has_sidekick and not flags.sidekick_betrayed then
		local skill = safeNumFlag(state, "sidekick_skill", 10)
		local loyalty = safeNumFlag(state, "sidekick_loyalty", 80)
		flags.sidekick_skill = math.min(100, skill + RANDOM:NextInteger(2, 6))
		if loyalty > 50 then
			flags.sidekick_loyalty = math.min(100, loyalty + RANDOM:NextInteger(0, 2))
		elseif loyalty > 20 then
			flags.sidekick_loyalty = math.max(0, loyalty - RANDOM:NextInteger(1, 5))
		else
			flags.sidekick_loyalty = math.max(0, loyalty - RANDOM:NextInteger(3, 8))
		end
	end

	-- Nemesis rivalry escalation (intensity grows each year)
	if flags.has_nemesis and not flags.nemesis_redeemed then
		local intensity = safeNumFlag(state, "nemesis_rivalry_intensity", 50)
		local encounters = safeNumFlag(state, "nemesis_encounters", 0)
		if intensity > 0 and intensity < 100 then
			local growth = RANDOM:NextInteger(1, 3 + math.min(encounters, 5))
			flags.nemesis_rivalry_intensity = math.min(100, intensity + growth)
		end
	end

	-- HQ maintenance (deducted silently - not an event, just upkeep)
	if flags.has_headquarters and flags.hq_type and flags.hq_type ~= "home_base" then
		local maintenanceCosts = {
			watchtower = 25000, bunker = 10000,
			island_lair = 50000, factory_lair = 15000,
		}
		local cost = maintenanceCosts[flags.hq_type] or 0
		if cost > 0 then
			local money = state.Money or 0
			if money >= cost then
				state.Money = money - cost
			else
				-- Can't afford maintenance - HQ degrades
				local level = safeNumFlag(state, "hq_level", 1)
				if level > 0 then
					flags.hq_level = level - 1
					table.insert(events, {
						message = "🏗️ You couldn't afford HQ maintenance ($" .. cost .. "). Your base is deteriorating!",
					})
				end
			end
		end
	end

	-- Team morale check (low chance of autonomous mission success)
	if flags.has_team then
		local teamSize = safeNumFlag(state, "team_size", 0)
		if teamSize > 0 and RANDOM:NextInteger(1, 100) <= (5 + teamSize * 2) then
			local progress = safeNumFlag(state, "power_progress", 0)
			flags.power_progress = math.min(100, progress + 2)
			flags.superhero_progress = flags.power_progress
			table.insert(events, {
				message = "🦸‍♂️ Your team completed a mission on their own! They're getting stronger.",
			})
		end
	end

	return events
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- COLLECT ALL EVENTS
-- ═══════════════════════════════════════════════════════════════════════════════

SuperheroPremiumEvents.events = {}

local function addEvents(eventTable)
	if not eventTable then return end
	for _, event in ipairs(eventTable) do
		table.insert(SuperheroPremiumEvents.events, event)
	end
end

addEvents(SuperheroPremiumEvents.TeenTrainingEvents)
addEvents(SuperheroPremiumEvents.ReputationEvents)
addEvents(SuperheroPremiumEvents.SidekickEvents)
addEvents(SuperheroPremiumEvents.GovernmentEvents)
addEvents(SuperheroPremiumEvents.MissionChainEvents)
addEvents(SuperheroPremiumEvents.LegacyEvents)

return SuperheroPremiumEvents
