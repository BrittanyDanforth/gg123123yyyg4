--[[
    School & Education Events - Expanded
    Comprehensive school/education experiences from elementary to college
    All events use randomized outcomes - NO god mode
]]

local SchoolExpanded = {}

local STAGE = "childhood"

SchoolExpanded.events = {
	-- ══════════════════════════════════════════════════════════════════════════════
	-- ELEMENTARY SCHOOL (Ages 5-10)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "elem_first_friend",
		title = "First School Friend",
		emoji = "👋",
		text = "Another kid wants to be your friend!",
		-- CRITICAL FIX: Added text variations for first friend scenarios!
		textVariants = {
			"A kid in your class keeps saving you a seat at lunch.",
			"Someone shared their crayons with you. Now they want to hang out!",
			"You and another kid both love dinosaurs. Instant connection!",
			"A classmate invited you to their birthday party!",
			"Someone on the playground asked if you want to play together.",
			"The new kid picked YOU to be their first friend.",
		},
		question = "How do you respond to their friendship?",
		minAge = 5, maxAge = 8,
		baseChance = 0.5,
		cooldown = 3,
		oneTime = true,
		stage = "childhood",
		ageBand = "early_childhood",
		category = "social",
		tags = { "friendship", "school", "elementary" },
		
		choices = {
			{
				text = "Become best friends",
				effects = {},
				feedText = "Starting a new friendship...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.70 then
						state:ModifyStat("Happiness", 10)
						state.Flags = state.Flags or {}
						state.Flags.has_best_friend = true
						state:AddFeed("👋 Instant connection! You two are inseparable!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("👋 Good friends, but not BFFs. Still nice!")
					end
				end,
			},
			{ text = "Play together sometimes", effects = { Happiness = 5 }, feedText = "👋 A casual friend. Nice to have options!" },
			{ text = "Too shy to accept", effects = { Happiness = -3 }, setFlags = { shy_kid = true }, feedText = "👋 Retreated into shell. Opportunity missed." },
		},
	},
	{
		id = "elem_spelling_bee",
		title = "Spelling Bee",
		emoji = "🐝",
		text = "The school spelling bee is coming up!",
		-- CRITICAL FIX: Added text variations for spelling bee!
		textVariants = {
			"Your teacher asked if you want to represent the class in the spelling bee!",
			"The annual spelling bee is next week. Your parents signed you up.",
			"Everyone's buzzing about the spelling bee competition.",
			"You've been practicing words all week. The spelling bee is tomorrow!",
			"The school spelling bee winner gets a trophy AND pizza party!",
		},
		question = "Do you participate?",
		minAge = 6, maxAge = 12,
		baseChance = 0.555,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "childhood",
		ageBand = "early_childhood",
		category = "academics",
		tags = { "spelling", "competition", "school" },
		
		-- CRITICAL: Spelling bee competition with minigame
		choices = {
			{
				text = "⚡ COMPETE to WIN!",
				effects = {},
				feedText = "Stepping up to the microphone...",
				-- CRITICAL FIX: QTE minigame for spelling bee!
				triggerMinigame = "qte",
				minigameOptions = { difficulty = "easy" },
				onResolve = function(state, minigameResult)
					local won = minigameResult and (minigameResult.success or minigameResult.won)
					state.Flags = state.Flags or {}
					
					if won then
						state:ModifyStat("Happiness", 18)
						state:ModifyStat("Smarts", 6)
						state.Flags.spelling_champion = true
						state:AddFeed("🐝🏆 CHAMPION! You spelled every word perfectly! You're a LEGEND!")
					else
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Smarts", 2)
						state:AddFeed("🐝 You made it far but stumbled on 'onomatopoeia'. Good try!")
					end
				end,
			},
			{
				text = "Study hard and compete",
				effects = {},
				feedText = "Stepping up to the microphone...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					local winChance = 0.15 + (smarts / 150)
					
					if roll < winChance then
						state:ModifyStat("Happiness", 15)
						state:ModifyStat("Smarts", 5)
						state.Flags = state.Flags or {}
						state.Flags.spelling_bee_champ = true
						state:AddFeed("🐝 WINNER! You're the spelling bee champion!")
					elseif roll < (winChance * 2.5) then
						state:ModifyStat("Happiness", 8)
						state:ModifyStat("Smarts", 3)
						state:AddFeed("🐝 Made it to the final rounds! Great showing!")
					else
						state:ModifyStat("Happiness", 2)
						state:ModifyStat("Smarts", 2)
						state:AddFeed("🐝 Got out early. At least you tried!")
					end
				end,
			},
			{ text = "Watch from the audience", effects = { Happiness = 2, Smarts = 1 }, feedText = "🐝 Cheered on classmates. Safe but boring." },
			{ text = "Get stage fright", effects = { Happiness = -4 }, setFlags = { stage_fright = true }, feedText = "🐝 Froze on first word. Mortifying." },
		},
	},
	{
		id = "elem_show_and_tell",
		title = "Show and Tell",
		emoji = "🎪",
		text = "It's your turn for show and tell!",
		question = "What do you bring?",
		minAge = 5, maxAge = 8,
		baseChance = 0.4,
		cooldown = 3,
		stage = "childhood",
		ageBand = "early_childhood",
		category = "social",
		tags = { "presentation", "school", "sharing" },
		
		choices = {
			{
				text = "Your coolest toy/possession",
				effects = {},
				feedText = "Showing your treasure...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.60 then
						state:ModifyStat("Happiness", 6)
						state:AddFeed("🎪 Everyone thought it was so cool! Popular moment!")
					elseif roll < 0.85 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("🎪 Mild interest. Meh reception.")
					else
						state:ModifyStat("Happiness", -4)
						state:AddFeed("🎪 Someone said it was lame. Kids are mean.")
					end
				end,
			},
			{ text = "A pet/animal", effects = { Happiness = 8 }, setFlags = { brought_pet_to_school = true }, feedText = "🎪 Everyone went crazy! Best show and tell ever!" },
			{ text = "Forget entirely", effects = { Happiness = -5 }, feedText = "🎪 Had to make something up on the spot. Embarrassing!" },
		},
	},
	{
		id = "elem_art_class_creation",
		title = "Art Class Project",
		emoji = "🎨",
		text = "You made something in art class!",
		question = "How did your project turn out?",
		minAge = 5, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "childhood",
		ageBand = "early_childhood",
		category = "creativity",
		tags = { "art", "school", "creativity" },
		
		choices = {
			{
				text = "Put your heart into it",
				effects = {},
				feedText = "Creating your masterpiece...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 10)
						state.Flags = state.Flags or {}
						state.Flags.artistic = true
						state:AddFeed("🎨 Teacher hung it on the wall! Artistic talent!")
					elseif roll < 0.75 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🎨 Proud of what you made! Not bad at all!")
					else
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🎨 Messy but yours. Art is subjective!")
					end
				end,
			},
			{ text = "Rush through it", effects = { Happiness = 1 }, feedText = "🎨 Got it done. Quantity over quality." },
			{ text = "Get frustrated and quit", effects = { Happiness = -4 }, feedText = "🎨 Crumpled it up. Creativity is hard sometimes." },
		},
	},
	{
		id = "elem_cafeteria_drama",
		title = "Cafeteria Situation",
		emoji = "🍽️",
		text = "Something happened in the cafeteria!",
		question = "What's the lunch drama?",
		minAge = 5, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "childhood",
		ageBand = "early_childhood",
		category = "social",
		tags = { "lunch", "school", "social" },
		
		choices = {
			{ text = "Someone stole your lunch", effects = { Happiness = -4, Health = -1 }, feedText = "🍽️ Went hungry. School feels unfair today." },
			{ text = "Made a new friend at your table", effects = { Happiness = 6 }, feedText = "🍽️ Random seat assignment led to friendship!" },
			{ text = "Spilled food on yourself", effects = { Happiness = -5, Looks = -1 }, setFlags = { lunch_spill = true }, feedText = "🍽️ Walked around with stain all day. Mortifying." },
			{ text = "Found a cool snack trading partner", effects = { Happiness = 5 }, setFlags = { trading_buddy = true }, feedText = "🍽️ Best trades ever! Upgraded your lunch!" },
		},
	},
	{
		id = "elem_playground_hierarchy",
		title = "Playground Politics",
		emoji = "🛝",
		text = "There's social drama on the playground!",
		question = "What's happening at recess?",
		minAge = 5, maxAge = 10,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "childhood",
		ageBand = "early_childhood",
		category = "social",
		tags = { "recess", "playground", "social" },
		
		-- CRITICAL: Random playground outcome
		choices = {
			{
				text = "Try to join the popular game",
				effects = {},
				feedText = "Approaching the group...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.50 then
						state:ModifyStat("Happiness", 6)
						state:AddFeed("🛝 They let you play! Part of the group!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🛝 'No, we have enough players.' Rejected.")
					end
				end,
			},
			{ text = "Start your own game", effects = { Happiness = 5, Smarts = 2 }, setFlags = { natural_leader = true }, feedText = "🛝 Others joined YOUR game! Leader vibes!" },
			{ text = "Play alone", effects = { Happiness = 1 }, feedText = "🛝 Imagination doesn't need others. Solo adventures." },
			{ text = "Sit out with a friend", effects = { Happiness = 4 }, feedText = "🛝 Best conversations happen on the sidelines." },
		},
	},
	{
		id = "elem_field_trip",
		title = "School Field Trip",
		emoji = "🚌",
		text = "The class is going on a field trip!",
		question = "How does the field trip go?",
		minAge = 5, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "childhood",
		ageBand = "early_childhood",
		category = "experience",
		tags = { "field_trip", "school", "adventure" },
		
		choices = {
			{
				text = "Stay with your group",
				effects = {},
				feedText = "Exploring with classmates...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.70 then
						state:ModifyStat("Happiness", 8)
						state:ModifyStat("Smarts", 3)
						state:AddFeed("🚌 Best day ever! Learned so much and had fun!")
					else
						state:ModifyStat("Happiness", 4)
						state:ModifyStat("Smarts", 2)
						state:AddFeed("🚌 Good trip. Some boring parts but overall nice.")
					end
				end,
			},
			{ text = "Get lost/separated briefly", effects = { Happiness = -4, Smarts = 2 }, setFlags = { got_lost_field_trip = true }, feedText = "🚌 Scary few minutes but found the group. Adventure!" },
			{ text = "Get sick on the bus", effects = { Happiness = -6, Health = -2 }, feedText = "🚌 Motion sickness ruined it. Barely remember the trip." },
			{ text = "Buy the best souvenir", effects = { Happiness = 6 }, feedText = "🚌 Still treasure it years later!" },
		},
	},
	{
		id = "elem_teacher_pet",
		title = "Teacher's Favorite?",
		emoji = "📚",
		text = "Your teacher seems to really like you!",
		question = "How do you handle being teacher's pet?",
		minAge = 5, maxAge = 12,
		baseChance = 0.455,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "childhood",
		ageBand = "early_childhood",
		category = "school",
		tags = { "teacher", "favorite", "school" },
		
		choices = {
			{ text = "Embrace it", effects = { Smarts = 5, Happiness = 4 }, setFlags = { teachers_pet = true }, feedText = "📚 Extra help, special attention - winning at school!" },
			{ text = "Feel awkward about it", effects = { Happiness = 2, Smarts = 2 }, feedText = "📚 Nice but other kids notice. Mixed feelings." },
			{ text = "Distance yourself from teacher", effects = { Happiness = 1 }, feedText = "📚 Don't want to be THAT kid. Keeping it cool." },
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- MIDDLE SCHOOL (Ages 11-14)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "middle_locker_drama",
		title = "Locker Situation",
		emoji = "🔒",
		text = "Something happened with your locker!",
		question = "What's the locker crisis?",
		minAge = 11, maxAge = 14,
		baseChance = 0.555,
		cooldown = 3,
		stage = "teen",
		ageBand = "teen",
		category = "school",
		tags = { "locker", "middle_school", "problems" },
		
		choices = {
			{ text = "Forgot combination again", effects = { Happiness = -3, Smarts = -1 }, feedText = "🔒 Late to class. This is the third time this week!" },
			{ text = "Someone broke into it", effects = { Happiness = -6 }, setFlags = { locker_violated = true }, feedText = "🔒 Your stuff was messed with. Violation of trust." },
			{ text = "Decorated it and it looks great", effects = { Happiness = 5 }, feedText = "🔒 Best locker in the hall! Personal expression!" },
			{ text = "Got assigned next to your crush", effects = { Happiness = 7 }, setFlags = { near_crush = true }, feedText = "🔒 Heart pounds every time you get books. Best luck!" },
		},
	},
	-- REMOVED: middle_puberty_moment - Roblox TOS compliance
	{
		id = "middle_clique_navigation",
		title = "Middle School Social Groups",
		emoji = "👥",
		text = "Social groups are forming. Where do you fit?",
		question = "Which group do you identify with?",
		minAge = 11, maxAge = 14,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "teen",
		ageBand = "teen",
		category = "social",
		tags = { "cliques", "social", "identity" },
		
		choices = {
			{ text = "The popular kids", effects = { Happiness = 5, Looks = 2 }, setFlags = { popular_clique = true }, feedText = "👥 In with the cool crowd. Status achieved." },
			{ text = "The nerds/academics", effects = { Smarts = 5, Happiness = 3 }, setFlags = { nerd_clique = true }, feedText = "👥 Your people! Intelligence celebrated!" },
			{ text = "The artists/creatives", effects = { Happiness = 4, Smarts = 2 }, setFlags = { creative_clique = true }, feedText = "👥 Weirdos unite! Expression over conformity!" },
			{ text = "Float between groups", effects = { Happiness = 4, Smarts = 2 }, setFlags = { social_butterfly = true }, feedText = "👥 Friends everywhere, belong nowhere specific. Free agent!" },
			{ text = "Outcast", effects = { Happiness = -5, Smarts = 3 }, setFlags = { social_outcast = true }, feedText = "👥 Alone but independent. It gets better." },
		},
	},
	{
		id = "middle_first_dance",
		title = "School Dance",
		emoji = "💃",
		text = "The school dance is tonight!",
		question = "How does the dance go?",
		minAge = 11, maxAge = 14,
		baseChance = 0.555,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "teen",
		ageBand = "teen",
		category = "social",
		tags = { "dance", "social", "milestone" },
		
		-- CRITICAL: Random dance outcome
		choices = {
			{
				text = "Ask your crush to dance",
				effects = {},
				feedText = "Walking over nervously...",
				onResolve = function(state)
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random()
					local successChance = 0.35 + (looks / 200)
					
					if roll < successChance then
						state:ModifyStat("Happiness", 15)
						state.Flags = state.Flags or {}
						state.Flags.first_dance = true
						state:AddFeed("💃 They said YES! Magical slow dance moment!")
					else
						state:ModifyStat("Happiness", -6)
						state:AddFeed("💃 They said no. Awkward walk back alone.")
					end
				end,
			},
			{ text = "Dance with friends only", effects = { Happiness = 7 }, feedText = "💃 Group dancing! No pressure, all fun!" },
			{ text = "Stand by the wall", effects = { Happiness = 1, Smarts = 1 }, setFlags = { wallflower = true }, feedText = "💃 Observed everything. Social anthropology." },
			{ text = "Don't go at all", effects = { Happiness = 2 }, feedText = "💃 Stayed home. Dances are overrated anyway." },
		},
	},
	{
		id = "middle_academic_pressure",
		title = "Grades Matter Now",
		emoji = "📊",
		text = "Suddenly grades feel like they really matter!",
		question = "How do you handle academic pressure?",
		minAge = 11, maxAge = 14,
		baseChance = 0.4,
		cooldown = 3,
		stage = "teen",
		ageBand = "teen",
		category = "academics",
		tags = { "grades", "pressure", "school" },
		
		choices = {
			{
				text = "Rise to the challenge",
				effects = {},
				feedText = "Hitting the books...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					
					if roll < 0.40 + (smarts / 200) then
						state:ModifyStat("Smarts", 5)
						state:ModifyStat("Happiness", 5)
						state.Flags = state.Flags or {}
						state.Flags.honor_student = true
						state:AddFeed("📊 Honor roll! Hard work paid off!")
					elseif roll < 0.75 then
						state:ModifyStat("Smarts", 3)
						state:ModifyStat("Happiness", 2)
						state:AddFeed("📊 Solid grades. B average is respectable!")
					else
						state:ModifyStat("Smarts", 1)
						state:ModifyStat("Happiness", -2)
						state:AddFeed("📊 Struggled despite effort. Frustrating.")
					end
				end,
			},
			{ text = "Slack off", effects = { Smarts = -2, Happiness = 3 }, feedText = "📊 Grades aren't everything... right?" },
			{ text = "Get overwhelmed", effects = { Happiness = -5, Health = -2 }, setFlags = { academic_anxiety = true }, feedText = "📊 Too much pressure. Breaking down." },
		},
	},
	{
		id = "middle_sports_tryouts",
		title = "Sports Tryouts",
		emoji = "🏀",
		text = "Sports team tryouts are happening!",
		question = "Do you try out?",
		minAge = 11, maxAge = 14,
		baseChance = 0.555,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "teen",
		ageBand = "teen",
		category = "athletics",
		tags = { "sports", "tryouts", "team" },
		-- FUNCTIONALITY FIX #2: Block if already on team or chose non-sports passion!
		blockedByFlags = {
			on_sports_team = true, school_sports = true, made_sports_team = true,
			passionate_coder = true, passionate_scientist = true, passionate_gamer = true,
			non_athletic_passion = true, prefers_indoor_activities = true,
		},
		
		-- CRITICAL: Random tryout outcome
		choices = {
			{
				text = "Give it your all",
				effects = {},
				feedText = "Showing your best...",
				onResolve = function(state)
					local health = (state.Stats and state.Stats.Health) or 50
					local roll = math.random()
					local makeTeamChance = 0.25 + (health / 150)
					
					if roll < makeTeamChance then
						state:ModifyStat("Happiness", 12)
						state:ModifyStat("Health", 5)
						state.Flags = state.Flags or {}
						state.Flags.school_athlete = true
						state:AddFeed("🏀 MADE THE TEAM! You're on the roster!")
					elseif roll < (makeTeamChance * 1.8) then
						state:ModifyStat("Happiness", 4)
						state:ModifyStat("Health", 2)
						state:AddFeed("🏀 Made JV. Not varsity but still on a team!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏀 Cut. Didn't make it. Devastating.")
					end
				end,
			},
			{ text = "Don't try - not sporty", effects = { Happiness = 1 }, feedText = "🏀 Sports aren't for everyone. No shame." },
			{ text = "Manager instead of player", effects = { Happiness = 3, Smarts = 2 }, feedText = "🏀 Part of the team without the athletic pressure!" },
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- HIGH SCHOOL (Ages 14-18)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "high_freshman_year",
		title = "Freshman Experience",
		emoji = "🏫",
		text = "High school begins! Bigger pond, smaller fish.",
		question = "How do you navigate freshman year?",
		minAge = 14, maxAge = 15,
		baseChance = 0.6,
		cooldown = 4,
		oneTime = true,
		stage = "teen",
		ageBand = "teen",
		category = "milestone",
		tags = { "high_school", "freshman", "new" },
		
		choices = {
			{
				text = "Adapt quickly",
				effects = {},
				feedText = "Finding your footing...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					
					if roll < 0.50 then
						state:ModifyStat("Happiness", 8)
						state:ModifyStat("Smarts", 3)
						state:AddFeed("🏫 Thriving freshman! Made friends, good grades!")
					else
						state:ModifyStat("Happiness", 4)
						state:ModifyStat("Smarts", 2)
						state:AddFeed("🏫 Surviving freshman year. Getting the hang of it.")
					end
				end,
			},
			{ text = "Struggle with transition", effects = { Happiness = -4, Smarts = 1 }, setFlags = { tough_freshman_year = true }, feedText = "🏫 Rough year. Everything is so different and hard." },
			{ text = "Find your niche quickly", effects = { Happiness = 10, Smarts = 2 }, setFlags = { found_niche = true }, feedText = "🏫 Club, friend group, identity - sorted!" },
		},
	},
	{
		id = "high_club_leadership",
		title = "Club Leadership Opportunity",
		emoji = "📋",
		text = "You could run for a leadership position in a school club!",
		question = "Do you go for it?",
		minAge = 15, maxAge = 18,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "teen",
		ageBand = "teen",
		category = "leadership",
		tags = { "club", "leadership", "extracurricular" },
		
		-- CRITICAL: Random election outcome
		choices = {
			{
				text = "Run for president",
				effects = {},
				feedText = "Campaigning...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random()
					local winChance = 0.25 + ((smarts + looks) / 400)
					
					if roll < winChance then
						state:ModifyStat("Happiness", 12)
						state:ModifyStat("Smarts", 4)
						state.Flags = state.Flags or {}
						state.Flags.club_president = true
						state:AddFeed("📋 YOU WON! Club president! Resume gold!")
					elseif roll < (winChance * 2) then
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Smarts", 2)
						state:AddFeed("📋 Lost president but won VP. Still leadership!")
					else
						state:ModifyStat("Happiness", -3)
						state:AddFeed("📋 Lost the election. Public rejection hurts.")
					end
				end,
			},
			{ text = "Stay a regular member", effects = { Happiness = 2, Smarts = 1 }, feedText = "📋 Less responsibility, same fun. Good choice." },
			{ text = "Start your own club ($20)", effects = { Happiness = 6, Smarts = 3, Money = -20 }, setFlags = { club_founder = true }, feedText = "📋 Founded something new! Initiative recognized!", eligibility = function(state) return (state.Money or 0) >= 20, "💸 Need $20 for club startup" end },
		},
	},
	{
		id = "high_senior_year_decisions",
		title = "Senior Year Decisions",
		emoji = "🎓",
		text = "It's senior year. Big decisions about the future!",
		question = "What's your post-graduation plan?",
		minAge = 17, maxAge = 18,
		baseChance = 0.7,
		cooldown = 4,
		oneTime = true,
		stage = "teen",
		ageBand = "teen",
		category = "milestone",
		tags = { "senior_year", "future", "college" },
		
		choices = {
			{
				text = "Apply to dream colleges ($100)",
				effects = { Money = -100 },
				feedText = "Submitting applications...",
				eligibility = function(state) return (state.Money or 0) >= 100, "💸 Can't afford application fees ($100)" end,
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					local acceptChance = 0.20 + (smarts / 150)
					
					if roll < acceptChance then
						state:ModifyStat("Happiness", 15)
						state.Flags = state.Flags or {}
						state.Flags.dream_school_accepted = true
						state:AddFeed("🎓 ACCEPTED to your dream school! Future is bright!")
					elseif roll < (acceptChance * 2) then
						state:ModifyStat("Happiness", 8)
						state.Flags = state.Flags or {}
						state.Flags.college_bound = true
						state:AddFeed("🎓 Got into safety schools. Not dream but still college!")
					else
						state:ModifyStat("Happiness", -6)
						state.Flags = state.Flags or {}
						state.Flags.rejection_letters = true
						state:AddFeed("🎓 Rejection letters... Need a backup plan.")
					end
				end,
			},
			{ text = "Trade school path", effects = { Happiness = 6, Smarts = 3 }, setFlags = { trade_school_bound = true }, feedText = "🎓 Practical skills, good pay, no debt. Smart!" },
			{ text = "Gap year", effects = { Happiness = 8 }, setFlags = { taking_gap_year = true }, feedText = "🎓 Year off to figure things out. No rush." },
			{ text = "Straight to work", effects = { Happiness = 4, Money = 200 }, setFlags = { working_after_school = true }, feedText = "🎓 No more school! Real world experience starts now!" },
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- COLLEGE (Ages 18-22+)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "college_dorm_life",
		title = "Dorm Room Drama",
		emoji = "🛏️",
		text = "Living in the dorms has its challenges!",
		question = "What's the dorm situation?",
		minAge = 18, maxAge = 22,
		baseChance = 0.4,
		cooldown = 3,
		stage = "adult",
		ageBand = "young_adult",
		category = "social",
		tags = { "college", "dorm", "roommate" },
		requiresFlags = { college_bound = true },
		-- CRITICAL FIX #CS-1: Cannot live in dorms while in prison!
		blockedByFlags = { in_prison = true, incarcerated = true },
		
		choices = {
			{
				text = "Roommate issues",
				effects = {},
				feedText = "Dealing with roommate problems...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.30 then
						state:ModifyStat("Happiness", -8)
						state.Flags = state.Flags or {}
						state.Flags.roommate_from_hell = true
						state:AddFeed("🛏️ Nightmare roommate. Never sleeps, always loud.")
					elseif roll < 0.60 then
						state:ModifyStat("Happiness", -3)
						state:AddFeed("🛏️ Roommate is okay. Some conflicts but manageable.")
					else
						state:ModifyStat("Happiness", 8)
						state.Flags = state.Flags or {}
						state.Flags.great_roommate = true
						state:AddFeed("🛏️ BEST ROOMMATE! Instant best friend!")
					end
				end,
			},
			{ text = "Dorm floor bonding", effects = { Happiness = 7 }, setFlags = { floor_family = true }, feedText = "🛏️ Whole floor is like family. Late night hangs!" },
			{ 
				text = "Need a single room ($500)", 
				effects = { Happiness = 4, Money = -500 }, 
				feedText = "🛏️ Worth the extra cost. Privacy is priceless.",
				eligibility = function(state) return (state.Money or 0) >= 500, "💸 Can't afford single room ($500)" end,
			},
		},
	},
	{
		id = "college_major_declaration",
		title = "Choosing a Major",
		emoji = "📚",
		text = function(state)
			local eduData = state.EducationData or {}
			local institution = eduData.Institution or "college"
			return "Your advisor at " .. institution .. " calls you into their office. \"It's time to officially declare your major,\" they say. \"What direction do you want your life to go?\""
		end,
		question = "What kind of career path interests you?",
		minAge = 18, maxAge = 25,
		baseChance = 0.85,
		priority = "high",
		cooldown = 0,
		oneTime = true,
		stage = "adult",
		ageBand = "young_adult",
		category = "academics",
		tags = { "college", "major", "career", "education" },
		requiresFlags = { in_college = true },
		blockedByFlags = { in_prison = true, incarcerated = true, declared_major = true },
		eligibility = function(state)
			local eduData = state.EducationData or {}
			if eduData.Status ~= "enrolled" then
				return false, "Not currently enrolled"
			end
			if eduData.MajorId and eduData.MajorId ~= "undeclared" then
				return false, "Already declared a major"
			end
			local flags = state.Flags or {}
			if flags.college_bound or flags.show_enrollment_popup or flags.enrollment_program then
				return false, "Enrollment popup already handling major selection"
			end
			if eduData.EnrollmentAge and state.Age and state.Age <= (eduData.EnrollmentAge + 1) then
				return false, "Just enrolled - give enrollment popup time to complete"
			end
			return true
		end,
		
		choices = {
			{
				text = "🔬 STEM (Science, Tech, Engineering)",
				effects = { Smarts = 6 },
				setFlags = { passion_major = true, stem_degree = true, tech_educated = true, declared_major = true },
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					local flags = state.Flags or {}
					local smarts = (state.Stats and state.Stats.Smarts) or state.Smarts or 50
					local stemMajors = {
						{ id = "computer_science", name = "Computer Science", extraFlags = { cs_major = true } },
						{ id = "engineering", name = "Engineering", extraFlags = { engineering_major = true } },
						{ id = "biology", name = "Biology", extraFlags = { biology_major = true, science_educated = true, pre_med = true } },
					}
					if flags.passionate_coder or flags.tech_talent or flags.coding_interest then
						state.EducationData.Major = "Computer Science"
						state.EducationData.MajorId = "computer_science"
						flags.cs_major = true
					elseif flags.pre_med or flags.science_educated then
						state.EducationData.Major = "Biology"
						state.EducationData.MajorId = "biology"
						flags.biology_major = true
						flags.pre_med = true
					elseif smarts >= 80 then
						state.EducationData.Major = "Engineering"
						state.EducationData.MajorId = "engineering"
						flags.engineering_major = true
					else
						local pick = stemMajors[math.random(1, #stemMajors)]
						state.EducationData.Major = pick.name
						state.EducationData.MajorId = pick.id
						for k, v in pairs(pick.extraFlags) do flags[k] = v end
					end
				end,
				feedText = function(state)
					local major = (state.EducationData and state.EducationData.Major) or "a STEM field"
					return "📚 You declared " .. major .. "! Time to hit the textbooks."
				end,
			},
			{
				text = "💼 Business & Finance",
				effects = { Smarts = 4, Money = 50 },
				setFlags = { practical_major = true, business_educated = true, declared_major = true },
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					local flags = state.Flags or {}
					local bizMajors = {
						{ id = "business", name = "Business Administration", extraFlags = { business_major = true } },
						{ id = "political_science", name = "Political Science", extraFlags = { polisci_major = true, political_background = true } },
						{ id = "criminal_justice", name = "Criminal Justice", extraFlags = { cj_major = true, legal_background = true } },
					}
					if flags.political_background or flags.government_interest then
						state.EducationData.Major = "Political Science"
						state.EducationData.MajorId = "political_science"
						flags.polisci_major = true
						flags.political_background = true
					elseif flags.legal_background or flags.law_interest then
						state.EducationData.Major = "Criminal Justice"
						state.EducationData.MajorId = "criminal_justice"
						flags.cj_major = true
						flags.legal_background = true
					else
						state.EducationData.Major = "Business Administration"
						state.EducationData.MajorId = "business"
						flags.business_major = true
					end
				end,
				feedText = function(state)
					local major = (state.EducationData and state.EducationData.Major) or "Business"
					return "📚 You declared " .. major .. "! Smart career move."
				end,
			},
			{
				text = "🩺 Healthcare & Medicine",
				effects = { Smarts = 5, Health = 3 },
				setFlags = { passion_major = true, medical_training = true, declared_major = true },
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					local flags = state.Flags or {}
					local smarts = (state.Stats and state.Stats.Smarts) or state.Smarts or 50
					if smarts >= 75 then
						state.EducationData.Major = "Biology"
						state.EducationData.MajorId = "biology"
						flags.biology_major = true
						flags.science_educated = true
						flags.pre_med = true
					else
						state.EducationData.Major = "Nursing"
						state.EducationData.MajorId = "nursing"
						flags.nursing_major = true
					end
				end,
				feedText = function(state)
					local major = (state.EducationData and state.EducationData.Major) or "Healthcare"
					return "📚 You declared " .. major .. "! Saving lives starts here."
				end,
			},
			{
				text = "🎨 Arts, Media & Humanities",
				effects = { Happiness = 6, Smarts = 3 },
				setFlags = { passion_major = true, creative_education = true, declared_major = true },
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					local flags = state.Flags or {}
					local artsMajors = {
						{ id = "art", name = "Fine Arts", extraFlags = { art_major = true } },
						{ id = "communications", name = "Communications", extraFlags = { communications_major = true, media_savvy = true } },
						{ id = "education", name = "Education", extraFlags = { education_major = true, teaching_background = true } },
						{ id = "psychology", name = "Psychology", extraFlags = { psychology_major = true, social_science = true } },
					}
					if flags.creative_talent or flags.art_interest or flags.artistic then
						state.EducationData.Major = "Fine Arts"
						state.EducationData.MajorId = "art"
						flags.art_major = true
					elseif flags.media_savvy or flags.social_media_famous or flags.content_creator then
						state.EducationData.Major = "Communications"
						state.EducationData.MajorId = "communications"
						flags.communications_major = true
						flags.media_savvy = true
					elseif flags.teaching_background or flags.mentor then
						state.EducationData.Major = "Education"
						state.EducationData.MajorId = "education"
						flags.education_major = true
						flags.teaching_background = true
					else
						local pick = artsMajors[math.random(1, #artsMajors)]
						state.EducationData.Major = pick.name
						state.EducationData.MajorId = pick.id
						for k, v in pairs(pick.extraFlags) do flags[k] = v end
					end
				end,
				feedText = function(state)
					local major = (state.EducationData and state.EducationData.Major) or "the arts"
					return "📚 You declared " .. major .. "! Following your passion."
				end,
			},
			{
				text = "🤷 Stay Undeclared for now",
				effects = { Happiness = 2, Smarts = 2 },
				setFlags = { declared_major = true },
				feedText = "📚 Still exploring your options. You'll figure it out eventually!",
				onResolve = function(state)
					state.EducationData = state.EducationData or {}
					state.EducationData.Major = "Undeclared"
					state.EducationData.MajorId = "undeclared"
				end,
			},
		},
	},
	{
		id = "college_party_scene",
		title = "College Party",
		emoji = "🎉",
		text = "Big party happening this weekend!",
		question = "Do you go?",
		minAge = 18, maxAge = 24,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "adult",
		ageBand = "young_adult",
		category = "social",
		tags = { "party", "college", "social" },
		-- CRITICAL FIX #10: College parties require being in college!
		blockedByFlags = { in_prison = true, incarcerated = true },
		
		eligibility = function(state)
			local flags = state.Flags or {}
			-- Must be in college to attend college parties
			if flags.college_bound or flags.in_college or flags.college_student or flags.enrolled_college then
				return true
			end
			-- Check for university enrollment through education data
			if state.EducationData and state.EducationData.enrolledUniversity then
				return true
			end
			return false, "Need to be in college for college parties"
		end,
		
		-- CRITICAL: Random party outcome
		choices = {
			{
				text = "Party hard",
				effects = {},
				feedText = "Letting loose...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.50 then
						state:ModifyStat("Happiness", 10)
						state:AddFeed("🎉 LEGENDARY night! Made memories for life!")
					elseif roll < 0.75 then
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Health", -2)
						state:AddFeed("🎉 Fun night but rough morning. Worth it?")
					else
						state:ModifyStat("Happiness", -5)
						state:ModifyStat("Health", -5)
						state.Flags = state.Flags or {}
						state.Flags.party_disaster = true
						state:AddFeed("🎉 Things went wrong. Regrets. Embarrassment.")
					end
				end,
			},
			{ text = "Stay home and study", effects = { Smarts = 3, Happiness = 1 }, feedText = "🎉 FOMO but grades are better for it." },
			{ text = "Show face then leave early", effects = { Happiness = 4 }, feedText = "🎉 Best of both worlds. Social but responsible." },
		},
	},
	{
		id = "college_all_nighter",
		title = "All-Nighter",
		emoji = "☕",
		text = "Major exam tomorrow and you haven't studied enough!",
		question = "How do you handle crunch time?",
		minAge = 18, maxAge = 25,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "adult",
		ageBand = "young_adult",
		category = "academics",
		tags = { "studying", "exam", "college" },
		-- CRITICAL FIX #11: All-nighter studying requires being in college!
		blockedByFlags = { in_prison = true, incarcerated = true },
		
		eligibility = function(state)
			local flags = state.Flags or {}
			-- Must be in college for exam all-nighters
			if flags.college_bound or flags.in_college or flags.college_student or flags.enrolled_college then
				return true
			end
			-- Check for university enrollment through education data
			if state.EducationData and state.EducationData.enrolledUniversity then
				return true
			end
			return false, "Need to be in college for exam all-nighters"
		end,
		
		-- CRITICAL: Random exam outcome after all-nighter
		choices = {
			{
				text = "Pull an all-nighter",
				effects = { Health = -3 },
				feedText = "Coffee and textbooks...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					
					if roll < 0.35 + (smarts / 200) then
						state:ModifyStat("Smarts", 3)
						state:ModifyStat("Happiness", 5)
						state:AddFeed("☕ It worked! Passed the exam! Exhausted but relieved!")
					elseif roll < 0.70 then
						state:ModifyStat("Smarts", 1)
						state:AddFeed("☕ Barely passed. Sleep deprivation didn't help.")
					else
						state:ModifyStat("Happiness", -6)
						state.Flags = state.Flags or {}
						state.Flags.failed_exam = true
						state:AddFeed("☕ Fell asleep during exam. Failed. Disaster.")
					end
				end,
			},
			{ text = "Accept your fate", effects = { Happiness = -2, Smarts = 1 }, feedText = "☕ Took the L. Some battles aren't worth fighting." },
			{ text = "Study group panic session", effects = { Smarts = 2, Happiness = 3 }, feedText = "☕ Misery loves company. Survived together!" },
		},
	},
	{
		id = "college_internship_hunt",
		title = "Internship Search",
		emoji = "💼",
		text = "Time to get some real-world experience!",
		question = "How does the internship search go?",
		minAge = 19, maxAge = 24,
		baseChance = 0.555,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = "adult",
		ageBand = "young_adult",
		category = "career",
		tags = { "internship", "college", "career" },
		
		-- CRITICAL FIX #12: Internship hunt requires being in college!
		blockedByFlags = { in_prison = true, incarcerated = true },
		
		eligibility = function(state)
			local flags = state.Flags or {}
			-- Must be in college for internship hunting
			if flags.college_bound or flags.in_college or flags.college_student or flags.enrolled_college then
				return true
			end
			-- Check for university enrollment through education data
			if state.EducationData and state.EducationData.enrolledUniversity then
				return true
			end
			return false, "Need to be in college for internship search"
		end,
		
		-- CRITICAL: Random internship outcome
		choices = {
			{
				text = "Apply to top companies",
				effects = {},
				feedText = "Submitting applications...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					local acceptChance = 0.15 + (smarts / 150)
					
					if roll < acceptChance then
						state:ModifyStat("Happiness", 15)
						state.Money = (state.Money or 0) + 1000
						state.Flags = state.Flags or {}
						state.Flags.prestigious_internship = true
						state:AddFeed("💼 GOT IT! Prestigious paid internship! Career launchpad!")
					elseif roll < (acceptChance * 2.5) then
						state:ModifyStat("Happiness", 8)
						state.Money = (state.Money or 0) + 300
						state:AddFeed("💼 Got an internship! Not dream company but experience!")
					else
						state:ModifyStat("Happiness", -4)
						state:AddFeed("💼 Rejections everywhere. Maybe next semester.")
					end
				end,
			},
			{ text = "Take unpaid for experience", effects = { Happiness = 4, Smarts = 3 }, feedText = "💼 Experience over money. Building resume." },
			{ text = "Focus on academics instead", effects = { Smarts = 3 }, feedText = "💼 Grades first. Internships can wait." },
		},
	},
	{
		-- DISABLED: Milestones.lua "college_graduation" is the canonical version.
		-- This duplicate was firing instead and leaving EducationData stuck as "enrolled"
		-- because it never set Status="completed" or cleared enrollment flags.
		id = "college_graduation_simple",
		title = "College Graduation",
		emoji = "🎓",
		text = "You made it! Graduation day!",
		question = "How does graduation feel?",
		minAge = 21, maxAge = 26,
		oneTime = true,
		category = "milestone",
		eligibility = function(state)
			return false, "Use Milestones college_graduation instead"
		end,
		choices = {
			{ text = "Celebrate", effects = { Happiness = 5 }, feedText = "🎓 You graduated!" },
		},
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- SCHOOL MATTERS: Deep school events that AFFECT YOUR FUTURE
	-- GPA tracking, college applications, academic probation, honor roll
	-- These events take time and have lasting consequences
	-- ═══════════════════════════════════════════════════════════════════════════════

	-- ══════════════════════════════════════════════════════════════════════════════
	-- ACADEMIC PERFORMANCE CHAIN: Study habits -> Exam -> Report Card -> Consequences
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "school_semester_study",
		title = "📚 Semester Grind",
		emoji = "📚",
		textVariants = {
			"Midterms are coming up! You've got a choice - study hard or wing it. Your grades this semester will affect everything.",
			"The semester is heating up. Assignments piling up, tests on the horizon. How much effort are you putting in?",
			"Your parents are asking about your grades. Teachers are watching. This semester MATTERS for your future.",
			"Finals are approaching! The whole semester comes down to the next few weeks. What kind of student are you?",
		},
		text = "The semester is in full swing. Your study habits now will determine your grades, and your grades determine your FUTURE.",
		question = "📚 How are you approaching this semester?",
		minAge = 14, maxAge = 22,
		baseChance = 0.45,
		cooldown = 2,
		stage = "childhood",
		ageBand = "any",
		category = "academics",
		tags = { "school", "grades", "studying", "future" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		eligibility = function(state)
			local age = state.Age or 0
			return age >= 14 and age <= 22 and not (state.Flags or {}).dropped_out
		end,
		choices = {
			{
				text = "📖 Study hard every day - this matters!",
				effects = {},
				feedText = "Grinding through textbooks...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.study_effort = "high"
					state.Flags.study_streak = (state.Flags.study_streak or 0) + 1
					
					-- Schedule exam event
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["semester"] = {
						eventId = "school_exam_results",
						targetAge = state.Age or 0,
						cliffhangerMessage = "📚 Studying hard! Exams coming up...",
						scheduledAt = state.Age,
					}
					state.Flags.has_pending_story = true
					
					state:ModifyStat("Smarts", 8)
					state:ModifyStat("Happiness", -3) -- Studying isn't always fun
					state:AddFeed("📖 Late nights, flash cards, study groups. No social life but you're LEARNING. This will pay off!")
				end,
			},
			{
				text = "🤷 Do the bare minimum",
				effects = {},
				feedText = "Coasting through...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.study_effort = "low"
					state.Flags.study_streak = 0
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["semester"] = {
						eventId = "school_exam_results",
						targetAge = state.Age or 0,
						scheduledAt = state.Age,
					}
					state.Flags.has_pending_story = true
					
					state:ModifyStat("Smarts", 2)
					state:ModifyStat("Happiness", 5) -- More free time
					state:AddFeed("🤷 Doing the minimum. Netflix, hanging out, maybe glancing at notes the night before. YOLO.")
				end,
			},
			{
				text = "🎉 Skip classes and party!",
				effects = {},
				feedText = "Living your best life... or worst?",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.study_effort = "none"
					state.Flags.study_streak = 0
					state.Flags.skipping_classes = true
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["semester"] = {
						eventId = "school_exam_results",
						targetAge = state.Age or 0,
						scheduledAt = state.Age,
					}
					state.Flags.has_pending_story = true
					
					state:ModifyStat("Happiness", 10)
					state:ModifyStat("Smarts", -3)
					state:AddFeed("🎉 School? What school? Been partying, socializing, living it up! Grades? We'll worry about those later...")
				end,
			},
			{
				text = "🤝 Get a tutor to help ($200)",
				effects = {},
				feedText = "Getting extra help...",
				eligibility = function(state)
					local age = state.Age or 0
					if age < 18 then return true end -- Parents pay for minors
					return (state.Money or 0) >= 200, "💸 Need $200 for tutoring"
				end,
				onResolve = function(state)
					if (state.Age or 0) >= 18 then
						state.Money = math.max(0, (state.Money or 0) - 200)
					end
					state.Flags = state.Flags or {}
					state.Flags.study_effort = "tutored"
					state.Flags.has_tutor = true
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["semester"] = {
						eventId = "school_exam_results",
						targetAge = state.Age or 0,
						scheduledAt = state.Age,
					}
					state.Flags.has_pending_story = true
					
					state:ModifyStat("Smarts", 10)
					state:AddFeed("🤝 Got a tutor! They're really good at explaining things. Feeling much more confident about exams!")
				end,
			},
		},
	},

	-- EXAM RESULTS - Based on study effort
	{
		id = "school_exam_results",
		title = "📝 Exam Results Are In!",
		emoji = "📝",
		text = function(state)
			local effort = (state.Flags and state.Flags.study_effort) or "low"
			if effort == "high" or effort == "tutored" then
				return "Your teacher hands back the exams. Your hands are shaking as you flip the paper over..."
			elseif effort == "none" then
				return "Exam results are posted. You almost don't want to look. You already know this isn't going to be pretty..."
			else
				return "Exam results are back. Time to face the music. How bad (or good) can it be?"
			end
		end,
		question = "📝 How did you do?",
		category = "academics",
		weight = 25,
		baseChance = 0.99,
		minAge = 14,
		storyArcId = "semester",
		storyArcStep = 2,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true, dropped_out = true },
		choices = function(state)
			local effort = (state.Flags and state.Flags.study_effort) or "low"
			local smarts = (state.Stats and state.Stats.Smarts) or 50
			local streak = (state.Flags and state.Flags.study_streak) or 0
			
			-- Calculate grade based on effort + smarts
			local gradeRoll = math.random(1, 100)
			local baseChance = 0
			if effort == "high" then baseChance = 70
			elseif effort == "tutored" then baseChance = 75
			elseif effort == "low" then baseChance = 35
			else baseChance = 10 end -- none
			
			baseChance = baseChance + (smarts / 5) + (streak * 5)
			
			local grade, gpa
			if gradeRoll <= baseChance * 0.3 then
				grade = "A+"
				gpa = 4.0
			elseif gradeRoll <= baseChance * 0.6 then
				grade = "A"
				gpa = 3.8
			elseif gradeRoll <= baseChance * 0.8 then
				grade = "B"
				gpa = 3.0
			elseif gradeRoll <= baseChance then
				grade = "C"
				gpa = 2.0
			elseif gradeRoll <= baseChance + 15 then
				grade = "D"
				gpa = 1.0
			else
				grade = "F"
				gpa = 0.0
			end
			
			return {
				{
					text = "📊 See the full report card",
					effects = {},
					feedText = "Opening the envelope...",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						s.Flags.last_grade = grade
						s.Flags.current_gpa = gpa
						s.Flags.study_effort = nil
						
						-- Track cumulative GPA
						local totalGPA = s.Flags.cumulative_gpa or 2.5
						s.Flags.cumulative_gpa = (totalGPA + gpa) / 2
						
						if gpa >= 3.5 then
							s:ModifyStat("Happiness", 15)
							s:ModifyStat("Smarts", 5)
							s.Flags.honor_roll = true
							s.Flags.academic_probation = nil
							s:AddFeed("📝 GRADE: " .. grade .. "! GPA: " .. string.format("%.1f", gpa) .. "! HONOR ROLL! Your hard work paid off BIG TIME!")
						elseif gpa >= 2.5 then
							s:ModifyStat("Happiness", 5)
							s:ModifyStat("Smarts", 2)
							s:AddFeed("📝 GRADE: " .. grade .. ". GPA: " .. string.format("%.1f", gpa) .. ". Solid performance! Room for improvement but not bad!")
						elseif gpa >= 1.0 then
							s:ModifyStat("Happiness", -8)
							s.Flags.academic_warning = true
							s:AddFeed("📝 GRADE: " .. grade .. "... GPA: " .. string.format("%.1f", gpa) .. ". Not great. Parents are disappointed. Teacher wants to 'talk.'")
						else
							s:ModifyStat("Happiness", -15)
							s.Flags.academic_probation = true
							s.Flags.honor_roll = nil
							s:AddFeed("📝 GRADE: F. GPA: 0.0. FAILING! Academic probation! Parents are FURIOUS. This affects your entire future!")
						end
						
						-- Schedule consequences
						s.PendingStoryArcs = s.PendingStoryArcs or {}
						s.PendingStoryArcs["semester"] = {
							eventId = "school_grade_consequences",
							targetAge = s.Age or 0,
							scheduledAt = s.Age,
						}
						s.Flags.has_pending_story = true
					end,
				},
			}
		end,
	},

	-- GRADE CONSEQUENCES - What happens because of your grades
	{
		id = "school_grade_consequences",
		title = "📊 Grade Consequences",
		emoji = "📊",
		text = function(state)
			local gpa = (state.Flags and state.Flags.current_gpa) or 2.0
			local grade = (state.Flags and state.Flags.last_grade) or "C"
			
			if gpa >= 3.5 then
				return "Your excellent grades have opened doors! Scholarship offers, special programs, and your parents couldn't be prouder. Colleges are going to LOVE your transcript!"
			elseif gpa >= 2.5 then
				return "Your grades are decent. Not scholarship material but you're passing comfortably. Keep it up and you'll get into a good college."
			elseif gpa >= 1.0 then
				return "Your grades are concerning. The school counselor wants to meet. Your parents got a call. There might be consequences if this doesn't improve."
			else
				return "EMERGENCY MEETING. The principal, your parents, and a counselor are all in the room. Your grades are so bad that there are serious consequences on the table."
			end
		end,
		question = "📊 What happens now?",
		category = "academics",
		weight = 25,
		baseChance = 0.99,
		minAge = 14,
		isMilestone = true,
		storyArcId = "semester",
		storyArcStep = 3,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true },
		choices = function(state)
			local gpa = (state.Flags and state.Flags.current_gpa) or 2.0
			
			if gpa >= 3.5 then
				return {
					{
						text = "🏆 Accept the scholarship offer!",
						effects = { Happiness = 20, Smarts = 5 },
						feedText = "Full ride!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.scholarship = true
							s.Flags.academic_star = true
							s.Flags.college_fund = (s.Flags.college_fund or 0) + 20000
							if s.PendingStoryArcs then s.PendingStoryArcs["semester"] = nil end
							s:AddFeed("🏆 SCHOLARSHIP WON! Your grades earned you $20,000 for college! Hard work PAYS OFF! Your future is BRIGHT!")
						end,
					},
					{
						text = "📚 Join the honors program",
						effects = { Happiness = 10, Smarts = 8 },
						feedText = "Leveling up academically!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.honors_program = true
							s.Flags.advanced_student = true
							if s.PendingStoryArcs then s.PendingStoryArcs["semester"] = nil end
							s:AddFeed("📚 Accepted into the HONORS PROGRAM! Harder classes but better college prospects! This MATTERS for your career!")
						end,
					},
				}
			elseif gpa >= 2.5 then
				return {
					{
						text = "💪 Commit to doing even better next time",
						effects = { Smarts = 3, Happiness = 3 },
						feedText = "Motivated to improve!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.motivated_student = true
							if s.PendingStoryArcs then s.PendingStoryArcs["semester"] = nil end
							s:AddFeed("💪 Setting higher goals for next semester! You can do better and you KNOW it!")
						end,
					},
					{
						text = "🤷 Good enough - focus on other things",
						effects = { Happiness = 5 },
						feedText = "Balanced approach to life.",
						onResolve = function(s)
							if s.PendingStoryArcs then s.PendingStoryArcs["semester"] = nil end
							s:AddFeed("🤷 Grades are fine. Life is about more than school. Balance is key!")
						end,
					},
				}
			elseif gpa >= 1.0 then
				return {
					{
						text = "😰 Promise to study harder - mean it this time!",
						effects = { Happiness = -5, Smarts = 2 },
						feedText = "Making promises...",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.on_academic_warning = true
							if s.PendingStoryArcs then s.PendingStoryArcs["semester"] = nil end
							s:AddFeed("😰 Promised everyone you'll do better. The pressure is ON. One more bad semester and there are real consequences.")
						end,
					},
					{
						text = "😤 Blame the teacher - it's not my fault!",
						effects = { Happiness = -3 },
						feedText = "Deflecting responsibility...",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.blames_others = true
							if s.PendingStoryArcs then s.PendingStoryArcs["semester"] = nil end
							s:AddFeed("😤 'The teacher hates me!' Nobody's buying it. Blaming others won't fix your grades.")
						end,
					},
				}
			else
				return {
					{
						text = "😭 Beg for another chance - you'll change!",
						effects = { Happiness = -10 },
						feedText = "Begging...",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							local roll = math.random(1, 100)
							if roll <= 60 then
								s.Flags.academic_probation = true
								s.Flags.last_chance = true
								s:AddFeed("😭 They're giving you ONE MORE CHANCE. Academic probation. If grades don't improve, you're out.")
							else
								s.Flags.expelled = true
								s.Flags.dropped_out = true
								s:AddFeed("😭 Too late. You've been EXPELLED. No more school. Your future career options just got significantly limited.")
							end
							if s.PendingStoryArcs then s.PendingStoryArcs["semester"] = nil end
						end,
					},
					{
						text = "💀 Drop out - school isn't for everyone",
						effects = { Happiness = 5 },
						feedText = "Making a big decision...",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.dropped_out = true
							s.Flags.no_diploma = true
							if s.PendingStoryArcs then s.PendingStoryArcs["semester"] = nil end
							s:AddFeed("💀 Dropped out of school. Some of the most successful people didn't finish school... but most DID. Career options are limited now.")
						end,
					},
				}
			end
		end,
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- JOB PERFORMANCE CHAIN: Work -> Review -> Promotion/Firing
	-- Multi-step career events that MATTER for progression
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "job_performance_period",
		title = "💼 Work Performance Review Coming",
		emoji = "💼",
		textVariants = {
			"Your annual performance review is coming up. Your boss has been watching you closely.",
			"Review season! How you've been performing will determine your raise, promotion, or... termination.",
			"Your manager scheduled your performance review. The way they said it made you nervous.",
			"Co-workers are buzzing about performance reviews. Some are confident. Some are terrified.",
		},
		text = "Performance review season is approaching. Your work habits and attitude will be evaluated. This determines raises, promotions, and whether you keep your job.",
		question = "💼 How have you been performing at work?",
		minAge = 18, maxAge = 65,
		baseChance = 0.35,
		cooldown = 3,
		stage = "adult",
		ageBand = "any",
		category = "career",
		tags = { "job", "performance", "career", "review" },
		blockedByFlags = { in_prison = true },
		eligibility = function(state)
			return state.CurrentJob ~= nil or (state.Flags and state.Flags.employed)
		end,
		choices = {
			{
				text = "⭐ I've been going above and beyond!",
				effects = {},
				feedText = "Working hard...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.work_effort = "exceptional"
					state.Flags.overtime_worked = true
					state:ModifyStat("Health", -3) -- Overwork
					state:ModifyStat("Smarts", 3)
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["performance"] = {
						eventId = "job_performance_review",
						targetAge = state.Age or 0,
						cliffhangerMessage = "💼 Your hard work is about to be evaluated...",
						scheduledAt = state.Age,
					}
					state.Flags.has_pending_story = true
					state:AddFeed("⭐ First in, last out. Taking on extra projects. Volunteering for everything. Your boss has noticed!")
				end,
			},
			{
				text = "👍 Solid work - meeting expectations",
				effects = {},
				feedText = "Steady performance...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.work_effort = "good"
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["performance"] = {
						eventId = "job_performance_review",
						targetAge = state.Age or 0,
						scheduledAt = state.Age,
					}
					state.Flags.has_pending_story = true
					state:AddFeed("👍 Doing your job well. No complaints. No fireworks either. Steady and reliable.")
				end,
			},
			{
				text = "😴 Been slacking honestly...",
				effects = {},
				feedText = "Half-assing it...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.work_effort = "poor"
					state.Flags.slacking_at_work = true
					state:ModifyStat("Happiness", 3)
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["performance"] = {
						eventId = "job_performance_review",
						targetAge = state.Age or 0,
						scheduledAt = state.Age,
					}
					state.Flags.has_pending_story = true
					state:AddFeed("😴 Late starts, long lunches, browsing your phone. Work isn't exactly your priority right now.")
				end,
			},
			{
				text = "🏥 Been dealing with personal issues",
				effects = { Happiness = -5 },
				feedText = "Struggling...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.work_effort = "struggling"
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["performance"] = {
						eventId = "job_performance_review",
						targetAge = state.Age or 0,
						scheduledAt = state.Age,
					}
					state.Flags.has_pending_story = true
					state:AddFeed("🏥 Life has been rough and it's affecting your work. Trying to hold it together.")
				end,
			},
		},
	},

	-- JOB PERFORMANCE REVIEW - Consequences based on effort
	{
		id = "job_performance_review",
		title = "💼 Performance Review!",
		emoji = "💼",
		text = function(state)
			local effort = (state.Flags and state.Flags.work_effort) or "good"
			if effort == "exceptional" then
				return "Your boss calls you into the office with a BIG smile. 'Have a seat. I've been reviewing your performance and I have to say... I'm VERY impressed.'"
			elseif effort == "good" then
				return "Your boss calls you in for the review. They look through their notes. 'Overall, solid performance this year. Let's talk about your future here.'"
			elseif effort == "poor" then
				return "Your boss doesn't look happy. 'Close the door. We need to talk about your performance. I've been getting complaints.'"
			else
				return "Your boss is understanding but professional. 'I know you've had a tough year. Let's talk about where things stand and what we can do going forward.'"
			end
		end,
		question = "💼 What's the verdict on your performance?",
		category = "career",
		weight = 25,
		baseChance = 0.99,
		minAge = 18,
		isMilestone = true,
		storyArcId = "performance",
		storyArcStep = 2,
		storyArcTotal = 2,
		eligibility = function(state)
			return state.CurrentJob ~= nil or (state.Flags and state.Flags.employed)
		end,
		choices = function(state)
			local effort = (state.Flags and state.Flags.work_effort) or "good"
			local smarts = (state.Stats and state.Stats.Smarts) or 50
			
			if effort == "exceptional" then
				local raise = math.random(5, 15) -- 5-15% raise
				local currentSalary = (state.CurrentJob and state.CurrentJob.salary) or 30000
				local raiseAmount = math.floor(currentSalary * raise / 100)
				
				return {
					{
						text = "🎉 Accept the PROMOTION!",
						effects = { Happiness = 25 },
						feedText = "PROMOTED!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.work_effort = nil
							s.Flags.promoted = true
							s.Flags.promotions = (s.Flags.promotions or 0) + 1
							if s.CurrentJob then
								s.CurrentJob.salary = (s.CurrentJob.salary or 30000) + raiseAmount
								s.CurrentJob.level = (s.CurrentJob.level or 1) + 1
							end
							if s.PendingStoryArcs then s.PendingStoryArcs["performance"] = nil end
							s:AddFeed(string.format("🎉 PROMOTED! %d%% raise! Salary increased by $%d! Your hard work paid off BIG TIME!", raise, raiseAmount))
						end,
					},
					{
						text = "💰 Negotiate for an even bigger raise",
						effects = {},
						feedText = "Pushing for more...",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.work_effort = nil
							local roll = math.random(1, 100)
							if roll <= 50 then
								local bigRaise = raiseAmount * 1.5
								if s.CurrentJob then
									s.CurrentJob.salary = (s.CurrentJob.salary or 30000) + math.floor(bigRaise)
								end
								s:ModifyStat("Happiness", 20)
								s:AddFeed(string.format("💰 You negotiated a BIGGER raise! $%d increase! Knowing your worth pays off!", math.floor(bigRaise)))
							else
								if s.CurrentJob then
									s.CurrentJob.salary = (s.CurrentJob.salary or 30000) + raiseAmount
								end
								s:ModifyStat("Happiness", 10)
								s:AddFeed("💰 They stuck with the original offer. Still a good raise though!")
							end
							if s.PendingStoryArcs then s.PendingStoryArcs["performance"] = nil end
						end,
					},
				}
			elseif effort == "good" then
				return {
					{
						text = "👍 Accept the small raise",
						effects = { Happiness = 8 },
						feedText = "Steady progress!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.work_effort = nil
							local raise = math.random(2, 5)
							local currentSalary = (s.CurrentJob and s.CurrentJob.salary) or 30000
							local raiseAmount = math.floor(currentSalary * raise / 100)
							if s.CurrentJob then
								s.CurrentJob.salary = (s.CurrentJob.salary or 30000) + raiseAmount
							end
							if s.PendingStoryArcs then s.PendingStoryArcs["performance"] = nil end
							s:AddFeed(string.format("👍 Meets expectations! %d%% raise ($%d). Not a promotion but solid. Keep improving!", raise, raiseAmount))
						end,
					},
					{
						text = "📈 Ask what you need to do for a promotion",
						effects = { Smarts = 3 },
						feedText = "Career planning!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.work_effort = nil
							s.Flags.promotion_path_known = true
							s:ModifyStat("Happiness", 5)
							if s.PendingStoryArcs then s.PendingStoryArcs["performance"] = nil end
							s:AddFeed("📈 Your boss laid out a clear path to promotion. Now you know exactly what to do. Motivation level: HIGH!")
						end,
					},
				}
			elseif effort == "poor" then
				return {
					{
						text = "😰 Promise to improve",
						effects = { Happiness = -10 },
						feedText = "On thin ice...",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.work_effort = nil
							s.Flags.performance_warning = true
							s.Flags.on_thin_ice = true
							if s.PendingStoryArcs then s.PendingStoryArcs["performance"] = nil end
							s:AddFeed("😰 Written warning! You're on a Performance Improvement Plan. One more bad review and you're FIRED. Wake up call!")
						end,
					},
					{
						text = "😤 'This job sucks anyway!' - Quit!",
						effects = { Happiness = 5 },
						feedText = "Walking out!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.work_effort = nil
							s.CurrentJob = nil
							s.Flags.employed = nil
							s.Flags.has_job = nil
							s.Flags.quit_job = true
							if s.PendingStoryArcs then s.PendingStoryArcs["performance"] = nil end
							s:AddFeed("😤 You QUIT! Dramatically! Felt good for about 5 minutes. Now you need a new job. Rent is due soon...")
						end,
					},
				}
			else -- struggling
				return {
					{
						text = "🙏 Explain the situation - ask for understanding",
						effects = {},
						feedText = "Being honest...",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.work_effort = nil
							local roll = math.random(1, 100)
							if roll <= 65 then
								s:ModifyStat("Happiness", 5)
								s:AddFeed("🙏 Your boss was understanding! They're giving you some flexibility while you sort things out. Good company.")
							else
								s:ModifyStat("Happiness", -5)
								s.Flags.performance_warning = true
								s:AddFeed("🙏 Your boss was sympathetic but still gave you a warning. 'We all have problems but the work still needs to get done.'")
							end
							if s.PendingStoryArcs then s.PendingStoryArcs["performance"] = nil end
						end,
					},
					{
						text = "💪 Commit to turning it around",
						effects = { Happiness = -3, Smarts = 3 },
						feedText = "Getting back on track!",
						onResolve = function(s)
							s.Flags = s.Flags or {}
							s.Flags.work_effort = nil
							s.Flags.comeback_worker = true
							if s.PendingStoryArcs then s.PendingStoryArcs["performance"] = nil end
							s:AddFeed("💪 You committed to doing better. Your boss respects the determination. Time to prove yourself!")
						end,
					},
				}
			end
		end,
	},

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- COLLEGE APPLICATION - Grades affect which colleges accept you
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "college_application_season",
		title = "🎓 College Application Season!",
		emoji = "🎓",
		textVariants = {
			"College application season is here! Your grades, extracurriculars, and essays will determine where you get in.",
			"Time to apply to colleges! Where you go affects your ENTIRE career trajectory.",
			"Everyone's stressing about college apps. Your GPA, test scores, and activities matter NOW more than ever.",
		},
		text = "College application season! Your academic record determines which schools will accept you. Where you go shapes your career!",
		question = "🎓 Where are you applying?",
		minAge = 17, maxAge = 19,
		baseChance = 0.65,
		cooldown = 3,
		oneTime = true,
		stage = "teen",
		ageBand = "teen",
		category = "milestone",
		tags = { "college", "application", "future", "education" },
		blockedByFlags = { in_prison = true, dropped_out = true, expelled = true },
		eligibility = function(state)
			return not (state.Flags or {}).dropped_out and not (state.Flags or {}).expelled
		end,
		choices = function(state)
			local gpa = (state.Flags and state.Flags.cumulative_gpa) or 2.5
			local smarts = (state.Stats and state.Stats.Smarts) or 50
			local hasScholarship = (state.Flags or {}).scholarship
			local hasHonors = (state.Flags or {}).honor_roll or (state.Flags or {}).honors_program
			
			local choices = {}
			
			-- Elite university (requires high GPA)
			if gpa >= 3.5 or hasHonors then
				table.insert(choices, {
					text = "🏛️ Apply to elite university (needs 3.5+ GPA)",
					effects = {},
					feedText = "Shooting for the stars!",
					onResolve = function(s)
						s.Flags = s.Flags or {}
						local acceptChance = 30 + (gpa * 10) + (smarts / 5) + (hasScholarship and 15 or 0)
						local roll = math.random(1, 100)
						if roll <= acceptChance then
							s.Flags.college_bound = true
							s.Flags.elite_university = true
							s.Flags.college_tier = "elite"
							s:ModifyStat("Happiness", 25)
							s:AddFeed("🏛️ ACCEPTED to an ELITE university! Your hard work in school PAID OFF! Career prospects are AMAZING!")
						else
							s:ModifyStat("Happiness", -10)
							s.Flags.college_rejection = true
							s:AddFeed("🏛️ Rejected from the elite school... Devastating. But there are other options!")
						end
					end,
				})
			end
			
			-- Good university (moderate GPA)
			table.insert(choices, {
				text = "🎓 Apply to a good state university",
				effects = {},
				feedText = "Solid choice!",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					local acceptChance = 50 + (gpa * 8) + (smarts / 8)
					local roll = math.random(1, 100)
					if roll <= acceptChance then
						s.Flags.college_bound = true
						s.Flags.state_university = true
						s.Flags.college_tier = "good"
						s:ModifyStat("Happiness", 15)
						s:AddFeed("🎓 ACCEPTED to state university! Good school, good future! Grades mattered!")
					else
						s:ModifyStat("Happiness", -8)
						s:AddFeed("🎓 Didn't get in... Your grades weren't strong enough. Maybe community college?")
					end
				end,
			})
			
			-- Community college (anyone)
			table.insert(choices, {
				text = "📚 Community college - affordable and practical",
				effects = {},
				feedText = "Smart financial choice!",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.college_bound = true
					s.Flags.community_college = true
					s.Flags.college_tier = "community"
					s:ModifyStat("Happiness", 8)
					s:AddFeed("📚 Enrolled in community college! Save money, get an education. Can transfer to a 4-year school later!")
				end,
			})
			
			-- Skip college
			table.insert(choices, {
				text = "🔨 Skip college - enter the workforce",
				effects = { Happiness = 3 },
				feedText = "Different path!",
				onResolve = function(s)
					s.Flags = s.Flags or {}
					s.Flags.no_college = true
					s.Flags.early_career = true
					s:AddFeed("🔨 Skipping college! Many successful people didn't go. But your career options are more limited without a degree.")
				end,
			})
			
			return choices
		end,
	},


	-- ══════════════════════════════════════════════════════════════════════════════
	-- INTERACTIVE SCHOOL CHALLENGES
	-- More engaging events where you actually "solve" problems
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "school_math_challenge",
		title = "🧮 Math Class Challenge!",
		emoji = "🧮",
		text = function(state)
			local age = state.Age or 10
			if age <= 10 then
				return "The teacher writes on the board: 'If you have 3 bags with 4 apples each, how many apples total?'\n\nThe class goes quiet. The teacher looks around... and calls on YOU."
			elseif age <= 14 then
				return "Your math teacher slams a problem on the board: 'A train leaves at 60mph. Another leaves 2 hours later at 90mph. When does the second train catch up?'\n\n'Anyone?' the teacher asks, staring RIGHT at you."
			else
				return "AP Math class. The teacher writes a complex equation: 'Solve for x: 3x² + 12x - 15 = 0'\n\nExtra credit if you can solve it in your head. Everyone is watching you."
			end
		end,
		question = "What's your answer?",
		minAge = 8, maxAge = 17,
		baseChance = 0.4,
		cooldown = 2,
		category = "school",
		tags = { "school", "interactive", "math", "challenge" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		choices = function(state)
			local age = state.Age or 10
			if age <= 10 then
				return {
					{ text = "12 apples! 🍎", effects = { Smarts = 8, Happiness = 10 },
						setFlags = { math_talent = true, good_at_math = true },
						feedText = "🧮 CORRECT! 3 × 4 = 12! The teacher gives you a gold star! Your classmates are impressed!" },
					{ text = "Umm... 7?", effects = { Smarts = 2, Happiness = -3 },
						feedText = "🧮 Not quite... The teacher gently explains multiplication. You'll get it next time!" },
					{ text = "I don't know...", effects = { Happiness = -5 },
						setFlags = { struggles_with_math = true },
						feedText = "🧮 The teacher moves on to someone else. Math is hard sometimes." },
				}
			elseif age <= 14 then
				return {
					{ text = "6 hours after the first train left!", effects = { Smarts = 10, Happiness = 12 },
						setFlags = { math_talent = true, problem_solver = true },
						feedText = "🧮 CORRECT! d = 60t = 90(t-2), so t = 6 hours! The teacher is genuinely impressed! 'Future engineer right here!'" },
					{ text = "4 hours?", effects = { Smarts = 4, Happiness = -2 },
						feedText = "🧮 Close but not quite. The teacher walks through the algebra. You understand it now!" },
					{ text = "Who cares about trains?", effects = { Smarts = -2, Happiness = 3 },
						setFlags = { class_clown = true },
						feedText = "🧮 The class laughs but the teacher is NOT amused. 'See me after class.'" },
				}
			else
				return {
					{ text = "x = 1 and x = -5", effects = { Smarts = 12, Happiness = 15 },
						setFlags = { math_genius = true, ap_math_ace = true, academic_talent = true },
						feedText = "🧮 PERFECT! Using the quadratic formula: x = (-12 ± √(144+180))/6 = 1 or -5. The teacher slow claps. 'Extra credit earned.'" },
					{ text = "x = 1 only", effects = { Smarts = 6, Happiness = 3 },
						feedText = "🧮 One root correct! You found x=1 but missed x=-5. 'Partial credit,' the teacher says. Not bad!" },
					{ text = "Use the calculator app", effects = { Smarts = 2, Happiness = -3 },
						setFlags = { relies_on_tech = true },
						feedText = "🧮 The teacher catches you with your phone. 'This was a NO calculator problem!' Phone confiscated till end of class." },
					{ text = "I have no idea", effects = { Happiness = -5 },
						feedText = "🧮 The teacher sighs and calls on someone else. Maybe study group would help?" },
				}
			end
		end,
	},
	{
		id = "school_spelling_bee",
		title = "🐝 Spelling Bee!",
		emoji = "🐝",
		text = function(state)
			local age = state.Age or 10
			if age <= 12 then
				return "It's the school Spelling Bee! You've made it to the final round. The judge clears their throat:\n'Your word is... NECESSARY.'\nThe auditorium goes silent. Your palms are sweaty."
			else
				return "English class vocabulary quiz! The teacher is doing rapid-fire spelling:\n'Quick! Spell BUREAUCRACY.'\nEveryone's watching. No pressure."
			end
		end,
		question = "How do you spell it?",
		minAge = 8, maxAge = 15,
		baseChance = 0.35,
		cooldown = 3,
		oneTime = false,
		category = "school",
		tags = { "school", "interactive", "spelling", "challenge" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		choices = function(state)
			local age = state.Age or 10
			if age <= 12 then
				return {
					{ text = "N-E-C-E-S-S-A-R-Y ✓", effects = { Smarts = 8, Happiness = 15 },
						setFlags = { spelling_champ = true, good_vocabulary = true },
						feedText = "🐝 CORRECT! 'One Collar, two Socks!' The crowd erupts! You WIN the Spelling Bee! 🏆" },
					{ text = "N-E-C-C-E-S-A-R-Y", effects = { Smarts = 3, Happiness = -5 },
						feedText = "🐝 'I'm sorry, that is incorrect.' One C, not two! You're out. So close!" },
					{ text = "N-E-S-S-E-S-A-R-Y", effects = { Smarts = 1, Happiness = -8 },
						feedText = "🐝 Buzzed out immediately. The word haunts your dreams." },
				}
			else
				return {
					{ text = "B-U-R-E-A-U-C-R-A-C-Y ✓", effects = { Smarts = 10, Happiness = 10 },
						setFlags = { good_vocabulary = true, wordsmith = true },
						feedText = "🐝 NAILED IT! One of the hardest words and you didn't even blink! The teacher marks A+ on your quiz." },
					{ text = "B-U-R-O-C-R-A-C-Y", effects = { Smarts = 3, Happiness = -3 },
						feedText = "🐝 Almost! Missing the 'eau' - it's French-origin. Common mistake. B+ on the quiz." },
					{ text = "Pass (skip this one)", effects = { Happiness = -2 },
						feedText = "🐝 You skip it. No points gained, no points lost. Playing it safe." },
				}
			end
		end,
	},
	{
		id = "school_history_trivia",
		title = "📜 History Pop Quiz!",
		emoji = "📜",
		text = function(state)
			local age = state.Age or 12
			if age <= 12 then
				return "Your teacher splits the class into teams for a fun history game!\nYour team gets the final question:\n'Which ocean did Christopher Columbus sail across to reach the Americas?'\n💡 Hint: It's the one between Europe and America!"
			else
				return "Your history teacher does something fun - a trivia competition! Teams of 2, winner gets extra credit.\nThe final question is directed at YOUR team:\n'The Declaration of Independence was signed on July 4th of what year?'\n💡 Hint: Think 17-something... it was in the 1700s!"
			end
		end,
		question = "What's your answer?",
		minAge = 10, maxAge = 17,
		baseChance = 0.35,
		cooldown = 3,
		category = "school",
		tags = { "school", "interactive", "history", "challenge" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		choices = function(state)
			local age = state.Age or 12
			if age <= 12 then
				return {
					{ text = "The Atlantic Ocean! 🌊", effects = { Smarts = 8, Happiness = 12 },
						setFlags = { history_buff = true, good_at_trivia = true },
						feedText = "📜 CORRECT! The Atlantic Ocean! Your team wins extra credit! High-fives all around! ⭐" },
					{ text = "The Pacific Ocean?", effects = { Smarts = 4, Happiness = 3 },
						feedText = "📜 Not quite - the Pacific is on the OTHER side! But good try, your team got runner-up!" },
					{ text = "The Indian Ocean?", effects = { Smarts = 3, Happiness = 2 },
						feedText = "📜 Nope, that's near India and Africa! The answer was the Atlantic. Now you'll remember!" },
					{ text = "Ask your teammate for help!", effects = { Smarts = 5, Happiness = 8 },
						setFlags = { team_player = true },
						feedText = "📜 Your teammate whispers 'Atlantic!' and you shout it out. CORRECT! Teamwork for the win!" },
				}
			else
				return {
					{ text = "1776! 🇺🇸", effects = { Smarts = 8, Happiness = 12 },
						setFlags = { history_buff = true, good_at_trivia = true },
						feedText = "📜 CORRECT! July 4th, 1776! Your team wins! Extra credit AND bragging rights! The teacher high-fives you!" },
					{ text = "1789?", effects = { Smarts = 4, Happiness = 2 },
						feedText = "📜 Close! That's when the Constitution was ratified, not the Declaration! But the teacher gives you partial credit for knowing the era." },
					{ text = "1812?", effects = { Smarts = 3, Happiness = 1 },
						feedText = "📜 That's the War of 1812! The Declaration was earlier - 1776. But hey, at least you knew it was the 1800s... wait, 1700s. You'll get it next time!" },
					{ text = "Whisper to teammate: 'Do you know?'", effects = { Smarts = 5, Happiness = 8 },
						setFlags = { team_player = true },
						feedText = "📜 Your teammate whispers back '1776!' and you shout it out. CORRECT! Teamwork makes the dream work!" },
				}
			end
		end,
	},
	{
		id = "school_science_quiz",
		title = "🔬 Science Lab Quiz!",
		emoji = "🔬",
		text = function(state)
			local age = state.Age or 12
			if age <= 12 then
				return "Science class! The teacher holds up a magnet near some paperclips.\n\n'Who can tell me - what is this invisible force called that makes the paperclips stick to the magnet?'"
			else
				return "Chemistry class. The teacher points to the periodic table:\n'What element has the symbol Au and is used to make jewelry?'\nBonus points if you know WHY it's Au and not Go."
			end
		end,
		question = "What's the answer?",
		minAge = 8, maxAge = 17,
		baseChance = 0.35,
		cooldown = 3,
		category = "school",
		tags = { "school", "interactive", "science", "challenge" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		choices = function(state)
			local age = state.Age or 12
			if age <= 12 then
				return {
					{ text = "Magnetism! It's a magnetic field!", effects = { Smarts = 8, Happiness = 10 },
						setFlags = { science_interest = true, smart_kid = true },
						feedText = "🔬 CORRECT! 'Excellent! Magnetism creates an invisible magnetic field!' The teacher gives you a sticker! ⭐" },
					{ text = "Gravity?", effects = { Smarts = 3, Happiness = -2 },
						feedText = "🔬 Not quite - gravity pulls things DOWN, but magnetism pulls things TO the magnet! Good try though!" },
					{ text = "Magic!", effects = { Smarts = 1, Happiness = 5 },
						feedText = "🔬 The class laughs! 'Well, science IS kind of like magic,' the teacher admits with a smile." },
				}
			else
				return {
					{ text = "Gold! Au comes from 'Aurum' in Latin!", effects = { Smarts = 12, Happiness = 12 },
						setFlags = { chemistry_whiz = true, science_interest = true, academic_talent = true },
						feedText = "🔬 PERFECT ANSWER! 'Aurum means shining dawn in Latin!' The teacher is visibly impressed. Definite A+ material!" },
					{ text = "Gold!", effects = { Smarts = 6, Happiness = 5 },
						feedText = "🔬 Correct - it's Gold! You didn't get the bonus point about Latin, but still solid!" },
					{ text = "Silver?", effects = { Smarts = 2, Happiness = -3 },
						feedText = "🔬 Nope! Silver is Ag (from Argentum). Au = Gold (Aurum). Chemistry is tricky!" },
					{ text = "I wasn't paying attention...", effects = { Happiness = -5, Smarts = -2 },
						setFlags = { daydreamer = true },
						feedText = "🔬 The teacher catches you zoning out. 'Pay attention please!' Noted in your behavior record." },
				}
			end
		end,
	},
}

return SchoolExpanded
