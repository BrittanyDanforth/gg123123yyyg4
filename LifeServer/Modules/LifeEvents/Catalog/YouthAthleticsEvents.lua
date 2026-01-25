--[[
	YouthAthleticsEvents.lua
	AAA-quality comprehensive youth athletics events
	
	PURPOSE: Set foundational athletic flags that enable ALL sports career paths
	
	CRITICAL FLAG CHAINS:
	- athletic_background: Base flag required by many sports jobs
	- athletic_talent, athletic_kid, sporty_kid: Early childhood flags
	- school_sports, on_sports_team, team_player: School-based athletics
	- varsity_athlete, varsity_basketball, varsity_football: High school flags
	- passionate_athlete, natural_athlete: Passion discovery flags
	- plays_basketball, plays_football, plays_baseball: Sport-specific flags
	
	These flags feed into: NBA, NFL, G-League, Minor League, Racing, etc.
]]

local YouthAthleticsEvents = {}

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

-- Check if player has already chosen incompatible paths
local function hasIncompatiblePath(state)
	if not state or not state.Flags then return false end
	local f = state.Flags
	-- Block if explicitly chose non-sports paths
	if f.hates_sports then return true end
	if f.prefers_studying and not f.likes_sports then return true end
	return false
end

-- Check if player is already on a sports path
local function hasAthleticBackground(state)
	if not state or not state.Flags then return false end
	local f = state.Flags
	return f.athletic_background or f.athletic_talent or f.athletic_kid or 
		   f.sporty_kid or f.natural_athlete or f.likes_sports or f.passionate_athlete
end

-- Check if player can participate in sports (not blocked)
local function canPlaySports(state)
	if not state then return false end
	if hasIncompatiblePath(state) then return false end
	if state.Flags and state.Flags.in_prison then return false end
	if (state.Health or 50) < 20 then return false end
	return true
end

YouthAthleticsEvents.events = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- VERY EARLY CHILDHOOD (Ages 4-7): Discover athletic interest
	-- These are the FOUNDATION events that set likes_sports and athletic_kid
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "toddler_physical_activity",
		title = "⚽ Active Toddler!",
		emoji = "⚽",
		text = "You're full of energy! You love running around, jumping, and playing with balls. Your parents notice you're very active.",
		category = "youth_athletics",
		weight = 25,
		minAge = 4, maxAge = 6,
		baseChance = 0.60,
		oneTime = true,
		blockedByFlags = { athletic_discovered = true, hates_sports = true },
		
		choices = {
			{
				text = "⚽ I love running and playing!",
				effects = { Health = 5, Happiness = 8 },
				feedText = "So much energy!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.athletic_discovered = true
					state.Flags.active_kid = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 50 then
						state.Flags.athletic_kid = true
						state.Flags.natural_athlete = true
						state:ModifyStat("Health", 5)
						state:AddFeed("⚽ You're a little ball of energy! Always running, jumping, climbing - you can't sit still!")
					else
						state.Flags.likes_activity = true
						state:ModifyStat("Health", 3)
						state:AddFeed("⚽ You love playing outside! Running around makes you happy!")
					end
				end,
			},
			{
				text = "📚 I prefer quieter activities",
				effects = { Smarts = 3, Happiness = 3 },
				feedText = "More of an indoor kid.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.prefers_quiet = true
					state:AddFeed("📚 You prefer drawing, reading, or playing quietly.")
				end,
			},
		},
	},
	
	{
		id = "playground_athletics",
		title = "🛝 Playground Champion!",
		emoji = "🛝",
		text = "At the playground, you're climbing, swinging, and racing other kids. You seem to be faster and more coordinated than most!",
		category = "youth_athletics",
		weight = 22,
		minAge = 5, maxAge = 8,
		baseChance = 0.55,
		oneTime = true,
		blockedByFlags = { playground_champion = true, hates_sports = true },
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			return true
		end,
		
		choices = {
			{
				text = "🏃 Race everyone! I'm the fastest!",
				effects = { Health = 5, Happiness = 10 },
				feedText = "Running like the wind!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 40 then
						state.Flags.playground_champion = true
						state.Flags.athletic_kid = true
						state.Flags.natural_athlete = true
						state.Flags.likes_sports = true
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🏃 You WON every race! The other kids call you the fastest kid on the playground!")
					elseif roll <= 75 then
						state.Flags.playground_champion = true
						state.Flags.athletic_kid = true
						state.Flags.likes_sports = true
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏃 You're one of the fastest kids! Racing is so fun!")
					else
						state.Flags.likes_sports = true
						state:AddFeed("🏃 You didn't win but it was fun trying! You want to get faster!")
					end
				end,
			},
			{
				text = "🧗 Climb the highest!",
				effects = { Health = 3, Happiness = 8 },
				feedText = "Climbing everything in sight!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.adventurous_spirit = true
					state.Flags.athletic_kid = true
					state.Flags.likes_sports = true
					state:AddFeed("🧗 You climbed higher than anyone! You're not afraid of anything!")
				end,
			},
			{
				text = "Just play normally",
				effects = { Happiness = 5 },
				feedText = "Having fun at the playground.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.likes_activity = true
					state:AddFeed("🛝 You had fun at the playground with the other kids!")
				end,
			},
		},
	},
	
	{
		id = "discover_ball_sports",
		title = "⚽ Ball Sports Discovery",
		emoji = "⚽",
		text = "Your parents take you to a park where kids are playing catch, kicking soccer balls, and shooting hoops. It looks like so much fun!",
		category = "youth_athletics",
		weight = 24,
		minAge = 5, maxAge = 9,
		baseChance = 0.60,
		oneTime = true,
		blockedByFlags = { sports_discovered = true, hates_sports = true },
		eligibility = function(state)
			return canPlaySports(state)
		end,
		
		choices = {
			{
				text = "🏀 I want to try basketball!",
				effects = { Health = 5, Happiness = 10 },
				feedText = "Shooting hoops!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.sports_discovered = true
					state.Flags.likes_sports = true
					state.Flags.athletic_focus = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 45 then
						state.Flags.plays_basketball = true
						state.Flags.basketball_talent = true
						state.Flags.athletic_kid = true
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏀 NATURAL! Your first shot went in! Basketball feels RIGHT!")
					else
						state.Flags.plays_basketball = true
						state:ModifyStat("Happiness", 7)
						state:AddFeed("🏀 Basketball is amazing! You want to play every day!")
					end
				end,
			},
			{
				text = "🏈 Football looks awesome!",
				effects = { Health = 5, Happiness = 10 },
				feedText = "Throwing spirals!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.sports_discovered = true
					state.Flags.likes_sports = true
					state.Flags.athletic_focus = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 45 then
						state.Flags.plays_football = true
						state.Flags.football_talent = true
						state.Flags.athletic_kid = true
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏈 NATURAL! You threw a perfect spiral! Football is YOUR sport!")
					else
						state.Flags.plays_football = true
						state:ModifyStat("Happiness", 7)
						state:AddFeed("🏈 Football is so cool! You love throwing and catching!")
					end
				end,
			},
			{
				text = "⚾ Baseball catches my eye!",
				effects = { Health = 5, Happiness = 10 },
				feedText = "Swinging for the fences!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.sports_discovered = true
					state.Flags.likes_sports = true
					state.Flags.athletic_focus = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 45 then
						state.Flags.plays_baseball = true
						state.Flags.baseball_talent = true
						state.Flags.athletic_kid = true
						state:ModifyStat("Happiness", 10)
						state:AddFeed("⚾ NATURAL! You hit the ball on your first try! Baseball is amazing!")
					else
						state.Flags.plays_baseball = true
						state:ModifyStat("Happiness", 7)
						state:AddFeed("⚾ You love baseball! Hitting the ball is so satisfying!")
					end
				end,
			},
			{
				text = "⚽ Soccer looks fun!",
				effects = { Health = 5, Happiness = 10 },
				feedText = "Kicking goals!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.sports_discovered = true
					state.Flags.likes_sports = true
					state.Flags.athletic_focus = true
					state.Flags.plays_soccer = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 45 then
						state.Flags.soccer_talent = true
						state.Flags.athletic_kid = true
						state:AddFeed("⚽ NATURAL! You scored a goal on your first try! Soccer is your calling!")
					else
						state:AddFeed("⚽ Soccer is incredible! Running and kicking - what's not to love!")
					end
				end,
			},
			{
				text = "Not interested in sports",
				effects = { Smarts = 2 },
				feedText = "Sports aren't for me.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.declined_sports = true
					state.Flags.sports_declines = (state.Flags.sports_declines or 0) + 1
					state:AddFeed("📚 You'd rather do something else. Sports don't appeal to you.")
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- YOUTH SPORTS LEAGUES (Ages 6-12): Join organized sports
	-- These events set school_sports, on_sports_team, team_player flags
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "youth_basketball_league",
		title = "🏀 Youth Basketball League",
		emoji = "🏀",
		text = "There's a youth basketball league starting! Your parents can sign you up. It's a chance to learn the game and be on a real team!",
		category = "youth_athletics",
		weight = 20,
		minAge = 7, maxAge = 12,
		baseChance = 0.50,
		cooldown = 2,
		blockedByFlags = { hates_sports = true },
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			-- Higher chance if already showing athletic interest
			if state.Flags and (state.Flags.likes_sports or state.Flags.plays_basketball or state.Flags.athletic_kid) then
				return true
			end
			return true
		end,
		
		choices = {
			{
				text = "🏀 Sign me up! ($150)",
				effects = { Money = -150, Health = 5, Happiness = 8 },
				feedText = "Joining the team!",
				eligibility = function(state) return (state.Money or 0) >= 150 or (state.ParentMoney or 0) >= 150 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.plays_basketball = true
					state.Flags.on_sports_team = true
					state.Flags.team_player = true
					state.Flags.likes_sports = true
					state.Flags.athletic_background = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 35 then
						state.Flags.basketball_talent = true
						state.Flags.athletic_talent = true
						state.Flags.sporty_kid = true
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🏀 You're a STAR! Coach says you have real talent! MVP of your team!")
					elseif roll <= 70 then
						state.Flags.sporty_kid = true
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🏀 You're having a blast! Learning to dribble, pass, and shoot!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏀 It's tough but you're learning! Practice makes perfect!")
					end
				end,
			},
			{
				text = "Maybe next year",
				effects = {},
				feedText = "Not ready yet.",
			},
		},
	},
	
	{
		id = "youth_football_league",
		title = "🏈 Youth Football League",
		emoji = "🏈",
		text = "Pop Warner football is accepting signups! Learn tackling, throwing, and teamwork. It's where future NFL stars start!",
		category = "youth_athletics",
		weight = 20,
		minAge = 7, maxAge = 13,
		baseChance = 0.50,
		cooldown = 2,
		blockedByFlags = { hates_sports = true },
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			return true
		end,
		
		choices = {
			{
				text = "🏈 I want to play football! ($200)",
				effects = { Money = -200, Health = 5, Happiness = 8 },
				feedText = "Hitting the gridiron!",
				eligibility = function(state) return (state.Money or 0) >= 200 or (state.ParentMoney or 0) >= 200 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.plays_football = true
					state.Flags.on_sports_team = true
					state.Flags.team_player = true
					state.Flags.likes_sports = true
					state.Flags.athletic_background = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 35 then
						state.Flags.football_star = true
						state.Flags.athletic_talent = true
						state.Flags.sporty_kid = true
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🏈 You're a NATURAL! Coach is amazed by your athleticism!")
					elseif roll <= 70 then
						state.Flags.sporty_kid = true
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🏈 Football is AWESOME! You love the team and the competition!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏈 It's physical but you're getting tougher every practice!")
					end
				end,
			},
			{
				text = "Too rough for me",
				effects = { Happiness = 2 },
				feedText = "Football seems dangerous.",
			},
		},
	},
	
	{
		id = "youth_baseball_league",
		title = "⚾ Little League Baseball",
		emoji = "⚾",
		text = "Little League baseball is starting! Learn to pitch, hit, and field. The season ends with playoffs and championships!",
		category = "youth_athletics",
		weight = 20,
		minAge = 7, maxAge = 12,
		baseChance = 0.50,
		cooldown = 2,
		blockedByFlags = { hates_sports = true },
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			return true
		end,
		
		choices = {
			{
				text = "⚾ Play ball! ($175)",
				effects = { Money = -175, Health = 3, Happiness = 8 },
				feedText = "Joining the team!",
				eligibility = function(state) return (state.Money or 0) >= 175 or (state.ParentMoney or 0) >= 175 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.plays_baseball = true
					state.Flags.on_sports_team = true
					state.Flags.team_player = true
					state.Flags.likes_sports = true
					state.Flags.athletic_background = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 35 then
						state.Flags.baseball_talent = true
						state.Flags.athletic_talent = true
						state.Flags.sporty_kid = true
						state:ModifyStat("Happiness", 12)
						state:AddFeed("⚾ You hit a HOME RUN in your first game! Everyone's talking about you!")
					elseif roll <= 70 then
						state.Flags.sporty_kid = true
						state:ModifyStat("Happiness", 8)
						state:AddFeed("⚾ Baseball is great! You're getting better at batting and fielding!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("⚾ Still learning but you love game days!")
					end
				end,
			},
			{
				text = "Not interested",
				effects = {},
				feedText = "Baseball isn't for me.",
			},
		},
	},
	
	{
		id = "youth_soccer_league",
		title = "⚽ Youth Soccer League",
		emoji = "⚽",
		text = "The local soccer club is recruiting! Learn dribbling, passing, and scoring. Great for building endurance!",
		category = "youth_athletics",
		weight = 20,
		minAge = 6, maxAge = 13,
		baseChance = 0.50,
		cooldown = 2,
		blockedByFlags = { hates_sports = true },
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			return true
		end,
		
		choices = {
			{
				text = "⚽ Let's play soccer! ($125)",
				effects = { Money = -125, Health = 5, Happiness = 8 },
				feedText = "Joining the club!",
				eligibility = function(state) return (state.Money or 0) >= 125 or (state.ParentMoney or 0) >= 125 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.plays_soccer = true
					state.Flags.on_sports_team = true
					state.Flags.team_player = true
					state.Flags.likes_sports = true
					state.Flags.athletic_background = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 35 then
						state.Flags.soccer_talent = true
						state.Flags.athletic_talent = true
						state.Flags.sporty_kid = true
						state:ModifyStat("Happiness", 12)
						state:AddFeed("⚽ GOAL! You scored a hat trick! The coach is amazed!")
					elseif roll <= 70 then
						state.Flags.sporty_kid = true
						state:ModifyStat("Happiness", 8)
						state:AddFeed("⚽ Soccer is so much fun! You love the teamwork!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("⚽ Running a lot but building great stamina!")
					end
				end,
			},
			{
				text = "Not my thing",
				effects = {},
				feedText = "Soccer doesn't appeal.",
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MIDDLE SCHOOL SPORTS (Ages 10-14): School teams and competition
	-- These set school_sports, athletic_background, and sport-specific skill flags
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "middle_school_tryouts",
		title = "🏫 Middle School Sports Tryouts",
		emoji = "🏫",
		text = "Middle school sports tryouts are happening! Basketball, football, soccer, baseball - pick your sport and try out!",
		category = "youth_athletics",
		weight = 22,
		minAge = 11, maxAge = 14,
		baseChance = 0.55,
		oneTime = true,
		blockedByFlags = { school_sports = true, hates_sports = true },
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			-- Higher chance if already athletic
			return true
		end,
		
		choices = {
			{
				text = "🏀 Try out for basketball!",
				effects = { Health = 3, Happiness = 5 },
				feedText = "Basketball tryouts!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.plays_basketball then bonus = bonus + 25 end
					if state.Flags.basketball_talent then bonus = bonus + 20 end
					if state.Flags.athletic_kid then bonus = bonus + 15 end
					if state.Flags.sporty_kid then bonus = bonus + 10 end
					
					if roll + bonus >= 45 then
						state.Flags.school_sports = true
						state.Flags.school_basketball = true
						state.Flags.plays_basketball = true
						state.Flags.on_sports_team = true
						state.Flags.athletic_background = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏀 MADE THE TEAM! You're on the middle school basketball team!")
					else
						state.Flags.plays_basketball = true
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏀 Didn't make it this time. Keep practicing for next year!")
					end
				end,
			},
			{
				text = "🏈 Try out for football!",
				effects = { Health = 3, Happiness = 5 },
				feedText = "Football tryouts!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.plays_football then bonus = bonus + 25 end
					if state.Flags.football_star then bonus = bonus + 20 end
					if state.Flags.athletic_kid then bonus = bonus + 15 end
					if state.Flags.sporty_kid then bonus = bonus + 10 end
					
					if roll + bonus >= 45 then
						state.Flags.school_sports = true
						state.Flags.school_football = true
						state.Flags.plays_football = true
						state.Flags.on_sports_team = true
						state.Flags.athletic_background = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏈 MADE THE TEAM! You're on the middle school football team!")
					else
						state.Flags.plays_football = true
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏈 Cut from the team. Don't give up - try again next year!")
					end
				end,
			},
			{
				text = "⚾ Try out for baseball!",
				effects = { Health = 3, Happiness = 5 },
				feedText = "Baseball tryouts!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.plays_baseball then bonus = bonus + 25 end
					if state.Flags.baseball_talent then bonus = bonus + 20 end
					if state.Flags.athletic_kid then bonus = bonus + 15 end
					
					if roll + bonus >= 45 then
						state.Flags.school_sports = true
						state.Flags.school_baseball = true
						state.Flags.plays_baseball = true
						state.Flags.on_sports_team = true
						state.Flags.athletic_background = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("⚾ MADE THE TEAM! You're on the middle school baseball team!")
					else
						state.Flags.plays_baseball = true
						state:ModifyStat("Happiness", -5)
						state:AddFeed("⚾ Didn't make the cut. Keep swinging!")
					end
				end,
			},
			{
				text = "⚽ Try out for soccer!",
				effects = { Health = 3, Happiness = 5 },
				feedText = "Soccer tryouts!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.plays_soccer then bonus = bonus + 25 end
					if state.Flags.soccer_talent then bonus = bonus + 20 end
					if state.Flags.athletic_kid then bonus = bonus + 15 end
					
					if roll + bonus >= 45 then
						state.Flags.school_sports = true
						state.Flags.school_soccer = true
						state.Flags.plays_soccer = true
						state.Flags.on_sports_team = true
						state.Flags.athletic_background = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("⚽ MADE THE TEAM! You're on the middle school soccer team!")
					else
						state.Flags.plays_soccer = true
						state:ModifyStat("Happiness", -5)
						state:AddFeed("⚽ Cut from the team. Practice more and try again!")
					end
				end,
			},
			{
				text = "Skip tryouts - not interested",
				effects = {},
				feedText = "School sports aren't for me.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.declined_school_sports = true
				end,
			},
		},
	},
	
	{
		id = "school_sports_standout",
		title = "🌟 Sports Standout!",
		emoji = "🌟",
		text = "Your coach says you're one of the best on the team! Scouts from high schools are starting to notice you!",
		category = "youth_athletics",
		weight = 18,
		minAge = 12, maxAge = 14,
		baseChance = 0.40,
		cooldown = 2,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.school_sports
		end,
		blockedByFlags = { middle_school_standout = true },
		
		choices = {
			{
				text = "🔥 Train even harder!",
				effects = { Health = -3, Happiness = 8 },
				feedText = "Pushing yourself!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 55 then
						state.Flags.middle_school_standout = true
						state.Flags.athletic_talent = true
						state.Flags.passionate_athlete = true
						state.Flags.varsity_potential = true
						state:ModifyStat("Happiness", 15)
						state:ModifyStat("Health", 5)
						state:AddFeed("🌟 Your hard work is paying off! High school coaches want you!")
					else
						state.Flags.middle_school_standout = true
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🌟 You're improving every day! The future looks bright!")
					end
				end,
			},
			{
				text = "Keep doing what I'm doing",
				effects = { Happiness = 5 },
				feedText = "Steady progress.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.middle_school_standout = true
					state.Flags.athletic_background = true
					state:AddFeed("🌟 You're a solid player. High school will be great!")
				end,
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ELITE YOUTH PROGRAMS (Ages 10-16): AAU, Travel Teams, Elite Camps
	-- These set aau_player, elite_athlete, varsity_potential flags
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "aau_basketball_invitation",
		title = "🏀 AAU Basketball Invitation!",
		emoji = "🏀",
		text = "An AAU basketball team wants you! AAU is where future NBA players develop. College scouts attend every game!",
		category = "youth_athletics",
		weight = 15,
		minAge = 12, maxAge = 17,
		baseChance = 0.35,
		oneTime = true,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.plays_basketball and 
				   (state.Flags.basketball_talent or state.Flags.athletic_talent or state.Flags.school_basketball)
		end,
		blockedByFlags = { aau_player = true, aau_basketball = true },
		
		choices = {
			{
				text = "🏀 Join AAU! ($500/season)",
				effects = { Money = -500, Health = -3, Happiness = 12 },
				feedText = "Elite basketball!",
				eligibility = function(state) return (state.Money or 0) >= 500 or (state.ParentMoney or 0) >= 500 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.aau_player = true
					state.Flags.aau_basketball = true
					state.Flags.elite_athlete = true
					state.Flags.varsity_potential = true
					state.Flags.athletic_background = true
					state.Flags.passionate_athlete = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 40 then
						state.Flags.basketball_prodigy = true
						state.Flags.scholarship_likely = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏀 You're DOMINATING AAU! College scouts are already watching you!")
					else
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏀 Playing against elite competition! Your game is leveling up fast!")
					end
				end,
			},
			{
				text = "Can't afford it",
				effects = { Happiness = -5 },
				feedText = "Missed opportunity...",
			},
		},
	},
	
	{
		id = "travel_baseball_team",
		title = "⚾ Travel Baseball Invitation",
		emoji = "⚾",
		text = "A travel baseball team is recruiting you! They play tournaments across the state against the best teams!",
		category = "youth_athletics",
		weight = 15,
		minAge = 11, maxAge = 16,
		baseChance = 0.35,
		oneTime = true,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.plays_baseball and 
				   (state.Flags.baseball_talent or state.Flags.athletic_talent or state.Flags.school_baseball)
		end,
		blockedByFlags = { travel_baseball = true },
		
		choices = {
			{
				text = "⚾ Join the travel team! ($600/season)",
				effects = { Money = -600, Health = -3, Happiness = 12 },
				feedText = "Elite baseball!",
				eligibility = function(state) return (state.Money or 0) >= 600 or (state.ParentMoney or 0) >= 600 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.travel_baseball = true
					state.Flags.elite_athlete = true
					state.Flags.varsity_potential = true
					state.Flags.athletic_background = true
					state.Flags.passionate_athlete = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 40 then
						state.Flags.baseball_prodigy = true
						state.Flags.minor_league_potential = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("⚾ You're the BEST on the travel team! Scouts are taking notice!")
					else
						state:ModifyStat("Happiness", 10)
						state:AddFeed("⚾ Playing elite competition! Your skills are sharpening fast!")
					end
				end,
			},
			{
				text = "Too expensive",
				effects = { Happiness = -5 },
				feedText = "Can't swing it financially.",
			},
		},
	},
	
	{
		id = "elite_football_camp",
		title = "🏈 Elite Football Camp",
		emoji = "🏈",
		text = "Nike is hosting an elite football camp! Top players from across the region will compete. College coaches attend!",
		category = "youth_athletics",
		weight = 14,
		minAge = 13, maxAge = 17,
		baseChance = 0.35,
		cooldown = 3,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.plays_football and 
				   (state.Flags.football_star or state.Flags.athletic_talent or state.Flags.school_football)
		end,
		blockedByFlags = { hates_sports = true },
		
		choices = {
			{
				text = "🏈 Attend the camp! ($400)",
				effects = { Money = -400, Health = -3, Happiness = 8 },
				feedText = "Showing off at camp!",
				eligibility = function(state) return (state.Money or 0) >= 400 or (state.ParentMoney or 0) >= 400 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.elite_camp_participant = true
					state.Flags.athletic_background = true
					
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.football_star then bonus = 25 end
					if state.Flags.athletic_talent then bonus = bonus + 15 end
					
					if roll + bonus >= 65 then
						state.Flags.camp_standout = true
						state.Flags.football_dedicated = true
						state.Flags.varsity_potential = true
						state.Flags.scholarship_likely = true
						state:ModifyStat("Happiness", 18)
						state:AddFeed("🏈 CAMP MVP! You dominated every drill! Coaches are fighting over you!")
					elseif roll + bonus >= 40 then
						state.Flags.camp_standout = true
						state.Flags.varsity_potential = true
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏈 Great showing! You made a name for yourself!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏈 Tough competition but good experience. Keep grinding!")
					end
				end,
			},
			{
				text = "Skip it",
				effects = {},
				feedText = "Maybe next year.",
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- HIGH SCHOOL VARSITY (Ages 14-18): Varsity sports that lead to college
	-- These set varsity_athlete, varsity_basketball, varsity_football, etc.
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "varsity_basketball_tryouts",
		title = "🏀 Varsity Basketball Tryouts",
		emoji = "🏀",
		text = "High school varsity basketball tryouts are here! Making varsity means playing under the Friday night lights, with college scouts watching!",
		category = "youth_athletics",
		weight = 20,
		minAge = 14, maxAge = 18,
		baseChance = 0.50,
		oneTime = true,
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			if not state.Flags then return true end
			-- Already on varsity? No need
			if state.Flags.varsity_basketball then return false end
			return true
		end,
		blockedByFlags = { varsity_basketball = true, hates_sports = true },
		
		choices = {
			{
				text = "🏀 Try out with everything I've got!",
				effects = { Health = -3, Happiness = 5 },
				feedText = "Giving 110%!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.plays_basketball then bonus = bonus + 20 end
					if state.Flags.aau_player or state.Flags.aau_basketball then bonus = bonus + 25 end
					if state.Flags.basketball_talent or state.Flags.basketball_prodigy then bonus = bonus + 30 end
					if state.Flags.school_basketball then bonus = bonus + 15 end
					if state.Flags.athletic_kid or state.Flags.sporty_kid then bonus = bonus + 10 end
					if state.Flags.varsity_potential then bonus = bonus + 15 end
					
					if roll + bonus >= 50 then
						state.Flags.varsity_athlete = true
						state.Flags.varsity_basketball = true
						state.Flags.plays_basketball = true
						state.Flags.athletic_background = true
						state.Flags.school_sports = true
						state:ModifyStat("Happiness", 20)
						state.Fame = math.min(100, (state.Fame or 0) + 5)
						state:AddFeed("🏀 MADE VARSITY! You're playing high school basketball! Friday nights under the lights!")
					else
						state.Flags.jv_basketball = true
						state.Flags.plays_basketball = true
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏀 Made JV. Not varsity yet, but keep working! Next year is your chance!")
					end
				end,
			},
			{
				text = "Maybe I'm not ready",
				effects = { Happiness = -3 },
				feedText = "Skipping tryouts.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.missed_varsity_chance = true
				end,
			},
		},
	},
	
	{
		id = "varsity_football_tryouts",
		title = "🏈 Varsity Football Tryouts",
		emoji = "🏈",
		text = "High school varsity football tryouts! Friday Night Lights await! College scouts attend every game!",
		category = "youth_athletics",
		weight = 20,
		minAge = 14, maxAge = 18,
		baseChance = 0.50,
		oneTime = true,
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			if not state.Flags then return true end
			if state.Flags.varsity_football then return false end
			return true
		end,
		blockedByFlags = { varsity_football = true, hates_sports = true },
		
		choices = {
			{
				text = "🏈 Leave everything on the field!",
				effects = { Health = -3, Happiness = 5 },
				feedText = "All or nothing!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.plays_football then bonus = bonus + 20 end
					if state.Flags.football_star then bonus = bonus + 30 end
					if state.Flags.school_football then bonus = bonus + 15 end
					if state.Flags.camp_standout then bonus = bonus + 20 end
					if state.Flags.athletic_kid or state.Flags.sporty_kid then bonus = bonus + 10 end
					if state.Flags.varsity_potential then bonus = bonus + 15 end
					
					if roll + bonus >= 50 then
						state.Flags.varsity_athlete = true
						state.Flags.varsity_football = true
						state.Flags.plays_football = true
						state.Flags.athletic_background = true
						state.Flags.school_sports = true
						state:ModifyStat("Happiness", 20)
						state.Fame = math.min(100, (state.Fame or 0) + 5)
						state:AddFeed("🏈 MADE VARSITY! Friday Night Lights here you come! Scouts are watching!")
					else
						state.Flags.jv_football = true
						state.Flags.plays_football = true
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏈 Made JV. Keep grinding - varsity next year!")
					end
				end,
			},
			{
				text = "Not ready for varsity",
				effects = { Happiness = -3 },
				feedText = "Maybe next year.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.missed_varsity_chance = true
				end,
			},
		},
	},
	
	{
		id = "varsity_baseball_tryouts",
		title = "⚾ Varsity Baseball Tryouts",
		emoji = "⚾",
		text = "High school varsity baseball tryouts are here! Make the team and play for a shot at state championships!",
		category = "youth_athletics",
		weight = 18,
		minAge = 14, maxAge = 18,
		baseChance = 0.45,
		oneTime = true,
		eligibility = function(state)
			if not canPlaySports(state) then return false end
			if not state.Flags then return true end
			if state.Flags.varsity_baseball then return false end
			return true
		end,
		blockedByFlags = { varsity_baseball = true, hates_sports = true },
		
		choices = {
			{
				text = "⚾ Swing for the fences!",
				effects = { Health = -3, Happiness = 5 },
				feedText = "Tryout time!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.plays_baseball then bonus = bonus + 20 end
					if state.Flags.baseball_talent then bonus = bonus + 25 end
					if state.Flags.travel_baseball then bonus = bonus + 25 end
					if state.Flags.school_baseball then bonus = bonus + 15 end
					if state.Flags.athletic_kid then bonus = bonus + 10 end
					
					if roll + bonus >= 50 then
						state.Flags.varsity_athlete = true
						state.Flags.varsity_baseball = true
						state.Flags.plays_baseball = true
						state.Flags.athletic_background = true
						state.Flags.school_sports = true
						state:ModifyStat("Happiness", 18)
						state.Fame = math.min(100, (state.Fame or 0) + 5)
						state:AddFeed("⚾ MADE VARSITY BASEBALL! State championship dreams begin!")
					else
						state.Flags.jv_baseball = true
						state.Flags.plays_baseball = true
						state:ModifyStat("Happiness", 5)
						state:AddFeed("⚾ Made JV. Work hard and earn that varsity spot!")
					end
				end,
			},
			{
				text = "Skip tryouts",
				effects = {},
				feedText = "Not this year.",
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ATHLETIC ACHIEVEMENTS (Ages 14-18): Championships, awards, records
	-- These set state_champion, scholarship_likely, pro_potential flags
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "district_championship",
		title = "🏆 District Championship!",
		emoji = "🏆",
		text = "Your team made the district championship! Win this and you advance to regionals!",
		category = "youth_athletics",
		weight = 16,
		minAge = 14, maxAge = 18,
		baseChance = 0.40,
		cooldown = 2,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.varsity_athlete or state.Flags.varsity_basketball or 
				   state.Flags.varsity_football or state.Flags.varsity_baseball
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 Play the game of my life!",
				effects = { Health = -5, Happiness = 8 },
				feedText = "Championship mode!",
				triggerMinigame = "mash",
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 30 or 0
					if state.Flags.athletic_talent then bonus = bonus + 15 end
					
					if roll + bonus >= 50 then
						state.Flags.district_champion = true
						state.Flags.championship_winner = true
						state:ModifyStat("Happiness", 25)
						state.Fame = math.min(100, (state.Fame or 0) + 10)
						state:AddFeed("🏆 DISTRICT CHAMPIONS! You were the MVP! Regional championship next!")
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏆 Lost in the championship. Heartbreaking but there's next year.")
					end
				end,
			},
			{
				text = "Trust the team",
				effects = { Happiness = 3 },
				feedText = "Team effort.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 45 then
						state.Flags.district_champion = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏆 District Champions! Team victory!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏆 Came up short. Great season though.")
					end
				end,
			},
		},
	},
	
	{
		id = "state_championship_game",
		title = "🏆 STATE CHAMPIONSHIP!",
		emoji = "🏆",
		text = "YOUR TEAM IS IN THE STATE CHAMPIONSHIP! The whole town is watching! Win this and become a LEGEND!",
		category = "youth_athletics",
		weight = 14,
		minAge = 15, maxAge = 18,
		baseChance = 0.30,
		cooldown = 2,
		eligibility = function(state)
			if not state.Flags then return false end
			return (state.Flags.varsity_athlete or state.Flags.varsity_basketball or 
				    state.Flags.varsity_football or state.Flags.varsity_baseball) and
				   (state.Flags.district_champion or state.Flags.regional_champion)
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🔥 LEGENDARY PERFORMANCE!",
				effects = { Health = -5, Happiness = 10 },
				feedText = "The biggest game of your life!",
				triggerMinigame = "mash",
				minigameOptions = { difficulty = "hard" },
				onResolve = function(state, minigameResult)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = (minigameResult and minigameResult.success) and 35 or 0
					if state.Flags.athletic_talent then bonus = bonus + 15 end
					if state.Flags.passionate_athlete then bonus = bonus + 10 end
					
					if roll + bonus >= 55 then
						state.Flags.state_champion = true
						state.Flags.championship_winner = true
						state.Flags.scholarship_likely = true
						state.Flags.athletic_legend = true
						state:ModifyStat("Happiness", 40)
						state.Fame = math.min(100, (state.Fame or 0) + 30)
						state:AddFeed("🏆 STATE CHAMPIONS!!! YOU'RE A LEGEND! Scholarships are POURING IN! Your town will remember this FOREVER!")
					else
						state:ModifyStat("Happiness", -15)
						state:AddFeed("🏆 Lost the state championship. Devastating. But you made it this far - that's incredible.")
					end
				end,
			},
			{
				text = "Play solid, no mistakes",
				effects = { Happiness = 5 },
				feedText = "Smart and steady.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 40 then
						state.Flags.state_champion = true
						state.Flags.scholarship_likely = true
						state:ModifyStat("Happiness", 30)
						state.Fame = math.min(100, (state.Fame or 0) + 25)
						state:AddFeed("🏆 STATE CHAMPIONS! Team effort! Your town celebrates!")
					else
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏆 So close. Lost the championship. Still an amazing season.")
					end
				end,
			},
		},
	},
	
	{
		id = "all_state_selection",
		title = "⭐ All-State Selection!",
		emoji = "⭐",
		text = "You've been nominated for the All-State team! Only the best athletes in the entire state are selected!",
		category = "youth_athletics",
		weight = 12,
		minAge = 15, maxAge = 18,
		baseChance = 0.25,
		oneTime = true,
		eligibility = function(state)
			if not state.Flags then return false end
			return (state.Flags.varsity_athlete or state.Flags.varsity_basketball or 
				    state.Flags.varsity_football or state.Flags.varsity_baseball) and
				   (state.Flags.athletic_talent or state.Flags.state_champion or state.Flags.district_champion)
		end,
		blockedByFlags = { all_state_athlete = true },
		
		choices = {
			{
				text = "⭐ I hope I made it!",
				effects = { Happiness = 5 },
				feedText = "Waiting for the announcement...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					local bonus = 0
					if state.Flags.state_champion then bonus = 40 end
					if state.Flags.athletic_talent then bonus = bonus + 20 end
					if state.Flags.passionate_athlete then bonus = bonus + 10 end
					
					if roll + bonus >= 50 then
						state.Flags.all_state_athlete = true
						state.Flags.scholarship_likely = true
						state.Flags.elite_athlete = true
						state:ModifyStat("Happiness", 25)
						state.Fame = math.min(100, (state.Fame or 0) + 20)
						state:AddFeed("⭐ ALL-STATE TEAM! You're among the BEST in the entire state! College offers are coming!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("⭐ Didn't make All-State this year. Honorable mention though!")
					end
				end,
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MULTI-SPORT ATHLETES (Ages 12-18): Playing multiple sports
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "multi_sport_opportunity",
		title = "🎯 Multi-Sport Athlete",
		emoji = "🎯",
		text = "Coaches from another sport noticed your athleticism! They want you to try out for their team too!",
		category = "youth_athletics",
		weight = 15,
		minAge = 12, maxAge = 17,
		baseChance = 0.40,
		cooldown = 3,
		eligibility = function(state)
			if not state.Flags then return false end
			return (state.Flags.varsity_athlete or state.Flags.school_sports or 
				    state.Flags.on_sports_team) and state.Flags.athletic_talent
		end,
		blockedByFlags = { multi_sport_declined = true },
		
		choices = {
			{
				text = "🎯 I'll play multiple sports!",
				effects = { Health = -5, Happiness = 10 },
				feedText = "All-around athlete!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.multi_sport_athlete = true
					state.Flags.well_rounded_athlete = true
					state.Flags.athletic_background = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 60 then
						state:ModifyStat("Happiness", 12)
						state:ModifyStat("Health", 5)
						state:AddFeed("🎯 You're a multi-sport STAR! Colleges love well-rounded athletes!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🎯 Playing multiple sports is tough but rewarding!")
					end
				end,
			},
			{
				text = "Focus on one sport",
				effects = { Happiness = 3 },
				feedText = "Specializing.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.specialized_athlete = true
					state:AddFeed("🎯 You decided to focus and master one sport.")
				end,
			},
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- INJURY EVENTS (Ages 12-18): Sports injuries
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "youth_sports_injury",
		title = "🏥 Sports Injury!",
		emoji = "🏥",
		text = "You got hurt during practice! The trainer is checking you out...",
		category = "youth_athletics",
		weight = 12,
		minAge = 10, maxAge = 18,
		baseChance = 0.25,
		cooldown = 4,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.on_sports_team or state.Flags.school_sports or state.Flags.varsity_athlete
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🏥 Get checked by a doctor",
				effects = { Money = -200, Happiness = -5 },
				feedText = "Better safe than sorry.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 50 then
						state:ModifyStat("Health", 3)
						state:AddFeed("🏥 Just a minor sprain! Rest for a week and you'll be fine!")
					elseif roll <= 85 then
						state.Flags.minor_injury = true
						state:ModifyStat("Health", -10)
						state:ModifyStat("Happiness", -10)
						state:AddFeed("🏥 Moderate injury. Out for 4-6 weeks. Focus on recovery!")
					else
						state.Flags.major_injury = true
						state:ModifyStat("Health", -20)
						state:ModifyStat("Happiness", -15)
						state:AddFeed("🏥 Serious injury! Season might be over. Long recovery ahead.")
					end
				end,
			},
			{
				text = "Walk it off",
				effects = { Happiness = -2 },
				feedText = "Tough it out.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					local roll = RANDOM:NextInteger(1, 100)
					
					if roll <= 40 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🏥 It was nothing! Back to practice!")
					else
						state:ModifyStat("Health", -15)
						state:ModifyStat("Happiness", -10)
						state.Flags.minor_injury = true
						state:AddFeed("🏥 Made it worse by not resting. Now you're out even longer.")
					end
				end,
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- OFFSEASON TRAINING (Ages 12-18): Summer camps and training
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "offseason_training_decision",
		title = "🏋️ Offseason Training",
		emoji = "🏋️",
		text = "The offseason is here. You can work out, attend camps, or just relax. What do you do?",
		category = "youth_athletics",
		weight = 18,
		minAge = 12, maxAge = 18,
		baseChance = 0.45,
		cooldown = 2,
		eligibility = function(state)
			if not state.Flags then return false end
			return state.Flags.on_sports_team or state.Flags.school_sports or state.Flags.varsity_athlete
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				text = "🏋️ Intense training program",
				effects = { Health = 8, Happiness = -3 },
				feedText = "Grinding in the offseason!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.offseason_trained = true
					state.Flags.dedicated_athlete = true
					state.Flags.passionate_athlete = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 70 then
						state:ModifyStat("Health", 10)
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🏋️ Crushed the offseason! You're faster, stronger, and ready to dominate!")
					else
						state:ModifyStat("Health", 5)
						state:AddFeed("🏋️ Good progress! Next season you'll be better than ever!")
					end
				end,
			},
			{
				text = "⚽ Attend sports camps",
				effects = { Money = -300, Health = 5, Happiness = 8 },
				feedText = "Learning from the pros!",
				eligibility = function(state) return (state.Money or 0) >= 300 or (state.ParentMoney or 0) >= 300 end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.camp_trained = true
					state.Flags.skill_development = true
					
					local roll = RANDOM:NextInteger(1, 100)
					if roll <= 60 then
						state.Flags.camp_standout = true
						state:ModifyStat("Happiness", 12)
						state:AddFeed("⚽ Great camp! Coaches noticed your improvement! New skills acquired!")
					else
						state:ModifyStat("Happiness", 8)
						state:AddFeed("⚽ Good camp experience! Learned a lot and made friends!")
					end
				end,
			},
			{
				text = "😎 Take the summer off",
				effects = { Health = -3, Happiness = 10 },
				feedText = "Rest and relaxation.",
				onResolve = function(state)
					state:AddFeed("😎 Enjoyed the summer! Hopefully the skills are still there...")
				end,
			},
		},
	},
}

return YouthAthleticsEvents
