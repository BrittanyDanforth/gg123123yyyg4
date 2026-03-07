--[[
    Milestone Events
    Important life events that mark major transitions
    These are priority events that should trigger when conditions are met
]]

local Milestones = {}

Milestones.events = {
	-- ══════════════════════════════════════════════════════════════════════════════
	-- EARLY LIFE MILESTONES
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "stage_transition_toddler",
		title = "Growing Up Fast",
		emoji = "👧",
		text = "You're becoming a toddler! The world is getting bigger.",
		question = "What's your personality like?",
		minAge = 2, maxAge = 3,
		oneTime = true,
		priority = "high",
		isMilestone = true,

		-- META
		stage = "childhood",
		ageBand = "baby_toddler",
		category = "life_stage",
		milestoneKey = "STAGE_TODDLER",
		tags = { "core", "transition", "personality" },

		choices = {
			{ text = "Curious about everything", effects = { Smarts = 3, Happiness = 5 }, setFlags = { curious = true }, hintCareer = "science", feedText = "You want to explore everything!" },
			{ text = "Always making friends", effects = { Happiness = 7 }, setFlags = { social = true }, feedText = "You love being around people!" },
			{ text = "Quiet and observant", effects = { Smarts = 5 }, setFlags = { observant = true }, feedText = "You watch and learn." },
			{ text = "Little troublemaker", effects = { Happiness = 5 }, setFlags = { mischievous = true }, feedText = "You keep your parents on their toes!" },
		},
	},
	{
		id = "birth_story",
		title = "Your Origin Story",
		emoji = "📖",
		text = "Your parents told you about the day you were born.",
		-- CRITICAL FIX: Added text variations for birth story!
		textVariants = {
			"Your parents pull out the photo album. Time to hear about THE day.",
			"Your mom gets teary-eyed. 'Let me tell you about when you were born...'",
			"You asked where you came from. Time for the REAL story.",
			"Family dinner turns into storytime about your dramatic entrance into the world.",
			"You found your birth certificate. Questions arise. Parents explain.",
		},
		question = "What was special about your birth?",
		minAge = 3, maxAge = 5,
		oneTime = true,
		isMilestone = true,

		-- META
		stage = "childhood",
		ageBand = "early_childhood",
		category = "family",
		milestoneKey = "BIRTH_STORY",
		tags = { "family", "background", "identity" },

		choices = {
			{ text = "Born during a big storm", effects = { Happiness = 3 }, setFlags = { dramatic_birth = true }, feedText = "You came into the world with thunder and lightning!" },
			{ text = "Very easy delivery", effects = { Health = 3 }, setFlags = { easy_birth = true }, feedText = "You arrived smoothly into the world." },
			{ text = "Born on a holiday", effects = { Happiness = 5 }, setFlags = { holiday_birthday = true }, feedText = "Your birthday is always a double celebration!" },
			{ text = "Nearly didn't make it", effects = { Health = 3, Smarts = 2 }, setFlags = { fighter_from_birth = true }, feedText = "You've been a fighter since day one." },
		},
	},
	{
		id = "family_background",
		title = "Understanding Your Family",
		emoji = "👨‍👩‍👧‍👦",
		text = "You're starting to understand your family's situation.",
		-- CRITICAL FIX: Added text variations for family background!
		textVariants = {
			"You're old enough now to notice things. How your family lives compared to others.",
			"Your friend's house looks different from yours. You start asking questions.",
			"You overhear your parents talking about money. You're starting to understand.",
			"Looking around at other families, you realize yours is unique.",
			"You're curious about why some kids have more toys. Parents explain your family's situation.",
		},
		question = "What's your family like?",
		minAge = 4, maxAge = 6,
		oneTime = true,
		isMilestone = true,

		-- META
		stage = "childhood",
		ageBand = "early_childhood",
		category = "family",
		milestoneKey = "FAMILY_BACKGROUND",
		tags = { "family", "class", "upbringing" },

		choices = {
			{ text = "Wealthy and privileged", effects = { Money = 1000, Happiness = 3 }, setFlags = { wealthy_family = true }, feedText = "You grew up with advantages." },
			{ text = "Comfortable middle class", effects = { Money = 300, Happiness = 5 }, setFlags = { middle_class = true }, feedText = "A comfortable, stable upbringing." },
			{ text = "Working class, tight budget", effects = { Happiness = 3, Smarts = 2 }, setFlags = { working_class = true }, feedText = "You learned to value what you have." },
			{ text = "Single parent household", effects = { Smarts = 3 }, setFlags = { single_parent = true }, feedText = "Your parent worked extra hard for you." },
			{ text = "Big family with lots of siblings", effects = { Happiness = 5 }, setFlags = { has_siblings = true, big_family = true }, feedText = "Always someone to play with!" },
		},
	},

	-- ══════════════════════════════════════════════════════════════════════════════
	-- COMING OF AGE MILESTONES
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "turning_18",
		title = "You're 18! 🎉",
		emoji = "🎂",
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #TEXT-SIMPLE-1: Simplified text - removed confusing language!
		-- BUG: "selective service registration reminders is so boring and confusing"
		-- FIX: Made all text variations fun, relatable, and easy to understand!
		-- ═══════════════════════════════════════════════════════════════════════════════
		textVariants = {
			"You're 18! FINALLY AN ADULT! You can do so many things now - vote, sign contracts, get your own place! The world is yours!",
			"HAPPY 18TH BIRTHDAY! 🎉 Your parents look at you with pride. 'You're grown up now!' Mom says, tearing up. This is YOUR time!",
			"You blow out 18 candles and suddenly everything feels different. You can do adult stuff now! The possibilities are ENDLESS!",
			"18 YEARS OLD! You wake up expecting to feel different. You don't... but legally? EVERYTHING has changed. You're an adult now!",
			"The big 1-8! Your friends throw you an epic party. 'You survived being a kid!' someone shouts. Now the REAL adventure begins!",
			"You're finally 18! Time to figure out what you want to do with your life. College? Work? Travel? The choice is YOURS!",
			"EIGHTEEN! Your little sibling asks if you feel any different. You shrug. But inside? You're excited and nervous. This is it!",
			"Happy 18th! Your grandma gave you cash and said 'Buy something nice!' You're thinking... maybe save it? Or maybe not. You're an adult now!",
			"18! 🎂 Everyone keeps saying 'You're an adult now!' like it's supposed to mean something. But honestly? You're still just YOU. And that's okay!",
			"OFFICIALLY 18! You can vote, drive alone at night, and make your OWN decisions. No more asking for permission! Well... mostly.",
			"You're 18! Your parents made you a cake that says 'ADULT'. You have no idea what you're doing but you're excited to find out!",
			"The magic number! 18! You don't feel any different, but everyone treats you like you should have your life figured out. LOL. No pressure!",
		},
		text = "You're 18! You're officially an adult now!",
		questionVariants = {
			"How do you feel about being 18?",
			"What's your first move as an adult?",
			"Ready for this new chapter?",
			"How are you celebrating?",
			"What's next for you?",
		},
		question = "How do you feel about being 18?",
		minAge = 18, maxAge = 18,
		oneTime = true,
		priority = "high",
		isMilestone = true,

		-- META
		stage = "adult", -- transition into adult stage
		ageBand = "young_adult",
		category = "life_stage",
		milestoneKey = "TURNING_18",
		tags = { "core", "adulthood", "birthday" },

		choices = {
			{ text = "Ready to CONQUER the world! 💪", effects = { Happiness = 12 }, setFlags = { confident_adult = true, ambitious_start = true }, feedText = "Watch out world, here comes a BOSS! You're going to make this decade COUNT!" },
			{ text = "Nervous but cautiously optimistic", effects = { Happiness = 6, Smarts = 3 }, setFlags = { careful_adult = true }, feedText = "One step at a time. No need to rush. You'll figure it out." },
			{ text = "Register to vote - democracy time!", effects = { Smarts = 4, Happiness = 6 }, setFlags = { civic_minded = true, voter = true }, feedText = "First thing you did? Exercise your civic duty! Your vote counts!" },
			{ text = "Immediately make questionable adult decisions", effects = { Happiness = 8, Health = -2 }, setFlags = { wild_start = true }, feedText = "You celebrated by doing ALL the things you couldn't do before. Some you'll regret. Worth it?" },
			{ text = "Feel exactly the same, honestly", effects = { Happiness = 4, Smarts = 2 }, feedText = "Everyone hyped up 18 so much. But you're still just... you. That's okay." },
		},
	},
	{
		id = "driving_license",
		title = "Getting Your License",
		emoji = "🚗",
		-- CRITICAL FIX #FUN-6: Added text variations for DMV experience!
		textVariants = {
			"You're at the DMV for your driver's license test. The instructor looks like they've seen things. Terrible things. Specifically, they've seen teenagers drive.",
			"DMV DAY! The line was 2 hours long. You filled out forms wrong twice. But NOW you're in the car with a very tired-looking examiner. Deep breaths.",
			"The driving test examiner gets into the car and immediately checks their seatbelt. Three times. They grip the clipboard like a shield. 'Whenever you're ready,' they say unconvincingly.",
			"You've been dreaming of this moment! The DMV smell (paper and despair) fills your nostrils. The examiner approaches. They look at you. They sigh. 'Another one,' they mutter. Great start!",
			"Your DMV test is TODAY! You practiced parallel parking 100 times. Three-point turns until you saw them in your sleep. The examiner has a poker face. Impossible to read. Here we go.",
			"The DMV is PACKED. You watched three other teens fail before your turn. One cried. One hit a cone. One forgot how to start the car. YOU'VE GOT THIS. Probably. Maybe.",
			"The driving examiner introduces themselves with zero enthusiasm. They've been doing this for 20 years. 'Just drive normally,' they say. Nothing about this feels normal.",
			"You're finally taking your driving test! Your palms are sweating. The examiner smells like coffee and broken dreams. 'Put it in drive,' they say. Your whole future flashes before your eyes.",
		},
		text = "You're at the DMV for your driver's license test. The instructor looks strict.",
		questionVariants = {
			"What's your approach?",
			"How do you handle the test?",
			"Strategy for passing?",
		},
		question = "What's your approach?",
		minAge = 16, maxAge = 20,
		oneTime = true,
		isMilestone = true,
		-- CRITICAL FIX: Block if player already has a license from learning_to_drive event!
		blockedByFlags = { driver_license = true, has_license = true },

		-- META
		stage = "teen",
		ageBand = "teen_mid",
		category = "transport",
		milestoneKey = "DRIVING_LICENSE",
		tags = { "independence", "transport", "test" },

		-- CRITICAL FIX: Random outcomes based on stats, not player choice!
		choices = {
			{ 
				text = "Drive carefully and by the book", 
				effects = {},
				feedText = "You drove carefully...",
				onResolve = function(state)
					local baseChance = 0.70
					local smarts = state.Stats and state.Stats.Smarts or 50
					local health = state.Stats and state.Stats.Health or 50
					local bonus = ((smarts - 50) + (health - 50)) / 200
					if state.Flags and state.Flags.good_driver then bonus = bonus + 0.15 end
					
					if math.random() < (baseChance + bonus) then
						state:ModifyStat("Happiness", 10)
						state:ModifyStat("Smarts", 2)
						state.Flags = state.Flags or {}
						state.Flags.has_license = true
						state.Flags.good_driver = true
						state:AddFeed("🚗 You passed your driving test! Licensed driver!")
					else
						state:ModifyStat("Happiness", -4)
						state:AddFeed("🚗 You failed the test. Parallel parking was your downfall.")
					end
				end,
			},
			{ 
				text = "Try to impress with your skills", 
				effects = {},
				feedText = "You tried to show off...",
				onResolve = function(state)
					local baseChance = 0.45 -- riskier approach
					local smarts = state.Stats and state.Stats.Smarts or 50
					local bonus = (smarts - 50) / 150
					
					if math.random() < (baseChance + bonus) then
						state:ModifyStat("Happiness", 12)
						state.Flags = state.Flags or {}
						state.Flags.has_license = true
						state.Flags.confident_driver = true
						state:AddFeed("🚗 The instructor was impressed! Perfect score, licensed!")
					else
						state:ModifyStat("Happiness", -6)
						state:AddFeed("🚗 Showing off backfired. Failed! The instructor was not amused.")
					end
				end,
			},
			{ 
				text = "Hope for the best, wing it", 
				effects = {},
				feedText = "You went in unprepared...",
				onResolve = function(state)
					local baseChance = 0.550 -- bad approach
					if state.Flags and state.Flags.good_driver then baseChance = 0.50 end
					
					if math.random() < baseChance then
						state:ModifyStat("Happiness", 8)
						state.Flags = state.Flags or {}
						state.Flags.has_license = true
						state:AddFeed("🚗 Somehow you passed winging it! Lucky day!")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🚗 You weren't prepared enough. Failed the test.")
					end
				end,
			},
			{ 
				text = "Skip it - public transport works fine", 
				effects = { },
				feedText = "You decided not to get a license. Public transport it is!",
			},
		},
	},
	{
		id = "first_car",
		title = "First Set of Wheels",
		emoji = "🚙",
		textVariants = {
			"You're getting your first car!",
			"Time to hit the open road! You need your own set of wheels.",
			"Freedom on four wheels awaits. Time to get a car!",
			"No more bumming rides. It's time to get your OWN car.",
			"The bus schedule is getting old. You're ready for your first car!",
			"Uber costs are adding up. Maybe it's time to invest in a vehicle?",
			"That new car smell is calling your name. Time to shop!",
			"You've been walking everywhere. Your feet are tired. Car time!",
		},
		text = "You're getting your first car!",
		question = "What kind of car?",
		minAge = 16, maxAge = 25,
		oneTime = true,
		requiresFlags = { has_license = true },
		blockedByFlags = { has_car = true, has_vehicle = true, car_owner = true, in_prison = true },
		-- CRITICAL FIX: Need at least some money or a generous family!
		eligibility = function(state)
			-- Either has enough for cheapest car OR might get a family gift
			local money = state.Money or 0
			-- $200 minimum or family might help
			return money >= 200 or true -- Family gift option always available
		end,

		-- META
		stage = "teen",
		ageBand = "late_teen",
		category = "transport",
		milestoneKey = "FIRST_CAR",
		tags = { "transport", "money", "independence" },

		choices = {
			{
				text = "A beat-up used car ($500)",
				effects = { Happiness = 7, Money = -500 },
				setFlags = { has_car = true, has_vehicle = true },
				eligibility = function(state) return (state.Money or 0) >= 500, "💸 Need $500 for a car" end,
				feedText = "🚙 It's not pretty, but it's yours!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Vehicles", {
							id = "beater_car_" .. tostring(state.Age or 0),
							name = "Beat-up Used Car",
							emoji = "🚙",
							price = 500,
							value = 400,
							condition = 35,
							isEventAcquired = true,
						})
					end
				end,
			},
			{
				text = "A cheap junker ($200)",
				effects = { Happiness = 5, Money = -200 },
				setFlags = { has_car = true, has_vehicle = true },
				eligibility = function(state) return (state.Money or 0) >= 200, "💸 Need $200 for a car" end,
				feedText = "🚙 It barely runs, but wheels are wheels!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Vehicles", {
							id = "junker_car_" .. tostring(state.Age or 0),
							name = "Barely Running Junker",
							emoji = "🚙",
							price = 200,
							value = 100,
							condition = 15,
							isEventAcquired = true,
						})
					end
				end,
			},
			{
				text = "Borrow parents' old car",
				effects = { Happiness = 3 },
				setFlags = { has_car = true, has_vehicle = true, owes_parents = true },
				feedText = "🚙 Parents loaned you the old family car. You owe them!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Vehicles", {
							id = "loaner_car_" .. tostring(state.Age or 0),
							name = "Parents' Loaner Car",
							emoji = "🚙",
							price = 0,
							value = 800,
							condition = 40,
							isEventAcquired = true,
						})
					end
				end,
			},
			{
				text = "A decent reliable car ($3,000)",
				effects = { Happiness = 8, Money = -3000 },
				setFlags = { has_car = true, has_vehicle = true },
				eligibility = function(state) return (state.Money or 0) >= 3000, "💸 Need $3,000 for reliable car" end,
				feedText = "🚗 A solid first car!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Vehicles", {
							id = "reliable_car_" .. tostring(state.Age or 0),
							name = "Reliable Used Car",
							emoji = "🚗",
							price = 3000,
							value = 2500,
							condition = 65,
							isEventAcquired = true,
						})
					end
				end,
			},
			{
				text = "A gift from family",
				effects = { Happiness = 10 },
				setFlags = { has_car = true, has_vehicle = true },
				feedText = "Your family helped you get a car!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Vehicles", {
							id = "gift_car_" .. tostring(state.Age or 0),
							name = "Family Gift Car",
							emoji = "🚗",
							price = 0,
							value = 5000,
							condition = 70,
							isEventAcquired = true,
						})
					end
				end,
			},
			{
				text = "Saving up for something better",
				effects = { Money = 200 },
				feedText = "You're waiting for the right one.",
			},
		},
	},

	-- ══════════════════════════════════════════════════════════════════════════════
	-- EDUCATION MILESTONES
	-- ══════════════════════════════════════════════════════════════════════════════

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Community College Graduation Event
	-- User bug: "When I finish community college I get random degree, no choices"
	-- This event triggers when completing community college and gives player choices
	-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "community_college_graduation",
		title = "🎓 Community College Graduation!",
		emoji = "🎓",
		text = function(state)
			local institution = (state.Flags and state.Flags.graduation_institution) or "City Community College"
			local gpa = (state.EducationData and state.EducationData.GPA) or 3.0
			return string.format("Congratulations! You've completed your studies at %s with a %.2f GPA. You've earned your Associate's Degree! What would you like to do next?", institution, gpa)
		end,
		question = "What's your next step?",
		minAge = 19, maxAge = 30,
		oneTime = true,
		priority = "critical", -- High priority so it shows before other events
		isMilestone = true,

		eligibility = function(state)
			local flags = state.Flags or {}
			
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Cannot graduate while in jail!
			-- User bug: "WHEN I GOT OUT OF JAIL I LEGIT GRADUATED INSTANTLY"
			-- ═══════════════════════════════════════════════════════════════════════════════
			if state.InJail or flags.in_prison or flags.incarcerated then
				return false, "Cannot graduate while incarcerated"
			end
			
			-- CRITICAL FIX: Cannot graduate if education is suspended!
			local eduData = state.EducationData or {}
			if eduData.Status == "suspended" then
				return false, "Education is suspended"
			end
			
			-- CRITICAL FIX: Cannot graduate if education_suspended_by_jail flag is set
			if flags.education_suspended_by_jail then
				return false, "Education suspended due to incarceration"
			end
			
			-- Must be ready to graduate from community college
			if not flags.ready_to_graduate then
				return false, "Not ready to graduate"
			end
			if flags.graduation_level ~= "community" then
				return false, "Not community college"
			end
			return true
		end,

		-- META
		stage = "adult",
		ageBand = "young_adult",
		category = "graduation",
		milestoneKey = "COMMUNITY_COLLEGE_GRADUATION",
		tags = { "college", "degree", "career_setup", "associates" },

		onComplete = function(state, choice, eventDef, outcome)
			-- Complete the graduation
			state.Education = "community"
			state.Flags = state.Flags or {}
			state.Flags.college_graduate = true
			state.Flags.has_associates = true
			state.Flags.has_degree = true
			state.Flags.associates_degree = true

			-- Clear enrollment flags
			state.Flags.in_college = nil
			state.Flags.college_student = nil
			state.Flags.college_bound = nil
			state.Flags.community_college_student = nil
			state.Flags.ready_to_graduate = nil
			state.Flags.graduation_level = nil
			state.Flags.graduation_institution = nil
			state.Flags.graduation_degree = nil

			-- Update EducationData
			if state.EducationData then
				state.EducationData.Status = "completed"
				state.EducationData.CompletedLevel = "community"
				state.EducationData.CompletedOn = state.Age
			end

			-- Store in DegreesEarned
			state.DegreesEarned = state.DegreesEarned or {}
			local institution = (state.EducationData and state.EducationData.Institution) or "City Community College"
			local gpa = (state.EducationData and state.EducationData.FinalGPA) or 3.0
			table.insert(state.DegreesEarned, {
				degree = "Associate's Degree",
				institution = institution,
				year = state.Year,
				level = "community",
				gpa = gpa,
			})
		end,

		choices = {
			{
				text = "🎓 Transfer to 4-year university",
				effects = { Happiness = 10, Smarts = 5 },
				setFlags = { continuing_education = true, transfer_student = true },
				feedText = "You're transferring to a 4-year university! Bachelor's degree here we come!",
				eligibility = function(state)
					return true -- Anyone can transfer
				end,
				onResolve = function(state)
					-- Set up for university enrollment
					state.Flags.wants_bachelor = true
					state.Flags.transfer_student = true
					if state.AddFeed then
						state:AddFeed("🎓 Graduated with Associate's! Now pursuing a Bachelor's degree!")
					end
				end,
			},
			{
				text = "💼 Enter the workforce",
				effects = { Happiness = 8, Money = 500 },
				setFlags = { workforce_ready = true },
				feedText = "Time to start your career! Associate's in hand!",
				onResolve = function(state)
					state.Flags.job_hunting = true
					if state.AddFeed then
						state:AddFeed("🎓 Graduated from community college! Ready to work!")
					end
				end,
			},
			{
				text = "📚 Take a gap year first",
				effects = { Happiness = 12, Health = 5 },
				setFlags = { gap_year = true },
				feedText = "Taking time to figure out what's next.",
				onResolve = function(state)
					state.Flags.on_gap_year = true
					if state.AddFeed then
						state:AddFeed("🎓 Graduated! Taking time to explore options.")
					end
				end,
			},
			{
				text = "🔧 Go to trade school",
				effects = { Happiness = 8, Smarts = 3 },
				setFlags = { wants_trade = true },
				feedText = "Learning a skilled trade!",
				eligibility = function(state)
					return true
				end,
				onResolve = function(state)
					state.Flags.wants_trade_school = true
					if state.AddFeed then
						state:AddFeed("🎓 Graduated! Now learning a trade!")
					end
				end,
			},
		},
	},
	{
		id = "college_graduation",
		title = "🎓 College Graduation!",
		emoji = "🎓",
		-- CRITICAL FIX: Dynamic text based on player situation
		-- User complaint: "WHY DOES IT SAY SAME THING FOR EVERYONE"
		text = function(state)
			local flags = state.Flags or {}
			local isRoyal = flags.is_royalty or flags.born_royal
			local hasScholarship = flags.has_scholarship or flags.full_scholarship or flags.academic_scholarship
			local hadLoans = (state.EducationData and state.EducationData.Debt and state.EducationData.Debt > 0)
			local institutionName = (state.EducationData and state.EducationData.Institution) or "the university"
			local degreeName = (state.EducationData and state.EducationData.Degree) or "Bachelor's Degree"
			
			-- Never show "High School" for a college graduation
			local instLower = institutionName:lower()
			if instLower:find("high school") or instLower:find("elementary") or instLower:find("middle school") then
				institutionName = "the university"
			end
			
			if isRoyal then
				return string.format("The royal family watched proudly as you received your %s from %s! Press coverage was extensive. You've proven that royalty can excel academically.", degreeName, institutionName)
			elseif hasScholarship then
				return string.format("Your academic excellence paid off! You graduated from %s debt-free thanks to your scholarship. Your hard work and dedication were recognized. %s earned!", institutionName, degreeName)
			elseif hadLoans then
				return string.format("You did it! Years of studying at %s and a %s in your hands. Yes, there's student debt, but your education was worth it. Time to start your career!", institutionName, degreeName)
			else
				return string.format("Graduation day at %s! Years of hard work, late nights, and growth. You made it! %s earned. The future awaits.", institutionName, degreeName)
			end
		end,
		question = "How do you feel about graduating?",
		minAge = 21, maxAge = 26,
		oneTime = true,
		priority = "high",
		isMilestone = true,
		requiresFlags = { college_bound = true },
		
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Ensure player has actually BEEN in college long enough!
		-- User bug: "SAID I GRADUATED FROM COLLEGE BUT AT 18 I DIDNT GET ASKD GO TO COLLEGE"
		-- If player just enrolled, they shouldn't graduate immediately!
		-- Check EducationData or require they've been in college at least 3 years.
		-- ═══════════════════════════════════════════════════════════════════════════════
		eligibility = function(state)
			local flags = state.Flags or {}

			if state.InJail or flags.in_prison or flags.incarcerated then
				return false, "Cannot graduate while incarcerated"
			end
			
			local eduData = state.EducationData or {}
			if eduData.Status == "suspended" then
				return false, "Education is suspended"
			end
			
			if flags.education_suspended_by_jail then
				return false, "Education suspended due to incarceration"
			end

			if flags.is_royalty or flags.born_royal or flags.royalty or flags.royal_family then
				return false, "Royalty has royal-specific graduation"
			end

			-- Already graduated from college? Don't fire again
			if flags.college_graduate or flags.has_bachelors or flags.college_grad then
				return false, "Already graduated from college"
			end

			-- Must have actually been enrolled in a college-level program
			-- college_bound flag alone isn't enough - they might have never enrolled
			local level = eduData.Level or ""
			local levelLower = level:lower()
			local isCollegeLevel = levelLower == "bachelor" or levelLower == "community" 
				or levelLower == "trade" or levelLower == "bootcamp"
			local hasCollegeHistory = flags.in_college or flags.college_student 
				or flags.university_student or flags.enrolled_college

			if not isCollegeLevel and not hasCollegeHistory then
				-- Check DegreesEarned as final fallback
				local hasDegree = state.DegreesEarned and #state.DegreesEarned > 0
				if not hasDegree then
					return false, "Never actually enrolled in college"
				end
			end

			if levelLower == "community" then
				return false, "Community college uses different event"
			end

			-- Trade school and bootcamp are NOT college degrees
			if levelLower == "trade" or levelLower == "bootcamp" then
				return false, "Trade/bootcamp uses auto-graduation"
			end

			-- Check if actually completed via EducationData
			if eduData.Status == "completed" and isCollegeLevel and levelLower ~= "high_school" then
				return true
			end

			local progress = eduData.Progress or 0
			if progress >= 100 and isCollegeLevel then
				return true
			end

			local enrolledAge = eduData.EnrollmentAge
			local duration = eduData.Duration or 4
			local currentAge = state.Age or 0
			if enrolledAge and isCollegeLevel then
				local yearsInSchool = currentAge - enrolledAge
				if yearsInSchool < duration then
					return false, string.format("Still in college (%d/%d years)", yearsInSchool, duration)
				end
				return true
			end

			if currentAge < 22 then
				return false, "Too early to graduate"
			end

			return false, "No college enrollment data"
		end,

		-- META
		stage = "adult",
		ageBand = "young_adult",
		-- CRITICAL FIX #10: Added "graduation" category for gold event card
		category = "graduation",
		milestoneKey = "COLLEGE_GRADUATION",
		tags = { "college", "degree", "career_setup" },
		careerTags = { "career_general" },

		-- onComplete ensures Education is always set after any choice
		onComplete = function(state, choice, eventDef, outcome)
			state.Education = "bachelor"
			state.Flags = state.Flags or {}
			state.Flags.college_grad = true
			state.Flags.bachelor_degree = true
			state.Flags.college_graduate = true
			state.Flags.has_degree = true
			state.Flags.has_bachelors = true
			state.Flags.has_ged_or_diploma = true

			-- Clear ALL enrollment flags
			state.Flags.in_college = nil
			state.Flags.college_student = nil
			state.Flags.enrolled_college = nil
			state.Flags.college_bound = nil
			state.Flags.university_student = nil
			state.Flags.in_university = nil

			-- CRITICAL FIX: Clear ready_to_graduate flags
			state.Flags.ready_to_graduate = nil
			state.Flags.graduation_level = nil
			state.Flags.graduation_institution = nil
			state.Flags.graduation_degree = nil

			-- Update EducationData
			if state.EducationData then
				state.EducationData.Status = "completed"
				state.EducationData.CompletedLevel = "bachelor"
				state.EducationData.CompletedOn = state.Age
			end

			-- Store in DegreesEarned
			state.DegreesEarned = state.DegreesEarned or {}
			local institution = (state.EducationData and state.EducationData.Institution) or "State University"
			local gpa = (state.EducationData and state.EducationData.FinalGPA) or 3.0
			table.insert(state.DegreesEarned, {
				degree = "Bachelor's Degree",
				institution = institution,
				year = state.Year,
				level = "bachelor",
				gpa = gpa,
			})
		end,
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Simplified choices - removed duplicate grad school funding options!
		-- User complaint: "7 options with duplicate stuff like grad school scholarship, pay, loans"
		-- 
		-- Now we have 4 clean options:
		-- 1. Emotional response (proud)
		-- 2. Continue to grad school (triggers grad_school_enrollment next)
		-- 3. Enter workforce immediately
		-- 4. Take a break / gap year
		--
		-- Funding choice (scholarship vs loans) is now handled in grad_school_enrollment
		-- where player picks the actual program (Master's, Law, Medical, PhD)
		-- ═══════════════════════════════════════════════════════════════════════════════
		choices = {
			{
				text = "🎉 Proud and ready for my career!",
				effects = { Happiness = 15, Smarts = 5 },
				setFlags = { college_grad = true, bachelor_degree = true },
				feedText = "You graduated college! Bachelor's degree earned! Time to start your career!",
			},
		{
			text = "📚 Continue to more education",
			effects = { Smarts = 5, Happiness = 5 },
			setFlags = { college_grad = true, bachelor_degree = true, grad_school = true, pursuing_graduate = true },
			feedText = "Time to pick a graduate program!",
			-- Triggers grad_school_enrollment event next year where player picks program + funding
		},
			{
				text = "💼 Enter workforce with my degree",
				effects = { Happiness = 8 },
				setFlags = { college_grad = true, bachelor_degree = true, workforce_ready = true },
				feedText = "Ready to start earning! Bachelor's degree in hand!",
			},
			{
				text = "🌍 Take a gap year first",
				effects = { Happiness = 10, Health = 3 },
				setFlags = { college_grad = true, bachelor_degree = true, gap_year = true, post_grad_break = true },
				feedText = "Taking time to travel and figure out your next move!",
			},
		},
	},
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Grad School Enrollment Event
	-- This event triggers AFTER college graduation when player chooses grad school
	-- It lets them PICK what type of grad school BEFORE enrolling (BitLife-style)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "grad_school_enrollment",
		title = "🎓 Graduate School Application",
		emoji = "🎓",
		text = function(state)
			local hasLoans = state.Flags and state.Flags.has_student_loans
			if hasLoans then
				return "You've decided to continue your education with student loans. Time to choose your graduate program! Each path has different costs, durations, and career outcomes."
			else
				return "Congratulations on deciding to pursue graduate education! Time to choose your path. Each program has different requirements, costs, and career opportunities."
			end
		end,
		question = "Which graduate program will you pursue?",
		minAge = 21, maxAge = 30,
		oneTime = true,
		priority = "critical",
		isMilestone = true,
		category = "education",

		-- Only trigger if player chose grad school but hasn't enrolled yet
		eligibility = function(state)
			local flags = state.Flags or {}
			-- Must have chosen grad school
			if not flags.grad_school and not flags.pursuing_graduate then
				return false, "Didn't choose grad school"
			end
			-- Must NOT already be enrolled in grad school
			if flags.in_grad_school or flags.enrolled_grad_school then
				return false, "Already enrolled"
			end
			-- Must NOT already have an advanced degree
			if flags.advanced_degree or flags.masters_degree or flags.law_degree or flags.medical_degree or flags.doctorate then
				return false, "Already has advanced degree"
			end
			-- Check EducationData - if already enrolled in grad level, skip
			local eduData = state.EducationData or {}
			local level = eduData.Level or ""
			if level == "master" or level == "law" or level == "medical" or level == "phd" or level == "doctorate" then
				if eduData.Status == "enrolled" then
					return false, "Already enrolled in grad school"
				end
			end
			return true
		end,

		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Dynamic choices based on player's smarts/GPA for scholarships
		-- High-achieving students (80+ smarts) get full scholarships
		-- Good students (70-79) get partial scholarships (50% off)
		-- Others pay full price via loans
		-- ═══════════════════════════════════════════════════════════════════════════════
		choices = function(state)
			local smarts = (state.Stats and state.Stats.Smarts) or 50
			local gpa = (state.EducationData and state.EducationData.FinalGPA) or 3.0
			local hasFullScholarship = smarts >= 80 or gpa >= 3.8
			local hasPartialScholarship = smarts >= 70 or gpa >= 3.5
			
			-- Helper to calculate debt based on scholarship status
			local function calcDebt(baseCost)
				if hasFullScholarship then return 0 end
				if hasPartialScholarship then return math.floor(baseCost * 0.5) end
				return baseCost
			end
			
			-- Helper to get scholarship text
			local function scholarshipText(baseCost)
				if hasFullScholarship then
					return "🎓 FULL SCHOLARSHIP!"
				elseif hasPartialScholarship then
					return string.format("🎓 50%% scholarship! ($%dK debt)", calcDebt(baseCost) / 1000)
				else
					return string.format("$%dK debt", baseCost / 1000)
				end
			end
			
			return {
				{
					index = 1,
					text = string.format("📚 Master's Degree (2 years) - %s", scholarshipText(60000)),
					effects = { Smarts = 3 },
					feedText = hasFullScholarship and "Full scholarship for your Master's!" or "You enrolled in a Master's program!",
					onResolve = function(state)
						local debt = calcDebt(60000)
						state.EducationData = state.EducationData or {}
						state.EducationData.Status = "enrolled"
						state.EducationData.Level = "master"
						state.EducationData.Institution = "Graduate School"
						state.EducationData.Degree = "Master's Degree"
						state.EducationData.Progress = 0
						state.EducationData.Duration = 2
						state.EducationData.EnrollmentAge = state.Age
						if debt > 0 then
							state.EducationData.Debt = (state.EducationData.Debt or 0) + debt
						end
						state.Flags = state.Flags or {}
						state.Flags.in_grad_school = true
						state.Flags.enrolled_grad_school = true
						state.Flags.grad_school_type = "master"
						state.Flags.grad_school = nil
						state.Flags.pursuing_graduate = nil
						if hasFullScholarship then
							state.Flags.has_grad_scholarship = true
						end
						if state.AddFeed then
							if debt == 0 then
								state:AddFeed("📚 Full scholarship! Started your Master's program debt-free!")
							else
								state:AddFeed(string.format("📚 Started your Master's program! Debt: $%d", debt))
							end
						end
					end,
				},
				{
					index = 2,
					text = string.format("⚖️ Law School (3 years) - %s", scholarshipText(150000)),
					effects = { Smarts = 3 },
					feedText = "You enrolled in Law School!",
					eligibility = function(state)
						local s = (state.Stats and state.Stats.Smarts) or 50
						return s >= 60, "Need 60+ Smarts for Law School"
					end,
					onResolve = function(state)
						local debt = calcDebt(150000)
						state.EducationData = state.EducationData or {}
						state.EducationData.Status = "enrolled"
						state.EducationData.Level = "law"
						state.EducationData.Institution = "Law School"
						state.EducationData.Degree = "Juris Doctor (J.D.)"
						state.EducationData.Progress = 0
						state.EducationData.Duration = 3
						state.EducationData.EnrollmentAge = state.Age
						if debt > 0 then
							state.EducationData.Debt = (state.EducationData.Debt or 0) + debt
						end
						state.Flags = state.Flags or {}
						state.Flags.in_grad_school = true
						state.Flags.enrolled_grad_school = true
						state.Flags.grad_school_type = "law"
						state.Flags.in_law_school = true
						state.Flags.grad_school = nil
						state.Flags.pursuing_graduate = nil
						if hasFullScholarship then
							state.Flags.has_grad_scholarship = true
						end
						if state.AddFeed then
							if debt == 0 then
								state:AddFeed("⚖️ Full scholarship! Started Law School debt-free!")
							else
								state:AddFeed(string.format("⚖️ Started Law School! Debt: $%d", debt))
							end
						end
					end,
				},
				{
					index = 3,
					text = string.format("🏥 Medical School (4 years) - %s", scholarshipText(200000)),
					effects = { Smarts = 3 },
					feedText = "You enrolled in Medical School!",
					eligibility = function(state)
						local s = (state.Stats and state.Stats.Smarts) or 50
						return s >= 70, "Need 70+ Smarts for Medical School"
					end,
					onResolve = function(state)
						local debt = calcDebt(200000)
						state.EducationData = state.EducationData or {}
						state.EducationData.Status = "enrolled"
						state.EducationData.Level = "medical"
						state.EducationData.Institution = "Medical School"
						state.EducationData.Degree = "Doctor of Medicine (M.D.)"
						state.EducationData.Progress = 0
						state.EducationData.Duration = 4
						state.EducationData.EnrollmentAge = state.Age
						if debt > 0 then
							state.EducationData.Debt = (state.EducationData.Debt or 0) + debt
						end
						state.Flags = state.Flags or {}
						state.Flags.in_grad_school = true
						state.Flags.enrolled_grad_school = true
						state.Flags.grad_school_type = "medical"
						state.Flags.in_medical_school = true
						state.Flags.grad_school = nil
						state.Flags.pursuing_graduate = nil
						if hasFullScholarship then
							state.Flags.has_grad_scholarship = true
						end
						if state.AddFeed then
							if debt == 0 then
								state:AddFeed("🏥 Full scholarship! Started Medical School debt-free!")
							else
								state:AddFeed(string.format("🏥 Started Medical School! Debt: $%d", debt))
							end
						end
					end,
				},
				{
					index = 4,
					text = "🔬 PhD Program (5 years) - Stipend, NO DEBT!",
					effects = { Smarts = 5 },
					feedText = "You enrolled in a PhD program with full funding!",
					eligibility = function(state)
						local s = (state.Stats and state.Stats.Smarts) or 50
						return s >= 75, "Need 75+ Smarts for PhD program"
					end,
					onResolve = function(state)
						state.EducationData = state.EducationData or {}
						state.EducationData.Status = "enrolled"
						state.EducationData.Level = "phd"
						state.EducationData.Institution = "Graduate Research University"
						state.EducationData.Degree = "Doctor of Philosophy (Ph.D.)"
						state.EducationData.Progress = 0
						state.EducationData.Duration = 5
						state.EducationData.EnrollmentAge = state.Age
						-- PhD programs provide stipends, no debt added
						state.Flags = state.Flags or {}
						state.Flags.in_grad_school = true
						state.Flags.enrolled_grad_school = true
						state.Flags.grad_school_type = "phd"
						state.Flags.in_phd_program = true
						state.Flags.grad_school = nil
						state.Flags.pursuing_graduate = nil
						state.Flags.has_grad_scholarship = true
						if state.AddFeed then
							state:AddFeed("🔬 Started your PhD with full funding! 5 years of research with a stipend.")
						end
					end,
				},
				{
					index = 5,
					text = "🤔 Actually, skip grad school for now",
					effects = { Happiness = 5 },
					feedText = "You decided to enter the workforce instead.",
					onResolve = function(state)
						state.Flags = state.Flags or {}
						state.Flags.grad_school = nil
						state.Flags.pursuing_graduate = nil
						state.Flags.skipped_grad_school = true
						if state.AddFeed then
							state:AddFeed("💼 Changed your mind about grad school. Time to start your career!")
						end
					end,
				},
			}
		end,
	},

	-- ══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Grad School Graduation Event
	-- This triggers when player COMPLETES their grad program (progress >= 100%)
	-- NOT just when they have the grad_school flag!
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "grad_school_complete",
		title = "🎓 Graduate School Graduation!",
		emoji = "🎓",
		text = function(state)
			local eduData = state.EducationData or {}
			local level = eduData.Level or "master"
			local institution = eduData.Institution or "Graduate School"
			local gpa = eduData.GPA or eduData.FinalGPA or 3.5

			if level == "law" then
				return string.format("After years of grueling study at %s, you've earned your Juris Doctor! Time to take the bar exam and begin your legal career. GPA: %.2f", institution, gpa)
			elseif level == "medical" then
				return string.format("You did it! After 4 intense years at %s, you've earned your M.D.! Residency awaits. GPA: %.2f", institution, gpa)
			elseif level == "phd" or level == "doctorate" then
				return string.format("Dr. %s! After years of research at %s, you've defended your dissertation and earned your PhD! GPA: %.2f", state.Name or "You", institution, gpa)
			else
				return string.format("Congratulations! You've completed your Master's degree at %s! Your advanced education opens new career doors. GPA: %.2f", institution, gpa)
			end
		end,
		question = "How do you feel about completing your advanced degree?",
		minAge = 23, maxAge = 40,
		oneTime = true,
		priority = "critical",
		isMilestone = true,
		category = "graduation",

		-- CRITICAL FIX: Only trigger when actually GRADUATED from grad school
		eligibility = function(state)
			local flags = state.Flags or {}

			-- Check for ready_to_graduate flag with grad school level
			if flags.ready_to_graduate then
				local gradLevel = flags.graduation_level or ""
				if gradLevel == "master" or gradLevel == "law" or gradLevel == "medical" or gradLevel == "phd" or gradLevel == "doctorate" then
					return true
				end
			end

			-- Must be enrolled in grad school
			if not flags.in_grad_school and not flags.enrolled_grad_school then
				return false, "Not in grad school"
			end

			-- Check EducationData progress
			local eduData = state.EducationData or {}
			local level = eduData.Level or ""
			local progress = eduData.Progress or 0

			-- Must be a grad school level
			if level ~= "master" and level ~= "law" and level ~= "medical" and level ~= "phd" and level ~= "doctorate" then
				return false, "Not in grad school program"
			end

			-- Must have completed the program (progress >= 100)
			if progress < 100 then
				return false, string.format("Still in school (%.0f%% complete)", progress)
			end

			return true
		end,

		-- META
		stage = "adult",
		ageBand = "young_adult",
		milestoneKey = "GRAD_SCHOOL_COMPLETE",
		tags = { "graduate_school", "degree", "career_setup" },
		careerTags = { "science", "law", "medical", "education" },

		-- onComplete handles the graduation
		onComplete = function(state, choice, eventDef, outcome)
			local eduData = state.EducationData or {}
			local level = eduData.Level or "master"
			local institution = eduData.Institution or "Graduate School"
			local gpa = eduData.GPA or eduData.FinalGPA or 3.5

			-- Set Education to the completed level
			state.Education = level

			-- Set appropriate flags based on degree type
			state.Flags = state.Flags or {}
			state.Flags.advanced_degree = true
			state.Flags.grad_school_complete = true

			if level == "master" then
				state.Flags.masters_degree = true
				state.Flags.has_masters = true
			elseif level == "law" then
				state.Flags.law_degree = true
				state.Flags.passed_bar = true
				state.Flags.is_lawyer = true
			elseif level == "medical" then
				state.Flags.medical_degree = true
				state.Flags.is_doctor = true
			elseif level == "phd" or level == "doctorate" then
				state.Flags.doctorate = true
				state.Flags.phd = true
				state.Flags.has_phd = true
			end

			-- Clear enrollment flags
			state.Flags.in_grad_school = nil
			state.Flags.enrolled_grad_school = nil
			state.Flags.grad_school_type = nil
			state.Flags.in_law_school = nil
			state.Flags.in_medical_school = nil
			state.Flags.in_phd_program = nil
			state.Flags.ready_to_graduate = nil
			state.Flags.graduation_level = nil
			state.Flags.graduation_institution = nil
			state.Flags.graduation_degree = nil

			-- Update EducationData
			eduData.Status = "completed"
			eduData.CompletedLevel = level
			eduData.CompletedOn = state.Age
			eduData.FinalGPA = gpa

			-- Add to DegreesEarned
			state.DegreesEarned = state.DegreesEarned or {}
			local degreeNames = {
				master = "Master's Degree",
				law = "Juris Doctor (J.D.)",
				medical = "Doctor of Medicine (M.D.)",
				phd = "Doctor of Philosophy (Ph.D.)",
				doctorate = "Doctor of Philosophy (Ph.D.)",
			}
			table.insert(state.DegreesEarned, {
				degree = degreeNames[level] or "Advanced Degree",
				institution = institution,
				year = state.Year,
				level = level,
				gpa = gpa,
			})
		end,

		choices = {
			{
				text = "Proud of my achievement!",
				effects = { Happiness = 15, Smarts = 5 },
				feedText = "You graduated with your advanced degree!",
			},
			{
				text = "Ready to start my career",
				effects = { Happiness = 10, Smarts = 3 },
				feedText = "Time to put that degree to work!",
			},
			{
				text = "Exhausted but accomplished",
				effects = { Happiness = 8, Smarts = 2 },
				feedText = "Grad school was tough, but you made it!",
			},
			{
				text = "Already planning more education",
				effects = { Smarts = 8, Happiness = 5 },
				setFlags = { lifelong_learner = true },
				feedText = "The pursuit of knowledge never ends!",
			},
		},
	},

	-- ══════════════════════════════════════════════════════════════════════════════
	-- CAREER MILESTONES
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "first_real_job",
		title = "Time to Start Working?",
		emoji = "💼",
		-- CRITICAL FIX: Changed from "you got a job" to asking if player WANTS a job
		textVariants = {
			"You're an adult now. It might be time to enter the workforce.",
			"Your parents are dropping hints. 'So... any job prospects?'",
			"Bills are coming. Reality is hitting. Time to think about work.",
			"Your friends all have jobs. You're starting to feel the pressure.",
			"The bank account is looking thin. Maybe it's time to find work?",
			"'What are you going to do with your life?' family members keep asking.",
			"Adulting means money. Money means a job. Time to face reality.",
			"Netflix and chill is great, but rent won't pay itself.",
		},
		text = "You're an adult now. It might be time to enter the workforce.",
		question = "What's your plan?",
		minAge = 18, maxAge = 28,
		oneTime = true,
		priority = "medium", -- Lowered priority - not forced
		isMilestone = true,
		baseChance = 0.6, -- Only 60% chance to trigger, not guaranteed
		-- CRITICAL FIX #305: Block for royalty - they don't need jobs! Also block if already has job
		blockedByFlags = { employed = true, has_job = true, has_teen_job = true, coder = true, tech_experience = true, is_royalty = true, royal_birth = true },
		requiresNoJob = true, -- Extra safety check

		-- META
		stage = "adult",
		ageBand = "young_adult",
		category = "career",
		milestoneKey = "FIRST_REAL_JOB",
		tags = { "job", "career_start", "money" },
		careerTags = { "career_general" },

		choices = {
			-- CRITICAL FIX: Added choice to NOT get a job - player agency is key!
			{ 
				text = "Start job hunting", 
				effects = { Happiness = 5 }, 
				setFlags = { job_hunting = true }, 
				feedText = "You're looking for work. Check the Jobs tab to apply!",
				-- No automatic job assignment - player chooses in OccupationScreen
			},
			{ 
				text = "Focus on education first", 
				effects = { Smarts = 3 }, 
				setFlags = { prioritizing_education = true }, 
				feedText = "You decided to focus on your studies before working." 
			},
			{ 
				text = "Take some time to figure things out", 
				effects = { Happiness = 2 }, 
				feedText = "No rush - you're exploring your options." 
			},
			{ 
				text = "Already have plans", 
				effects = { Happiness = 3 }, 
				feedText = "You've got your own path in mind." 
			},
			-- CRITICAL FIX: Added lazy/bum option for player agency - can lead to homelessness!
			{ 
				text = "Nah, I'll just chill (be lazy)", 
				effects = { Happiness = 3, Smarts = -2 }, 
				setFlags = { lazy = true, unemployed_by_choice = true, bum_life = true }, 
				feedText = "Work? That sounds like a lot of effort. You're gonna take it easy.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.lazy = true
					state.Flags.bum_life = true
					state.Flags.at_risk_homeless = true
					if state.AddFeed then
						state:AddFeed("⚠️ Without income, bills will pile up...")
					end
				end,
			},
		},
		
		-- CRITICAL FIX: REMOVED auto job assignment! Player should choose their own job!
		-- The old onComplete was forcing a random job on players without consent
		-- Now players can go to OccupationScreen and pick their own job
		onComplete = function(state, choice, eventDef, outcome)
			-- Only hint that jobs are available, don't force one
			if state.AddFeed and choice and choice.text == "Start job hunting" then
				state:AddFeed("💼 Tip: Open the Jobs tab to browse available positions!")
			end
		end,
		
		-- Keep backward compatibility but don't auto-assign
		_deprecated_onComplete = function(state, choice, eventDef, outcome)
			-- OLD CODE - REMOVED: Was forcing random jobs on players
			-- Generate a random entry-level job for the player
			local entryJobs = {
				{ id = "retail", name = "Retail Associate", company = "MegaMart", salary = 26000, category = "entry" },
				{ id = "cashier", name = "Cashier", company = "QuickMart", salary = 24000, category = "entry" },
				{ id = "fastfood", name = "Fast Food Worker", company = "Burger Palace", salary = 22000, category = "entry" },
				{ id = "office_assistant", name = "Office Assistant", company = "Business Solutions", salary = 35000, category = "office" },
				{ id = "receptionist", name = "Receptionist", company = "Corporate Office", salary = 32000, category = "office" },
				{ id = "waiter", name = "Waiter/Waitress", company = "The Grand Restaurant", salary = 32000, category = "service" },
				{ id = "barista", name = "Barista", company = "Bean Scene", salary = 28000, category = "service" },
				{ id = "data_entry", name = "Data Entry Clerk", company = "DataCorp", salary = 34000, category = "office" },
			}
			
			-- CRITICAL FIX: Use consistent Random API
			local RANDOM = Random.new()
			local job = entryJobs[RANDOM:NextInteger(1, #entryJobs)]
			
			if state.SetCareer then
				state:SetCareer({
					id = job.id,
					name = job.name,
					company = job.company,
					salary = job.salary,
					category = job.category,
				})
			else
				-- Fallback if SetCareer doesn't exist
				state.CurrentJob = {
					id = job.id,
					name = job.name,
					title = job.name,
					company = job.company,
					salary = job.salary,
					category = job.category,
				}
				state.Flags = state.Flags or {}
				state.Flags.employed = true
				state.Flags.has_job = true
			end
			
			-- Update feed text to include the job name
			if state.AddFeed then
				state:AddFeed("💼 You started working as a " .. job.name .. " at " .. job.company .. "!")
			end
		end,
	},
	{
		id = "major_promotion",
		title = "Big Promotion",
		emoji = "📈",
		textVariants = {
			"You've been promoted to a senior position!",
			"Your boss called you into the office. You're getting PROMOTED!",
			"The email subject line: 'Congratulations on your promotion!' You read it three times.",
			"All that hard work paid off. They're moving you UP the ladder!",
			"Your manager just announced your promotion to the whole team. Applause!",
			"'We've been impressed with your work,' your boss says. 'You're being promoted.'",
			"The corner office might actually happen. You just got a MAJOR promotion!",
			"Performance review results are in: EXCEEDS EXPECTATIONS. Promotion time!",
		},
		text = "You've been promoted to a senior position!",
		questionVariants = {
			"How do you handle the new responsibility?",
			"What's your approach to the new role?",
			"Ready for this challenge?",
		},
		question = "How do you handle the new responsibility?",
		minAge = 28, maxAge = 55,
		baseChance = 0.35, -- CRITICAL FIX: Reduced from 0.55 - was triggering too often!
		cooldown = 6, -- CRITICAL FIX: Increased from 2 - promotions every 2 years is unrealistic!
		maxOccurrences = 3, -- Maximum 3 major promotions per career
		requiresJob = true,
		priority = "medium", -- CRITICAL FIX: Reduced from "high" to prevent spam
		isMilestone = true,
		-- CRITICAL: Block this event for retired players and prisoners
		blockedByFlags = { retired = true, semi_retired = true, in_prison = true, incarcerated = true },
		
		-- CRITICAL FIX #506: Block for entertainment careers - they have their own progression!
		-- Rappers, musicians, actors, influencers progress through Fame, not corporate promotions
		eligibility = function(state)
			if not state.CurrentJob then return false end
			local jobCat = (state.CurrentJob.category or ""):lower()
			local jobId = (state.CurrentJob.id or ""):lower()
			
			-- Block for entertainment careers
			if jobCat == "entertainment" or jobCat == "creative" or jobCat == "music" then
				return false, "Entertainment careers have their own progression"
			end
			-- Block for specific entertainment job IDs
			if jobId:find("rapper") or jobId:find("musician") or jobId:find("actor") or
			   jobId:find("singer") or jobId:find("streamer") or jobId:find("influencer") or
			   jobId:find("creator") or jobId:find("celebrity") or jobId:find("athlete") then
				return false, "Entertainment careers have their own progression"
			end
			-- Block if they have isFameCareer flag on their job
			if state.CurrentJob.isFameCareer then
				return false, "Fame careers have their own progression"
			end
			return true
		end,

		-- META
		stage = "adult",
		ageBand = "adult_midlife",
		category = "career",
		milestoneKey = "MAJOR_PROMOTION",
		tags = { "job", "promotion", "senior_role" },
		careerTags = { "management" },

		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #11: major_promotion MUST use CareerTracks to sync with OccupationScreen!
		-- The old code just prefixed "Senior " to job titles, breaking the career track system.
		-- Now we look up the actual next job in the career track and promote to THAT job.
		-- This fixes the disconnect between major_promotion events and career progression display.
		-- ═══════════════════════════════════════════════════════════════════════════════
		onComplete = function(state, choice, eventDef, outcome)
			if not state.CurrentJob or not state.CurrentJob.salary then
				return
			end
			
			local oldSalary = state.CurrentJob.salary
			local oldTitle = state.CurrentJob.name or "Employee"
			local oldJobId = state.CurrentJob.id
			
			-- Try to find next job in career track
			local promotedToTrackJob = false
			local newJobData = nil
			
			-- CRITICAL FIX: Use the global CareerTracks and JobCatalog from LifeBackend
			-- These are accessed through the event resolution context or require
			local careerTracksRef = nil
			local jobCatalogRef = nil
			
			-- Try to get CareerTracks from parent module context
			local ModulesFolder = script.Parent and script.Parent.Parent
			if ModulesFolder then
				local success, backendRef = pcall(function()
					-- CareerTracks are exported through the init module
					return nil -- We'll build them inline for this event
				end)
			end
			
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX #52: Define career tracks inline for promotion lookup
			-- This mirrors the CareerTracks in LifeBackend.lua
			-- INCLUDES entry-level track so generic first jobs can progress!
			-- ═══════════════════════════════════════════════════════════════════════════════
			local CareerTracks = {
				-- CRITICAL FIX #53: Entry-level tracks for players who got generic first jobs
				entry = { "entry_career", "office_assistant", "administrative_assistant", "office_manager", "project_manager" },
				entry_service = { "retail_worker", "cashier", "shift_supervisor", "store_manager", "district_manager" },
				entry_food = { "fast_food_worker", "server", "shift_lead", "restaurant_manager" },
				-- Office tracks
				office = { "receptionist", "office_assistant", "data_entry", "administrative_assistant", "office_manager", "project_manager", "operations_director", "coo" },
				-- Tech tracks (require coder/tech flags)
				tech_dev = { "it_support", "junior_developer", "developer", "senior_developer", "tech_lead", "software_architect", "cto" },
				tech_web = { "web_developer", "developer", "senior_developer", "tech_lead" },
				-- Medical tracks
				medical_nursing = { "hospital_orderly", "medical_assistant", "nurse_lpn", "nurse_rn", "nurse_practitioner" },
				medical_doctor = { "doctor_resident", "doctor", "surgeon", "chief_of_medicine" },
				-- Legal tracks
				legal = { "legal_assistant", "paralegal", "associate_lawyer", "lawyer", "senior_partner" },
				-- Finance tracks
				finance_banking = { "bank_teller", "loan_officer", "accountant_jr", "accountant", "cpa", "cfo" },
				finance_invest = { "financial_analyst", "investment_banker_jr", "investment_banker", "hedge_fund_manager" },
				-- Creative tracks
				creative_design = { "graphic_designer_jr", "graphic_designer", "art_director" },
				creative_media = { "journalist_jr", "journalist", "editor" },
				creative_marketing = { "social_media_manager", "marketing_associate", "marketing_manager", "cmo" },
				creative_acting = { "actor_extra", "actor", "movie_star" },
				creative_music = { "musician_local", "musician_signed", "pop_star" },
				-- Government tracks
				gov_police = { "police_officer", "detective", "police_chief" },
				-- Education tracks
				education_school = { "teaching_assistant", "substitute_teacher", "teacher", "department_head", "principal", "superintendent" },
				education_university = { "professor_assistant", "professor", "dean" },
				-- Science tracks
				science = { "lab_technician", "research_assistant", "scientist", "senior_scientist", "research_director" },
				-- Sports tracks
				sports_player = { "minor_league", "professional_athlete", "star_athlete" },
				sports_coach = { "gym_instructor", "sports_coach", "head_coach" },
				-- Military tracks
				military_enlisted = { "enlisted", "sergeant" },
				military_officer = { "officer", "captain", "colonel", "general" },
				-- Esports tracks (require gamer flag)
				esports = { "casual_gamer", "content_creator", "pro_gamer", "esports_champion", "gaming_legend" },
				-- Racing tracks
				racing = { "go_kart_racer", "amateur_racer", "professional_racer", "f1_driver", "racing_legend" },
				-- Hacker tracks (require coder flag)
				hacker_whitehat = { "script_kiddie", "freelance_hacker", "pen_tester", "security_consultant", "ciso" },
			}
			
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX #54: Map job categories to their allowed tracks
			-- This prevents players from being promoted into incompatible career tracks
			-- (e.g., entry worker shouldn't suddenly become a tech lead)
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Updated to use ALL separate tracks - MUST match LifeBackend.lua exactly!
			local categoryToTracks = {
				entry = { "entry", "entry_service", "entry_food", "office" },
				service = { "entry_service", "entry_food" },
				office = { "office" },
				-- CRITICAL FIX #1: tech was missing most tracks!
				tech = { "tech_dev", "tech_web", "tech_mobile", "tech_data", "tech_security", "tech_devops" },
				-- CRITICAL FIX #2: Include ALL separate medical tracks so promotions stay in correct path!
				medical = { "medical_nursing", "medical_doctor", "medical_emt", "medical_therapy", "medical_pharmacy", "medical_dental", "medical_veterinary", "medical_psych" },
				-- CRITICAL FIX #3: legal was missing legal_gov track!
				legal = { "legal", "legal_gov" },
				finance = { "finance_banking", "finance_invest" },
				creative = { "creative_design", "creative_media", "creative_marketing", "creative_acting", "creative_music" },
				-- CRITICAL FIX #4: government was missing gov_fire, gov_politics, gov_federal!
				government = { "gov_police", "gov_fire", "gov_politics", "gov_federal" },
				education = { "education_school", "education_university" },
				science = { "science" },
				sports = { "sports_player", "sports_coach" },
				military = { "military_enlisted", "military_officer" },
				esports = { "esports" },
				racing = { "racing" },
				-- CRITICAL FIX #5: hacker was missing hacker_blackhat!
				hacker = { "hacker_whitehat", "hacker_blackhat" },
				-- CRITICAL FIX #6: criminal was completely missing!
				criminal = { "criminal_street", "criminal_crew" },
				-- CRITICAL FIX #7: trades was completely missing!
				trades = { "trades_electric", "trades_plumb", "trades_construct" },
				-- CRITICAL FIX #8: entertainment/celebrity tracks were completely missing!
				entertainment = { "entertainment_rapper", "entertainment_influencer", "entertainment_streamer", "entertainment_musician", "entertainment_actor" },
			}
			
			-- Get current job category
			local currentCategory = (state.CurrentJob.category and state.CurrentJob.category:lower()) or "entry"
			local allowedTracks = categoryToTracks[currentCategory] or { "entry", "office" }
			
			-- Look up the next job in the career track - ONLY in allowed tracks!
			if oldJobId then
				for _, trackName in ipairs(allowedTracks) do
					local trackJobs = CareerTracks[trackName]
					if trackJobs then
						for i, jobId in ipairs(trackJobs) do
							if jobId == oldJobId then
								-- Found current job - get next position
								local nextJobId = trackJobs[i + 1]
								if nextJobId then
									promotedToTrackJob = true
									newJobData = {
										id = nextJobId,
										name = nextJobId:gsub("_", " "):gsub("(%a)([%w_']*)", function(f,r) return f:upper()..r:lower() end),
									}
									
									-- Update the actual job ID so career track is in sync!
									state.CurrentJob.id = nextJobId
									-- CRITICAL FIX #55: Preserve job category during promotion
									-- Don't change category - player stays in their career path
								end
								break
							end
						end
					end
					if promotedToTrackJob then break end
				end
			end
			
			-- Calculate new salary (25% raise for track promotion, 15-25% for generic)
			-- CRITICAL FIX #56: Cap salary increases to prevent unrealistic jumps
			local RANDOM_PROMO = Random.new()
			local newSalary
			local promotedTitle
			local maxSalaryIncrease = oldSalary * 0.40 -- Max 40% increase to prevent huge jumps
			
			if promotedToTrackJob and newJobData then
				-- CRITICAL: Use the track job name instead of fake "Senior X" titles!
				newSalary = math.floor(oldSalary * 1.25)
				promotedTitle = newJobData.name
				state.CurrentJob.name = promotedTitle
				state.CurrentJob.title = promotedTitle
			else
				-- Fallback: No next track job (top of career) - just salary bump with title tweak
				local raisePercent = RANDOM_PROMO:NextInteger(15, 25) / 100
				newSalary = math.floor(oldSalary * (1 + raisePercent))
				
				-- Generate a promoted title only as fallback
				promotedTitle = "Senior " .. oldTitle
				if oldTitle:find("Junior") then
					promotedTitle = oldTitle:gsub("Junior ", "")
				elseif oldTitle:find("Associate") then
					promotedTitle = oldTitle:gsub("Associate", "Senior")
				elseif oldTitle:find("Senior") then
					promotedTitle = "Lead " .. oldTitle:gsub("Senior ", "")
				elseif oldTitle:find("Lead") then
					promotedTitle = "Principal " .. oldTitle:gsub("Lead ", "")
				elseif oldTitle:find("Manager") then
					promotedTitle = "Director of " .. (state.CurrentJob.company or "Operations")
				end
				
				state.CurrentJob.name = promotedTitle
				state.CurrentJob.title = promotedTitle
			end
			
			state.CurrentJob.salary = newSalary
			
			-- Update CareerInfo - CRITICAL: Reset promotion progress!
			state.CareerInfo = state.CareerInfo or {}
			state.CareerInfo.promotions = (state.CareerInfo.promotions or 0) + 1
			state.CareerInfo.lastPromotion = state.Age
			state.CareerInfo.promotionProgress = 0 -- CRITICAL FIX #10: Reset progress after promotion!
			state.CareerInfo.yearsAtJob = 0 -- Reset years at new position
			state.CareerInfo.raises = 0 -- Reset raises for new role
			state.CareerInfo.promotionHistory = state.CareerInfo.promotionHistory or {}
			table.insert(state.CareerInfo.promotionHistory, {
				fromTitle = oldTitle,
				toTitle = promotedTitle,
				fromJobId = oldJobId,
				toJobId = state.CurrentJob.id,
				age = state.Age,
				year = state.Year,
				salaryIncrease = newSalary - oldSalary,
				wasTrackPromotion = promotedToTrackJob,
			})
			
			-- Update feed with actual promotion details
			if state.AddFeed then
				local feedMsg = "📈 Promoted to " .. promotedTitle .. "! Salary: $" .. tostring(newSalary) .. "/year (+$" .. tostring(newSalary - oldSalary) .. ")"
				if promotedToTrackJob then
					feedMsg = "🎉 CAREER ADVANCEMENT: " .. feedMsg
				end
				state:AddFeed(feedMsg)
			end
		end,

		choices = {
			{ text = "Step up and lead", effects = { Happiness = 12, Money = 2000, Smarts = 3 }, setFlags = { senior_role = true, promoted = true }, feedText = "You rose to the challenge!" },
			{ text = "Grow into it gradually", effects = { Happiness = 8, Money = 1500, Smarts = 2 }, setFlags = { senior_role = true, promoted = true }, feedText = "You're adjusting to the new role." },
			{ text = "Struggle with impostor syndrome", effects = { Happiness = 5, Money = 1500, Smarts = 3 }, setFlags = { senior_role = true, promoted = true }, feedText = "You question if you deserve it." },
		},
	},
	{
		id = "retirement_day",
		title = "Retirement Day",
		emoji = "🎉",
		-- CRITICAL FIX #RETENTION-12: Job-specific retirement text!
		-- BUG: "Im a firefighter so have it be having correct variations for correct jobs"
		-- FIX: Dynamic text based on job category
		text = function(state)
			local jobName = state.CurrentJob and state.CurrentJob.name or "your job"
			local jobCategory = state.CurrentJob and state.CurrentJob.category or ""
			local jobId = state.CurrentJob and state.CurrentJob.id or ""
			
			-- First responder jobs (firefighter, EMT, paramedic, police)
			if jobCategory == "first_responder" or jobId:find("firefighter") or jobId:find("fire_") or 
			   jobId:find("emt") or jobId:find("paramedic") or jobId:find("police") or jobId:find("officer") then
				local texts = {
					"Your last shift at the station. After decades of saving lives, you're hanging up your gear for good.",
					"The crew throws you a retirement party at the station. Tears, hugs, and stories of calls you'll never forget.",
					"You polish your badge one last time. " .. jobName .. " - it wasn't just a job, it was a calling.",
					"The bell rings for your final walkout. Your brothers and sisters line up to salute you. What a career.",
					"Your locker is cleared out. Pictures of the crew, medals of valor, a lifetime of service. Time to rest.",
				}
				return texts[math.random(1, #texts)]
			-- Medical jobs (doctor, nurse, surgeon)
			elseif jobCategory == "medical" or jobId:find("doctor") or jobId:find("nurse") or 
			       jobId:find("surgeon") or jobId:find("physician") then
				local texts = {
					"Your last rounds at the hospital. After healing thousands, it's time to heal yourself.",
					"The staff throws you a surprise party in the break room. So many patients' lives you've touched.",
					"You remove your scrubs for the last time. " .. jobName .. " was your life's work.",
					"Former patients send cards and flowers. The impact you've made will outlive your career.",
					"You walk out of the hospital one final time. Decades of saving lives - what a legacy.",
				}
				return texts[math.random(1, #texts)]
			-- Military jobs
			elseif jobCategory == "military" or state.Flags and (state.Flags.is_military or state.Flags.military_service) then
				local texts = {
					"Your final salute. After years of service to your country, you're hanging up the uniform.",
					"The retirement ceremony is formal but emotional. Medals pinned, honors given, service complete.",
					"You fold your uniform for the last time. Military life shaped who you are.",
					"Fellow soldiers line up for a final tribute. 'Thank you for your service' takes on new meaning.",
					"The flag is presented. Your military career ends with honor and pride.",
				}
				return texts[math.random(1, #texts)]
			-- Teaching/Education jobs
			elseif jobCategory == "education" or jobId:find("teacher") or jobId:find("professor") or jobId:find("principal") then
				local texts = {
					"Your last class. After educating generations, it's time to close the gradebook.",
					"Students past and present gather for your retirement party. You've shaped so many lives.",
					"You pack up your classroom decorations. " .. jobName .. " gave you purpose for decades.",
					"Former students share how you changed their lives. The best teachers never truly retire.",
					"The final bell rings. Your teaching career ends, but your impact lives on.",
				}
				return texts[math.random(1, #texts)]
			-- Tech jobs
			elseif jobCategory == "tech" or jobId:find("developer") or jobId:find("engineer") or jobId:find("programmer") then
				local texts = {
					"Your last commit pushed. After years of coding, it's time to log off for good.",
					"The team throws a retirement party. So many projects shipped, so many bugs fixed.",
					"You clean out your desk - multiple monitors, keyboards, a career in tech. What a ride.",
					"Former colleagues share memes and inside jokes. Tech changed so much during your career.",
					"You turn off your workstation one final time. Time to enjoy life outside the terminal.",
				}
				return texts[math.random(1, #texts)]
			-- Creative jobs (actor, musician, writer)
			elseif jobCategory == "creative" or jobCategory == "entertainment" or jobId:find("actor") or jobId:find("musician") then
				local texts = {
					"Your final performance. After years in the spotlight, it's time to take a bow.",
					"Industry friends gather for your retirement celebration. What a career in entertainment!",
					"You look back at the awards, the reviews, the memories. What a creative journey.",
					"Fans send heartfelt messages thanking you for your work. Your art touched millions.",
					"The curtain falls on your career. But legends never truly retire.",
				}
				return texts[math.random(1, #texts)]
			-- Construction/Trades jobs
			elseif jobCategory == "trades" or jobId:find("construction") or jobId:find("electrician") or 
			       jobId:find("plumber") or jobId:find("mechanic") then
				local texts = {
					"Your last day on the job site. After years of building, it's time to rest those hands.",
					"The crew throws you a retirement party. You've built things that will outlast you.",
					"You put away your tools for the last time. " .. jobName .. " was honest, hard work.",
					"Fellow tradesmen shake your hand. Years of skill and craftsmanship - a career well done.",
					"You drive past buildings you helped create. Your work is everywhere. Time to enjoy it.",
				}
				return texts[math.random(1, #texts)]
			-- Default office/generic jobs
			else
				local texts = {
					"Today is your last day of work. You're retiring!",
					"The alarm clock rings for the last time. After decades of work, you're DONE.",
					"Your coworkers gather for cake and speeches. It's really happening - retirement!",
					"The retirement party is in full swing. Everyone's sharing memories. You can't believe it's over.",
					"You're handed a gold watch. 'Thank you for your years of service.' Retirement begins NOW.",
					"You walked in this morning as an employee. You'll walk out as a RETIREE. Freedom awaits!",
					"They threw you a surprise retirement party. Tears, laughs, and cake. The end of an era.",
					"Your inbox is empty. Your calendar is clear. For the first time in decades, you have NOTHING scheduled.",
				}
				return texts[math.random(1, #texts)]
			end
		end,
		questionVariants = {
			"How do you feel?",
			"What's going through your mind?",
			"How do you celebrate this milestone?",
			"Any regrets?",
		},
		question = "How do you feel?",
		minAge = 60, maxAge = 70,
		oneTime = true,
		priority = "high",
		isMilestone = true,
		requiresJob = true,
		blockedByFlags = { fame_career = true, in_mob = true, is_royalty = true, pursuing_politics = true, is_president = true, is_senator = true, is_governor = true, is_mayor = true },

		-- META
		stage = "senior",
		ageBand = "senior_early",
		category = "career",
		milestoneKey = "RETIREMENT_DAY",
		tags = { "retirement", "job_end", "transition" },

		-- CRITICAL: Clear job when retiring to prevent career events from firing
		onComplete = function(state, choice, eventDef, outcome)
			-- CRITICAL FIX: Calculate pension from multiple sources since state.CurrentJob.salary
			-- may not reflect actual earnings (e.g., fame careers where catalog salary differs)
			local pensionBase = 0
			local actualSalary = 0
			
			-- Try multiple sources to get the actual salary
			-- 1. Check if there's stored salary info from last year's payment
			if state.CareerInfo and state.CareerInfo.lastPaidSalary and state.CareerInfo.lastPaidSalary > 0 then
				actualSalary = state.CareerInfo.lastPaidSalary
			end
			
			-- 2. Check state.CurrentJob.salary (may be outdated for fame careers)
			if actualSalary == 0 and state.CurrentJob and state.CurrentJob.salary then
				actualSalary = state.CurrentJob.salary
			end
			
			-- 3. Estimate from net worth growth if salary seems too low (fame career fix)
			-- If salary is suspiciously low but player has high net worth, estimate from that
			if actualSalary < 1000 and state.Money and state.Money > 1000000 then
				-- Estimate salary as roughly 10-20% of net worth for famous people
				actualSalary = math.floor(state.Money * 0.15)
			end
			
			-- Calculate pension as 40% of actual salary
			if actualSalary > 0 then
				pensionBase = math.floor(actualSalary * 0.4)
			end
			
			-- Ensure minimum pension of $15,000
			pensionBase = math.max(15000, pensionBase)
			
			-- Store pension info before clearing career
			state.Flags = state.Flags or {}
			state.Flags.retired = true
			state.Flags.pension_amount = pensionBase
			
			-- Store last job for history
			if state.CurrentJob then
				state.CareerInfo = state.CareerInfo or {}
				state.CareerInfo.lastJob = state.CurrentJob
				state.CareerInfo.lastJobSalary = actualSalary -- Store actual salary for records
				state.CareerInfo.retirementAge = state.Age
			end
			
			-- Clear the job using ClearCareer if available
			if state.ClearCareer then
				state:ClearCareer()
			else
				state.CurrentJob = nil
				state.Flags.employed = nil
				state.Flags.has_job = nil
			end
		end,

		choices = {
			{ text = "Grateful for the journey", effects = { Happiness = 15 }, setFlags = { retired = true }, feedText = "A career well spent. Time to relax! You'll receive pension income." },
			{ text = "Ready for the next adventure", effects = { Happiness = 12 }, setFlags = { retired = true, active_retiree = true }, feedText = "Retirement is just a new beginning! Pension secured." },
			{ text = "A bit sad to leave", effects = { Happiness = 8 }, setFlags = { retired = true }, feedText = "You'll miss the workplace, but it's time. Pension awaits." },
			{ text = "Relieved!", effects = { Happiness = 10, Health = 5 }, setFlags = { retired = true }, feedText = "Finally free! Enjoy your pension!" },
		},
	},

	-- ══════════════════════════════════════════════════════════════════════════════
	-- DECADE BIRTHDAYS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "turning_30",
		title = "The Big 3-0",
		emoji = "3️⃣0️⃣",
		-- CRITICAL FIX: Added textVariants so this milestone feels different each life
		textVariants = {
			"You're turning 30! Where did the time go? It feels like yesterday you were stressing about high school.",
			"The big 3-0. You're not a kid anymore. You look in the mirror and... yeah, you're an adult now. For real.",
			"30 years on this planet. Some friends are married with kids, others are still figuring it out. Where do you fall?",
			"Happy 30th! Your 20s were a rollercoaster. Your 30s? Time to level up. Or have an existential crisis. Maybe both.",
			"Three decades alive! Your back hurts a little more, hangovers last two days now, but you're wiser. Probably.",
			"Turning 30 hits different. You've got experience, a few scars, and hopefully some savings. New decade, new you?",
		},
		text = "You're turning 30! Welcome to a new decade.",
		questionVariants = {
			"How do you approach your 30s?",
			"What's the vibe for this new decade?",
			"Thirty looks good on you. What's the plan?",
		},
		question = "How do you approach your 30s?",
		minAge = 30, maxAge = 30,
		oneTime = true,
		priority = "high",
		isMilestone = true,

		-- META
		stage = "adult",
		ageBand = "adult_30s",
		category = "decade_birthday",
		milestoneKey = "TURNING_30",
		tags = { "birthday", "decade", "reflection" },
		
		-- CRITICAL FIX: Dynamic text based on player's life
		getDynamicText = function(state)
			local money = state.Money or 0
			local fame = state.Fame or 0
			local hasJob = state.CurrentJob ~= nil
			local jobName = hasJob and state.CurrentJob.name or "unemployed"
			local happiness = (state.Stats and state.Stats.Happiness) or state.Happiness or 50
			
			local text = "You're turning 30! "
			
			-- Fame-based
			if fame >= 70 then
				text = "🌟 You're turning 30 as a FAMOUS celebrity! The world knows your name! "
			elseif fame >= 40 then
				text = "⭐ You're turning 30 with some fame under your belt. People recognize you! "
			end
			
			-- Money-based
			if money >= 1000000 then
				text = text .. string.format("With $%.1fM in the bank, you're set for life! ", money/1000000)
			elseif money >= 100000 then
				text = text .. string.format("With $%.0fK saved, you're doing great! ", money/1000)
			elseif money < 5000 then
				text = text .. "Money is tight, but there's still time to build wealth. "
			end
			
			-- Career-based
			if hasJob and jobName then
				text = text .. string.format("Your career as a %s defines this chapter.", jobName)
			else
				text = text .. "Career-wise, you're still figuring things out."
			end
			
			return { 
				text = text, 
				money = money, 
				fame = fame, 
				isFamous = fame >= 40,
				isRich = money >= 100000,
			}
		end,

		choices = {
			{ 
				text = "Best years ahead", 
				effects = { Happiness = 10 }, 
				feedText = "Your 30s are going to be amazing!",
				onResolve = function(state)
					if state.Fame and state.Fame >= 50 then
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🎉 You're famous AND turning 30! Life is incredible!")
					end
				end,
			},
			{ text = "Time to get serious", effects = { Smarts = 5, Happiness = 5 }, feedText = "Time to build your life." },
			{ text = "Feeling old already", effects = { Happiness = -3 }, feedText = "Where did the time go?" },
			{ text = "Just getting started", effects = { Happiness = 8, Health = 3 }, feedText = "Age is just a number!" },
		},
	},
	{
		id = "turning_40",
		title = "The Big 4-0",
		emoji = "4️⃣0️⃣",
		textVariants = {
			"40. FORTY. You're officially in midlife territory. The good news? You actually know who you are now.",
			"The big 4-0. Your metabolism has definitely slowed down but your wisdom has definitely gone up.",
			"You're 40! Kids call you 'sir/ma'am' now. Pop culture references from your youth get blank stares.",
			"Turning 40 and honestly? You feel more confident than ever. Less drama, more focus.",
			"Half your life (probably) is behind you. But the second half is where the real moves happen.",
			"40 years old. Your knees crack when you stand up and you make sounds getting off the couch. But life? Life is good.",
		},
		text = "You're 40! Midlife is here.",
		question = "How do you feel about turning 40?",
		minAge = 40, maxAge = 40,
		oneTime = true,
		priority = "high",
		isMilestone = true,

		-- META
		stage = "adult",
		ageBand = "adult_40s",
		category = "decade_birthday",
		milestoneKey = "TURNING_40",
		tags = { "birthday", "midlife", "reflection" },
		
		-- CRITICAL FIX #900: Dynamic text based on player's life at 40!
		getDynamicText = function(state)
			local money = state.Money or 0
			local fame = state.Fame or 0
			local health = (state.Stats and state.Stats.Health) or 50
			local happiness = (state.Stats and state.Stats.Happiness) or 50
			local hasJob = state.CurrentJob ~= nil
			local flags = state.Flags or {}
			
			local baseText = "You're 40! "
			
			-- Life status assessment
			if fame >= 70 then
				baseText = baseText .. "The cameras flash as you celebrate - you're FAMOUS at 40! "
			elseif money >= 1000000 then
				baseText = baseText .. "Champagne toast on your yacht - you're a MILLIONAIRE at 40! "
			elseif money >= 100000 then
				baseText = baseText .. "You've built real wealth by 40. The hard work paid off! "
			elseif flags.homeless then
				baseText = baseText .. "No home, no party. This birthday hits different when you're on the streets. "
			elseif flags.in_prison then
				baseText = baseText .. "Spending your 40th behind bars. Plenty of time to reflect. "
			elseif hasJob and state.CurrentJob.salary and state.CurrentJob.salary > 100000 then
				baseText = baseText .. "Your corner office has a great view for this milestone! "
			end
			
			-- Health status
			if health >= 80 then
				baseText = baseText .. "You're in peak shape - 40 looks GOOD on you!"
			elseif health < 40 then
				baseText = baseText .. "Your body's starting to remind you it's not 20 anymore..."
			else
				baseText = baseText .. "Midlife is officially here."
			end
			
			return baseText
		end,

		choices = {
			{ text = "Life begins at 40", effects = { Happiness = 10 }, feedText = "The best is yet to come!" },
			{ text = "Time for a midlife check-in", effects = { Smarts = 3, Happiness = 5 }, feedText = "You're reflecting on where you are." },
			-- CRITICAL FIX: Sports car actually adds a vehicle to your Assets!
			{ 
				text = "Buy a used sports car ($8,000)", 
				effects = { Happiness = 12, Money = -8000 }, 
				setFlags = { midlife_crisis = true, has_car = true, has_sports_car = true }, 
				feedText = "🚗 Midlife crisis? Maybe. But you look GOOD!",
				eligibility = function(state)
					if (state.Money or 0) < 8000 then
						return false, "Can't afford a sports car"
					end
					return true
				end,
				onResolve = function(state)
					-- CRITICAL FIX: Actually add the car to Assets!
					state.Assets = state.Assets or {}
					state.Assets.Vehicles = state.Assets.Vehicles or {}
					table.insert(state.Assets.Vehicles, {
						id = "midlife_sports_car_" .. tostring(os.time()),
						name = "Used Sports Car",
						emoji = "🏎️",
						price = 8000,
						value = 8000,
						happiness = 5,
						maintenance = 1500,
						acquiredAge = state.Age,
						acquiredYear = state.Year,
						resaleModifier = 0.65,
						type = "sports_car",
					})
					state.Flags = state.Flags or {}
					state.Flags.has_vehicle = true
					state.Flags.has_car = true
					state.Flags.has_sports_car = true
					state:AddFeed("🏎️ You bought a used sports car! Feel that engine roar!")
				end,
			},
			{ text = "Content with where I am", effects = { Happiness = 8 }, feedText = "You're at peace with your life." },
		},
	},
	{
		id = "turning_50",
		title = "Half Century",
		emoji = "5️⃣0️⃣",
		textVariants = {
			"50 years on this earth. Half a century of memories, mistakes, and milestones. Not bad.",
			"You're 50! The AARP letters have started arriving. But honestly? You've never felt more like yourself.",
			"The big 5-0. You've outlived some of your heroes. You've seen trends come and go twice. You're still here.",
			"Fifty years of life experience. You could write a book. Maybe you should.",
			"Half a century! Some days you feel 25, other days you feel 75. Today you just feel grateful.",
			"You made it to 50! Your body is sending increasingly strongly-worded memos, but your spirit is unbreakable.",
		},
		text = "50 years! Half a century of experiences.",
		question = "What's your outlook?",
		minAge = 50, maxAge = 50,
		oneTime = true,
		priority = "high",
		isMilestone = true,

		-- META
		stage = "adult",
		ageBand = "adult_50s",
		category = "decade_birthday",
		milestoneKey = "TURNING_50",
		tags = { "birthday", "aging", "reflection" },
		
		-- CRITICAL FIX #901: Dynamic text based on player's life at 50!
		getDynamicText = function(state)
			local money = state.Money or 0
			local fame = state.Fame or 0
			local health = (state.Stats and state.Stats.Health) or 50
			local flags = state.Flags or {}
			local jobHistory = state.JobHistory or {}
			
			local baseText = "HALF A CENTURY! "
			
			-- Legacy assessment
			if fame >= 80 then
				baseText = baseText .. "You're a LEGEND! 50 years and still on top! "
			elseif money >= 5000000 then
				baseText = baseText .. "50 and worth MILLIONS! Your empire stands tall! "
			elseif money >= 500000 then
				baseText = baseText .. "Retirement fund looking GOOD at 50! "
			elseif flags.retired then
				baseText = baseText .. "Already retired - living the dream early! "
			elseif flags.homeless then
				baseText = baseText .. "50 years... and nowhere to call home. Time for change. "
			elseif #jobHistory >= 5 then
				baseText = baseText .. "5 decades, " .. #jobHistory .. " careers! What a journey! "
			end
			
			-- Family assessment
			if flags.has_grandchildren or flags.grandparent then
				baseText = baseText .. "The grandkids make this birthday extra special!"
			elseif flags.married or flags.has_spouse then
				baseText = baseText .. "Celebrating with your partner of many years!"
			elseif health >= 75 then
				baseText = baseText .. "Still feeling young and vibrant!"
			else
				baseText = baseText .. "Half a century of experiences behind you."
			end
			
			return baseText
		end,

		choices = {
			{ text = "Wiser and happier", effects = { Happiness = 10, Smarts = 3 }, feedText = "Age brings wisdom and contentment." },
			{ text = "Young at heart", effects = { Happiness = 8, Health = 3 }, feedText = "You feel as young as ever!" },
			{ text = "Worried about health", effects = { Happiness = -2, Health = 5 }, setFlags = { health_conscious = true }, feedText = "You're taking health more seriously." },
			{ text = "Best version of myself", effects = { Happiness = 12 }, feedText = "This is your era!" },
		},
	},
	{
		id = "becoming_grandparent",
		title = "Grandparent!",
		emoji = "👴",
		textVariants = {
			"Congratulations! You've become a grandparent!",
			"The phone rings. Your child's voice cracks: 'You're going to be a grandparent!'",
			"A tiny hand wraps around your finger. You're officially a grandparent!",
			"They're calling you Grandma/Grandpa now. How did time fly so fast?",
			"The next generation has arrived. Your legacy continues!",
			"You hold your grandchild for the first time. Pure magic.",
			"'I want to introduce you to someone,' your child says. It's YOUR grandchild!",
			"The circle of life continues. A new baby, and this time you're the grandparent!",
		},
		text = "Congratulations! You've become a grandparent!",
		question = "How do you approach this new role?",
		minAge = 45, maxAge = 80,
		oneTime = true,
		priority = "high",
		isMilestone = true,
		requiresFlags = { parent = true },

		-- META
		stage = "senior",
		ageBand = "senior",
		category = "family",
		milestoneKey = "BECOMING_GRANDPARENT",
		tags = { "family", "grandparent", "next_generation" },

		choices = {
			{ text = "Overjoyed and involved", effects = { Happiness = 15 }, setFlags = { grandparent = true, active_grandparent = true }, feedText = "You're going to be the best grandparent!" },
			{ text = "Happy but keeping boundaries", effects = { Happiness = 10 }, setFlags = { grandparent = true }, feedText = "You'll be there when needed." },
			{ text = "Feeling old suddenly", effects = { Happiness = 5 }, setFlags = { grandparent = true }, feedText = "A grandparent already?" },
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: MORE ENGAGING MILESTONES FOR KEY AGES
	-- Making important ages feel SPECIAL and memorable!
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		-- CRITICAL FIX: Renamed from "first_best_friend" to avoid duplicate ID with Childhood.lua
		id = "milestone_first_best_friend",
		title = "Best Friends Forever!",
		emoji = "🤝",
		textVariants = {
			"You've made a BEST FRIEND! Someone you tell all your secrets to!",
			"You found your person! Someone who just GETS you!",
			"They gave you half their cookie. That's when you knew. BEST FRIENDS.",
			"You two are inseparable now. Best friends for LIFE.",
			"Sleepovers, secrets, and shared snacks. You've got a best friend!",
			"They defended you when someone was mean. Friendship LOCKED IN.",
			"You laughed so hard together you cried. That's best friend energy.",
			"Pinky promise sealed it. You're officially best friends forever!",
		},
		text = "You've made a BEST FRIEND! Someone you tell all your secrets to!",
		question = "How did you two become best friends?",
		minAge = 5, maxAge = 8,
		oneTime = true,
		priority = "high",
		isMilestone = true,
		-- CRITICAL FIX: Block if already has best friend to prevent duplicate events
		-- BUG: first_best_friend and milestone_first_best_friend could both trigger
		blockedByFlags = { has_best_friend = true, creative_play = true, builder = true, sporty = true, curious = true },

		stage = "childhood",
		ageBand = "early_childhood",
		category = "social",
		milestoneKey = "FIRST_BEST_FRIEND",
		tags = { "core", "friendship", "social" },

		choices = {
			{ text = "Met on the playground!", effects = { Happiness = 12 }, setFlags = { has_best_friend = true, social_butterfly = true }, feedText = "You two became instant besties!" },
			{ text = "Sat next to each other in class!", effects = { Happiness = 10, Smarts = 2 }, setFlags = { has_best_friend = true }, feedText = "Study buddies who became best friends!" },
			{ text = "Neighbors who became inseparable!", effects = { Happiness = 11 }, setFlags = { has_best_friend = true, neighborhood_kid = true }, feedText = "Always at each other's houses!" },
			{ text = "Connected over video games!", effects = { Happiness = 10, Smarts = 1 }, setFlags = { has_best_friend = true, gamer_kid = true }, feedText = "Gaming buddies for life!" },
		},
	},
	{
		id = "first_pocket_money",
		title = "First Pocket Money!",
		emoji = "💰",
		textVariants = {
			"Your parents started giving you a weekly allowance! Your first real money!",
			"Mom gives you a dollar bill. 'For being good.' YOUR money!",
			"Grandma slipped you a $5 bill. 'Don't tell your parents!' Jackpot!",
			"You did your chores and got PAID. This is amazing!",
			"Your piggy bank is getting heavier. You're basically rich now!",
			"'Here's your allowance,' Dad says. You feel like a real grown-up!",
			"Birthday money from relatives! You can buy ANYTHING (almost)!",
			"You earned money helping the neighbor. Your first income!",
		},
		text = "Your parents started giving you a weekly allowance! Your first real money!",
		question = "What do you do with your allowance?",
		minAge = 6, maxAge = 10,
		oneTime = true,
		priority = "high",
		isMilestone = true,
		-- CRITICAL FIX: Block if already has allowance to prevent duplicate events
		-- BUG: childhood_allowance, child_allowance, and first_pocket_money could all trigger
		blockedByFlags = { gets_allowance = true, saver = true, childhood_saver = true, first_income = true, pocket_money = true },

		stage = "childhood",
		ageBand = "early_childhood",
		category = "finance",
		milestoneKey = "FIRST_POCKET_MONEY",
		tags = { "money", "responsibility", "learning" },

		choices = {
			{ 
				text = "SAVE IT ALL! 🏦", 
				effects = { Happiness = 5, Smarts = 3, Money = 50 }, 
				-- CRITICAL FIX: Set gets_allowance to block other first allowance events
				setFlags = { saver = true, financially_smart = true, gets_allowance = true }, 
				feedText = "You're starting a savings habit early!" 
			},
			{ 
				text = "Spend it on candy! 🍬", 
				effects = { Happiness = 12 }, 
				setFlags = { spender = true, gets_allowance = true }, 
				feedText = "So much candy! Your teeth might regret this!" 
			},
			{ 
				text = "Buy a toy I've been wanting! 🎮 ($20)", 
				effects = { Happiness = 10, Money = -20 }, 
				setFlags = { goal_saver = true, gets_allowance = true }, 
				feedText = "You saved up and bought something special!",
				eligibility = function(state) return (state.Money or 0) >= 20, "💸 Need $20 for the toy" end,
			},
			{ 
				text = "Share with my friends! 💝", 
				effects = { Happiness = 8 }, 
				setFlags = { generous = true }, 
				feedText = "You're a generous kid!" 
			},
		},
	},
	{
		id = "turning_double_digits",
		title = "Double Digits!",
		emoji = "🔟",
		textVariants = {
			"You're turning 10. Double digits. It sounds older somehow. You're not a little kid anymore.",
			"Ten years old. You've officially been alive for a whole decade. That's kind of wild to think about.",
			"Your birthday cake has two numbers on it now - a 1 and a 0. Double digits hit different.",
			"You're 10 now. Your parents keep saying things like 'growing up so fast' and getting weirdly emotional about it.",
			"Double digit birthday. You're closer to being a teenager than being a baby. Time moves fast.",
			"You blow out 10 candles. It takes two breaths this time. You're getting older.",
			"Everyone at your party keeps talking about how you're 10 now. Like it's some kind of achievement. Maybe it is.",
			"Ten whole years of being alive. Your grandparents are acting like you just graduated college or something.",
			"Your age has two numbers in it now. That feels important somehow. Different from last year.",
			"The big 1-0. Your younger cousins look at you like you're ancient. You kind of like that.",
			"You're double digits now. Your parents made a cake with '10' on it and took about a hundred pictures.",
			"Ten years old. You remember being 5 and thinking 10-year-olds were so old. Now you're one of them.",
		},
		text = "You're turning 10 - double digits. Your age has two numbers in it now. That feels like a bigger deal than last year.",
		question = "How do you celebrate?",
		minAge = 10, maxAge = 10,
		oneTime = true,
		priority = "high",
		isMilestone = true,

		stage = "childhood",
		ageBand = "late_childhood",
		category = "life_stage",
		milestoneKey = "DOUBLE_DIGITS",
		tags = { "birthday", "milestone", "growing_up" },

		choices = {
			-- CRITICAL FIX: Children don't pay for their own parties - parents do! Removed money cost
			{ text = "HUGE birthday party!", effects = { Happiness = 15 }, setFlags = { party_person = true }, feedText = "The party of the decade! Everyone came!" },
			{ text = "Special trip with family!", effects = { Happiness = 12, Health = 2 }, setFlags = { family_oriented = true }, feedText = "Made amazing memories with the family!" },
			{ text = "Get a pet as a gift!", effects = { Happiness = 18 }, setFlags = { has_pet = true, animal_lover = true }, feedText = "THE BEST BIRTHDAY GIFT EVER!" },
			{ text = "New gaming console!", effects = { Happiness = 14, Smarts = 1 }, setFlags = { gamer = true }, feedText = "Hours of gaming ahead! Best gift!" },
		},
	},
	{
		-- CRITICAL FIX: Renamed from "first_heartbreak" to avoid duplicate ID with Teen.lua
		id = "milestone_first_heartbreak",
		title = "First Heartbreak",
		emoji = "💔",
		textVariants = {
			"Your first crush doesn't like you back... or worse, likes someone else. It HURTS.",
			"They said 'let's just be friends.' Your heart shattered into a million pieces.",
			"You saw them holding hands with someone else. The world stopped spinning.",
			"The text came: 'I don't feel the same way.' You read it 47 times.",
			"Rejection stings. Your first taste of heartbreak is BRUTAL.",
			"They passed you a note. 'I like your friend, not you.' Ouch.",
			"You told them how you feel. They laughed. Not the reaction you wanted.",
			"Your crush got together with your best friend's crush. And it wasn't you.",
		},
		text = "Your first crush doesn't like you back... or worse, likes someone else. It HURTS.",
		question = "How do you handle your first heartbreak?",
		minAge = 12, maxAge = 16,
		oneTime = true,
		priority = "high",
		isMilestone = true,

		stage = "teen",
		ageBand = "teen",
		category = "relationships",
		milestoneKey = "FIRST_HEARTBREAK",
		tags = { "romance", "emotional", "growing_up" },

		choices = {
			{ 
				text = "Cry it out with friends", 
				effects = { Happiness = -3 }, 
				setFlags = { emotionally_open = true, first_heartbreak = true }, 
				feedText = "Your friends were there for you. It gets better." 
			},
			{ 
				text = "Listen to sad music alone", 
				effects = { Happiness = -5, Smarts = 1 }, 
				setFlags = { introspective = true, first_heartbreak = true }, 
				feedText = "You wrote some deep thoughts in your journal." 
			},
			{ 
				text = "Pretend you don't care", 
				effects = { Happiness = -2 }, 
				setFlags = { guarded_heart = true, first_heartbreak = true }, 
				feedText = "Playing it cool on the outside." 
			},
			{ 
				text = "Channel it into sports/hobbies", 
				effects = { Happiness = 2, Health = 3 }, 
				setFlags = { channels_emotions = true, first_heartbreak = true }, 
				feedText = "You're going to come out stronger from this!" 
			},
		},
	},
	{
		id = "first_paycheck",
		title = "First Paycheck!",
		emoji = "💵",
		textVariants = {
			"You got your FIRST EVER paycheck! All that hard work, and now real money!",
			"Direct deposit hit! Your first paycheck is in the bank!",
			"The check has your name on it. YOU earned this money!",
			"It's not much, but it's YOURS. Your first ever paycheck!",
			"You stare at the dollar amount. Your labor, converted to money. Capitalism!",
			"The boss hands you an envelope. Your first official paycheck!",
			"Payday! That feeling of getting paid for your own work is INCREDIBLE!",
			"The bank account says you have more money. Because YOU worked for it!",
		},
		text = "You got your FIRST EVER paycheck! All that hard work, and now real money!",
		question = "What do you do with your first paycheck?",
		minAge = 14, maxAge = 18,
		oneTime = true,
		priority = "high",
		isMilestone = true,
		requiresJob = true,
		blockedByFlags = { in_prison = true, incarcerated = true },

		stage = "teen",
		ageBand = "teen",
		category = "finance",
		milestoneKey = "FIRST_PAYCHECK",
		tags = { "money", "work", "achievement" },

		choices = {
			{ 
				text = "Open a savings account!", 
				effects = { Happiness = 8, Smarts = 3, Money = 200 }, 
				setFlags = { saver = true, financially_responsible = true }, 
				feedText = "Smart move! Your future self will thank you!" 
			},
			{ 
				text = "Buy something awesome!", 
				effects = { Happiness = 15 }, 
				setFlags = { treat_yourself = true }, 
				feedText = "You earned it! Enjoy that purchase!" 
			},
			{ 
				text = "Help the family with bills!", 
				effects = { Happiness = 6, Smarts = 2 }, 
				setFlags = { family_helper = true, mature_for_age = true }, 
				feedText = "Your family appreciates your contribution!" 
			},
			{ 
				text = "Blow it all on a weekend! ($150)", 
				effects = { Happiness = 12, Money = -150 }, 
				setFlags = { yolo_spender = true }, 
				feedText = "That was FUN! ...now you're broke again.",
				eligibility = function(state) return (state.Money or 0) >= 150, "💸 Need $150 to splurge" end,
			},
		},
	},
	{
		id = "milestone_moving_out",  -- CRITICAL FIX: Renamed to avoid duplicate ID
		title = "Moving Out!",
		emoji = "🏠",
		text = "It's time to leave the nest! You're getting your own place! Rent will be about $900/month.",
		question = "How do you feel about this huge step?",
		minAge = 18, maxAge = 25,
		oneTime = true,
		priority = "high",
		isMilestone = true,
		
		-- CRITICAL FIX: Can't move out if already moved out or broke!
		-- CRITICAL FIX #ROYAL-10: Royalty lives in palace - no renting apartments!
		blockedByFlags = {
			moved_out = true,
			has_own_place = true,
			has_apartment = true,
			in_prison = true,
			homeless = true,
			is_royalty = true,
			born_royal = true,
		},
		
		-- CRITICAL FIX: Must be able to AFFORD to move out!
		eligibility = function(state)
			local money = state.Money or 0
			-- Need at least $1000 to move out
			if money < 1000 then
				return false, "💸 You need at least $1,000 to move out! Save up first."
			end
			-- If no job, need more savings
			if not state.CurrentJob and money < 5000 then
				return false, "💸 Without a job, you need $5,000+ saved to move out safely!"
			end
			return true
		end,

		stage = "adult",
		ageBand = "young_adult",
		category = "life_stage",
		milestoneKey = "MOVING_OUT",
		tags = { "independence", "adult", "home" },

		choices = {
			{ 
				text = "FREEDOM! So excited!", 
				effects = { Happiness = 15, Money = -500 }, 
				-- CRITICAL FIX: Set ALL housing flags for consistency
				setFlags = { 
					moved_out = true, 
					independent = true,
					has_own_place = true,
					has_apartment = true,
					renting = true,
				}, 
				feedText = "Your own place! No more rules! Rent is $900/month.",
				onResolve = function(state)
					state.HousingState = state.HousingState or {}
					state.HousingState.status = "renter"
					state.HousingState.type = "apartment"
					state.HousingState.rent = 900
					state.HousingState.yearsWithoutPayingRent = 0
					state.HousingState.missedRentYears = 0
					state.HousingState.moveInYear = state.Year or 2025
					state.Flags.living_with_parents = nil
				end,
			},
			{ 
				text = "Nervous but ready", 
				effects = { Happiness = 8, Smarts = 2, Money = -500 }, 
				setFlags = { 
					moved_out = true, 
					cautious_adult = true,
					has_own_place = true,
					has_apartment = true,
					renting = true,
				}, 
				feedText = "A big step, but you've got this. Budget carefully!",
				onResolve = function(state)
					state.HousingState = state.HousingState or {}
					state.HousingState.status = "renter"
					state.HousingState.type = "apartment"
					state.HousingState.rent = 900
					state.HousingState.yearsWithoutPayingRent = 0
					state.HousingState.missedRentYears = 0
					state.HousingState.moveInYear = state.Year or 2025
					state.Flags.living_with_parents = nil
				end,
			},
			{ 
				text = "Will miss home", 
				effects = { Happiness = 5, Money = -500 }, 
				setFlags = { 
					moved_out = true, 
					homebody = true,
					has_own_place = true,
					has_apartment = true,
					renting = true,
				}, 
				feedText = "It's bittersweet leaving home. But your own space awaits!",
				onResolve = function(state)
					state.HousingState = state.HousingState or {}
					state.HousingState.status = "renter"
					state.HousingState.type = "apartment"
					state.HousingState.rent = 900
					state.HousingState.yearsWithoutPayingRent = 0
					state.HousingState.missedRentYears = 0
					state.HousingState.moveInYear = state.Year or 2025
					state.Flags.living_with_parents = nil
				end,
			},
			{ 
				-- CRITICAL FIX: Show deposit cost!
				text = "Get roommates ($250 deposit)", 
				effects = { Happiness = 10, Money = -250 }, 
				eligibility = function(state) return (state.Money or 0) >= 250, "💸 Need $250 deposit" end,
				setFlags = { 
					moved_out = true, 
					has_roommates = true,
					has_own_place = true,
					has_apartment = true,
					renting = true,
				}, 
				feedText = "Living with friends! Your share is $500/month.",
				onResolve = function(state)
					state.HousingState = state.HousingState or {}
					state.HousingState.status = "renter"
					state.HousingState.type = "shared_apartment"
					state.HousingState.rent = 500
					state.HousingState.yearsWithoutPayingRent = 0
					state.HousingState.missedRentYears = 0
					state.HousingState.moveInYear = state.Year or 2025
					state.Flags.living_with_parents = nil
				end,
			},
			-- CRITICAL FIX: FREE option to stay home longer
			{ 
				text = "Stay home to save more first", 
				effects = { Happiness = 2, Money = 200 }, 
				setFlags = { 
					living_with_parents = true,
					saving_for_apartment = true,
				}, 
				feedText = "🏠 Staying with family a bit longer. Smart financial move. No rush!",
				-- CRITICAL FIX: Can't stay with parents if they're dead!
				eligibility = function(state)
					local flags = state.Flags or {}
					if flags.orphan or flags.lost_both_parents then
						return false, "Your parents have passed away"
					end
					if state.Relationships then
						local hasLivingParent = false
						for id, rel in pairs(state.Relationships) do
							if rel and (rel.role == "Mother" or rel.role == "Father" or rel.type == "parent") then
								if rel.alive ~= false and rel.deceased ~= true then
									hasLivingParent = true
									break
								end
							end
						end
						if not hasLivingParent then
							return false, "Your parents have passed away"
						end
					end
					return true
				end,
			},
		},
	},
}

-- CRITICAL FIX #135: Export events in standard format for LifeEvents loader
-- The init.lua module loader expects .events, .Events, or .LifeEvents array
Milestones.LifeEvents = Milestones.events

return Milestones
