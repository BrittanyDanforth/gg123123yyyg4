--[[
	PleaDealEvents.lua
	========================
	Chain popup system for criminal charges, court proceedings, and plea deals.
	
	Triggered BEFORE going to jail when caught committing a crime.
	Works like the SuperheroEvents MissionChain/Crisis system - sequential popups.
	
	CHAIN ORDER:
	1. "You've Been Arrested!" - Lists the criminal charges
	2. "Court-Appointed Attorney" - Who will defend you
	3. "Plea Deal Offer" - Prosecution offers a deal (accept/reject)
	4. If rejected: "Trial Verdict" - Full trial with max sentence risk
	
	ALL values are DYNAMIC based on the actual crime committed.
	Nothing is hardcoded - charges, sentences, and deals scale with crime severity.
	
	CRITICAL: This module returns event chain data that the client renders as
	sequential popups. The server passes this data back in the handleCrime response.
]]

local PleaDealEvents = {}

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRIME DATA MAPPING - Dynamic charges based on crime ID
-- Each crime maps to realistic criminal charges, severity, and sentencing
-- ═══════════════════════════════════════════════════════════════════════════════

local CrimeChargeData = {
	-- Petty crimes
	porch_pirate = {
		charges = { "Theft of Delivered Packages", "Petty Larceny" },
		severity = "misdemeanor",
		maxSentence = 1,
		pleaDealReduction = 0.5, -- 50% reduction
		bailAmount = 500,
		description = "stealing packages from porches",
	},
	shoplift = {
		charges = { "Shoplifting", "Petty Theft" },
		severity = "misdemeanor",
		maxSentence = 2,
		pleaDealReduction = 0.5,
		bailAmount = 750,
		description = "shoplifting merchandise",
	},
	pickpocket = {
		charges = { "Pickpocketing", "Petty Theft", "Larceny" },
		severity = "misdemeanor",
		maxSentence = 2,
		pleaDealReduction = 0.5,
		bailAmount = 1000,
		description = "pickpocketing",
	},
	
	-- Violence crimes
	assault = {
		charges = { "Assault", "Battery", "Disturbing the Peace" },
		severity = "felony",
		maxSentence = 5,
		pleaDealReduction = 0.4,
		bailAmount = 5000,
		description = "assaulting another person",
		additionalCharges = { "Resisting Arrest" }, -- Sometimes added
	},
	mugging = {
		charges = { "Robbery", "Assault", "Theft" },
		severity = "felony",
		maxSentence = 4,
		pleaDealReduction = 0.4,
		bailAmount = 7500,
		description = "mugging a victim",
		additionalCharges = { "Intimidation", "Resisting Arrest" },
	},
	
	-- Property crimes
	burglary = {
		charges = { "Burglary", "Breaking and Entering", "Criminal Trespass" },
		severity = "felony",
		maxSentence = 5,
		pleaDealReduction = 0.35,
		bailAmount = 10000,
		description = "breaking into a property",
		additionalCharges = { "Possession of Stolen Property" },
	},
	gta = {
		charges = { "Grand Theft Auto", "Joyriding", "Evading Police" },
		severity = "felony",
		maxSentence = 7,
		pleaDealReduction = 0.35,
		bailAmount = 15000,
		description = "stealing a vehicle",
		additionalCharges = { "Reckless Driving", "Evading Police" },
	},
	car_theft = {
		charges = { "Grand Theft Auto", "Vehicle Theft" },
		severity = "felony",
		maxSentence = 5,
		pleaDealReduction = 0.35,
		bailAmount = 12000,
		description = "stealing a vehicle",
		additionalCharges = { "Evading Police" },
	},
	
	-- White collar crimes
	tax_fraud = {
		charges = { "Tax Evasion", "Filing False Returns", "Fraud" },
		severity = "felony",
		maxSentence = 5,
		pleaDealReduction = 0.4,
		bailAmount = 25000,
		description = "tax evasion and fraud",
	},
	identity_theft = {
		charges = { "Identity Theft", "Wire Fraud", "Computer Fraud" },
		severity = "felony",
		maxSentence = 6,
		pleaDealReduction = 0.35,
		bailAmount = 20000,
		description = "stealing someone's identity",
	},
	fraud = {
		charges = { "Fraud", "Wire Fraud", "Conspiracy to Defraud" },
		severity = "felony",
		maxSentence = 5,
		pleaDealReduction = 0.4,
		bailAmount = 15000,
		description = "committing fraud",
	},
	embezzlement = {
		charges = { "Embezzlement", "Grand Theft", "Breach of Fiduciary Duty" },
		severity = "felony",
		maxSentence = 10,
		pleaDealReduction = 0.3,
		bailAmount = 50000,
		description = "embezzling company funds",
	},
	counterfeiting = {
		charges = { "Counterfeiting", "Forgery", "Fraud" },
		severity = "felony",
		maxSentence = 7,
		pleaDealReduction = 0.35,
		bailAmount = 20000,
		description = "producing counterfeit currency",
	},
	
	-- Serious crimes
	illegal_dealing = {
		charges = { "Arms Dealing", "Illegal Weapons Trafficking", "Conspiracy" },
		severity = "felony",
		maxSentence = 10,
		pleaDealReduction = 0.3,
		bailAmount = 50000,
		description = "illegal arms dealing",
		additionalCharges = { "Possession of Illegal Weapons" },
	},
	smuggling = {
		charges = { "Smuggling", "Trafficking", "Conspiracy" },
		severity = "felony",
		maxSentence = 10,
		pleaDealReduction = 0.3,
		bailAmount = 40000,
		description = "smuggling contraband",
	},
	extortion = {
		charges = { "Extortion", "Blackmail", "Criminal Threats" },
		severity = "felony",
		maxSentence = 8,
		pleaDealReduction = 0.3,
		bailAmount = 30000,
		description = "extortion",
	},
	intimidation = {
		charges = { "Criminal Intimidation", "Threats", "Harassment" },
		severity = "felony",
		maxSentence = 8,
		pleaDealReduction = 0.3,
		bailAmount = 25000,
		description = "criminal intimidation",
	},
	arson = {
		charges = { "Arson", "Criminal Mischief", "Endangerment" },
		severity = "felony",
		maxSentence = 15,
		pleaDealReduction = 0.25,
		bailAmount = 75000,
		description = "committing arson",
		additionalCharges = { "Reckless Endangerment" },
	},
	hacking = {
		charges = { "Computer Fraud", "Unauthorized Access", "Data Theft" },
		severity = "felony",
		maxSentence = 8,
		pleaDealReduction = 0.35,
		bailAmount = 30000,
		description = "hacking computer systems",
	},
	
	-- Major crimes
	bank_robbery = {
		charges = { "Armed Robbery", "Bank Robbery", "Conspiracy" },
		severity = "felony",
		maxSentence = 12,
		pleaDealReduction = 0.25,
		bailAmount = 100000,
		description = "robbing a bank",
		additionalCharges = { "Evading Police", "Possession of Weapons", "Endangerment" },
	},
	kidnapping = {
		charges = { "Kidnapping", "False Imprisonment", "Criminal Threats" },
		severity = "felony",
		maxSentence = 25,
		pleaDealReduction = 0.2,
		bailAmount = 250000,
		description = "kidnapping",
		additionalCharges = { "Assault", "Intimidation" },
	},
	ransom = {
		charges = { "Kidnapping for Ransom", "Extortion", "Criminal Threats" },
		severity = "felony",
		maxSentence = 25,
		pleaDealReduction = 0.2,
		bailAmount = 250000,
		description = "kidnapping and demanding ransom",
	},
	murder = {
		charges = { "Murder in the First Degree", "Homicide" },
		severity = "capital",
		maxSentence = 100,
		pleaDealReduction = 0.15,
		bailAmount = 0, -- No bail for murder
		description = "murder",
		additionalCharges = { "Concealing Evidence", "Obstruction of Justice" },
	},
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- ATTORNEY NAMES - Randomly assigned public defenders and lawyers
-- ═══════════════════════════════════════════════════════════════════════════════

local PublicDefenders = {
	{ name = "David Chen", title = "Public Defender", quality = "average", emoji = "👨‍⚖️" },
	{ name = "Sarah Mitchell", title = "Public Defender", quality = "average", emoji = "👩‍⚖️" },
	{ name = "Marcus Johnson", title = "Public Defender", quality = "below_average", emoji = "👨‍⚖️" },
	{ name = "Rachel Torres", title = "Public Defender", quality = "above_average", emoji = "👩‍⚖️" },
	{ name = "James Wilson", title = "Public Defender", quality = "average", emoji = "👨‍⚖️" },
	{ name = "Amanda Brooks", title = "Public Defender", quality = "above_average", emoji = "👩‍⚖️" },
	{ name = "Robert Kim", title = "Public Defender", quality = "below_average", emoji = "👨‍⚖️" },
	{ name = "Jennifer Adams", title = "Public Defender", quality = "average", emoji = "👩‍⚖️" },
	{ name = "Christopher Lee", title = "Public Defender", quality = "average", emoji = "👨‍⚖️" },
	{ name = "Michelle Rivera", title = "Public Defender", quality = "above_average", emoji = "👩‍⚖️" },
	{ name = "Daniel Thompson", title = "Public Defender", quality = "below_average", emoji = "👨‍⚖️" },
	{ name = "Lisa Patterson", title = "Public Defender", quality = "average", emoji = "👩‍⚖️" },
}

local PrivateAttorneys = {
	{ name = "Victoria Blackwell", title = "Criminal Defense Attorney", quality = "excellent", cost = 5000, emoji = "👩‍⚖️" },
	{ name = "Alexander Sterling", title = "Defense Attorney", quality = "excellent", cost = 8000, emoji = "👨‍⚖️" },
	{ name = "Catherine Morgan", title = "Criminal Law Specialist", quality = "excellent", cost = 10000, emoji = "👩‍⚖️" },
	{ name = "Thomas Whitfield", title = "High-Profile Defense Lawyer", quality = "legendary", cost = 25000, emoji = "👨‍⚖️" },
	{ name = "Diana Vasquez", title = "Criminal Defense Expert", quality = "excellent", cost = 7500, emoji = "👩‍⚖️" },
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- ADDITIONAL CHARGES - Random charges that can be added to any arrest
-- Based on common circumstances during arrests
-- ═══════════════════════════════════════════════════════════════════════════════

local CommonAdditionalCharges = {
	"Resisting Arrest",
	"Evading Police",
	"Obstruction of Justice",
	"Disorderly Conduct",
	"Failure to Comply",
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- CORE FUNCTION: Generate the plea deal event chain
-- Returns a table of sequential popup events for the client to display
-- ═══════════════════════════════════════════════════════════════════════════════

function PleaDealEvents.generateChain(crimeId, state, actualSentenceYears)
	local crimeData = CrimeChargeData[crimeId]
	
	-- Fallback for unknown crimes - generate generic data
	if not crimeData then
		crimeData = {
			charges = { "Criminal Activity" },
			severity = "felony",
			maxSentence = actualSentenceYears or 5,
			pleaDealReduction = 0.35,
			bailAmount = 5000,
			description = "criminal activity",
		}
	end
	
	-- Build the list of charges
	local allCharges = {}
	for _, charge in ipairs(crimeData.charges) do
		table.insert(allCharges, charge)
	end
	
	-- Randomly add 0-2 additional charges for realism
	local additionalPool = crimeData.additionalCharges or CommonAdditionalCharges
	local numAdditional = math.random(0, math.min(2, #additionalPool))
	local usedAdditional = {}
	for i = 1, numAdditional do
		local idx = math.random(1, #additionalPool)
		if not usedAdditional[idx] then
			table.insert(allCharges, additionalPool[idx])
			usedAdditional[idx] = true
		end
	end
	
	-- Calculate actual max sentence (based on what server determined + crime data)
	local maxSentence = math.max(actualSentenceYears or 1, crimeData.maxSentence or 5)
	
	-- Calculate plea deal offer (reduced sentence)
	-- CRITICAL: Ensure plea sentence is always at least 1 and always < maxSentence
	local pleaDealSentence = math.max(1, math.floor(maxSentence * (1 - crimeData.pleaDealReduction)))
	-- Make plea deal always strictly less than max sentence
	if pleaDealSentence >= maxSentence then
		pleaDealSentence = math.max(1, maxSentence - 1)
	end
	-- For very short sentences (1-2 years), ensure plea is meaningfully different
	if maxSentence <= 2 then
		pleaDealSentence = 1
	end
	
	-- Select attorney
	local attorney = PublicDefenders[math.random(1, #PublicDefenders)]
	
	-- Check if player can afford a private attorney
	local canAffordPrivate = false
	local privateAttorney = nil
	local playerMoney = (state and state.Money) or 0
	for _, pa in ipairs(PrivateAttorneys) do
		if playerMoney >= pa.cost then
			canAffordPrivate = true
			privateAttorney = pa
			break
		end
	end
	-- Pick the most affordable private attorney they can actually afford
	if canAffordPrivate then
		local affordableAttorneys = {}
		for _, pa in ipairs(PrivateAttorneys) do
			if playerMoney >= pa.cost then
				table.insert(affordableAttorneys, pa)
			end
		end
		if #affordableAttorneys > 0 then
			privateAttorney = affordableAttorneys[math.random(1, #affordableAttorneys)]
		end
	end
	
	-- Format charges list for display
	local chargesText = ""
	for i, charge in ipairs(allCharges) do
		chargesText = chargesText .. string.format("  %d. %s\n", i, charge)
	end
	
	-- Determine severity label
	local severityLabel = "Misdemeanor"
	local severityEmoji = "⚠️"
	if crimeData.severity == "felony" then
		severityLabel = "Felony"
		severityEmoji = "🔴"
	elseif crimeData.severity == "capital" then
		severityLabel = "Capital Offense"
		severityEmoji = "💀"
	end
	
	-- Determine if juvenile
	local isJuvenile = (state and state.Age or 25) < 18
	local courtType = isJuvenile and "Juvenile Court" or "Criminal Court"
	
	-- ═══════════════════════════════════════════════════════════════════
	-- BUILD THE EVENT CHAIN
	-- Each step is a popup the client will display sequentially
	-- ═══════════════════════════════════════════════════════════════════
	
	local chain = {}
	
	-- ─────────────────────────────────────────────────────────────────
	-- STEP 1: CRIMINAL CHARGES
	-- ─────────────────────────────────────────────────────────────────
	table.insert(chain, {
		step = 1,
		id = "plea_charges",
		title = "🚔 Criminal Charges Filed",
		emoji = "🚔",
		text = string.format(
			"You have been arrested and charged with %s.\n\n" ..
			"%s The following charges have been filed against you in %s:\n\n" ..
			"%s\n" ..
			"Classification: %s %s\n" ..
			"Maximum Sentence if Found Guilty: %d year%s",
			crimeData.description,
			severityEmoji,
			courtType,
			chargesText,
			severityEmoji,
			severityLabel,
			maxSentence,
			maxSentence == 1 and "" or "s"
		),
		choices = {
			{
				text = "I understand the charges",
				feedText = "You were read your charges in court.",
				continueChain = true, -- Tells client to show next popup
			},
		},
		-- Metadata for the client
		isChainEvent = true,
		chainId = "plea_deal_" .. crimeId,
		totalSteps = 4,
	})
	
	-- ─────────────────────────────────────────────────────────────────
	-- STEP 2: DEFENSE ATTORNEY
	-- ─────────────────────────────────────────────────────────────────
	local attorneyChoices = {
		{
			text = string.format("%s Accept %s %s (Free)", attorney.emoji, attorney.title, attorney.name),
			feedText = string.format("%s %s will represent you.", attorney.title, attorney.name),
			continueChain = true,
			selectedAttorney = "public",
			attorneyQuality = attorney.quality,
		},
	}
	
	-- Add private attorney option if affordable
	if canAffordPrivate and privateAttorney then
		table.insert(attorneyChoices, 1, {
			text = string.format("%s Hire %s ($%s)", privateAttorney.emoji, privateAttorney.name, tostring(privateAttorney.cost)),
			feedText = string.format("You hired %s for $%d.", privateAttorney.name, privateAttorney.cost),
			continueChain = true,
			selectedAttorney = "private",
			attorneyCost = privateAttorney.cost,
			attorneyQuality = privateAttorney.quality,
		})
	end
	
	-- Add represent yourself option (kid-friendly language - no legal jargon!)
	table.insert(attorneyChoices, {
		text = "Defend myself in court (risky!)",
		feedText = "You chose to represent yourself in court. Bold move.",
		continueChain = true,
		selectedAttorney = "self",
		attorneyQuality = "terrible",
	})
	
	table.insert(chain, {
		step = 2,
		id = "plea_attorney",
		title = "⚖️ Legal Representation",
		emoji = "⚖️",
		text = string.format(
			"You are entitled to legal representation.\n\n" ..
			"The court has assigned %s %s as your public defender.\n\n" ..
			"Attorney Quality: %s\n\n" ..
			"Who will defend you in court?",
			attorney.title,
			attorney.name,
			attorney.quality == "above_average" and "Above Average" or
			attorney.quality == "below_average" and "Below Average" or "Average"
		),
		choices = attorneyChoices,
		isChainEvent = true,
		chainId = "plea_deal_" .. crimeId,
		totalSteps = 4,
	})
	
	-- ─────────────────────────────────────────────────────────────────
	-- STEP 3: PLEA DEAL OFFER
	-- ─────────────────────────────────────────────────────────────────
	local pleaDealText
	if crimeData.severity == "capital" then
		pleaDealText = string.format(
			"The prosecution has offered you a plea deal.\n\n" ..
			"If you plead GUILTY to reduced charges, you will receive:\n" ..
			"   Sentence: %d year%s in prison\n\n" ..
			"If you plead NOT GUILTY and go to trial:\n" ..
			"   Maximum Sentence: %d year%s (or life)\n" ..
			"   Risk: The jury may not be sympathetic\n\n" ..
			"What will you do?",
			pleaDealSentence,
			pleaDealSentence == 1 and "" or "s",
			maxSentence,
			maxSentence == 1 and "" or "s"
		)
	else
		pleaDealText = string.format(
			"The prosecution has offered you a plea deal.\n\n" ..
			"If you plead GUILTY to reduced charges, you will receive:\n" ..
			"   Sentence: %d year%s in prison\n\n" ..
			"If you plead NOT GUILTY and go to trial:\n" ..
			"   Maximum Sentence: %d year%s\n" ..
			"   The outcome will depend on evidence and your attorney\n\n" ..
			"What will you do?",
			pleaDealSentence,
			pleaDealSentence == 1 and "" or "s",
			maxSentence,
			maxSentence == 1 and "" or "s"
		)
	end
	
	table.insert(chain, {
		step = 3,
		id = "plea_deal_offer",
		title = "🤝 Plea Deal Offered",
		emoji = "🤝",
		text = pleaDealText,
		choices = {
			{
				text = string.format("Accept Plea Deal (%d year%s)", pleaDealSentence, pleaDealSentence == 1 and "" or "s"),
				feedText = string.format("You accepted the plea deal and were sentenced to %d year%s.", pleaDealSentence, pleaDealSentence == 1 and "" or "s"),
				continueChain = false, -- End chain - go to jail with plea deal sentence
				acceptedPlea = true,
				pleaSentence = pleaDealSentence,
			},
			{
				text = string.format("Reject - Take My Chances at Trial (Max %d yr%s)", maxSentence, maxSentence == 1 and "" or "s"),
				feedText = "You rejected the plea deal and will face a full trial.",
				continueChain = true, -- Continue to trial step
				rejectedPlea = true,
			},
		},
		isChainEvent = true,
		chainId = "plea_deal_" .. crimeId,
		totalSteps = 4,
		pleaDealSentence = pleaDealSentence,
		maxSentence = maxSentence,
	})
	
	-- ─────────────────────────────────────────────────────────────────
	-- STEP 4: TRIAL VERDICT (only shown if plea deal rejected)
	-- ─────────────────────────────────────────────────────────────────
	-- Trial outcome is determined by: attorney quality, crime severity, and luck
	-- This is calculated on the server when the client sends back the chain results
	
	table.insert(chain, {
		step = 4,
		id = "plea_trial_verdict",
		title = "🏛️ Trial Verdict",
		emoji = "🏛️",
		text = "", -- Will be filled in by server based on trial outcome
		choices = {
			{
				text = "Accept the verdict",
				feedText = "", -- Will be filled in
				continueChain = false,
			},
		},
		isChainEvent = true,
		chainId = "plea_deal_" .. crimeId,
		totalSteps = 4,
		isTrialStep = true,
		maxSentence = maxSentence,
		pleaDealSentence = pleaDealSentence, -- For comparison
	})
	
	-- Return the full chain and metadata
	return {
		chain = chain,
		crimeId = crimeId,
		charges = allCharges,
		severity = crimeData.severity,
		maxSentence = maxSentence,
		pleaDealSentence = pleaDealSentence,
		bailAmount = crimeData.bailAmount or 0,
		description = crimeData.description,
		attorneyAssigned = attorney,
		isJuvenile = isJuvenile,
	}
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- RESOLVE TRIAL OUTCOME
-- Called by server when player rejects plea deal and goes to trial
-- Returns the actual sentence based on attorney quality and randomness
-- ═══════════════════════════════════════════════════════════════════════════════

function PleaDealEvents.resolveTrialOutcome(chainData, attorneyChoice, state)
	local maxSentence = chainData.maxSentence or 5
	local pleaSentence = chainData.pleaDealSentence or 3
	
	-- Attorney quality affects acquittal chance and sentence reduction
	local acquittalChance = 0.10 -- Base 10% chance of acquittal
	local sentenceReduction = 0 -- Percentage reduction from max
	
	if attorneyChoice == "private" then
		acquittalChance = 0.25 -- Private attorney: 25% acquittal chance
		sentenceReduction = 0.30 -- 30% sentence reduction if found guilty
	elseif attorneyChoice == "public" then
		-- Quality varies
		acquittalChance = 0.15
		sentenceReduction = 0.15
	elseif attorneyChoice == "self" then
		acquittalChance = 0.05 -- Pro se: 5% acquittal chance
		sentenceReduction = 0 -- No reduction
	end
	
	-- Smarts affect pro se defense
	if attorneyChoice == "self" and state then
		local smarts = (state.Stats and state.Stats.Smarts) or (state.Smarts) or 50
		if smarts >= 90 then
			acquittalChance = acquittalChance + 0.15
			sentenceReduction = 0.20
		elseif smarts >= 70 then
			acquittalChance = acquittalChance + 0.10
			sentenceReduction = 0.10
		end
	end
	
	-- Capital offenses are harder to beat
	if chainData.severity == "capital" then
		acquittalChance = acquittalChance * 0.5 -- Halve acquittal chance
	end
	
	-- Roll for outcome
	local roll = math.random()
	
	local result = {
		acquitted = false,
		sentence = maxSentence,
		verdictText = "",
		feedText = "",
	}
	
	if roll < acquittalChance then
		-- ACQUITTED!
		result.acquitted = true
		result.sentence = 0
		result.verdictText = string.format(
			"The jury has reached a verdict...\n\n" ..
			"NOT GUILTY! 🎉\n\n" ..
			"After reviewing the evidence, the jury found you NOT GUILTY on all charges.\n\n" ..
			"You are free to go!"
		)
		result.feedText = "NOT GUILTY! You were acquitted of all charges!"
	else
		-- FOUND GUILTY - Calculate actual sentence
		local reductionAmount = math.floor(maxSentence * sentenceReduction)
		local actualSentence = math.max(1, maxSentence - reductionAmount)
		
		-- Add some randomness to the sentence (between plea deal and max)
		local minTrialSentence = math.max(1, pleaSentence)
		local maxTrialSentence = math.max(minTrialSentence, maxSentence)
		-- CRITICAL FIX: Ensure min <= max for math.random (was crashing with "interval is empty")
		if minTrialSentence >= maxTrialSentence then
			actualSentence = maxTrialSentence
		else
			actualSentence = math.random(minTrialSentence, maxTrialSentence)
		end
		
		-- Apply attorney reduction
		actualSentence = math.max(1, actualSentence - reductionAmount)
		
		-- Sometimes the trial goes WORSE than the plea deal
		if math.random() < 0.4 then -- 40% chance of maximum or near-max sentence
			actualSentence = math.max(actualSentence, math.floor(maxSentence * 0.8))
		end
		
		result.sentence = actualSentence
		
		-- Determine if sentence is worse than plea deal
		local worseText = ""
		if actualSentence > pleaSentence then
			worseText = string.format(
				"\n\n(The plea deal would have been %d year%s. You got %d.)",
				pleaSentence,
				pleaSentence == 1 and "" or "s",
				actualSentence
			)
		elseif actualSentence < pleaSentence then
			worseText = string.format(
				"\n\n(The plea deal was %d year%s. Going to trial paid off!)",
				pleaSentence,
				pleaSentence == 1 and "" or "s"
			)
		end
		
		result.verdictText = string.format(
			"The jury has reached a verdict...\n\n" ..
			"GUILTY! ⚖️\n\n" ..
			"You have been found guilty and sentenced to %d year%s in prison.\n" ..
			"%s",
			actualSentence,
			actualSentence == 1 and "" or "s",
			worseText
		)
		result.feedText = string.format("Found GUILTY. Sentenced to %d year%s in prison.", actualSentence, actualSentence == 1 and "" or "s")
	end
	
	return result
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- HELPER: Get crime charge data for external use
-- ═══════════════════════════════════════════════════════════════════════════════

function PleaDealEvents.getCrimeData(crimeId)
	return CrimeChargeData[crimeId]
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- HELPER: Get list of all known crime IDs
-- ═══════════════════════════════════════════════════════════════════════════════

function PleaDealEvents.getKnownCrimes()
	local crimes = {}
	for crimeId, _ in pairs(CrimeChargeData) do
		table.insert(crimes, crimeId)
	end
	return crimes
end

return PleaDealEvents
