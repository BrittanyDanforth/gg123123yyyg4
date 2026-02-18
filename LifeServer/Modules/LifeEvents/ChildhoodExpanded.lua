--[[
    Childhood Expanded Events (Ages 0-12)
    100+ additional childhood events with deep, realistic scenarios
    All events use randomized outcomes - NO god mode
]]

local ChildhoodExpanded = {}

local STAGE = "childhood"

ChildhoodExpanded.events = {
	-- ══════════════════════════════════════════════════════════════════════════════
	-- BABY & TODDLER EXPANSION (Ages 0-4)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "baby_sleep_schedule",
		title = "Sleepless Nights",
		emoji = "😴",
		textVariants = {
			"You're not sleeping through the night yet. Your parents are exhausted.",
			"It's 3 a.m. again and everyone is up. The sleep schedule is chaos.",
			"Nighttime is a blur of bottles, rocking, and yawns.",
			"Your parents are living on coffee and hope. Sleep? Maybe next week.",
			"Every night feels like a marathon. You, however, are wide awake.",
		},
		text = "You're not sleeping through the night yet. Your parents are exhausted.",
		question = "How does this phase go?",
		minAge = 0, maxAge = 2,
		baseChance = 0.4, -- CRITICAL FIX: Reduced from 0.7
		cooldown = 4, -- CRITICAL FIX: Increased from 1 to prevent spam
		oneTime = true, -- CRITICAL FIX: Sleep patterns only discussed once
		stage = STAGE,
		ageBand = "baby_toddler",
		category = "development",
		tags = { "sleep", "baby", "development" },
		blockedByFlags = { sleep_issues_discussed = true },
		
		choices = {
			{
				text = "Eventually settle into a routine",
				effects = {},
				feedText = "Time passes...",
				onResolve = function(state)
					local roll = math.random()
					state.Flags = state.Flags or {}
					state.Flags.sleep_issues_discussed = true
					if roll < 0.50 then
						state:ModifyStat("Health", 3)
						state:AddFeed("😴 You started sleeping through the night! Everyone is happier.")
					elseif roll < 0.80 then
						state:ModifyStat("Health", 1)
						state:AddFeed("😴 Still waking up sometimes, but it's getting better.")
					else
						state:ModifyStat("Health", -2)
						state.Flags.sleep_issues = true
						state:AddFeed("😴 Sleep has been a struggle. You wake up a lot.")
					end
				end,
			},
		},
	},
	{
		id = "baby_crawling",
		title = "Learning to Crawl",
		emoji = "👶",
		textVariants = {
			"You've figured out how to get up on your hands and knees. Now you're trying to actually move forward. It's harder than it looks.",
			"The toy you want is across the room. Rolling over isn't cutting it anymore. Time to learn something new.",
			"You keep rocking back and forth on your hands and knees. Your parents are watching, waiting to see if you'll actually go somewhere.",
			"Your older sibling crawled across the room and you want to follow them. First you need to figure out how this works.",
			"You've been scooting backwards for a week. Today you finally figured out how to go forward. Game changer.",
			"The dog walked by and you really wanted to follow it. That motivation was all you needed. Suddenly you're moving.",
			"Your parents put a toy just out of reach to encourage you. It worked. You made it about a foot before flopping down.",
			"You've been watching other babies crawl. It looked easy when they did it. It's not. But you're getting there.",
			"One knee, then the other. You're starting to get the hang of this. Your parents have their phones out recording.",
			"The floor has become your whole world now. Everything is at crawling level. Time to explore.",
		},
		text = "You've figured out how to get up on your hands and knees. Your parents are waiting to see if you'll actually crawl.",
		question = "How quickly do you master mobility?",
		minAge = 0, maxAge = 1,
		oneTime = true,
		isMilestone = true,
		stage = STAGE,
		ageBand = "baby_toddler",
		category = "development",
		milestoneKey = "CHILD_CRAWLING",
		tags = { "mobility", "baby", "milestone" },
		
		choices = {
			{
				text = "Practice crawling",
				effects = {},
				feedText = "You kept trying...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.60 then
						state:ModifyStat("Health", 2)
						state:ModifyStat("Happiness", 3)
						state.Flags = state.Flags or {}
						state.Flags.early_crawler = true
						state:AddFeed("👶 You're crawling everywhere! No corner is safe!")
					else
						state:ModifyStat("Health", 1)
						state:AddFeed("👶 Crawling came a bit late, but you got there!")
					end
				end,
			},
		},
	},
	-- CRITICAL FIX #DUPE-13: REMOVED toddler_picky_eater_v2 - DUPLICATE of toddler_picky_eater in ToddlerPreschoolEvents.lua
	-- The "_v2" suffix shows this was a known duplicate that should have been removed
	-- Players would see "Picky Eater Phase" twice from different files!
	-- Primary picky eater event is "toddler_picky_eater" in ToddlerPreschoolEvents.lua
	-- CRITICAL FIX #DUPE-14: REMOVED toddler_language_explosion_v2 - DUPLICATE of toddler_language_explosion in ToddlerPreschoolEvents.lua
	-- The "_v2" suffix shows this was a known duplicate that should have been removed
	-- Players would see "Talking Up a Storm" AND "Words Words Words!" - same milestone twice!
	-- Primary language event is "toddler_language_explosion" in ToddlerPreschoolEvents.lua
	-- CRITICAL FIX #DUPE-20: REMOVED toddler_fear_dark - DUPLICATE of toddler_afraid_of_dark in ToddlerPreschoolEvents.lua
	-- Both events were "Afraid of the Dark" at ages 2-6!
	-- Players would see both "Afraid of the Dark" events at the same ages!
	-- Primary fear of dark event is "toddler_afraid_of_dark" in ToddlerPreschoolEvents.lua
	{
		id = "toddler_separation_anxiety",
		title = "Don't Leave Me!",
		emoji = "😢",
		textVariants = {
			"When your parents leave the room, it feels like the end of the world!",
			"Mom goes to the bathroom. You go into CRISIS MODE.",
			"'Where's daddy?!' you scream the moment he steps outside.",
			"Drop-off at daycare is a SCENE. Every. Single. Time.",
			"You've perfected the art of the dramatic goodbye cling.",
			"The second they leave your sight, the tears START.",
			"Being left with anyone else feels like BETRAYAL.",
			"You've mastered the 'don't leave me' puppy eyes.",
		},
		text = "When your parents leave the room, it feels like the end of the world!",
		question = "How bad is your separation anxiety?",
		minAge = 1, maxAge = 4,
		baseChance = 0.35,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "baby_toddler",
		category = "psychology",
		tags = { "anxiety", "parents", "development" },
		
		choices = {
			{
				text = "Cry every time they leave",
				effects = { Happiness = -4 },
				setFlags = { separation_anxiety = true },
				feedText = "Every goodbye is dramatic. EVERY. SINGLE. ONE.",
			},
			{
				text = "Gradually learn they come back",
				effects = { Happiness = 2, Smarts = 2 },
				feedText = "Peek-a-boo taught you: people come back!",
			},
			{
				text = "Independent from the start",
				effects = { Happiness = 3 },
				setFlags = { independent_child = true },
				feedText = "Bye! You're fine. Go explore!",
			},
		},
	},
	{
		id = "toddler_favorite_toy",
		title = "The Favorite Toy",
		emoji = "🧸",
		textVariants = {
			"You've become VERY attached to one specific toy.",
			"This stuffed animal is your BEST FRIEND. Better than humans.",
			"One toy rules them all. It goes EVERYWHERE.",
			"You named it. You talk to it. It's family now.",
			"The toy is falling apart but you REFUSE to replace it.",
			"Sleep is impossible without THIS specific thing.",
			"You've had full conversations with your toy. It gives good advice.",
			"Your parents tried to buy a backup. You knew. YOU KNEW.",
		},
		text = "You've become VERY attached to one specific toy.",
		question = "What happens with your favorite toy?",
		minAge = 1, maxAge = 5,
		oneTime = true,
		stage = STAGE,
		ageBand = "baby_toddler",
		category = "psychology",
		tags = { "toy", "attachment", "comfort" },
		
		choices = {
			{
				text = "It goes everywhere with you",
				effects = { Happiness = 4 },
				setFlags = { has_lovey = true },
				feedText = "This toy is your LIFE. It goes everywhere.",
			},
			{
				text = "Panic when it gets lost",
				effects = {},
				feedText = "The toy went missing...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.70 then
						state:ModifyStat("Happiness", 4)
						state:AddFeed("🧸 FOUND IT! Crisis averted. Never leaving you again.")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags = state.Flags or {}
						state.Flags.lost_lovey = true
						state:AddFeed("🧸 Lost forever. You're devastated. A piece of childhood gone.")
					end
				end,
			},
			{
				text = "Don't get too attached to things",
				effects = { Happiness = 1, Smarts = 1 },
				feedText = "You like lots of toys equally. No favorites.",
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- EARLY CHILDHOOD EXPANSION (Ages 5-8)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "child_first_lie",
		title = "Your First Real Lie",
		emoji = "🤥",
		textVariants = {
			"You told a real lie for the first time. Not a little fib - a real one.",
			"'I didn't do it!' you said. You totally did it.",
			"You blamed the dog. You don't have a dog.",
			"The lie came out before you could stop it. Now you're committed.",
			"'It wasn't me!' Your guilty face says otherwise.",
			"You invented an entire story to cover up ONE small thing.",
			"The words left your mouth. Your parents are buying it. Or are they?",
			"You learned lying is STRESSFUL. So much to remember!",
		},
		text = "You told a real lie for the first time. Not a little fib - a real one.",
		question = "What happened?",
		minAge = 4, maxAge = 7,
		oneTime = true,
		stage = STAGE,
		ageBand = "early_childhood",
		category = "moral_development",
		tags = { "lying", "morals", "development" },
		
		choices = {
			{
				text = "Got away with it",
				effects = {},
				feedText = "They believed you...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.30 then
						state:ModifyStat("Smarts", 2)
						state.Flags = state.Flags or {}
						state.Flags.good_liar = true
						state:AddFeed("🤥 You're a convincing liar. Is that good? Probably not.")
					else
						state:ModifyStat("Happiness", -3)
						state:AddFeed("🤥 Got away with it but the guilt is eating at you.")
					end
				end,
			},
			{
				text = "Got caught immediately",
				effects = { Happiness = -4 },
				setFlags = { bad_liar = true },
				feedText = "Your face gave it away instantly. Busted.",
			},
			{
				text = "Confessed on your own",
				effects = { Happiness = 3, Smarts = 2 },
				setFlags = { honest_child = true },
				feedText = "The guilt was too much. You came clean.",
			},
		},
	},
	{
		id = "child_imaginary_world",
		title = "The Imaginary World",
		emoji = "🏰",
		textVariants = {
			"You've created an entire imaginary world with elaborate rules and characters!",
			"Your kingdom has geography, politics, and a dragon problem.",
			"You've drawn maps of lands that only exist in your head.",
			"The characters in your world have backstories more complex than most novels.",
			"You spend hours in a universe of your own creation.",
			"Your imaginary world has laws, heroes, and villains. It's REAL to you.",
			"You narrate adventures in your head during class. The teacher has no idea.",
			"Other kids play pretend. You've built an entire CIVILIZATION.",
		},
		text = "You've created an entire imaginary world with elaborate rules and characters!",
		question = "How involved is your imagination?",
		minAge = 4, maxAge = 9,
		oneTime = true,
		stage = STAGE,
		ageBand = "early_childhood",
		category = "creativity",
		tags = { "imagination", "creativity", "play" },
		careerTags = { "creative" },
		
		choices = {
			{ text = "So elaborate you write it down", effects = { Smarts = 5, Happiness = 5 }, setFlags = { creative_genius = true }, hintCareer = "creative", feedText = "You're worldbuilding like a professional author!" },
			{ text = "Play in it every day", effects = { Happiness = 6, Smarts = 2 }, setFlags = { vivid_imagination = true }, feedText = "Your imaginary world is your favorite place." },
			{ text = "Share it with friends", effects = { Happiness = 5 }, setFlags = { collaborative_imagination = true }, feedText = "Your friends join your imaginary adventures!" },
			{ text = "Keep it completely secret", effects = { Happiness = 3, Smarts = 2 }, setFlags = { private_imagination = true }, feedText = "This world is just for you. Your secret sanctuary." },
		},
	},
	{
		id = "child_playground_accident_serious",
		title = "Serious Fall",
		emoji = "🤕",
		textVariants = {
			"You had a bad fall on the playground!",
			"You fell off the monkey bars! OUCH!",
			"The slide ended badly. Really badly.",
			"You tried to jump off the swings. Physics won.",
			"One second you were running, the next you were on the ground CRYING.",
			"You took a tumble and there's BLOOD.",
			"The playground equipment betrayed you today.",
			"You were showing off and... it didn't end well.",
		},
		text = "You had a bad fall on the playground!",
		question = "How serious is it?",
		minAge = 4, maxAge = 10,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "early_childhood",
		category = "health",
		tags = { "injury", "playground", "accident" },
		
		-- CRITICAL: Random injury severity - player doesn't choose outcome
		choices = {
			{
				text = "Rush to get help",
				effects = {},
				feedText = "Adults came running...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Health", -2)
						state:AddFeed("🤕 Just scrapes and bruises. Bandages and you're good!")
					elseif roll < 0.70 then
						state:ModifyStat("Health", -6)
						state:ModifyStat("Happiness", -3)
						state:AddFeed("🤕 Sprained wrist. Cast for a few weeks.")
					elseif roll < 0.90 then
						state:ModifyStat("Health", -10)
						state:ModifyStat("Happiness", -5)
						state.Flags = state.Flags or {}
						state.Flags.broken_bone = true
						state:AddFeed("🤕 Broken arm! Hospital visit and a cast.")
					else
						state:ModifyStat("Health", -15)
						state:ModifyStat("Happiness", -8)
						state.Flags = state.Flags or {}
						state.Flags.serious_injury = true
						state:AddFeed("🤕 Concussion. Hospital stay. Scary experience.")
					end
				end,
			},
		},
	},
	{
		id = "child_first_pet_responsibility",
		title = "Pet Responsibility",
		emoji = "🐕",
		textVariants = {
			"You promised to take care of the pet. Are you keeping that promise?",
			"'I'LL WALK IT EVERY DAY!' you said. That was weeks ago.",
			"The pet bowl is empty. Again. Your parents are watching.",
			"Remember when you begged for a pet? Time to prove you meant it.",
			"Feeding, walking, cleaning - being a pet parent is WORK.",
			"Your parents are testing if you're responsible enough.",
			"The pet depends on YOU. Are you stepping up?",
			"Time for chore check: Is the pet getting what it needs?",
		},
		text = "You promised to take care of the pet. Are you keeping that promise?",
		question = "How are you doing with pet duties?",
		minAge = 5, maxAge = 12,
		baseChance = 0.35,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresFlags = { has_pet = true },
		stage = STAGE,
		ageBand = "childhood",
		category = "responsibility",
		tags = { "pets", "responsibility", "chores" },
		
		choices = {
			{
				text = "Taking great care of them!",
				effects = {},
				feedText = "Let's see how it's really going...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.50 then
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Smarts", 2)
						state.Flags = state.Flags or {}
						state.Flags.responsible_pet_owner = true
						state:AddFeed("🐕 You're a great pet owner! Feeding, walking, playing!")
					else
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🐕 You're trying, but parents still do most of the work.")
					end
				end,
			},
			{
				text = "Forgot feeding duties a few times",
				effects = { Happiness = -3 },
				feedText = "Parents had to remind you. Again.",
			},
			{
				text = "Parents do everything now",
				effects = { Happiness = -2 },
				setFlags = { broke_promise = true },
				feedText = "You lost pet privileges. It's their pet now.",
			},
		},
	},
	{
		id = "child_school_fight",
		title = "School Fight",
		emoji = "👊",
		textVariants = {
			"Things got physical at school!",
			"Someone pushed you. Then you pushed back. Now it's ON.",
			"Words turned to shoves. The whole cafeteria is watching.",
			"A disagreement escalated FAST. Punches were thrown.",
			"The argument moved outside. It's about to get physical.",
			"They talked about your mom. You saw RED.",
			"Someone's been bothering you all week. Today you snapped.",
			"The tension finally exploded. Fight time at school.",
		},
		text = "Things got physical at school!",
		question = "What happened?",
		minAge = 6, maxAge = 12,
		baseChance = 0.45,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "childhood",
		category = "conflict",
		tags = { "fighting", "school", "discipline" },
		
		-- CRITICAL: Random fight outcome
		choices = {
			{
				text = "Defend yourself when attacked",
				effects = {},
				feedText = "You fought back...",
				onResolve = function(state)
					local health = (state.Stats and state.Stats.Health) or 50
					local roll = math.random()
					if roll < 0.35 then
						state:ModifyStat("Health", -3)
						state:ModifyStat("Happiness", 4)
						state.Flags = state.Flags or {}
						state.Flags.can_defend_self = true
						state:AddFeed("👊 You held your own! Minor scrapes. Principal's office.")
					elseif roll < 0.70 then
						state:ModifyStat("Health", -6)
						state:ModifyStat("Happiness", -2)
						state:AddFeed("👊 Got some hits, took some hits. Both in trouble.")
					else
						state:ModifyStat("Health", -10)
						state:ModifyStat("Happiness", -5)
						state:AddFeed("👊 Lost the fight. Bruised up and embarrassed.")
					end
				end,
			},
			{
				text = "Run and tell a teacher",
				effects = { Smarts = 2, Happiness = -2 },
				setFlags = { avoids_fights = true },
				feedText = "Smart but called a tattletale. Social cost.",
			},
			{
				text = "Start the fight yourself",
				effects = {},
				feedText = "You threw the first punch...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.30 then
						state:ModifyStat("Happiness", 2)
						state.Flags = state.Flags or {}
						state.Flags.aggressive = true
						state:AddFeed("👊 Won the fight but got suspended. Worth it?")
					else
						state:ModifyStat("Health", -8)
						state:ModifyStat("Happiness", -6)
						state:AddFeed("👊 Started it and lost. Suspended AND beat up.")
					end
				end,
			},
		},
	},
	{
		id = "child_money_lesson",
		title = "First Money Lesson",
		emoji = "💵",
		text = "You saved up money and now have to decide what to do with it!",
		question = "What do you do with your savings?",
		minAge = 6, maxAge = 11,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "money",
		tags = { "money", "saving", "spending" },
		careerTags = { "finance" },
		
		choices = {
		{
			text = "Buy the toy you've wanted forever ($30)",
			effects = { Happiness = 8, Money = -30 },
			feedText = "FINALLY! The toy is YOURS!",
			eligibility = function(state) return (state.Money or 0) >= 30, "💸 Need $30" end,
		},
			{
				text = "Save it for something bigger",
				effects = { Smarts = 3, Money = 20 },
				setFlags = { delayed_gratification = true },
				hintCareer = "finance",
				feedText = "Patience is hard but you're saving for something special.",
			},
			{
				text = "Split it - buy something small, save the rest",
				effects = { Happiness = 4, Smarts = 2, Money = 5 },
				feedText = "Balance! A small treat and savings. Smart kid.",
			},
			{
				text = "Lose it somehow",
				effects = { Happiness = -6 },
				feedText = "It was in your pocket... and then it wasn't. Devastating.",
			},
		},
	},
	{
		id = "child_homework_habits",
		title = "Homework Habits",
		emoji = "📝",
		text = "Homework is becoming a regular thing. How do you handle it?",
		question = "What are your homework habits?",
		minAge = 6, maxAge = 12,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "academics",
		tags = { "homework", "school", "habits" },
		
		choices = {
			{ text = "Get it done right after school", effects = { Smarts = 5, Happiness = -1 }, setFlags = { good_homework_habits = true }, feedText = "No play until homework is done. Discipline!" },
			{ text = "Procrastinate until the last minute", effects = { Smarts = 1, Happiness = 2 }, setFlags = { procrastinator = true }, feedText = "Sunday night panic is now your routine." },
			{ text = "Do it but complain constantly", effects = { Smarts = 3, Happiness = -2 }, feedText = "UGHHH HOMEWORK IS THE WORST. But you finish it." },
			{ text = "Often 'forget' to do it", effects = { Smarts = -3, Happiness = 3 }, setFlags = { neglects_homework = true }, feedText = "What homework? You're 'creative' with excuses." },
		},
	},
	{
		id = "child_sick_day_real",
		title = "Really Sick",
		emoji = "🤒",
		text = "You're actually sick this time. Not faking it.",
		question = "What kind of sick?",
		minAge = 4, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "childhood",
		category = "health",
		tags = { "sick", "health", "school" },
		
		-- CRITICAL: Random illness - player doesn't choose severity
		choices = {
			{
				text = "Stay home and rest",
				effects = {},
				feedText = "Mom checks your temperature...",
				onResolve = function(state)
					local health = (state.Stats and state.Stats.Health) or 50
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Health", -2)
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🤒 Just a cold. Soup, rest, cartoons. Not so bad!")
					elseif roll < 0.70 then
						state:ModifyStat("Health", -5)
						state:ModifyStat("Happiness", -2)
						state:AddFeed("🤒 Flu! A week in bed. Everything hurts.")
					elseif roll < 0.90 then
						state:ModifyStat("Health", -8)
						state:ModifyStat("Happiness", -4)
						state:AddFeed("🤒 Stomach bug. You'll spare the details. It was bad.")
					else
						state:ModifyStat("Health", -12)
						state:ModifyStat("Happiness", -6)
						state.Flags = state.Flags or {}
						state.Flags.hospitalized = true
						state:AddFeed("🤒 Serious illness. Hospital visit. Scary but you recovered.")
					end
				end,
			},
		},
	},
	{
		id = "child_sibling_rivalry_intense",
		title = "Sibling War",
		emoji = "⚔️",
		text = "The rivalry with your sibling has reached new heights!",
		question = "How bad is the sibling conflict?",
		minAge = 4, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4,
		requiresFlags = { has_younger_sibling = true },
		stage = STAGE,
		ageBand = "childhood",
		category = "family",
		tags = { "sibling", "conflict", "family" },
		
		choices = {
			{
				text = "All-out war - constant fighting",
				effects = { Happiness = -6 },
				setFlags = { sibling_enemy = true },
				feedText = "Your sibling is your NEMESIS. Parents are exhausted.",
			},
			{
				text = "Competition for parental attention",
				effects = { Happiness = -4, Smarts = 1 },
				feedText = "Everything is a contest. Who's the favorite?",
			},
			{
				text = "Actually starting to get along",
				effects = { Happiness = 5 },
				setFlags = { sibling_bond = true },
				feedText = "You found common ground! Allies now, not enemies.",
			},
			{
				text = "Mostly ignore each other",
				effects = { Happiness = 1 },
				feedText = "Cold peace. Coexistence through avoidance.",
			},
		},
	},
	{
		id = "child_nature_discovery",
		title = "Nature Explorer",
		emoji = "🌿",
		text = "You've become fascinated with something in nature!",
		question = "What captured your interest?",
		minAge = 5, maxAge = 11,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "interests",
		tags = { "nature", "science", "curiosity" },
		careerTags = { "science", "veterinary" },
		
		choices = {
			{ text = "Bugs and insects", effects = { Smarts = 4, Happiness = 4 }, setFlags = { bug_enthusiast = true }, hintCareer = "science", feedText = "Catching bugs, studying them. Nature's tiny wonders!" },
			{ text = "Plants and gardening", effects = { Smarts = 3, Happiness = 4, Health = 2 }, setFlags = { plant_lover = true }, feedText = "Growing things! Your first garden." },
			{ text = "Birds and bird watching", effects = { Smarts = 4, Happiness = 3 }, setFlags = { bird_watcher = true }, hintCareer = "science", feedText = "You can identify 20 different birds!" },
			{ text = "Rocks and minerals", effects = { Smarts = 5, Happiness = 3 }, setFlags = { rock_collector = true }, hintCareer = "science", feedText = "Your rock collection is impressive!" },
			{ text = "Animals in general", effects = { Happiness = 5 }, setFlags = { animal_lover = true }, hintCareer = "veterinary", feedText = "Every animal is your friend!" },
		},
	},
	{
		id = "child_stranger_danger",
		title = "Stranger Situation",
		emoji = "⚠️",
		text = "A stranger approached you when you were alone.",
		question = "What happened?",
		minAge = 5, maxAge = 11,
		baseChance = 0.1,
		cooldown = 6,
		stage = STAGE,
		ageBand = "childhood",
		category = "safety",
		tags = { "safety", "strangers", "scary" },
		
		choices = {
			{
				text = "Run to find an adult",
				effects = { Smarts = 4, Happiness = 3 },
				setFlags = { street_smart = true },
				feedText = "You did exactly right! Found a trusted adult.",
			},
			{
				text = "Yell 'NO!' and run away",
				effects = { Smarts = 3, Happiness = 2 },
				feedText = "You remembered what you were taught. Good job!",
			},
			{
				text = "It was just a nice person - false alarm",
				effects = { Happiness = 2 },
				feedText = "Turns out they just wanted to return your dropped item. Still, good to be cautious!",
			},
		},
	},
	{
		id = "child_creativity_expression",
		title = "Creative Outlet",
		emoji = "🎨",
		text = "You've found a way to express yourself creatively!",
		question = "What's your creative outlet?",
		minAge = 5, maxAge = 12,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "creativity",
		tags = { "art", "creativity", "expression" },
		careerTags = { "creative" },
		
		choices = {
			{ text = "Drawing and painting", effects = { Happiness = 5, Looks = 2, Smarts = 2 }, setFlags = { young_artist = true }, hintCareer = "creative", feedText = "Your art covers the refrigerator!" },
			{ text = "Building with LEGO/blocks", effects = { Smarts = 5, Happiness = 4 }, setFlags = { builder = true }, hintCareer = "tech", feedText = "Epic structures! Future engineer?" },
			{ text = "Making up songs", effects = { Happiness = 5, Smarts = 2 }, setFlags = { musical_child = true }, hintCareer = "creative", feedText = "You're always humming your own tunes!" },
			{ text = "Writing stories", effects = { Smarts = 5, Happiness = 3 }, setFlags = { young_writer = true }, hintCareer = "creative", feedText = "Your stories are getting longer and crazier!" },
			{ text = "Acting and pretend play", effects = { Happiness = 5, Looks = 2 }, setFlags = { little_actor = true }, hintCareer = "creative", feedText = "Every room is your stage!" },
		},
	},
	{
		id = "child_family_crisis",
		title = "Family Troubles",
		emoji = "💔",
		text = "Something difficult is happening in your family.",
		question = "What's going on at home?",
		minAge = 5, maxAge = 12,
		baseChance = 0.4,
		cooldown = 6,
		stage = STAGE,
		ageBand = "childhood",
		category = "family",
		tags = { "family", "hardship", "emotions" },
		
		choices = {
			{
				text = "Parents fighting a lot",
				effects = { Happiness = -8, Health = -2 },
				setFlags = { troubled_home = true },
				feedText = "The fighting is scary. You hide in your room.",
			},
			{
				text = "Money problems at home",
				effects = { Happiness = -5 },
				setFlags = { financial_hardship_child = true },
				feedText = "You notice parents are stressed about bills.",
			},
			{
				text = "A family member is sick",
				effects = { Happiness = -6 },
				setFlags = { family_illness = true },
				feedText = "Someone you love is in the hospital. It's scary.",
			},
			{
				text = "Parents getting divorced",
				effects = { Happiness = -10 },
				setFlags = { parents_divorced = true },
				feedText = "Everything is changing. Two homes now. It hurts.",
			},
		},
	},
	{
		id = "child_achievement_academic",
		title = "Academic Achievement",
		emoji = "🌟",
		text = "You did something impressive academically!",
		question = "What did you achieve?",
		minAge = 6, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "academics",
		tags = { "school", "achievement", "success" },
		
		-- CRITICAL: Random achievement outcome
		choices = {
			{
				text = "Perfect score on a test",
				effects = {},
				feedText = "You studied hard and...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					local successChance = 0.40 + (smarts / 150)
					if roll < successChance then
						state:ModifyStat("Smarts", 5)
						state:ModifyStat("Happiness", 6)
						state:AddFeed("🌟 100%! Perfect score! Gold star!")
					else
						state:ModifyStat("Smarts", 2)
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🌟 Not perfect, but a really good grade!")
					end
				end,
			},
			{
				text = "Won an academic competition",
				effects = {},
				feedText = "You competed against other students...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.30 then
						state:ModifyStat("Smarts", 6)
						state:ModifyStat("Happiness", 8)
						state.Flags = state.Flags or {}
						state.Flags.academic_champion = true
						state:AddFeed("🌟 1ST PLACE! You're the champion!")
					elseif roll < 0.60 then
						state:ModifyStat("Smarts", 4)
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🌟 Made it to the finals! Great showing!")
					else
						state:ModifyStat("Smarts", 2)
						state:AddFeed("🌟 Didn't win, but great experience!")
					end
				end,
			},
			{
				text = "Honor roll",
				effects = { Smarts = 4, Happiness = 5 },
				setFlags = { honor_student = true },
				feedText = "Your name on the honor roll! Parents are so proud!",
			},
		},
	},
	{
		id = "child_moving_houses",
		title = "Moving to a New Home",
		emoji = "🏠",
		text = "Your family is moving to a new house!",
		question = "How do you feel about moving?",
		minAge = 5, maxAge = 12,
		oneTime = true,
		baseChance = 0.45,
		stage = STAGE,
		ageBand = "childhood",
		category = "family",
		tags = { "moving", "change", "home" },
		
		choices = {
			{ text = "Excited for a new adventure!", effects = { Happiness = 5 }, setFlags = { adapts_to_change = true }, feedText = "New room! New neighborhood! New friends to make!" },
			{ text = "Devastated to leave friends", effects = { Happiness = -8 }, setFlags = { misses_old_home = true }, feedText = "Leaving your friends behind is heartbreaking." },
			{ text = "Nervous but hopeful", effects = { Happiness = 1, Smarts = 2 }, feedText = "Change is scary, but maybe it'll be good?" },
			{ text = "Don't care either way", effects = { Happiness = 1 }, feedText = "Home is wherever your stuff is." },
		},
	},
	{
		id = "child_new_school",
		title = "New School",
		emoji = "🏫",
		text = "You're starting at a brand new school where you don't know anyone!",
		question = "How does your first week go?",
		minAge = 5, maxAge = 12,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "school",
		tags = { "school", "new", "social" },
		
		-- CRITICAL: Random new school outcome
		choices = {
			{
				text = "Try to make friends right away",
				effects = {},
				feedText = "You put yourself out there...",
				onResolve = function(state)
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random()
					local successChance = 0.40 + (looks / 200)
					if roll < successChance then
						state:ModifyStat("Happiness", 8)
						state.Flags = state.Flags or {}
						state.Flags.makes_friends_easily = true
						state:AddFeed("🏫 Made new friends fast! This place isn't so bad!")
					elseif roll < successChance + 0.30 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("🏫 A few friendly faces. It'll take time.")
					else
						state:ModifyStat("Happiness", -4)
						state:AddFeed("🏫 Rough start. Nobody seems interested in the new kid.")
					end
				end,
			},
			{
				text = "Keep to yourself at first",
				effects = { Happiness = -2, Smarts = 2 },
				setFlags = { cautious_social = true },
				feedText = "Observing before engaging. Slow and steady.",
			},
			{
				text = "Get bullied for being new",
				effects = { Happiness = -8 },
				setFlags = { bullied_new_kid = true },
				feedText = "They targeted you for being different. It's awful.",
			},
		},
	},
	{
		id = "child_test_cheating_dilemma",
		title = "The Cheating Dilemma",
		emoji = "👀",
		text = "During a test, you can see the smart kid's answers clearly.",
		question = "What do you do?",
		minAge = 7, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "childhood",
		category = "moral_development",
		tags = { "cheating", "test", "ethics" },
		
		choices = {
			{
				text = "Copy some answers",
				effects = {},
				feedText = "You glanced at their paper...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Smarts", 2)
						state:AddFeed("👀 Got a good grade. Nobody noticed. The guilt though...")
					elseif roll < 0.70 then
						state:ModifyStat("Happiness", -3)
						state:AddFeed("👀 Teacher noticed your wandering eyes. Warning issued.")
					else
						state:ModifyStat("Happiness", -8)
						state:ModifyStat("Smarts", -2)
						state.Flags = state.Flags or {}
						state.Flags.caught_cheating = true
						state:AddFeed("👀 CAUGHT! Zero on the test. Parents called. Disaster.")
					end
				end,
			},
			{
				text = "Keep your eyes on your own paper",
				effects = { Smarts = 1, Happiness = 2 },
				setFlags = { honest_student = true },
				feedText = "You earned your grade honestly. That matters.",
			},
			{
				text = "Tell the teacher to move you",
				effects = { Smarts = 2 },
				feedText = "You removed the temptation. Smart thinking.",
			},
		},
	},
	{
		id = "child_embarrassing_moment",
		title = "Most Embarrassing Moment",
		emoji = "😳",
		text = "Something MORTIFYING just happened in front of everyone!",
		question = "What happened?",
		minAge = 5, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "social",
		tags = { "embarrassment", "social", "school" },
		
		choices = {
			{ text = "Tripped in front of the whole class", effects = { Happiness = -5, Health = -1 }, feedText = "Face-first. Everyone saw. You wanted to disappear." },
			{ text = "Called the teacher 'Mom/Dad'", effects = { Happiness = -4 }, feedText = "The whole class laughed. You're never living this down." },
			{ text = "Split your pants", effects = { Happiness = -6, Looks = -2 }, feedText = "RIP to those pants and your dignity." },
			{ text = "Sneezed during presentation", effects = { Happiness = -4 }, feedText = "In the middle of your speech. So embarrassing!" },
			{ text = "Farted loudly and everyone heard", effects = { Happiness = -7 }, feedText = "The room fell silent. Then the giggles. Then the ROAR of laughter." },
		},
	},
	{
		id = "child_grades_slipping",
		title = "Grades Slipping",
		emoji = "📉",
		text = "Your grades have been dropping lately.",
		question = "What's causing the slip?",
		minAge = 7, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "academics",
		tags = { "grades", "school", "struggle" },
		
		choices = {
			{
				text = "Material is getting harder",
				effects = { Smarts = -2, Happiness = -3 },
				feedText = "School is just harder now. You're struggling to keep up.",
			},
			{
				text = "Distracted by friends/games",
				effects = { Smarts = -3, Happiness = 2 },
				setFlags = { distracted_student = true },
				feedText = "Fun stuff is more fun than homework.",
			},
			{
				text = "Something at home affecting you",
				effects = { Happiness = -5, Smarts = -1 },
				feedText = "Hard to focus when home life is stressful.",
			},
			{
			text = "Get a tutor and improve (parents pay)",
			effects = { Smarts = 3 },
			feedText = "Extra help is making a difference!",
		},
		},
	},
	{
		id = "child_first_award",
		title = "First Award",
		emoji = "🏆",
		text = "You're receiving an award for something!",
		question = "What is the award for?",
		minAge = 6, maxAge = 12,
		baseChance = 0.455,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "childhood",
		category = "achievement",
		tags = { "award", "recognition", "success" },
		
		choices = {
			{ text = "Good citizenship", effects = { Happiness = 6, Smarts = 2 }, setFlags = { good_citizen = true }, feedText = "Recognized for being kind and helpful!" },
			{ text = "Academic excellence", effects = { Happiness = 5, Smarts = 4 }, setFlags = { academic_achiever = true }, feedText = "Smartest kid award! Big deal!" },
			{ text = "Athletic achievement", effects = { Happiness = 6, Health = 3 }, setFlags = { athletic_achiever = true }, feedText = "MVP! You crushed it in sports!" },
			{ text = "Art show recognition", effects = { Happiness = 6, Looks = 2 }, setFlags = { art_recognized = true }, feedText = "Your art was selected as best in show!" },
			{ text = "Most improved", effects = { Happiness = 7, Smarts = 2 }, setFlags = { hard_worker = true }, feedText = "You worked so hard and everyone noticed!" },
		},
	},
	{
		id = "child_religion_question",
		title = "Big Questions",
		emoji = "❓",
		text = "You're starting to ask big questions about life, God, and the universe.",
		question = "What are you curious about?",
		minAge = 6, maxAge = 12,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "philosophy",
		tags = { "questions", "philosophy", "growing_up" },
		
		choices = {
			{ text = "Why are we here?", effects = { Smarts = 4, Happiness = 2 }, setFlags = { philosophical_child = true }, feedText = "Heavy questions for a young mind! You're thinking deeply." },
			{ text = "What happens when we die?", effects = { Smarts = 3, Happiness = -2 }, setFlags = { mortality_aware = true }, feedText = "A scary question. Parents try to comfort you." },
			{ text = "Is magic real?", effects = { Happiness = 3 }, feedText = "Holding onto wonder and magic. That's precious." },
			{ text = "Why do people fight wars?", effects = { Smarts = 4 }, setFlags = { socially_aware = true }, feedText = "Seeing the world's problems at a young age." },
		},
	},
	{
		id = "child_bedtime_routine",
		title = "Bedtime Battles",
		emoji = "🛏️",
		text = "Bedtime is always a negotiation.",
		question = "What's your bedtime situation?",
		minAge = 4, maxAge = 10,
		baseChance = 0.35,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "childhood",
		category = "routine",
		tags = { "sleep", "routine", "parents" },
		
		choices = {
			{ text = "Always want 'five more minutes'", effects = { Happiness = 2, Health = -1 }, setFlags = { night_owl = true }, feedText = "Just five more minutes. Every single night." },
			{ text = "Fall asleep easily", effects = { Health = 2, Happiness = 2 }, setFlags = { good_sleeper = true }, feedText = "Head hits pillow, you're out. Easy." },
			{ text = "Scared of bedtime - bad dreams", effects = { Happiness = -3, Health = -1 }, setFlags = { nightmares = true }, feedText = "Sleep brings scary dreams. Bedtime is dreaded." },
			{ text = "Elaborate bedtime routine", effects = { Happiness = 3 }, feedText = "Story, song, glass of water, three hugs, check for monsters. Every night." },
		},
	},
	{
		id = "child_first_concert",
		title = "First Concert",
		emoji = "🎵",
		text = "You're going to see live music for the first time!",
		question = "How was the experience?",
		minAge = 5, maxAge = 12,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "experiences",
		tags = { "music", "concert", "first_time" },
		
		choices = {
			{ text = "Absolutely magical!", effects = { Happiness = 10 }, setFlags = { loves_live_music = true }, feedText = "The lights, the sound, the energy! Life-changing!" },
			{ text = "Too loud - scared you", effects = { Happiness = -3 }, setFlags = { noise_sensitive = true }, feedText = "It was overwhelming. You wanted to leave." },
			{ text = "Fell asleep during it", effects = { Happiness = 1 }, feedText = "Past your bedtime. You dozed off. Still counts!" },
			{ text = "Inspired to make music", effects = { Happiness = 6, Smarts = 2 }, setFlags = { inspired_musician = true }, hintCareer = "creative", feedText = "You want to DO that! Music career dreams begin." },
		},
	},
	{
		id = "child_learning_instrument_progress",
		title = "Instrument Progress",
		emoji = "🎹",
		text = "You've been practicing your instrument. How's it going?",
		question = "What's your progress like?",
		minAge = 6, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresFlags = { musical = true },
		stage = STAGE,
		ageBand = "childhood",
		category = "skills",
		tags = { "music", "practice", "learning" },
		
		-- CRITICAL: Random practice outcome
		choices = {
			{
				text = "Practice every day",
				effects = {},
				feedText = "You've been diligent about practice...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.55 then
						state:ModifyStat("Smarts", 4)
						state:ModifyStat("Happiness", 4)
						state.Flags = state.Flags or {}
						state.Flags.musical_talent = true
						state:AddFeed("🎹 Real progress! You can play songs now!")
					else
						state:ModifyStat("Smarts", 2)
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🎹 Improving slowly. Practice makes progress!")
					end
				end,
			},
			{
				text = "Only practice when forced",
				effects = { Smarts = 1, Happiness = -2 },
				feedText = "Lessons are a chore. Minimal improvement.",
			},
			{
				text = "Ready to quit",
				effects = { Happiness = 3 },
				setFlags = { quit_instrument = true },
				feedText = "It's not for you. And that's okay!",
			},
		},
	},
	{
		id = "child_superhero_phase",
		title = "Superhero Obsession",
		emoji = "🦸",
		text = "You're obsessed with superheroes and want to BE one!",
		question = "How intense is your superhero phase?",
		minAge = 4, maxAge = 9,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "play",
		tags = { "superheroes", "imagination", "play" },
		
		choices = {
			{ text = "Wear a cape everywhere", effects = { Happiness = 6 }, setFlags = { cape_kid = true }, feedText = "No cape, no life. You are a HERO." },
			{ text = "Jump off furniture 'flying'", effects = { Happiness = 4, Health = -3 }, feedText = "Spoiler: you can't fly. The couch taught you that." },
			{ text = "Develop your 'powers'", effects = { Happiness = 5, Smarts = 2 }, setFlags = { superhero_training = true }, feedText = "Training montage! Building strength!" },
			{ text = "Create your own superhero identity", effects = { Happiness = 5, Smarts = 3 }, setFlags = { creative_hero = true }, hintCareer = "creative", feedText = "Original costume, backstory, powers. You're the BEST hero!" },
		},
	},
	{
		id = "child_cooking_with_parent",
		title = "Cooking Together",
		emoji = "👨‍🍳",
		text = "You're helping a parent cook dinner!",
		question = "How does it go?",
		minAge = 5, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "childhood",
		category = "skills",
		tags = { "cooking", "family", "learning" },
		
		-- CRITICAL: Random cooking outcome
		choices = {
			{
				text = "Help mix and stir",
				effects = {},
				feedText = "You're a helper chef...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.60 then
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Smarts", 2)
						state.Flags = state.Flags or {}
						state.Flags.young_cook = true
						state:AddFeed("👨‍🍳 Delicious! You helped make dinner!")
					elseif roll < 0.85 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("👨‍🍳 Made a mess but dinner turned out okay!")
					else
						state:ModifyStat("Happiness", -2)
						state:AddFeed("👨‍🍳 Burned it. Pizza delivery for dinner instead.")
					end
				end,
			},
			{
				text = "Try to do it yourself",
				effects = {},
				feedText = "You wanted to do it solo...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.30 then
						state:ModifyStat("Happiness", 7)
						state:ModifyStat("Smarts", 4)
						state:AddFeed("👨‍🍳 Impressive! You cooked a whole meal!")
					elseif roll < 0.60 then
						state:ModifyStat("Happiness", 2)
						state:AddFeed("👨‍🍳 Needed some help but got it done!")
					else
						state:ModifyStat("Happiness", -3)
						state:ModifyStat("Health", -1)
						state:AddFeed("👨‍🍳 Small kitchen disaster. Maybe wait a few years.")
					end
				end,
			},
		},
	},
	{
		id = "child_video_game_obsession",
		title = "Gaming Obsession",
		emoji = "🎮",
		text = "You've discovered a video game you can't stop playing!",
		question = "How bad is the obsession?",
		minAge = 6, maxAge = 12,
		baseChance = 0.35,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresFlags = { gamer = true },
		stage = STAGE,
		ageBand = "childhood",
		category = "hobbies",
		tags = { "gaming", "addiction", "screen_time" },
		
		choices = {
			{
				text = "Playing constantly - parents worried",
				effects = { Happiness = 5, Health = -3, Smarts = -2 },
				setFlags = { gaming_obsessed = true },
				feedText = "Can't stop. Won't stop. Parents intervening soon.",
			},
			{
				text = "Healthy gaming balance",
				effects = { Happiness = 4, Smarts = 2 },
				setFlags = { healthy_gamer = true },
				feedText = "You enjoy games but know when to stop.",
			},
			{
				text = "Beat the game and move on",
				effects = { Happiness = 6, Smarts = 1 },
				feedText = "Finished it! Satisfaction. Onto the next one.",
			},
			{
				text = "Parents took the game away",
				effects = { Happiness = -6 },
				setFlags = { games_confiscated = true },
				feedText = "Gone. Confiscated. The withdrawal is REAL.",
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #702: NEW DYNAMIC CHILDHOOD EVENTS
	-- User feedback: "ensure stuff u do actually has stuff popup for it in future"
	-- These events have CONSEQUENCES that affect later life!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "child_promise_to_friend",
		title = "A Promise Made",
		emoji = "🤝",
		text = "Your best friend is moving away. You promise to stay in touch forever.",
		question = "Will you keep this promise?",
		minAge = 8, maxAge = 12,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "friendship",
		tags = { "promise", "friendship", "moving" },
		triggersFollowUp = true,
		
		choices = {
			{
				text = "Promise to write every week",
				effects = { Happiness = 3 },
				setFlags = { promised_friend_letters = true, made_important_promise = true },
				feedText = "🤝 You swore to stay best friends forever!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.childhood_promise_age = state.Age
				end,
			},
			{
				text = "Cry and say goodbye",
				effects = { Happiness = -5 },
				setFlags = { lost_childhood_friend = true },
				feedText = "😢 It's so hard to say goodbye...",
			},
		},
	},
	{
		id = "child_secret_spot",
		title = "Secret Hideout",
		emoji = "🏚️",
		text = "You discovered a secret spot! An abandoned treehouse, hidden cave, or empty lot.",
		question = "What becomes of your secret spot?",
		minAge = 7, maxAge = 11,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "adventure",
		tags = { "secret", "adventure", "hideout" },
		
		choices = {
			{
				text = "Make it your personal hideaway",
				effects = { Happiness = 8 },
				setFlags = { had_secret_spot = true, values_privacy = true },
				feedText = "🏚️ Your special place! No adults allowed!",
			},
			{
				text = "Share it with friends",
				effects = { Happiness = 10 },
				setFlags = { had_secret_clubhouse = true, shares_with_friends = true },
				feedText = "🏚️ The coolest clubhouse ever! Secret password required!",
			},
			{
				text = "Tell your parents (they said it's dangerous)",
				effects = { Happiness = -3, Smarts = 2 },
				setFlags = { obedient_child = true },
				feedText = "🏚️ Adults ruined it. But you stayed safe.",
			},
		},
	},
	{
		id = "child_saved_animal",
		title = "Rescued Animal",
		emoji = "🐦",
		text = "You found an injured bird/animal! It's hurt and needs help!",
		question = "What do you do?",
		minAge = 5, maxAge = 12,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "empathy",
		tags = { "animals", "rescue", "kindness" },
		hintCareer = "veterinary",
		
		choices = {
			{
				text = "Nurse it back to health",
				effects = {},
				feedText = "You tried your best to help...",
				setFlags = { rescued_animal = true },
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.50 then
						state:ModifyStat("Happiness", 10)
						state:ModifyStat("Smarts", 3)
						state.Flags = state.Flags or {}
						state.Flags.animal_healer = true
						state.Flags.compassionate = true
						state:AddFeed("🐦 It recovered! You released it back into the wild!")
					else
						state:ModifyStat("Happiness", -5)
						state:ModifyStat("Smarts", 2)
						state.Flags = state.Flags or {}
						state.Flags.learned_about_loss = true
						state:AddFeed("🐦 Despite your efforts, it didn't make it. You learned about loss.")
					end
				end,
			},
			{
				text = "Take it to a vet",
				effects = { Smarts = 3 },
				setFlags = { trusts_professionals = true },
				feedText = "🐦 The vet took care of it. Smart choice!",
			},
		},
	},
	{
		id = "child_standing_up_to_bully",
		title = "Facing the Bully",
		emoji = "💪",
		text = "A bully is picking on a smaller kid. Nobody else is helping.",
		question = "What do you do?",
		minAge = 7, maxAge = 12,
		oneTime = true,
		stage = STAGE,
		ageBand = "childhood",
		category = "courage",
		tags = { "bully", "courage", "standing_up" },
		
		choices = {
			{
				text = "Stand up to the bully",
				effects = {},
				feedText = "You stepped in...",
				setFlags = { stood_up_to_bully = true },
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.60 then
						state:ModifyStat("Happiness", 8)
						state.Flags = state.Flags or {}
						state.Flags.brave = true
						state.Flags.defender = true
						state:AddFeed("💪 The bully backed down! You're a hero!")
					else
						state:ModifyStat("Health", -5)
						state:ModifyStat("Happiness", 3)
						state.Flags = state.Flags or {}
						state.Flags.brave = true
						state.Flags.took_a_beating = true
						state:AddFeed("💪 Got beat up but earned everyone's respect. Worth it.")
					end
				end,
			},
			{
				text = "Get an adult",
				effects = { Smarts = 3 },
				setFlags = { seeks_help = true },
				feedText = "💪 Got a teacher. The bully got in trouble.",
			},
			{
				text = "Walk away",
				effects = { Happiness = -4 },
				setFlags = { avoided_conflict = true },
				feedText = "💪 You kept walking. The guilt sticks with you.",
			},
		},
	},
	{
		id = "child_big_lie",
		title = "The Big Lie",
		emoji = "🤥",
		text = "You did something wrong and your parents are asking about it. If you lie, you might get away with it...",
		question = "Do you tell the truth?",
		minAge = 6, maxAge = 12,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "morality",
		tags = { "honesty", "lying", "consequences" },
		
		choices = {
			{
				text = "Tell the truth",
				effects = { Smarts = 3 },
				setFlags = { honest_child = true },
				feedText = "🤥 Got in trouble but parents respected your honesty.",
			},
			{
				text = "Lie and deny everything",
				effects = {},
				feedText = "You lied...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 3)
						state.Flags = state.Flags or {}
						state.Flags.good_liar = true
						state:AddFeed("🤥 Got away with it! The guilt fades... eventually.")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags = state.Flags or {}
						state.Flags.caught_lying = true
						state:AddFeed("🤥 CAUGHT! Double punishment for lying!")
					end
				end,
			},
			{
				text = "Blame a sibling",
				effects = {},
				setFlags = { blamed_sibling = true },
				feedText = "You pointed fingers...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.30 then
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🤥 Your sibling took the fall. You monster.")
					else
						state:ModifyStat("Happiness", -10)
						state.Flags.sibling_hates_you = true
						state:AddFeed("🤥 The truth came out. Your sibling will NEVER forget this.")
					end
				end,
			},
		},
	},
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #TALENT-CLEAR-1: Hidden talent now SHOWS what talent was discovered!
	-- BUG: "hidden talent discovered is so random and doesn't say what talent"
	-- FIX: Now dynamically picks a talent and shows it in the text BEFORE choices!
	-- Player sees "You have a talent for ART!" then decides if they want to pursue it.
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "child_talent_discovered",
		title = "✨ Hidden Talent!",
		emoji = "✨",
		text = "Someone noticed you have a special ability!",
		question = "Do you want to explore this talent?",
		minAge = 5, maxAge = 11,
		oneTime = true,
		-- FUNCTIONALITY FIX #1: Block if already discovered passion/talent via another event!
		-- BUG: discovered_passion, child_talent_discovered, talent_discovered could ALL trigger
		blockedByFlags = { 
			discovered_passion = true, talent_discovered = true, has_talent = true,
		},
		stage = STAGE,
		ageBand = "childhood",
		category = "discovery",
		tags = { "talent", "discovery", "skills" },
		
		-- CRITICAL FIX: onInit picks the talent FIRST and shows it in the text!
		onInit = function(event, state)
			local talents = {
				{ 
					flag = "artistic_talent", 
					name = "ART", 
					emoji = "🎨",
					text = "Your art teacher was AMAZED by your drawing! 'You have a natural talent for ART!' they said. 'You see things differently - like a real artist!'",
					stat = "Smarts", 
					bonus = 5,
					-- CRITICAL FIX #CHAIN-10: Added creative career flags!
					extraFlags = { "creative", "likes_art", "creative_talent", "passionate_artist", "art_passion" },
				},
				{ 
					flag = "athletic_talent", 
					name = "SPORTS", 
					emoji = "⚽",
					text = "During PE, the gym teacher pulled you aside. 'Kid, you're a natural ATHLETE! Your speed and coordination are amazing!' Could you be a future sports star?",
					stat = "Health", 
					bonus = 6,
					-- CRITICAL FIX #CHAIN-11: Added proper sports career flags!
					extraFlags = { "natural_athlete", "likes_sports", "passionate_athlete", "athletic_kid", "sporty_kid" },
				},
				{ 
					flag = "academic_talent", 
					name = "MATH & SCIENCE", 
					emoji = "🔬",
					text = "Your teacher was shocked! 'You solved that problem faster than anyone!' You have a natural talent for MATH and SCIENCE! Numbers just make sense to you.",
					stat = "Smarts", 
					bonus = 7,
					-- CRITICAL FIX #CHAIN-12: Added science career flags!
					extraFlags = { "math_genius", "likes_science", "passionate_scientist", "science_talent", "prefers_studying" },
				},
				{ 
					flag = "performer_talent", 
					name = "PERFORMING", 
					emoji = "🎭",
					text = "After the school play, everyone was talking about YOU! 'You're a natural PERFORMER!' the drama teacher said. 'You belong on stage!'",
					stat = "Happiness", 
					bonus = 5,
					-- CRITICAL FIX #CHAIN-7: Added content creator flags for chain events!
					-- BUG: "Hidden talent clicked I love creating content and nothing happens"
					extraFlags = { "natural_performer", "likes_performing", "passionate_performer", "content_creator_talent", "loves_creating_content", "influencer_interest" },
				},
				{ 
					flag = "musical_talent", 
					name = "MUSIC", 
					emoji = "🎵",
					text = "The music teacher's eyes went wide! 'You have perfect pitch! A natural talent for MUSIC!' You picked up that instrument like you'd been playing for years!",
					stat = "Happiness", 
					bonus = 5,
					-- CRITICAL FIX #CHAIN-8: Added music career flags!
					-- FUNCTIONALITY FIX #3: Added passionate_performer so teen_music_performance triggers!
					extraFlags = { "musical", "likes_music", "music_talent", "passionate_musician", "pursuing_music", "passionate_performer" },
				},
				{ 
					flag = "animal_talent", 
					name = "ANIMALS", 
					emoji = "🐕",
					text = "Something magical happened! A scared dog at the park came right up to you. 'You have a gift with ANIMALS!' your parents said. They just trust you!",
					stat = "Happiness", 
					bonus = 4,
					extraFlags = { "animal_whisperer", "likes_animals" },
				},
				-- CRITICAL FIX #CHAIN-9: Added Tech/Coding talent for chain to hacker career!
				-- BUG: "No chain events for coding" - player needs tech talent option
				{ 
					flag = "tech_talent", 
					name = "TECH & CODING", 
					emoji = "💻",
					text = "You fixed your parent's computer without anyone showing you how! 'How did you know to do that?!' they asked. You just GET technology - it's like magic!",
					stat = "Smarts", 
					bonus = 6,
					extraFlags = { "passionate_coder", "coding_interest", "future_developer", "tech_savvy", "likes_tech", "coding_prodigy" },
				},
			}
			
			-- Pick a random talent
			local talent = talents[math.random(#talents)]
			
			-- Store for choices to use
			event._talent = talent
			event.text = talent.text
			event.title = talent.emoji .. " Hidden Talent: " .. talent.name .. "!"
			
			return event
		end,
		
		choices = {
			{
				text = "🌟 YES! I want to get better at this!",
				effects = { Happiness = 10 },
				feedText = "You're excited to develop your gift!",
				onResolve = function(state, _, event)
					local talent = event._talent
					if not talent then return end
					
					state.Flags = state.Flags or {}
					state.Flags[talent.flag] = true
					state.Flags.talent_discovered = true
					state.Flags.has_talent = true
					
					-- Grant extra flags
					if talent.extraFlags then
						for _, flag in ipairs(talent.extraFlags) do
							state.Flags[flag] = true
						end
					end
					
					-- Apply stat bonus
					if talent.stat and talent.bonus then
						state:ModifyStat(talent.stat, talent.bonus)
					end
					
					state:AddFeed("✨ You're going to develop your " .. talent.name .. " talent! This could be YOUR thing!")
				end,
			},
			{
				text = "😊 Cool, but I have other interests",
				effects = { Happiness = 4 },
				feedText = "Nice to know, but you have other passions.",
				onResolve = function(state, _, event)
					local talent = event._talent
					if talent then
						state.Flags = state.Flags or {}
						state.Flags[talent.flag] = true  -- Still get the flag
						state:AddFeed("✨ You noted your " .. talent.name .. " talent. Maybe you'll explore it later!")
					end
				end,
			},
			{
				text = "🤷 Meh, I don't really care",
				effects = { Happiness = 1 },
				feedText = "You shrugged it off.",
				onResolve = function(state, _, event)
					state.Flags = state.Flags or {}
					state.Flags.ignored_talent = true
					state:AddFeed("✨ You didn't seem interested. Maybe another time!")
				end,
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- NEW ENGAGING SCHOOL EVENTS - Makes ages 5-18 less repetitive!
	-- User feedback: "NO LIKE CLASSMATE HITS U OR SOMEBODY ASKS TO CHEAT OFF UR PAPER"
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "school_copy_homework",
		title = "Homework Helper?",
		emoji = "📝",
		text = "A classmate slides up to you before class. 'Hey, can I copy your homework? I totally forgot to do it. Please? I'll owe you one!'",
		question = "What do you do?",
		minAge = 6, maxAge = 12,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "school",
		tags = { "homework", "cheating", "social", "ethics" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		
		choices = {
			{
				text = "Let them copy it",
				effects = {},
				feedText = "You handed over your homework...",
				onResolve = function(state)
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 30 then
						-- Teacher catches you both
						state:ModifyStat("Happiness", -8)
						state:ModifyStat("Smarts", -2)
						state.Flags.caught_helping_cheat = true
						state:AddFeed("📝 BUSTED! Teacher noticed identical answers. Both in trouble!")
					elseif roll <= 60 then
						-- They're grateful, friendship boost
						state:ModifyStat("Happiness", 4)
						state.Flags.helped_classmate = true
						state:AddFeed("📝 They're SO grateful! You made a friend. Just don't tell anyone...")
					else
						-- They got away but feel weird about it
						state:ModifyStat("Happiness", 1)
						state:AddFeed("📝 They copied it. Felt kinda wrong but whatever.")
					end
				end,
			},
			{
				text = "Say no, do your own work",
				effects = { Smarts = 2 },
				setFlags = { honest_student = true },
				feedText = "📝 You said no. They were annoyed but you did the right thing.",
			},
			{
				text = "Let them copy but change a few answers",
				effects = {},
				feedText = "You're sneaky...",
				onResolve = function(state)
					local roll = math.random(100)
					if roll <= 50 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("📝 Smart! They didn't notice the changes. You're safe!")
					else
						state:ModifyStat("Happiness", -4)
						state:AddFeed("📝 They got a bad grade and blamed you! Drama!")
					end
				end,
			},
			{
				text = "Tell them you'll help them study instead",
				effects = { Smarts = 3, Happiness = 3 },
				setFlags = { good_tutor = true },
				feedText = "📝 You offered to help them learn. They were impressed!",
			},
		},
	},
	{
		id = "school_classmate_hits_you",
		title = "Punched!",
		emoji = "👊",
		text = "Out of NOWHERE, a classmate punches you! Maybe you bumped into them, maybe they're having a bad day, maybe they just don't like your face. Either way - OW!",
		question = "What do you do?",
		minAge = 6, maxAge = 12,
		baseChance = 0.45,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "conflict",
		tags = { "fighting", "bullying", "school", "conflict" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		
		choices = {
			{
				text = "Hit them back!",
				effects = {},
				feedText = "You swung back...",
				onResolve = function(state)
					local health = (state.Stats and state.Stats.Health) or 50
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 40 then
						-- You won the fight
						state:ModifyStat("Health", -3)
						state:ModifyStat("Happiness", 5)
						state.Flags.can_fight = true
						state.Flags.stood_up_for_self = true
						state:AddFeed("👊 You won! They won't mess with you again. Both suspended though.")
					elseif roll <= 70 then
						-- Draw
						state:ModifyStat("Health", -6)
						state:ModifyStat("Happiness", -2)
						state:AddFeed("👊 You both got hits in. Teachers broke it up. Double suspension.")
					else
						-- You lost
						state:ModifyStat("Health", -10)
						state:ModifyStat("Happiness", -8)
						state.Flags.lost_fight = true
						state:AddFeed("👊 Ouch... you lost. Bruised ego and bruised face.")
					end
				end,
			},
			{
				text = "Tell a teacher immediately",
				effects = { Happiness = -2 },
				feedText = "You reported the assault...",
				onResolve = function(state)
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 60 then
						state:ModifyStat("Happiness", 3)
						state.Flags.reported_bully = true
						state:AddFeed("👊 Teacher believed you! The other kid got in BIG trouble.")
					else
						state:ModifyStat("Happiness", -5)
						state.Flags.tattletale = true
						state:AddFeed("👊 You snitched but now you're known as a tattletale...")
					end
				end,
			},
			{
				text = "Just take it and walk away",
				effects = { Happiness = -6 },
				setFlags = { bullied = true, non_confrontational = true },
				feedText = "👊 You walked away. The shame hurts more than the punch.",
			},
			{
				text = "Cry and make a scene",
				effects = {},
				feedText = "The tears came flowing...",
				onResolve = function(state)
					local roll = math.random(100)
					if roll <= 50 then
						state:ModifyStat("Happiness", 2)
						state:AddFeed("👊 Your crying brought adults running. They got in trouble!")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags = state.Flags or {}
						state.Flags.crybaby_reputation = true
						state:AddFeed("👊 You cried and now everyone calls you a crybaby. Great.")
					end
				end,
			},
		},
	},
	{
		id = "school_teacher_accuses",
		title = "Falsely Accused!",
		emoji = "😡",
		textVariants = {
			"The teacher catches someone throwing a paper airplane across the room. It lands near YOU. 'I SAW you throw that!' she yells. But it wasn't you - the kid behind you did it!",
			"Someone drew a funny picture of the principal on the whiteboard. The teacher finds it and turns to you. 'I know your handwriting!' But you didn't do it!",
			"A classmate's pencil case goes missing. The teacher asks who took it. Someone points at you. 'I saw them near the desk!' Your classmate is lying!",
			"The classroom erupts in laughter after someone makes a loud noise. The teacher spins around and stares directly at you. 'To the principal's office, NOW!' But you were just sitting quietly!",
			"Someone left a mess in the hallway and the teacher is convinced it was you because 'you walked by earlier.' You're completely innocent!",
		},
		text = "The teacher is accusing you of something you didn't do! Someone else did it but you're taking the blame!",
		question = "How do you respond?",
		minAge = 6, maxAge = 12,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "school",
		tags = { "teacher", "accusation", "injustice", "school" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		
		choices = {
			{
				text = "Defend yourself calmly",
				effects = {},
				feedText = "You tried to explain...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random(100) + (smarts / 5)
					state.Flags = state.Flags or {}
					if roll >= 60 then
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Smarts", 2)
						state.Flags.cleared_name = true
						state:AddFeed("😡 You explained calmly and the teacher believed you! Justice!")
					else
						state:ModifyStat("Happiness", -6)
						state.Flags.wrongly_punished = true
						state:AddFeed("😡 Teacher didn't believe you. Detention anyway. Life is unfair.")
					end
				end,
			},
			{
				text = "Point out who really did it",
				effects = {},
				feedText = "You pointed at the real culprit...",
				onResolve = function(state)
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 40 then
						state:ModifyStat("Happiness", 4)
						state:AddFeed("😡 The real culprit was caught! Sweet vindication!")
					elseif roll <= 70 then
						state:ModifyStat("Happiness", -3)
						state.Flags.snitch_reputation = true
						state:AddFeed("😡 They got in trouble but now everyone thinks you're a snitch.")
					else
						state:ModifyStat("Happiness", -8)
						state:AddFeed("😡 The other kid denied it and had 'witnesses'. Now you're in DOUBLE trouble!")
					end
				end,
			},
			{
				text = "Just accept the punishment",
				effects = { Happiness = -5 },
				setFlags = { wrongly_punished = true, pushover = true },
				feedText = "😡 You took the fall for something you didn't do. That's gonna sting for a while.",
			},
			{
				text = "Get angry and argue back",
				effects = {},
				feedText = "You lost your temper...",
				onResolve = function(state)
					local roll = math.random(100)
					if roll <= 30 then
						state:ModifyStat("Happiness", 3)
						state.Flags = state.Flags or {}
						state.Flags.stood_up_to_authority = true
						state:AddFeed("😡 Your passion convinced the teacher to investigate. You were cleared!")
					else
						state:ModifyStat("Happiness", -10)
						state.Flags = state.Flags or {}
						state.Flags.disrespected_teacher = true
						state:AddFeed("😡 Now you're in trouble for the original thing AND for being disrespectful. Oops.")
					end
				end,
			},
		},
	},
	{
		id = "school_bathroom_incident",
		title = "Bathroom Ambush",
		emoji = "🚽",
		text = "You went to the bathroom between classes. Some older kids followed you in. The door closes behind them. This doesn't feel good...",
		question = "What happens?",
		minAge = 7, maxAge = 12,
		baseChance = 0.4,
		cooldown = 5,
		stage = STAGE,
		ageBand = "childhood",
		category = "conflict",
		tags = { "bullying", "bathroom", "school", "danger" },
		blockedByFlags = { in_prison = true, dropped_out = true, bathroom_incident_done = true },
		
		choices = {
			{
				text = "They demand your lunch money",
				effects = {},
				feedText = "They want your money...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.bathroom_incident_done = true
					local roll = math.random(100)
					if roll <= 40 then
						-- You give it up
						state:ModifyStat("Happiness", -8)
						state.Money = math.max(0, (state.Money or 0) - 5)
						state.Flags.extorted = true
						state:AddFeed("🚽 You handed over $5. They laughed and left. You're shaking.")
					elseif roll <= 70 then
						-- You refuse and they back down
						state:ModifyStat("Happiness", 2)
						state.Flags.stood_up_to_bully = true
						state:AddFeed("🚽 You said NO. They looked surprised and backed off. Respect.")
					else
						-- They take it by force
						state:ModifyStat("Happiness", -10)
						state:ModifyStat("Health", -5)
						state.Money = math.max(0, (state.Money or 0) - 10)
						state.Flags.robbed_at_school = true
						state:AddFeed("🚽 They took everything. Pushed you down too. This is traumatic.")
					end
				end,
			},
			{
				text = "They just want to talk (intimidate)",
				effects = {},
				feedText = "They got in your face...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.bathroom_incident_done = true
					local roll = math.random(100)
					if roll <= 50 then
						state:ModifyStat("Happiness", -5)
						state.Flags.intimidated = true
						state:AddFeed("🚽 They just wanted to scare you. It worked. You're rattled.")
					else
						state:ModifyStat("Happiness", -3)
						state:AddFeed("🚽 Turns out they just wanted directions? Weird but okay.")
					end
				end,
			},
			{
				text = "A teacher walks in and saves you",
				effects = { Happiness = 5 },
				feedText = "🚽 Perfect timing! A teacher walked in and the kids scattered. Lucky!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.bathroom_incident_done = true
				end,
			},
			{
				text = "You manage to slip past them and run",
				effects = {},
				feedText = "You made a break for it...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.bathroom_incident_done = true
					local health = (state.Stats and state.Stats.Health) or 50
					local roll = math.random(100) + (health / 4)
					if roll >= 50 then
						state:ModifyStat("Happiness", 3)
						state.Flags.quick_escape = true
						state:AddFeed("🚽 You squeezed past them and RAN! Made it to safety!")
					else
						state:ModifyStat("Happiness", -6)
						state:ModifyStat("Health", -3)
						state:AddFeed("🚽 You tried to run but they grabbed you. Now they're extra mad.")
					end
				end,
			},
		},
	},
	{
		id = "school_rumor_spreading",
		title = "Rumors About You!",
		emoji = "🗣️",
		textVariants = {
			"You overhear kids whispering and pointing at you. Someone started a RUMOR about you! They're saying you cheated on the spelling test!",
			"The whole class is giggling whenever you walk by. Apparently someone told everyone you still sleep with a teddy bear!",
			"A classmate is telling everyone you got scared and cried during the school play tryouts!",
			"Someone spread a rumor that you tripped and fell in front of your crush at lunch! Everyone's talking about it!",
			"Kids are whispering that you got called to the principal's office for something embarrassing!",
			"The rumor mill says you accidentally called the teacher 'mom' in front of the whole class!",
		},
		text = "Someone started a rumor about you at school! Kids are whispering and pointing!",
		question = "How do you handle this?",
		minAge = 6, maxAge = 12,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "social",
		tags = { "rumors", "social", "reputation", "school" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		
		choices = {
			{
				text = "Laugh it off and own it",
				effects = {},
				feedText = "You decided to embrace it...",
				onResolve = function(state)
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random(100) + (looks / 5)
					state.Flags = state.Flags or {}
					if roll >= 55 then
						state:ModifyStat("Happiness", 6)
						state.Flags.confident = true
						state:AddFeed("🗣️ You laughed along. Everyone thought you were cool about it! Rumor died.")
					else
						state:ModifyStat("Happiness", -3)
						state:AddFeed("🗣️ You tried to laugh but it came out awkward. Rumor persists.")
					end
				end,
			},
			{
				text = "Confront the person who started it",
				effects = {},
				feedText = "You faced them directly...",
				onResolve = function(state)
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 40 then
						state:ModifyStat("Happiness", 5)
						state.Flags.confronted_bully = true
						state:AddFeed("🗣️ You called them out. They backed down. People respect you now.")
					elseif roll <= 70 then
						state:ModifyStat("Happiness", -4)
						state:AddFeed("🗣️ They denied it. Now it's your word against theirs.")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags.more_rumors = true
						state:AddFeed("🗣️ They started ANOTHER rumor about you being aggressive!")
					end
				end,
			},
			{
				text = "Tell a teacher or parent",
				effects = {},
				feedText = "You reported it to an adult...",
				onResolve = function(state)
					local roll = math.random(100)
					if roll <= 60 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("🗣️ The adult had a talk with everyone. Rumor stopped.")
					else
						state:ModifyStat("Happiness", -5)
						state.Flags = state.Flags or {}
						state.Flags.tattletale = true
						state:AddFeed("🗣️ Now you're known as someone who runs to adults. Social cost.")
					end
				end,
			},
			{
				text = "Start a rumor about THEM",
				effects = {},
				feedText = "You decided to fight fire with fire...",
				onResolve = function(state)
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 40 then
						state:ModifyStat("Happiness", 4)
						state.Flags.rumor_starter = true
						state:AddFeed("🗣️ Your counter-rumor DESTROYED them! Sweet revenge!")
					else
						state:ModifyStat("Happiness", -6)
						state.Flags.troublemaker = true
						state:AddFeed("🗣️ It backfired. Now you're known as someone who spreads rumors too.")
					end
				end,
			},
		},
	},
	{
		id = "school_cafeteria_incident",
		title = "Cafeteria Chaos!",
		emoji = "🍽️",
		text = "You're eating lunch when suddenly - SPLAT! Someone's food lands on you! Was it an accident? On purpose? Either way, your shirt is ruined and EVERYONE is looking!",
		question = "What do you do?",
		minAge = 6, maxAge = 12,
		baseChance = 0.45,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "social",
		tags = { "cafeteria", "food", "embarrassment", "school" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		
		choices = {
			{
				text = "Throw food back at them!",
				effects = {},
				feedText = "FOOD FIGHT!",
				onResolve = function(state)
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 30 then
						state:ModifyStat("Happiness", 8)
						state.Flags.started_food_fight = true
						state:AddFeed("🍽️ EPIC FOOD FIGHT! The whole cafeteria joined in! Legendary!")
					elseif roll <= 60 then
						state:ModifyStat("Happiness", 2)
						state:ModifyStat("Looks", -2)
						state:AddFeed("🍽️ You got them good! But also detention. Worth it?")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags.cafeteria_banned = true
						state:AddFeed("🍽️ You missed and hit a teacher. Suspended from cafeteria for a week!")
					end
				end,
			},
			{
				text = "Play it cool, accidents happen",
				effects = { Happiness = -2, Looks = -3 },
				setFlags = { mature_response = true },
				feedText = "🍽️ You shrugged it off. Cleaned up and moved on. Very mature.",
			},
			{
				text = "Get upset and demand an apology",
				effects = {},
				feedText = "You confronted them...",
				onResolve = function(state)
					local roll = math.random(100)
					if roll <= 50 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("🍽️ They apologized! Turns out it really was an accident.")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🍽️ They laughed at you. Now you're embarrassed AND angry.")
					end
				end,
			},
			{
				text = "Leave and call your parent to bring new clothes",
				effects = { Happiness = -4, Looks = 5 },
				feedText = "🍽️ Parent came with fresh clothes. Crisis averted but you missed lunch.",
			},
		},
	},
	{
		id = "school_group_project",
		title = "Group Project Nightmare",
		emoji = "📊",
		text = "The teacher assigned a GROUP PROJECT. You're stuck with kids who don't want to do ANY work. The project is due tomorrow and they've done NOTHING!",
		question = "What do you do?",
		minAge = 7, maxAge = 12,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "school",
		tags = { "project", "teamwork", "frustration", "school" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		
		choices = {
			{
				text = "Do the whole thing yourself",
				effects = {},
				feedText = "You pulled an all-nighter...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random(100) + (smarts / 4)
					state.Flags = state.Flags or {}
					if roll >= 60 then
						state:ModifyStat("Smarts", 5)
						state:ModifyStat("Happiness", -3)
						state:ModifyStat("Health", -2)
						state.Flags.reliable_worker = true
						state:AddFeed("📊 You did it all! A+ but you're EXHAUSTED. They don't deserve credit.")
					else
						state:ModifyStat("Happiness", -8)
						state:ModifyStat("Health", -3)
						state:AddFeed("📊 You tried but ran out of time. C grade. Everyone's disappointed.")
					end
				end,
			},
			{
				text = "Tell the teacher your partners aren't helping",
				effects = {},
				feedText = "You reported the situation...",
				onResolve = function(state)
					local roll = math.random(100)
					if roll <= 50 then
						state:ModifyStat("Happiness", 4)
						state:ModifyStat("Smarts", 2)
						state:AddFeed("📊 Teacher believed you! You got graded individually. Fair!")
					else
						state:ModifyStat("Happiness", -5)
						state.Flags = state.Flags or {}
						state.Flags.snitch_reputation = true
						state:AddFeed("📊 Teacher made you work it out. Now your group hates you.")
					end
				end,
			},
			{
				text = "Threaten to tell unless they help NOW",
				effects = {},
				feedText = "You laid down the law...",
				onResolve = function(state)
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 60 then
						state:ModifyStat("Happiness", 5)
						state.Flags.takes_charge = true
						state:AddFeed("📊 It worked! They scrambled and actually helped. Good grade!")
					else
						state:ModifyStat("Happiness", -4)
						state:AddFeed("📊 They called your bluff and still did nothing. Ugh.")
					end
				end,
			},
			{
				text = "Accept the bad grade together",
				effects = { Happiness = -5, Smarts = -2 },
				feedText = "📊 You all failed together. At least you're not alone in this disaster.",
			},
		},
	},
	{
		id = "school_caught_passing_notes",
		title = "Caught Passing Notes!",
		emoji = "📝",
		text = "You were passing a note to your friend when the teacher snatched it! They're reading it out loud to the WHOLE CLASS!",
		question = "What was in the note?",
		minAge = 7, maxAge = 12,
		baseChance = 0.45,
		cooldown = 4,
		stage = STAGE,
		ageBand = "childhood",
		category = "school",
		tags = { "notes", "embarrassment", "teacher", "school" },
		blockedByFlags = { in_prison = true, dropped_out = true },
		
		choices = {
			{
				text = "Just doodles and silly drawings",
				effects = { Happiness = -3 },
				feedText = "📝 Embarrassing but not horrible. Teacher was not amused. Confiscated.",
			},
			{
				text = "Gossip about another student",
				effects = {},
				feedText = "The gossip was exposed...",
				onResolve = function(state)
					local roll = math.random(100)
					state.Flags = state.Flags or {}
					if roll <= 50 then
						state:ModifyStat("Happiness", -10)
						state.Flags.gossip_exposed = true
						state:AddFeed("📝 DISASTER! The person you wrote about heard EVERYTHING. Social death.")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("📝 Teacher read it but didn't say the names. Close call!")
					end
				end,
			},
			{
				text = "A secret crush confession",
				effects = {},
				feedText = "Your crush was revealed...",
				onResolve = function(state)
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random(100) + (looks / 5)
					state.Flags = state.Flags or {}
					if roll >= 60 then
						state:ModifyStat("Happiness", 5)
						state.Flags.crush_knows = true
						state:AddFeed("📝 Your crush smiled at you after! Maybe this was good?")
					else
						state:ModifyStat("Happiness", -12)
						state.Flags.publicly_humiliated = true
						state:AddFeed("📝 Everyone laughed. Your crush looked HORRIFIED. You want to disappear.")
					end
				end,
			},
			{
				text = "A mean joke about the teacher",
				effects = {},
				feedText = "The teacher read their own roast...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state:ModifyStat("Happiness", -8)
					state.Flags.disrespected_teacher = true
					state:AddFeed("📝 Teacher was NOT happy. Detention plus a call home. You're in deep trouble.")
				end,
			},
		},
	},

	-- ══════════════════════════════════════════════════════════════════════════════
	-- FUN INTERACTIVE CHILDHOOD EVENTS
	-- More engaging, less "click and done" - actual choices with consequences
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "child_hide_and_seek_champion",
		title = "🫣 Epic Hide and Seek!",
		emoji = "🫣",
		text = "The whole neighborhood is playing the BIGGEST game of hide and seek ever! 15 kids, the entire block, and the seeker is counting to 100. You need to find the PERFECT hiding spot. Quick, where do you hide?!",
		question = "Where do you hide?",
		minAge = 5, maxAge = 11,
		baseChance = 0.4,
		cooldown = 3,
		category = "childhood",
		tags = { "fun", "interactive", "social", "childhood" },
		choices = {
			{
				text = "🌳 Up a tree (risky but genius!)",
				effects = {},
				feedText = "Climbing up...",
				onResolve = function(state)
					local roll = math.random(1, 100)
					if roll <= 40 then
						state:ModifyStat("Happiness", 15)
						state:ModifyStat("Health", 3)
						state.Flags = state.Flags or {}
						state.Flags.hide_seek_champion = true
						state.Flags.adventurous = true
						state:AddFeed("🏆 LAST ONE FOUND! You were up there for 45 MINUTES! Everyone was so confused! LEGEND status achieved!")
					elseif roll <= 70 then
						state:ModifyStat("Happiness", 8)
						state:AddFeed("🌳 Great spot! Took them 20 minutes to find you. Solid performance!")
					else
						state:ModifyStat("Happiness", -5)
						state:ModifyStat("Health", -8)
						state.Flags = state.Flags or {}
						state.Flags.clumsy = true
						state:AddFeed("🌳 You fell out of the tree! Nothing broken but your pride... and maybe your elbow. Everyone came running!")
					end
				end,
			},
			{
				text = "📦 Inside a big cardboard box",
				effects = { Happiness = 10 },
				setFlags = { creative_thinker = true },
				feedText = "🫣 The cardboard box was genius! Nobody thinks to check boxes! Found 3rd out of 15 - not bad!",
			},
			{
				text = "🏠 Behind the neighbor's shed",
				effects = {},
				feedText = "Sneaking over...",
				onResolve = function(state)
					local roll = math.random(1, 100)
					if roll <= 60 then
						state:ModifyStat("Happiness", 12)
						state:AddFeed("🫣 AMAZING spot behind the shed! Found 2nd to last! So close to winning!")
					else
						state:ModifyStat("Happiness", -3)
						state:AddFeed("🫣 The neighbor's dog found you and started barking! Cover blown IMMEDIATELY! 😂")
					end
				end,
			},
			{
				text = "🧹 Inside your own closet (lazy but safe)",
				effects = { Happiness = 3 },
				feedText = "🫣 Found in 2 minutes. That's the first place EVERYONE checks! Better luck next time.",
			},
		},
	},
	{
		id = "child_would_you_rather",
		title = "🤔 Would You Rather?",
		emoji = "🤔",
		text = function(state)
			local scenarios = {
				"You and your friends are playing Would You Rather at lunch. Someone asks YOU the big question:\n\n'Would you rather be able to FLY or be INVISIBLE?'",
				"Sleepover! Everyone's sitting in a circle asking Would You Rather questions. Your turn:\n\n'Would you rather be the SMARTEST person alive or the RICHEST?'",
				"Bus ride home from school. Your friend turns to you:\n\n'Would you rather have a PET DRAGON or a PET DINOSAUR?'",
			}
			return scenarios[math.random(1, #scenarios)]
		end,
		question = "What do you choose?",
		minAge = 6, maxAge = 12,
		baseChance = 0.35,
		cooldown = 2,
		category = "childhood",
		tags = { "fun", "interactive", "social", "childhood" },
		choices = function(state)
			local roll = math.random(1, 3)
			if roll == 1 then
				return {
					{ text = "🦅 FLY! Soaring above everything!", effects = { Happiness = 8 },
						setFlags = { dreamer = true, wants_freedom = true },
						feedText = "🦅 'FLY!' Everyone agrees that's the best answer. You'd never be late to school again! (Well, you would... but COOL late!)" },
					{ text = "👻 INVISIBLE! Sneak everywhere!", effects = { Happiness = 8, Smarts = 2 },
						setFlags = { sneaky = true, strategic_thinker = true },
						feedText = "👻 'INVISIBLE!' Your friend says that's suspicious. 'What would you DO invisible?!' The debate rages on for an hour!" },
				}
			elseif roll == 2 then
				return {
					{ text = "🧠 SMARTEST - knowledge is power!", effects = { Smarts = 5, Happiness = 5 },
						setFlags = { values_knowledge = true },
						feedText = "🧠 'Smartest!' Your friend argues 'But rich people can HIRE smart people!' The philosophical debate of the century (for 8-year-olds)." },
					{ text = "💰 RICHEST - buy everything!", effects = { Happiness = 8 },
						setFlags = { money_motivated = true },
						feedText = "💰 'Richest!' Everyone starts listing what they'd buy. A mansion, a go-kart, unlimited candy... Actually being rich sounds AMAZING!" },
				}
			else
				return {
					{ text = "🐉 PET DRAGON! Fire-breathing buddy!", effects = { Happiness = 10 },
						setFlags = { fantasy_lover = true, brave_kid = true },
						feedText = "🐉 'DRAGON!' You'd ride it to school! Your friend says the school would burn down. Fair point. STILL WANT IT!" },
					{ text = "🦕 PET DINOSAUR! T-Rex bestie!", effects = { Happiness = 10 },
						setFlags = { loves_animals = true },
						feedText = "🦕 'DINOSAUR!' You'd walk it like a dog except it's 40 feet tall! Your friend says 'How would you feed it?!' Details, details..." },
				}
			end
		end,
	},
	{
		id = "child_snow_day",
		title = "❄️ SNOW DAY!",
		emoji = "❄️",
		text = "You wake up and look outside - EVERYTHING IS WHITE! You check the school closings list and... YOUR SCHOOL IS CLOSED! SNOW DAY!! This is literally the best day of your life! What do you do first?!",
		question = "SNOW DAY! What first?!",
		minAge = 5, maxAge = 14,
		baseChance = 0.35,
		cooldown = 3,
		category = "childhood",
		tags = { "fun", "seasonal", "childhood" },
		choices = {
			{
				text = "☃️ Build the ULTIMATE snowman!",
				effects = { Happiness = 12, Health = 3 },
				setFlags = { creative = true },
				feedText = "☃️ You built a snowman so epic the NEIGHBORS came out to take photos! Complete with a top hat, carrot nose, and your dad's old scarf! MASTERPIECE!",
			},
			{
				text = "🛷 Sled down the biggest hill!",
				effects = {},
				feedText = "Launching off the hill!",
				onResolve = function(state)
					local roll = math.random(1, 100)
					if roll <= 70 then
						state:ModifyStat("Happiness", 15)
						state:ModifyStat("Health", 2)
						state.Flags = state.Flags or {}
						state.Flags.thrill_seeker = true
						state:AddFeed("🛷 FASTEST. RUN. EVER! You flew down that hill so fast your hat came off! The snow spray when you stopped was EPIC! Best day!")
					else
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Health", -5)
						state:AddFeed("🛷 Wiped out HARD at the bottom! Snow went everywhere - up your jacket, in your boots, even in your ears! Hurt but... kinda worth it? 😂")
					end
				end,
			},
			{
				text = "❄️ SNOWBALL FIGHT!",
				effects = {},
				feedText = "War has been declared!",
				onResolve = function(state)
					local roll = math.random(1, 100)
					state.Flags = state.Flags or {}
					if roll <= 50 then
						state:ModifyStat("Happiness", 15)
						state:ModifyStat("Health", 3)
						state.Flags.competitive = true
						state:AddFeed("❄️ Your team DOMINATED! You built a snow fort AND won the snowball fight! The other team surrendered after your triple-throw combo!")
					else
						state:ModifyStat("Happiness", 8)
						state:AddFeed("❄️ Got absolutely PELTED but it was SO fun! Your face is frozen, your gloves are soaked, and you can't feel your toes. 10/10 would do again!")
					end
				end,
			},
			{
				text = "🎮 Stay inside with hot cocoa and games",
				effects = { Happiness = 8, Health = 2 },
				setFlags = { cozy = true, introvert = true },
				feedText = "🎮 Hot cocoa with marshmallows, blanket fort, and video games ALL DAY! No school, no worries. Pure bliss. Your parents let you stay in pajamas the entire day!",
			},
		},
	},
	{
		id = "child_dare_challenge",
		title = "😈 Truth or Dare!",
		emoji = "😈",
		text = function(state)
			local dares = {
				"Your friends are playing Truth or Dare. You chose DARE (obviously). Your friend grins evilly:\n\n'I dare you to ring the neighbor's doorbell and RUN!'",
				"Truth or Dare at recess! You picked DARE! Your friend challenges you:\n\n'I dare you to eat a WHOLE packet of hot sauce!'",
				"Sleepover Truth or Dare! You picked DARE!\n\n'I dare you to call your crush and say hi!'",
			}
			return dares[math.random(1, #dares)]
		end,
		question = "Do you do the dare?",
		minAge = 7, maxAge = 14,
		baseChance = 0.35,
		cooldown = 3,
		category = "childhood",
		tags = { "fun", "interactive", "social", "drama", "childhood" },
		choices = {
			{
				text = "😤 DO IT! Never back down from a dare!",
				effects = {},
				feedText = "Here goes nothing!",
				onResolve = function(state)
					local roll = math.random(1, 100)
					state.Flags = state.Flags or {}
					if roll <= 50 then
						state:ModifyStat("Happiness", 12)
						state.Flags.daredevil = true
						state.Flags.brave_kid = true
						state:AddFeed("😈 YOU DID IT!! Everyone went CRAZY! You're officially the bravest person in the friend group! LEGENDARY dare completion!")
					elseif roll <= 80 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("😈 You tried but it didn't go perfectly... Still, everyone respects you for having the guts to try!")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags.got_in_trouble = true
						state:AddFeed("😈 It went TERRIBLY WRONG! You got caught, got in trouble, and now you're grounded for a week. Friends think it was hilarious though...")
					end
				end,
			},
			{
				text = "🙅 No way! Switch to Truth",
				effects = { Happiness = -2 },
				feedText = "😈 'Boooo!' everyone yells. You switched to Truth. 'OK fine... who's your CRUSH?' Somehow this feels worse than the dare...",
			},
			{
				text = "😏 Counter-dare them instead!",
				effects = {},
				feedText = "Power move!",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state:ModifyStat("Happiness", 8)
					state.Flags.clever_kid = true
					state:AddFeed("😏 'I'll do YOUR dare if YOU do mine first!' They chickened out! Reverse psychology WIN! You're the smartest person in this friend group!")
				end,
			},
		},
	},
	{
		id = "child_lunchbox_trade",
		title = "🍱 Lunch Table Trading!",
		emoji = "🍱",
		text = "It's lunch time and the TRADING has begun! Everyone is swapping snacks like it's the stock market. Your mom packed you a bag of cookies and someone across the table is eyeing them HARD.\n\nThey offer you their juice box AND their fruit snacks for your cookies.",
		question = "Do you make the trade?",
		minAge = 5, maxAge = 12,
		baseChance = 0.35,
		cooldown = 3,
		category = "childhood",
		tags = { "fun", "interactive", "childhood", "social" },
		choices = {
			{
				text = "🤝 Deal! Fruit snacks are PREMIUM!",
				effects = { Happiness = 8 },
				setFlags = { good_negotiator = true },
				feedText = "🤝 DEAL DONE! Fruit snacks AND a juice box for cookies?! Everyone at the table says you won that trade! You're basically the Wolf of Lunch Street!",
			},
			{
				text = "📈 Counter-offer: cookies for fruit snacks AND their pudding!",
				effects = {},
				feedText = "Negotiating...",
				onResolve = function(state)
					local roll = math.random(1, 100)
					if roll <= 40 then
						state:ModifyStat("Happiness", 12)
						state.Flags = state.Flags or {}
						state.Flags.master_negotiator = true
						state.Flags.business_savvy = true
						state:AddFeed("📈 THEY ACCEPTED! Fruit snacks, juice box, AND pudding for your cookies?! Future business mogul right here! The table erupts in 'OOOOOH!'")
					else
						state:ModifyStat("Happiness", 3)
						state:AddFeed("📈 'No way, that's too much!' They walk away. You still have your cookies though. Could've been worse!")
					end
				end,
			},
			{
				text = "🍪 Nah, Mom's cookies are the BEST",
				effects = { Happiness = 5 },
				setFlags = { loyal = true },
				feedText = "🍪 You kept your cookies. Your mom makes the best cookies in the WORLD. No trade is worth giving those up. Smart choice!",
			},
		},
	},
	{
		id = "child_class_pet_escape",
		title = "🐹 Class Pet ESCAPE!",
		emoji = "🐹",
		text = "The class hamster escaped from its cage!! Everyone is screaming, standing on chairs, and the teacher is trying to stay calm. The hamster is zooming around the classroom at light speed!\n\nYou spot it heading toward the door. If it gets out, it's GONE!",
		question = "What do you do?!",
		minAge = 5, maxAge = 11,
		baseChance = 0.35,
		cooldown = 4,
		oneTime = true,
		category = "childhood",
		tags = { "fun", "interactive", "childhood", "animals" },
		choices = {
			{
				text = "🏃 Dive to block the door!",
				effects = {},
				feedText = "Hero dive!",
				onResolve = function(state)
					local roll = math.random(1, 100)
					state.Flags = state.Flags or {}
					if roll <= 60 then
						state:ModifyStat("Happiness", 15)
						state:ModifyStat("Health", -2)
						state.Flags.class_hero = true
						state.Flags.animal_lover = true
						state:AddFeed("🐹 HERO DIVE! You blocked the door just in time! The hamster ran right into your hands! The whole class CHEERED! The teacher made you 'Official Hamster Guardian' for the rest of the year!")
					else
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Health", -5)
						state:AddFeed("🐹 You dove but MISSED! Face-planted on the floor! The hamster escaped but someone else caught it in the hallway. Your chin hurts but at least you tried!")
					end
				end,
			},
			{
				text = "🧀 Use your lunch cheese as bait!",
				effects = {},
				feedText = "Setting the trap...",
				onResolve = function(state)
					state:ModifyStat("Happiness", 12)
					state:ModifyStat("Smarts", 3)
					state.Flags = state.Flags or {}
					state.Flags.clever_kid = true
					state.Flags.problem_solver = true
					state:AddFeed("🧀 GENIUS MOVE! You put cheese near the cage door and waited... the hamster came RIGHT to it! Teacher called you 'the smartest kid in class!' Brain over brawn!")
				end,
			},
			{
				text = "😱 Stand on your chair and scream",
				effects = { Happiness = -3 },
				feedText = "😱 You stood on your chair screaming with half the class. The teacher eventually caught the hamster. You were not very helpful. But honestly? Hamsters are surprisingly scary when they're zooming at you!",
			},
		},
	},
	{
		id = "child_talent_show_performance",
		title = "🎤 School Talent Show!",
		emoji = "🎤",
		text = "The school talent show is coming up and your teacher asked if anyone wants to perform. Your heart is pounding. Part of you REALLY wants to get up there... but what if you mess up in front of EVERYONE?",
		question = "Do you sign up?",
		minAge = 6, maxAge = 13,
		baseChance = 0.35,
		cooldown = 4,
		oneTime = true,
		category = "childhood",
		tags = { "fun", "interactive", "childhood", "performance" },
		choices = function(state)
			local flags = state.Flags or {}
			local hasMusicTalent = flags.talent_singing or flags.gifted_voice or flags.musical_talent or flags.choir_member
			local hasDanceTalent = flags.talent_dancing or flags.natural_dancer or flags.dance_team
			local hasComedy = flags.class_clown or flags.funny_kid
			
			local choices = {}
			
			if hasMusicTalent then
				table.insert(choices, {
					text = "🎵 Sing a song (you've got talent!)",
					effects = {},
					feedText = "Taking the stage...",
					onResolve = function(s)
						local roll = math.random(1, 100)
						s.Flags = s.Flags or {}
						if roll <= 70 then
							s:ModifyStat("Happiness", 20)
							s.Flags.performer = true
							s.Flags.talent_show_winner = true
							s:AddFeed("🎤 Standing OVATION!! You NAILED it! People were recording on their phones! You might have just discovered your calling! 🌟")
						else
							s:ModifyStat("Happiness", 5)
							s:AddFeed("🎤 A few voice cracks but you finished strong! The crowd clapped and your parents were SO proud. Not perfect but BRAVE!")
						end
					end,
				})
			end
			
			if hasDanceTalent then
				table.insert(choices, {
					text = "💃 Dance routine (show off your moves!)",
					effects = {},
					feedText = "Hitting the stage...",
					onResolve = function(s)
						local roll = math.random(1, 100)
						s.Flags = s.Flags or {}
						if roll <= 70 then
							s:ModifyStat("Happiness", 20)
							s.Flags.performer = true
							s.Flags.talent_show_winner = true
							s:AddFeed("💃 The crowd went WILD! Your dance moves had everyone on their feet! You even got an encore! SUPERSTAR moment!")
						else
							s:ModifyStat("Happiness", 5)
							s:AddFeed("💃 Tripped a little but recovered like a pro! The crowd loved your energy even if the moves weren't perfect!")
						end
					end,
				})
			end
			
			if hasComedy then
				table.insert(choices, {
					text = "😂 Tell jokes (make everyone laugh!)",
					effects = {},
					feedText = "Taking the mic...",
					onResolve = function(s)
						local roll = math.random(1, 100)
						s.Flags = s.Flags or {}
						if roll <= 60 then
							s:ModifyStat("Happiness", 18)
							s.Flags.comedian = true
							s.Flags.talent_show_winner = true
							s:AddFeed("😂 KILLED IT! The whole auditorium was DYING laughing! Teachers were laughing so hard they were crying! You're the class comedian OFFICIALLY!")
						else
							s:ModifyStat("Happiness", -5)
							s:AddFeed("😂 Tough crowd... a few laughs but mostly silence. Comedy is HARD. At least your friends thought you were funny!")
						end
					end,
				})
			end
			
			table.insert(choices, {
				text = "🎭 Do a magic trick",
				effects = {},
				feedText = "Preparing the trick...",
				onResolve = function(s)
					local roll = math.random(1, 100)
					s.Flags = s.Flags or {}
					if roll <= 50 then
						s:ModifyStat("Happiness", 15)
						s.Flags.performer = true
						s:AddFeed("🎭 The card trick WORKED! Everyone's mind was BLOWN! 'HOW DID YOU DO THAT?!' You'll never reveal your secrets! 🎩✨")
					else
						s:ModifyStat("Happiness", -3)
						s:AddFeed("🎭 The card fell out of your sleeve... everyone saw. Awkward silence, then laughter. At least they laughed WITH you (mostly).")
					end
				end,
			})
			
			table.insert(choices, {
				text = "😰 Too scared - just watch from the audience",
				effects = { Happiness = -2 },
				setFlags = { stage_fright = true },
				feedText = "😰 You watched from the audience. Some kids were amazing, some were disasters. You wonder what would've happened if you went up there...",
			})
			
			return choices
		end,
	},
}

return ChildhoodExpanded
