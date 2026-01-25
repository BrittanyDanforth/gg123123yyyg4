--[[
	MinorLeagueEvents.lua
	AAA-quality comprehensive minor league baseball/sports career events
	
	PURPOSE: Provide minor league sports career path with proper flag progression
	
	CRITICAL FLAG CHAINS:
	- minor_league_player: Base flag for minor league status
	- aaa_player, aa_player, single_a_player: Specific levels
	- mlb_prospect, mlb_call_up: MLB progression
	- baseball_career, pro_baseball: Career flags
	
	These flags feed into: MLB Career, Coaching, Sports Management
]]

local MinorLeagueEvents = {}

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

-- Check if player is in minor leagues
local function isMinorLeaguePlayer(state)
	if not state.Flags then return false end
	return state.Flags.minor_league_player or state.Flags.single_a_player or 
		   state.Flags.aa_player or state.Flags.aaa_player
end

-- Check if player has baseball background
local function hasBaseballBackground(state)
	if not state.Flags then return false end
	local f = state.Flags
	return f.plays_baseball or f.varsity_baseball or f.college_baseball or
		   f.baseball_talent or f.travel_baseball or f.minor_league_potential
end

-- Check if player can pursue minor league
local function canPursueMinorLeague(state)
	if not state then return false end
	if state.Flags and state.Flags.in_prison then return false end
	local age = state.Age or 18
	return age >= 17 and age <= 30
end

-- Get current minor league level
local function getMinorLeagueLevel(state)
	if not state.Flags then return "none" end
	if state.Flags.aaa_player then return "AAA" end
	if state.Flags.aa_player then return "AA" end
	if state.Flags.single_a_player then return "A" end
	if state.Flags.rookie_ball then return "Rookie" end
	return "none"
end

MinorLeagueEvents.events = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MLB DRAFT EVENTS (Ages 17-22): Getting drafted
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "mlb_draft_eligible",
		title = "⚾ MLB Draft Day!",
		emoji = "⚾",
		text = "It's MLB Draft Day! Teams are selecting players. Your agent says you have a real shot at getting picked!",
		category = "minor_league",
		weight = 18,
		minAge = 18, maxAge = 23,
		baseChance = 0.40,
		oneTime = true,
		eligibility = function(state)
			if not canPursueMinorLeague(state) then return false end
			if not hasBaseballBackground(state) then return false end
			if state.Flags and state.Flags.mlb_drafted then return false end
			return true
		end,
		blockedByFlags = { mlb_drafted = true, in_prison = true },
		
		choices = {
			{
				text = "⚾ Wait for my name to be called!",
				effects = { Happiness = 10 },
				feedText = "Draft day nerves!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					
					if state.Flags.college_baseball then bonus = bonus + 20 end
					if state.Flags.baseball_talent then bonus = bonus + 15 end
					if state.Flags.travel_baseball then bonus = bonus + 10 end
					if state.Flags.varsity_baseball then bonus = bonus + 10 end
					if state.Flags.all_state_athlete then bonus = bonus + 20 end
					if state.Flags.baseball_prodigy then bonus = bonus + 25 end
					
					if roll + bonus >= 85 then
						-- TOP 3 ROUNDS - Great draft position
						local round = RANDOM:NextInteger(1, 3)
						local signingBonus = RANDOM:NextInteger(500000, 3000000)
						
						state.Money = (state.Money or 0) + signingBonus
						state.Flags.mlb_drafted = true
						state.Flags.minor_league_player = true
						state.Flags.single_a_player = true
						state.Flags.top_prospect = true
						state.Flags.pro_baseball = true          -- CRITICAL: Match LifeBackend flag
						state.Flags.baseball_career = true
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "minor_league_baseball",  -- CRITICAL: Match LifeBackend job id
							name = "Minor League Baseball Player (A)",
							company = "MLB Organization",
							salary = 15000,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 25)
						state:ModifyStat("Happiness", 35)
						state:AddFeed(string.format("⚾ DRAFTED IN ROUND %d! %s signing bonus! You're a PROFESSIONAL BASEBALL PLAYER!", round, formatMoney(signingBonus)))
						
					elseif roll + bonus >= 65 then
						-- MID ROUNDS (4-10)
						local round = RANDOM:NextInteger(4, 10)
						local signingBonus = RANDOM:NextInteger(100000, 400000)
						
						state.Money = (state.Money or 0) + signingBonus
						state.Flags.mlb_drafted = true
						state.Flags.minor_league_player = true
						state.Flags.single_a_player = true
						state.Flags.pro_baseball = true          -- CRITICAL: Match LifeBackend flag
						state.Flags.baseball_career = true
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "minor_league_baseball",  -- CRITICAL: Match LifeBackend job id
							name = "Minor League Baseball Player (A)",
							company = "MLB Organization",
							salary = 15000,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 15)
						state:ModifyStat("Happiness", 25)
						state:AddFeed(string.format("⚾ Drafted Round %d! %s signing bonus! Minor league journey begins!", round, formatMoney(signingBonus)))
						
					elseif roll + bonus >= 45 then
						-- LATE ROUNDS (11-20)
						local round = RANDOM:NextInteger(11, 20)
						local signingBonus = RANDOM:NextInteger(20000, 100000)
						
						state.Money = (state.Money or 0) + signingBonus
						state.Flags.mlb_drafted = true
						state.Flags.minor_league_player = true
						state.Flags.rookie_ball = true
						state.Flags.pro_baseball = true          -- CRITICAL: Match LifeBackend flag
						state.Flags.baseball_career = true
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "minor_league_baseball",  -- CRITICAL: Match LifeBackend job id
							name = "Minor League Baseball Player (Rookie)",
							company = "MLB Organization",
							salary = 15000,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 8)
						state:ModifyStat("Happiness", 15)
						state:AddFeed(string.format("⚾ Late round pick (Round %d)! %s bonus! Long shot but you're in!", round, formatMoney(signingBonus)))
						
					else
						-- UNDRAFTED
						state:ModifyStat("Happiness", -15)
						state.Flags.undrafted_baseball = true
						state:AddFeed("⚾ Went undrafted. Heartbreaking. Maybe try independent leagues or coaching?")
					end
				end,
			},
			{
				text = "📚 Go back to school instead",
				effects = { Smarts = 8, Happiness = 5 },
				feedText = "Education first.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.chose_education = true
					state:AddFeed("📚 Decided to get your degree first. Baseball can wait.")
				end,
			},
		},
	},
	
	{
		id = "undrafted_free_agent_signing",
		title = "⚾ Free Agent Opportunity",
		emoji = "⚾",
		text = "Even though you went undrafted, an MLB organization wants to sign you as an undrafted free agent!",
		category = "minor_league",
		weight = 14,
		minAge = 18, maxAge = 25,
		baseChance = 0.45,
		oneTime = true,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.undrafted_baseball and not state.Flags.minor_league_player
		end,
		blockedByFlags = { minor_league_player = true, in_prison = true },
		
		choices = {
			{
				text = "⚾ Sign and prove them wrong!",
				effects = { Happiness = 15 },
				feedText = "Taking the chance!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local signingBonus = RANDOM:NextInteger(5000, 25000)
					
					state.Money = (state.Money or 0) + signingBonus
					state.Flags.minor_league_player = true
					state.Flags.rookie_ball = true
					state.Flags.pro_baseball = true          -- CRITICAL: Match LifeBackend flag
					state.Flags.baseball_career = true
					state.Flags.undrafted_fa = true
					state.Flags.employed = true
					state.Flags.has_job = true
					
					state.CurrentJob = {
						id = "minor_league_baseball",  -- CRITICAL: Match LifeBackend job id
						name = "Minor League Baseball Player (Rookie)",
						company = "MLB Organization",
						salary = 15000,
						category = "sports",
					}
					
					state:ModifyStat("Happiness", 18)
					state:AddFeed(string.format("⚾ Signed as a UDFA! %s bonus! Time to prove the scouts wrong!", formatMoney(signingBonus)))
				end,
			},
			{
				text = "Time to move on from baseball",
				effects = { Happiness = -10 },
				feedText = "Different path.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.retired_from_baseball = true
					state:AddFeed("⚾ Walking away from baseball. New chapter begins.")
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MINOR LEAGUE SEASON EVENTS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "minor_league_season_start",
		title = "⚾ Minor League Season!",
		emoji = "⚾",
		text = "Spring training is over and the minor league season is starting! Long bus rides, cheap hotels, but you're living the dream!",
		category = "minor_league",
		weight = 20,
		minAge = 18, maxAge = 32,
		baseChance = 0.60,
		cooldown = 2,
		eligibility = isMinorLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "⚾ Dominate this season!",
				effects = { Health = -5, Happiness = 8 },
				feedText = "Grinding for the show!",
				triggerMinigame = "mash",
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 25 or 0
					if state.Flags.top_prospect then bonus = bonus + 15 end
					
					if roll + bonus >= 70 then
						state.Flags.breakout_season = true
						state.Flags.mlb_prospect = true
						state:ModifyStat("Happiness", 25)
						state.Fame = math.min(100, (state.Fame or 0) + 15)
						
						local monthlyBonus = RANDOM:NextInteger(2000, 8000)
						state.Money = (state.Money or 0) + monthlyBonus
						state:AddFeed(string.format("⚾ BREAKOUT SEASON! Batting .320 with power! Scouts are buzzing! %s performance bonus!", formatMoney(monthlyBonus)))
					elseif roll + bonus >= 40 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("⚾ Solid season! Hitting well and developing nicely!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("⚾ Struggling at the plate. Keep grinding - it'll come together.")
					end
				end,
			},
			{
				text = "Stay consistent, avoid injuries",
				effects = { Health = 3, Happiness = 5 },
				feedText = "Marathon not a sprint.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 60 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("⚾ Stayed healthy all season! Good numbers! Steady progress!")
					else
						state:AddFeed("⚾ Average season. Not bad, not great. Next year!")
					end
				end,
			},
		},
	},
	
	{
		id = "minor_league_promotion",
		title = "⚾ PROMOTION!",
		emoji = "⚾",
		text = "Your performance has been noticed! The organization is promoting you to the next level!",
		category = "minor_league",
		weight = 16,
		minAge = 18, maxAge = 30,
		baseChance = 0.40,
		cooldown = 2,
		eligibility = function(state)
			if not isMinorLeaguePlayer(state) then return false end
			-- Can't promote if already at AAA
			if state.Flags and state.Flags.aaa_player then return false end
			return state.Flags and (state.Flags.breakout_season or state.Flags.mlb_prospect)
		end,
		blockedByFlags = { aaa_player = true, in_prison = true },
		
		choices = {
			{
				text = "⚾ Let's GO! Moving up!",
				effects = { Happiness = 20 },
				feedText = "Climbing the ladder!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local currentLevel = getMinorLeagueLevel(state)
					local newLevel, newSalary, newJobName, newJobId
					
					if currentLevel == "Rookie" or currentLevel == "A" then
						state.Flags.rookie_ball = nil
						state.Flags.single_a_player = nil
						state.Flags.aa_player = true
						newLevel = "Double-A"
						newSalary = 18000
						newJobName = "Minor League Baseball Player (AA)"
						newJobId = "minor_league_baseball"  -- Still minor league job
					elseif currentLevel == "AA" then
						state.Flags.aa_player = nil
						state.Flags.aaa_player = true
						newLevel = "Triple-A"
						newSalary = 25000
						newJobName = "Minor League Baseball Player (AAA)"
						newJobId = "aaa_player"  -- CRITICAL: Use aaa_player to match LifeBackend
						state.Flags.mlb_prospect = true
						state.Flags.one_step_away = true
					else
						newLevel = "Higher level"
						newSalary = 20000
						newJobName = "Minor League Baseball Player"
						newJobId = "minor_league_baseball"
					end
					
					state.CurrentJob = {
						id = newJobId,  -- CRITICAL: Use proper job id for promotion chain
						name = newJobName,
						company = "MLB Organization",
						salary = newSalary,
						category = "sports",
					}
					
					local promotionBonus = RANDOM:NextInteger(3000, 10000)
					state.Money = (state.Money or 0) + promotionBonus
					state.Fame = math.min(100, (state.Fame or 0) + 10)
					state:AddFeed(string.format("⚾ PROMOTED TO %s! %s bonus! One step closer to the MAJORS!", newLevel, formatMoney(promotionBonus)))
				end,
			},
		},
	},
	
	{
		id = "mlb_call_up",
		title = "⚾ THE CALL!",
		emoji = "⚾",
		text = "Your phone rings. It's the manager. \"Pack your bags, kid. You're going to THE SHOW!\" MLB CALL-UP!",
		category = "minor_league",
		weight = 12,
		minAge = 19, maxAge = 32,
		baseChance = 0.25,
		oneTime = true,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.aaa_player and state.Flags.mlb_prospect and not state.Flags.mlb_player
		end,
		blockedByFlags = { mlb_player = true, in_prison = true },
		
		choices = {
			{
				text = "⚾ MAJOR LEAGUE BASEBALL!",
				effects = { Happiness = 50 },
				feedText = "THE SHOW!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.mlb_player = true
					state.Flags.pro_athlete = true
					state.Flags.minor_league_player = nil
					state.Flags.aaa_player = nil
					state.Flags.baseball_dream_achieved = true
					
					local mlbSalary = RANDOM:NextInteger(700000, 1500000)
					state.CurrentJob = {
						id = "mlb_player",
						name = "MLB Player",
						company = "Major League Baseball",
						salary = mlbSalary,
						category = "sports",
					}
					
					state.Money = (state.Money or 0) + RANDOM:NextInteger(50000, 200000)
					state.Fame = math.min(100, (state.Fame or 0) + 40)
					state:ModifyStat("Happiness", 40)
					state:AddFeed(string.format("⚾ YOU'RE IN THE MAJORS!!! MLB PLAYER! %s salary! LIVING THE DREAM!", formatMoney(mlbSalary)))
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MINOR LEAGUE LIFE EVENTS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "minor_league_bus_life",
		title = "🚌 Minor League Bus Life",
		emoji = "🚌",
		text = "10-hour bus rides to away games. Sleeping on cramped buses. This is the grind of minor league baseball.",
		category = "minor_league",
		weight = 18,
		minAge = 18, maxAge = 32,
		baseChance = 0.50,
		cooldown = 3,
		eligibility = isMinorLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🚌 Study film on the bus",
				effects = { Smarts = 3, Health = -3 },
				feedText = "Using the time wisely.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.student_of_game = true
					state:ModifyStat("Smarts", 3)
					state:AddFeed("🚌 Watching pitchers' tendencies on your phone. Prepared for the next game!")
				end,
			},
			{
				text = "🚌 Bond with teammates",
				effects = { Happiness = 8 },
				feedText = "Making memories.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.team_chemistry = true
					state:ModifyStat("Happiness", 8)
					state:AddFeed("🚌 Card games, stories, laughter. These are the memories you'll never forget!")
				end,
			},
			{
				text = "🚌 Try to sleep",
				effects = { Health = 5 },
				feedText = "Rest up.",
				onResolve = function(state)
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 50 then
						state:ModifyStat("Health", 5)
						state:AddFeed("🚌 Got some sleep. Feeling refreshed for the game!")
					else
						state:ModifyStat("Health", -3)
						state:AddFeed("🚌 Bus was too bumpy. Exhausted when you arrived.")
					end
				end,
			},
		},
	},
	
	{
		id = "minor_league_host_family",
		title = "🏠 Host Family",
		emoji = "🏠",
		text = "Minor league players don't make much money. A local family wants to host you for the season - free room and meals!",
		category = "minor_league",
		weight = 14,
		minAge = 18, maxAge = 28,
		baseChance = 0.45,
		cooldown = 4,
		eligibility = isMinorLeaguePlayer,
		blockedByFlags = { has_host_family = true, in_prison = true },
		
		choices = {
			{
				text = "🏠 Accept the offer!",
				effects = { Happiness = 12, Health = 5 },
				feedText = "Home away from home!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.has_host_family = true
					state.Flags.supported_player = true
					
					local moneySaved = RANDOM:NextInteger(3000, 8000)
					state.Money = (state.Money or 0) + moneySaved
					state:ModifyStat("Happiness", 12)
					state:ModifyStat("Health", 5)
					state:AddFeed(string.format("🏠 Best host family ever! Home-cooked meals! Saved %s on living expenses!", formatMoney(moneySaved)))
				end,
			},
			{
				text = "Get my own place",
				effects = { Money = -2000, Happiness = 5 },
				feedText = "Independence.",
				onResolve = function(state)
					state:AddFeed("🏠 Got your own apartment. Independence but expensive on minor league salary.")
				end,
			},
		},
	},
	
	{
		id = "minor_league_injury",
		title = "🏥 Injury Scare!",
		emoji = "🏥",
		text = "You felt something wrong during the game. The trainer wants to check you out...",
		category = "minor_league",
		weight = 14,
		minAge = 18, maxAge = 35,
		baseChance = 0.30,
		cooldown = 3,
		eligibility = isMinorLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🏥 Get fully checked",
				effects = { Happiness = -5 },
				feedText = "Thorough exam.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 50 then
						state:ModifyStat("Health", 5)
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏥 Just tightness! Rest a few days and you're good!")
					elseif roll <= 80 then
						state.Flags.minor_injury = true
						state:ModifyStat("Health", -10)
						state:ModifyStat("Happiness", -8)
						state:AddFeed("🏥 Strain. Out 2-4 weeks. Frustrating but could be worse.")
					else
						state.Flags.major_injury = true
						state:ModifyStat("Health", -25)
						state:ModifyStat("Happiness", -20)
						state:AddFeed("🏥 Serious injury! Season might be over. Surgery possible.")
					end
				end,
			},
			{
				text = "Play through it",
				effects = { Happiness = -2 },
				feedText = "Tough it out.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 40 then
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🏥 It was nothing! Played great!")
					else
						state:ModifyStat("Health", -20)
						state.Flags.major_injury = true
						state:AddFeed("🏥 Made it much worse! Now facing serious time off!")
					end
				end,
			},
		},
	},
	
	{
		id = "minor_league_hitting_slump",
		title = "📉 Hitting Slump",
		emoji = "📉",
		text = "You're 0-for-your-last-20. The hitting coach is working with you but nothing is clicking.",
		category = "minor_league",
		weight = 16,
		minAge = 18, maxAge = 35,
		baseChance = 0.40,
		cooldown = 3,
		eligibility = isMinorLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "📉 Extra batting practice",
				effects = { Health = -5, Happiness = -3 },
				feedText = "Work through it.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 65 then
						state:ModifyStat("Happiness", 15)
						state.Flags.broke_slump = true
						state:AddFeed("📉 SNAPPED OUT OF IT! 3-for-4 with a homer! Extra work paid off!")
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("📉 Still struggling. Keep working - it'll come.")
					end
				end,
			},
			{
				text = "📉 See a sports psychologist",
				effects = { Money = -500, Smarts = 3 },
				feedText = "Mental side of the game.",
				eligibility = function(state) return (state.Money or 0) >= 500 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.mental_training = true
					state:ModifyStat("Smarts", 3)
					state:ModifyStat("Happiness", 10)
					state:AddFeed("📉 Mental coach helped! More confident at the plate!")
				end,
			},
			{
				text = "Take a day off",
				effects = { Health = 5, Happiness = 5 },
				feedText = "Clear your head.",
				onResolve = function(state)
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 55 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("📉 Came back refreshed! Multi-hit game!")
					else
						state:AddFeed("📉 Still in your head. But rest was needed.")
					end
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MINOR LEAGUE ACHIEVEMENTS AND MILESTONES
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "minor_league_all_star",
		title = "⭐ Minor League All-Star!",
		emoji = "⭐",
		text = "You've been selected for the Minor League All-Star Game! Recognition for your great season!",
		category = "minor_league",
		weight = 14,
		minAge = 18, maxAge = 32,
		baseChance = 0.30,
		cooldown = 2,
		eligibility = function(state)
			if not isMinorLeaguePlayer(state) then return false end
			return state.Flags and state.Flags.breakout_season
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "⭐ Put on a show!",
				effects = { Happiness = 15 },
				feedText = "All-Star game!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.minor_league_allstar = true
					state.Flags.mlb_prospect = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 40 then
						state.Flags.allstar_mvp = true
						state:ModifyStat("Happiness", 25)
						state.Fame = math.min(100, (state.Fame or 0) + 15)
						state:AddFeed("⭐ ALL-STAR MVP! 3-for-3 with a homer! MLB scouts are IMPRESSED!")
					else
						state:ModifyStat("Happiness", 15)
						state.Fame = math.min(100, (state.Fame or 0) + 8)
						state:AddFeed("⭐ Great All-Star experience! Showed you belong with the best!")
					end
				end,
			},
		},
	},
	
	{
		id = "minor_league_prospect_ranking",
		title = "📊 Top Prospect Ranking!",
		emoji = "📊",
		text = "The organization released their prospect rankings. Where do you stand?",
		category = "minor_league",
		weight = 14,
		minAge = 18, maxAge = 28,
		baseChance = 0.40,
		cooldown = 2,
		eligibility = isMinorLeaguePlayer,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "📊 Check the rankings!",
				effects = { Happiness = 5 },
				feedText = "Moment of truth...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.breakout_season then bonus = 25 end
					if state.Flags.top_prospect then bonus = bonus + 20 end
					if state.Flags.minor_league_allstar then bonus = bonus + 15 end
					
					if roll + bonus >= 75 then
						state.Flags.top_10_prospect = true
						state.Flags.mlb_prospect = true
						state:ModifyStat("Happiness", 25)
						state.Fame = math.min(100, (state.Fame or 0) + 20)
						state:AddFeed("📊 TOP 10 PROSPECT in the organization! MLB call-up is coming!")
					elseif roll + bonus >= 50 then
						state.Flags.mlb_prospect = true
						state:ModifyStat("Happiness", 12)
						state:AddFeed("📊 Ranked in the top 30! Moving up the list!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("📊 Not ranked as high as hoped. More work to do.")
					end
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- RETIREMENT AND ALTERNATIVES
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "minor_league_crossroads",
		title = "⚾ Career Crossroads",
		emoji = "⚾",
		text = "Years in the minors without a call-up. Friends are moving on with their lives. Is it time to hang it up?",
		category = "minor_league",
		weight = 12,
		minAge = 26, maxAge = 35,
		baseChance = 0.40,
		cooldown = 3,
		eligibility = function(state)
			if not isMinorLeaguePlayer(state) then return false end
			-- Only trigger if they haven't made it to MLB
			if state.Flags and state.Flags.mlb_player then return false end
			return true
		end,
		blockedByFlags = { mlb_player = true, in_prison = true },
		
		choices = {
			{
				text = "⚾ One more year! I can make it!",
				effects = { Health = -5, Happiness = 5 },
				feedText = "Not giving up!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 25 then
						state.Flags.breakout_season = true
						state.Flags.mlb_prospect = true
						state:ModifyStat("Happiness", 20)
						state:AddFeed("⚾ FINALLY! Breakout year! MLB call-up looking possible!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("⚾ Another year in the minors. Dream still alive but getting harder.")
					end
				end,
			},
			{
				text = "🏠 Time to retire and move on",
				effects = { Happiness = -10 },
				feedText = "Closing this chapter.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.retired_minor_leaguer = true
					state.Flags.retired_athlete = true
					state.Flags.minor_league_player = nil
					state.CurrentJob = nil
					state.Flags.employed = nil
					state.Flags.has_job = nil
					
					state:ModifyStat("Happiness", 5)
					state:AddFeed("⚾ Retired from baseball. No regrets - you chased the dream. Time for chapter 2.")
				end,
			},
			{
				text = "🎓 Become a coach",
				effects = { Happiness = 8, Smarts = 5 },
				feedText = "Give back to the game.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.retired_minor_leaguer = true
					state.Flags.baseball_coach = true
					state.Flags.minor_league_player = nil
					
					state.CurrentJob = {
						id = "baseball_coach",
						name = "Baseball Coach",
						company = "Local Baseball Organization",
						salary = 35000,
						category = "sports",
					}
					
					state:ModifyStat("Happiness", 15)
					state:AddFeed("🎓 Became a baseball coach! Teaching the next generation!")
				end,
			},
		},
	},
	
	{
		id = "independent_league_option",
		title = "⚾ Independent League Opportunity",
		emoji = "⚾",
		text = "An independent league team wants to sign you! It's not affiliated MLB, but it's still professional baseball!",
		category = "minor_league",
		weight = 12,
		minAge = 20, maxAge = 35,
		baseChance = 0.35,
		oneTime = true,
		eligibility = function(state)
			if not state.Flags then return false end
			-- For players who didn't make it through traditional path
			return (state.Flags.undrafted_baseball or state.Flags.released_player or 
				    state.Flags.retired_minor_leaguer) and not state.Flags.minor_league_player
		end,
		blockedByFlags = { indie_ball = true, in_prison = true },
		
		choices = {
			{
				text = "⚾ Sign with the indie team!",
				effects = { Happiness = 12 },
				feedText = "Still playing!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.indie_ball = true
					state.Flags.minor_league_player = true
					state.Flags.baseball_career = true
					state.Flags.employed = true
					state.Flags.has_job = true
					
					state.CurrentJob = {
						id = "indie_league_player",
						name = "Independent League Player",
						company = "Independent Baseball League",
						salary = 8000,
						category = "sports",
					}
					
					state:ModifyStat("Happiness", 12)
					state:AddFeed("⚾ Signed with an indie league! Still chasing the dream! MLB scouts sometimes find gems here!")
				end,
			},
			{
				text = "Time to really move on",
				effects = { Happiness = 5 },
				feedText = "Done with baseball.",
			},
		},
	},
}

return MinorLeagueEvents
