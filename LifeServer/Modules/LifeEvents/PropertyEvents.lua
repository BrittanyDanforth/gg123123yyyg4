--[[
    Property Events - CRITICAL FIX #933
    Home and property-based events
    Includes: Break-ins, renovations, parties, neighbors, maintenance, etc.
    
    CRITICAL: These events ONLY trigger when player has a home!
    All events have proper eligibility checks to prevent random popups.
    
    Property tiers:
    - Rental: Apartments, rented homes (HousingState.status == "renter")
    - Starter: Basic homes (value < 150000)
    - Standard: Normal homes (value 150000-400000)
    - Upscale: Nice homes (value 400000-800000)
    - Luxury: Mansions/estates (value 800000-2000000)
    - Mega: Celebrity mansions (value 2000000+)
]]

local PropertyEvents = {}

-- Stage for event system
local STAGE = "property"

-- Helper function to check if player owns property
local function ownsProperty(state)
    if not state then return false end
    
    local housing = state.HousingState or {}
    local flags = state.Flags or {}
    
    if housing.status == "owner" or housing.status == "royal_palace" then
        return true
    end
    
    if flags.homeowner or flags.has_property or flags.owns_home then
        return true
    end
    
    if state.Assets and state.Assets.Properties and #state.Assets.Properties > 0 then
        return true
    end
    
    return false
end

-- Helper to get property tier
local function getPropertyTier(state)
    if not state then return nil, nil end
    if not ownsProperty(state) then return nil, nil end
    
    local housing = state.HousingState or {}
    if housing.status == "royal_palace" then
        return "mega", "Royal Palace"
    end
    
    -- Check Assets.Properties
    if state.Assets and state.Assets.Properties and #state.Assets.Properties > 0 then
        local property = state.Assets.Properties[1]
        if not property then return "standard", "your home" end
        
        local value = property.value or property.price or 100000
        local name = property.name or "your home"
        
        if value >= 2000000 then return "mega", name
        elseif value >= 800000 then return "luxury", name
        elseif value >= 400000 then return "upscale", name
        elseif value >= 150000 then return "standard", name
        else return "starter", name end
    end
    
    return "standard", "your home"
end

-- Check if player is a renter
local function isRenter(state)
    if not state then return false end
    local housing = state.HousingState or {}
    return housing.status == "renter" or housing.status == "renting"
end

-- Check if player has ANY housing (owner or renter)
local function hasHousing(state)
    if not state then return false end
    return ownsProperty(state) or isRenter(state)
end

-- CRITICAL: Master eligibility check that ALL property events must pass
local function masterPropertyEligibility(state)
    if not state then return false, "No state" end
    
    -- Must have housing
    if not hasHousing(state) then
        return false, "No housing"
    end
    
    -- Can't be in prison
    local flags = state.Flags or {}
    if flags.in_prison or flags.incarcerated or flags.jailed then
        return false, "In prison"
    end
    
    -- Can't be dead
    if flags.dead or flags.is_dead then
        return false, "Dead"
    end
    
    -- Can't be homeless
    if flags.homeless then
        return false, "Homeless"
    end
    
    -- Must be adult (18+)
    local age = state.Age or 0
    if age < 18 then
        return false, "Too young"
    end
    
    return true, nil
end

PropertyEvents.events = {
    -- ══════════════════════════════════════════════════════════════════════════════
    -- HOME BREAK-IN EVENTS
    -- CRITICAL: All events use masterPropertyEligibility to prevent wrong triggers
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_home_invasion",
        title = "Home Break-In!",
        emoji = "🏚️",
        text = "You come home to find your door forced open! Someone broke in!",
        textVariants = {
            "Your neighbor called - they saw someone breaking into your place!",
            "The alarm is going off! Someone tried to break in!",
            "You notice your window is smashed - there was a burglary attempt!",
            "Something feels wrong... your door is unlocked and things are moved...",
        },
        question = "What do you find?",
        minAge = 18, maxAge = 90,
        baseChance = 0.10,  -- REDUCED - rare event
        cooldown = 10,      -- INCREASED - don't spam break-ins
        stage = STAGE,
        category = "property",
        tags = { "crime", "home", "burglary" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Assess the damage",
                effects = {},
                feedText = "Looking around...",
                onResolve = function(state)
                    local tier, propertyName = getPropertyTier(state)
                    local roll = math.random()
                    
                    -- Better properties = more to steal, but also better security
                    local hasAlarm = (state.Flags or {}).home_security or (state.Flags or {}).alarm_system
                    local securityBonus = hasAlarm and 0.30 or 0
                    
                    if roll < 0.25 + securityBonus then
                        -- Nothing stolen (security worked or they got scared)
                        state:ModifyStat("Happiness", -3)
                        state:AddFeed("🏚️ Luckily nothing was stolen! They got scared off. Still unsettling...")
                        state.Flags = state.Flags or {}
                        state.Flags.break_in_survivor = true
                    elseif roll < 0.60 + (securityBonus / 2) then
                        -- Minor theft
                        local loss = math.random(200, 800)
                        state.Money = math.max(0, (state.Money or 0) - loss)
                        state:ModifyStat("Happiness", -10)
                        state:AddFeed(string.format("🏚️ Some electronics and cash stolen! Lost about $%d worth. Feel violated.", loss))
                    elseif roll < 0.90 then
                        -- Major theft
                        local loss = math.random(1500, 5000)
                        state.Money = math.max(0, (state.Money or 0) - loss)
                        state:ModifyStat("Happiness", -20)
                        state:AddFeed(string.format("🏚️ Major burglary! Lost $%d in valuables! Devastated!", loss))
                    else
                        -- Insurance claim successful
                        state:ModifyStat("Happiness", -8)
                        local payout = math.random(2000, 4000)
                        state.Money = (state.Money or 0) + payout
                        state:AddFeed(string.format("🏚️ Items stolen but insurance paid out $%d! Silver lining.", payout))
                    end
                end,
            },
            {
                text = "Call the police immediately",
                effects = { Happiness = -5 },
                feedText = "🏚️ Police are investigating. They'll do what they can. Feeling unsafe.",
            },
			{
				text = "Install a security system ($500)",
				effects = { Money = -500 },
				feedText = "🏚️ Never again! Installed a top-notch security system.",
				eligibility = function(state) return (state.Money or 0) >= 500, "💸 Can't afford security system ($500)" end,
				onResolve = function(state)
					state.Flags = state.Flags or {}
					state.Flags.home_security = true
					state.Flags.alarm_system = true
				end,
			},
			{
				text = "Just be more vigilant",
				effects = { Happiness = -3 },
				feedText = "🏚️ Can't afford a security system but you'll be more careful. Triple-check the locks!",
			},
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- HOME RENOVATION EVENTS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        -- CRITICAL FIX: Renamed from "property_renovation_opportunity" to avoid duplicate with
        -- property_renovation_full (the multi-step renovation chain). Both had similar titles
        -- and the old ID was flagged as a duplicate in some environments.
        id = "property_quick_renovation",
        title = "Quick Home Renovation",
        emoji = "🔨",
        text = "A contractor offers to renovate part of your home at a good price.",
        textVariants = {
            "Your kitchen is looking dated. Time for an upgrade?",
            "That bathroom could really use a remodel...",
            "You've been dreaming about that home office conversion.",
            "The contractor has an opening - renovation time?",
        },
        question = "Renovate your home?",
        minAge = 25, maxAge = 80,
        baseChance = 0.15,  -- REDUCED
        cooldown = 8,       -- INCREASED
        stage = STAGE,
        category = "property",
        tags = { "renovation", "home", "investment" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            if not ownsProperty(state) then return false, "Need to own a home" end
            if (state.Money or 0) < 5000 then return false, "Need at least $5000" end
            return true
        end,
        
        choices = {
            {
                text = "Full renovation ($15,000)",
                effects = { Money = -15000 },
                feedText = "Major renovation underway...",
                eligibility = function(state) return (state.Money or 0) >= 15000, "Need $15,000" end,
                onResolve = function(state)
                    local roll = math.random()
                    
                    if roll < 0.70 then
                        -- Great renovation
                        state:ModifyStat("Happiness", 20)
                        state.Flags = state.Flags or {}
                        state.Flags.renovated_home = true
                        
                        -- Increase property value
                        if state.Assets and state.Assets.Properties and #state.Assets.Properties > 0 then
                            state.Assets.Properties[1].value = (state.Assets.Properties[1].value or 100000) + 25000
                        end
                        
                        state:AddFeed("🔨 STUNNING TRANSFORMATION! Home value increased by $25,000! Worth every penny!")
                    elseif roll < 0.90 then
                        -- Okay renovation
                        state:ModifyStat("Happiness", 10)
                        state:AddFeed("🔨 Renovation looks good! Nice improvement. Home feels fresh!")
                    else
                        -- Problems
                        state:ModifyStat("Happiness", -5)
                        state.Money = math.max(0, (state.Money or 0) - 3000)
                        state:AddFeed("🔨 Contractor found hidden issues - extra $3,000 in unexpected costs! Ugh!")
                    end
                end,
            },
            {
                text = "Minor updates ($5,000)",
                effects = { Money = -5000 },
                feedText = "🔨 Some paint, new fixtures, minor repairs. Freshened up the place nicely!",
                eligibility = function(state) return (state.Money or 0) >= 5000, "💸 Need $5,000 for updates" end,
                onResolve = function(state)
                    state:ModifyStat("Happiness", 8)
                end,
            },
            {
                text = "DIY it over time",
                effects = { Happiness = 3 },
                feedText = "🔨 You'll do it yourself! YouTube tutorials here we come!",
            },
            {
                text = "Not interested right now",
                effects = {},
                feedText = "🔨 Maybe another time. The house is fine as is.",
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- HOUSE PARTY EVENTS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_throw_party",
        title = "Party at Your Place!",
        emoji = "🎉",
        text = "Friends are suggesting you host a party at your place!",
        textVariants = {
            "It's been a while since you threw a good party!",
            "Your place would be perfect for a get-together!",
            "Everyone's asking - when's the next party at yours?",
        },
        question = "Host a party?",
        minAge = 21, maxAge = 60,
        baseChance = 0.20,  -- REDUCED
        cooldown = 6,       -- INCREASED
        stage = STAGE,
        category = "property",
        tags = { "party", "social", "home" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Throw an epic house party! ($300)",
                effects = { Money = -300 },
                feedText = "Party time!",
                eligibility = function(state) return (state.Money or 0) >= 300, "💸 Need $300 for party" end,
                onResolve = function(state)
                    local tier, propertyName = getPropertyTier(state)
                    local roll = math.random()
                    
                    -- Better house = better party
                    local partyBonus = 0
                    if tier == "mega" then partyBonus = 15
                    elseif tier == "luxury" then partyBonus = 10
                    elseif tier == "upscale" then partyBonus = 5
                    end
                    
                    if roll < 0.60 then
                        -- Great party!
                        state:ModifyStat("Happiness", 20 + partyBonus)
                        state.Flags = state.Flags or {}
                        state.Flags.party_host = true
                        state.Flags.popular = true
                        state:AddFeed(string.format("🎉 LEGENDARY PARTY at %s! Everyone's talking about it! So many new friends!", propertyName or "your place"))
                    elseif roll < 0.85 then
                        -- Good party
                        state:ModifyStat("Happiness", 10 + partyBonus)
                        state:AddFeed("🎉 Great party! Good vibes, good people! Tons of fun!")
                    elseif roll < 0.95 then
                        -- Something broke
                        state:ModifyStat("Happiness", 5)
                        state.Money = math.max(0, (state.Money or 0) - 200)
                        state:AddFeed("🎉 Fun party but someone broke something. $200 in damages. Worth it though!")
                    else
                        -- Neighbors complained
                        state:ModifyStat("Happiness", -5)
                        state.Flags = state.Flags or {}
                        state.Flags.noise_complaint = true
                        state:AddFeed("🎉 Party got shut down! Neighbors called noise complaint. Awkward.")
                    end
                end,
            },
            {
                text = "Small dinner party ($100)",
                effects = { Money = -100, Happiness = 12 },
                feedText = "🎉 Intimate gathering with close friends. Great conversations. Perfect evening!",
                eligibility = function(state) return (state.Money or 0) >= 100, "💸 Need $100" end,
            },
            {
                text = "Just a casual hangout",
                effects = { Happiness = 8 },
                feedText = "🎉 Friends came over, ordered pizza, watched movies. Simple but fun!",
            },
            {
                text = "Not in the mood for hosting",
                effects = {},
                feedText = "🎉 Maybe another time. Your place is your sanctuary.",
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- NEIGHBOR EVENTS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_neighbor_conflict",
        title = "Neighbor Dispute",
        emoji = "🏘️",
        text = "Your neighbor is complaining about something you did.",
        textVariants = {
            "Your neighbor says your music was too loud last night.",
            "The neighbor's upset about where you parked.",
            "Someone complained about your lawn being unkempt.",
            "Your neighbor is angry about your dog barking.",
            "There's a fence/property line dispute brewing.",
        },
        question = "How do you handle the conflict?",
        minAge = 18, maxAge = 90,
        baseChance = 0.15,  -- REDUCED
        cooldown = 7,       -- INCREASED
        stage = STAGE,
        category = "property",
        tags = { "neighbor", "conflict", "home" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Apologize and make amends",
                effects = { Happiness = 3 },
                feedText = "🏘️ You apologized. They appreciated it. Neighbors again!",
                onResolve = function(state)
                    state.Flags = state.Flags or {}
                    state.Flags.good_neighbor = true
                end,
            },
            {
                text = "Stand your ground",
                effects = {},
                feedText = "Standing firm...",
                onResolve = function(state)
                    local roll = math.random()
                    if roll < 0.40 then
                        state:ModifyStat("Happiness", 5)
                        state:AddFeed("🏘️ You made your case. They backed off. Boundaries established!")
                    elseif roll < 0.80 then
                        state:ModifyStat("Happiness", -5)
                        state.Flags = state.Flags or {}
                        state.Flags.neighbor_enemy = true
                        state:AddFeed("🏘️ Ongoing feud with the neighbor now. Awkward tension.")
                    else
                        state:ModifyStat("Happiness", -10)
                        state.Money = math.max(0, (state.Money or 0) - 500)
                        state:AddFeed("🏘️ They reported you to HOA/City! $500 fine! Should've just apologized.")
                    end
                end,
            },
            {
                text = "Bring them cookies as peace offering ($20)",
                effects = { Money = -20, Happiness = 8 },
                feedText = "🏘️ Cookies worked magic! They're your friend now! Kill 'em with kindness!",
                eligibility = function(state) return (state.Money or 0) >= 20, "💸 Need $20 for cookies" end,
                onResolve = function(state)
                    state.Flags = state.Flags or {}
                    state.Flags.good_neighbor = true
                    state.Flags.neighborly = true
                end,
            },
        },
    },
    
    {
        id = "property_new_neighbor",
        title = "New Neighbors!",
        emoji = "📦",
        text = "A moving truck is parked next door - you're getting new neighbors!",
        question = "Do you introduce yourself?",
        minAge = 18, maxAge = 90,
        baseChance = 0.15,  -- REDUCED
        cooldown = 8,       -- INCREASED
        stage = STAGE,
        category = "property",
        tags = { "neighbor", "social", "home" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                -- CRITICAL FIX: Show price!
                text = "Welcome them with baked goods ($15)",
                effects = { Money = -15 },
                feedText = "Heading next door...",
                eligibility = function(state) return (state.Money or 0) >= 15, "💸 Need $15 for ingredients" end,
                onResolve = function(state)
                    local roll = math.random()
                    if roll < 0.70 then
                        state:ModifyStat("Happiness", 12)
                        state.Flags = state.Flags or {}
                        state.Flags.neighborly = true
                        state.Flags.good_neighbor = true
                        state:AddFeed("📦 They're amazing! Instant friendship! Best neighbors ever!")
                    elseif roll < 0.90 then
                        state:ModifyStat("Happiness", 5)
                        state:AddFeed("📦 Nice people! Not best friends but good neighbors. Pleasant!")
                    else
                        state:ModifyStat("Happiness", -2)
                        state:AddFeed("📦 They seemed cold. Took the cookies but barely said thanks. Oh well.")
                    end
                end,
            },
            {
                text = "Wave from afar",
                effects = { Happiness = 2 },
                feedText = "📦 You waved. They waved back. Neighborly enough!",
            },
            {
                text = "Mind your own business",
                effects = {},
                feedText = "📦 Not your concern. They'll learn the neighborhood themselves.",
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- HOME MAINTENANCE EVENTS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_maintenance_issue",
        title = "Home Maintenance Crisis!",
        emoji = "🔧",
        text = "Something broke in your home and needs immediate attention!",
        textVariants = {
            "The AC/Heater broke down in extreme weather!",
            "There's a leak in the roof!",
            "The water heater died - no hot water!",
            "Pipe burst! Water everywhere!",
            "Major appliance just stopped working!",
        },
        question = "How do you handle it?",
        minAge = 18, maxAge = 90,
        baseChance = 0.20,  -- REDUCED
        cooldown = 6,       -- INCREASED
        stage = STAGE,
        category = "property",
        tags = { "maintenance", "emergency", "home" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Call a professional ($300-800)",
                effects = {},
                feedText = "Calling for help...",
                onResolve = function(state)
                    local isOwner = ownsProperty(state)
                    local cost = math.random(300, 800)
                    
                    if not isOwner then
                        -- Renter - landlord pays
                        state:ModifyStat("Happiness", -3)
                        state:AddFeed("🔧 Landlord is sending someone. Annoying but not your bill!")
                    else
                        -- Owner pays
                        state.Money = math.max(0, (state.Money or 0) - cost)
                        state:ModifyStat("Happiness", -5)
                        state:AddFeed(string.format("🔧 $%d repair bill! Homeownership joys... At least it's fixed.", cost))
                    end
                end,
            },
            {
                text = "Try to fix it yourself",
                effects = {},
                feedText = "DIY mode activated...",
                onResolve = function(state)
                    local smarts = (state.Stats and state.Stats.Smarts) or 50
                    local roll = math.random()
                    
                    if roll < (smarts / 200) + 0.20 then
                        state:ModifyStat("Happiness", 10)
                        state:ModifyStat("Smarts", 2)
                        state.Flags = state.Flags or {}
                        state.Flags.handy = true
                        state:AddFeed("🔧 You fixed it yourself! YouTube tutorials FTW! Saved hundreds!")
                    else
                        state:ModifyStat("Happiness", -10)
                        state.Money = math.max(0, (state.Money or 0) - 600)
                        state:AddFeed("🔧 Made it worse... Had to call emergency repair. $600! Should've called first.")
                    end
                end,
            },
            {
                text = "Ignore it and hope it fixes itself",
                effects = { Happiness = -8 },
                feedText = "🔧 Spoiler: It got worse. Much worse. Living uncomfortably now.",
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- PROPERTY VALUE EVENTS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_value_change",
        title = "Property Market News!",
        emoji = "📈",
        text = "There's been a change in the local real estate market...",
        question = "What happened?",
        minAge = 25, maxAge = 90,
        baseChance = 0.12,  -- REDUCED
        cooldown = 8,       -- INCREASED
        stage = STAGE,
        category = "property",
        tags = { "investment", "real_estate", "market" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            if not ownsProperty(state) then return false, "Need to own property" end
            return true
        end,
        
        choices = {
            {
                text = "Check the news",
                effects = {},
                feedText = "Checking property values...",
                onResolve = function(state)
                    local roll = math.random()
                    
                    if roll < 0.35 then
                        -- Value increased!
                        local increase = math.random(5000, 30000)
                        if state.Assets and state.Assets.Properties and #state.Assets.Properties > 0 then
                            state.Assets.Properties[1].value = (state.Assets.Properties[1].value or 100000) + increase
                        end
                        state:ModifyStat("Happiness", 15)
                        state:AddFeed(string.format("📈 GREAT NEWS! Property value increased by $%d! Smart investment!", increase))
                    elseif roll < 0.65 then
                        -- Stable
                        state:ModifyStat("Happiness", 3)
                        state:AddFeed("📈 Property value holding steady. Stable market.")
                    elseif roll < 0.85 then
                        -- Slight decrease
                        local decrease = math.random(2000, 8000)
                        if state.Assets and state.Assets.Properties and #state.Assets.Properties > 0 then
                            state.Assets.Properties[1].value = math.max(50000, (state.Assets.Properties[1].value or 100000) - decrease)
                        end
                        state:ModifyStat("Happiness", -5)
                        state:AddFeed(string.format("📈 Property value dipped $%d. Market fluctuation. Don't panic.", decrease))
                    else
                        -- Big news
                        local increase = math.random(40000, 80000)
                        if state.Assets and state.Assets.Properties and #state.Assets.Properties > 0 then
                            state.Assets.Properties[1].value = (state.Assets.Properties[1].value or 100000) + increase
                        end
                        state:ModifyStat("Happiness", 25)
                        state:AddFeed(string.format("📈 HOT MARKET! New development nearby skyrocketed your property value by $%d!", increase))
                    end
                end,
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- RENTAL SPECIFIC EVENTS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_rent_increase",
        title = "Rent Increase Notice",
        emoji = "📬",
        text = "Your landlord is raising the rent!",
        textVariants = {
            "Annual rent increase notice arrived.",
            "Landlord says rent is going up next month.",
            "Property management announced higher rent.",
        },
        question = "The rent is going up $100/month. What do you do?",
        minAge = 18, maxAge = 70,
        baseChance = 0.20,  -- REDUCED
        cooldown = 6,       -- INCREASED
        stage = STAGE,
        category = "property",
        tags = { "rent", "housing", "cost" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true, is_dead = true },
        eligibility = function(state)
            -- CRITICAL: Only for renters
            if not state then return false, "No state" end
            local flags = state.Flags or {}
            if flags.in_prison or flags.dead or flags.is_dead then return false, "Invalid state" end
            if not isRenter(state) then return false, "Must be renting" end
            return true
        end,
        
        choices = {
            {
                text = "Accept it - nowhere else to go",
                effects = { Happiness = -5 },
                feedText = "📬 Stuck paying more. Budget tighter now. The joys of renting.",
            },
            {
                text = "Negotiate with the landlord",
                effects = {},
                feedText = "Trying to negotiate...",
                onResolve = function(state)
                    local smarts = (state.Stats and state.Stats.Smarts) or 50
                    local roll = math.random()
                    
                    if roll < (smarts / 200) + 0.15 then
                        state:ModifyStat("Happiness", 8)
                        state:AddFeed("📬 Negotiated! Only $50 increase! Your charm worked!")
                    else
                        state:ModifyStat("Happiness", -3)
                        state:AddFeed("📬 They wouldn't budge. Full increase it is.")
                    end
                end,
            },
            {
                text = "Start looking for a new place",
                effects = { Happiness = -2 },
                feedText = "📬 Time to apartment hunt. This place isn't worth more money.",
                onResolve = function(state)
                    state.Flags = state.Flags or {}
                    state.Flags.apartment_hunting = true
                end,
            },
            {
                text = "Consider buying a home",
                effects = { Happiness = 2 },
                feedText = "📬 Maybe it's time to stop throwing money at rent. House hunting!",
                onResolve = function(state)
                    state.Flags = state.Flags or {}
                    state.Flags.wants_to_buy_home = true
                end,
            },
        },
    },
    
    -- ═══════════════════════════════════════════════════════════════════════════════
    -- CRITICAL FIX: More property-specific events to make ownership meaningful
    -- User complaint: "assets are so messed up nothing happens after purchasing"
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_mortgage_milestone",
        title = "Mortgage Update",
        emoji = "🏠",
        text = "You've been paying your mortgage diligently. A milestone approaches!",
        question = "What milestone did you reach?",
        minAge = 25, maxAge = 75,
        baseChance = 0.25,
        cooldown = 10,
        stage = STAGE,
        category = "property",
        tags = { "mortgage", "milestone", "financial" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            if not ownsProperty(state) then return false, "Must own property" end
            return true
        end,
        
        choices = {
            {
                text = "Halfway done with the mortgage!",
                effects = { Happiness = 15 },
                feedText = "🏠 50% paid off! Light at the end of the tunnel!",
            },
            {
                text = "Just 5 years left!",
                effects = { Happiness = 20 },
                feedText = "🏠 Almost free! Just a few more years of payments!",
            },
            {
                text = "MORTGAGE PAID OFF!",
                effects = { Happiness = 30 },
                setFlags = { mortgage_free = true },
                feedText = "🏠 NO MORE MORTGAGE! You own your home FREE AND CLEAR!",
                onResolve = function(state)
                    state.Flags = state.Flags or {}
                    state.Flags.mortgage_debt = nil
                    state.Flags.mortgage_payment = nil
                    state:AddFeed("🎉 The feeling of owning your home outright is INCREDIBLE!")
                end,
            },
        },
    },
    
    {
        id = "property_package_theft",
        title = "Package Stolen!",
        emoji = "📦",
        text = "You were expecting a delivery, but when you got home... the package was gone! Porch pirates struck!",
        question = "How do you handle this?",
        minAge = 18, maxAge = 80,
        baseChance = 0.20,
        cooldown = 8,
        stage = STAGE,
        category = "property",
        tags = { "theft", "package", "security" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "File a claim with the shipper",
                effects = { Happiness = -5 },
                feedText = "📦 Filed a claim. Hopefully they'll refund or reship.",
                onResolve = function(state)
                    if math.random() < 0.7 then
                        state:ModifyStat("Happiness", 8)
                        state:AddFeed("📦 Claim approved! Replacement on the way!")
                    else
                        state:ModifyStat("Happiness", -5)
                        state:AddFeed("📦 Claim denied. That's $50 gone. Ugh.")
                        state.Money = math.max(0, (state.Money or 0) - 50)
                    end
                end,
            },
            {
                text = "Install a doorbell camera ($150)",
                effects = { Money = -150, Happiness = 5 },
                eligibility = function(state) return (state.Money or 0) >= 150, "💸 Need $150" end,
                setFlags = { has_security_camera = true },
                feedText = "📦 Never again! Got a camera. Will catch them next time!",
            },
            {
                text = "Get a PO Box ($100/year)",
                effects = { Money = -100, Happiness = 3 },
                eligibility = function(state) return (state.Money or 0) >= 100, "💸 Need $100" end,
                setFlags = { has_po_box = true },
                feedText = "📦 All packages go to the PO Box now. Problem solved!",
            },
            {
                text = "Check neighbor's security footage",
                effects = { Happiness = 3 },
                feedText = "📦 Neighbor had footage! Gave it to police. Maybe they'll catch them.",
            },
        },
    },
    
    {
        id = "property_home_appreciation",
        title = "Great News About Your Home!",
        emoji = "📈",
        text = function(state)
            local tier, name = getPropertyTier(state)
            return string.format("A real estate agent called - your %s has appreciated significantly!", name or "home")
        end,
        question = "Your property is worth more than you paid!",
        minAge = 25, maxAge = 80,
        baseChance = 0.15,
        cooldown = 12,
        stage = STAGE,
        category = "property",
        tags = { "real_estate", "investment", "appreciation" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            if not ownsProperty(state) then return false, "Must own property" end
            return true
        end,
        
        choices = {
            {
                text = "Great news! I'm staying put",
                effects = { Happiness = 15 },
                feedText = "📈 Your home is a great investment! Feeling good about life!",
                onResolve = function(state)
                    if state.Assets and state.Assets.Properties and state.Assets.Properties[1] then
                        local appreciation = 1 + math.random(10, 25) / 100
                        state.Assets.Properties[1].value = math.floor((state.Assets.Properties[1].value or 100000) * appreciation)
                    end
                end,
            },
            {
                text = "Maybe it's time to sell and upgrade",
                effects = { Happiness = 8 },
                setFlags = { considering_property_upgrade = true },
                feedText = "📈 With this equity, you could afford something even better...",
            },
            {
                text = "List it on the market!",
                effects = { Happiness = 5 },
                setFlags = { property_listed = true },
                feedText = "📈 Time to cash in on that appreciation! House is listed!",
            },
        },
    },
    
    {
        id = "property_friendly_neighbor",
        title = "Friendly Neighbor",
        emoji = "👋",
        text = "Your neighbor stopped by with some homemade cookies! They seem really nice.",
        question = "How do you respond?",
        minAge = 18, maxAge = 90,
        baseChance = 0.30,
        cooldown = 6,
        stage = STAGE,
        category = "property",
        tags = { "neighbor", "social", "community" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Invite them in for coffee",
                effects = { Happiness = 12 },
                setFlags = { good_neighbor_relationship = true },
                feedText = "👋 You had a lovely chat! New friend in the neighborhood!",
                onResolve = function(state)
                    if math.random() < 0.4 then
                        state.Flags = state.Flags or {}
                        state.Flags.has_helpful_neighbor = true
                        state:AddFeed("👋 They offered to watch your place when you travel! What great neighbors!")
                    end
                end,
            },
            {
                text = "Accept the cookies and chat briefly",
                effects = { Happiness = 8 },
                feedText = "👋 Friendly exchange! Nice to know good people live nearby.",
            },
            {
                text = "Accept politely but keep it short",
                effects = { Happiness = 3 },
                feedText = "👋 You're not really looking for friends. But the cookies were good.",
            },
        },
    },
    
    {
        id = "property_HOA_issue",
        title = "HOA Notice",
        emoji = "📋",
        text = "You got a notice from the HOA. Apparently you're in violation of some obscure rule.",
        question = "What's the issue?",
        minAge = 25, maxAge = 80,
        baseChance = 0.20,
        cooldown = 8,
        stage = STAGE,
        category = "property",
        tags = { "HOA", "rules", "home" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            if not ownsProperty(state) then return false, "Must own property" end
            return true
        end,
        
        choices = {
            {
                text = "Your grass is 0.5 inches too tall ($50 fine)",
                effects = { Money = -50, Happiness = -8 },
                feedText = "📋 Seriously?! Half an inch?! This HOA is ridiculous!",
            },
            {
                text = "Wrong color trash bins ($100 fine)",
                effects = { Money = -100, Happiness = -10 },
                feedText = "📋 They have approved trash bin COLORS?! What is this place?!",
            },
            {
                text = "Holiday decorations up too long",
                effects = { Happiness = -5 },
                feedText = "📋 Okay, maybe Christmas decorations in March was pushing it...",
            },
            {
                text = "Fight the fine at the next meeting",
                effects = { Happiness = 5 },
                feedText = "📋 You're attending the next HOA meeting to dispute this nonsense!",
                onResolve = function(state)
                    if math.random() < 0.4 then
                        state:ModifyStat("Happiness", 10)
                        state:AddFeed("📋 You won! Fine overturned! HOA meeting victory!")
                    else
                        state:ModifyStat("Happiness", -5)
                        state.Money = math.max(0, (state.Money or 0) - 75)
                        state:AddFeed("📋 Lost the fight. $75 fine stands. HOA is the worst.")
                    end
                end,
            },
        },
    },
    
    {
        id = "property_power_outage",
        title = "Power Outage!",
        emoji = "⚡",
        text = "The power went out! It's been hours and no sign of it coming back.",
        question = "How do you handle the blackout?",
        minAge = 18, maxAge = 90,
        baseChance = 0.15,
        cooldown = 10,
        stage = STAGE,
        category = "property",
        tags = { "power", "emergency", "home" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Light candles and wait it out",
                effects = { Happiness = 3 },
                feedText = "⚡ Romantic candlelit evening! Made the best of it.",
                onResolve = function(state)
                    if math.random() < 0.5 then
                        local spoilage = math.random(50, 150)
                        state.Money = math.max(0, (state.Money or 0) - spoilage)
                        state:AddFeed(string.format("⚡ Power came back but food spoiled. Lost $%d in groceries.", spoilage))
                    else
                        state:AddFeed("⚡ Power came back after a few hours. No major losses!")
                    end
                end,
            },
            {
                text = "Go to a hotel for the night ($100)",
                effects = { Money = -100, Happiness = 5 },
                eligibility = function(state) return (state.Money or 0) >= 100, "💸 Need $100" end,
                feedText = "⚡ Mini staycation! Hotel has power, AC, and room service!",
            },
            {
                text = "Consider getting a generator ($800)",
                effects = { Money = -800, Happiness = 8 },
                eligibility = function(state) return (state.Money or 0) >= 800, "💸 Need $800" end,
                setFlags = { has_generator = true },
                feedText = "⚡ Bought a generator. Never being powerless again!",
            },
        },
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- HOME UPGRADES & RENOVATION CHAIN
    -- Multi-step: Plan -> Execute -> Complete
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_renovation_full",
        title = "Major Home Renovation Project",
        emoji = "🔨",
        textVariants = {
            "You've been watching those home renovation shows and getting ideas. Your place could use some love.",
            "A contractor friend offered you a discount on renovations. This could seriously boost your property value!",
            "The kitchen is outdated, the bathroom needs work, and the paint is peeling. Time for some upgrades?",
            "Your neighbor just renovated and their home value jumped 30%! Maybe it's time for you too?",
        },
        text = "Your home could use some upgrades. Renovations could increase your property value and quality of life.",
        question = "🔨 What renovation do you want to do?",
        minAge = 22, maxAge = 80,
        baseChance = 0.20,
        cooldown = 5,
        stage = STAGE,
        category = "property",
        tags = { "renovation", "upgrade", "home", "improvement" },
        blockedByFlags = { in_prison = true, incarcerated = true, homeless = true, renovation_in_progress = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return ownsProperty(state) -- Must OWN, not rent
        end,

        choices = {
            {
                text = "🍳 Kitchen Remodel ($15,000)",
                effects = {},
                feedText = "Starting the kitchen renovation...",
                eligibility = function(state) return (state.Money or 0) >= 15000, "💸 Need $15,000 for kitchen remodel" end,
                onResolve = function(state)
                    state.Money = math.max(0, (state.Money or 0) - 15000)
                    state.Flags = state.Flags or {}
                    state.Flags.renovation_in_progress = true
                    state.Flags.renovation_type = "kitchen"
                    state.Flags.renovation_cost = 15000
                    
                    -- Schedule completion
                    state.PendingStoryArcs = state.PendingStoryArcs or {}
                    state.PendingStoryArcs["renovation"] = {
                        eventId = "property_renovation_progress",
                        targetAge = (state.Age or 0) + 1,
                        cliffhangerMessage = "🔨 Kitchen renovation in progress! Dust everywhere, eating takeout...",
                        scheduledAt = state.Age,
                    }
                    state.Flags.has_pending_story = true
                    state:ModifyStat("Happiness", -3)
                    state:AddFeed("🍳 Kitchen renovation started! Living with a microwave and paper plates for now. The dust is EVERYWHERE.")
                end,
            },
            {
                text = "🛁 Bathroom Upgrade ($8,000)",
                effects = {},
                feedText = "Upgrading the bathroom...",
                eligibility = function(state) return (state.Money or 0) >= 8000, "💸 Need $8,000 for bathroom upgrade" end,
                onResolve = function(state)
                    state.Money = math.max(0, (state.Money or 0) - 8000)
                    state.Flags = state.Flags or {}
                    state.Flags.renovation_in_progress = true
                    state.Flags.renovation_type = "bathroom"
                    state.Flags.renovation_cost = 8000
                    
                    state.PendingStoryArcs = state.PendingStoryArcs or {}
                    state.PendingStoryArcs["renovation"] = {
                        eventId = "property_renovation_progress",
                        targetAge = (state.Age or 0) + 1,
                        scheduledAt = state.Age,
                    }
                    state.Flags.has_pending_story = true
                    state:AddFeed("🛁 Bathroom renovation underway! Using the gym shower for the next few weeks. Glamorous.")
                end,
            },
            {
                text = "🏡 Full Home Makeover ($40,000)",
                effects = {},
                feedText = "Going all in...",
                eligibility = function(state) return (state.Money or 0) >= 40000, "💸 Need $40,000 for full renovation" end,
                onResolve = function(state)
                    state.Money = math.max(0, (state.Money or 0) - 40000)
                    state.Flags = state.Flags or {}
                    state.Flags.renovation_in_progress = true
                    state.Flags.renovation_type = "full"
                    state.Flags.renovation_cost = 40000
                    
                    state.PendingStoryArcs = state.PendingStoryArcs or {}
                    state.PendingStoryArcs["renovation"] = {
                        eventId = "property_renovation_progress",
                        targetAge = (state.Age or 0) + 1,
                        scheduledAt = state.Age,
                    }
                    state.Flags.has_pending_story = true
                    state:AddFeed("🏡 FULL HOME MAKEOVER! Living in a hotel while they gut the place. This better be worth it!")
                end,
            },
            {
                text = "🚫 Not now - too expensive",
                effects = { Happiness = -2 },
                feedText = "Maybe next year...",
            },
        },
    },

    -- Renovation Progress Event
    {
        id = "property_renovation_progress",
        title = "🔨 Renovation Update!",
        emoji = "🔨",
        text = function(state)
            local renoType = (state.Flags and state.Flags.renovation_type) or "home"
            local scenarios = {
                kitchen = "The kitchen renovation is underway! The contractor found some issues behind the walls. Plumbing needs extra work. They need to know how you want to proceed.",
                bathroom = "Bathroom renovation hit a snag! They found water damage behind the tiles. It needs to be addressed before they can continue.",
                full = "The full home renovation is a MASSIVE project! Workers everywhere, decisions to make every day. The contractor needs you to make some choices about materials.",
            }
            return scenarios[renoType] or "Your renovation is in progress! The contractor needs your input."
        end,
        question = "🔨 How do you handle the renovation challenges?",
        category = "property",
        weight = 25,
        baseChance = 0.99,
        minAge = 22,
        storyArcId = "renovation",
        storyArcStep = 2,
        storyArcTotal = 3,
        requiresFlags = { renovation_in_progress = true },
        blockedByFlags = { in_prison = true },
        choices = function(state)
            local renoType = (state.Flags and state.Flags.renovation_type) or "kitchen"
            local baseCost = (state.Flags and state.Flags.renovation_cost) or 10000
            local extraCost = math.floor(baseCost * 0.3)
            
            return {
                {
                    text = "💰 Fix it right - spend the extra ($" .. extraCost .. ")",
                    effects = {},
                    feedText = "Doing it properly...",
                    eligibility = function(s) return (s.Money or 0) >= extraCost, "💸 Need $" .. extraCost end,
                    onResolve = function(s)
                        s.Money = math.max(0, (s.Money or 0) - extraCost)
                        s.Flags = s.Flags or {}
                        s.Flags.renovation_quality = "premium"
                        s.PendingStoryArcs = s.PendingStoryArcs or {}
                        s.PendingStoryArcs["renovation"] = {
                            eventId = "property_renovation_complete",
                            targetAge = s.Age or 0,
                            scheduledAt = s.Age,
                        }
                        s.Flags.has_pending_story = true
                        s:AddFeed("💰 Spent the extra money to do it right! Premium materials, expert work. This is going to look AMAZING.")
                    end,
                },
                {
                    text = "🤷 Just patch it up and move on",
                    effects = {},
                    feedText = "Keeping costs down...",
                    onResolve = function(s)
                        s.Flags = s.Flags or {}
                        s.Flags.renovation_quality = "basic"
                        s.PendingStoryArcs = s.PendingStoryArcs or {}
                        s.PendingStoryArcs["renovation"] = {
                            eventId = "property_renovation_complete",
                            targetAge = s.Age or 0,
                            scheduledAt = s.Age,
                        }
                        s.Flags.has_pending_story = true
                        s:AddFeed("🤷 Going with the cheaper fix. It'll work for now. Hopefully no problems later...")
                    end,
                },
                {
                    text = "😡 Fire the contractor and DIY it",
                    effects = { Health = -5 },
                    feedText = "Doing it yourself...",
                    onResolve = function(s)
                        s.Flags = s.Flags or {}
                        s.Flags.renovation_quality = "diy"
                        s.PendingStoryArcs = s.PendingStoryArcs or {}
                        s.PendingStoryArcs["renovation"] = {
                            eventId = "property_renovation_complete",
                            targetAge = s.Age or 0,
                            scheduledAt = s.Age,
                        }
                        s.Flags.has_pending_story = true
                        s:AddFeed("😡 Fired the contractor! YouTube tutorials are your guide now. How hard can it be?")
                    end,
                },
            }
        end,
    },

    -- Renovation Complete
    {
        id = "property_renovation_complete",
        title = "🎉 Renovation Complete!",
        emoji = "🎉",
        text = function(state)
            local quality = (state.Flags and state.Flags.renovation_quality) or "basic"
            local renoType = (state.Flags and state.Flags.renovation_type) or "kitchen"
            
            if quality == "premium" then
                return "THE RENOVATION IS DONE! And it looks INCREDIBLE! Premium materials, expert craftsmanship. Your home has been transformed. Property value just skyrocketed!"
            elseif quality == "diy" then
                return "Your DIY renovation is... done? Some things look great. Some things look... creative. The cabinet door falls off when you open it. But hey, you BUILT that! With your own hands!"
            else
                return "The renovation is finished! It looks good - not magazine-worthy, but a solid improvement. Functional and clean."
            end
        end,
        question = "🎉 How's the finished product?",
        category = "property",
        weight = 25,
        baseChance = 0.99,
        minAge = 22,
        isMilestone = true,
        storyArcId = "renovation",
        storyArcStep = 3,
        storyArcTotal = 3,
        requiresFlags = { renovation_in_progress = true },
        choices = function(state)
            local quality = (state.Flags and state.Flags.renovation_quality) or "basic"
            local renoType = (state.Flags and state.Flags.renovation_type) or "kitchen"
            
            local valueIncrease = 0
            local happinessGain = 0
            if quality == "premium" then
                valueIncrease = renoType == "full" and 80000 or (renoType == "kitchen" and 25000 or 15000)
                happinessGain = 20
            elseif quality == "basic" then
                valueIncrease = renoType == "full" and 30000 or (renoType == "kitchen" and 10000 or 5000)
                happinessGain = 10
            else -- DIY
                valueIncrease = renoType == "full" and 15000 or (renoType == "kitchen" and 5000 or 2000)
                happinessGain = 8
            end
            
            return {
                {
                    text = "😍 Love it! Best investment ever!",
                    effects = { Happiness = happinessGain },
                    feedText = "🎉 Home renovation complete!",
                    onResolve = function(s)
                        s.Flags = s.Flags or {}
                        s.Flags.renovation_in_progress = nil
                        s.Flags.renovation_type = nil
                        s.Flags.renovation_cost = nil
                        s.Flags.renovation_quality = nil
                        s.Flags.home_upgraded = true
                        s.Flags.renovations_done = (s.Flags.renovations_done or 0) + 1
                        
                        -- Increase property value
                        if s.Assets and s.Assets.Properties and #s.Assets.Properties > 0 then
                            s.Assets.Properties[1].value = (s.Assets.Properties[1].value or 0) + valueIncrease
                        end
                        
                        if s.PendingStoryArcs then s.PendingStoryArcs["renovation"] = nil end
                        s:AddFeed(string.format("🎉 RENOVATION COMPLETE! Property value increased by $%d! Home is beautiful!", valueIncrease))
                    end,
                },
                {
                    text = "🤔 It's okay... could be better",
                    effects = { Happiness = math.floor(happinessGain * 0.5) },
                    feedText = "It's an improvement at least.",
                    onResolve = function(s)
                        s.Flags = s.Flags or {}
                        s.Flags.renovation_in_progress = nil
                        s.Flags.renovation_type = nil
                        s.Flags.renovation_cost = nil
                        s.Flags.renovation_quality = nil
                        
                        if s.Assets and s.Assets.Properties and #s.Assets.Properties > 0 then
                            s.Assets.Properties[1].value = (s.Assets.Properties[1].value or 0) + math.floor(valueIncrease * 0.7)
                        end
                        
                        if s.PendingStoryArcs then s.PendingStoryArcs["renovation"] = nil end
                        s:AddFeed("🤔 Renovation done. Not perfect but an improvement. Living with it.")
                    end,
                },
            }
        end,
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- HOME MAINTENANCE / REPAIR EVENTS
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_major_repair",
        title = "Major Home Repair Needed!",
        emoji = "🔧",
        textVariants = {
            "The roof is leaking badly! Water damage is spreading and it needs immediate attention.",
            "The furnace died in the middle of winter! You need heat ASAP.",
            "A pipe burst in the basement! Water everywhere. Emergency plumber needed!",
            "The foundation has cracks! A structural engineer says it needs immediate repair.",
            "Termites! The pest inspector found extensive damage. Treatment and repair needed urgently.",
            "The electrical panel is sparking. Fire hazard! An electrician needs to fix this NOW.",
        },
        text = "Your home needs a major repair! This can't wait - it's urgent and expensive.",
        question = "🔧 This needs to be fixed. How do you approach it?",
        minAge = 22, maxAge = 90,
        baseChance = 0.15,
        cooldown = 6,
        stage = STAGE,
        category = "property",
        tags = { "repair", "maintenance", "emergency", "home" },
        blockedByFlags = { in_prison = true, homeless = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return ownsProperty(state)
        end,
        choices = {
            {
                text = "💰 Hire a professional ($3,000-$8,000)",
                effects = {},
                feedText = "Calling in the pros...",
                eligibility = function(state) return (state.Money or 0) >= 3000, "💸 Need at least $3,000" end,
                onResolve = function(state)
                    local cost = math.random(3000, 8000)
                    state.Money = math.max(0, (state.Money or 0) - cost)
                    state:ModifyStat("Happiness", 5)
                    state:AddFeed(string.format("🔧 Professional repair done! Cost $%d but the job is done right. Peace of mind!", cost))
                    state.Flags = state.Flags or {}
                    state.Flags.home_well_maintained = true
                end,
            },
            {
                text = "🔧 Try to DIY it (risky!)",
                effects = { Health = -3 },
                feedText = "Breaking out the tool box...",
                onResolve = function(state)
                    local smarts = (state.Stats and state.Stats.Smarts) or 50
                    local roll = math.random(1, 100)
                    local successChance = 25 + (smarts / 3)
                    
                    if roll <= successChance then
                        state:ModifyStat("Happiness", 10)
                        state:ModifyStat("Smarts", 3)
                        state:AddFeed("🔧 You fixed it yourself! Saved thousands! YouTube university for the win!")
                        state.Flags = state.Flags or {}
                        state.Flags.handy_homeowner = true
                    else
                        local extraCost = math.random(2000, 6000)
                        state.Money = math.max(0, (state.Money or 0) - extraCost)
                        state:ModifyStat("Happiness", -10)
                        state:AddFeed(string.format("🔧 DIY DISASTER! Made it worse! Had to call a pro anyway. Cost $%d PLUS parts. Should've called them first.", extraCost))
                    end
                end,
            },
            {
                text = "😬 Ignore it and hope for the best",
                effects = { Happiness = -5 },
                feedText = "Living with it...",
                onResolve = function(state)
                    local roll = math.random(1, 100)
                    if roll <= 40 then
                        state:AddFeed("😬 It's getting worse. You can't ignore this much longer.")
                        state.Flags = state.Flags or {}
                        state.Flags.deferred_maintenance = true
                    else
                        local damage = math.random(5000, 15000)
                        state.Money = math.max(0, (state.Money or 0) - damage)
                        state:ModifyStat("Happiness", -15)
                        state:AddFeed(string.format("😬 Ignoring it was a TERRIBLE idea! The problem got 10x worse. Emergency repair cost $%d! Never ignore home issues!", damage))
                    end
                end,
            },
        },
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- HOME SECURITY UPGRADE
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_security_upgrade",
        title = "Home Security Options",
        emoji = "🔐",
        text = "You've been thinking about upgrading your home security. There have been some break-ins in the neighborhood lately.",
        question = "🔐 How much security do you want?",
        minAge = 22, maxAge = 80,
        baseChance = 0.12,
        cooldown = 12,
        stage = STAGE,
        category = "property",
        tags = { "security", "upgrade", "safety" },
        blockedByFlags = { in_prison = true, homeless = true, home_security_max = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return ownsProperty(state)
        end,
        choices = {
            {
                text = "🔒 Basic alarm system ($500)",
                effects = { Money = -500, Happiness = 5 },
                eligibility = function(state) return (state.Money or 0) >= 500, "💸 Need $500" end,
                setFlags = { alarm_system = true, home_security = true },
                feedText = "🔐 Basic alarm installed! Beep boop, you're protected!",
            },
            {
                text = "📷 Full camera system ($2,000)",
                effects = { Money = -2000, Happiness = 8 },
                eligibility = function(state) return (state.Money or 0) >= 2000, "💸 Need $2,000" end,
                setFlags = { alarm_system = true, home_security = true, security_cameras = true },
                feedText = "🔐 Full security camera system installed! You can check feeds from your phone!",
            },
            {
                text = "🏰 Maximum security ($10,000)",
                effects = { Money = -10000, Happiness = 15 },
                eligibility = function(state) return (state.Money or 0) >= 10000, "💸 Need $10,000" end,
                setFlags = { alarm_system = true, home_security = true, security_cameras = true, home_security_max = true, reinforced_doors = true },
                feedText = "🔐 FORTRESS! Motion sensors, cameras, reinforced doors, smart locks, panic room. NOBODY is getting in!",
            },
            {
                text = "🤷 Nah, I'll risk it",
                effects = {},
                feedText = "Living dangerously...",
            },
        },
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- SMART HOME UPGRADE
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "property_smart_home",
        title = "Smart Home Technology",
        emoji = "🤖",
        text = "Smart home technology is getting really affordable. Voice-controlled lights, automated thermostats, smart locks...",
        question = "🤖 Upgrade to a smart home?",
        minAge = 22, maxAge = 70,
        baseChance = 0.12,
        cooldown = 15,
        stage = STAGE,
        category = "property",
        tags = { "smart_home", "technology", "upgrade" },
        blockedByFlags = { in_prison = true, homeless = true, smart_home_installed = true },
        eligibility = function(state)
            local canTrigger, reason = masterPropertyEligibility(state)
            if not canTrigger then return false, reason end
            return ownsProperty(state)
        end,
        choices = {
            {
                text = "🤖 Full smart home package ($5,000)",
                effects = { Money = -5000, Happiness = 15 },
                eligibility = function(state) return (state.Money or 0) >= 5000, "💸 Need $5,000" end,
                setFlags = { smart_home_installed = true, home_automated = true },
                feedText = "🤖 'Alexa, I'm home!' Lights come on, music plays, thermostat adjusts. Living in the FUTURE!",
                onResolve = function(state)
                    if state.Assets and state.Assets.Properties and #state.Assets.Properties > 0 then
                        state.Assets.Properties[1].value = (state.Assets.Properties[1].value or 0) + 8000
                    end
                    state:AddFeed("🤖 Smart home installed! Property value increased by $8,000! Everything is automated!")
                end,
            },
            {
                text = "💡 Just smart lights and thermostat ($500)",
                effects = { Money = -500, Happiness = 5 },
                eligibility = function(state) return (state.Money or 0) >= 500, "💸 Need $500" end,
                setFlags = { smart_lights = true },
                feedText = "🤖 Smart lights and thermostat! Voice-controlled ambiance!",
            },
            {
                text = "🚫 Too techy for me",
                effects = {},
                feedText = "Keeping it old school.",
            },
        },
    },
}

return PropertyEvents
