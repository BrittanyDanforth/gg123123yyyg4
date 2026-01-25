--[[
	GLeagueEvents.lua
	AAA-quality G-League basketball career events
	
	PURPOSE: Provide G-League career path as alternative route to NBA
	
	CRITICAL FLAG CHAINS:
	- g_league_player: Base flag for G-League status
	- g_league_signed, g_league_callup: Contract flags
	- nba_prospect, nba_callup_eligible: NBA progression
	- two_way_contract, exhibit_10: Contract types
	
	This is an ALTERNATIVE path to NBA for players who:
	- Went undrafted
	- Didn't play college basketball
	- Are trying to make it back to the NBA
]]

local GLeagueEvents = {}

local RANDOM = Random.new()

-- ═══════════════════════════════════════════════════════════════════════════════
-- HELPER FUNCTIONS
-- ═══════════════════════════════════════════════════════════════════════════════

local function formatMoney(amount)
	if amount >= 1000000 then
		return string.format("$%.1fM", amount / 1000000)
	elseif amount >= 1000 then
		return string.format("$%.0fK", amount / 1000)
	end
	return "$" .. tostring(amount)
end

-- Check if player is in G-League
-- CRITICAL FIX: Must match LifeBackend's nba_g_league_player flag!
local function isGLeaguePlayer(state)
	if not state.Flags then return false end
	return state.Flags.nba_g_league_player or state.Flags.g_league_player or state.Flags.g_league_signed
end

-- Check if player has basketball background
local function hasBasketballBackground(state)
	if not state.Flags then return false end
	local f = state.Flags
	return f.plays_basketball or f.varsity_basketball or f.college_basketball or
		   f.basketball_talent or f.aau_player or f.basketball_prodigy or
		   f.overseas_basketball or f.former_nba_player
end

-- Check if player can pursue G-League
local function canPursueGLeague(state)
	if not state then return false end
	if state.Flags and state.Flags.in_prison then return false end
	if state.Flags and state.Flags.nba_player then return false end -- Already in NBA
	local age = state.Age or 18
	return age >= 18 and age <= 35
end

GLeagueEvents.events = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- G-LEAGUE TRYOUT AND ENTRY (Ages 18-30)
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "g_league_tryout_opportunity",
		title = "🏀 G-League Open Tryout!",
		emoji = "🏀",
		text = "The NBA G-League is holding open tryouts! It's a long shot, but this is how undrafted players make it to the NBA!",
		category = "g_league",
		weight = 20,
		minAge = 18, maxAge = 30,
		baseChance = 0.45,
		oneTime = true,
		eligibility = function(state)
			if not canPursueGLeague(state) then return false end
			if not hasBasketballBackground(state) then return false end
			if state.Flags and state.Flags.g_league_player then return false end
			return true
		end,
		blockedByFlags = { g_league_player = true, nba_player = true, in_prison = true },
		
		choices = {
			{
				text = "🏀 Try out! ($250 registration)",
				effects = { Money = -250, Health = -5, Happiness = 8 },
				feedText = "Showing what I've got!",
				eligibility = function(state) return (state.Money or 0) >= 250 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					
					if state.Flags.college_basketball then bonus = bonus + 25 end
					if state.Flags.basketball_prodigy then bonus = bonus + 20 end
					if state.Flags.aau_player then bonus = bonus + 15 end
					if state.Flags.varsity_basketball then bonus = bonus + 10 end
					if state.Flags.march_madness_star then bonus = bonus + 30 end
					if state.Flags.overseas_basketball then bonus = bonus + 20 end
					
					if roll + bonus >= 70 then
						state.Flags.g_league_player = true
						state.Flags.nba_g_league_player = true  -- CRITICAL: Match LifeBackend flag
						state.Flags.g_league_signed = true
						state.Flags.pro_basketball = true       -- CRITICAL: Required for NBA promotion
						state.Flags.basketball_career = true
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "nba_g_league",  -- CRITICAL: Match LifeBackend job id
							name = "G-League Player",
							company = "NBA G-League",
							salary = 45000,       -- Match LifeBackend salary
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 15)
						state:ModifyStat("Happiness", 30)
						state:AddFeed("🏀 SIGNED TO THE G-LEAGUE! You're one step away from the NBA! Dream is ALIVE!")
						
					elseif roll + bonus >= 45 then
						state.Flags.g_league_tryout_passed = true
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏀 Made an impression! Invited to training camp! No guaranteed contract yet though.")
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏀 Didn't make the cut. Tough competition. Keep working!")
					end
				end,
			},
			{
				text = "Not ready for this level",
				effects = { Happiness = -5 },
				feedText = "Maybe next year.",
			},
		},
	},
	
	{
		id = "g_league_draft",
		title = "🏀 G-League Draft!",
		emoji = "🏀",
		text = "The G-League Draft is happening! Teams are selecting players to fill their rosters!",
		category = "g_league",
		weight = 18,
		minAge = 18, maxAge = 28,
		baseChance = 0.40,
		oneTime = true,
		eligibility = function(state)
			if not canPursueGLeague(state) then return false end
			if not hasBasketballBackground(state) then return false end
			if state.Flags and state.Flags.g_league_player then return false end
			-- Available for those who went undrafted or are in the player pool
			return state.Flags and (state.Flags.nba_dream_setback or state.Flags.g_league_tryout_passed or
				   state.Flags.college_basketball or state.Flags.overseas_basketball)
		end,
		blockedByFlags = { g_league_player = true, nba_player = true },
		
		choices = {
			{
				text = "🏀 Wait for my name!",
				effects = { Happiness = 8 },
				feedText = "Draft day!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					
					if state.Flags.college_basketball then bonus = bonus + 20 end
					if state.Flags.march_madness_star then bonus = bonus + 25 end
					if state.Flags.overseas_basketball then bonus = bonus + 15 end
					if state.Flags.g_league_tryout_passed then bonus = bonus + 20 end
					
					if roll + bonus >= 55 then
						local round = RANDOM:NextInteger(1, 3)
						state.Flags.g_league_player = true
						state.Flags.nba_g_league_player = true  -- CRITICAL: Match LifeBackend flag
						state.Flags.g_league_signed = true
						state.Flags.g_league_drafted = true
						state.Flags.pro_basketball = true       -- CRITICAL: Required for NBA promotion
						state.Flags.basketball_career = true
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "nba_g_league",  -- CRITICAL: Match LifeBackend job id
							name = "G-League Player",
							company = "NBA G-League",
							salary = 45000,       -- Match LifeBackend salary
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 12)
						state:ModifyStat("Happiness", 25)
						state:AddFeed(string.format("🏀 DRAFTED in Round %d! G-League here we go! NBA WITHIN REACH!", round))
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("🏀 Went undrafted in the G-League draft. Try open tryouts next!")
					end
				end,
			},
		},
	},
	
	{
		id = "nba_exhibit_10_contract",
		title = "🏀 NBA Exhibit 10 Contract!",
		emoji = "🏀",
		text = "An NBA team is offering you an Exhibit 10 contract! You'll attend training camp with an NBA team!",
		category = "g_league",
		weight = 14,
		minAge = 19, maxAge = 30,
		baseChance = 0.30,
		oneTime = true,
		eligibility = function(state)
			if not hasBasketballBackground(state) then return false end
			if state.Flags and state.Flags.nba_player then return false end
			-- Need some basketball credentials
			return state.Flags and (state.Flags.college_basketball or state.Flags.g_league_player or
				   state.Flags.overseas_basketball or state.Flags.march_madness_star)
		end,
		blockedByFlags = { nba_player = true, exhibit_10_signed = true },
		
		choices = {
			{
				text = "🏀 Sign the Exhibit 10!",
				effects = { Happiness = 20 },
				feedText = "NBA training camp!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.exhibit_10_signed = true
					state.Flags.nba_training_camp = true
					
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.march_madness_star then bonus = 25 end
					if state.Flags.g_league_player then bonus = bonus + 15 end
					
					if roll + bonus >= 75 then
						-- Made the roster!
						state.Flags.nba_player = true
						state.Flags.g_league_player = nil
						
						local salary = RANDOM:NextInteger(500000, 1000000)
						state.CurrentJob = {
							id = "nba_player",
							name = "NBA Player",
							company = "NBA Team",
							salary = salary,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 35)
						state:ModifyStat("Happiness", 40)
						state:AddFeed(string.format("🏀 MADE THE NBA ROSTER!!! %s salary! THE DREAM IS REAL!", formatMoney(salary)))
						
					elseif roll + bonus >= 50 then
						-- Sent to G-League affiliate
						state.Flags.g_league_player = true
						state.Flags.nba_g_league_player = true  -- CRITICAL: Match LifeBackend flag
						state.Flags.g_league_signed = true
						state.Flags.nba_affiliate = true
						state.Flags.pro_basketball = true       -- CRITICAL: Required for NBA promotion
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "nba_g_league",  -- CRITICAL: Match LifeBackend job id
							name = "G-League Player (NBA Affiliate)",
							company = "NBA G-League",
							salary = 45000,       -- Match LifeBackend salary
							category = "sports",
						}
						
						local exhibit10Bonus = 7500
						state.Money = (state.Money or 0) + exhibit10Bonus
						state.Fame = math.min(100, (state.Fame or 0) + 10)
						state:ModifyStat("Happiness", 18)
						state:AddFeed(string.format("🏀 Waived but sent to G-League affiliate! %s bonus! NBA is watching!", formatMoney(exhibit10Bonus)))
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏀 Cut from training camp. No G-League assignment either. Tough break.")
					end
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- G-LEAGUE SEASON EVENTS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "g_league_season_grind",
		title = "🏀 G-League Season!",
		emoji = "🏀",
		text = "The G-League season is here! Play well and NBA teams will notice. This is your NBA audition every night!",
		category = "g_league",
		weight = 20,
		minAge = 18, maxAge = 35,
		baseChance = 0.60,
		cooldown = 2,
		eligibility = isGLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 Put up NBA numbers!",
				effects = { Health = -5, Happiness = 8 },
				feedText = "Dominating the G-League!",
				triggerMinigame = "mash",
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 25 or 0
					if state.Flags.basketball_prodigy then bonus = bonus + 15 end
					
					if roll + bonus >= 70 then
						state.Flags.g_league_standout = true
						state.Flags.nba_prospect = true
						state.Flags.nba_callup_eligible = true
						state:ModifyStat("Happiness", 25)
						state.Fame = math.min(100, (state.Fame or 0) + 15)
						
						local performanceBonus = RANDOM:NextInteger(5000, 15000)
						state.Money = (state.Money or 0) + performanceBonus
						state:AddFeed(string.format("🏀 DOMINANT SEASON! Averaging 25 points! NBA teams are CALLING! %s bonus!", formatMoney(performanceBonus)))
						
					elseif roll + bonus >= 40 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏀 Solid season! Showing you can play at this level!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏀 Struggling to stand out. G-League competition is tough.")
					end
				end,
			},
			{
				text = "Stay consistent",
				effects = { Health = 2, Happiness = 5 },
				feedText = "Steady performance.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 50 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🏀 Good season! Proving you belong at this level!")
					else
						state:AddFeed("🏀 Average season. Keep grinding!")
					end
				end,
			},
		},
	},
	
	{
		id = "nba_call_up",
		title = "🏀 NBA CALL-UP!!!",
		emoji = "🏀",
		text = "An NBA team needs a player! They're calling you up from the G-League! THIS IS IT!",
		category = "g_league",
		weight = 14,
		minAge = 19, maxAge = 35,
		baseChance = 0.25,
		cooldown = 2,
		eligibility = function(state)
			if not isGLeaguePlayer(state) then return false end
			return state.Flags and (state.Flags.g_league_standout or state.Flags.nba_prospect or 
				   state.Flags.nba_callup_eligible)
		end,
		blockedByFlags = { nba_player = true, in_prison = true },
		
		choices = {
			{
				text = "🏀 I'M READY FOR THE NBA!",
				effects = { Happiness = 30 },
				feedText = "THE SHOW!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 70 then
						-- Full call-up
						state.Flags.nba_player = true
						state.Flags.nba_callup = true
						state.Flags.g_league_success_story = true
						state.Flags.g_league_player = nil
						
						local salary = RANDOM:NextInteger(500000, 2000000)
						state.CurrentJob = {
							id = "nba_player",
							name = "NBA Player",
							company = "NBA Team",
							salary = salary,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 40)
						state:ModifyStat("Happiness", 45)
						state:AddFeed(string.format("🏀 NBA PLAYER!!! FROM G-LEAGUE TO THE SHOW! %s salary! DREAM ACHIEVED!", formatMoney(salary)))
						
					else
						-- 10-day contract
						state.Flags.ten_day_contract = true
						state.Flags.nba_experience = true
						
						local tenDayPay = RANDOM:NextInteger(50000, 100000)
						state.Money = (state.Money or 0) + tenDayPay
						state.Fame = math.min(100, (state.Fame or 0) + 20)
						state:ModifyStat("Happiness", 25)
						state:AddFeed(string.format("🏀 10-DAY CONTRACT with an NBA team! %s! Prove yourself in 10 days!", formatMoney(tenDayPay)))
					end
				end,
			},
		},
	},
	
	{
		id = "two_way_contract_offer",
		title = "🏀 Two-Way Contract Offer!",
		emoji = "🏀",
		text = "An NBA team is offering a two-way contract! You'll split time between the NBA and G-League!",
		category = "g_league",
		weight = 16,
		minAge = 19, maxAge = 30,
		baseChance = 0.35,
		oneTime = true,
		eligibility = function(state)
			if not isGLeaguePlayer(state) then return false end
			return state.Flags and state.Flags.g_league_standout
		end,
		blockedByFlags = { two_way_contract = true, nba_player = true },
		
		choices = {
			{
				text = "🏀 Sign the two-way!",
				effects = { Happiness = 25 },
				feedText = "Foot in the door!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.two_way_contract = true
					state.Flags.two_way_player = true
					state.Flags.nba_affiliated = true
					
					local salary = RANDOM:NextInteger(400000, 600000)
					state.CurrentJob = {
						id = "two_way_player",
						name = "Two-Way Contract Player",
						company = "NBA/G-League",
						salary = salary,
						category = "sports",
					}
					
					state.Fame = math.min(100, (state.Fame or 0) + 18)
					state:ModifyStat("Happiness", 22)
					state:AddFeed(string.format("🏀 SIGNED A TWO-WAY CONTRACT! %s! NBA GAMES INCOMING!", formatMoney(salary)))
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- G-LEAGUE LIFE EVENTS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "g_league_showcase",
		title = "🏀 G-League Showcase!",
		emoji = "🏀",
		text = "The G-League Showcase is happening! Every NBA team sends scouts. This is the BIGGEST audition of the year!",
		category = "g_league",
		weight = 18,
		minAge = 18, maxAge = 32,
		baseChance = 0.50,
		cooldown = 2,
		eligibility = isGLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 SHOW OUT!",
				effects = { Health = -5, Happiness = 10 },
				feedText = "Biggest game of the year!",
				triggerMinigame = "mash",
				minigameOptions = { difficulty = "hard" },
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 30 or 0
					
					if roll + bonus >= 65 then
						state.Flags.showcase_standout = true
						state.Flags.nba_callup_eligible = true
						state.Flags.nba_prospect = true
						state:ModifyStat("Happiness", 30)
						state.Fame = math.min(100, (state.Fame or 0) + 20)
						
						local bonusMoney = RANDOM:NextInteger(5000, 15000)
						state.Money = (state.Money or 0) + bonusMoney
						state:AddFeed(string.format("🏀 SHOWCASE MVP! 35 points! Every NBA team wants a meeting! %s bonus!", formatMoney(bonusMoney)))
					elseif roll + bonus >= 40 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🏀 Good showcase showing! Some teams are interested!")
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("🏀 Rough showcase. Didn't play your best when it mattered most.")
					end
				end,
			},
			{
				text = "Play within myself",
				effects = { Happiness = 5 },
				feedText = "No pressure.",
				onResolve = function(state)
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 45 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🏀 Solid showcase! Showed what you can do!")
					else
						state:AddFeed("🏀 Quiet showcase. Didn't really move the needle.")
					end
				end,
			},
		},
	},
	
	{
		id = "g_league_allstar",
		title = "⭐ G-League All-Star!",
		emoji = "⭐",
		text = "You've been selected for the G-League All-Star Game! Recognition for your great play!",
		category = "g_league",
		weight = 14,
		minAge = 18, maxAge = 32,
		baseChance = 0.30,
		cooldown = 2,
		eligibility = function(state)
			if not isGLeaguePlayer(state) then return false end
			return state.Flags and (state.Flags.g_league_standout or state.Flags.showcase_standout)
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "⭐ Show out in the All-Star game!",
				effects = { Happiness = 15 },
				feedText = "All-Star weekend!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.g_league_allstar = true
					state.Flags.nba_prospect = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 40 then
						state.Flags.allstar_mvp = true
						state:ModifyStat("Happiness", 25)
						state.Fame = math.min(100, (state.Fame or 0) + 18)
						state:AddFeed("⭐ G-LEAGUE ALL-STAR MVP! Every NBA team is taking notice!")
					else
						state:ModifyStat("Happiness", 15)
						state.Fame = math.min(100, (state.Fame or 0) + 10)
						state:AddFeed("⭐ Great All-Star showing! Represented well!")
					end
				end,
			},
		},
	},
	
	{
		id = "g_league_injury",
		title = "🏥 Injury During Game!",
		emoji = "🏥",
		text = "You went down during the game! The trainers are checking you out...",
		category = "g_league",
		weight = 12,
		minAge = 18, maxAge = 35,
		baseChance = 0.25,
		cooldown = 4,
		eligibility = isGLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🏥 Get checked out",
				effects = { Happiness = -5 },
				feedText = "Hoping it's nothing...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 55 then
						state:ModifyStat("Health", 5)
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🏥 Just a tweak! Rest a few games and you're good!")
					elseif roll <= 85 then
						state.Flags.minor_injury = true
						state:ModifyStat("Health", -10)
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏥 Sprain. Out 2-4 weeks. Frustrating timing.")
					else
						state.Flags.major_injury = true
						state:ModifyStat("Health", -25)
						state:ModifyStat("Happiness", -20)
						state:AddFeed("🏥 Serious injury. Season might be over. Long road ahead.")
					end
				end,
			},
		},
	},
	
	{
		id = "overseas_offer",
		title = "🌍 Overseas Basketball Offer",
		emoji = "🌍",
		text = "A European basketball team is offering you a contract! Better money than G-League but further from the NBA...",
		category = "g_league",
		weight = 14,
		minAge = 20, maxAge = 35,
		baseChance = 0.40,
		cooldown = 2,
		eligibility = isGLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🌍 Take the overseas money",
				effects = { Happiness = 10 },
				feedText = "Europe here I come!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.overseas_basketball = true
					state.Flags.g_league_player = nil
					state.Flags.international_player = true
					
					local salary = RANDOM:NextInteger(150000, 500000)
					state.CurrentJob = {
						id = "overseas_basketball",
						name = "International Basketball Player",
						company = "EuroLeague Team",
						salary = salary,
						category = "sports",
					}
					
					state.Fame = math.min(100, (state.Fame or 0) + 8)
					state:AddFeed(string.format("🌍 Signed overseas! %s! Living abroad and playing pro basketball!", formatMoney(salary)))
				end,
			},
			{
				text = "🏀 Stay in G-League, chase NBA",
				effects = { Happiness = 5 },
				feedText = "NBA or bust!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.committed_to_nba = true
					state:AddFeed("🏀 Staying in the G-League! The NBA dream is everything!")
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- G-LEAGUE RETIREMENT AND ALTERNATIVES
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "g_league_career_decision",
		title = "🏀 Career Crossroads",
		emoji = "🏀",
		text = "Years in the G-League without an NBA break. The money is tough, the travel is hard. Is it time to move on?",
		category = "g_league",
		weight = 12,
		minAge = 27, maxAge = 38,
		baseChance = 0.40,
		cooldown = 3,
		eligibility = function(state)
			if not isGLeaguePlayer(state) then return false end
			if state.Flags and state.Flags.nba_player then return false end
			return true
		end,
		blockedByFlags = { nba_player = true, in_prison = true },
		
		choices = {
			{
				text = "🏀 One more year! I can make it!",
				effects = { Health = -5, Happiness = 5 },
				feedText = "Not giving up!",
				onResolve = function(state)
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 20 then
						state.Flags = state.Flags or {}
						state.Flags.g_league_standout = true
						state.Flags.nba_prospect = true
						state:ModifyStat("Happiness", 25)
						state:AddFeed("🏀 BREAKOUT YEAR! Finally getting NBA looks!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏀 Another year in the G-League. Still chasing the dream...")
					end
				end,
			},
			{
				text = "🏠 Time to retire",
				effects = { Happiness = -8 },
				feedText = "Closing this chapter.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.retired_g_league = true
					state.Flags.retired_athlete = true
					state.Flags.g_league_player = nil
					state.CurrentJob = nil
					state.Flags.employed = nil
					state.Flags.has_job = nil
					
					state:ModifyStat("Happiness", 5)
					state:AddFeed("🏀 Retired from basketball. No regrets - you chased the dream. Time for chapter 2.")
				end,
			},
			{
				text = "🎓 Become a coach",
				effects = { Happiness = 10, Smarts = 5 },
				feedText = "Give back to the game.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.retired_g_league = true
					state.Flags.basketball_coach = true
					state.Flags.g_league_player = nil
					
					state.CurrentJob = {
						id = "basketball_coach",
						name = "Basketball Coach",
						company = "Basketball Organization",
						salary = 45000,
						category = "sports",
					}
					
					state:ModifyStat("Happiness", 15)
					state:AddFeed("🎓 Became a basketball coach! Teaching the next generation!")
				end,
			},
		},
	},
}

return GLeagueEvents
