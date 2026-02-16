--[[
    Adult Expanded Events (Ages 18-60)
    100+ additional adult events with deep, realistic scenarios
    All events use randomized outcomes - NO god mode
]]

local AdultExpanded = {}

local STAGE = "adult"

AdultExpanded.events = {
	-- ══════════════════════════════════════════════════════════════════════════════
	-- YOUNG ADULT TRANSITION (Ages 18-25)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "adult_leaving_home",
		title = "Leaving the Nest",
		emoji = "🏠",
		text = "Time to move out of your parents' house!",
		-- CRITICAL FIX #943: Added text variations and dynamic text for variety
		textVariants = {
			"The boxes are packed. Keys in hand. Time to start a new chapter!",
			"Your parents look at you with pride (and a little sadness). You're moving out!",
			"Freedom is calling! Time to leave the nest and spread your wings!",
			"This is it. Your own place. Real adulthood begins now.",
			"Goodbye childhood bedroom. Hello independence (and bills)!",
		},
		getDynamicText = function(state)
			local money = state.Money or 0
			if money >= 5000 then
				return "You've saved up enough! Time to move out and start your independent life. You're READY!"
			elseif money >= 1000 then
				return "Time to move out of your parents' house! You have some savings - hopefully enough..."
			else
				return "It's time to leave home, but money is tight. Can you make it on your own?"
			end
		end,
		question = "How does moving out go?",
		minAge = 18, maxAge = 24,
		oneTime = true,
		stage = STAGE,
		ageBand = "young_adult",
		category = "life_transition",
		tags = { "independence", "moving", "adult" },
		
		-- CRITICAL: Random move out outcome
		choices = {
			{
				text = "Move out and thrive ($1,000)",
				effects = { Money = -1000 }, -- CRITICAL FIX: Moving out costs money!
				feedText = "On your own for the first time...",
				-- CRITICAL FIX: Check if player can afford to move out
				eligibility = function(state)
					local money = state.Money or 0
					if money < 1000 then
						return false, "💸 Need at least $1,000 to move out (deposit + first month)"
					end
					return true
				end,
				onResolve = function(state)
					local money = state.Money or 0
					state.Flags = state.Flags or {}
					state.Flags.moved_out = true -- CRITICAL FIX: Set moved_out flag
					state.Flags.has_own_place = true
					state.Flags.renting = true
					state.Flags.has_apartment = true
					
					if money < 1500 then
						state:ModifyStat("Happiness", -6)
						state:AddFeed("🏠 Moved out but struggling. Bills are real. Scary.")
					else
						local roll = math.random()
						if roll < 0.50 then
							state:ModifyStat("Happiness", 10)
							state.Flags.independent = true
							state:AddFeed("🏠 FREEDOM! Your own place! Adult life begins!")
						else
							state:ModifyStat("Happiness", 4)
							state:AddFeed("🏠 It's harder than expected but you're managing.")
						end
					end
				end,
			},
		{
			-- CRITICAL FIX: Changed from "Struggle and return home" - user complained it made no sense
			-- "IT SAYS STRUGGLE AND RETURN HOME THATS NOT A GOOD THING MAKES NO SENSE CUZ IM LEAVING I HAVNT LEFT YET"
			text = "Not ready yet - stay with parents",
			effects = { Happiness = -3, Money = 200 },
			setFlags = { lives_with_parents = true, chose_to_stay = true },
			feedText = "You decided you're not quite ready to leave. Saving more money first.",
		},
			{
				text = "Get roommates to afford it ($500)",
				effects = { Money = -500 }, -- CRITICAL FIX: Shared costs
				feedText = "Living with strangers...",
				-- CRITICAL FIX: Check if player can afford roommate situation
				eligibility = function(state)
					local money = state.Money or 0
					if money < 500 then
						return false, "💸 Need at least $500 for shared deposit"
					end
					return true
				end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.moved_out = true -- CRITICAL FIX: Set moved_out flag
					state.Flags.has_own_place = true
					state.Flags.renting = true
					state.Flags.has_roommates = true
					
					local roll = math.random()
					if roll < 0.45 then
						state:ModifyStat("Happiness", 6)
						state.Flags.good_roommates = true
						state:AddFeed("🏠 Roommates are great! Like having friends around!")
					elseif roll < 0.75 then
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🏠 Roommates are... tolerable. Could be worse.")
					else
						state:ModifyStat("Happiness", -5)
						state.Flags.bad_roommates = true
						state:AddFeed("🏠 NIGHTMARE roommates. Dishes everywhere. So loud.")
					end
				end,
			},
			{
				text = "Stay home and save money",
				effects = { Money = 500, Happiness = -2 },
				setFlags = { lives_with_parents = true },
				feedText = "Smart financially but feel like you're behind.",
			},
		},
	},
	{
		id = "adult_college_experience",
		title = "College Life",
		emoji = "🎓",
		text = "The college experience is shaping who you become.",
		question = "What's your college experience like?",
		minAge = 18, maxAge = 23,
		baseChance = 0.35,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresFlags = { in_college = true },
		stage = STAGE,
		ageBand = "young_adult",
		category = "education",
		tags = { "college", "education", "growth" },
		
		choices = {
			{ text = "Focused on academics", effects = { Smarts = 5, Happiness = -1 }, setFlags = { bookworm = true }, feedText = "Library is your second home. GPA is priority." },
			{ text = "Full social experience", effects = { Happiness = 6, Smarts = 1, Health = -1 }, setFlags = { social_butterfly_college = true }, feedText = "Parties, events, friends. The 'college experience'." },
			{ text = "Balanced approach", effects = { Smarts = 3, Happiness = 4, Health = 1 }, setFlags = { balanced_college = true }, feedText = "Study hard, play hard. Best of both worlds." },
			{ text = "Struggling to fit in", effects = { Happiness = -5, Smarts = 2 }, setFlags = { lonely_college = true }, feedText = "Everyone else seems to have friends. You don't." },
			{ text = "Working while studying", effects = { Smarts = 2, Money = 300, Health = -2 }, setFlags = { working_student = true }, feedText = "Exhausting but necessary. No time for fun." },
		},
	},
	{
		id = "adult_existential_crisis_early",
		title = "Quarter-Life Crisis",
		emoji = "🤯",
		text = "Am I doing this right? What am I doing with my life?!",
		question = "How do you handle the existential crisis?",
		minAge = 22, maxAge = 28,
		oneTime = true,
		stage = STAGE,
		ageBand = "young_adult",
		category = "psychology",
		tags = { "crisis", "identity", "adult" },
		
		choices = {
			{ 
				text = "Panic and make impulsive changes ($500)", 
				effects = { Happiness = 2, Money = -500 }, 
				setFlags = { impulsive_change = true }, 
				feedText = "Quit job, dyed hair, bought something stupid. Felt good briefly.",
				eligibility = function(state) return (state.Money or 0) >= 500, "💸 Can't afford impulsive spending" end,
			},
			{ text = "Trust the process - keep going", effects = { Happiness = 3, Smarts = 2 }, setFlags = { patient_growth = true }, feedText = "Everyone goes through this. Stay the course." },
			{ 
				text = "Completely change direction ($300)", 
				effects = { Happiness = 5, Money = -300 }, 
				setFlags = { major_life_change = true }, 
				feedText = "Screw it. New career, new city, new you.",
				eligibility = function(state) return (state.Money or 0) >= 300, "💸 Can't afford a major change right now" end,
			},
			{ 
				text = "Seek therapy and guidance ($100)", 
				effects = { Happiness = 6, Smarts = 3, Money = -100 }, 
				setFlags = { therapy_helps = true }, 
				feedText = "Working through it with professional help.",
				eligibility = function(state) return (state.Money or 0) >= 100, "💸 Can't afford therapy right now" end,
			},
			{ text = "Distract yourself from thinking about it", effects = { Happiness = -2 }, feedText = "Video games, partying, anything but thinking." },
		},
	},
	{
		id = "adult_student_loans",
		title = "Student Loan Reality",
		emoji = "📄",
		text = "Those student loans are coming due.",
		question = "How are you handling the debt?",
		minAge = 22, maxAge = 35,
		baseChance = 0.4,
		cooldown = 4,
		requiresFlags = { college_grad = true },
		stage = STAGE,
		ageBand = "young_adult",
		category = "finance",
		tags = { "debt", "loans", "money" },
		
		choices = {
			{ 
				text = "Aggressively paying them off ($400)", 
				effects = { Happiness = -2, Money = -400, Smarts = 2 }, 
				setFlags = { paying_loans = true }, 
				feedText = "Every spare dollar to loans. Ramen life.",
				eligibility = function(state) return (state.Money or 0) >= 400, "💸 Can't afford aggressive payments ($400)" end,
			},
			{ 
				text = "Just making minimum payments ($100)", 
				effects = { Money = -100 }, 
				feedText = "Interest is killing you but it's all you can afford.",
				eligibility = function(state) return (state.Money or 0) >= 100, "💸 Can't afford minimum payments ($100)" end,
			},
			{ 
				text = "Income-based repayment plan ($75)", 
				effects = { Money = -75, Smarts = 1 }, 
				feedText = "Lower payments but loans stretch on forever.",
				eligibility = function(state) return (state.Money or 0) >= 75, "💸 Can't afford income-based payments ($75)" end,
			},
			{ 
				text = "Defer payments for now", 
				effects = { Happiness = -3 }, 
				setFlags = { deferred_loans = true }, 
				feedText = "Deferred for now. Interest keeps growing though.",
			},
			{ text = "Got lucky - loans forgiven", effects = { Happiness = 10, Money = 200 }, setFlags = { loans_forgiven = true }, feedText = "Some program or luck - debt free! Life-changing!" },
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- RELATIONSHIPS & DATING (Ages 18-50)
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Dynamic text and choices for royalty vs commoners
	-- User bug: Dating scene should be different for royalty (media scrutiny, nobles, etc.)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "adult_dating_scene",
		title = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return "Royal Romance Prospects"
			end
			return "Dating Scene"
		end,
		emoji = "💕",
		text = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return "As a royal, your love life is under constant media scrutiny. Every potential partner is vetted by the palace. Your family has opinions. The public has opinions. But you still want to find real love... right?"
			elseif (state.Fame or 0) >= 50 then
				return "Dating as a celebrity is complicated. Everyone wants to date you, but do they like YOU or your fame? Paparazzi follow your every date. Privacy is a luxury."
			elseif flags.parents_divorced and flags.trust_issues_early then
				return "Dating terrifies you, if you're honest. You watched the people who were supposed to love each other forever just... stop. Every time someone gets close, a voice whispers: they'll leave too. But you can't be alone forever. Can you?"
			elseif flags.parents_divorced then
				return "Navigating dating when your main model for relationships ended in divorce. You're determined to do it differently. Or maybe you're just scared of making the same mistakes."
			elseif flags.emotionally_withdrawn then
				return "People say you're hard to read. 'Mysterious' if they're being kind, 'cold' if they're not. Truth is, you learned young that opening up gets you hurt. But someone is trying to get past those walls."
			end
			return "Navigating adult dating life."
		end,
		question = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return "How do you approach royal romance?"
			end
			return "How's your dating life going?"
		end,
		minAge = 18, maxAge = 45,
		baseChance = 0.4,
		cooldown = 4,
		requiresSingle = true,
		stage = STAGE,
		ageBand = "adult",
		category = "romance",
		tags = { "dating", "relationships", "love" },
		
		-- CRITICAL FIX: Dynamic choices based on royalty/fame status
		choices = function(state)
			local flags = state.Flags or {}
			-- CRITICAL FIX: Check all possible royal flags for consistency
			local isRoyal = flags.is_royalty or flags.born_royal or flags.royal_birth or flags.is_royal
			local isFamous = (state.Fame or 0) >= 50
			
			if isRoyal then
				-- Royal dating choices - arranged marriages, noble suitors, etc.
				return {
					{
						index = 1,
						text = "👑 Attend a royal ball - meet other nobles",
						effects = { Happiness = 8 },
						feedText = "A formal event with potential suitors...",
						onResolve = function(state)
							local looks = (state.Stats and state.Stats.Looks) or 50
							local roll = math.random()
							local successChance = 0.40 + (looks / 200) -- Higher chance for royals
							if roll < successChance then
								if state.ModifyStat then state:ModifyStat("Happiness", 12) end
								state.Flags = state.Flags or {}
								state.Flags.met_noble_suitor = true
								state.Flags.has_partner = true
								state.Flags.dating_aristocrat = true
								if state.AddFeed then state:AddFeed("💕 You met a charming noble at the ball! The palace approves!") end
								if state.AddRelationship then
									state:AddRelationship("Noble Partner", "romantic", 0.75)
								end
							else
								if state.ModifyStat then state:ModifyStat("Happiness", 3) end
								if state.AddFeed then state:AddFeed("💕 No spark at the ball, but you made good political connections.") end
							end
						end,
					},
					{
						index = 2,
						text = "💒 Consider an arranged match",
						effects = { Happiness = 3, Smarts = 2 },
						setFlags = { considering_arranged = true },
						feedText = "Reviewing the family's suggested matches...",
						onResolve = function(state)
							state.Flags = state.Flags or {}
							state.Flags.arranged_options = true
							if state.AddFeed then 
								state:AddFeed("💕 Your family has several suitable matches in mind. Perhaps love will grow?") 
							end
						end,
					},
					{
						index = 3,
						text = "❤️ Date a commoner secretly",
						effects = { Happiness = 10 },
						setFlags = { secret_relationship = true },
						feedText = "A forbidden romance...",
						onResolve = function(state)
							local roll = math.random()
							if roll < 0.60 then
								if state.ModifyStat then state:ModifyStat("Happiness", 15) end
								state.Flags = state.Flags or {}
								state.Flags.has_partner = true
								state.Flags.commoner_love = true
								if state.AddFeed then state:AddFeed("💕 Found true love outside the palace walls! But you'll have to keep it secret...") end
								if state.AddRelationship then
									state:AddRelationship("Secret Love", "romantic", 0.85)
								end
							else
								if state.ModifyStat then state:ModifyStat("Happiness", -3) end
								state.Flags.scandal_risk = true
								if state.AddFeed then state:AddFeed("💕 The tabloids are suspicious. Someone might have seen you...") end
							end
						end,
					},
					{
						index = 4,
						text = "📵 Focus on royal duties - love can wait",
						effects = { Happiness = 2, Smarts = 3 },
						royaltyEffect = { dutiesCompleted = 2, popularity = 3 },
						setFlags = { duty_focused = true },
						feedText = "Putting the crown before the heart.",
					},
				}
			else
				-- Regular dating choices for commoners
				return {
					{
						index = 1,
						text = "Try dating apps",
						effects = {},
						feedText = "Swiping left, swiping right...",
						onResolve = function(state)
							local looks = (state.Stats and state.Stats.Looks) or 50
							local roll = math.random()
							local successChance = 0.25 + (looks / 150)
							if roll < successChance then
								if state.ModifyStat then state:ModifyStat("Happiness", 8) end
								state.Flags = state.Flags or {}
								state.Flags.found_partner_apps = true
								state.Flags.has_partner = true
								if state.AddFeed then state:AddFeed("💕 Found someone special! Dating apps worked!") end
								if state.AddRelationship then
									state:AddRelationship("Partner", "romantic", 0.70)
								end
							elseif roll < 0.65 then
								if state.ModifyStat then state:ModifyStat("Happiness", 2) end
								if state.AddFeed then state:AddFeed("💕 Some okay dates. Nothing special yet.") end
							else
								if state.ModifyStat then state:ModifyStat("Happiness", -4) end
								if state.AddFeed then state:AddFeed("💕 Dating app burnout. Soul-crushing experience.") end
							end
						end,
					},
					{
						index = 2,
						text = "Meet people organically",
						effects = {},
						feedText = "Through friends, hobbies, work...",
						onResolve = function(state)
							local roll = math.random()
							if roll < 0.35 then
								if state.ModifyStat then state:ModifyStat("Happiness", 10) end
								state.Flags = state.Flags or {}
								state.Flags.found_partner_organic = true
								state.Flags.has_partner = true
								if state.AddFeed then state:AddFeed("💕 Met someone amazing naturally! Real connection!") end
								if state.AddRelationship then
									state:AddRelationship("Partner", "romantic", 0.80)
								end
							else
								if state.ModifyStat then state:ModifyStat("Happiness", 2) end
								if state.AddFeed then state:AddFeed("💕 Still looking but enjoying life.") end
							end
						end,
					},
					{
						index = 3,
						text = "Focus on yourself instead",
						effects = { Happiness = 4, Smarts = 2, Health = 2 },
						setFlags = { self_focused = true },
						feedText = "Working on yourself first. That's healthy.",
					},
					{
						index = 4,
						text = "Burnt out from dating",
						effects = { Happiness = -3 },
						setFlags = { dating_exhausted = true },
						feedText = "Taking a break. It's exhausting out there.",
					},
				}
			end
		end,
	},
	{
		id = "adult_serious_relationship",
		title = "Getting Serious",
		emoji = "💍",
		text = "Your relationship is getting serious. Big conversations are happening.",
		question = "Where is this relationship going?",
		-- CRITICAL FIX #RETENTION-8: Extended maxAge from 45 to 65 - serious relationships at any age!
		minAge = 22, maxAge = 65,
		baseChance = 0.3,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresPartner = true,
		-- CRITICAL FIX: Can't have relationship milestones in prison
		blockedByFlags = { in_prison = true, incarcerated = true },
		stage = STAGE,
		ageBand = "adult",
		category = "romance",
		tags = { "relationship", "commitment", "future" },
		
		choices = {
			{ text = "Ready to commit fully", effects = { Happiness = 8 }, setFlags = { committed_relationship = true }, feedText = "This is the one. You're all in." },
			{ text = "Not sure - need more time", effects = { Happiness = -2 }, feedText = "Love them but scared of commitment. Stalling." },
			{ text = "Having doubts about compatibility", effects = { Happiness = -5 }, setFlags = { relationship_doubts = true }, feedText = "Something doesn't feel right. Can't ignore it." },
			{ text = "Ready for marriage discussion", effects = { Happiness = 6 }, setFlags = { marriage_minded = true }, feedText = "Talking about forever. Exciting and terrifying." },
		},
	},
	{
		id = "adult_relationship_challenges",
		title = "Relationship Challenges",
		emoji = "💔",
		text = "Every relationship has rough patches.",
		question = "What challenge are you facing?",
		minAge = 20, maxAge = 55,
		baseChance = 0.35,
		cooldown = 4,
		requiresPartner = true,
		-- CRITICAL FIX: Can't have normal relationship issues while in prison
		blockedByFlags = { in_prison = true, incarcerated = true },
		stage = STAGE,
		ageBand = "adult",
		category = "romance",
		tags = { "relationship", "conflict", "challenges" },
		
		choices = {
			{
				text = "Communication breaking down",
				effects = {},
				feedText = "You're talking but not hearing each other...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 4)
						state:AddFeed("💔 Worked through it. Communication improved.")
					else
						state:ModifyStat("Happiness", -6)
						state.Flags = state.Flags or {}
						state.Flags.communication_issues = true
						state:AddFeed("💔 Still struggling to connect. Walls are up.")
					end
				end,
			},
			{
				text = "Trust issues emerging",
				effects = { Happiness = -6 },
				setFlags = { trust_issues = true },
				feedText = "Something feels off. Trust is wavering.",
			},
			{
				text = "Different life goals",
				effects = { Happiness = -5 },
				setFlags = { incompatible_goals = true },
				feedText = "Want different things. How do you compromise?",
			},
			{
				text = "Growing apart slowly",
				effects = { Happiness = -4 },
				setFlags = { drifting_apart = true },
				feedText = "Comfortable but distant. When did this happen?",
			},
			{
				text = "Working through it together",
				effects = { Happiness = 5, Smarts = 2 },
				setFlags = { relationship_work = true },
				feedText = "Committed to fixing things. Together.",
			},
		},
	},
	{
		id = "adult_breakup",
		title = "The Breakup",
		emoji = "💔",
		text = "The relationship has ended.",
		question = "How do you handle the breakup?",
		minAge = 18, maxAge = 55,
		baseChance = 0.45,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresPartner = true,
		stage = STAGE,
		ageBand = "adult",
		category = "romance",
		tags = { "breakup", "heartbreak", "change" },
		
		-- CRITICAL FIX: Clear relationship flags on breakup!
		onComplete = function(state)
			state.Flags = state.Flags or {}
			-- Save ex data before clearing
			if state.Relationships and state.Relationships.partner then
				state.Relationships.ex = state.Relationships.partner
				state.Relationships.last_ex = state.Relationships.partner
				state.Relationships.ex.breakupAge = state.Age
			end
			-- Clear relationship flags
			state.Flags.has_partner = nil
			state.Flags.dating = nil
			state.Flags.committed_relationship = nil
			state.Flags.engaged = nil
			state.Flags.single = true
			state.Flags.recently_single = true
			-- Clear partner
			if state.Relationships then
				state.Relationships.partner = nil
			end
		end,
		
		choices = {
			{ text = "Devastated - takes years to recover", effects = { Happiness = -15, Health = -5 }, setFlags = { heartbroken_adult = true }, feedText = "World shattered. Everything reminds you of them." },
			{ text = "Sad but know it's right", effects = { Happiness = -6, Smarts = 2 }, setFlags = { mature_breakup = true }, feedText = "Hurts but it was the right decision." },
			{ text = "Already moving on", effects = { Happiness = 2 }, setFlags = { quick_recovery = true }, feedText = "Checked out emotionally a while ago." },
			{ text = "Thrown yourself into work/hobbies", effects = { Happiness = -2, Smarts = 3, Money = 200 }, setFlags = { breakup_productivity = true }, feedText = "Channeling pain into productivity. Cope mechanism." },
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CAREER DEVELOPMENT (Ages 22-55)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "adult_career_choice",
		title = "Career Direction",
		emoji = "🧭",
		text = "Time to figure out what you want to do with your professional life.",
		question = "What career direction are you taking?",
		minAge = 20, maxAge = 30,
		oneTime = true,
		stage = STAGE,
		ageBand = "young_adult",
		category = "career",
		tags = { "career", "choices", "future" },
		
		choices = {
			{ text = "Follow your passion", effects = { Happiness = 6 }, setFlags = { follows_passion = true }, feedText = "Money isn't everything. Do what you love!" },
			{ text = "Chase the money", effects = { Happiness = -2, Money = 300 }, setFlags = { money_motivated = true }, feedText = "Passion doesn't pay bills. Money first." },
			{ text = "Practical middle ground", effects = { Happiness = 3, Money = 100, Smarts = 2 }, setFlags = { pragmatic_career = true }, feedText = "Something you like that also pays. Balance." },
			{ text = "Still figuring it out", effects = { Happiness = -3 }, setFlags = { career_lost = true }, feedText = "No idea what you want. Floating." },
		},
	},
	{
		id = "adult_job_interview",
		title = "Big Interview",
		emoji = "👔",
		text = "You have an interview for a job you really want!",
		question = "How does the interview go?",
		minAge = 18, maxAge = 55,
		baseChance = 0.3,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "career",
		tags = { "interview", "job", "opportunity" },
		
		-- CRITICAL: Random interview outcome based on Smarts
		choices = {
			{
				text = "Give it your all",
				effects = {},
				feedText = "You walk into the interview room...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random()
					local successChance = 0.25 + (smarts / 200) + (looks / 400)
					if roll < successChance then
						state:ModifyStat("Happiness", 12)
						state.Money = (state.Money or 0) + 500
						state.Flags = state.Flags or {}
						state.Flags.got_dream_job = true
						state:AddFeed("👔 YOU GOT THE JOB! Dream opportunity landed!")
					elseif roll < successChance + 0.30 then
						state:ModifyStat("Happiness", 4)
						state:AddFeed("👔 Good interview but didn't get it. Close though.")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("👔 Bombed it. Nervous wreck. No callback.")
					end
				end,
			},
			{
				text = "Too nervous - blow it",
				effects = { Happiness = -6 },
				setFlags = { interview_anxiety = true },
				feedText = "Anxiety took over. Couldn't think straight.",
			},
		},
	},
	{
		id = "adult_career_setback",
		title = "Career Setback",
		emoji = "📉",
		text = "Your career has hit a roadblock.",
		question = "What setback are you facing?",
		minAge = 25, maxAge = 55,
		baseChance = 0.455,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresJob = true,
		stage = STAGE,
		ageBand = "adult",
		category = "career",
		tags = { "career", "setback", "challenge" },
		
		choices = {
			{ text = "Passed over for promotion", effects = { Happiness = -6 }, setFlags = { passed_over = true }, feedText = "Less qualified person got it. Politics." },
			{ text = "Project failed publicly", effects = { Happiness = -7, Smarts = 2 }, setFlags = { public_failure = true }, feedText = "Big failure everyone saw. Reputation hurt." },
			{ text = "Company restructuring - demoted", effects = { Happiness = -8 }, setFlags = { demoted = true }, feedText = "Through no fault of yours. Still humiliating." },
			{ text = "Burnout affecting performance", effects = { Happiness = -5, Health = -4 }, setFlags = { burnout = true }, feedText = "Can't perform at your best. Exhausted." },
			{ text = "Industry changing - skills outdated", effects = { Happiness = -4, Smarts = -2 }, setFlags = { outdated_skills = true }, feedText = "World moved on. Need to upskill or die." },
		},
	},
	{
		id = "adult_career_peak",
		title = "Career Peak",
		emoji = "🏆",
		textVariants = {
			"You've been CRUSHING it at work. The results speak for themselves and everyone notices.",
			"Your boss pulled you aside: 'You're one of the best we've ever had.' Career high moment!",
			"That big project you led? It exceeded every metric. You're on top of the world professionally.",
			"Industry recognition is flowing in. Your name is being mentioned at conferences and events.",
			"The numbers don't lie - you've outperformed every expectation this year. Career peak unlocked.",
			"Colleagues are coming to YOU for advice now. You're the expert. You're the standard.",
		},
		text = "You've achieved something significant in your career!",
		question = "What's your achievement?",
		minAge = 28, maxAge = 55,
		baseChance = 0.45,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresJob = true,
		stage = STAGE,
		ageBand = "adult",
		category = "career",
		tags = { "success", "achievement", "career" },
		
		choices = {
			{ text = "Major promotion", effects = { Happiness = 10, Money = 500, Smarts = 2 }, setFlags = { promoted = true }, feedText = "Corner office! Big title! You made it!" },
			{ text = "Industry recognition", effects = { Happiness = 8, Smarts = 3 }, setFlags = { industry_recognized = true }, feedText = "Award, article, something. You're known now." },
			{ text = "Led successful project", effects = { Happiness = 7, Money = 300, Smarts = 3 }, feedText = "Your project was a hit. Leadership skills proven." },
			{ text = "Became the expert", effects = { Happiness = 6, Smarts = 5 }, setFlags = { subject_expert = true }, feedText = "People come to YOU for answers. Respected." },
		},
	},
	{
		id = "adult_side_hustle",
		title = "Side Hustle",
		emoji = "💡",
		text = "Thinking about starting something on the side.",
		question = "What kind of side hustle?",
		minAge = 22, maxAge = 50,
		baseChance = 0.3,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "business",
		tags = { "business", "money", "hustle" },
		
		-- CRITICAL: Random hustle outcome
		choices = {
			{
				text = "Freelancing in your skills",
				effects = {},
				feedText = "Offering your services...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					if roll < 0.45 then
						state.Money = (state.Money or 0) + 400
						state:ModifyStat("Happiness", 4)
						state:ModifyStat("Smarts", 2)
						state.Flags = state.Flags or {}
						state.Flags.successful_freelancer = true
						state:AddFeed("💡 Clients are coming! Making good side income!")
					else
						state:ModifyStat("Happiness", -2)
						state:ModifyStat("Smarts", 1)
						state:AddFeed("💡 Harder than expected. Barely any clients.")
					end
				end,
			},
			{
				text = "Selling things online",
				effects = {},
				feedText = "Opening an online shop...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.35 then
						state.Money = (state.Money or 0) + 300
						state:ModifyStat("Happiness", 5)
						state.Flags = state.Flags or {}
						state.Flags.online_seller = true
						state:AddFeed("💡 Sales are coming in! Entrepreneur vibes!")
					elseif roll < 0.70 then
						state.Money = (state.Money or 0) + 50
						state:AddFeed("💡 Trickle of sales. Not quitting the day job.")
					else
						-- CRITICAL FIX: Prevent negative money
						state.Money = math.max(0, (state.Money or 0) - 100)
						state:AddFeed("💡 Inventory sitting unsold. Money lost.")
					end
				end,
			},
			{
				text = "Gig economy work",
				effects = { Health = -2, Money = 200 },
				setFlags = { gig_worker = true },
				feedText = "Driving, delivering, tasking. It adds up.",
			},
			{
				text = "Creating content online",
				effects = {},
				feedText = "Building an online presence...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.15 then
						state.Money = (state.Money or 0) + 1000
						state:ModifyStat("Happiness", 10)
						state.Flags = state.Flags or {}
						state.Flags.content_creator = true
						state:AddFeed("💡 BLEW UP! Going viral! Making real money!")
					elseif roll < 0.40 then
						state.Money = (state.Money or 0) + 100
						state:ModifyStat("Happiness", 3)
						state:AddFeed("💡 Small following. Slow growth but it's something.")
					else
						state:ModifyStat("Happiness", -3)
						state:AddFeed("💡 Creating into the void. Nobody watching.")
					end
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- FINANCES & MONEY (Ages 22-60)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "adult_financial_emergency",
		title = "Financial Emergency",
		emoji = "🚨",
		text = "An unexpected expense has hit!",
		question = "How do you handle it?",
		minAge = 20, maxAge = 60,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "finance",
		tags = { "money", "emergency", "stress" },
		
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Block financial emergency for wealthy/royalty players!
		-- User bug: "IM ROYALTY AND RICH WHY AM I GETTING FINANCIAL EMERGENCY"
		-- Rich people and royalty don't stress about $200-800 expenses!
		-- ═══════════════════════════════════════════════════════════════════════════════
		eligibility = function(state)
			local money = state.Money or 0
			local flags = state.Flags or {}
			
			-- Royalty has staff to handle emergencies
			if flags.is_royalty or flags.born_royal then
				return false, "Royalty has staff for emergencies"
			end
			
			-- Rich people can absorb small emergencies without stress
			if money >= 50000 then
				return false, "Too wealthy to stress about this"
			end
			
			-- Famous people with money also don't worry
			if (state.Fame or 0) >= 40 and money >= 20000 then
				return false, "Famous and wealthy"
			end
			
			return true
		end,
		
		-- CRITICAL: Random emergency - player doesn't choose what happens
		choices = {
			{
				text = "Deal with the emergency",
				effects = {},
				feedText = "The bill arrives...",
				onResolve = function(state)
					local money = state.Money or 0
					local roll = math.random()
					local expense = math.random(200, 800)
					if money >= expense then
						state.Money = money - expense
						state:ModifyStat("Happiness", -4)
						state:AddFeed(string.format("🚨 Paid $%d for emergency. Painful but handled.", expense))
					else
						state.Money = math.max(0, money - expense)
						state:ModifyStat("Happiness", -10)
						state.Flags = state.Flags or {}
						state.Flags.in_debt = true
						state:AddFeed(string.format("🚨 Couldn't afford $%d emergency. In debt now.", expense))
					end
				end,
			},
		},
	},
	{
		id = "adult_investment_opportunity",
		title = "Investment Opportunity",
		emoji = "📈",
		text = "An investment opportunity presents itself.",
		question = "Do you invest?",
		minAge = 25, maxAge = 60,
		baseChance = 0.455,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "adult",
		category = "finance",
		tags = { "investing", "money", "risk" },
		careerTags = { "finance" },
		
		-- CRITICAL: Random investment outcome
		eligibility = function(state)
			local money = state.Money or 0
			if money < 500 then
				return false, "Can't afford to invest"
			end
			return true
		end,
		
		choices = {
			{
				text = "Invest a significant amount",
				effects = {},
				feedText = "You put money in...",
				onResolve = function(state)
					local investment = 500
					-- CRITICAL FIX: Prevent negative money and ensure nil safety
					local currentMoney = state.Money or 0
					state.Money = math.max(0, currentMoney - investment)
					local roll = math.random()
					if roll < 0.35 then
						state.Money = (state.Money or 0) + 1200  -- CRITICAL FIX: nil safety
						state:ModifyStat("Happiness", 10)
						state.Flags = state.Flags or {}
						state.Flags.good_investment = true
						state:AddFeed("📈 INVESTMENT DOUBLED! Great call! $1200 profit!")
					elseif roll < 0.60 then
						state.Money = (state.Money or 0) + 650  -- CRITICAL FIX: nil safety
						state:ModifyStat("Happiness", 4)
						state:AddFeed("📈 Modest return. $150 profit. Not bad.")
					elseif roll < 0.85 then
						state.Money = (state.Money or 0) + 500  -- CRITICAL FIX: nil safety
						state:AddFeed("📈 Broke even. At least didn't lose money.")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags = state.Flags or {}
						state.Flags.lost_investment = true
						state:AddFeed("📈 LOST IT ALL. $500 gone. Never investing again.")
					end
				end,
			},
			{
				text = "Invest conservatively ($200)",
				effects = { Money = -200 },
				feedText = "Playing it safe...",
				eligibility = function(state) return (state.Money or 0) >= 200, "💸 Need $200 to invest" end,
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.70 then
						state.Money = (state.Money or 0) + 260
						state:ModifyStat("Happiness", 3)
						state:AddFeed("📈 Small but steady return. $60 profit.")
					else
						state.Money = (state.Money or 0) + 180
						state:ModifyStat("Happiness", -1)
						state:AddFeed("📈 Lost a little. Could be worse.")
					end
				end,
			},
			{
				text = "Pass on it",
				effects = { Smarts = 1 },
				feedText = "Not worth the risk. Keeping cash safe.",
			},
		},
	},
	{
		id = "adult_tax_situation",
		title = "Tax Time",
		emoji = "📋",
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Dynamic text for royalty vs commoners
		-- User bug: "IM ROYALTY WHY IS TAX EVENT SHOWING" - Royalty has accountants!
		-- ═══════════════════════════════════════════════════════════════════════════════
		text = function(state)
			local flags = state.Flags or {}
			local money = state.Money or 0
			
			if flags.is_royalty or flags.born_royal then
				return "Your royal accountants have prepared the annual financial review. As a member of the royal family, your finances are handled by a dedicated staff - but you still need to sign off on major decisions."
			elseif money >= 500000 then
				return "Tax season has arrived. With your level of wealth, you have accountants to handle most of it - but there are still some decisions to make."
			else
				return "Tax season has arrived. Time to gather your receipts, W-2s, and stress."
			end
		end,
		question = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return "How do you handle the royal finances?"
			end
			return "How does it go?"
		end,
		minAge = 18, maxAge = 70,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "finance",
		tags = { "taxes", "money", "adult" },
		
		-- CRITICAL FIX: Dynamic choices based on wealth/royalty status
		choices = function(state)
			local flags = state.Flags or {}
			local money = state.Money or 0
			-- CRITICAL FIX: Check all possible royal flags for consistency
			local isRoyal = flags.is_royalty or flags.born_royal or flags.royal_birth or flags.is_royal
			local isWealthy = money >= 500000
			
			if isRoyal then
				-- Royal tax choices - they have a team of accountants!
				return {
					{
						index = 1,
						text = "👑 Let the royal accountants handle it (as usual)",
						effects = { Happiness = 5 },
						setFlags = { royal_finances_handled = true },
						feedText = "📋 The royal staff expertly manages your finances. You just sign where they point.",
						onResolve = function(state)
							state:AddFeed("📋 Your royal accountants have everything under control. Living the royal life!")
						end,
					},
					{
						index = 2,
						text = "📊 Review the finances personally - stay informed",
						effects = { Happiness = 3, Smarts = 3 },
						setFlags = { financially_aware_royal = true },
						feedText = "📋 You review the documents yourself. Knowledge is power!",
						onResolve = function(state)
							state:AddFeed("📋 You're one of the more hands-on royals - your accountants appreciate your interest!")
						end,
					},
					{
						index = 3,
						text = "💰 Donate more to charity this year (tax benefits)",
						effects = { Happiness = 10, Money = -5000 },
						royaltyEffect = { popularity = 8 },
						setFlags = { charitable_royal = true },
						feedText = "📋 Your charitable donation makes headlines - great PR!",
						onResolve = function(state)
							state:AddFeed("📋 Your generous donation boosts your public image! The nation loves a giving royal.")
						end,
					},
				}
			elseif isWealthy then
				-- Wealthy people have accountants too
				return {
					{
						index = 1,
						text = "💼 Let your accountant handle it ($500 fee)",
						effects = { Happiness = 8, Money = -500 },
						setFlags = { has_accountant = true },
						feedText = "📋 Money well spent. Zero stress.",
						onResolve = function(state)
							local roll = math.random()
							if roll < 0.6 then
								local savings = math.random(1000, 5000)
								state.Money = (state.Money or 0) + savings
								state:AddFeed(string.format("📋 Your accountant found $%d in deductions! Worth the fee!", savings))
							else
								state:AddFeed("📋 Taxes handled professionally. No surprises, no stress.")
							end
						end,
					},
					{
						index = 2,
						text = "📋 File yourself - you can handle it",
						effects = {},
						feedText = "Doing it yourself...",
						onResolve = function(state)
							local roll = math.random()
							if roll < 0.4 then
								local refund = math.random(2000, 8000)
								state.Money = (state.Money or 0) + refund
								state:ModifyStat("Happiness", 8)
								state:AddFeed(string.format("📋 Nice refund! $%d back! Your DIY skills paid off!", refund))
							else
								state:ModifyStat("Happiness", -2)
								state:AddFeed("📋 Probably should have hired the accountant. That took forever.")
							end
						end,
					},
				}
			else
				-- Regular tax experience for normal people
				return {
					{
						index = 1,
						text = "📋 File your taxes",
						effects = {},
						feedText = "Going through the forms...",
						onResolve = function(state)
							local roll = math.random()
							if roll < 0.35 then
								local refund = math.random(500, 1500)
								state.Money = (state.Money or 0) + refund
								state:ModifyStat("Happiness", 6)
								state:AddFeed(string.format("📋 REFUND! $%d back! Tax return surprise!", refund))
							elseif roll < 0.65 then
								local owed = math.random(100, 400)
								state.Money = math.max(0, (state.Money or 0) - owed)
								state:ModifyStat("Happiness", -3)
								state:AddFeed(string.format("📋 Owed $%d. Ugh. At least it's done.", owed))
							else
								state:ModifyStat("Happiness", -1)
								state:AddFeed("📋 Broke even. No refund, no payment. Boring.")
							end
						end,
					},
					{
						index = 2,
						text = "🆘 Use free tax help service",
						effects = { Happiness = 2 },
						feedText = "Getting help from volunteers...",
						onResolve = function(state)
							local roll = math.random()
							if roll < 0.5 then
								local refund = math.random(300, 800)
								state.Money = (state.Money or 0) + refund
								state:ModifyStat("Happiness", 4)
								state:AddFeed(string.format("📋 The volunteer found a $%d refund you would have missed!", refund))
							else
								state:AddFeed("📋 Taxes filed correctly. Free help FTW!")
							end
						end,
					},
				}
			end
		end,
	},
	{
		id = "adult_salary_negotiation",
		title = "Salary Negotiation",
		emoji = "💰",
		text = "Time to negotiate your salary.",
		question = "How do you approach the negotiation?",
		minAge = 22, maxAge = 55,
		baseChance = 0.455,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		requiresJob = true,
		stage = STAGE,
		ageBand = "adult",
		category = "career",
		tags = { "salary", "negotiation", "money" },
		
		-- CRITICAL: Random negotiation outcome
		choices = {
			{
				text = "Ask for a significant raise",
				effects = {},
				feedText = "You state your case for more money...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local roll = math.random()
					local successChance = 0.25 + (smarts / 200)
					if roll < successChance then
						local raise = math.random(200, 500)
						state.Money = (state.Money or 0) + raise
						state:ModifyStat("Happiness", 8)
						state:AddFeed(string.format("💰 GOT THE RAISE! $%d more annually!", raise * 12))
					elseif roll < successChance + 0.35 then
						local raise = math.random(50, 150)
						state.Money = (state.Money or 0) + raise
						state:ModifyStat("Happiness", 3)
						state:AddFeed(string.format("💰 Partial win - got $%d more. Something.", raise * 12))
					else
						state:ModifyStat("Happiness", -4)
						state:AddFeed("💰 Denied. No raise. That hurt.")
					end
				end,
			},
			{
				text = "Don't ask - afraid of rejection",
				effects = { Happiness = -2 },
				setFlags = { afraid_negotiate = true },
				feedText = "You don't ask, you don't get. And you didn't ask.",
			},
			{
				text = "Threaten to leave if no raise",
				effects = {},
				feedText = "Hardball negotiation...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						local raise = math.random(300, 600)
						state.Money = (state.Money or 0) + raise
						state:ModifyStat("Happiness", 10)
						state:AddFeed("💰 They folded! BIG raise to keep you!")
					elseif roll < 0.70 then
						state:ModifyStat("Happiness", -5)
						state.Flags = state.Flags or {}
						state.Flags.marked = true
						state:AddFeed("💰 They called your bluff. Now you're on thin ice.")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags = state.Flags or {}
						state.Flags.lost_job = true
						state:AddFeed("💰 'Then leave.' You're unemployed now.")
					end
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- HEALTH & WELLNESS (Ages 25-60)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "adult_health_checkup",
		title = "Health Check-up",
		emoji = "🏥",
		text = "Time for a routine health check-up.",
		question = "What do the results show?",
		minAge = 25, maxAge = 70,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "adult",
		category = "health",
		tags = { "health", "doctor", "checkup" },
		
		-- CRITICAL: Random health outcome
		choices = {
			{
				text = "Get the results",
				effects = {},
				feedText = "The doctor reviews your tests...",
				onResolve = function(state)
					local health = (state.Stats and state.Stats.Health) or 50
					local age = state.Age or 30
					local roll = math.random()
					local healthyChance = 0.60 - (age / 200) + (health / 200)
					if roll < healthyChance then
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Health", 2)
						state:AddFeed("🏥 Clean bill of health! Everything looks good!")
					elseif roll < healthyChance + 0.25 then
						state:ModifyStat("Happiness", 1)
						local minorMsgs = {
							"🏥 Vitamin D levels are low. Prescribed supplements and more outdoor time.",
							"🏥 Slightly elevated triglycerides. Doctor says cut back on sugar and processed foods.",
							"🏥 Mild iron deficiency. Eat more leafy greens and red meat. Follow-up in 6 months.",
						}
						state:AddFeed(minorMsgs[math.random(1, #minorMsgs)])
					elseif roll < healthyChance + 0.38 then
						state:ModifyStat("Happiness", -4)
						state:ModifyStat("Health", -3)
						state.Flags = state.Flags or {}
						state.Flags.health_warning = true
						local warningMsgs = {
							"🏥 Blood pressure is 145/95 - Stage 1 Hypertension. Need medication and serious dietary changes.",
							"🏥 A1C at 6.1% - you're prediabetic. Without changes, Type 2 Diabetes is almost certain.",
							"🏥 Liver enzymes are elevated. Fatty liver disease developing. Cut alcohol and lose weight ASAP.",
							"🏥 Cholesterol LDL at 190. Doctor wants you on statins immediately. Heart attack risk is real.",
						}
						state:AddFeed(warningMsgs[math.random(1, #warningMsgs)])
					else
						state:ModifyStat("Happiness", -8)
						state:ModifyStat("Health", -8)
						state.Flags = state.Flags or {}
						state.Flags.health_condition = true
						local conditions = {
							"🏥 Diagnosed with Type 2 Diabetes. Blood sugar is dangerously high. Medication and diet changes starting immediately.",
							"🏥 Diagnosed with Hypertension Stage 2. Blood pressure at 160/100. Starting on ACE inhibitors.",
							"🏥 Diagnosed with Hypothyroidism. Thyroid is underactive. Starting levothyroxine daily.",
							"🏥 Diagnosed with Chronic Kidney Disease (Stage 2). Need to monitor kidney function closely.",
							"🏥 Diagnosed with Atrial Fibrillation. Irregular heartbeat detected. Blood thinners prescribed.",
							"🏥 Diagnosed with Sleep Apnea. Oxygen levels dropping at night. CPAP machine ordered.",
						}
						state:AddFeed(conditions[math.random(1, #conditions)])
					end
				end,
			},
		},
	},
	{
		id = "adult_fitness_goal",
		title = "Fitness Goals",
		emoji = "💪",
		text = "You've set some fitness goals for yourself.",
		question = "How dedicated are you?",
		minAge = 20, maxAge = 55,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "adult",
		category = "health",
		tags = { "fitness", "exercise", "health" },
		
		-- CRITICAL: Random fitness outcome
		choices = {
			{
				text = "Commit to a strict routine",
				effects = {},
				feedText = "Weeks of dedication...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.55 then
						state:ModifyStat("Health", 8)
						state:ModifyStat("Looks", 4)
						state:ModifyStat("Happiness", 6)
						state.Flags = state.Flags or {}
						state.Flags.fit = true
						state:AddFeed("💪 TRANSFORMED! Best shape of your life!")
					else
						state:ModifyStat("Health", 3)
						state:ModifyStat("Happiness", 2)
						state:AddFeed("💪 Some progress. Not dramatic but healthier.")
					end
				end,
			},
			{
				text = "Try but keep falling off",
				effects = { Health = 1, Happiness = -2 },
				setFlags = { inconsistent_fitness = true },
				feedText = "Start-stop cycle. Frustrating.",
			},
			{
				text = "Hire a personal trainer ($300)",
				effects = { Money = -300 },
				feedText = "Investing in help...",
				eligibility = function(state) return (state.Money or 0) >= 300, "💸 Can't afford a trainer ($300)" end,
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.70 then
						state:ModifyStat("Health", 10)
						state:ModifyStat("Looks", 5)
						state:ModifyStat("Happiness", 7)
						state.Flags = state.Flags or {}
						state.Flags.trainer_success = true
						state:AddFeed("💪 WORTH EVERY PENNY! Incredible results!")
					else
						state:ModifyStat("Health", 4)
						state:AddFeed("💪 Better than alone but not amazing results.")
					end
				end,
			},
		},
	},
	{
		id = "adult_mental_health_adult",
		title = "Mental Health Check",
		emoji = "🧠",
		text = "How's your mental health these days?",
		question = "What's your mental state?",
		minAge = 22, maxAge = 60,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "mental_health",
		tags = { "mental_health", "wellness", "self_care" },
		
		choices = {
			{ text = "Thriving - good mindset", effects = { Happiness = 5, Health = 2 }, setFlags = { mentally_healthy = true }, feedText = "In a good place mentally. Grateful." },
			{ text = "Struggling with anxiety", effects = { Happiness = -5, Health = -2 }, setFlags = { adult_anxiety = true }, feedText = "Constant worry. Hard to enjoy anything." },
			{ text = "Dealing with depression", effects = { Happiness = -8, Health = -3 }, setFlags = { adult_depression = true }, feedText = "Dark clouds won't lift. Getting through each day." },
			{ text = "Overwhelmed by stress", effects = { Happiness = -4, Health = -2 }, setFlags = { chronic_stress = true }, feedText = "Too much on your plate. Cracking under pressure." },
			{ text = "Working on self-improvement", effects = { Happiness = 3, Smarts = 2 }, setFlags = { mental_health_work = true }, feedText = "Self-care through free resources. YouTube meditation, journaling." },
		},
	},
	-- REMOVED: adult_addiction_struggle event deleted for TOS compliance
	-- The event was about addiction which could violate platform guidelines
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- SOCIAL & FRIENDSHIPS (Ages 25-60)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "adult_friendship_evolution",
		title = "Changing Friendships",
		emoji = "👥",
		text = "Adult friendships are different than when you were younger.",
		question = "What's your social life like?",
		minAge = 25, maxAge = 55,
		baseChance = 0.4,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "social",
		tags = { "friends", "social", "adult" },
		
		choices = {
			{ text = "Maintaining strong friendships", effects = { Happiness = 6 }, setFlags = { strong_friendships = true }, feedText = "Quality over quantity. True friends." },
			{ text = "Drifting apart from old friends", effects = { Happiness = -4 }, setFlags = { losing_friends = true }, feedText = "Life gets busy. Everyone's doing their own thing." },
			{ text = "Making new friends through work", effects = { Happiness = 4 }, setFlags = { work_friends_adult = true }, feedText = "Colleagues became genuine friends." },
			{ text = "Lonely - hard to make friends as adult", effects = { Happiness = -6 }, setFlags = { adult_lonely = true }, feedText = "Where do adults even make friends? Struggling." },
			{ text = "Prefer solitude anyway", effects = { Happiness = 2, Smarts = 2 }, setFlags = { happy_alone = true }, feedText = "Introverted life. Peace and quiet." },
		},
	},
	{
		id = "adult_social_event",
		title = "Social Event",
		emoji = "🎉",
		text = "You've been invited to a social event.",
		question = "How does it go?",
		minAge = 20, maxAge = 60,
		baseChance = 0.4,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "adult",
		category = "social",
		tags = { "party", "social", "networking" },
		
		-- CRITICAL: Random social outcome
		choices = {
			{
				text = "Go and socialize",
				effects = {},
				feedText = "You walk into the event...",
				onResolve = function(state)
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random()
					if roll < 0.45 then
						state:ModifyStat("Happiness", 7)
						state.Flags = state.Flags or {}
						state.Flags.great_socializer = true
						state:AddFeed("🎉 Amazing night! Made connections, had fun!")
					elseif roll < 0.75 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("🎉 Pleasant enough. Some small talk. Average.")
					else
						state:ModifyStat("Happiness", -3)
						state:AddFeed("🎉 Awkward. Stood in the corner. Left early.")
					end
				end,
			},
			{
				text = "Skip it - social anxiety",
				effects = { Happiness = -3 },
				setFlags = { social_avoidance = true },
				feedText = "Couldn't bring yourself to go. FOMO hits later.",
			},
			{
				text = "Go but leave early",
				effects = { Happiness = 1 },
				feedText = "Showed face, then Irish exit. Perfect balance.",
			},
		},
	},
	{
		id = "adult_networking",
		title = "Professional Networking",
		emoji = "🤝",
		text = "Networking could open career doors.",
		question = "How do you approach networking?",
		minAge = 22, maxAge = 55,
		baseChance = 0.3,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "career",
		tags = { "networking", "career", "professional" },
		
		-- CRITICAL: Random networking outcome
		choices = {
			{
				text = "Actively network",
				effects = {},
				feedText = "Making professional connections...",
				onResolve = function(state)
					local smarts = (state.Stats and state.Stats.Smarts) or 50
					local looks = (state.Stats and state.Stats.Looks) or 50
					local roll = math.random()
					if roll < 0.35 then
						state:ModifyStat("Happiness", 6)
						state:ModifyStat("Smarts", 2)
						state.Flags = state.Flags or {}
						state.Flags.good_network = true
						state:AddFeed("🤝 Made valuable connections! Opportunities incoming!")
					elseif roll < 0.70 then
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🤝 Few business cards exchanged. We'll see.")
					else
						state:ModifyStat("Happiness", -2)
						state:AddFeed("🤝 Awkward interactions. Networking isn't your thing.")
					end
				end,
			},
			{
				text = "Hate networking - avoid it",
				effects = { Happiness = 1 },
				setFlags = { hates_networking = true },
				feedText = "Feels fake and forced. Not doing it.",
			},
			{
				text = "Network online instead",
				effects = { Smarts = 2 },
				feedText = "LinkedIn life. Professional but from the couch.",
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- LIFE EVENTS (Ages 25-55)
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "adult_wedding_event",
		title = "Wedding Season",
		emoji = "💒",
		text = "Everyone's getting married! You're invited to another wedding.",
		question = "How do you feel about wedding season?",
		-- CRITICAL FIX #RETENTION-9: Extended maxAge from 40 to 55 - still get wedding invites later in life!
		minAge = 24, maxAge = 55,
		baseChance = 0.25, -- CRITICAL FIX: Reduced from 0.4 - user said "THE WEDDING SEASON SHOWS UP ALOT"
		cooldown = 6, -- CRITICAL FIX: Increased from 4 to reduce spam more
		maxOccurrences = 3, -- CRITICAL FIX: Limit total occurrences per life
		stage = STAGE,
		ageBand = "adult",
		category = "social",
		tags = { "wedding", "social", "comparison" },
		-- CRITICAL FIX #8: Can't attend weddings from prison!
		blockedByFlags = { in_prison = true, incarcerated = true },
		
		choices = {
			{ 
				text = "Celebrate love - so happy for them! ($100)", 
				effects = { Happiness = 5, Money = -100 }, 
				feedText = "Beautiful ceremony. Cried a little. Worth the gift.",
				eligibility = function(state) return (state.Money or 0) >= 100, "💸 Can't afford the gift ($100)" end,
			},
			{ 
				text = "Jealous - when's my turn? ($100)", 
				effects = { Happiness = -5, Money = -100 }, 
				setFlags = { wedding_jealousy = true }, 
				feedText = "Happy for them but bitter inside.",
				eligibility = function(state) return (state.Money or 0) >= 100, "💸 Can't afford the gift ($100)" end,
			},
			{ 
				text = "Wedding fatigue - too many ($100)", 
				effects = { Happiness = -2, Money = -100 }, 
				feedText = "This is wedding #5 this year. Your wallet is crying.",
				eligibility = function(state) return (state.Money or 0) >= 100, "💸 Can't afford another wedding gift ($100)" end,
			},
			{ text = "Skip it - can't afford another", effects = { Happiness = -2 }, feedText = "RSVP: No. Bank account thanks you." },
		},
	},
	{
		id = "adult_having_children",
		title = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				-- CRITICAL FIX: Kid-friendly wording
				return "Royal Baby Talk"
			end
			return "Children Discussion"
		end,
		emoji = "👶",
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Dynamic text for royalty vs commoners
		-- Royalty faces pressure to have children to continue the royal family!
		-- ═══════════════════════════════════════════════════════════════════════════════
		text = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				-- CRITICAL FIX: Kid-friendly wording
				return "Everyone is wondering about whether you'll have children to continue the royal family. Your family and the whole country hope you'll have a baby who can become ruler after you. This is a big responsibility!"
			end
			return "The question of having children comes up with your partner."
		end,
		question = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				-- CRITICAL FIX: Kid-friendly wording
				return "Will you have a royal baby?"
			end
			return "What are your thoughts on kids?"
		end,
		minAge = 25, maxAge = 45,
		baseChance = 0.3,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "family",
		tags = { "children", "family", "future" },
		requiresFlags = { has_partner = true },
		blockedByFlags = { single = true, recently_single = true, divorced = true },
		
		eligibility = function(state)
			local flags = state.Flags or {}
			if not (flags.has_partner or flags.married or flags.engaged or flags.dating or flags.committed_relationship) then
				return false, "Need a partner to discuss children"
			end
			return true
		end,
		
		-- CRITICAL FIX: Dynamic choices for royalty (kid-friendly wording)
		choices = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return {
					{ index = 1, text = "Yes! Having a royal baby is very important!", effects = { Happiness = 3 }, royaltyEffect = { popularity = 5 }, setFlags = { wants_heir = true, trying_for_baby = true }, feedText = "The royal family must continue. This is your duty!" },
					{ index = 2, text = "Maybe someday - no need to rush", effects = { Happiness = 4 }, setFlags = { patient_royal = true }, feedText = "You'll have a baby when you're ready. No rush!" },
					{ index = 3, text = "Maybe we'll adopt a child", effects = { Happiness = 5, Smarts = 3 }, royaltyEffect = { popularity = -5 }, setFlags = { considering_adoption = true }, feedText = "Some people might not like it, but adopted kids can become rulers too. Very modern thinking!" },
					{ index = 4, text = "My brother or sister can have the royal babies", effects = { Happiness = 6 }, royaltyEffect = { popularity = -3 }, setFlags = { no_heir_intended = true }, feedText = "You'll let your siblings continue the royal family line instead." },
				}
			else
				return {
					{ index = 1, text = "Definitely want kids", effects = { Happiness = 3 }, setFlags = { wants_kids = true }, feedText = "Can't wait to be a parent. It's the dream." },
					{ index = 2, text = "Definitely don't want kids", effects = { Happiness = 4 }, setFlags = { childfree = true }, feedText = "Kid-free life is the life for you. No regrets." },
					{ index = 3, text = "On the fence about it", effects = { Happiness = -2 }, setFlags = { undecided_kids = true }, feedText = "Pros and cons. Huge decision. Not ready to decide." },
					{ index = 4, text = "Want them but can't afford them", effects = { Happiness = -5 }, setFlags = { wants_kids_broke = true }, feedText = "Kids are expensive. Maybe someday..." },
					{ index = 5, text = "Trying but struggling", effects = { Happiness = -6 }, setFlags = { fertility_struggle = true }, feedText = "The journey is harder than expected. Emotionally draining." },
				}
			end
		end,
	},
	{
		id = "adult_home_ownership",
		title = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return "Royal Estate Matters"
			end
			return "Homeownership Dream"
		end,
		emoji = "🏡",
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Dynamic text for royalty vs commoners
		-- Royalty already lives in palaces and considers acquiring additional estates!
		-- ═══════════════════════════════════════════════════════════════════════════════
		text = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return "As a royal, your housing situation is... unique. You have access to palaces, country estates, and royal residences. But you've been thinking about acquiring a private retreat of your own."
			end
			return "Thinking about buying a home."
		end,
		question = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return "Consider a private estate?"
			end
			return "What's your housing situation?"
		end,
		minAge = 25, maxAge = 50,
		baseChance = 0.455,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "finance",
		tags = { "home", "property", "money" },
		-- CRITICAL FIX #5: Can't buy home from prison or while homeless!
		blockedByFlags = { in_prison = true, incarcerated = true, homeless = true },
		
		-- CRITICAL FIX: Royalty doesn't need down payment!
		eligibility = function(state)
			local flags = state.Flags or {}
			
			-- Royalty always has money for property
			if flags.is_royalty or flags.born_royal then
				return true
			end
			
			local money = state.Money or 0
			if money < 2000 then
				return false, "Not enough for a down payment"
			end
			return true
		end,
		
		choices = {
			{
				text = "Try to buy a house ($5,000 down)",
				effects = { Money = -5000 },
				-- CRITICAL FIX #ROYAL-HOUSING-1: Hide commoner down payment from royalty!
				eligibility = function(state)
					local flags = state.Flags or {}
					if flags.is_royalty or flags.born_royal or flags.royal_birth then
						return false, "👑 Royalty uses the treasury for property"
					end
					return (state.Money or 0) >= 5000, "💸 Need $5,000 for down payment"
				end,
				feedText = "House hunting, mortgage applications...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.60 then
						state:ModifyStat("Happiness", 15)
						state.Flags = state.Flags or {}
						state.Flags.homeowner = true
						state:AddFeed("🏡 YOU OWN A HOME! Mortgage approved! Keys in hand!")
					else
						state:ModifyStat("Happiness", -4)
						state:AddFeed("🏡 Application rejected. Down payment returned, but housing is tough.")
						state.Money = (state.Money or 0) + 5000 -- Refund
					end
				end,
			},
			-- CRITICAL FIX #ROYAL-HOUSING-2: Royal estate options with MASSIVE down payments!
			{
				text = "👑 Acquire a countryside estate ($500K down)",
				effects = { Money = -500000, Happiness = 20 },
				eligibility = function(state)
					local flags = state.Flags or {}
					local isRoyal = flags.is_royalty or flags.born_royal or flags.royal_birth
					if not isRoyal then
						return false, "👑 Royal option only"
					end
					return (state.Money or 0) >= 500000, "💸 Need $500,000 for royal down payment"
				end,
				setFlags = { homeowner = true, has_property = true, has_royal_estate = true },
				feedText = "👑 A magnificent countryside estate! Befitting royalty!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Properties", {
							id = "royal_countryside_" .. tostring(state.Age or 0),
							name = "Royal Countryside Estate",
							emoji = "🏰",
							price = 15000000,
							value = 15000000,
							income = 200000,
							isEventAcquired = true,
							isRoyalProperty = true,
						})
					end
					state:AddFeed("👑 Your new countryside estate spans hundreds of acres with a historic manor house!")
				end,
			},
			{
				text = "👑 Purchase a private penthouse ($1M down)",
				effects = { Money = -1000000, Happiness = 25 },
				eligibility = function(state)
					local flags = state.Flags or {}
					local isRoyal = flags.is_royalty or flags.born_royal or flags.royal_birth
					if not isRoyal then
						return false, "👑 Royal option only"
					end
					return (state.Money or 0) >= 1000000, "💸 Need $1,000,000 for luxury down payment"
				end,
				setFlags = { homeowner = true, has_property = true, has_royal_penthouse = true },
				feedText = "👑 A stunning penthouse with skyline views!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Properties", {
							id = "royal_penthouse_" .. tostring(state.Age or 0),
							name = "Royal Penthouse",
							emoji = "🏙️",
							price = 25000000,
							value = 25000000,
							income = 0,
							isEventAcquired = true,
							isRoyalProperty = true,
						})
					end
					state:AddFeed("👑 Your private penthouse has panoramic city views and world-class security!")
				end,
			},
			{
				text = "👑 Use royal treasury for a new residence (free)",
				effects = { Happiness = 15 },
				eligibility = function(state)
					local flags = state.Flags or {}
					local isRoyal = flags.is_royalty or flags.born_royal or flags.royal_birth
					-- CRITICAL FIX: Explicitly return boolean, not potentially nil value
					if not isRoyal then return false, "👑 Royal option only" end
					return true
				end,
				setFlags = { homeowner = true, has_property = true, treasury_funded = true },
				feedText = "👑 The Crown has funded your new residence!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Properties", {
							id = "royal_residence_" .. tostring(state.Age or 0),
							name = "Royal Residence",
							emoji = "🏛️",
							price = 0,
							value = 8000000,
							income = 100000,
							isEventAcquired = true,
							isRoyalProperty = true,
						})
					end
					state:AddFeed("👑 A elegant royal residence has been prepared for you. All expenses covered by the Crown!")
				end,
			},
			{
				text = "Keep renting - more flexibility",
				effects = { Happiness = 2 },
				setFlags = { happy_renter = true },
				feedText = "Ownership is overrated. Rent and freedom.",
			},
			{
				text = "Save more for bigger down payment",
				effects = { Smarts = 2, Money = 200 },
				setFlags = { saving_for_house = true },
				feedText = "Patience. Building up that down payment.",
			},
		},
	},
	{
		id = "adult_midlife_crisis",
		title = "Midlife Crisis",
		emoji = "🏎️",
		text = "You're questioning everything about your life so far.",
		question = "How do you handle the midlife crisis?",
		minAge = 38, maxAge = 52,
		oneTime = true,
		stage = STAGE,
		ageBand = "adult",
		category = "psychology",
		tags = { "crisis", "midlife", "identity" },
		
		choices = {
			{ 
				text = "Buy something impulsive and expensive ($2,000)", 
				effects = { Happiness = 4, Money = -2000 }, 
				setFlags = { midlife_splurge = true }, 
				feedText = "Sports car, motorcycle, something stupid. Worth it?",
				eligibility = function(state) return (state.Money or 0) >= 2000, "💸 Can't afford impulsive splurge ($2,000)" end,
			},
			{ 
				text = "Make a dramatic life change ($500)", 
				effects = { Happiness = 5, Money = -500 }, 
				setFlags = { midlife_change = true }, 
				feedText = "Quit job, moved cities, started over. Bold move.",
				eligibility = function(state) return (state.Money or 0) >= 500, "💸 Can't afford major change ($500)" end,
			},
			{ text = "Be unfaithful", effects = { Happiness = 2 }, setFlags = { unfaithful = true }, feedText = "Made a terrible choice. Exciting but destructive." },
			{ text = "Channel it productively", effects = { Happiness = 6, Health = 4, Smarts = 2 }, setFlags = { productive_midlife = true }, feedText = "New fitness routine, new hobby, better version of you." },
			{ text = "Accept and appreciate what you have", effects = { Happiness = 8, Smarts = 3 }, setFlags = { grateful_midlife = true }, feedText = "Gratitude over regret. Peace with the journey." },
		},
	},
	{
		id = "adult_parents_aging",
		title = "Aging Parents",
		emoji = "👵",
		text = "Your parents are getting older. Roles are shifting.",
		question = "How are you handling your parents aging?",
		minAge = 35, maxAge = 60,
		baseChance = 0.3,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "family",
		tags = { "parents", "aging", "family" },
		
		-- CRITICAL FIX: Only show this event if at least one parent is still alive!
		eligibility = function(state)
			local relationships = state.Relationships or {}
			local hasLivingParent = false
			
			-- Check if mother is alive
			if relationships.mother and relationships.mother.alive ~= false then
				hasLivingParent = true
			end
			
			-- Check if father is alive
			if relationships.father and relationships.father.alive ~= false then
				hasLivingParent = true
			end
			
			if not hasLivingParent then
				return false, "Both parents have passed away"
			end
			
			return true
		end,
		
		choices = {
			{ 
				text = "Taking on caregiver role ($200)", 
				effects = { Happiness = -4, Money = -200, Smarts = 2 }, 
				setFlags = { caregiver = true }, 
				feedText = "Helping them more. It's exhausting but important.",
				eligibility = function(state) return (state.Money or 0) >= 200, "💸 Can't afford caregiver expenses ($200)" end,
			},
			{ text = "Worried about their health", effects = { Happiness = -5 }, setFlags = { worried_about_parents = true }, feedText = "Every phone call makes your heart drop." },
			{ text = "Having difficult conversations", effects = { Happiness = -3, Smarts = 2 }, feedText = "End of life planning, living situations. Hard talks." },
			{ text = "Distant - not involved", effects = { Happiness = -2 }, setFlags = { distant_from_parents = true }, feedText = "Guilty but not close enough to help." },
			{ text = "They're healthy and independent", effects = { Happiness = 5 }, setFlags = { healthy_parents = true }, feedText = "Lucky. They're doing great for their age." },
		},
	},
	{
		id = "adult_hobby_discovery",
		title = "New Hobby Discovery",
		emoji = "✨",
		text = "You've discovered a new hobby that brings you joy!",
		question = "What's your new passion?",
		minAge = 25, maxAge = 60,
		baseChance = 0.3,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "hobbies",
		tags = { "hobby", "passion", "growth" },
		
		choices = {
			{ text = "Outdoor activities", effects = { Happiness = 6, Health = 5 }, setFlags = { outdoor_hobby = true }, feedText = "Hiking, camping, nature. Fresh air and adventure!" },
			{ text = "Creative pursuits", effects = { Happiness = 6, Smarts = 3 }, setFlags = { creative_hobby = true }, feedText = "Art, music, writing. Expressing yourself." },
			{ text = "Learning new skills", effects = { Smarts = 6, Happiness = 4 }, setFlags = { skill_hobby = true }, feedText = "Languages, coding, instruments. Never stop learning." },
			{ text = "Start a collection", effects = { Happiness = 4 }, setFlags = { collector = true }, feedText = "The thrill of the hunt. Starting small!" },
			{ text = "Gaming community", effects = { Happiness = 5, Smarts = 2 }, setFlags = { gamer_adult = true }, feedText = "Found your people. Gaming isn't just for kids." },
		},
	},
	{
		id = "adult_vacation_plans",
		title = "Vacation Planning",
		emoji = "✈️",
		text = "Time to plan a vacation!",
		question = "What kind of trip?",
		minAge = 22, maxAge = 65,
		baseChance = 0.35,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "leisure",
		tags = { "vacation", "travel", "experiences" },
		
		eligibility = function(state)
			local money = state.Money or 0
			if money < 500 then
				return false, "Can't afford a vacation"
			end
			return true
		end,
		
		-- CRITICAL: Random vacation outcome
		choices = {
			{
				text = "Dream destination trip ($2,000)",
				effects = { Money = -2000 },
				feedText = "The trip of a lifetime...",
				eligibility = function(state) return (state.Money or 0) >= 2000, "💸 Can't afford dream trip ($2,000)" end,
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.70 then
						state:ModifyStat("Happiness", 15)
						state.Flags = state.Flags or {}
						state.Flags.great_vacation = true
						state:AddFeed("✈️ INCREDIBLE TRIP! Memories that'll last forever!")
					elseif roll < 0.90 then
						state:ModifyStat("Happiness", 8)
						state:AddFeed("✈️ Great trip! Some hiccups but worth it.")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("✈️ Disaster vacation. Lost luggage, bad weather. Ugh.")
					end
				end,
			},
			{
				text = "Budget staycation ($200)",
				effects = { Money = -200, Happiness = 5 },
				feedText = "Local exploration. Don't need to fly to have fun.",
				eligibility = function(state) return (state.Money or 0) >= 200, "💸 Can't afford staycation ($200)" end,
			},
			{
				text = "Relaxing beach trip ($1,000)",
				effects = { Money = -1000, Happiness = 10, Health = 3 },
				feedText = "Sun, sand, and doing nothing. Perfect.",
				eligibility = function(state) return (state.Money or 0) >= 1000, "💸 Can't afford beach trip ($1,000)" end,
			},
			{
				text = "Adventure trip ($1,500)",
				effects = { Money = -1500 },
				feedText = "Adrenaline-seeking adventure...",
				eligibility = function(state) return (state.Money or 0) >= 1500, "💸 Can't afford adventure trip ($1,500)" end,
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.80 then
						state:ModifyStat("Happiness", 12)
						state:ModifyStat("Health", 3)
						state:AddFeed("✈️ EPIC adventure! Skydiving, rafting, unforgettable!")
					else
						state:ModifyStat("Happiness", 5)
						state:ModifyStat("Health", -5)
						state:AddFeed("✈️ Adventure injury. Still fun but ouch.")
					end
				end,
			},
			{
				text = "Just relax at home",
				effects = { Happiness = 4, Health = 2 },
				feedText = "✈️ Sometimes the best vacation is no vacation. Rest and recharge at home!",
			},
		},
	},
	{
		id = "adult_car_situation",
		title = "Car Situation",
		emoji = "🚗",
		text = "Something's happening with your vehicle.",
		question = "What's the car situation?",
		minAge = 18, maxAge = 70,
		baseChance = 0.15,  -- CRITICAL FIX: Reduced from 0.4 to prevent car event spam
		cooldown = 6, -- CRITICAL FIX: Increased to space out car events
		stage = STAGE,
		ageBand = "adult",
		category = "expenses",
		tags = { "car", "expenses", "adulting" },
		
		-- CRITICAL FIX: Check if has car first - Assets is a dictionary not an array!
		eligibility = function(state)
			-- Check flags first
			if state.Flags and (state.Flags.has_car or state.Flags.owns_car or state.Flags.has_first_car) then
				return true
			end
			-- CRITICAL FIX: Assets is a dictionary, check Vehicles key properly
			if state.Assets and state.Assets.Vehicles and #state.Assets.Vehicles > 0 then
				return true
			end
			return false, "No car to have issues with"
		end,
		
		-- CRITICAL: Random car problem
		choices = {
			{
				text = "Deal with it",
				effects = {},
				feedText = "Car trouble...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						local cost = math.random(100, 300)
						-- CRITICAL FIX: Prevent negative money
						state.Money = math.max(0, (state.Money or 0) - cost)
						state:ModifyStat("Happiness", -2)
						state:AddFeed(string.format("🚗 Minor repair needed. $%d gone.", cost))
					elseif roll < 0.70 then
						local cost = math.random(500, 1200)
						-- CRITICAL FIX: Prevent negative money
						state.Money = math.max(0, (state.Money or 0) - cost)
						state:ModifyStat("Happiness", -5)
						state:AddFeed(string.format("🚗 Major repair! $%d! That hurts.", cost))
					elseif roll < 0.90 then
						state:ModifyStat("Happiness", 2)
						state:AddFeed("🚗 False alarm. Nothing major. Relief.")
					else
						local cost = math.random(1500, 3000)
						-- CRITICAL FIX: Prevent negative money
						state.Money = math.max(0, (state.Money or 0) - cost)
						state:ModifyStat("Happiness", -8)
						state.Flags = state.Flags or {}
						state.Flags.car_totaled = true
						state:AddFeed(string.format("🚗 Car is totaled. Either pay $%d or need new car.", cost))
					end
				end,
			},
		},
	},
	{
		id = "adult_pet_decision",
		title = "Pet Decision",
		emoji = "🐕",
		text = "Thinking about getting a pet.",
		question = "Do you get a pet?",
		minAge = 20, maxAge = 60,
		baseChance = 0.455,
		cooldown = 4, -- CRITICAL FIX: Increased from 2 to reduce spam
		stage = STAGE,
		ageBand = "adult",
		category = "lifestyle",
		tags = { "pet", "companionship", "responsibility" },
		
		choices = {
			{
				text = "Adopt a dog ($300)",
				effects = { Money = -300 },
				setFlags = { has_dog = true },
				feedText = "New best friend acquired...",
				eligibility = function(state) return (state.Money or 0) >= 300, "💸 Can't afford dog adoption ($300)" end,
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.75 then
						state:ModifyStat("Happiness", 10)
						state:ModifyStat("Health", 2)
						state:AddFeed("🐕 Best decision ever! Unconditional love!")
					else
						state:ModifyStat("Happiness", 4)
						state:AddFeed("🐕 More work than expected but worth it.")
					end
				end,
			},
			{
				text = "Get a cat ($200)",
				effects = { Money = -200, Happiness = 7 },
				setFlags = { has_cat = true },
				feedText = "Independent companion. Perfect for you.",
				eligibility = function(state) return (state.Money or 0) >= 200, "💸 Can't afford cat adoption ($200)" end,
			},
			{
				text = "Not ready for that commitment",
				effects = { Happiness = 1 },
				feedText = "Pets are a lot of responsibility. Not now.",
			},
			{
				text = "Already have pets - get another! ($200)",
				effects = { Money = -200, Happiness = 6 },
				requiresFlags = { has_pet = true },
				feedText = "More the merrier! Growing your pet family.",
				eligibility = function(state) return (state.Money or 0) >= 200, "💸 Can't afford another pet ($200)" end,
			},
		},
	},
	{
		id = "adult_neighborhood_issues",
		title = "Neighbor Problems",
		emoji = "🏘️",
		text = "There's an issue with your neighbor.",
		question = "How do you handle it?",
		minAge = 22, maxAge = 70,
		baseChance = 0.3,
		cooldown = 4,
		stage = STAGE,
		ageBand = "adult",
		category = "lifestyle",
		tags = { "neighbors", "conflict", "home" },
		-- CRITICAL FIX #15: Can't have neighbor issues if homeless or in prison!
		blockedByFlags = { in_prison = true, incarcerated = true, homeless = true },
		
		choices = {
			{
				text = "Talk it out civilly",
				effects = {},
				feedText = "You knock on their door...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.55 then
						state:ModifyStat("Happiness", 4)
						state:AddFeed("🏘️ Resolved! They were reasonable. Good neighbors now.")
					else
						state:ModifyStat("Happiness", -3)
						state.Flags = state.Flags or {}
						state.Flags.bad_neighbors = true
						state:AddFeed("🏘️ They weren't receptive. Tension remains.")
					end
				end,
			},
			{
				text = "Escalate - call authorities",
				effects = {},
				feedText = "Taking official action...",
				onResolve = function(state)
					local roll = math.random()
					if roll < 0.40 then
						state:ModifyStat("Happiness", 3)
						state:AddFeed("🏘️ Authorities handled it. Problem solved but awkward.")
					else
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🏘️ Made things worse. Now they hate you. Neighborhood war.")
					end
				end,
			},
			{
				text = "Just deal with it",
				effects = { Happiness = -3 },
				feedText = "Not worth the confrontation. Suffering in silence.",
			},
		},
	},
	{
		id = "adult_work_life_balance",
		title = "Work-Life Balance",
		emoji = "⚖️",
		text = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				-- CRITICAL FIX: Kid-friendly wording
				return "Royal life keeps you super busy! Public events, helping charities, meeting important visitors... Finding time just for yourself is really hard."
			end
			return "Struggling to find balance between work and life."
		end,
		question = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return "How do you manage royal duties?"
			end
			return "How's your work-life balance?"
		end,
		minAge = 25, maxAge = 55,
		baseChance = 0.4,
		cooldown = 4,
		-- CRITICAL FIX: Royalty has duties, not jobs - modify requiresJob
		eligibility = function(state)
			local flags = state.Flags or {}
			-- Royalty always has "duties" to balance
			if flags.is_royalty or flags.born_royal then
				return true
			end
			-- Non-royalty needs a job
			if not state.CurrentJob then
				return false, "Need a job"
			end
			return true
		end,
		stage = STAGE,
		ageBand = "adult",
		category = "lifestyle",
		tags = { "balance", "work", "life" },
		
		-- CRITICAL FIX: Dynamic choices for royalty vs commoners
		choices = function(state)
			local flags = state.Flags or {}
			if flags.is_royalty or flags.born_royal then
				return {
					{ index = 1, text = "Royal duties are overwhelming", effects = { Happiness = -5, Health = -3 }, royaltyEffect = { dutiesCompleted = 3, popularity = 5 }, setFlags = { dedicated_royal = true }, feedText = "The crown weighs heavy. Every day is scheduled to the minute." },
					{ index = 2, text = "Found a good balance between duty and leisure", effects = { Happiness = 6, Health = 2 }, royaltyEffect = { popularity = 3 }, setFlags = { balanced_royal = true }, feedText = "You've mastered the art of royal time management." },
					{ index = 3, text = "Prioritizing personal time - fewer public appearances", effects = { Happiness = 5 }, royaltyEffect = { popularity = -3 }, setFlags = { private_royal = true }, feedText = "You're choosing privacy. The public is disappointed." },
					{ index = 4, text = "The paparazzi never stop - no real privacy", effects = { Happiness = -6, Health = -4 }, royaltyEffect = { scandals = 1 }, setFlags = { no_privacy = true }, feedText = "Even on vacation, cameras find you. Exhausting." },
				}
			else
				return {
					{ index = 1, text = "Work is consuming everything", effects = { Happiness = -6, Money = 200, Health = -4 }, setFlags = { workaholic = true }, feedText = "All work, no life. Making money but at what cost?" },
					{ index = 2, text = "Found a good balance", effects = { Happiness = 6, Health = 2 }, setFlags = { balanced_life = true }, feedText = "Work stays at work. Life stays rich." },
					{ index = 3, text = "Prioritizing life over work", effects = { Happiness = 5 }, setFlags = { life_prioritizer = true }, feedText = "Career taking backseat but happier." },
					{ index = 4, text = "Boundaries constantly violated", effects = { Happiness = -4, Health = -2 }, setFlags = { bad_boundaries = true }, feedText = "Work calls at night, emails on vacation. Toxic." },
				}
			end
		end,
	},
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #33: Car Shopping with Loan Financing
	-- Adults should be able to buy cars with financing (loans)
	-- Without this, players can only buy cars if they have full cash price
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "adult_car_shopping",
		title = "Time for New Wheels",
		emoji = "🚗",
		text = "Your current car situation needs attention - maybe it's time for an upgrade?",
		question = "How do you handle transportation?",
		minAge = 21, maxAge = 60,
		baseChance = 0.15,  -- CRITICAL FIX: Reduced from 0.455 to prevent spam
		cooldown = 6, -- CRITICAL FIX: Increased to space out car shopping events
		stage = STAGE,
		ageBand = "adult",
		category = "transportation",
		tags = { "car", "finance", "vehicle", "loan" },
		blockedByFlags = { in_prison = true },
		
	eligibility = function(state)
		-- CRITICAL FIX: Must have driver's license to buy a car!
		local hasLicense = state.Flags and (state.Flags.has_license or state.Flags.drivers_license or state.Flags.driver_license or state.Flags.has_drivers_license)
		if not hasLicense then
			return false, "🚗 Need a driver's license first! Go to Activities to get one."
		end
		-- Must have some income for financing
		return state.CurrentJob or (state.Money or 0) >= 3000
	end,
	
	choices = {
		{
			text = "Buy used car outright ($8,000)",
			effects = { Money = -8000, Happiness = 8 },
			eligibility = function(state) return (state.Money or 0) >= 8000, "💸 Need $8,000 to buy outright" end,
				feedText = "🚗 Paid cash for a reliable used car! No monthly payments!",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Vehicles", {
							id = "used_car_" .. tostring(state.Age or 0),
							name = "Reliable Used Car",
							emoji = "🚗",
							price = 8000,
							value = 7000,
							condition = 70,
							isEventAcquired = true,
						})
					end
					state.Flags = state.Flags or {}
					state.Flags.has_car = true
					state.Flags.has_vehicle = true
				end,
			},
			{
				text = "Finance used car ($2,000 down)",
				effects = { Money = -2000, Happiness = 6 },
				setFlags = { has_car_loan = true },
				eligibility = function(state) return (state.Money or 0) >= 2000, "💸 Need $2,000 for down payment" end,
				feedText = "🚗 Financed a used car! $2,000 down, $125/month for 4 years.",
				onResolve = function(state)
					if state.AddAsset then
						state:AddAsset("Vehicles", {
							id = "financed_car_" .. tostring(state.Age or 0),
							name = "Reliable Used Car",
							emoji = "🚗",
							price = 8000,
							value = 7000,
							condition = 70,
							isEventAcquired = true,
							financed = true,
						})
					end
					state.Flags = state.Flags or {}
					state.Flags.has_car = true
					state.Flags.has_vehicle = true
					state.Flags.car_loan_balance = 6000
					state.Flags.car_loan_payment = 125
				end,
			},
			{
				text = "Finance a new car ($25,000)",
				effects = {},
				feedText = "At the new car dealership...",
				onResolve = function(state)
					local money = state.Money or 0
					local carPrice = 25000
					local requiredDownPayment = 3000
					
					if money < requiredDownPayment then
						state:ModifyStat("Happiness", -4)
						state:AddFeed("🚗 Denied! Need at least $3,000 down payment.")
						return
					end
					
					-- Check if has bad credit
					state.Flags = state.Flags or {}
					if state.Flags.bad_credit or state.Flags.declared_bankruptcy then
						state:ModifyStat("Happiness", -5)
						state:AddFeed("🚗 Loan denied! Bad credit history.")
						return
					end
					
					-- Approved for financing
					local downPayment = math.min(money, 5000)
					local loanAmount = carPrice - downPayment
					state.Money = money - downPayment
					state.Flags.has_car_loan = true
					state.Flags.car_loan_balance = loanAmount
					state.Flags.car_loan_payment = math.floor(loanAmount / 60) -- 5 year loan
					
					if state.AddAsset then
						state:AddAsset("Vehicles", {
							id = "new_car_" .. tostring(state.Age or 0),
							name = "New Car",
							emoji = "🚗",
							price = carPrice,
							value = 22000, -- Depreciates immediately
							condition = 100,
							isEventAcquired = true,
							financed = true,
						})
					end
					state.Flags.has_car = true
					state.Flags.has_vehicle = true
					state:ModifyStat("Happiness", 10)
					state:AddFeed(string.format("🚗 Got a new car! $%d down, $%d/month for 5 years.", downPayment, state.Flags.car_loan_payment))
				end,
			},
			{
				text = "Buy a luxury car ($50,000+)",
				effects = {},
				feedText = "Living large at the luxury dealership...",
				onResolve = function(state)
					local money = state.Money or 0
					local carPrice = 50000
					
					if money >= carPrice then
						-- Pay cash for luxury
						state.Money = money - carPrice
						if state.AddAsset then
							state:AddAsset("Vehicles", {
								id = "luxury_car_" .. tostring(state.Age or 0),
								name = "Luxury Vehicle",
								emoji = "🏎️",
								price = carPrice,
								value = 45000,
								condition = 100,
								isEventAcquired = true,
							})
						end
						state.Flags = state.Flags or {}
						state.Flags.has_car = true
						state.Flags.has_vehicle = true
						state.Flags.luxury_car_owner = true
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🏎️ Bought a luxury car with CASH! Living the dream!")
					elseif money >= 10000 then
						-- Finance luxury car
						state.Flags = state.Flags or {}
						if state.Flags.bad_credit then
							state:ModifyStat("Happiness", -5)
							state:AddFeed("🏎️ Luxury financing denied. Bad credit.")
							return
						end
						
						local downPayment = math.min(money, 15000)
						local loanAmount = carPrice - downPayment
						state.Money = money - downPayment
						state.Flags.has_car_loan = true
						state.Flags.car_loan_balance = loanAmount
						state.Flags.car_loan_payment = math.floor(loanAmount / 72) -- 6 year loan
						
						if state.AddAsset then
							state:AddAsset("Vehicles", {
								id = "financed_luxury_" .. tostring(state.Age or 0),
								name = "Luxury Vehicle",
								emoji = "🏎️",
								price = carPrice,
								value = 45000,
								condition = 100,
								isEventAcquired = true,
								financed = true,
							})
						end
						state.Flags.has_car = true
						state.Flags.has_vehicle = true
						state.Flags.luxury_car_owner = true
						state:ModifyStat("Happiness", 12)
						state:AddFeed(string.format("🏎️ Financed a luxury car! $%d down, $%d/month. Worth it!", downPayment, state.Flags.car_loan_payment))
					else
						state:ModifyStat("Happiness", -3)
						state:AddFeed("🏎️ Can't swing a luxury car yet. Dreams for later.")
					end
				end,
			},
		{
			text = "Keep what I have",
			effects = { Happiness = 2 },
			feedText = "Your current situation works for now.",
		},
	},
},

-- ═══════════════════════════════════════════════════════════════════════════════
-- MID-LIFE VARIETY EVENTS (Ages 30-50)
-- CRITICAL FIX: User complaint - "ADD A BIT MORE VARIETY TO MID LIFE EVENT STUFF"
-- These events add more interesting experiences during the 30-50 age range
-- ═══════════════════════════════════════════════════════════════════════════════

	{
		id = "midlife_hobby_discovery",
		title = "🎯 New Passion Discovered",
		emoji = "🎯",
		text = "You stumbled upon something that genuinely excites you for the first time in years!",
		question = "What new passion did you discover?",
		minAge = 32, maxAge = 50,
		baseChance = 0.35,
		cooldown = 6,
		stage = "adult",
		category = "life",
		tags = { "hobby", "passion", "midlife", "variety" },
	
		choices = {
			{ 
				text = "Woodworking/Crafting", 
				effects = { Happiness = 12, Smarts = 3 }, 
				setFlags = { has_creative_hobby = true, woodworker = true }, 
				feedText = "🪵 Building things with your hands is incredibly satisfying!" 
			},
			{ 
				text = "Playing an instrument", 
				effects = { Happiness = 15, Smarts = 4 }, 
				setFlags = { has_creative_hobby = true, musician_hobby = true }, 
				feedText = "🎸 It's never too late to rock! Music feeds the soul!" 
			},
			{ 
				text = "Gardening/Farming", 
				effects = { Happiness = 10, Health = 5 }, 
				setFlags = { has_outdoor_hobby = true, gardener = true }, 
				feedText = "🌱 Growing things brings unexpected peace and joy!" 
			},
			{ 
				text = "Martial arts/Boxing", 
				effects = { Happiness = 8, Health = 8, Smarts = 2 }, 
				setFlags = { fitness_hobby = true, martial_artist = true }, 
				feedText = "🥊 The discipline and fitness benefits are amazing!" 
			},
	},
	},

	{
		id = "midlife_unexpected_friendship",
		title = "🤝 Unexpected Connection",
		emoji = "🤝",
		text = "You met someone who could become a great friend in the most unexpected place!",
		question = "Where did you meet them?",
		minAge = 30, maxAge = 55,
		baseChance = 0.30,
		cooldown = 5,
		stage = "adult",
		category = "social",
		tags = { "friendship", "social", "midlife", "variety" },
	
		choices = {
			{ 
				text = "At a random coffee shop", 
				effects = { Happiness = 10 }, 
				setFlags = { made_adult_friend = true }, 
				feedText = "☕ Who knew a coffee run would lead to a great friendship!" 
			},
			{ 
				text = "Through a mutual hobby", 
				effects = { Happiness = 12, Smarts = 2 }, 
				setFlags = { made_adult_friend = true, hobby_friend = true }, 
				feedText = "🎯 Shared interests make the best foundations for friendship!" 
			},
			{ 
				text = "At your kid's school event", 
				effects = { Happiness = 8 }, 
				setFlags = { made_adult_friend = true, parent_friend = true }, 
				feedText = "👪 Parent friends understand the struggle!" 
			},
			{ 
				text = "Online community", 
				effects = { Happiness = 6, Smarts = 1 }, 
				setFlags = { made_adult_friend = true, online_friend = true }, 
				feedText = "💻 Distance doesn't matter when you click with someone!" 
			},
	},
	},

	{
		id = "midlife_random_kindness",
		title = "💝 Random Act of Kindness",
		emoji = "💝",
		text = "A complete stranger did something incredibly kind for you today.",
		question = "How do you react?",
		minAge = 25, maxAge = 65,
		baseChance = 0.28,
		cooldown = 4,
		stage = "adult",
		category = "experience",
		tags = { "kindness", "heartwarming", "variety" },
	
		choices = {
			{ 
				text = "Pay it forward immediately", 
				effects = { Happiness = 15, Money = -50 }, 
				setFlags = { pays_it_forward = true }, 
				feedText = "💝 The kindness chain continues! You helped someone else!" 
			},
			{ 
				text = "Thank them profusely and chat", 
				effects = { Happiness = 12 }, 
				feedText = "💝 A brief but meaningful human connection!" 
			},
			{ 
				text = "Reflect on humanity's goodness", 
				effects = { Happiness = 10, Smarts = 2 }, 
				feedText = "💝 Faith in humanity: restored!" 
			},
			{ 
				text = "Feel awkward but grateful", 
				effects = { Happiness = 6 }, 
				feedText = "💝 Still processing that random kindness..." 
			},
	},
	},

	{
		id = "midlife_nostalgia_trip",
		title = "📼 Nostalgia Wave",
		emoji = "📼",
		text = "You found something from your past that brought back a flood of memories!",
		question = "What did you find?",
		minAge = 35, maxAge = 60,
		baseChance = 0.32,
		cooldown = 5,
		stage = "adult",
		category = "experience",
		tags = { "nostalgia", "memories", "midlife", "variety" },
	
		choices = {
			{ 
				text = "Old photos from childhood", 
				effects = { Happiness = 12 }, 
				setFlags = { nostalgic = true }, 
				feedText = "📸 Look how young everyone was! Those were simpler times..." 
			},
			{ 
				text = "Music you used to love", 
				effects = { Happiness = 15 }, 
				setFlags = { nostalgic = true }, 
				feedText = "🎵 This song takes you RIGHT back! The feels!" 
			},
			{ 
				text = "Old letters or journals", 
				effects = { Happiness = 8, Smarts = 3 }, 
				setFlags = { nostalgic = true }, 
				feedText = "✉️ Your younger self had a lot to say. Interesting perspective!" 
			},
			{ 
				text = "A childhood toy or item", 
				effects = { Happiness = 10 }, 
				setFlags = { nostalgic = true, kept_childhood_item = true }, 
				feedText = "🧸 This little thing meant the world to young you!" 
			},
	},
	},

	{
		id = "midlife_cooking_adventure",
		title = "👨‍🍳 Kitchen Adventure",
		emoji = "👨‍🍳",
		text = "You decided to try cooking something completely outside your comfort zone!",
		question = "How did it turn out?",
		minAge = 25, maxAge = 70,
		baseChance = 0.30,
		cooldown = 4,
		stage = "adult",
		category = "experience",
		tags = { "cooking", "food", "variety" },
	
		choices = {
			{ 
				text = "Master chef moment!", 
				effects = { Happiness = 15, Smarts = 3 }, 
				setFlags = { good_cook = true }, 
				feedText = "👨‍🍳 INCREDIBLE! You might have a hidden talent!" 
			},
			{ 
				text = "Edible but... interesting", 
				effects = { Happiness = 8, Smarts = 1 }, 
				feedText = "👨‍🍳 Well, it won't poison anyone. A learning experience!" 
			},
			{ 
				text = "Complete disaster, ordered pizza", 
				effects = { Happiness = 3, Money = -20 }, 
				feedText = "🍕 The smoke detector is basically a cooking timer now..." 
			},
			{ 
				text = "Set off the fire alarm", 
				effects = { Happiness = -2, Health = -1 }, 
				setFlags = { bad_cook = true }, 
				feedText = "🔥 Neighbors checking if you're okay. Maybe stick to sandwiches." 
			},
	},
	},

	{
		id = "midlife_spontaneous_day",
		title = "🌈 Spontaneous Day Off",
		emoji = "🌈",
		text = "You woke up and decided today is going to be different. No plans. Pure freedom.",
		question = "What do you do with your spontaneous day?",
		minAge = 25, maxAge = 55,
		baseChance = 0.25,
		cooldown = 6,
		stage = "adult",
		category = "experience",
		tags = { "spontaneous", "freedom", "variety" },
	
		choices = {
			{ 
				text = "Random road trip adventure", 
				effects = { Happiness = 18, Money = -100, Health = 2 }, 
				setFlags = { spontaneous = true }, 
				feedText = "🚗 Best. Day. Ever! Where did you even end up?!" 
			},
			{ 
				text = "Full spa and self-care day ($150)", 
				effects = { Happiness = 15, Health = 5, Money = -150 }, 
				feedText = "🧖 Complete reset. You feel like a new person!",
				eligibility = function(state) return (state.Money or 0) >= 150, "💸 Need $150 for spa day" end,
			},
			{ 
				text = "Binge a show guilt-free", 
				effects = { Happiness = 10 }, 
				feedText = "📺 Zero productivity, maximum relaxation. Worth it!" 
			},
			{ 
				text = "Reconnect with old friend", 
				effects = { Happiness = 12 }, 
				setFlags = { reconnected_friend = true }, 
				feedText = "📞 Hours of catching up! Why don't you do this more often?" 
			},
	},
	},
-- ═══════════════════════════════════════════════════════════════════════════════
-- NEW VARIETY EVENTS - Making mid-life more interesting
-- ═══════════════════════════════════════════════════════════════════════════════
	{
		id = "midlife_random_opportunity",
		title = "💫 Unexpected Opportunity",
		emoji = "💫",
		text = "Out of nowhere, an interesting opportunity has landed in your lap. Life is full of surprises!",
		question = "What opportunity came your way?",
		minAge = 25, maxAge = 55,
		baseChance = 0.3,
		cooldown = 5,
		stage = "adult",
		category = "opportunity",
		tags = { "opportunity", "surprise", "variety" },
		blockedByFlags = { in_prison = true },
	
		choices = {
			{
				text = "Free tickets to a sold-out event",
				effects = { Happiness = 15 },
				feedText = "💫 Someone couldn't go and offered you their tickets! Best night ever!",
			},
			{
				text = "A side gig that pays well",
				effects = { Money = 800, Happiness = 8 },
				setFlags = { lucky_side_gig = true },
				feedText = "💫 Someone needed your skills for a quick job. Easy money!",
			},
			{
				text = "Chance to travel somewhere new",
				effects = { Happiness = 12, Money = -500 },
				setFlags = { spontaneous_traveler = true },
				feedText = "💫 Last-minute travel deal! You're seeing new places!",
				eligibility = function(state) return (state.Money or 0) >= 500, "💸 Need $500 for travel" end,
			},
			{
				text = "Meeting someone who changes your perspective",
				effects = { Happiness = 10, Smarts = 4 },
				setFlags = { met_mentor = true },
				feedText = "💫 A conversation that shifted how you see things. Powerful!",
			},
	},
	},
	{
		id = "midlife_mundane_joy",
		title = "☀️ Simple Pleasures",
		emoji = "☀️",
		text = "Sometimes it's the little things that make life worth living.",
		question = "What small joy did you experience today?",
		minAge = 25, maxAge = 70,
		baseChance = 0.35,
		cooldown = 4,
		stage = "adult",
		category = "experience",
		tags = { "joy", "positive", "variety", "happiness" },
		blockedByFlags = { in_prison = true },
	
		choices = {
			{
				text = "Perfect cup of coffee on a quiet morning",
				effects = { Happiness = 6, Health = 1 },
				feedText = "☕ The temperature, the taste, the peace... perfection.",
			},
			{
				text = "A genuine laugh with someone you care about",
				effects = { Happiness = 8 },
				feedText = "😂 You laughed so hard your stomach hurt. Pure joy!",
			},
			{
				text = "First bite of a really good meal",
				effects = { Happiness = 7, Health = 2 },
				feedText = "🍽️ That moment when flavor hits perfectly... chef's kiss!",
			},
			{
				text = "Unexpected nap on a lazy afternoon",
				effects = { Happiness = 8, Health = 5 },
				feedText = "😴 No alarms. Just peace. Woke up feeling amazing!",
			},
	},
	},
	{
		id = "midlife_close_call",
		title = "😰 Close Call!",
		emoji = "😰",
		text = "Something scary almost happened today! You're shaken but okay.",
		question = "What was the close call?",
		minAge = 20, maxAge = 70,
		baseChance = 0.25,
		cooldown = 6,
		stage = "adult",
		category = "experience",
		tags = { "close_call", "scary", "variety" },
		blockedByFlags = { in_prison = true },
	
		choices = {
			{
				text = "Almost got in a bad car accident",
				effects = { Happiness = -5, Health = -2 },
				setFlags = { had_close_call = true },
				feedText = "😰 Brakes squealed. Heart pounding. That was too close!",
			},
			{
				text = "Barely avoided a scam",
				effects = { Happiness = -2, Smarts = 3 },
				feedText = "😰 That 'bank' calling was NOT your bank. Almost got fooled!",
			},
			{
				text = "Near-miss with something falling",
				effects = { Happiness = -4, Health = -1 },
				feedText = "😰 One second later and that would have hit you! Lucky!",
			},
			{
				text = "Caught a health issue just in time",
				effects = { Happiness = 5, Health = 5 },
				setFlags = { early_detection = true },
				feedText = "😰 Good thing you went to the doctor! Caught early = easily fixed!",
			},
	},
	},
	{
		id = "midlife_past_comes_back",
		title = "📸 Blast from the Past",
		emoji = "📸",
		text = "Something from your past unexpectedly resurfaced today.",
		question = "What came back?",
		minAge = 28, maxAge = 60,
		baseChance = 0.3,
		cooldown = 5,
		stage = "adult",
		category = "experience",
		tags = { "past", "nostalgia", "variety" },
		blockedByFlags = { in_prison = true },
	
		choices = {
			{
				text = "Old friend you lost touch with reached out",
				effects = { Happiness = 10 },
				setFlags = { reconnected_old_friend = true },
				feedText = "📸 They found you on social media! Time to catch up!",
			},
			{
				text = "Found old photos that made you emotional",
				effects = { Happiness = 4 },
				feedText = "📸 Look at baby you! Look at how far you've come!",
			},
			{
				text = "A childhood song came on the radio",
				effects = { Happiness = 6 },
				feedText = "📸 Instant time travel! All those memories flooding back!",
			},
			{
				text = "Old dream you forgot about resurfaced",
				effects = { Happiness = 5, Smarts = 3 },
				setFlags = { remembered_dream = true },
				feedText = "📸 Remember when you wanted to be a...? Maybe it's not too late!",
			},
	},
	},
	{
		id = "midlife_small_victory",
		title = "🎉 Small Victory!",
		emoji = "🎉",
		text = "Sometimes winning at the little things matters just as much!",
		question = "What did you accomplish today?",
		minAge = 20, maxAge = 70,
		baseChance = 0.35,
		cooldown = 4,
		stage = "adult",
		category = "experience",
		tags = { "victory", "positive", "variety" },
		blockedByFlags = { in_prison = true },
	
		choices = {
			{
				text = "Finally finished that thing you've been putting off",
				effects = { Happiness = 10, Smarts = 2 },
				setFlags = { beat_procrastination = true },
				feedText = "🎉 IT'S DONE! The relief is INCREDIBLE!",
			},
			{
				text = "Got a compliment from someone you respect",
				effects = { Happiness = 8, Looks = 2 },
				feedText = "🎉 They noticed your effort! Validation feels amazing!",
			},
			{
				text = "Cooked something that actually turned out great",
				effects = { Happiness = 7, Health = 2 },
				setFlags = { cooking_win = true },
				feedText = "🎉 You're basically a chef now! This is restaurant quality!",
			},
			{
				text = "Made someone's day with a kind gesture",
				effects = { Happiness = 10 },
				setFlags = { spread_kindness = true },
				feedText = "🎉 Their smile made YOUR day! Kindness is a two-way street!",
			},
	},
	},
-- ══════════════════════════════════════════════════════════════════════════════
-- COMPREHENSIVE HOUSING SITUATION EVENT
-- User request: "ensure living situation updates very nicely with lots of options"
-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "housing_situation_review",
		title = "Housing Check-In",
		emoji = "🏠",
		text = "Time to think about your living situation. Are you happy where you are?",
		textVariants = {
			"Your lease is coming up for renewal. Time to decide what's next.",
			"You've been thinking about your living situation lately.",
			"Friends keep talking about moving. Should you consider it?",
			"Real estate prices are changing. Time to review your options.",
			"You wonder if it's time for a change in your living situation.",
	},
		question = "What's your housing plan?",
		minAge = 20, maxAge = 70,
		baseChance = 0.25,
		cooldown = 6,
		stage = "adult",
		category = "housing",
		tags = { "housing", "living", "decisions" },
		blockedByFlags = { in_prison = true, homeless = true },
	
		choices = {
			{
				text = "🏠 Stay where I am - it's fine",
				effects = { Happiness = 2 },
				feedText = "🏠 Stability is underrated. You know your neighbors, your commute, your spots.",
			},
			{
				text = "🏢 Upgrade to a nicer apartment ($800/mo more)",
				effects = { Happiness = 8 },
				feedText = "Moving up...",
				eligibility = function(state)
					local monthly = (state.CurrentJob and state.CurrentJob.salary or 0) / 12
					if monthly < 2500 then return false, "💸 Need higher income for this upgrade" end
					return true
				end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.upgraded_apartment = true
					state.Flags.nicer_home = true
					state.HousingState = state.HousingState or {}
					state.HousingState.quality = "nice"
					state:AddFeed("🏢 UPGRADED! Nicer place, better neighborhood. Worth every penny!")
				end,
			},
			{
				text = "🏡 Save for a house down payment",
				effects = { Happiness = 3, Smarts = 2 },
				feedText = "🏡 Homeownership is the goal! Cutting back to save that down payment.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.saving_for_house = true
					state.Flags.financially_responsible = true
				end,
			},
			{
				text = "📉 Downsize to save money",
				effects = { Happiness = -3, Money = 400 },
				feedText = "📉 Smaller space but bigger savings. Sometimes you gotta sacrifice.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.downsized = true
					state.HousingState = state.HousingState or {}
					state.HousingState.quality = "basic"
				end,
			},
			{
				text = "👥 Get a roommate to split costs",
				effects = { Money = 350 },
				feedText = "Finding a roommate...",
				onResolve = function(state)
					local roll = math.random()
					state.Flags = state.Flags or {}
					state.Flags.has_roommates = true
					if roll < 0.4 then
						state:ModifyStat("Happiness", 5)
						state.Flags.good_roommates = true
						state:AddFeed("👥 Got a great roommate! They're clean, quiet, and actually fun!")
					elseif roll < 0.75 then
						state:ModifyStat("Happiness", 1)
						state:AddFeed("👥 Roommate is... okay. Some issues but saving money.")
					else
						state:ModifyStat("Happiness", -8)
						state.Flags.bad_roommates = true
						state:AddFeed("👥 NIGHTMARE roommate! Dishes everywhere. Loud at 3AM. Send help.")
					end
				end,
			},
			{
				text = "🌆 Move to a new city for adventure!",
				effects = { Happiness = 5 },
				feedText = "New city, who dis...",
				eligibility = function(state) return (state.Money or 0) >= 2000, "💸 Need $2000 for moving costs" end,
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 2000)
					state.Flags = state.Flags or {}
					state.Flags.city_mover = true
					state.Flags.adventurous = true
					local roll = math.random()
					if roll < 0.5 then
						state:ModifyStat("Happiness", 15)
						state:AddFeed("🌆 Best decision ever! New city, new opportunities, new YOU!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🌆 Adjusting to the new city. It's different but exciting!")
					end
				end,
			},
			{
				text = "🏚️ Move in with family to save money",
				effects = { Money = 600, Happiness = -5 },
				feedText = "🏚️ Swallowing pride and moving back home. Money saved, dignity... uncertain.",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.living_with_family = true
					state.Flags.moved_back_home = true
				end,
			},
			{
				text = "🚐 Van life! Live on the road!",
				effects = { Money = 400, Health = -3 },
				feedText = "🚐 You bought a van and hit the road! #VanLife",
				eligibility = function(state) return (state.Money or 0) >= 5000, "💸 Need $5000 for a van" end,
				onResolve = function(state)
					state.Money = math.max(0, (state.Money or 0) - 5000)
					state.Flags = state.Flags or {}
					state.Flags.van_life = true
					state.Flags.nomad = true
					state.Flags.adventurous = true
					local roll = math.random()
					if roll < 0.4 then
						state:ModifyStat("Happiness", 20)
						state:AddFeed("🚐 FREEDOM! Waking up in new places every day! This is living!")
					else
						state:ModifyStat("Happiness", 5)
						state:AddFeed("🚐 Van life has challenges but the freedom is worth it!")
					end
				end,
			},
	},
	},
-- ══════════════════════════════════════════════════════════════════════════════
-- MORE VARIETY EVENTS - DAILY LIFE STUFF
-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "hobby_discovery_adult",
		title = "New Hobby?",
		emoji = "🎯",
		text = "You've been thinking about picking up a new hobby.",
		textVariants = {
			"Everyone keeps talking about their hobbies. Maybe you should get one?",
			"You have some free time lately. What should you do with it?",
			"Your friend started something new and loves it. Maybe you should try something too?",
			"Scrolling social media, you see everyone doing cool stuff. Time to start something?",
	},
		question = "What catches your interest?",
		minAge = 18, maxAge = 80,
		baseChance = 0.20,
		cooldown = 8,
		stage = "adult",
		category = "hobbies",
		tags = { "hobby", "growth", "variety" },
		blockedByFlags = { in_prison = true },
	
		choices = {
			{
				text = "🎸 Learn an instrument",
				effects = { Happiness = 6, Smarts = 3 },
				setFlags = { learning_music = true, musician_hobbyist = true },
				feedText = "🎸 Starting music lessons! Your neighbors may not appreciate the practice...",
			},
			{
				text = "🏋️ Start working out seriously",
				effects = { Health = 8, Happiness = 4, Looks = 2 },
				setFlags = { gym_rat = true, fitness_focused = true },
				feedText = "🏋️ Gym membership activated! Time to get SHREDDED!",
			},
			{
				text = "🎨 Take up painting/art",
				effects = { Happiness = 7, Smarts = 2 },
				setFlags = { artist_hobbyist = true, creative_outlet = true },
				feedText = "🎨 Art supplies purchased! Time to unleash your inner artist!",
			},
			{
				text = "👨‍🍳 Learn to cook properly",
				effects = { Health = 3, Smarts = 3, Happiness = 5 },
				setFlags = { learning_cooking = true, home_chef = true },
				feedText = "👨‍🍳 Cookbooks and YouTube tutorials! You're gonna be a home chef!",
			},
			{
				text = "📚 Join a book club",
				effects = { Smarts = 5, Happiness = 4 },
				setFlags = { book_club_member = true, avid_reader = true },
				feedText = "📚 Reading is cool again! Joining intellectual discussions!",
			},
			{
				text = "🎮 Get into competitive gaming",
				effects = { Happiness = 6, Smarts = 2, Health = -2 },
				setFlags = { competitive_gamer = true, gaming_serious = true },
				feedText = "🎮 Going competitive! Ranked mode, here you come!",
			},
			{
				text = "🌱 Start gardening",
				effects = { Happiness = 5, Health = 3 },
				setFlags = { gardener = true, green_thumb = true },
				feedText = "🌱 Plants are peaceful. Your first seedlings are sprouting!",
			},
			{
				text = "📸 Photography adventures",
				effects = { Happiness = 6, Looks = 2 },
				setFlags = { photographer_hobbyist = true },
				feedText = "📸 Camera purchased! Seeing the world through a new lens!",
			},
	},
	},
	{
		id = "weekend_decision",
		title = "Weekend Plans",
		emoji = "🗓️",
		text = "The weekend is here! What are you doing?",
		textVariants = {
			"Friday evening! The whole weekend stretches ahead. What's the plan?",
			"You actually have nothing planned this weekend. Freedom!",
			"Friends are texting about plans. What sounds good?",
			"Another week survived! How are you celebrating?",
	},
		question = "How do you spend your weekend?",
		minAge = 18, maxAge = 70,
		baseChance = 0.30,
		cooldown = 4,
		stage = "adult",
		category = "lifestyle",
		tags = { "weekend", "social", "variety" },
		blockedByFlags = { in_prison = true },
	
		choices = {
			{
				text = "🎉 Party time!",
				effects = { Happiness = 10, Health = -3, Money = -50 },
				feedText = "🎉 WHAT A NIGHT! You'll recover... eventually.",
			},
			{
				text = "🛋️ Couch and Netflix",
				effects = { Happiness = 5, Health = 2 },
				feedText = "🛋️ Self-care is staying in. Recharged and ready for Monday.",
			},
			{
				text = "🏃 Adventure outdoors",
				effects = { Happiness = 8, Health = 6 },
				feedText = "🏃 Hiking, biking, exploring! Fresh air hits different!",
			},
			{
				text = "💼 Work on side projects",
				effects = { Smarts = 5, Happiness = 3, Money = 100 },
				feedText = "💼 Grinding on the weekend! Future you will thank present you.",
			},
			{
				text = "👨‍👩‍👧‍👦 Quality time with family/friends",
				effects = { Happiness = 8 },
				feedText = "👨‍👩‍👧‍👦 Nothing beats good company. Memories made!",
			},
			{
				text = "🧹 Adulting: chores and errands",
				effects = { Happiness = 2, Smarts = 1 },
				setFlags = { responsible_adult = true },
				feedText = "🧹 Boring but necessary. At least your place is clean now.",
			},
	},
	},
}

return AdultExpanded
