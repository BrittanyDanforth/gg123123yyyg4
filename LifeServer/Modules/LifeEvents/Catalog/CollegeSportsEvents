--[[
	CollegeSportsEvents.lua
	AAA-quality comprehensive college sports career events
	
	PURPOSE: Bridge high school sports to professional leagues (NBA, NFL, MLB)
	
	CRITICAL FLAG CHAINS:
	- college_basketball, college_football, college_baseball: Sport-specific
	- college_athlete, scholarship_athlete: General college athletics
	- march_madness_star, bowl_game_mvp: Achievement flags
	- nba_draft_eligible, nfl_draft_eligible: Draft eligibility flags
	- heisman_winner, heisman_finalist: Football honors
	- college_poy, college_mvp: Basketball honors
	
	These flags feed into: NBA Draft, NFL Draft, G-League, Minor Leagues
]]

local CollegeSportsEvents = {}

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

-- Check if player is on college basketball team
local function isCollegeBasketball(state)
	if not state.Flags then return false end
	return state.Flags.college_basketball or state.Flags.college_basketball_player
end

-- Check if player is on college football team
local function isCollegeFootball(state)
	if not state.Flags then return false end
	return state.Flags.college_football or state.Flags.college_football_player
end

-- Check if player is on any college team
local function isCollegeAthlete(state)
	if not state.Flags then return false end
	return state.Flags.college_athlete or isCollegeBasketball(state) or isCollegeFootball(state) or
		   state.Flags.college_baseball or state.Flags.college_soccer
end

-- Check if player has athletic background for college scholarships
local function hasAthleticCredentials(state)
	if not state.Flags then return false end
	local f = state.Flags
	return f.varsity_athlete or f.varsity_basketball or f.varsity_football or 
		   f.varsity_baseball or f.state_champion or f.all_state_athlete or
		   f.aau_player or f.athletic_talent or f.scholarship_likely
end

-- Check if player can play college sports
local function canPlayCollegeSports(state)
	if not state then return false end
	if state.Flags and state.Flags.in_prison then return false end
	if state.Flags and state.Flags.college_sports_ineligible then return false end
	local age = state.Age or 18
	return age >= 17 and age <= 24
end

CollegeSportsEvents.events = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- BASKETBALL SCHOLARSHIP OFFERS (Ages 17-18): Get recruited for college basketball
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "college_basketball_offer",
		title = "🏀 College Basketball Scholarship!",
		emoji = "🏀",
		text = "A college basketball program wants you! They're offering a FULL SCHOLARSHIP - free tuition, room, and board!",
		category = "college_sports",
		weight = 22,
		minAge = 17, maxAge = 18,
		baseChance = 0.45,
		oneTime = true,
		eligibility = function(state)
			if not canPlayCollegeSports(state) then return false end
			if not state.Flags then return false end
			-- Need basketball background
			local hasBasketball = state.Flags.plays_basketball or state.Flags.varsity_basketball or
								  state.Flags.aau_player or state.Flags.basketball_talent
			if not hasBasketball then return false end
			-- Already have college basketball?
			if state.Flags.college_basketball then return false end
			return true
		end,
		blockedByFlags = { college_basketball = true, hates_sports = true, college_committed = true },
		
		choices = {
			{
				text = "🏀 Accept the scholarship!",
				effects = { Happiness = 25, Health = 5 },
				feedText = "College basketball here I come!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.college_basketball = true
					state.Flags.college_athlete = true
					state.Flags.scholarship_athlete = true
					state.Flags.college_committed = true
					state.Flags.athletic_background = true
					state.Flags.plays_basketball = true
					state.Education = "University (Athletic Scholarship)"
					
					-- Determine school tier based on credentials
					local schools = { "State University", "Tech University", "Central College" }
					local tier = "mid"
					if state.Flags.all_state_athlete or state.Flags.basketball_prodigy then
						schools = { "Duke", "Kentucky", "North Carolina", "Kansas", "UCLA", "Villanova" }
						tier = "elite"
					elseif state.Flags.state_champion or state.Flags.aau_player then
						schools = { "Michigan State", "Ohio State", "Texas", "Florida", "Arizona" }
						tier = "high"
					end
					
					local school = schools[RANDOM:NextInteger(1, #schools)]
					state.Flags.college_name = school
					state.Flags.college_tier = tier
					
					state:ModifyStat("Happiness", 10)
					state.Fame = math.min(100, (state.Fame or 0) + 10)
					state:AddFeed(string.format("🏀 Full scholarship to %s! Path to the NBA begins! March Madness awaits!", school))
				end,
			},
			{
				text = "📚 Focus on academics instead",
				effects = { Smarts = 10 },
				feedText = "Education over athletics.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.chose_academics = true
					state:AddFeed("📚 Passed on basketball to focus on your degree. Different path!")
				end,
			},
			{
				text = "Wait for better offers",
				effects = { Happiness = -5 },
				feedText = "Hoping for a bigger program...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.all_state_athlete then bonus = 30 end
					if state.Flags.basketball_prodigy then bonus = bonus + 25 end
					
					if roll + bonus >= 70 then
						state.Flags.multiple_offers = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏀 BIGGER offers came! Blue blood programs are calling!")
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏀 No better offers came. Maybe should have taken the first one...")
					end
				end,
			},
		},
	},
	
	{
		id = "college_football_offer",
		title = "🏈 College Football Scholarship!",
		emoji = "🏈",
		text = "A D1 college football program wants you! Full athletic scholarship with NIL potential!",
		category = "college_sports",
		weight = 22,
		minAge = 17, maxAge = 18,
		baseChance = 0.45,
		oneTime = true,
		eligibility = function(state)
			if not canPlayCollegeSports(state) then return false end
			if not state.Flags then return false end
			local hasFootball = state.Flags.plays_football or state.Flags.varsity_football or
								state.Flags.football_star or state.Flags.camp_standout
			if not hasFootball then return false end
			if state.Flags.college_football then return false end
			return true
		end,
		blockedByFlags = { college_football = true, hates_sports = true, college_committed = true },
		
		choices = {
			{
				text = "🏈 I'm going to play college football!",
				effects = { Happiness = 25, Health = 5 },
				feedText = "Saturday football here I come!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.college_football = true
					state.Flags.college_athlete = true
					state.Flags.scholarship_athlete = true
					state.Flags.college_committed = true
					state.Flags.athletic_background = true
					state.Flags.plays_football = true
					state.Education = "University (Athletic Scholarship)"
					
					local schools = { "State University", "Tech University", "Central College" }
					local tier = "mid"
					if state.Flags.all_state_athlete or state.Flags.football_star then
						schools = { "Alabama", "Georgia", "Ohio State", "Clemson", "Texas", "Michigan" }
						tier = "elite"
					elseif state.Flags.state_champion or state.Flags.camp_standout then
						schools = { "Oregon", "Penn State", "LSU", "Oklahoma", "Notre Dame" }
						tier = "high"
					end
					
					local school = schools[RANDOM:NextInteger(1, #schools)]
					state.Flags.college_name = school
					state.Flags.college_tier = tier
					
					-- NIL deal based on tier
					local nilMoney = RANDOM:NextInteger(20000, 100000)
					if tier == "elite" then nilMoney = RANDOM:NextInteger(100000, 500000) end
					if tier == "high" then nilMoney = RANDOM:NextInteger(50000, 200000) end
					state.Money = (state.Money or 0) + nilMoney
					
					state.Fame = math.min(100, (state.Fame or 0) + 15)
					state:AddFeed(string.format("🏈 Full scholarship to %s! %s NIL deal! Bowl game dreams begin!", school, formatMoney(nilMoney)))
				end,
			},
			{
				text = "📚 Academics are more important",
				effects = { Smarts = 10 },
				feedText = "Career over football.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.chose_academics = true
					state:AddFeed("📚 Passed on football for academics. Smart long-term thinking!")
				end,
			},
		},
	},
	
	{
		id = "college_baseball_offer",
		title = "⚾ College Baseball Scholarship!",
		emoji = "⚾",
		text = "A college baseball program wants you! Partial scholarship with a chance to develop for the MLB Draft!",
		category = "college_sports",
		weight = 18,
		minAge = 17, maxAge = 18,
		baseChance = 0.40,
		oneTime = true,
		eligibility = function(state)
			if not canPlayCollegeSports(state) then return false end
			if not state.Flags then return false end
			local hasBaseball = state.Flags.plays_baseball or state.Flags.varsity_baseball or
								state.Flags.baseball_talent or state.Flags.travel_baseball
			if not hasBaseball then return false end
			if state.Flags.college_baseball then return false end
			return true
		end,
		blockedByFlags = { college_baseball = true, hates_sports = true },
		
		choices = {
			{
				text = "⚾ Play college baseball!",
				effects = { Happiness = 20, Health = 3 },
				feedText = "College World Series dreams!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.college_baseball = true
					state.Flags.college_athlete = true
					state.Flags.scholarship_athlete = true
					state.Flags.athletic_background = true
					state.Flags.plays_baseball = true
					state.Education = "University (Athletic Scholarship)"
					
					local schools = { "Vanderbilt", "LSU", "Florida", "Texas", "Arizona State", "Miami" }
					local school = schools[RANDOM:NextInteger(1, #schools)]
					state.Flags.college_name = school
					
					state.Fame = math.min(100, (state.Fame or 0) + 8)
					state:AddFeed(string.format("⚾ Playing college baseball at %s! MLB scouts will be watching!", school))
				end,
			},
			{
				text = "Skip college, go pro",
				effects = { Happiness = 5 },
				feedText = "Entering the MLB Draft...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.mlb_draft_entered = true
					state:AddFeed("⚾ Skipping college to enter the MLB Draft directly!")
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- WALK-ON OPPORTUNITIES (Ages 18-20): Try out without scholarship
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "basketball_walkon_tryout",
		title = "🏀 Walk-On Tryout Opportunity",
		emoji = "🏀",
		text = "Your college basketball team is holding open tryouts! You could make the team as a walk-on!",
		category = "college_sports",
		weight = 16,
		minAge = 18, maxAge = 21,
		baseChance = 0.35,
		oneTime = true,
		eligibility = function(state)
			if not state.Flags then return false end
			-- Must be in college but NOT already on team
			if state.Flags.college_basketball then return false end
			-- Need some basketball background
			local hasBasketball = state.Flags.plays_basketball or state.Flags.athletic_background or
								  state.Flags.jv_basketball or state.Flags.school_basketball
			return hasBasketball and not state.Flags.in_prison
		end,
		blockedByFlags = { college_basketball = true, tried_walkon = true },
		
		choices = {
			{
				text = "🏀 Try out! Nothing to lose!",
				effects = { Health = -3, Happiness = 5 },
				feedText = "Giving it a shot!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.tried_walkon = true
					
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.athletic_talent then bonus = 20 end
					if state.Flags.basketball_talent then bonus = bonus + 25 end
					if state.Flags.varsity_basketball then bonus = bonus + 20 end
					
					if roll + bonus >= 65 then
						state.Flags.college_basketball = true
						state.Flags.college_athlete = true
						state.Flags.walkon_player = true
						state.Flags.athletic_background = true
						state:ModifyStat("Happiness", 25)
						state:AddFeed("🏀 YOU MADE THE TEAM AS A WALK-ON! The coaches love your hustle!")
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("🏀 Didn't make the team. Scholarship players are just too good.")
					end
				end,
			},
			{
				text = "I'm not good enough",
				effects = { Happiness = -3 },
				feedText = "Missing the opportunity.",
			},
		},
	},
	
	{
		id = "football_walkon_tryout",
		title = "🏈 Walk-On Football Tryout",
		emoji = "🏈",
		text = "The football team needs depth players! Open tryouts for walk-ons are happening!",
		category = "college_sports",
		weight = 16,
		minAge = 18, maxAge = 21,
		baseChance = 0.35,
		oneTime = true,
		eligibility = function(state)
			if not state.Flags then return false end
			if state.Flags.college_football then return false end
			local hasFootball = state.Flags.plays_football or state.Flags.athletic_background or
								state.Flags.jv_football or state.Flags.school_football
			return hasFootball and not state.Flags.in_prison
		end,
		blockedByFlags = { college_football = true, tried_football_walkon = true },
		
		choices = {
			{
				text = "🏈 Show them what I've got!",
				effects = { Health = -5, Happiness = 5 },
				feedText = "Time to prove myself!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.tried_football_walkon = true
					
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.athletic_talent then bonus = 20 end
					if state.Flags.football_star then bonus = bonus + 20 end
					if state.Flags.varsity_football then bonus = bonus + 20 end
					
					if roll + bonus >= 60 then
						state.Flags.college_football = true
						state.Flags.college_athlete = true
						state.Flags.walkon_player = true
						state.Flags.athletic_background = true
						state:ModifyStat("Happiness", 25)
						state:AddFeed("🏈 WALK-ON SUCCESS! You're on the college football team!")
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("🏈 Cut from tryouts. The competition is fierce at this level.")
					end
				end,
			},
			{
				text = "Skip the tryout",
				effects = {},
				feedText = "Maybe it's not for me.",
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- COLLEGE BASKETBALL SEASON EVENTS (Ages 18-22)
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "college_basketball_conference_tournament",
		title = "🏀 Conference Tournament!",
		emoji = "🏀",
		text = "Your team made the conference tournament! Win and you're in MARCH MADNESS!",
		category = "college_sports",
		weight = 18,
		minAge = 18, maxAge = 23,
		baseChance = 0.50,
		cooldown = 2,
		eligibility = isCollegeBasketball,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 Time to dominate!",
				effects = { Health = -5, Happiness = 8 },
				feedText = "Tournament time!",
				triggerMinigame = "mash",
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 30 or 0
					if state.Flags.basketball_prodigy then bonus = bonus + 20 end
					if state.Flags.college_tier == "elite" then bonus = bonus + 15 end
					
					if roll + bonus >= 50 then
						state.Flags.conference_champion = true
						state.Flags.march_madness_bid = true
						state:ModifyStat("Happiness", 20)
						state.Fame = math.min(100, (state.Fame or 0) + 15)
						state:AddFeed("🏀 CONFERENCE CHAMPIONS! You're in the NCAA TOURNAMENT! MARCH MADNESS!")
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏀 Lost in the conference tournament. Bubble team now...")
					end
				end,
			},
			{
				text = "Play smart, conserve energy",
				effects = { Happiness = 5 },
				feedText = "Long season ahead.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 45 then
						state.Flags.march_madness_bid = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏀 Made it to the championship! MARCH MADNESS BOUND!")
					else
						state:AddFeed("🏀 Early exit. Maybe an NIT bid?")
					end
				end,
			},
		},
	},
	
	{
		id = "march_madness_tournament",
		title = "🏀 MARCH MADNESS!",
		emoji = "🏀",
		text = "The NCAA Tournament is HERE! 64 teams, single elimination, EVERY GAME MATTERS! The whole country is watching!",
		category = "college_sports",
		weight = 20,
		minAge = 18, maxAge = 23,
		baseChance = 0.60,
		cooldown = 2,
		eligibility = function(state)
			if not isCollegeBasketball(state) then return false end
			return state.Flags and (state.Flags.march_madness_bid or state.Flags.conference_champion)
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 CARRY THE TEAM!",
				effects = { Health = -8, Happiness = 10 },
				feedText = "Tournament mode activated!",
				triggerMinigame = "mash",
				minigameOptions = { difficulty = "hard" },
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 30 or 0
					if state.Flags.basketball_prodigy then bonus = bonus + 20 end
					if state.Flags.college_tier == "elite" then bonus = bonus + 15 end
					
					if roll + bonus >= 80 then
						-- NATIONAL CHAMPIONSHIP!
						state.Flags.national_champion_college = true
						state.Flags.march_madness_star = true
						state.Flags.tournament_mvp = true
						state.Flags.nba_draft_eligible = true
						state.Flags.lottery_prospect = true
						state.Fame = 100
						state:ModifyStat("Happiness", 50)
						
						local mvpBonus = RANDOM:NextInteger(100000, 500000)
						state.Money = (state.Money or 0) + mvpBonus
						state:AddFeed(string.format("🏀 NATIONAL CHAMPIONS!!! YOU'RE THE TOURNAMENT MVP! %s NIL bonus! NBA LOTTERY LOCK!", formatMoney(mvpBonus)))
						
					elseif roll + bonus >= 60 then
						-- Final Four
						state.Flags.march_madness_star = true
						state.Flags.final_four = true
						state.Flags.nba_draft_eligible = true
						state.Fame = math.min(100, (state.Fame or 0) + 40)
						state:ModifyStat("Happiness", 30)
						
						local bonus_money = RANDOM:NextInteger(50000, 200000)
						state.Money = (state.Money or 0) + bonus_money
						state:AddFeed(string.format("🏀 FINAL FOUR! Averaged 25 points! %s NIL bonus! NBA scouts LOVE you!", formatMoney(bonus_money)))
						
					elseif roll + bonus >= 40 then
						-- Sweet 16 / Elite 8
						state.Flags.tournament_experience = true
						state.Flags.deep_run = true
						state.Fame = math.min(100, (state.Fame or 0) + 20)
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏀 Made it to the Sweet 16! Great showing! Scouts noticed!")
					else
						-- Early exit
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏀 First round upset loss... heartbreaking. Bracket busted.")
					end
				end,
			},
			{
				text = "Trust the system, play my role",
				effects = { Happiness = 5 },
				feedText = "Team basketball.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 35 then
						state.Flags.march_madness_star = true
						state.Flags.tournament_experience = true
						state:ModifyStat("Happiness", 20)
						state.Fame = math.min(100, (state.Fame or 0) + 15)
						state:AddFeed("🏀 Deep tournament run! Great team effort!")
					else
						state:AddFeed("🏀 Early exit. Good season though.")
					end
				end,
			},
		},
	},
	
	{
		id = "college_basketball_player_of_year",
		title = "🏅 Player of the Year Race!",
		emoji = "🏅",
		text = "You're being considered for NATIONAL PLAYER OF THE YEAR! The Wooden Award awaits!",
		category = "college_sports",
		weight = 12,
		minAge = 19, maxAge = 23,
		baseChance = 0.25,
		oneTime = true,
		eligibility = function(state)
			if not isCollegeBasketball(state) then return false end
			return state.Flags and (state.Flags.march_madness_star or state.Flags.basketball_prodigy or 
				   state.Flags.all_american or state.Flags.conference_player_of_year)
		end,
		blockedByFlags = { college_poy = true },
		
		choices = {
			{
				text = "🏅 Hoping for the best!",
				effects = { Happiness = 8 },
				feedText = "Awaiting the results...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.march_madness_star then bonus = 35 end
					if state.Flags.national_champion_college then bonus = bonus + 30 end
					if state.Flags.tournament_mvp then bonus = bonus + 25 end
					
					if roll + bonus >= 55 then
						state.Flags.college_poy = true
						state.Flags.college_mvp = true
						state.Flags.nba_draft_eligible = true
						state.Flags.lottery_prospect = true
						state.Fame = 100
						state:ModifyStat("Happiness", 35)
						
						local nilBonus = RANDOM:NextInteger(200000, 800000)
						state.Money = (state.Money or 0) + nilBonus
						state:AddFeed(string.format("🏅 NATIONAL PLAYER OF THE YEAR!!! Best college player in America! %s NIL bonus! NBA LOTTERY GUARANTEED!", formatMoney(nilBonus)))
					else
						state.Flags.all_american = true
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏅 All-American selection! Top 5 in voting! NBA still calling!")
					end
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- COLLEGE FOOTBALL SEASON EVENTS (Ages 18-22)
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "college_football_regular_season",
		title = "🏈 College Football Season",
		emoji = "🏈",
		text = "The college football season is in full swing! National TV games, packed stadiums, and scouts everywhere!",
		category = "college_sports",
		weight = 18,
		minAge = 18, maxAge = 23,
		baseChance = 0.55,
		cooldown = 2,
		eligibility = isCollegeFootball,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 Put up monster stats!",
				effects = { Health = -5, Happiness = 8 },
				feedText = "Balling out on Saturdays!",
				triggerMinigame = "mash",
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 25 or 0
					if state.Flags.football_star then bonus = bonus + 20 end
					
					if roll + bonus >= 55 then
						state.Flags.star_college_player = true
						state.Flags.highlight_reel = true
						state.Fame = math.min(100, (state.Fame or 0) + 20)
						state:ModifyStat("Happiness", 20)
						
						local nilMoney = RANDOM:NextInteger(50000, 300000)
						state.Money = (state.Money or 0) + nilMoney
						state:AddFeed(string.format("🏈 ALL-CONFERENCE SEASON! %s in NIL deals! Draft stock rising!", formatMoney(nilMoney)))
					elseif roll + bonus >= 30 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏈 Solid season! Consistent production! Getting noticed!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏈 Struggling to get on the field. Competition is tough.")
					end
				end,
			},
			{
				text = "Focus on team success",
				effects = { Happiness = 5 },
				feedText = "Team first mentality.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.team_player = true
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 50 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🏈 Team is winning! Great atmosphere! Coaches love your attitude!")
					else
						state:AddFeed("🏈 Team struggling but you're doing your part.")
					end
				end,
			},
		},
	},
	
	{
		id = "college_football_bowl_game",
		title = "🏈 Bowl Game!",
		emoji = "🏈",
		text = "Your team is playing in a BOWL GAME! National TV, huge exposure, NFL scouts in every seat!",
		category = "college_sports",
		weight = 18,
		minAge = 18, maxAge = 23,
		baseChance = 0.50,
		cooldown = 2,
		eligibility = isCollegeFootball,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 PUT ON A SHOW!",
				effects = { Health = -5, Happiness = 10 },
				feedText = "Bowl game performance!",
				triggerMinigame = "mash",
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 30 or 0
					if state.Flags.football_star then bonus = bonus + 15 end
					
					if roll + bonus >= 60 then
						state.Flags.bowl_game_mvp = true
						state.Flags.nfl_draft_eligible = true
						state.Fame = math.min(100, (state.Fame or 0) + 25)
						state:ModifyStat("Happiness", 30)
						
						local mvpBonus = RANDOM:NextInteger(75000, 250000)
						state.Money = (state.Money or 0) + mvpBonus
						state:AddFeed(string.format("🏈 BOWL GAME MVP!!! %s bonus! Draft stock SOARING!", formatMoney(mvpBonus)))
					elseif roll + bonus >= 35 then
						state.Flags.bowl_win = true
						state:ModifyStat("Happiness", 15)
						state.Fame = math.min(100, (state.Fame or 0) + 12)
						state:AddFeed("🏈 Won the bowl game! Good performance on national TV!")
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏈 Lost the bowl game. Disappointing end to the season.")
					end
				end,
			},
			{
				text = "Execute the game plan",
				effects = { Happiness = 5 },
				feedText = "Play smart football.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 50 then
						state.Flags.bowl_win = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏈 Bowl game WIN! Team effort!")
					else
						state:AddFeed("🏈 Bowl loss. Next year!")
					end
				end,
			},
		},
	},
	
	{
		id = "college_football_playoff",
		title = "🏆 COLLEGE FOOTBALL PLAYOFF!",
		emoji = "🏆",
		text = "Your team made the COLLEGE FOOTBALL PLAYOFF! You're one of the four best teams in the nation!",
		category = "college_sports",
		weight = 14,
		minAge = 18, maxAge = 23,
		baseChance = 0.35,
		cooldown = 2,
		eligibility = function(state)
			if not isCollegeFootball(state) then return false end
			return state.Flags and (state.Flags.college_tier == "elite" or state.Flags.star_college_player)
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 CHAMPIONSHIP OR BUST!",
				effects = { Health = -8, Happiness = 12 },
				feedText = "Playoff mode!",
				triggerMinigame = "mash",
				minigameOptions = { difficulty = "hard" },
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 35 or 0
					if state.Flags.football_star then bonus = bonus + 15 end
					
					if roll + bonus >= 70 then
						-- NATIONAL CHAMPIONSHIP!
						state.Flags.college_national_champion = true
						state.Flags.championship_mvp = true
						state.Flags.nfl_draft_eligible = true
						state.Flags.first_round_prospect = true
						state.Fame = 100
						state:ModifyStat("Happiness", 50)
						
						local prize = RANDOM:NextInteger(500000, 1500000)
						state.Money = (state.Money or 0) + prize
						state:AddFeed(string.format("🏆 NATIONAL CHAMPIONS!!! CHAMPIONSHIP MVP! %s in NIL! FIRST ROUND NFL PICK GUARANTEED!", formatMoney(prize)))
					elseif roll + bonus >= 50 then
						-- Made championship but lost
						state.Flags.championship_appearance = true
						state.Flags.nfl_draft_eligible = true
						state.Fame = math.min(100, (state.Fame or 0) + 35)
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏆 Lost the national championship. Devastating. But you're still an NFL prospect!")
					else
						state:ModifyStat("Happiness", -15)
						state:AddFeed("🏆 Lost in the semifinal. So close to the championship.")
					end
				end,
			},
		},
	},
	
	{
		id = "heisman_trophy_race",
		title = "🏆 Heisman Trophy Race!",
		emoji = "🏆",
		text = "You're a FINALIST for the HEISMAN TROPHY! The most prestigious award in college football!",
		category = "college_sports",
		weight = 10,
		minAge = 19, maxAge = 23,
		baseChance = 0.20,
		oneTime = true,
		eligibility = function(state)
			if not isCollegeFootball(state) then return false end
			return state.Flags and (state.Flags.star_college_player or state.Flags.bowl_game_mvp or 
				   state.Flags.highlight_reel or (state.Fame or 0) >= 50)
		end,
		blockedByFlags = { heisman_winner = true },
		
		choices = {
			{
				text = "🏆 This is my DREAM!",
				effects = { Happiness = 10 },
				feedText = "Heisman ceremony...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.college_national_champion then bonus = 35 end
					if state.Flags.bowl_game_mvp then bonus = bonus + 20 end
					if state.Flags.star_college_player then bonus = bonus + 15 end
					
					if roll + bonus >= 50 then
						state.Flags.heisman_winner = true
						state.Flags.nfl_draft_eligible = true
						state.Flags.first_round_prospect = true
						state.Fame = 100
						state:ModifyStat("Happiness", 45)
						
						local nilBonus = RANDOM:NextInteger(1000000, 3000000)
						state.Money = (state.Money or 0) + nilBonus
						state:AddFeed(string.format("🏆 HEISMAN TROPHY WINNER!!! COLLEGE FOOTBALL IMMORTAL! %s NIL bonus! TOP 10 NFL PICK!", formatMoney(nilBonus)))
					else
						state.Flags.heisman_finalist = true
						state.Flags.nfl_draft_eligible = true
						state.Fame = math.min(100, (state.Fame or 0) + 25)
						state:ModifyStat("Happiness", 18)
						state:AddFeed("🏆 Heisman finalist! Top 4 in voting! Elite company! NFL awaits!")
					end
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- NIL DEALS AND ENDORSEMENTS (Ages 18-23)
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "nil_deal_offer",
		title = "💰 NIL Deal Offer!",
		emoji = "💰",
		text = "A company wants to pay you for your Name, Image, and Likeness! Social media posts and appearances!",
		category = "college_sports",
		weight = 16,
		minAge = 18, maxAge = 23,
		baseChance = 0.45,
		cooldown = 2,
		eligibility = function(state)
			if not isCollegeAthlete(state) then return false end
			return (state.Fame or 0) >= 20 or state.Flags.star_college_player
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "💰 Sign the deal!",
				effects = { Happiness = 12 },
				feedText = "Cashing in!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local baseDeal = RANDOM:NextInteger(10000, 50000)
					if state.Flags.star_college_player then baseDeal = baseDeal * 2 end
					if state.Flags.heisman_winner or state.Flags.college_poy then baseDeal = baseDeal * 5 end
					
					state.Money = (state.Money or 0) + baseDeal
					state.Flags.nil_deal = true
					state.Fame = math.min(100, (state.Fame or 0) + 5)
					state:AddFeed(string.format("💰 NIL deal signed! %s! Getting paid to be a college athlete!", formatMoney(baseDeal)))
				end,
			},
			{
				text = "Negotiate for more",
				effects = {},
				feedText = "Know your worth...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 40 then
						local bigDeal = RANDOM:NextInteger(75000, 300000)
						state.Money = (state.Money or 0) + bigDeal
						state.Flags.nil_deal = true
						state:ModifyStat("Happiness", 18)
						state:AddFeed(string.format("💰 They REALLY want you! %s NIL deal!", formatMoney(bigDeal)))
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("💰 They went with someone else. Missed the opportunity.")
					end
				end,
			},
			{
				text = "Decline - focus on football",
				effects = { Happiness = 3 },
				feedText = "Keeping it about the game.",
			},
		},
	},
	
	{
		id = "major_brand_nil",
		title = "💰 Major Brand NIL Partnership!",
		emoji = "💰",
		text = "A MAJOR brand (Nike, Adidas, Gatorade) wants you as a college ambassador! This is life-changing money!",
		category = "college_sports",
		weight = 10,
		minAge = 18, maxAge = 23,
		baseChance = 0.25,
		oneTime = true,
		eligibility = function(state)
			if not isCollegeAthlete(state) then return false end
			return (state.Fame or 0) >= 60 or state.Flags.heisman_winner or state.Flags.march_madness_star or
				   state.Flags.college_poy or state.Flags.college_national_champion
		end,
		blockedByFlags = { in_prison = true, major_nil_signed = true },
		
		choices = {
			{
				text = "💰 Sign with Nike!",
				effects = { Happiness = 20 },
				feedText = "Just Do It!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local megaDeal = RANDOM:NextInteger(500000, 2000000)
					if state.Flags.heisman_winner or state.Flags.college_poy then
						megaDeal = RANDOM:NextInteger(1500000, 5000000)
					end
					
					state.Money = (state.Money or 0) + megaDeal
					state.Flags.major_nil_signed = true
					state.Flags.nike_athlete = true
					state.Fame = math.min(100, (state.Fame or 0) + 15)
					state:AddFeed(string.format("💰 NIKE PARTNERSHIP! %s!!! Signature shoe possible after you go pro!", formatMoney(megaDeal)))
				end,
			},
			{
				text = "💰 Sign with Adidas!",
				effects = { Happiness = 18 },
				feedText = "Impossible is Nothing!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local deal = RANDOM:NextInteger(400000, 1500000)
					state.Money = (state.Money or 0) + deal
					state.Flags.major_nil_signed = true
					state.Flags.adidas_athlete = true
					state.Fame = math.min(100, (state.Fame or 0) + 12)
					state:AddFeed(string.format("💰 ADIDAS DEAL! %s! Three stripes for life!", formatMoney(deal)))
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- DRAFT DECLARATION (Ages 19-23): Deciding to go pro
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "nba_draft_decision",
		title = "🏀 NBA Draft Decision",
		emoji = "🏀",
		text = "Your college career has been impressive. Scouts say you could be drafted. Do you declare for the NBA DRAFT?",
		category = "college_sports",
		weight = 18,
		minAge = 19, maxAge = 23,
		baseChance = 0.50,
		oneTime = true,
		eligibility = function(state)
			if not isCollegeBasketball(state) then return false end
			if state.Flags and state.Flags.nba_declared then return false end
			-- Must have some credentials
			return state.Flags and (state.Flags.march_madness_star or state.Flags.college_poy or
				   state.Flags.all_american or state.Flags.tournament_experience or
				   state.Flags.basketball_prodigy or (state.Fame or 0) >= 40)
		end,
		blockedByFlags = { nba_declared = true, in_prison = true },
		
		choices = {
			{
				text = "🏀 DECLARE FOR THE DRAFT!",
				effects = { Happiness = 15 },
				feedText = "Going pro!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.nba_declared = true
					state.Flags.nba_draft_eligible = true
					state.Flags.pro_aspirant = true
					-- Clear college status
					state.Flags.college_basketball = nil
					state.Flags.college_athlete = nil
					
					-- CRITICAL FIX: Actually process the draft with outcome!
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.march_madness_star then bonus = bonus + 35 end
					if state.Flags.college_poy then bonus = bonus + 30 end
					if state.Flags.lottery_prospect then bonus = bonus + 25 end
					if state.Flags.tournament_mvp then bonus = bonus + 20 end
					if state.Flags.all_american then bonus = bonus + 15 end
					if state.Flags.basketball_prodigy then bonus = bonus + 20 end
					
					if roll + bonus >= 40 then
						-- DRAFTED!
						local pickNum
						local salary
						if roll + bonus >= 85 then
							-- Lottery pick
							pickNum = RANDOM:NextInteger(1, 14)
							salary = RANDOM:NextInteger(5000000, 12000000)
							state.Flags.nba_lottery_pick = true
						elseif roll + bonus >= 65 then
							-- First round
							pickNum = RANDOM:NextInteger(15, 30)
							salary = RANDOM:NextInteger(2000000, 5000000)
							state.Flags.nba_first_round = true
						else
							-- Second round
							pickNum = RANDOM:NextInteger(31, 60)
							salary = RANDOM:NextInteger(500000, 2000000)
							state.Flags.nba_second_round = true
						end
						
						state.Flags.nba_drafted = true  -- CRITICAL: Set this for job access
						state.Flags.nba_player = true
						state.Flags.nba_active = true  -- CRITICAL: Required for job promotion chain!
						state.Flags.pro_basketball = true
						state.Flags.professional_athlete = true
						state.Flags.nba_draft_pick = pickNum
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "nba_player",
							name = "NBA Player",
							company = "NBA Team",
							salary = salary,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 40)
						state:ModifyStat("Happiness", 35)
						state:AddFeed(string.format("🏀 DRAFTED #%d! You're an NBA PLAYER! %s salary! DREAM ACHIEVED!", pickNum, formatMoney(salary)))
					else
						-- Undrafted - sent to G-League
						state.Flags.nba_dream_setback = true
						state.Flags.nba_g_league_player = true
						state.Flags.g_league_player = true
						state.Flags.pro_basketball = true
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "nba_g_league",
							name = "G-League Player",
							company = "NBA G-League",
							salary = 45000,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 10)
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏀 Went UNDRAFTED but signed with a G-LEAGUE team! NBA dream still alive!")
					end
				end,
			},
			{
				text = "📚 Stay in college another year",
				effects = { Smarts = 5, Happiness = 5 },
				feedText = "More development time.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.stayed_college = true
					state:AddFeed("📚 Staying in college to develop more. Smart long-term move!")
				end,
			},
			{
				text = "🌍 Consider overseas leagues",
				effects = { Happiness = 5 },
				feedText = "International basketball...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.considering_overseas = true
					state:AddFeed("🌍 Exploring European and international options!")
				end,
			},
		},
	},
	
	{
		id = "nfl_draft_decision",
		title = "🏈 NFL Draft Decision",
		emoji = "🏈",
		text = "Your college football career has been noticed by NFL scouts. Are you ready to declare for the NFL DRAFT?",
		category = "college_sports",
		weight = 18,
		minAge = 20, maxAge = 24,
		baseChance = 0.50,
		oneTime = true,
		eligibility = function(state)
			if not isCollegeFootball(state) then return false end
			if state.Flags and state.Flags.nfl_declared then return false end
			return state.Flags and (state.Flags.bowl_game_mvp or state.Flags.heisman_winner or
				   state.Flags.heisman_finalist or state.Flags.star_college_player or
				   state.Flags.college_national_champion or (state.Fame or 0) >= 40)
		end,
		blockedByFlags = { nfl_declared = true, in_prison = true },
		
		choices = {
			{
				text = "🏈 DECLARE FOR THE NFL DRAFT!",
				effects = { Happiness = 15 },
				feedText = "NFL dreams!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.nfl_declared = true
					state.Flags.nfl_draft_eligible = true
					state.Flags.pro_aspirant = true
					-- Clear college status
					state.Flags.college_football = nil
					state.Flags.college_athlete = nil
					
					-- CRITICAL FIX: Actually process the draft with outcome!
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.heisman_winner then bonus = bonus + 40 end
					if state.Flags.heisman_finalist then bonus = bonus + 25 end
					if state.Flags.college_national_champion then bonus = bonus + 30 end
					if state.Flags.championship_mvp then bonus = bonus + 25 end
					if state.Flags.bowl_game_mvp then bonus = bonus + 20 end
					if state.Flags.star_college_player then bonus = bonus + 15 end
					if state.Flags.first_round_prospect then bonus = bonus + 25 end
					
					if roll + bonus >= 35 then
						-- DRAFTED!
						local pickNum, roundNum
						local salary
						if roll + bonus >= 85 then
							-- Top 10 pick
							pickNum = RANDOM:NextInteger(1, 10)
							roundNum = 1
							salary = RANDOM:NextInteger(15000000, 35000000)
							state.Flags.nfl_top_pick = true
						elseif roll + bonus >= 65 then
							-- First round
							pickNum = RANDOM:NextInteger(11, 32)
							roundNum = 1
							salary = RANDOM:NextInteger(5000000, 15000000)
							state.Flags.nfl_first_round = true
						elseif roll + bonus >= 45 then
							-- Rounds 2-4
							pickNum = RANDOM:NextInteger(33, 140)
							roundNum = math.ceil((pickNum - 32) / 32) + 1
							salary = RANDOM:NextInteger(1000000, 5000000)
						else
							-- Late rounds
							pickNum = RANDOM:NextInteger(141, 260)
							roundNum = math.ceil((pickNum - 32) / 32) + 1
							salary = RANDOM:NextInteger(500000, 1000000)
							state.Flags.nfl_late_round = true
						end
						
						state.Flags.nfl_drafted = true  -- CRITICAL: Set this for job access
						state.Flags.nfl_player = true
						state.Flags.nfl_active = true  -- CRITICAL: Required for job promotion chain!
						state.Flags.pro_football = true
						state.Flags.professional_athlete = true
						state.Flags.nfl_draft_pick = pickNum
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "nfl_player",
							name = "NFL Player",
							company = "NFL Team",
							salary = salary,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 45)
						state:ModifyStat("Happiness", 40)
						state:AddFeed(string.format("🏈 DRAFTED Round %d Pick #%d! You're an NFL PLAYER! %s salary! DREAM ACHIEVED!", roundNum, pickNum, formatMoney(salary)))
					else
						-- Undrafted - signed to practice squad
						state.Flags.nfl_undrafted = true
						state.Flags.nfl_practice_squad_player = true
						state.Flags.pro_football = true
						state.Flags.employed = true
						state.Flags.has_job = true
						
						state.CurrentJob = {
							id = "nfl_practice_squad",
							name = "NFL Practice Squad",
							company = "NFL Team",
							salary = 200000,
							category = "sports",
						}
						
						state.Fame = math.min(100, (state.Fame or 0) + 8)
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🏈 Went UNDRAFTED but signed to a PRACTICE SQUAD! NFL dream still alive!")
					end
				end,
			},
			{
				text = "📚 One more college season",
				effects = { Smarts = 5, Happiness = 5 },
				feedText = "More film, better draft stock.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.stayed_college_football = true
					state:AddFeed("📚 Another year of college. Build that draft stock even higher!")
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- COMBINE PREPARATION (Ages 20-24): Getting ready for pro drafts
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "nfl_combine_prep",
		title = "🏈 NFL Combine Preparation",
		emoji = "🏈",
		text = "The NFL Combine is coming! Time to train for the 40-yard dash, bench press, and position drills!",
		category = "college_sports",
		weight = 16,
		minAge = 20, maxAge = 24,
		baseChance = 0.60,
		oneTime = true,
		eligibility = function(state)
			return state.Flags and state.Flags.nfl_declared
		end,
		blockedByFlags = { combine_trained = true },
		
		choices = {
			{
				text = "🏋️ Train with elite coaches ($15,000)",
				effects = { Money = -15000, Health = -5, Happiness = 8 },
				feedText = "Combine prep academy!",
				eligibility = function(state) return (state.Money or 0) >= 15000 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.combine_trained = true
					state.Flags.elite_combine_prep = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 65 then
						state.Flags.combine_standout = true
						state:ModifyStat("Happiness", 18)
						state:ModifyStat("Health", 10)
						state:AddFeed("🏋️ Crushed the combine prep! Fastest 40 time you've ever run!")
					else
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏋️ Good prep work. Should help at the combine!")
					end
				end,
			},
			{
				text = "Train on your own",
				effects = { Health = 3, Happiness = 3 },
				feedText = "Self-motivated training.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.combine_trained = true
					state:AddFeed("🏋️ Put in the work. Hopefully it's enough!")
				end,
			},
		},
	},
	
	{
		id = "nba_combine_prep",
		title = "🏀 NBA Combine/Pro Day Preparation",
		emoji = "🏀",
		text = "The NBA Combine and Pro Day workouts are coming! Time to show scouts what you've got!",
		category = "college_sports",
		weight = 16,
		minAge = 19, maxAge = 23,
		baseChance = 0.60,
		oneTime = true,
		eligibility = function(state)
			return state.Flags and state.Flags.nba_declared
		end,
		blockedByFlags = { nba_combine_trained = true },
		
		choices = {
			{
				text = "🏋️ Elite training program ($12,000)",
				effects = { Money = -12000, Health = -3, Happiness = 8 },
				feedText = "Pro-level training!",
				eligibility = function(state) return (state.Money or 0) >= 12000 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.nba_combine_trained = true
					state.Flags.elite_workout = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 60 then
						state.Flags.workout_standout = true
						state.Flags.lottery_prospect = true
						state:ModifyStat("Happiness", 18)
						state:AddFeed("🏋️ Pro Day was AMAZING! Teams are moving you up their boards!")
					else
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏋️ Solid workouts. Draft stock is steady!")
					end
				end,
			},
			{
				text = "Work out with college coaches",
				effects = { Health = 3, Happiness = 5 },
				feedText = "Use available resources.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.nba_combine_trained = true
					state:AddFeed("🏋️ Good preparation. Ready for the draft process!")
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- INJURY EVENTS FOR COLLEGE ATHLETES
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "college_sports_injury",
		title = "🏥 Practice Injury!",
		emoji = "🏥",
		text = "You went down during practice! The trainers are checking you out...",
		category = "college_sports",
		weight = 12,
		minAge = 18, maxAge = 23,
		baseChance = 0.25,
		cooldown = 3,
		eligibility = isCollegeAthlete,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🏥 Get full medical evaluation",
				effects = { Money = -500, Happiness = -5 },
				feedText = "Better safe than sorry.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 55 then
						state:ModifyStat("Health", 5)
						state:AddFeed("🏥 Just a minor sprain! Rest a week and you're fine!")
					elseif roll <= 85 then
						state.Flags.minor_injury = true
						state:ModifyStat("Health", -10)
						state:ModifyStat("Happiness", -8)
						state:AddFeed("🏥 Moderate injury. Out 4-6 weeks. Focus on recovery!")
					else
						state.Flags.major_injury = true
						state.Flags.season_ending = true
						state:ModifyStat("Health", -25)
						state:ModifyStat("Happiness", -20)
						state:AddFeed("🏥 Season-ending injury! Torn ligament! Long road to recovery...")
					end
				end,
			},
			{
				text = "Try to play through it",
				effects = { Happiness = -3 },
				feedText = "Tough it out.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 40 then
						state:ModifyStat("Happiness", 8)
						state.Flags.warrior_mentality = true
						state:AddFeed("🏥 Played through it! It was just a minor issue!")
					else
						state:ModifyStat("Health", -20)
						state.Flags.major_injury = true
						state:AddFeed("🏥 Made it worse! Now dealing with a serious injury!")
					end
				end,
			},
		},
	},
	
	{
		id = "comeback_from_injury",
		title = "💪 Injury Comeback!",
		emoji = "💪",
		text = "You've been grinding through rehab. Today is your COMEBACK! The team needs you!",
		category = "college_sports",
		weight = 14,
		minAge = 18, maxAge = 23,
		baseChance = 0.50,
		cooldown = 2,
		eligibility = function(state)
			if not isCollegeAthlete(state) then return false end
			return state.Flags and (state.Flags.minor_injury or state.Flags.major_injury)
		end,
		
		choices = {
			{
				text = "💪 COMEBACK TIME!",
				effects = { Health = 10, Happiness = 10 },
				feedText = "Return to glory!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.minor_injury = nil
					state.Flags.major_injury = nil
					state.Flags.season_ending = nil
					state.Flags.comeback_kid = true
					state:ModifyStat("Happiness", 15)
					state:ModifyStat("Health", 15)
					state:AddFeed("💪 BACK ON THE FIELD/COURT! Standing ovation from the crowd!")
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ACADEMIC ELIGIBILITY EVENTS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "academic_eligibility_warning",
		title = "📚 Academic Warning!",
		emoji = "📚",
		text = "Your grades are slipping! If you don't improve, you could lose eligibility to play!",
		category = "college_sports",
		weight = 14,
		minAge = 18, maxAge = 23,
		baseChance = 0.30,
		cooldown = 3,
		eligibility = isCollegeAthlete,
		blockedByFlags = { academic_probation = true },
		
		choices = {
			{
				text = "📚 Focus on studying",
				effects = { Smarts = 8, Health = -3 },
				feedText = "Hitting the books!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 70 then
						state.Flags.academic_recovery = true
						state:ModifyStat("Smarts", 5)
						state:ModifyStat("Happiness", 10)
						state:AddFeed("📚 Grades improved! Eligibility maintained! Student-athlete grind!")
					else
						state.Flags.academic_probation = true
						state:ModifyStat("Happiness", -10)
						state:AddFeed("📚 Still struggling. On academic probation. Next semester is critical!")
					end
				end,
			},
			{
				text = "Get a tutor ($500)",
				effects = { Money = -500, Smarts = 10 },
				feedText = "Getting help!",
				eligibility = function(state) return (state.Money or 0) >= 500 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.has_tutor = true
					state.Flags.academic_recovery = true
					state:ModifyStat("Smarts", 8)
					state:AddFeed("📚 Tutor is helping! Grades are improving!")
				end,
			},
			{
				text = "Hope it works out",
				effects = { Happiness = -5 },
				feedText = "Hoping for the best...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 30 then
						state:AddFeed("📚 Somehow passed! Lucky break!")
					else
						state.Flags.academic_probation = true
						state:ModifyStat("Happiness", -15)
						state:AddFeed("📚 Failed classes. Missing games due to eligibility issues!")
					end
				end,
			},
		},
	},
	
	{
		id = "transfer_portal_decision",
		title = "🔄 Transfer Portal Decision",
		emoji = "🔄",
		text = "You're considering entering the transfer portal! You could play somewhere else with more opportunity!",
		category = "college_sports",
		weight = 12,
		minAge = 18, maxAge = 22,
		baseChance = 0.30,
		cooldown = 3,
		eligibility = isCollegeAthlete,
		blockedByFlags = { transferred = true },
		
		choices = {
			{
				text = "🔄 Enter the transfer portal!",
				effects = { Happiness = -5 },
				feedText = "Looking for a new home...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 60 then
						state.Flags.transferred = true
						local schools = { "Alabama", "Michigan", "USC", "Texas", "Oregon", "Miami" }
						local newSchool = schools[RANDOM:NextInteger(1, #schools)]
						state.Flags.college_name = newSchool
						state.Flags.college_tier = "high"
						
						local nilBonus = RANDOM:NextInteger(100000, 500000)
						state.Money = (state.Money or 0) + nilBonus
						state:ModifyStat("Happiness", 20)
						state:AddFeed(string.format("🔄 Transferred to %s! %s NIL deal! Fresh start!", newSchool, formatMoney(nilBonus)))
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🔄 No good offers from the portal. Stuck where you are...")
					end
				end,
			},
			{
				text = "Stay committed",
				effects = { Happiness = 5 },
				feedText = "Loyalty matters.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.loyal_player = true
					state:AddFeed("🔄 Staying put! This is home! Fans love your loyalty!")
				end,
			},
		},
	},
}

return CollegeSportsEvents
