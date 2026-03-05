--[[
	StoryArcEvents.lua
	
	CRITICAL FIX #RETENTION-1: Multi-step story arcs for Day-7 retention!
	User complaint: "game feels like nothing happens, no reason to return"
	
	These arcs span 2-4 years, creating mid-term hooks that make players return.
	Each arc:
	- Has age-appropriate eligibility
	- Starts from player action (job, purchase, choice)
	- Uses scheduleStoryFollowup to queue continuation
	- Has a "cliffhanger" message at end of year
	
	Story Arcs:
	1. CAREER RISE: promotion_journey (Young Adult/Adult) - 3 steps
	2. ROMANCE: love_story (Young Adult) - 4 steps
	3. FAMILY CRISIS: family_emergency (Adult/Midlife) - 3 steps
	4. INVESTMENT: investment_opportunity (Adult) - 2 steps
	5. HEALTH: health_journey (Midlife) - 3 steps
]]

local RANDOM = Random.new()

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Use ACTUAL flags from the game, not made-up ones!
-- These flags are set by activities in LifeBackend (music_lessons, join_school_sports, etc.)
-- ═══════════════════════════════════════════════════════════════════════════════

-- Helper to determine opportunity type based on player's ACTUAL flags and stats
local function getOpportunityType(state)
	local stats = state.Stats or {}
	local flags = state.Flags or {}
	
	-- PRIORITY 1: Check for actual activity flags that show clear interest
	-- Music: musician, plays_instrument, music_lessons, musical, in_a_band
	if flags.musician or flags.plays_instrument or flags.music_lessons or flags.musical or flags.in_a_band or flags.plays_guitar or flags.plays_piano or flags.plays_drums then
		return "music"
	end
	
	-- Tech: coder, computer_skills, tech_experience, coding_bootcamp
	if flags.coder or flags.computer_skills or flags.tech_experience or flags.coding_bootcamp or flags.tech_savvy then
		return "tech"
	end
	
	-- Athletics: athlete, on_sports_team, varsity_athlete, sports_camp, school_sports
	if flags.athlete or flags.on_sports_team or flags.varsity_athlete or flags.school_sports or flags.sporty_kid or flags.athletic_talent or flags.plays_basketball or flags.plays_soccer then
		return "athletic"
	end
	
	-- Creative: artistic, creative, art_experience
	if flags.artistic or flags.creative or flags.art_experience or flags.artistic_talent then
		return "creative"
	end
	
	-- PRIORITY 2: Fall back to highest stat
	local smarts = stats.Smarts or 50
	local looks = stats.Looks or 50
	local health = stats.Health or 50
	
	-- Check which stat is dominant
	if health >= 70 and health > smarts and health > looks then
		return "athletic"
	elseif looks >= 70 and looks > smarts then
		return "entertainment"
	elseif smarts >= 70 then
		return "academic"
	end
	
	-- PRIORITY 3: Random fallback for variety
	local options = { "academic", "athletic", "entertainment", "general" }
	return options[RANDOM:NextInteger(1, #options)]
end

-- Opportunity type definitions - using ACTUAL career flags from LifeBackend!
local OPPORTUNITY_TYPES = {
	academic = {
		emoji = "📚",
		mentor = "A prestigious university professor",
		opportunity = "an exclusive scholarship program",
		challenge = "a competitive academic project",
		-- CRITICAL: Use flags that actually unlock careers in LifeBackend!
		successReward = { 
			Smarts = 10, 
			flagsToSet = { "academic_achiever", "scholarship_recipient", "honors_student", "college_ready" } 
		},
		starterJob = { id = "research_assistant", name = "Research Assistant", company = "University Lab", salary = 48000, category = "science", difficulty = 3 },
	},
	athletic = {
		emoji = "🏆",
		mentor = "A former professional athlete and coach",
		opportunity = "a spot on an elite training program",
		challenge = "a regional championship tryout",
		-- CRITICAL: Use flags that help with sports careers!
		successReward = { 
			Health = 10, 
			flagsToSet = { "athletic_achiever", "athletic_talent", "varsity_athlete", "sports_scholarship", "camp_athlete" } 
		},
		starterJob = { id = "minor_league", name = "Minor League Player", company = "Farm Team", salary = 45000, category = "sports", difficulty = 5 },
	},
	entertainment = {
		emoji = "🌟",
		mentor = "A talent agent from a major agency",
		opportunity = "representation and training",
		challenge = "an audition for a big production",
		successReward = { 
			Looks = 5, 
			Fame = 5, 
			flagsToSet = { "entertainment_potential", "has_agent", "natural_performer", "audition_experience" } 
		},
		starterJob = { id = "background_actor", name = "Background Extra", company = "Film Studios", salary = 1500, category = "entertainment", difficulty = 1 },
	},
	music = {
		emoji = "🎵",
		mentor = "A Grammy-winning music producer",
		opportunity = "studio time and mentorship",
		challenge = "recording a demo and performing live",
		-- CRITICAL: Use flags that help with music careers!
		successReward = { 
			Fame = 3, 
			flagsToSet = { "music_talent", "musician", "musical_talent", "venue_experience", "has_demo" } 
		},
		starterJob = { id = "musician_local", name = "Local Musician", company = "Self-Employed", salary = 28000, category = "creative", difficulty = 3 },
	},
	creative = {
		emoji = "🎨",
		mentor = "A renowned artist and gallery owner",
		opportunity = "an apprenticeship and portfolio building",
		challenge = "creating work for exhibition",
		-- CRITICAL: Use flags that help with creative careers!
		successReward = { 
			Smarts = 5, 
			flagsToSet = { "creative_achiever", "artistic", "creative", "art_experience", "portfolio_ready" } 
		},
		starterJob = { id = "graphic_designer_jr", name = "Junior Graphic Designer", company = "Design Studio", salary = 42000, category = "creative", difficulty = 3 },
	},
	tech = {
		emoji = "💻",
		mentor = "A successful tech startup founder",
		opportunity = "an internship and coding bootcamp",
		challenge = "building a working app prototype",
		-- CRITICAL: Use flags that actually unlock tech careers!
		successReward = { 
			Smarts = 8, 
			flagsToSet = { "tech_talent", "coder", "computer_skills", "coding_bootcamp", "tech_savvy" } 
		},
		starterJob = { id = "junior_developer", name = "Junior Developer", company = "CodeStart Inc", salary = 65000, category = "tech", difficulty = 4 },
	},
	general = {
		emoji = "⭐",
		mentor = "A successful local business owner",
		opportunity = "a mentorship and internship program",
		challenge = "a major responsibility test",
		successReward = { 
			Smarts = 5, 
			Happiness = 5,
			flagsToSet = { "early_achiever", "has_mentor", "work_experience" } 
		},
	},
}

local StoryArcEvents = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- STORY ARC 0: QUICK START - LIFE CHANGING OPPORTUNITY (Teen → Young Adult)
	-- PERSONALIZED based on player's stats and interests!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "life_opportunity_start",
		emoji = "⭐",
		title = "An Unexpected Opportunity",
		text = function(state)
			local oppType = getOpportunityType(state)
			local opp = OPPORTUNITY_TYPES[oppType] or OPPORTUNITY_TYPES.academic
			
			return string.format('%s %s notices your potential!\n"%s has been watching you. They see something special - the same spark they had at your age."\nThey\'re offering you %s. This could change EVERYTHING.\n"This won\'t be easy," they warn. "But if you commit, doors will open that you never imagined."\nThis is YOUR moment. What do you do?', opp.emoji, opp.mentor, opp.mentor, opp.opportunity)
		end,
		question = "This could change your life...",
		category = "milestone",
		weight = 25, -- HIGH weight to trigger early
		minAge = 16, maxAge = 22, -- Teen to young adult
		baseChance = 0.65,
		oneTime = true,
		storyArcId = "life_opportunity",
		storyArcStep = 1,
		storyArcTotal = 3,
		blockedByFlags = { 
			in_prison = true, 
			life_opportunity_started = true,
		},
		
		choices = {
			{
				text = "⭐ YES! I'll give it EVERYTHING!",
				effects = { Happiness = 15 },
				feedText = "You committed fully. The journey begins...",
				onResolve = function(state)
					local oppType = getOpportunityType(state)
					state.Flags = state.Flags or {}
					state.Flags.life_opportunity_started = true
					state.Flags.opportunity_committed = true
					-- CRITICAL FIX: Store opportunity type separately (not as flag boolean)
					state.OpportunityType = oppType
					-- Also set type-specific flag for easier checking
					state.Flags["opp_type_" .. oppType] = true
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["life_opportunity"] = {
						eventId = "life_opportunity_challenge",
						targetAge = (state.Age or 0) + 1,
						opportunityType = oppType, -- Store here too for safety
					}
					
					local opp = OPPORTUNITY_TYPES[oppType] or OPPORTUNITY_TYPES.general
					if state.AddFeed then
						state:AddFeed(string.format("%s Your %s journey begins!", opp.emoji, oppType:upper()))
					end
					print("[StoryArc] 📖 life_opportunity started | Type:", oppType, "| Committed: YES")
				end,
			},
			{
				text = "🤔 I'm interested... let me try it",
				effects = { Happiness = 8 },
				feedText = "You're giving it a shot...",
				onResolve = function(state)
					local oppType = getOpportunityType(state)
					state.Flags = state.Flags or {}
					state.Flags.life_opportunity_started = true
					state.Flags.opportunity_hesitant = true
					-- CRITICAL FIX: Store opportunity type separately (not as flag boolean)
					state.OpportunityType = oppType
					state.Flags["opp_type_" .. oppType] = true
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["life_opportunity"] = {
						eventId = "life_opportunity_challenge",
						targetAge = (state.Age or 0) + 1,
						opportunityType = oppType,
					}
					
					if state.AddFeed then
						state:AddFeed("🤔 Testing the waters. Let's see where this goes...")
					end
					print("[StoryArc] 📖 life_opportunity started | Type:", oppType, "| Committed: NO (hesitant)")
				end,
			},
			{
				text = "❌ Not for me - I have other plans",
				effects = { Happiness = -5 },
				setFlags = { rejected_opportunity = true },
				feedText = "You passed on the opportunity...",
				onResolve = function(state)
					if state.AddFeed then
						state:AddFeed("❌ You walked away. Some opportunities only come once...")
					end
				end,
			},
		},
	},
	
	{
		id = "life_opportunity_challenge",
		emoji = "💪",
		title = "The Big Challenge",
		text = function(state)
			-- CRITICAL FIX: Read from state.OpportunityType OR check type flags
			local oppType = state.OpportunityType
			if not oppType then
				-- Fallback: check which opp_type flag is set
				local flags = state.Flags or {}
				for _, t in ipairs({"academic", "athletic", "entertainment", "music", "creative", "tech", "general"}) do
					if flags["opp_type_" .. t] then
						oppType = t
						break
					end
				end
			end
			oppType = oppType or "general"
			local opp = OPPORTUNITY_TYPES[oppType] or OPPORTUNITY_TYPES.general
			local committed = state.Flags and state.Flags.opportunity_committed
			
			if committed then
				return string.format('%s A year of intense training has led to this moment.\nYour mentor looks at you seriously. "You\'ve grown so much. But now comes the REAL test."\n%s\n"This is where we find out if you have what it takes. Everything you\'ve learned - it all comes down to this."\nYour heart is pounding. This is IT.', opp.emoji, opp.challenge:gsub("^%l", string.upper))
			else
				return string.format("%s It's been a year since you started, but you haven't fully committed.\nYour mentor sighs. \"I see potential in you, but you're holding back. This is your LAST CHANCE.\"\nThey're offering you one final shot at %s.\n\"Prove to me - and yourself - that you want this. Or walk away forever.\"", opp.emoji, opp.challenge)
			end
		end,
		question = "The moment of truth approaches...",
		category = "milestone",
		weight = 15,
		minAge = 17, maxAge = 23,
		baseChance = 0.9,
		oneTime = true,
		storyArcId = "life_opportunity",
		storyArcStep = 2,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true },
		requiresFlags = { life_opportunity_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["life_opportunity"] then return false end
			return state.PendingStoryArcs["life_opportunity"].eventId == "life_opportunity_challenge"
		end,
		
		choices = {
			{
				text = "💪 BRING IT ON! I'm ready!",
				effects = { Health = 5 },
				feedText = "Facing the challenge head-on...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.faced_challenge = true
					state.Flags.challenge_direct = true -- CRITICAL FIX: Use boolean flag, not string
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["life_opportunity"] = {
						eventId = "life_opportunity_result",
						targetAge = (state.Age or 0) + 1,
					}
					
					if state.AddFeed then
						state:AddFeed("💪 Going ALL IN! No holding back!")
					end
					print("[StoryArc] 📖 life_opportunity CHALLENGE | Approach: DIRECT")
				end,
			},
			{
				text = "🧠 Work smarter, not harder",
				effects = { Smarts = 5 },
				feedText = "Taking the clever approach...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.faced_challenge = true
					state.Flags.challenge_clever = true -- CRITICAL FIX: Use boolean flag, not string
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["life_opportunity"] = {
						eventId = "life_opportunity_result",
						targetAge = (state.Age or 0) + 1,
					}
					
					if state.AddFeed then
						state:AddFeed("🧠 Strategy and preparation. Outsmating the challenge!")
					end
					print("[StoryArc] 📖 life_opportunity CHALLENGE | Approach: CLEVER")
				end,
			},
			{
				text = "😰 I don't think I can do this...",
				effects = { Happiness = -10 },
				feedText = "Backing out...",
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.gave_up_challenge = true
					state.Flags.life_opportunity_completed = true -- Mark as done even if quit
					
					-- CRITICAL: Safely clear the arc - they quit
					if state.PendingStoryArcs then
						state.PendingStoryArcs["life_opportunity"] = nil
					end
					
					if state.AddFeed then
						state:AddFeed("😰 You couldn't face it. Your mentor was disappointed. The door closed.")
					end
				end,
			},
		},
	},
	
	{
		id = "life_opportunity_result",
		emoji = "🎊",
		title = "The Results Are In",
		text = function(state)
			-- CRITICAL FIX: Read from state.OpportunityType OR check type flags
			local oppType = state.OpportunityType
			if not oppType then
				local flags = state.Flags or {}
				for _, t in ipairs({"academic", "athletic", "entertainment", "music", "creative", "tech", "general"}) do
					if flags["opp_type_" .. t] then
						oppType = t
						break
					end
				end
			end
			oppType = oppType or "general"
			local opp = OPPORTUNITY_TYPES[oppType] or OPPORTUNITY_TYPES.general
			local committed = state.Flags and state.Flags.opportunity_committed
			
			local introText = committed and "Two years of dedication." or "Despite your hesitation, you pushed through."
			
			return string.format('%s %s\nYour mentor calls you in. Their expression is unreadable.\n"I\'ve watched you grow through this journey. The %s... it wasn\'t just about winning."\nThey pause dramatically.\n"It was about discovering who you REALLY are."\nThey take a deep breath. "And now, I need to tell you the results..."', opp.emoji, introText, opp.challenge)
		end,
		question = "What did they say?",
		category = "milestone",
		weight = 15,
		minAge = 18, maxAge = 24,
		baseChance = 0.95,
		oneTime = true,
		storyArcId = "life_opportunity",
		storyArcStep = 3,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true },
		requiresFlags = { life_opportunity_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["life_opportunity"] then return false end
			return state.PendingStoryArcs["life_opportunity"].eventId == "life_opportunity_result"
		end,
		
		choices = {
			{
				text = "😰 Tell me... did I make it?",
				effects = {},
				feedText = "The moment of truth...",
				onResolve = function(state)
					local flags = state.Flags or {}
					
					-- CRITICAL FIX: Get opportunity type from state.OpportunityType or type flags
					local oppType = state.OpportunityType
					if not oppType then
						for _, t in ipairs({"academic", "athletic", "entertainment", "music", "creative", "tech", "general"}) do
							if flags["opp_type_" .. t] then
								oppType = t
								break
							end
						end
					end
					oppType = oppType or "general"
					local opp = OPPORTUNITY_TYPES[oppType] or OPPORTUNITY_TYPES.general
					
					print("[StoryArc] 📖 life_opportunity RESULT | Type:", oppType)
					
					-- Calculate success chance based on choices (using boolean flags only)
					local successChance = 0.45 -- Base
					if flags.opportunity_committed then successChance = successChance + 0.25 end
					if flags.faced_challenge then successChance = successChance + 0.15 end
					if flags.challenge_direct then successChance = successChance + 0.05 end
					if flags.challenge_clever then successChance = successChance + 0.10 end
					if flags.opportunity_hesitant then successChance = successChance - 0.10 end
					
					-- Stats bonus
					local stats = state.Stats or {}
					local relevantStat = 50
					if oppType == "academic" or oppType == "tech" then
						relevantStat = stats.Smarts or 50
					elseif oppType == "athletic" then
						relevantStat = stats.Health or 50
					elseif oppType == "entertainment" or oppType == "creative" then
						relevantStat = stats.Looks or 50
					elseif oppType == "music" then
						relevantStat = math.max(stats.Smarts or 50, stats.Happiness or 50)
					end
					successChance = successChance + (relevantStat - 50) / 200 -- Small stat bonus
					
					print("[StoryArc] 📖 Success chance:", successChance, "| Committed:", flags.opportunity_committed, "| Faced:", flags.faced_challenge)
					
					local roll = RANDOM:NextNumber()
					
					state.Flags = state.Flags or {}
					
					if roll < successChance then
						-- SUCCESS!
						local bonusMoney = RANDOM:NextInteger(8000, 25000)
						state.Money = (state.Money or 0) + bonusMoney
						
						-- Apply type-specific rewards
						local reward = opp.successReward
						if reward and state.ModifyStat then
							state:ModifyStat("Happiness", 30)
							if reward.Smarts then state:ModifyStat("Smarts", reward.Smarts) end
							if reward.Health then state:ModifyStat("Health", reward.Health) end
							if reward.Looks then state:ModifyStat("Looks", reward.Looks) end
						end
						if reward and reward.Fame then
							state.Fame = math.min(100, (state.Fame or 0) + reward.Fame)
						end
						if reward and reward.Money then
							state.Money = (state.Money or 0) + reward.Money
						end
						
						-- Set achievement flags
						state.Flags.opportunity_success = true
						state.Flags.early_achiever = true
						state.Flags[oppType .. "_path_started"] = true
						
						-- CRITICAL: Set all the career-enabling flags from successReward
						local flagsSet = {}
						if reward and reward.flagsToSet then
							for _, flagName in ipairs(reward.flagsToSet) do
								state.Flags[flagName] = true
								table.insert(flagsSet, flagName)
							end
						end

						-- Assign the starter job for this opportunity type
						if opp.starterJob and not state.CurrentJob then
							local job = opp.starterJob
							state.CurrentJob = {
								id = job.id,
								name = job.name,
								title = job.name,
								company = job.company,
								salary = job.salary,
								category = job.category,
								difficulty = job.difficulty or 1,
							}
							state.CareerInfo = state.CareerInfo or {}
							state.CareerInfo.performance = 60
							state.CareerInfo.promotionProgress = 0
							state.CareerInfo.yearsAtJob = 0
							state.CareerInfo.raises = 0
							state.CareerInfo.promotions = 0
							state.Career = state.Career or {}
							state.Career.track = job.category
							state.Flags.employed = true
							state.Flags.has_job = true
							state.Flags.unemployed = nil
							state.Flags.just_hired = true
							print("[StoryArc] 💼 Assigned starter job:", job.name, "| Salary:", job.salary)
						end
						
						print("[StoryArc] ✅ SUCCESS! Type:", oppType, "| Money:", bonusMoney, "| Flags:", table.concat(flagsSet, ", "))
						
						if state.AddFeed then
							local jobMsg = ""
							if opp.starterJob and state.CurrentJob and state.CurrentJob.id == opp.starterJob.id then
								jobMsg = string.format(" You landed a job as %s!", opp.starterJob.name)
							end
							state:AddFeed(string.format("%s 🎊 YOU DID IT! $%d bonus! Your %s journey begins!%s", opp.emoji, bonusMoney, oppType:upper(), jobMsg))
						end
					else
						-- FAILURE - but still learned something valuable
						state.Flags.opportunity_failed = true
						state.Flags.learned_from_failure = true
						state.Flags.resilient = true
						
						if state.ModifyStat then
							state:ModifyStat("Happiness", -15)
							state:ModifyStat("Smarts", 3) -- Learning from failure
						end
						
						print("[StoryArc] ❌ FAILED but gained resilience | Type:", oppType)
						
						if state.AddFeed then
							state:AddFeed(string.format("%s 😔 You didn't make it... But you gained resilience and wisdom.", opp.emoji))
						end
					end
					
					-- CRITICAL: Safely clear arc
					if state.PendingStoryArcs then
						state.PendingStoryArcs["life_opportunity"] = nil
					end
					state.Flags.life_opportunity_completed = true
				end,
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- STORY ARC 1: PROMOTION JOURNEY (Young Adult → Adult)
	-- Starts when player has been at job 3+ years
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "promotion_journey_start",
		emoji = "📈",
		title = "Career Crossroads",
		text = function(state)
			local years = state.CareerInfo and state.CareerInfo.yearsAtJob or 2
			return string.format("Your boss pulls you aside after a meeting. 'You've been here %d years now. I want to talk about your future.' They mention a senior position opening up, but there's competition...", years)
		end,
		question = "How do you respond?",
		category = "career",
		weight = 18,
		minAge = 22, maxAge = 45, -- Young adult to adult ONLY
		baseChance = 0.55,
		oneTime = true,
		storyArcId = "promotion_journey",
		storyArcStep = 1,
		storyArcTotal = 3,
		blockedByFlags = { 
			in_prison = true, 
			promotion_journey_started = true,
			retired = true,
		},
		-- CRITICAL FIX: Check CareerInfo.yearsAtJob, not Flags.years_at_current_job!
		-- Bug: The old check looked at a flag that was never set
		eligibility = function(state)
			if not state.CurrentJob then return false, "Need a job" end
			-- FIXED: Use actual job tenure from CareerInfo
			local yearsAtJob = state.CareerInfo and state.CareerInfo.yearsAtJob or 0
			return yearsAtJob >= 2, "Need 2+ years at current job" -- REDUCED from 3 to 2
		end,
		
		choices = {
			{
				text = "📊 Express strong interest - I've been working toward this!",
				effects = { Happiness = 10 },
				setFlags = { 
					promotion_journey_started = true,
					promotion_ambitious = true,
				},
				feedText = "You told your boss you're ready. The promotion race begins...",
				onResolve = function(state)
					-- Schedule the next step for next year
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["promotion_journey"] = {
						eventId = "promotion_journey_challenge",
						targetAge = (state.Age or 0) + 1,
					}
					state.Flags = state.Flags or {}
					state.Flags.pending_promotion_journey = true
					if state.AddFeed then
						state:AddFeed("📈 Your boss noted your ambition. Performance review in 1 year...")
					end
				end,
			},
			{
				text = "😌 Play it cool - see where it goes",
				effects = { Happiness = 3 },
				setFlags = { promotion_journey_started = true },
				feedText = "You expressed cautious interest. Let's see what happens...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["promotion_journey"] = {
						eventId = "promotion_journey_challenge",
						targetAge = (state.Age or 0) + 1,
					}
					state.Flags = state.Flags or {}
					state.Flags.pending_promotion_journey = true
				end,
			},
			{
				text = "🙅 Not interested - I like where I am",
				effects = { Happiness = 5 },
				feedText = "You're content with your position. Sometimes stability is good.",
			},
		},
	},
	
	{
		id = "promotion_journey_challenge",
		emoji = "⚔️",
		title = "The Promotion Competition",
		text = function(state)
			local jobName = state.CurrentJob and state.CurrentJob.name or "your company"
			return "It's been a year since your boss mentioned the promotion. Now the decision is coming up. Your main competitor has been working overtime and sucking up to management. You need to prove yourself."
		end,
		question = "How do you handle the competition?",
		category = "career",
		weight = 15,
		minAge = 23, maxAge = 46,
		baseChance = 0.9, -- High chance since it's scheduled
		oneTime = true,
		storyArcId = "promotion_journey",
		storyArcStep = 2,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true, retired = true },
		requiresFlags = { promotion_journey_started = true },
		-- CRITICAL: This event ONLY fires from PendingStoryArcs injection!
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["promotion_journey"] then return false end
			return state.PendingStoryArcs["promotion_journey"].eventId == "promotion_journey_challenge"
		end,
		
		choices = {
			{
				text = "🏆 Go all out - work weekends, deliver results!",
				effects = { Health = -5, Happiness = -3 },
				setFlags = { promotion_worked_hard = true },
				feedText = "You poured everything into work...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["promotion_journey"] = {
						eventId = "promotion_journey_result",
						targetAge = (state.Age or 0) + 1,
					}
					if state.AddFeed then
						state:AddFeed("📊 You've given it your all. Decision coming next year...")
					end
				end,
			},
			{
				text = "🤝 Build alliances with coworkers",
				effects = { Happiness = 5 },
				setFlags = { promotion_networked = true },
				feedText = "You focused on relationships over raw output...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["promotion_journey"] = {
						eventId = "promotion_journey_result",
						targetAge = (state.Age or 0) + 1,
					}
				end,
			},
			{
				text = "🎭 Sabotage the competition (risky!)",
				effects = { Happiness = -5 },
				setFlags = { promotion_sabotage = true },
				feedText = "You played dirty... hope it doesn't backfire.",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["promotion_journey"] = {
						eventId = "promotion_journey_result",
						targetAge = (state.Age or 0) + 1,
					}
				end,
			},
		},
	},
	
	{
		id = "promotion_journey_result",
		emoji = "🎊",
		title = "The Decision",
		text = function(state)
			local flags = state.Flags or {}
			if flags.promotion_worked_hard then
				return "Your boss calls you into their office. 'We noticed your incredible work ethic this past year. The late nights, the results...' They pause dramatically."
			elseif flags.promotion_sabotage then
				return "Your boss calls you into their office. There's a strange tension in the air. 'We need to talk about some... concerning reports.'"
			else
				return "Your boss calls you into their office with a folder in hand. 'The promotion committee has made their decision.'"
			end
		end,
		question = "What's the verdict?",
		category = "career",
		weight = 15,
		minAge = 24, maxAge = 47,
		baseChance = 0.9,
		oneTime = true,
		storyArcId = "promotion_journey",
		storyArcStep = 3,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true, retired = true },
		requiresFlags = { promotion_journey_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["promotion_journey"] then return false end
			return state.PendingStoryArcs["promotion_journey"].eventId == "promotion_journey_result"
		end,
		
		choices = {
			{
				text = "😰 Brace yourself for the news...",
				effects = {},
				feedText = "The moment of truth...",
				onResolve = function(state)
					local flags = state.Flags or {}
					local roll = RANDOM:NextNumber()
					local successChance = 0.5
					
					-- Modify chance based on approach
					if flags.promotion_worked_hard then
						successChance = 0.75
					elseif flags.promotion_networked then
						successChance = 0.65
					elseif flags.promotion_sabotage then
						successChance = 0.35 -- High risk of being caught
					end
					
					if roll < successChance then
						-- SUCCESS!
						if state.ModifyStat then 
							state:ModifyStat("Happiness", 25)
						end
						state.Money = (state.Money or 0) + 5000
						state.Flags.got_promotion = true
						state.Flags.career_advancement = true
						if state.AddFeed then
							state:AddFeed("🎊 YOU GOT THE PROMOTION! Your hard work paid off! +$5,000 raise!")
						end
					else
						-- Failed
						if flags.promotion_sabotage then
							if state.ModifyStat then state:ModifyStat("Happiness", -20) end
							state.Flags.caught_sabotaging = true
							if state.AddFeed then
								state:AddFeed("😱 They found evidence of your sabotage! You're on thin ice...")
							end
						else
							if state.ModifyStat then state:ModifyStat("Happiness", -10) end
							if state.AddFeed then
								state:AddFeed("😔 They gave the promotion to someone else. Keep trying!")
							end
						end
					end
					
					-- Clear arc data (safely)
					if state.PendingStoryArcs then
						state.PendingStoryArcs["promotion_journey"] = nil
					end
					state.Flags.pending_promotion_journey = nil
				end,
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- STORY ARC 2: LOVE STORY (Young Adult)
	-- Starts when player meets someone special
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "love_story_start",
		emoji = "💕",
		title = "A Special Connection",
		text = "At a friend's party, you lock eyes with someone across the room. Something feels different about this moment. They smile at you...",
		question = "Do you approach them?",
		category = "relationships",
		weight = 16,
		minAge = 18, maxAge = 35,
		baseChance = 0.5,
		oneTime = true,
		storyArcId = "love_story",
		storyArcStep = 1,
		storyArcTotal = 4,
		blockedByFlags = { 
			in_prison = true, 
			love_story_started = true,
			married = true,
			engaged = true,
		},
		
		choices = {
			{
				text = "💫 Walk over and introduce yourself",
				effects = { Happiness = 10 },
				setFlags = { 
					love_story_started = true,
					love_interest_met = true,
				},
				feedText = "You hit it off immediately! You exchanged numbers...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["love_story"] = {
						eventId = "love_story_dating",
						targetAge = (state.Age or 0) + 1,
					}
					state.Flags = state.Flags or {}
					state.Flags.pending_love_story = true
					if state.AddFeed then
						state:AddFeed("💕 This could be the start of something special...")
					end
				end,
			},
			{
				text = "😳 Too nervous - just smile back",
				effects = { Happiness = -3 },
				feedText = "The moment passed. You wonder what could have been...",
			},
			{
				text = "🎭 Send a friend to get their number",
				effects = { Happiness = 5 },
				setFlags = { love_story_started = true },
				feedText = "Your friend came through! You'll text them later...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["love_story"] = {
						eventId = "love_story_dating",
						targetAge = (state.Age or 0) + 1,
					}
					state.Flags = state.Flags or {}
					state.Flags.pending_love_story = true
				end,
			},
		},
	},
	
	{
		id = "love_story_dating",
		emoji = "💑",
		title = "A Year of Dating",
		text = "It's been a year since you met. You've been on countless dates, shared secrets, and grown closer. Today is your anniversary...",
		question = "Where is this relationship going?",
		category = "relationships",
		weight = 15,
		minAge = 19, maxAge = 36,
		baseChance = 0.9,
		oneTime = true,
		storyArcId = "love_story",
		storyArcStep = 2,
		storyArcTotal = 4,
		blockedByFlags = { in_prison = true, married = true },
		requiresFlags = { love_story_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["love_story"] then return false end
			return state.PendingStoryArcs["love_story"].eventId == "love_story_dating"
		end,
		
		choices = {
			{
				text = "💍 Think about proposing next year...",
				effects = { Happiness = 15 },
				setFlags = { considering_proposal = true },
				feedText = "You're falling deeper in love...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["love_story"] = {
						eventId = "love_story_proposal",
						targetAge = (state.Age or 0) + 1,
					}
					if state.AddFeed then
						state:AddFeed("💕 This might be the one... time to start ring shopping?")
					end
				end,
			},
			{
				text = "😊 Take it slow - enjoying the moment",
				effects = { Happiness = 10 },
				feedText = "You're happy with how things are going...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["love_story"] = {
						eventId = "love_story_proposal",
						targetAge = (state.Age or 0) + 2, -- Takes longer
					}
				end,
			},
			{
				text = "💔 Something's not right... break up",
				effects = { Happiness = -15 },
				clearFlags = { love_story_started = true, love_interest_met = true },
				feedText = "You ended things. It wasn't meant to be.",
				onResolve = function(state)
					if state.PendingStoryArcs then
						state.PendingStoryArcs["love_story"] = nil
					end
				end,
			},
		},
	},
	
	{
		id = "love_story_proposal",
		emoji = "💍",
		title = "The Big Question",
		text = function(state)
			if state.Flags and state.Flags.considering_proposal then
				return "You've been planning this for months. The ring is in your pocket. Your heart is racing. Tonight is the night."
			else
				return "After years together, you find them acting strange. They ask you to meet them at 'your spot' tonight."
			end
		end,
		question = "The moment arrives...",
		category = "relationships",
		weight = 15,
		minAge = 20, maxAge = 40,
		baseChance = 0.9,
		oneTime = true,
		storyArcId = "love_story",
		storyArcStep = 3,
		storyArcTotal = 4,
		blockedByFlags = { in_prison = true, married = true },
		requiresFlags = { love_story_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["love_story"] then return false end
			return state.PendingStoryArcs["love_story"].eventId == "love_story_proposal"
		end,
		
		choices = {
			{
				text = "💍 Propose with everything you've got!",
				effects = { Happiness = 25, Money = -2000 },
				setFlags = { engaged = true, proposed = true },
				feedText = "They said YES! You're engaged!",
				eligibility = function(state) 
					return (state.Money or 0) >= 2000, "💸 Need $2,000 for ring" 
				end,
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["love_story"] = {
						eventId = "love_story_wedding",
						targetAge = (state.Age or 0) + 1,
					}
					if state.AddFeed then
						state:AddFeed("💍 YOU'RE ENGAGED! Wedding planning begins...")
					end
				end,
			},
			{
				text = "😰 Get cold feet - not ready yet",
				effects = { Happiness = -10 },
				feedText = "You couldn't go through with it...",
				onResolve = function(state)
					if RANDOM:NextNumber() < 0.3 then
						-- They break up with you
						if state.PendingStoryArcs then
							state.PendingStoryArcs["love_story"] = nil
						end
						state.Flags.love_story_started = nil
						if state.AddFeed then
							state:AddFeed("💔 They sensed your hesitation. The relationship ended...")
						end
					else
						state.PendingStoryArcs["love_story"] = {
							eventId = "love_story_proposal",
							targetAge = (state.Age or 0) + 1,
						}
					end
				end,
			},
		},
	},
	
	{
		id = "love_story_wedding",
		emoji = "👰",
		title = "Wedding Day",
		text = "It's your wedding day. Friends and family have gathered. Music plays. Your partner walks down the aisle, looking more beautiful than ever...",
		question = "This is it. The moment you've been waiting for.",
		category = "relationships",
		weight = 15,
		minAge = 21, maxAge = 45,
		baseChance = 0.95,
		oneTime = true,
		storyArcId = "love_story",
		storyArcStep = 4,
		storyArcTotal = 4,
		blockedByFlags = { in_prison = true, married = true },
		requiresFlags = { engaged = true, love_story_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["love_story"] then return false end
			return state.PendingStoryArcs["love_story"].eventId == "love_story_wedding"
		end,
		
		choices = {
			{
				text = "👰 Say 'I do' with tears of joy!",
				effects = { Happiness = 40, Money = -5000 },
				setFlags = { married = true, wedding_completed = true },
				clearFlags = { engaged = true },
				feedText = "You're MARRIED! The happiest day of your life!",
				eligibility = function(state) 
					return (state.Money or 0) >= 5000, "💸 Need $5,000 for wedding" 
				end,
				onResolve = function(state)
					-- Clear arc (safely)
					if state.PendingStoryArcs then
						state.PendingStoryArcs["love_story"] = nil
					end
					state.Flags = state.Flags or {}
					state.Flags.love_story_completed = true
					if state.AddFeed then
						state:AddFeed("👰💒 MARRIED! Your love story has a happy chapter!")
					end
				end,
			},
			{
				text = "😰 Run away - this is a mistake!",
				effects = { Happiness = -30 },
				clearFlags = { engaged = true, love_story_started = true },
				feedText = "You left them at the altar...",
				onResolve = function(state)
					if state.PendingStoryArcs then
						state.PendingStoryArcs["love_story"] = nil
					end
					state.Flags.runaway_wedding = true
					if state.AddFeed then
						state:AddFeed("💔 You ran away from your own wedding. What have you done?")
					end
				end,
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- STORY ARC 3: INVESTMENT OPPORTUNITY (Adult)
	-- Quick 2-step arc with high stakes
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "investment_start",
		emoji = "💰",
		title = "An Investment Opportunity",
		text = "A friend approaches you with an investment opportunity. 'This startup is going to be HUGE. My cousin works there. If you invest now, you could triple your money in a year.'",
		question = "How much do you invest?",
		category = "finance",
		weight = 12,
		minAge = 25, maxAge = 55,
		baseChance = 0.45,
		oneTime = true,
		storyArcId = "investment_opportunity",
		storyArcStep = 1,
		storyArcTotal = 2,
		blockedByFlags = { in_prison = true, investment_started = true },
		eligibility = function(state)
			return (state.Money or 0) >= 1000, "Need at least $1,000"
		end,
		
		choices = {
			{
				text = "💸 Go big - invest $10,000!",
				effects = { Money = -10000, Happiness = -5 },
				setFlags = { 
					investment_started = true,
					investment_amount = 10000,
				},
				feedText = "You invested $10,000. High risk, high reward...",
				eligibility = function(state) 
					return (state.Money or 0) >= 10000, "💸 Need $10,000" 
				end,
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["investment_opportunity"] = {
						eventId = "investment_result",
						targetAge = (state.Age or 0) + 1,
					}
					state.Flags = state.Flags or {}
					state.Flags.investment_amount = 10000
					if state.AddFeed then
						state:AddFeed("📈 Your money is on the line. Results in 1 year...")
					end
				end,
			},
			{
				text = "💵 Play it safe - invest $2,000",
				effects = { Money = -2000 },
				setFlags = { investment_started = true },
				feedText = "You invested modestly. Smart.",
				eligibility = function(state) 
					return (state.Money or 0) >= 2000, "💸 Need $2,000" 
				end,
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["investment_opportunity"] = {
						eventId = "investment_result",
						targetAge = (state.Age or 0) + 1,
					}
					state.Flags = state.Flags or {}
					state.Flags.investment_amount = 2000
				end,
			},
			{
				text = "🙅 Pass - sounds too risky",
				effects = { Happiness = 2 },
				feedText = "You played it safe. Can't lose what you don't bet.",
			},
		},
	},
	
	{
		id = "investment_result",
		emoji = "📊",
		title = "Investment Results",
		text = function(state)
			local amount = state.Flags and state.Flags.investment_amount or 2000
			return string.format("A year has passed since your $%d investment. Your friend calls with news about the startup...", amount)
		end,
		question = "The moment of truth...",
		category = "finance",
		weight = 15,
		minAge = 26, maxAge = 56,
		baseChance = 0.95,
		oneTime = true,
		storyArcId = "investment_opportunity",
		storyArcStep = 2,
		storyArcTotal = 2,
		blockedByFlags = { in_prison = true },
		requiresFlags = { investment_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["investment_opportunity"] then return false end
			return state.PendingStoryArcs["investment_opportunity"].eventId == "investment_result"
		end,
		
		choices = {
			{
				text = "📞 Answer the call...",
				effects = {},
				feedText = "Here we go...",
				onResolve = function(state)
					local amount = state.Flags and state.Flags.investment_amount or 2000
					local roll = RANDOM:NextNumber()
					
					if roll < 0.30 then
						-- JACKPOT! 5x return
						local winnings = amount * 5
						state.Money = (state.Money or 0) + winnings
						if state.ModifyStat then state:ModifyStat("Happiness", 30) end
						if state.AddFeed then
							state:AddFeed(string.format("🎉 JACKPOT! The startup was acquired! You got $%d!", winnings))
						end
					elseif roll < 0.60 then
						-- Good return - 2x
						local winnings = amount * 2
						state.Money = (state.Money or 0) + winnings
						if state.ModifyStat then state:ModifyStat("Happiness", 15) end
						if state.AddFeed then
							state:AddFeed(string.format("📈 Nice! The startup is doing well. You got $%d back!", winnings))
						end
					elseif roll < 0.80 then
						-- Break even
						state.Money = (state.Money or 0) + amount
						if state.ModifyStat then state:ModifyStat("Happiness", 2) end
						if state.AddFeed then
							state:AddFeed(string.format("😐 The startup sold. You got your $%d back.", amount))
						end
					else
						-- Lost it all
						if state.ModifyStat then state:ModifyStat("Happiness", -20) end
						if state.AddFeed then
							state:AddFeed(string.format("💸 The startup went bankrupt. You lost $%d...", amount))
						end
					end
					
					-- Clear arc (safely)
					if state.PendingStoryArcs then
						state.PendingStoryArcs["investment_opportunity"] = nil
					end
					state.Flags.investment_started = nil
					state.Flags.investment_amount = nil
				end,
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- STORY ARC 4: HEALTH JOURNEY (Midlife)
	-- Diagnosis → Treatment → Recovery
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	{
		id = "health_journey_start",
		emoji = "🏥",
		title = "A Concerning Diagnosis",
		text = "You went for your annual checkup and the doctor looks concerned. 'Your test results show some issues. Nothing immediately life-threatening, but we need to make changes and monitor this closely.'",
		question = "How do you react to this news?",
		category = "health",
		weight = 14,
		minAge = 45, maxAge = 65, -- Midlife to senior
		baseChance = 0.4,
		oneTime = true,
		storyArcId = "health_journey",
		storyArcStep = 1,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true, health_journey_started = true },
		
		choices = {
			{
				text = "💪 Take it seriously - commit to changes",
				effects = { Happiness = -5 },
				setFlags = { 
					health_journey_started = true,
					health_committed = true,
				},
				feedText = "You promised yourself to prioritize your health...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["health_journey"] = {
						eventId = "health_journey_progress",
						targetAge = (state.Age or 0) + 1,
					}
					if state.AddFeed then
						state:AddFeed("🏥 Health journey started. Follow-up in 1 year...")
					end
				end,
			},
			{
				text = "😰 Panic and stress about it",
				effects = { Happiness = -15, Health = -5 },
				setFlags = { health_journey_started = true },
				feedText = "The stress isn't helping...",
				onResolve = function(state)
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["health_journey"] = {
						eventId = "health_journey_progress",
						targetAge = (state.Age or 0) + 1,
					}
				end,
			},
			{
				text = "🙈 Ignore it - probably nothing",
				effects = { Happiness = 5 },
				feedText = "You put it out of your mind...",
				onResolve = function(state)
					-- Bad choice - will have consequences later
					state.Flags = state.Flags or {}
					state.Flags.ignored_health_warning = true
				end,
			},
		},
	},
	
	{
		id = "health_journey_progress",
		emoji = "📋",
		title = "One Year Checkup",
		text = function(state)
			if state.Flags and state.Flags.health_committed then
				return "It's been a year of lifestyle changes. You've been eating better, exercising more. The doctor reviews your new test results..."
			else
				return "A year has passed. You haven't made many changes. The doctor reviews your follow-up test results with a furrowed brow..."
			end
		end,
		question = "What do the results show?",
		category = "health",
		weight = 15,
		minAge = 46, maxAge = 66,
		baseChance = 0.9,
		oneTime = true,
		storyArcId = "health_journey",
		storyArcStep = 2,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true },
		requiresFlags = { health_journey_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["health_journey"] then return false end
			return state.PendingStoryArcs["health_journey"].eventId == "health_journey_progress"
		end,
		
		choices = {
			{
				text = "📊 Review the results...",
				effects = {},
				feedText = "The doctor has the results...",
				onResolve = function(state)
					local committed = state.Flags and state.Flags.health_committed
					local roll = RANDOM:NextNumber()
					local goodChance = committed and 0.80 or 0.40
					
					if roll < goodChance then
						if state.ModifyStat then 
							state:ModifyStat("Health", 15) 
							state:ModifyStat("Happiness", 10)
						end
						state.Flags = state.Flags or {}
						state.Flags.health_improving = true
						if state.AddFeed then
							state:AddFeed("📈 Great news! Your numbers are improving!")
						end
					else
						if state.ModifyStat then 
							state:ModifyStat("Health", -10) 
							state:ModifyStat("Happiness", -10)
						end
						state.Flags = state.Flags or {}
						state.Flags.health_declining = true
						if state.AddFeed then
							state:AddFeed("📉 Bad news... things have gotten worse. Treatment needed.")
						end
					end
					
					state.PendingStoryArcs = state.PendingStoryArcs or {}
					state.PendingStoryArcs["health_journey"] = {
						eventId = "health_journey_conclusion",
						targetAge = (state.Age or 0) + 1,
					}
				end,
			},
		},
	},
	
	{
		id = "health_journey_conclusion",
		emoji = "🎗️",
		title = "Health Journey Conclusion",
		text = function(state)
			if state.Flags and state.Flags.health_improving then
				return "Two years of focus on your health. The doctor smiles as they review your final results. 'I have excellent news...'"
			else
				return "It's been a difficult two years. You're in the doctor's office again, hoping for good news..."
			end
		end,
		question = "The final verdict on your health journey...",
		category = "health",
		weight = 15,
		minAge = 47, maxAge = 67,
		baseChance = 0.95,
		oneTime = true,
		storyArcId = "health_journey",
		storyArcStep = 3,
		storyArcTotal = 3,
		blockedByFlags = { in_prison = true },
		requiresFlags = { health_journey_started = true },
		eligibility = function(state)
			if not state.PendingStoryArcs then return false end
			if not state.PendingStoryArcs["health_journey"] then return false end
			return state.PendingStoryArcs["health_journey"].eventId == "health_journey_conclusion"
		end,
		
		choices = {
			{
				text = "😊 Hear the final results",
				effects = {},
				feedText = "This is it...",
				onResolve = function(state)
					local improving = state.Flags and state.Flags.health_improving
					
					if improving then
						if state.ModifyStat then 
							state:ModifyStat("Health", 20) 
							state:ModifyStat("Happiness", 25)
						end
						if state.AddFeed then
							state:AddFeed("🎉 HEALTHY! Your dedication paid off. You've made a full recovery!")
						end
						state.Flags.health_victory = true
					else
						if state.ModifyStat then 
							state:ModifyStat("Health", 5) 
							state:ModifyStat("Happiness", 5)
						end
						if state.AddFeed then
							state:AddFeed("😌 Stable. It's not perfect, but you're managing. Keep at it.")
						end
					end
					
					-- Clear arc (safely)
					if state.PendingStoryArcs then
						state.PendingStoryArcs["health_journey"] = nil
					end
					state.Flags.health_journey_started = nil
					state.Flags.health_committed = nil
					state.Flags.health_improving = nil
					state.Flags.health_declining = nil
				end,
			},
		},
	},
}

return StoryArcEvents
