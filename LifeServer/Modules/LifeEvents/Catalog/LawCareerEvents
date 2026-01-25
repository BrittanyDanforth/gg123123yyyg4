--[[
	LawCareerEvents.lua
	AAA-quality BitLife-style career events for Legal profession paths.
	Randomized outcomes. Player choices affect probabilities, but outcomes are still uncertain.

	Covers:
	- Legal Assistant / Paralegal
	- Associate Attorney / Junior Lawyer
	- Attorney / Senior Lawyer
	- Prosecutor / District Attorney
	- Public Defender
	- Senior Partner / Managing Partner
	- Judge (Federal, Supreme Court)

	EXPECTED STATE API (supports both styles):
	- state:ModifyStat(statName, delta)   (optional)
	- state:AddFeed(text)                 (optional)
	- state.Flags table
	- state.Money number
	- state.CurrentJob { id, name, category, salary, company }

	Module shape:
	LawCareerEvents.events = { ... }
	return LawCareerEvents
]]

local LawCareerEvents = {}

-- ═══════════════════════════════════════════════════════════════════════════════
-- SAFE HELPERS (so events can't crash backend)
-- ═══════════════════════════════════════════════════════════════════════════════

local RANDOM = Random.new()

local function ensureFlags(state)
	state.Flags = state.Flags or {}
	return state.Flags
end

local function clamp(v, a, b)
	if v < a then return a end
	if v > b then return b end
	return v
end

local function getStatsTable(state)
	state.Stats = state.Stats or {}
	return state.Stats
end

local function addStat(state, key, delta)
	local stats = getStatsTable(state)
	local current = stats[key]
	if type(current) ~= "number" then
		current = state[key]
	end
	if type(current) ~= "number" then
		current = 50
	end
	local nextVal = clamp(current + delta, 0, 100)
	stats[key] = nextVal
	state[key] = nextVal
end

local function addMoney(state, amount)
	state.Money = (state.Money or 0) + amount
end

local function addFeed(state, msg)
	if not msg or msg == "" then return end
	if state.AddFeed then
		state:AddFeed(msg)
	else
		state.PendingFeed = state.PendingFeed and (state.PendingFeed .. " " .. msg) or msg
	end
end

local function modStatIfPossible(state, key, delta)
	if state.ModifyStat then
		state:ModifyStat(key, delta)
	else
		addStat(state, key, delta)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- JOB CATEGORY CHECKS
-- ═══════════════════════════════════════════════════════════════════════════════

local LAW_JOB_IDS = {
	legal_assistant = true,
	paralegal = true,
	associate_lawyer = true,
	lawyer = true,
	attorney = true,
	senior_partner = true,
	prosecutor = true,
	public_defender = true,
	judge = true,
	district_attorney = true,
}

local function isLawJob(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	if LAW_JOB_IDS[jobId] then return true end
	-- Also check category
	local cat = state.CurrentJob.category
	if cat == "law" or cat == "legal" then return true end
	return false
end

local function isJudge(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "judge"
end

local function isPartner(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "senior_partner" or jobId == "managing_partner"
end

local function isProsecutor(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "prosecutor" or jobId == "district_attorney"
end

local function isPublicDefender(state)
	if not state.CurrentJob then return false end
	local jobId = state.CurrentJob.id or state.CurrentJob
	return jobId == "public_defender"
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- EVENTS
-- ═══════════════════════════════════════════════════════════════════════════════

LawCareerEvents.events = {
	-- ══════════════════════════════════════════════════════════════════════════════
	-- DAILY LAW PRACTICE EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_case_assignment",
		emoji = "📋",
		title = "New Case Assignment",
		text = "A senior partner hands you a thick case file. 'This one's complicated,' they say. 'Client is paying top dollar. Don't mess it up.'",
		question = "How do you approach the case?",
		category = "career_law",
		weight = 8,
		minAge = 22,
		maxAge = 65,
		baseChance = 0.5,
		cooldown = 3,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Pull all-nighters to master every detail",
				effects = { Health = -5, Happiness = -3 },
				feedText = "You sacrificed sleep to prepare...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.75 then
						flags.law_reputation = (flags.law_reputation or 0) + 1
						addMoney(state, 15000)
						addFeed(state, "⚖️ Your thorough preparation paid off. The partners are impressed!")
						modStatIfPossible(state, "Happiness", 10)
					else
						addFeed(state, "😓 Despite your efforts, the case had unexpected complications.")
					end
				end,
			},
			{
				index = 2,
				text = "Delegate research to the paralegal team",
				effects = { Happiness = 2 },
				feedText = "You delegated the grunt work...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "✅ The team delivered excellent research. Case is going well.")
						flags.law_reputation = (flags.law_reputation or 0) + 1
					else
						addFeed(state, "😬 The paralegal missed something critical. The partner is not happy.")
						flags.law_reputation = (flags.law_reputation or 0) - 1
					end
				end,
			},
			{
				index = 3,
				text = "Ask for guidance from a mentor",
				effects = { Happiness = 3 },
				feedText = "You sought advice from an experienced colleague...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.law_mentor = true
					addFeed(state, "🎓 Your mentor provided invaluable insights. You feel more confident.")
				end,
			},
		},
	},
	
	{
		id = "law_courtroom_drama",
		emoji = "⚖️",
		title = "Courtroom Showdown",
		text = "You're in the middle of a crucial cross-examination. The witness is being evasive. The jury is watching closely.",
		question = "What's your strategy?",
		category = "career_law",
		weight = 9,
		minAge = 24,
		maxAge = 65,
		baseChance = 0.45,
		cooldown = 4,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Press aggressively on the inconsistencies",
				effects = { Happiness = 5 },
				feedText = "You went for the jugular...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.6 then
						flags.courtroom_wins = (flags.courtroom_wins or 0) + 1
						addMoney(state, 25000)
						addFeed(state, "🎯 The witness cracked under pressure! The jury is clearly swayed.")
						modStatIfPossible(state, "Happiness", 15)
					elseif roll < 0.85 then
						addFeed(state, "😐 The witness held firm. The jury seems neutral.")
					else
						addFeed(state, "😞 The judge admonished you for being too aggressive. Not a good look.")
						modStatIfPossible(state, "Happiness", -5)
					end
				end,
			},
			{
				index = 2,
				text = "Use a calm, methodical approach",
				effects = { Happiness = 2 },
				feedText = "You stayed composed and professional...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.7 then
						flags.courtroom_wins = (flags.courtroom_wins or 0) + 1
						addFeed(state, "✅ Your steady approach earned the jury's trust.")
						addMoney(state, 20000)
					else
						addFeed(state, "📊 Solid performance, but no dramatic breakthrough.")
					end
				end,
			},
			{
				index = 3,
				text = "Introduce surprise evidence",
				effects = { Happiness = 8 },
				feedText = "You pulled out your ace...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						flags.courtroom_wins = (flags.courtroom_wins or 0) + 2
						flags.law_reputation = (flags.law_reputation or 0) + 2
						addMoney(state, 50000)
						addFeed(state, "💥 BOMBSHELL! The courtroom gasped. Case effectively won!")
						modStatIfPossible(state, "Happiness", 20)
					else
						addFeed(state, "⚠️ Opposing counsel objected. Judge ruled the evidence inadmissible.")
						modStatIfPossible(state, "Happiness", -8)
					end
				end,
			},
		},
	},
	
	{
		id = "law_billable_hours",
		emoji = "⏰",
		title = "Billable Hours Crunch",
		text = "It's the end of the quarter. You're 200 hours short of your billable target. Partners are watching the numbers closely.",
		question = "How do you handle this?",
		category = "career_law",
		weight = 7,
		minAge = 22,
		maxAge = 55,
		baseChance = 0.4,
		cooldown = 5,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Work brutal hours to hit the target",
				effects = { Health = -10, Happiness = -8 },
				feedText = "You pushed yourself to the limit...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.billable_target_met = true
					addMoney(state, 35000)
					addFeed(state, "💪 You hit your target. The partners are satisfied, but you're exhausted.")
				end,
			},
			{
				index = 2,
				text = "Pad the hours slightly (ethically questionable)",
				effects = { Happiness = -3 },
				feedText = "You inflated some time entries...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.8 then
						flags.billable_target_met = true
						addMoney(state, 30000)
						addFeed(state, "📝 Nobody noticed. Target hit. But your conscience bothers you...")
						flags.ethics_violation = (flags.ethics_violation or 0) + 1
					else
						addFeed(state, "🚨 A client questioned the bill. Internal review launched!")
						flags.law_reputation = (flags.law_reputation or 0) - 3
						modStatIfPossible(state, "Happiness", -15)
					end
				end,
			},
			{
				index = 3,
				text = "Be honest and accept the consequences",
				effects = { Happiness = 5 },
				feedText = "You owned up to the shortfall...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.4 then
						addFeed(state, "👍 The partners appreciated your honesty. 'Next quarter, step it up.'")
					else
						addFeed(state, "😔 Your year-end bonus was reduced significantly.")
						addMoney(state, -15000)
					end
				end,
			},
		},
	},
	
	{
		id = "law_client_conflict",
		emoji = "😤",
		title = "Difficult Client",
		text = "Your biggest client is demanding you take an ethically dubious approach to their case. They're threatening to take their business elsewhere.",
		question = "What do you do?",
		category = "career_law",
		weight = 8,
		minAge = 25,
		maxAge = 65,
		baseChance = 0.35,
		cooldown = 5,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Stand firm on ethics - refuse",
				effects = { Happiness = 8 },
				feedText = "You refused to compromise your integrity...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.3 then
						addFeed(state, "🤝 The client backed down and respected your position!")
						flags.law_reputation = (flags.law_reputation or 0) + 2
					elseif roll < 0.7 then
						addFeed(state, "👋 The client left for another firm. The partners are not happy.")
						flags.law_reputation = (flags.law_reputation or 0) - 1
					else
						addFeed(state, "😊 Word spread about your integrity. New ethical clients are calling!")
						flags.law_reputation = (flags.law_reputation or 0) + 3
						addMoney(state, 20000)
					end
				end,
			},
			{
				index = 2,
				text = "Find a creative legal workaround",
				effects = { Happiness = 3 },
				feedText = "You found a gray area solution...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						addMoney(state, 40000)
						addFeed(state, "💡 Your creative approach satisfied the client within legal bounds.")
					else
						addFeed(state, "⚠️ The bar association received an anonymous complaint about your tactics...")
						flags.ethics_violation = (flags.ethics_violation or 0) + 1
					end
				end,
			},
			{
				index = 3,
				text = "Do what they want (compromise ethics)",
				effects = { Happiness = -5 },
				feedText = "You gave in to the pressure...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					addMoney(state, 75000)
					flags.ethics_violation = (flags.ethics_violation or 0) + 2
					if RANDOM:NextNumber() < 0.3 then
						addFeed(state, "🚨 The opposing counsel reported you to the state bar!")
						flags.bar_complaint = true
						modStatIfPossible(state, "Happiness", -20)
					else
						addFeed(state, "💰 The client is happy. You got a big bonus. But at what cost?")
					end
				end,
			},
		},
	},
	
	{
		id = "law_pro_bono",
		emoji = "❤️",
		title = "Pro Bono Opportunity",
		text = "A nonprofit asks you to represent a family facing wrongful eviction. They can't pay, and it'll eat into your billable hours.",
		question = "Do you take the case?",
		category = "career_law",
		weight = 6,
		minAge = 24,
		maxAge = 65,
		baseChance = 0.3,
		cooldown = 6,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Take the case - it's the right thing to do",
				effects = { Happiness = 10 },
				feedText = "You agreed to help...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.pro_bono_cases = (flags.pro_bono_cases or 0) + 1
					if RANDOM:NextNumber() < 0.7 then
						addFeed(state, "🏠 You won! The family gets to keep their home. You feel great.")
						flags.law_reputation = (flags.law_reputation or 0) + 2
						modStatIfPossible(state, "Happiness", 15)
					else
						addFeed(state, "😔 Despite your efforts, the eviction stood. But the family appreciated your help.")
						modStatIfPossible(state, "Happiness", 5)
					end
				end,
			},
			{
				index = 2,
				text = "Decline - you can't afford the time",
				effects = { Happiness = -3 },
				feedText = "You reluctantly declined...",
				onResolve = function(state)
					addFeed(state, "📊 You hit your billable target, but the family lost their case with a lesser attorney.")
					addMoney(state, 10000)
				end,
			},
			{
				index = 3,
				text = "Refer them to a legal aid organization",
				effects = { Happiness = 3 },
				feedText = "You connected them with help...",
				onResolve = function(state)
					addFeed(state, "🤝 The legal aid society took the case. You feel okay about your choice.")
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- CAREER ADVANCEMENT EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_partnership_offer",
		emoji = "🎯",
		title = "Partnership Track",
		text = "After years of hard work, you're being considered for partner. The final interview is with the senior partners.",
		question = "How do you approach this meeting?",
		category = "career_law",
		weight = 10,
		minAge = 30,
		maxAge = 55,
		baseChance = 0.25,
		cooldown = 8,
		eligibility = function(state)
			if not isLawJob(state) then return false end
			-- Must have some reputation built up
			local flags = ensureFlags(state)
			return (flags.law_reputation or 0) >= 2
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Highlight your rainmaking abilities",
				effects = { Happiness = 5 },
				feedText = "You emphasized your client development...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						flags.made_partner = true
						addMoney(state, 150000)
						addFeed(state, "🎉 CONGRATULATIONS! You made partner! Your name goes on the door!")
						modStatIfPossible(state, "Happiness", 25)
					else
						addFeed(state, "😞 'We need to see more client origination. Maybe next year.'")
					end
				end,
			},
			{
				index = 2,
				text = "Emphasize your trial record",
				effects = { Happiness = 5 },
				feedText = "You focused on your courtroom wins...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local wins = flags.courtroom_wins or 0
					if wins >= 2 and RANDOM:NextNumber() < 0.7 then
						flags.made_partner = true
						addMoney(state, 150000)
						addFeed(state, "🏆 Your winning record impressed them! Welcome to the partnership!")
						modStatIfPossible(state, "Happiness", 25)
					else
						addFeed(state, "📊 'Impressive, but we need partners who bring in business too.'")
					end
				end,
			},
			{
				index = 3,
				text = "Show your leadership and mentoring",
				effects = { Happiness = 3 },
				feedText = "You highlighted how you've grown the team...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						flags.made_partner = true
						addMoney(state, 120000)
						addFeed(state, "👔 They value your leadership! You're now a partner with an equity stake.")
						modStatIfPossible(state, "Happiness", 20)
					else
						addFeed(state, "🤔 'Leadership is great, but we need revenue generators.'")
					end
				end,
			},
		},
	},
	
	{
		id = "law_judgeship_offer",
		emoji = "👨‍⚖️",
		title = "Judicial Nomination",
		text = "After a distinguished career, you've been approached about a federal judgeship. It means leaving private practice forever.",
		question = "Do you accept the nomination?",
		category = "career_law",
		weight = 9,
		minAge = 45,
		maxAge = 70,
		baseChance = 0.15,
		cooldown = 10,
		eligibility = function(state)
			if not isLawJob(state) then return false end
			local flags = ensureFlags(state)
			return (flags.law_reputation or 0) >= 5 and (flags.ethics_violation or 0) < 2
		end,
		blockedByFlags = { in_prison = true, bar_complaint = true },
		
		choices = {
			{
				index = 1,
				text = "Accept - serve the bench with honor",
				effects = { Happiness = 20 },
				feedText = "You accepted the nomination...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.8 then
						flags.became_judge = true
						flags.lifetime_appointment = true
						addFeed(state, "⚖️ After a grueling confirmation process, you're now a FEDERAL JUDGE!")
						modStatIfPossible(state, "Happiness", 30)
						-- Note: Salary goes down but it's lifetime appointment
						addMoney(state, -50000) -- Lower salary than private practice
					else
						addFeed(state, "😞 The Senate confirmation failed due to political opposition.")
						modStatIfPossible(state, "Happiness", -10)
					end
				end,
			},
			{
				index = 2,
				text = "Decline - the money is too good in private practice",
				effects = { Happiness = 2 },
				feedText = "You declined the nomination...",
				onResolve = function(state)
					addMoney(state, 100000)
					addFeed(state, "💰 You're making partner-level money. No regrets... mostly.")
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- PROSECUTOR SPECIFIC EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_prosecutor_plea_deal",
		emoji = "🤝",
		title = "Plea Deal Pressure",
		text = "You're prosecuting a major case. The defendant's lawyer is offering a plea deal. Your boss wants convictions, but justice might require flexibility.",
		question = "What do you do?",
		category = "career_law",
		weight = 8,
		minAge = 26,
		maxAge = 65,
		baseChance = 0.4,
		cooldown = 4,
		eligibility = isProsecutor,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Reject the deal - go to trial",
				effects = { Happiness = 5 },
				feedText = "You decided to take it to trial...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						flags.trial_wins = (flags.trial_wins or 0) + 1
						addFeed(state, "🏆 GUILTY! The jury convicted. Your conviction rate soars!")
						modStatIfPossible(state, "Happiness", 15)
					else
						addFeed(state, "😞 NOT GUILTY. The defendant walked. Your boss is furious.")
						modStatIfPossible(state, "Happiness", -10)
					end
				end,
			},
			{
				index = 2,
				text = "Accept a reasonable plea",
				effects = { Happiness = 3 },
				feedText = "You negotiated a fair plea deal...",
				onResolve = function(state)
					addFeed(state, "📝 The defendant pled to lesser charges. Justice served efficiently.")
					modStatIfPossible(state, "Happiness", 5)
				end,
			},
			{
				index = 3,
				text = "Investigate further - something feels off",
				effects = { Happiness = 2 },
				feedText = "You dug deeper into the case...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.3 then
						addFeed(state, "🔍 You uncovered evidence of the defendant's INNOCENCE! Case dismissed.")
						flags.exoneration = true
						flags.law_reputation = (flags.law_reputation or 0) + 3
						modStatIfPossible(state, "Happiness", 20)
					else
						addFeed(state, "📊 Investigation confirmed the case is solid. Proceeding to trial.")
					end
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- PUBLIC DEFENDER EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_public_defender_overload",
		emoji = "📚",
		title = "Crushing Caseload",
		text = "You have 150 open cases. A new client insists they're innocent, but you barely have time to review the file before their hearing.",
		question = "What do you do?",
		category = "career_law",
		weight = 8,
		minAge = 24,
		maxAge = 65,
		baseChance = 0.5,
		cooldown = 3,
		eligibility = isPublicDefender,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Stay up all night to properly review the case",
				effects = { Health = -8, Happiness = -5 },
				feedText = "You sacrificed your health for justice...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						addFeed(state, "🔍 You found a crucial flaw in the prosecution's case! Client released!")
						flags.innocent_freed = (flags.innocent_freed or 0) + 1
						modStatIfPossible(state, "Happiness", 20)
					else
						addFeed(state, "😔 Despite your efforts, the evidence was too strong. But you did your best.")
						modStatIfPossible(state, "Happiness", 5)
					end
				end,
			},
			{
				index = 2,
				text = "Do what you can in the time available",
				effects = { Happiness = -3 },
				feedText = "You did your best with limited time...",
				onResolve = function(state)
					addFeed(state, "📋 You provided competent representation, but wonder if you could have done more...")
				end,
			},
			{
				index = 3,
				text = "Request a continuance to properly prepare",
				effects = { Happiness = 2 },
				feedText = "You asked for more time...",
				onResolve = function(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "⏰ Continuance granted. Now you can properly investigate.")
					else
						addFeed(state, "😤 Judge denied the continuance. 'You public defenders always want more time.'")
						modStatIfPossible(state, "Happiness", -5)
					end
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- HIGH-PROFILE CASE EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_celebrity_case",
		emoji = "📺",
		title = "Celebrity Client",
		text = "A famous celebrity is accused of a serious crime. They want YOU to represent them. Media is already camped outside your office.",
		question = "How do you handle this high-profile case?",
		category = "career_law",
		weight = 9,
		minAge = 30,
		maxAge = 65,
		baseChance = 0.2,
		cooldown = 8,
		eligibility = function(state)
			if not isLawJob(state) then return false end
			local flags = ensureFlags(state)
			return (flags.law_reputation or 0) >= 3
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Take the case - this is your moment",
				effects = { Happiness = 10 },
				feedText = "You stepped into the spotlight...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.5 then
						flags.celebrity_case_won = true
						flags.law_reputation = (flags.law_reputation or 0) + 5
						addMoney(state, 500000)
						addFeed(state, "🌟 NOT GUILTY! You're now the most famous lawyer in the country!")
						modStatIfPossible(state, "Happiness", 30)
					elseif roll < 0.8 then
						addMoney(state, 300000)
						addFeed(state, "😐 The case settled. Less dramatic, but you still got paid handsomely.")
						flags.law_reputation = (flags.law_reputation or 0) + 2
					else
						addFeed(state, "😞 GUILTY. The media blames you. Your reputation takes a hit.")
						flags.law_reputation = (flags.law_reputation or 0) - 2
						modStatIfPossible(state, "Happiness", -15)
					end
				end,
			},
			{
				index = 2,
				text = "Decline - too much pressure and scrutiny",
				effects = { Happiness = 3 },
				feedText = "You passed on the spotlight...",
				onResolve = function(state)
					addFeed(state, "📊 Another attorney took the case. You watch the trial from a distance.")
				end,
			},
		},
	},
	
	{
		id = "law_class_action",
		emoji = "👥",
		title = "Class Action Opportunity",
		text = "A major corporation is being sued for environmental damage. Thousands of affected families need representation.",
		question = "Do you take on this massive case?",
		category = "career_law",
		weight = 8,
		minAge = 28,
		maxAge = 65,
		baseChance = 0.25,
		cooldown = 7,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Take the case - these families deserve justice",
				effects = { Happiness = 8 },
				feedText = "You assembled a team for the fight...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					local roll = RANDOM:NextNumber()
					if roll < 0.4 then
						addMoney(state, 2000000)
						addFeed(state, "💰 MASSIVE SETTLEMENT! The corporation paid $500 million. Your fee is... substantial.")
						flags.law_reputation = (flags.law_reputation or 0) + 5
						modStatIfPossible(state, "Happiness", 30)
					elseif roll < 0.7 then
						addMoney(state, 200000)
						addFeed(state, "📝 Case settled for less than hoped, but the families got some compensation.")
						flags.law_reputation = (flags.law_reputation or 0) + 1
					else
						addMoney(state, -100000) -- Costs of lost case
						addFeed(state, "😞 After years of litigation, the case was dismissed. Devastating.")
						modStatIfPossible(state, "Happiness", -15)
					end
				end,
			},
			{
				index = 2,
				text = "Decline - it's too risky and expensive",
				effects = { Happiness = -2 },
				feedText = "You passed on the opportunity...",
				onResolve = function(state)
					addFeed(state, "📰 Another firm took the case and won a $500M settlement. Ouch.")
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- BAR ASSOCIATION / ETHICS EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_bar_complaint",
		emoji = "⚠️",
		title = "Bar Complaint",
		text = "A former client has filed a complaint with the state bar association, accusing you of misconduct.",
		question = "How do you respond?",
		category = "career_law",
		weight = 7,
		minAge = 25,
		maxAge = 70,
		baseChance = 0.2,
		cooldown = 8,
		eligibility = function(state)
			if not isLawJob(state) then return false end
			local flags = ensureFlags(state)
			return (flags.ethics_violation or 0) >= 1 or RANDOM:NextNumber() < 0.3
		end,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Hire a top ethics attorney to defend you",
				effects = { Happiness = -5 },
				feedText = "You lawyered up...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					addMoney(state, -25000) -- Legal fees
					if RANDOM:NextNumber() < 0.8 then
						addFeed(state, "✅ Complaint dismissed! Your record remains clean.")
						modStatIfPossible(state, "Happiness", 10)
					else
						addFeed(state, "😞 You received a formal reprimand. It will be on your record.")
						flags.bar_reprimand = true
					end
				end,
			},
			{
				index = 2,
				text = "Cooperate fully and provide documentation",
				effects = { Happiness = -3 },
				feedText = "You cooperated with the investigation...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if (flags.ethics_violation or 0) < 2 then
						addFeed(state, "✅ The bar found no basis for discipline. Case closed.")
					else
						addFeed(state, "⚠️ You received a private admonition. Close call.")
					end
				end,
			},
			{
				index = 3,
				text = "Ignore it - you're too busy",
				effects = { Happiness = -10 },
				feedText = "You disregarded the complaint...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					addFeed(state, "🚨 Your license has been SUSPENDED for failure to respond!")
					flags.license_suspended = true
					flags.law_reputation = (flags.law_reputation or 0) - 5
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- JUDGE SPECIFIC EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_judge_tough_case",
		emoji = "👨‍⚖️",
		title = "Difficult Sentencing",
		text = "A young first-time offender is before you for a non-violent drug offense. The mandatory minimum is 10 years.",
		question = "What sentence do you impose?",
		category = "career_law",
		weight = 9,
		minAge = 45,
		maxAge = 80,
		baseChance = 0.4,
		cooldown = 5,
		eligibility = isJudge,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Apply the mandatory minimum - follow the law",
				effects = { Happiness = -5 },
				feedText = "You followed the letter of the law...",
				onResolve = function(state)
					addFeed(state, "⚖️ You sentenced them to 10 years. The law is the law.")
					modStatIfPossible(state, "Happiness", -8)
				end,
			},
			{
				index = 2,
				text = "Find a legal exception to reduce the sentence",
				effects = { Happiness = 8 },
				feedText = "You searched for legal flexibility...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.6 then
						addFeed(state, "📜 You found a safety valve provision! Sentenced to 2 years probation.")
						flags.judicial_discretion = (flags.judicial_discretion or 0) + 1
						modStatIfPossible(state, "Happiness", 15)
					else
						addFeed(state, "😔 No legal exception applies. You reluctantly imposed the minimum.")
					end
				end,
			},
			{
				index = 3,
				text = "Defy the law and impose a lesser sentence",
				effects = { Happiness = 10 },
				feedText = "You defied the mandatory minimum...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					addFeed(state, "⚠️ The prosecutor appealed. Your decision was overturned and you received a formal censure.")
					flags.judicial_censure = true
					-- But you might feel good about it
					modStatIfPossible(state, "Happiness", 5)
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- NETWORKING / CAREER EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_bar_association_event",
		emoji = "🥂",
		title = "Bar Association Gala",
		text = "The annual bar association gala is tonight. It's a great opportunity to network with judges, partners, and potential clients.",
		question = "How do you approach the evening?",
		category = "career_law",
		weight = 6,
		minAge = 24,
		maxAge = 70,
		baseChance = 0.35,
		cooldown = 4,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Work the room aggressively - make contacts",
				effects = { Happiness = 3 },
				feedText = "You networked intensely...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						addMoney(state, 30000)
						addFeed(state, "🤝 You connected with a corporate GC who needs outside counsel!")
						flags.law_reputation = (flags.law_reputation or 0) + 1
					else
						addFeed(state, "😅 You came on too strong. People avoided you by the end of the night.")
					end
				end,
			},
			{
				index = 2,
				text = "Focus on meaningful conversations with a few people",
				effects = { Happiness = 5 },
				feedText = "You had quality conversations...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.law_network = (flags.law_network or 0) + 1
					addFeed(state, "☕ You made a genuine connection with a senior judge. They offered to be a mentor.")
					flags.law_mentor = true
				end,
			},
			{
				index = 3,
				text = "Skip it - you have work to do",
				effects = { Happiness = -2 },
				feedText = "You stayed at the office...",
				onResolve = function(state)
					addFeed(state, "📚 You got a lot of work done, but missed some valuable networking.")
				end,
			},
		},
	},
	
	{
		id = "law_mentor_opportunity",
		emoji = "🎓",
		title = "Mentoring Request",
		text = "A first-year associate asks if you'll mentor them. They remind you of yourself when you started.",
		question = "Do you take them under your wing?",
		category = "career_law",
		weight = 5,
		minAge = 30,
		maxAge = 65,
		baseChance = 0.3,
		cooldown = 5,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Yes - pay it forward",
				effects = { Happiness = 8 },
				feedText = "You agreed to mentor them...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					flags.mentoring = true
					addFeed(state, "👨‍🏫 Teaching brings unexpected joy. Your mentee shows great promise.")
					modStatIfPossible(state, "Happiness", 10)
				end,
			},
			{
				index = 2,
				text = "No - you're too busy",
				effects = { Happiness = -2 },
				feedText = "You declined...",
				onResolve = function(state)
					addFeed(state, "📊 You focused on your own career. The associate found another mentor.")
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- WORK-LIFE BALANCE EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_burnout",
		emoji = "😩",
		title = "Professional Burnout",
		text = "You've been working 80-hour weeks for months. You snap at colleagues. You can't sleep. Something has to give.",
		question = "How do you handle this?",
		category = "career_law",
		weight = 7,
		minAge = 25,
		maxAge = 60,
		baseChance = 0.3,
		cooldown = 6,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Take a leave of absence",
				effects = { Health = 10, Happiness = 15 },
				feedText = "You stepped back from work...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					addMoney(state, -50000) -- Lost income
					addFeed(state, "🌴 You took three months off. It saved your mental health. Was it worth the career setback?")
					flags.took_leave = true
				end,
			},
			{
				index = 2,
				text = "Push through - partnership is close",
				effects = { Health = -15, Happiness = -10 },
				feedText = "You powered through...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.4 then
						addFeed(state, "🏆 Your sacrifice paid off. You made partner!")
						flags.made_partner = true
						addMoney(state, 100000)
					else
						addFeed(state, "😞 You had a health scare. Doctor says you need to slow down.")
						modStatIfPossible(state, "Health", -10)
					end
				end,
			},
			{
				index = 3,
				text = "Set boundaries - work smarter, not harder",
				effects = { Health = 5, Happiness = 5 },
				feedText = "You established work-life balance...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.7 then
						addFeed(state, "✅ Surprisingly, your productivity improved with better rest!")
					else
						addFeed(state, "😐 Partners noticed you're 'not a team player' anymore.")
						flags.law_reputation = (flags.law_reputation or 0) - 1
					end
				end,
			},
		},
	},
	
	-- ══════════════════════════════════════════════════════════════════════════════
	-- COMPETITIVE / RIVALRY EVENTS
	-- ══════════════════════════════════════════════════════════════════════════════
	{
		id = "law_rival_attorney",
		emoji = "⚔️",
		title = "Courtroom Rival",
		text = "You're facing your law school rival in court. They've beaten you the last three times. The client is watching closely.",
		question = "How do you approach this case?",
		category = "career_law",
		weight = 8,
		minAge = 26,
		maxAge = 65,
		baseChance = 0.3,
		cooldown = 5,
		eligibility = isLawJob,
		blockedByFlags = { in_prison = true },
		
		choices = {
			{
				index = 1,
				text = "Over-prepare obsessively - leave nothing to chance",
				effects = { Health = -5, Happiness = 2 },
				feedText = "You prepared like never before...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.7 then
						flags.rivalry_wins = (flags.rivalry_wins or 0) + 1
						addMoney(state, 40000)
						addFeed(state, "🏆 VICTORY! You finally beat your rival. The satisfaction is immense!")
						modStatIfPossible(state, "Happiness", 20)
					else
						addFeed(state, "😞 Despite everything, they outmaneuvered you again.")
						modStatIfPossible(state, "Happiness", -10)
					end
				end,
			},
			{
				index = 2,
				text = "Try a completely unexpected strategy",
				effects = { Happiness = 5 },
				feedText = "You went unconventional...",
				onResolve = function(state)
					local flags = ensureFlags(state)
					if RANDOM:NextNumber() < 0.5 then
						flags.rivalry_wins = (flags.rivalry_wins or 0) + 1
						addMoney(state, 50000)
						addFeed(state, "🎭 They never saw it coming! Your surprise strategy worked!")
						modStatIfPossible(state, "Happiness", 25)
					else
						addFeed(state, "😬 Your gamble didn't pay off. Another loss to add to the record.")
					end
				end,
			},
			{
				index = 3,
				text = "Focus on your case, not the rivalry",
				effects = { Happiness = 3 },
				feedText = "You stayed professional...",
				onResolve = function(state)
					if RANDOM:NextNumber() < 0.5 then
						addFeed(state, "⚖️ You won on the merits. Not flashy, but effective.")
						addMoney(state, 30000)
					else
						addFeed(state, "📊 Close case, but they edged you out. Again.")
					end
				end,
			},
		},
	},
}

return LawCareerEvents
