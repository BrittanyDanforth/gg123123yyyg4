--[[
    Vehicle Events - CRITICAL FIX #932
    Car-based events that depend on what vehicle you own
    Includes: Racing, traffic incidents, customization, road trips, breakdowns
    
    CRITICAL: These events ONLY trigger when player owns a vehicle!
    All events have proper eligibility checks to prevent random popups.
    
    Vehicle quality tiers:
    - Economy: Old beaters, basic cars (value < 15000)
    - Standard: Normal cars (value 15000-40000)
    - Sport: Fast cars, sports cars (value 40000-100000)
    - Luxury: Premium vehicles (value 100000-250000)
    - Exotic: Supercars, hypercars (value 250000+)
]]

local VehicleEvents = {}

-- Stage for event system
local STAGE = "vehicle"

-- Helper function to get player's best vehicle and tier
local function getPlayerVehicle(state)
    if not state then return nil, nil end
    if not state.Assets or not state.Assets.Vehicles then
        return nil, nil
    end
    
    local vehicles = state.Assets.Vehicles
    if type(vehicles) ~= "table" or #vehicles == 0 then
        return nil, nil
    end
    
    -- Find the best/most valuable vehicle
    local bestVehicle = vehicles[1]
    if not bestVehicle then return nil, nil end
    
    for _, v in ipairs(vehicles) do
        if v and v.value and bestVehicle.value and v.value > bestVehicle.value then
            bestVehicle = v
        end
    end
    
    -- Determine tier
    local value = bestVehicle.value or bestVehicle.price or 10000
    local tier = "economy"
    if value >= 250000 then
        tier = "exotic"
    elseif value >= 100000 then
        tier = "luxury"
    elseif value >= 40000 then
        tier = "sport"
    elseif value >= 15000 then
        tier = "standard"
    end
    
    return bestVehicle, tier
end

-- CRITICAL: Check if player ACTUALLY has a car before showing ANY vehicle event
local function hasVehicle(state)
    if not state then return false end
    
    local flags = state.Flags or {}
    
    -- Check flags first
    if flags.has_car or flags.owns_car or flags.has_vehicle or flags.has_first_car then
        -- Double-check that they actually have a vehicle in Assets
        if state.Assets and state.Assets.Vehicles then
            if type(state.Assets.Vehicles) == "table" and #state.Assets.Vehicles > 0 then
                return true
            end
        end
        -- If flag is set but no vehicle in Assets, still allow (they might have bought recently)
        return true
    end
    
    -- Check Assets.Vehicles directly
    if state.Assets and state.Assets.Vehicles then
        if type(state.Assets.Vehicles) == "table" and #state.Assets.Vehicles > 0 then
            return true
        end
    end
    
    return false
end

-- CRITICAL: Master eligibility check that ALL vehicle events must pass
local function masterVehicleEligibility(state)
    if not state then return false, "No state" end
    
    -- Must have a vehicle
    if not hasVehicle(state) then
        return false, "No vehicle owned"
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
    
    -- Must be old enough to drive (16+)
    local age = state.Age or 0
    if age < 16 then
        return false, "Too young to drive"
    end
    
    return true, nil
end

VehicleEvents.events = {
    -- ══════════════════════════════════════════════════════════════════════════════
    -- RACING EVENTS - Outcomes depend on car quality!
    -- CRITICAL: All events check masterVehicleEligibility to prevent wrong triggers
    -- NOTE: Basic street race challenge is in AssetEvents (street_race_invitation)
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_organized_race",
        title = "Underground Racing Event",
        emoji = "🏁",
        text = "You hear about an underground street racing event happening tonight. Big money on the line.",
        question = "Entry fee is $500. Your car determines your class. Join?",
        minAge = 18, maxAge = 50,
        baseChance = 0.15,  -- REDUCED: Rare event
        cooldown = 8,       -- INCREASED: Don't spam
        stage = STAGE,
        category = "vehicle",
        tags = { "racing", "underground", "gambling", "risk" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            if (state.Money or 0) < 500 then return false, "Need $500 entry fee" end
            return true
        end,
        
        choices = {
            {
                text = "Enter the race! ($500)",
                effects = { Money = -500 },
                feedText = "You pay the entry fee and line up...",
                eligibility = function(state) return (state.Money or 0) >= 500, "💸 Need $500 for race entry fee" end,
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vehicleName = vehicle and vehicle.name or "your car"
                    local perfTier = vehicle and vehicle.performanceTier or 0
                    local condition = vehicle and vehicle.condition or 50
                    local roll = math.random()
                    
                    -- Prize pool varies by car value tier
                    local prizePool = 2000
                    local winChance = 0.15 -- Base chance
                    
                    if tier == "exotic" then prizePool = 15000
                    elseif tier == "luxury" then prizePool = 8000
                    elseif tier == "sport" then prizePool = 5000
                    elseif tier == "standard" then prizePool = 3000
                    else prizePool = 1500 end
                    
                    -- CRITICAL: Performance upgrades ACTUALLY matter for racing!
                    -- Each performance tier adds 8% win chance
                    winChance = winChance + (perfTier * 0.08)
                    -- Car value tier also helps
                    if tier == "exotic" then winChance = winChance + 0.20
                    elseif tier == "luxury" then winChance = winChance + 0.12
                    elseif tier == "sport" then winChance = winChance + 0.08
                    elseif tier == "standard" then winChance = winChance + 0.04
                    end
                    -- Low condition cars perform worse
                    if condition < 30 then winChance = winChance - 0.15
                    elseif condition < 50 then winChance = winChance - 0.05
                    end
                    -- Cap win chance
                    winChance = math.min(0.65, math.max(0.05, winChance))
                    
                    -- Racing wears on the car
                    if vehicle then vehicle.condition = math.max(0, (vehicle.condition or 50) - 5) end
                    
                    -- CRITICAL FIX: Use independent rolls for placement to avoid
                    -- broken probability scaling (winChance*2 could exceed 1.0)
                    if roll < winChance then
                        -- First place!
                        state.Money = (state.Money or 0) + prizePool
                        state:ModifyStat("Happiness", 25)
                        state.Flags = state.Flags or {}
                        state.Flags.street_racer = true
                        state.Flags.race_champion = true
                        state:AddFeed(string.format("🏁 FIRST PLACE! %s DOMINATED! Won $%d! You're the champion!", vehicleName, prizePool))
                    elseif roll < winChance + 0.15 then
                        -- Second place (always 15% band above win chance)
                        local secondPrize = math.floor(prizePool * 0.4)
                        state.Money = (state.Money or 0) + secondPrize
                        state:ModifyStat("Happiness", 12)
                        state:AddFeed(string.format("🏁 Second place! %s almost won! Took home $%d. Next time!", vehicleName, secondPrize))
                    elseif roll < winChance + 0.25 then
                        -- Third place (10% band)
                        local thirdPrize = math.floor(prizePool * 0.2)
                        state.Money = (state.Money or 0) + thirdPrize
                        state:ModifyStat("Happiness", 5)
                        state:AddFeed(string.format("🏁 Third place. %s did okay. Won $%d. Need upgrades!", vehicleName, thirdPrize))
                    elseif roll < 0.92 then
                        -- Didn't place
                        state:ModifyStat("Happiness", -8)
                        state:AddFeed(string.format("🏁 Didn't place. %s couldn't keep up. Lost the entry fee!", vehicleName))
                    else
                        -- Police raid! (always 8% chance regardless of skill)
                        state:ModifyStat("Happiness", -15)
                        state.Money = math.max(0, (state.Money or 0) - 1000)
                        state.Flags = state.Flags or {}
                        state.Flags.arrested_racing = true
                        state:AddFeed("🏁 POLICE RAID! Everyone scattered! Lost your entry fee + $1000 fine! Close call!")
                    end
                end,
            },
            {
                text = "Watch from the sidelines",
                effects = { Happiness = 5 },
                feedText = "🏁 You watched the races. Exciting! Maybe next time you'll enter.",
            },
            {
                text = "Not my scene - too risky",
                effects = {},
                feedText = "🏁 Illegal racing isn't worth the risk. Good call.",
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- TRAFFIC INCIDENTS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_road_rage",
        title = "Road Rage Incident",
        emoji = "😡",
        text = "Someone cut you off dangerously in traffic and then brake-checked you!",
        textVariants = {
            "A driver nearly hit you then flipped you off!",
            "Someone honked at you aggressively for no reason!",
            "A road rager is tailgating you and flashing their lights!",
            "Another driver is screaming obscenities at you through their window!",
        },
        question = "How do you respond?",
        minAge = 18, maxAge = 70,
        baseChance = 0.20,  -- REDUCED
        cooldown = 6,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "traffic", "conflict", "anger" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Confront them angrily",
                effects = {},
                feedText = "You roll down your window...",
                onResolve = function(state)
                    local roll = math.random()
                    if roll < 0.30 then
                        -- They back down
                        state:ModifyStat("Happiness", 5)
                        state:AddFeed("😡 They backed off! Your intimidation worked! Felt good!")
                    elseif roll < 0.60 then
                        -- Shouting match
                        state:ModifyStat("Happiness", -5)
                        state:ModifyStat("Health", -2)
                        state:AddFeed("😡 Ugly shouting match. Blood pressure through the roof. Not worth it.")
                    elseif roll < 0.85 then
                        -- They have a weapon/threaten
                        state:ModifyStat("Happiness", -10)
                        state:ModifyStat("Health", -3)
                        state:AddFeed("😡 They pulled something from their car! You sped away terrified! Never again!")
                    else
                        -- Physical altercation
                        state:ModifyStat("Happiness", -15)
                        state:ModifyStat("Health", -15)
                        state.Money = math.max(0, (state.Money or 0) - 500)
                        state:AddFeed("😡 It got physical! Fight in the street! Medical bills and regret!")
                    end
                end,
            },
            {
                text = "Take a deep breath and ignore them",
                effects = { Happiness = 3 },
                feedText = "😡 You let it go. Not worth ruining your day over bad drivers.",
            },
            {
                text = "Call the police non-emergency line",
                effects = { Happiness = 2 },
                feedText = "😡 You reported the dangerous driver. Did your civic duty.",
            },
            {
                text = "Change lanes and get away from them",
                effects = { Happiness = 1 },
                feedText = "😡 Smart move. Distance yourself from crazy drivers.",
            },
        },
    },
    
    {
        id = "vehicle_fender_bender",
        title = "Fender Bender!",
        emoji = "💥",
        text = "Someone just rear-ended you at a red light!",
        textVariants = {
            "A distracted driver just hit your car from behind!",
            "You were stopped and WHAM - someone hit you!",
            "Some idiot on their phone just rear-ended you!",
        },
        question = "What do you do?",
        minAge = 18, maxAge = 80,
        baseChance = 0.15,  -- REDUCED
        cooldown = 7,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "accident", "insurance", "traffic" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Exchange insurance info properly",
                effects = {},
                feedText = "Exchanging information...",
                onResolve = function(state)
                    local roll = math.random()
                    -- CRITICAL FIX: Actually damage vehicle condition on fender benders!
                    -- BUG: Accidents only cost money but never reduced car condition stat
                    local vehicle = state.Assets and state.Assets.Vehicles and state.Assets.Vehicles[1]
                    if vehicle and type(vehicle.condition) == "number" then
                        vehicle.condition = math.max(0, vehicle.condition - math.random(5, 15))
                    end
                    if roll < 0.60 then
                        -- Insurance covers it
                        state:ModifyStat("Happiness", -3)
                        state:AddFeed("💥 Minor damage but insurance covered it. Annoying hassle but resolved.")
                    elseif roll < 0.85 then
                        -- Some out of pocket
                        state:ModifyStat("Happiness", -8)
                        state.Money = math.max(0, (state.Money or 0) - 250)
                        state:AddFeed("💥 Insurance only covered part. $250 deductible. Frustrating day.")
                    else
                        -- They were uninsured
                        state:ModifyStat("Happiness", -12)
                        state.Money = math.max(0, (state.Money or 0) - 1500)
                        state:AddFeed("💥 They had no insurance! Had to pay $1500 for repairs yourself! Infuriating!")
                    end
                end,
            },
            {
                text = "Get upset and yell at them",
                effects = { Happiness = -5, Health = -2 },
                feedText = "💥 You lost your temper. Made the situation worse. Stressful day.",
            },
            {
                text = "Stay calm, take photos, document everything",
                effects = { Happiness = 2 },
                feedText = "💥 You handled it like a pro. Documentation saved you hassle later.",
            },
        },
    },
    
    -- NOTE: Car breakdown event is in Adult.lua (car_breakdown)
    -- NOTE: Keeping this section but referencing the main file
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- ROADSIDE ASSISTANCE EVENTS - Alternative scenarios for vehicle issues
    -- These complement existing breakdown events in other files
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_tow_needed",
        title = "Car Broke Down!",
        emoji = "🔧",
        text = "Your car suddenly died on the side of the road!",
        textVariants = {
            "Smoke is coming from under the hood!",
            "Your car is making terrible grinding noises and won't start!",
            "The engine light came on and the car just... stopped.",
            "You're stranded on the highway with a dead car!",
        },
        question = "What do you do?",
        minAge = 18, maxAge = 80,
        baseChance = 0.18,  -- REDUCED
        cooldown = 7,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "breakdown", "repair", "emergency" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Call a tow truck and mechanic",
                effects = {},
                feedText = "Waiting for the tow truck...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vehicleName = vehicle and vehicle.name or "your car"
                    local roll = math.random()
                    
                    -- Repair costs vary by vehicle tier (expensive cars = expensive repairs)
                    local baseCost = 200
                    if tier == "exotic" then baseCost = 2000
                    elseif tier == "luxury" then baseCost = 800
                    elseif tier == "sport" then baseCost = 500
                    elseif tier == "standard" then baseCost = 300
                    end
                    
                    if roll < 0.40 then
                        -- Minor fix - restores some condition
                        local cost = math.floor(baseCost * 0.5)
                        state.Money = math.max(0, (state.Money or 0) - cost)
                        state:ModifyStat("Happiness", -3)
                        if vehicle then vehicle.condition = math.min(100, (vehicle.condition or 50) + 10) end
                        state:AddFeed(string.format("🔧 Just a loose hose on %s. $%d to fix. Back on the road!", vehicleName, cost))
                    elseif roll < 0.75 then
                        -- Moderate repair - restores condition
                        local cost = baseCost
                        state.Money = math.max(0, (state.Money or 0) - cost)
                        state:ModifyStat("Happiness", -8)
                        if vehicle then vehicle.condition = math.min(100, (vehicle.condition or 50) + 15) end
                        state:AddFeed(string.format("🔧 Starter motor failure on %s. $%d for replacement. Running again!", vehicleName, cost))
                    else
                        -- Major repair - restores condition but expensive
                        local cost = math.floor(baseCost * 2)
                        state.Money = math.max(0, (state.Money or 0) - cost)
                        state:ModifyStat("Happiness", -15)
                        if vehicle then vehicle.condition = math.min(100, (vehicle.condition or 50) + 20) end
                        state:AddFeed(string.format("🔧 Timing chain failure on %s! $%d for full rebuild! Consider maintenance...", vehicleName, cost))
                    end
                end,
            },
            {
                text = "Try to fix it yourself",
                effects = {},
                feedText = "Looking under the hood...",
                onResolve = function(state)
                    local vehicle = getPlayerVehicle(state)
                    local vehicleName = vehicle and vehicle.name or "your car"
                    local smarts = (state.Stats and state.Stats.Smarts) or 50
                    local roll = math.random()
                    local canFix = roll < (smarts / 150) -- Smarter = better chance
                    
                    if canFix then
                        state:ModifyStat("Happiness", 8)
                        state:ModifyStat("Smarts", 2)
                        state.Flags = state.Flags or {}
                        state.Flags.car_mechanic = true
                        state.Flags.car_mechanic_skills = true
                        if vehicle then vehicle.condition = math.min(100, (vehicle.condition or 50) + 8) end
                        state:AddFeed(string.format("🔧 Fixed %s yourself! Loose battery terminal. Saved money and learned something!", vehicleName))
                    else
                        state:ModifyStat("Happiness", -10)
                        state:ModifyStat("Health", -2)
                        state.Money = math.max(0, (state.Money or 0) - 400)
                        if vehicle then vehicle.condition = math.max(0, (vehicle.condition or 50) - 5) end
                        state:AddFeed(string.format("🔧 Made %s worse... Had to call a mechanic anyway. $400 and your pride.", vehicleName))
                    end
                end,
            },
            {
                text = "Call a friend for a ride",
                effects = { Happiness = -2 },
                feedText = "🔧 Friend picked you up. Still need to deal with the car later.",
            },
        },
    },
    
    {
        id = "vehicle_flat_tire",
        title = "Flat Tire!",
        emoji = "🛞",
        text = "You've got a flat tire!",
        question = "How do you handle it?",
        minAge = 18, maxAge = 80,
        baseChance = 0.20,  -- REDUCED
        cooldown = 6,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "tire", "repair", "roadside" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Change it yourself",
                effects = {},
                feedText = "Getting the spare out...",
                onResolve = function(state)
                    local health = (state.Stats and state.Stats.Health) or 50
                    local roll = math.random()
                    
                    if roll < 0.60 or health > 60 then
                        state:ModifyStat("Happiness", 5)
                        state:ModifyStat("Health", -1) -- Physical labor
                        state:AddFeed("🛞 Changed the tire yourself! Dirty hands but saved money!")
                    else
                        state:ModifyStat("Happiness", -5)
                        state:ModifyStat("Health", -5)
                        state:AddFeed("🛞 Struggled with it. Back hurts. Finally got it done though!")
                    end
                end,
            },
            {
                text = "Call roadside assistance ($50)",
                effects = { Money = -50, Happiness = 2 },
                feedText = "🛞 Roadside assistance handled it. Easy!",
                eligibility = function(state) return (state.Money or 0) >= 50, "💸 Need $50 for roadside assistance" end,
            },
            {
                text = "Flag down help",
                effects = {},
                feedText = "Looking for help...",
                onResolve = function(state)
                    local looks = (state.Stats and state.Stats.Looks) or 50
                    local roll = math.random()
                    
                    if roll < 0.50 or looks > 70 then
                        state:ModifyStat("Happiness", 5)
                        state:AddFeed("🛞 A kind stranger stopped and helped! Faith in humanity restored!")
                    else
                        state:ModifyStat("Happiness", -5)
                        state:AddFeed("🛞 No one stopped. Had to figure it out alone. Disappointing.")
                    end
                end,
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- CAR CUSTOMIZATION & SHOWS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_car_show",
        title = "Car Show Invitation",
        emoji = "🚗",
        text = "There's a local car show this weekend. Want to enter your ride?",
        question = "Entry fee is $100. Prizes for winners!",
        minAge = 18, maxAge = 70,
        baseChance = 0.15,  -- REDUCED
        cooldown = 8,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "car_show", "hobby", "competition" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            if (state.Money or 0) < 100 then return false, "Need $100 entry fee" end
            return true
        end,
        
        choices = {
            {
                text = "Enter the show! ($100)",
                effects = { Money = -100 },
                feedText = "Polishing your ride for the show...",
                eligibility = function(state) return (state.Money or 0) >= 100, "💸 Need $100 for entry fee" end,
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vehicleName = vehicle and vehicle.name or "your car"
                    local roll = math.random()
                    
                    -- Better cars have better chances
                    local winChance = 0.15
                    if tier == "exotic" then winChance = 0.60
                    elseif tier == "luxury" then winChance = 0.45
                    elseif tier == "sport" then winChance = 0.35
                    elseif tier == "standard" then winChance = 0.20
                    end
                    
                    if roll < winChance then
                        -- Winner!
                        local prize = 500
                        if tier == "exotic" then prize = 2000
                        elseif tier == "luxury" then prize = 1000
                        elseif tier == "sport" then prize = 750
                        end
                        
                        state.Money = (state.Money or 0) + prize
                        state:ModifyStat("Happiness", 20)
                        state.Flags = state.Flags or {}
                        state.Flags.car_show_winner = true
                        state:AddFeed(string.format("🚗 %s WON BEST IN CLASS! $%d prize! Trophy on the mantle!", vehicleName, prize))
                    elseif roll < winChance + 0.20 then
                        -- Runner up (fixed 20% band above win chance)
                        state.Money = (state.Money or 0) + 200
                        state:ModifyStat("Happiness", 10)
                        state:AddFeed(string.format("🚗 %s placed! Won $200. Great showing!", vehicleName))
                    else
                        -- Didn't place but fun
                        state:ModifyStat("Happiness", 5)
                        state:AddFeed(string.format("🚗 Didn't win but %s got lots of compliments! Fun day!", vehicleName))
                    end
                end,
            },
            {
                text = "Just attend and look at cars",
                effects = { Happiness = 8 },
                feedText = "🚗 Amazing cars everywhere! Got some ideas for your own ride.",
            },
            {
                text = "Not interested in car shows",
                effects = {},
                feedText = "🚗 Car shows aren't your thing. That's okay!",
            },
        },
    },
    
    {
        id = "vehicle_upgrade_offer",
        title = "Car Upgrade Opportunity",
        emoji = "🔧",
        text = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local vName = vehicle and vehicle.name or "your car"
            return string.format("A mechanic buddy says he can tune up your %s for a good price. Cold air intake, ECU remap, and a few bolt-ons.", vName)
        end,
        question = "Upgrade costs $800. Could improve your car's performance.",
        minAge = 18, maxAge = 60,
        baseChance = 0.15,  -- REDUCED
        cooldown = 8,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "upgrade", "modification", "performance" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            if (state.Money or 0) < 800 then return false, "Need $800" end
            return true
        end,
        
        choices = {
            {
                text = "Do the upgrade! ($800)",
                effects = { Money = -800 },
                feedText = "Upgrading your ride...",
                eligibility = function(state) return (state.Money or 0) >= 800, "💸 Need $800 for the upgrade" end,
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vName = vehicle and vehicle.name or "your car"
                    local roll = math.random()
                    
                    if roll < 0.70 then
                        -- Success! Increase performanceTier and value
                        state:ModifyStat("Happiness", 12)
                        state.Flags = state.Flags or {}
                        state.Flags.car_upgraded = true
                        state.Flags.performance_car = true
                        
                        if vehicle then
                            vehicle.value = (vehicle.value or 10000) + 2000
                            vehicle.performanceTier = math.min(5, (vehicle.performanceTier or 0) + 1)
                            vehicle.condition = math.max(0, (vehicle.condition or 50) - 3) -- Mods stress the car slightly
                            local newTier = vehicle.performanceTier
                            state:AddFeed(string.format("🔧 %s UPGRADED to Stage %d! Noticeably faster! Worth more too!", vName, newTier))
                        else
                            state:AddFeed("🔧 UPGRADED! Your car is faster and worth more! Those mods are SICK!")
                        end
                    elseif roll < 0.90 then
                        -- Partial success - slight improvement
                        state:ModifyStat("Happiness", 5)
                        if vehicle then
                            vehicle.value = (vehicle.value or 10000) + 500
                        end
                        state:AddFeed(string.format("🔧 Tune on %s done but gains were modest. Maybe 10-15 extra horsepower. Still an improvement.", vName))
                    else
                        -- Something went wrong - damages condition
                        state:ModifyStat("Happiness", -10)
                        state.Money = math.max(0, (state.Money or 0) - 300)
                        if vehicle then
                            vehicle.condition = math.max(0, (vehicle.condition or 50) - 10)
                            vehicle.reliability = math.max(0, (vehicle.reliability or 50) - 5)
                        end
                        state:AddFeed(string.format("🔧 Mechanic cracked the intake manifold on %s! Had to pay $300 extra to fix his mistake!", vName))
                    end
                end,
            },
            {
                text = "Keep it stock for now",
                effects = {},
                feedText = "🔧 Maybe another time. Stock is fine.",
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- ROAD TRIP EVENTS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_road_trip",
        title = "Road Trip Adventure!",
        emoji = "🛣️",
        text = "Perfect weather for a spontaneous road trip!",
        textVariants = {
            "The open road is calling!",
            "You have some time off - road trip?",
            "Friends are planning a road trip and want you to drive!",
        },
        question = "Take a road trip?",
        minAge = 18, maxAge = 70,
        baseChance = 0.20,  -- REDUCED
        cooldown = 6,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "travel", "adventure", "road_trip" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            if (state.Money or 0) < 200 then return false, "Need at least $200 for gas and food" end
            return true
        end,
        
        choices = {
            {
                text = "Hit the road! ($200)",
                effects = { Money = -200 },
                feedText = "Adventure awaits...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vehicleName = vehicle and vehicle.name or "your car"
                    local roll = math.random()
                    
                    -- Better cars = more comfortable trips
                    local comfortBonus = 0
                    if tier == "luxury" or tier == "exotic" then comfortBonus = 5 end
                    
                    if roll < 0.50 then
                        -- Amazing trip!
                        state:ModifyStat("Happiness", 20 + comfortBonus)
                        state.Flags = state.Flags or {}
                        state.Flags.road_tripper = true
                        state.Flags.adventurous = true
                        state:AddFeed(string.format("🛣️ AMAZING TRIP! %s handled perfectly! Made memories! Best decision!", vehicleName))
                    elseif roll < 0.80 then
                        -- Good trip
                        state:ModifyStat("Happiness", 10 + comfortBonus)
                        state:AddFeed(string.format("🛣️ Great road trip! %s was comfy! Saw cool things!", vehicleName))
                    elseif roll < 0.95 then
                        -- Minor issues
                        state:ModifyStat("Happiness", 3)
                        state.Money = math.max(0, (state.Money or 0) - 100)
                        state:AddFeed("🛣️ Trip was okay but had some car trouble. Cost an extra $100. Still fun though!")
                    else
                        -- Disaster
                        state:ModifyStat("Happiness", -10)
                        state.Money = math.max(0, (state.Money or 0) - 500)
                        state:AddFeed("🛣️ Disaster! Car broke down far from home! $500 in unexpected costs! Never again!")
                    end
                end,
            },
            {
                text = "Staycation instead",
                effects = { Happiness = 5 },
                feedText = "🛣️ Relaxed at home instead. Sometimes that's better.",
            },
        },
    },
    
    -- ══════════════════════════════════════════════════════════════════════════════
    -- SPEEDING/POLICE ENCOUNTERS
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_speeding_ticket",
        title = "Pulled Over!",
        emoji = "🚨",
        text = "Police lights in your rearview mirror! You were going a bit fast...",
        question = "How do you handle the traffic stop?",
        minAge = 18, maxAge = 80,
        baseChance = 0.20,  -- REDUCED
        cooldown = 6,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "police", "speeding", "ticket" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Be polite and apologetic",
                effects = {},
                feedText = "Being respectful...",
                onResolve = function(state)
                    local looks = (state.Stats and state.Stats.Looks) or 50
                    local roll = math.random()
                    
                    -- Looks and luck affect outcome
                    local warningChance = 0.30 + (looks / 200)
                    
                    if roll < warningChance then
                        state:ModifyStat("Happiness", 8)
                        state:AddFeed("🚨 Officer let you off with a WARNING! Being nice pays off!")
                    elseif roll < 0.85 then
                        state:ModifyStat("Happiness", -5)
                        state.Money = math.max(0, (state.Money or 0) - 200)
                        state.Flags = state.Flags or {}
                        state.Flags.speeding_ticket = true
                        state:AddFeed("🚨 Got a $200 speeding ticket. Could have been worse.")
                    else
                        state:ModifyStat("Happiness", -10)
                        state.Money = math.max(0, (state.Money or 0) - 400)
                        state:AddFeed("🚨 $400 ticket! Officer wasn't having it. Drive slower!")
                    end
                end,
            },
            {
                text = "Try to talk your way out",
                effects = {},
                feedText = "Making excuses...",
                onResolve = function(state)
                    local smarts = (state.Stats and state.Stats.Smarts) or 50
                    local roll = math.random()
                    
                    if roll < (smarts / 300) then
                        state:ModifyStat("Happiness", 10)
                        state.Flags = state.Flags or {}
                        state.Flags.smooth_talker = true
                        state:AddFeed("🚨 Your excuse actually worked! No ticket! You're a smooth talker!")
                    else
                        state:ModifyStat("Happiness", -8)
                        state.Money = math.max(0, (state.Money or 0) - 300)
                        state:AddFeed("🚨 Officer didn't buy it. $300 ticket. Annoyed them with excuses.")
                    end
                end,
            },
            {
                -- CRITICAL FIX: Show price!
                text = "Accept responsibility ($250 ticket)",
                effects = { Happiness = -3, Money = -250 },
                feedText = "🚨 You owned up to it. $250 ticket. At least you were honest.",
                eligibility = function(state) return (state.Money or 0) >= 250, "💸 Need $250 to pay ticket" end,
            },
        },
    },
    
    -- ═══════════════════════════════════════════════════════════════════════════════
    -- CRITICAL FIX #981: YACHT EVENTS - Make yachts actually FUN!
    -- These ONLY trigger if player owns a yacht (yacht_owner flag)
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "yacht_party_opportunity",
        title = "🛥️ Yacht Party Time!",
        emoji = "🛥️",
        text = "Perfect weather! Your yacht is ready. Friends are asking about a party...",
        question = "How do you use your yacht today?",
        minAge = 25, maxAge = 80,
        baseChance = 0.35,  -- Common when you own a yacht!
        cooldown = 3,
        stage = STAGE,
        category = "vehicle",
        tags = { "yacht", "party", "luxury", "social" },
        blockedByFlags = { in_prison = true },
        eligibility = function(state)
            local flags = state.Flags or {}
            if not flags.yacht_owner and not flags.boat_owner then
                return false, "No yacht"
            end
            return true
        end,
        
        choices = {
            {
                text = "Throw an EPIC yacht party! ($5,000-15,000) 🎉",
                effects = {},
                feedText = "Party preparations begin...",
                eligibility = function(state) return (state.Money or 0) >= 5000, "💸 Can't afford a yacht party (need at least $5,000)" end,
                onResolve = function(state)
                    local roll = math.random(100)
                    local cost = math.random(5000, 15000)
                    -- CRITICAL: Double-check affordability before spending
                    cost = math.min(cost, state.Money or 0)
                    state.Money = math.max(0, (state.Money or 0) - cost)
                    
                    if roll <= 60 then
                        state:ModifyStat("Happiness", 20)
                        state.Fame = math.min(100, (state.Fame or 0) + 5) -- CRITICAL FIX: Cap fame at 100
                        state.Flags = state.Flags or {}
                        state.Flags.party_legend = true
                        state:AddFeed(string.format("🛥️ LEGENDARY YACHT PARTY! Cost $%d but made memories for LIFE! Everyone's talking about it!", cost))
                    elseif roll <= 85 then
                        state:ModifyStat("Happiness", 12)
                        state:AddFeed(string.format("🛥️ Great party on the yacht! $%d well spent. Sun, music, friends!", cost))
                    else
                        state:ModifyStat("Happiness", 5)
                        state:AddFeed(string.format("🛥️ Party was decent. Someone got seasick. $%d spent.", cost))
                    end
                end,
            },
            {
                text = "Peaceful solo cruise at sunset 🌅",
                effects = {},
                feedText = "Setting sail alone...",
                onResolve = function(state)
                    state:ModifyStat("Happiness", 15)
                    state:ModifyStat("Health", 5)
                    state.Flags = state.Flags or {}
                    state.Flags.found_peace = true
                    state:AddFeed("🛥️ Just you and the ocean. Watched the sunset from your yacht. Pure peace.")
                end,
            },
            {
                text = "Go deep sea fishing! 🎣",
                effects = {},
                feedText = "Heading to deep waters...",
                onResolve = function(state)
                    local roll = math.random(100)
                    if roll <= 30 then
                        local fishValue = math.random(200, 2000)
                        state.Money = (state.Money or 0) + fishValue
                        state:ModifyStat("Happiness", 18)
                        state.Flags = state.Flags or {}
                        state.Flags.master_fisherman = true
                        state:AddFeed(string.format("🎣 MASSIVE CATCH! Sold the fish for $%d! Best fishing trip ever!", fishValue))
                    elseif roll <= 70 then
                        state:ModifyStat("Happiness", 10)
                        state:AddFeed("🎣 Caught a few fish! Nice relaxing day on the water.")
                    else
                        state:ModifyStat("Happiness", 3)
                        state:AddFeed("🎣 Fish weren't biting today. At least the weather was nice.")
                    end
                end,
            },
            {
                text = "Keep it docked today",
                effects = { Happiness = -2 },
                feedText = "🛥️ Your yacht sits unused. Why did you buy this thing again?",
            },
        },
    },
    
    {
        id = "yacht_celebrity_encounter",
        title = "🛥️ Celebrity Spotted!",
        emoji = "⭐",
        text = "While on your yacht, you spot a celebrity on their yacht nearby!",
        question = "What do you do?",
        minAge = 25, maxAge = 75,
        baseChance = 0.20,
        cooldown = 5,
        stage = STAGE,
        category = "vehicle",
        tags = { "yacht", "celebrity", "fame", "social" },
        blockedByFlags = { in_prison = true },
        eligibility = function(state)
            local flags = state.Flags or {}
            return flags.yacht_owner == true, "No yacht"
        end,
        
        choices = {
            {
                text = "Wave and say hi from your yacht!",
                effects = {},
                feedText = "You wave over...",
                onResolve = function(state)
                    local roll = math.random(100)
                    if roll <= 40 then
                        state:ModifyStat("Happiness", 15)
                        state.Fame = math.min(100, (state.Fame or 0) + 3) -- CRITICAL FIX: Cap fame at 100
                        state.Flags = state.Flags or {}
                        state.Flags.celebrity_friend = true
                        state:AddFeed("⭐ They waved back! You exchanged numbers! Celebrity yacht friend acquired!")
                    else
                        state:ModifyStat("Happiness", 8)
                        state:AddFeed("⭐ They gave a friendly wave! You're in the same yacht club now!")
                    end
                end,
            },
            {
                text = "Mind your own business",
                effects = { Happiness = 3 },
                feedText = "⭐ You respect their privacy. Classy move.",
            },
        },
    },
    
    {
        id = "supercar_attention",
        title = "🏎️ Your Car Draws a Crowd!",
        emoji = "📸",
        text = "People are stopping to look at and photograph your supercar!",
        question = "How do you handle the attention?",
        minAge = 18, maxAge = 70,
        baseChance = 0.30,  -- Common for supercar owners
        cooldown = 4,
        stage = STAGE,
        category = "vehicle",
        tags = { "supercar", "fame", "attention" },
        blockedByFlags = { in_prison = true },
        eligibility = function(state)
            local flags = state.Flags or {}
            if not (flags.supercar_owner or flags.luxury_car_owner or flags.ferrari_owner) then
                return false, "No supercar"
            end
            return true
        end,
        
        choices = {
            {
                text = "Pose with the car for photos! 📸",
                effects = {},
                feedText = "You embrace the attention...",
                onResolve = function(state)
                    state:ModifyStat("Happiness", 12)
                    state:ModifyStat("Looks", 2)
                    state.Fame = math.min(100, (state.Fame or 0) + 3) -- CRITICAL FIX: Cap fame at 100
                    state.Flags = state.Flags or {}
                    state.Flags.loves_attention = true
                    state:AddFeed("📸 You posed like a superstar! The crowd loved it! Photos everywhere!")
                end,
            },
            {
                text = "Rev the engine and drive off dramatically! 🔥",
                effects = {},
                feedText = "VROOOOM!",
                onResolve = function(state)
                    local roll = math.random(100)
                    if roll <= 80 then
                        state:ModifyStat("Happiness", 15)
                        state.Fame = math.min(100, (state.Fame or 0) + 2) -- CRITICAL FIX: Cap fame at 100
                        state:AddFeed("🔥 EPIC EXIT! The crowd cheered as you roared away! LEGENDARY!")
                    else
                        state:ModifyStat("Happiness", -5)
                        state.Money = math.max(0, (state.Money or 0) - 500)
                        state:AddFeed("🔥 You spun out a bit showing off. Embarrassing. And you scratched the rim. $500 damage.")
                    end
                end,
            },
            {
                text = "Modestly get in and leave",
                effects = { Happiness = 5 },
                feedText = "🏎️ You gave a humble nod and drove off. Classy.",
            },
        },
    },
    
    {
        id = "vehicle_car_theft_attempt",
        title = "Car Theft Attempt!",
        emoji = "🚗💨",
        text = "You catch someone trying to break into your car!",
        question = "What do you do?",
        minAge = 18, maxAge = 70,
        baseChance = 0.12,  -- REDUCED - rare event
        cooldown = 8,       -- INCREASED
        stage = STAGE,
        category = "vehicle",
        tags = { "crime", "theft", "confrontation" },
        blockedByFlags = { in_prison = true, incarcerated = true, dead = true, is_dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Confront the thief!",
                effects = {},
                feedText = "Approaching the thief...",
                onResolve = function(state)
                    local health = (state.Stats and state.Stats.Health) or 50
                    local roll = math.random()
                    
                    if roll < 0.50 then
                        -- Thief runs away
                        state:ModifyStat("Happiness", 10)
                        state.Flags = state.Flags or {}
                        state.Flags.brave = true
                        state:AddFeed("🚗💨 Thief ran off! You scared them away! Car saved!")
                    elseif roll < 0.80 then
                        -- Minor altercation
                        state:ModifyStat("Happiness", 5)
                        state:ModifyStat("Health", -5)
                        state:AddFeed("🚗💨 Short scuffle but you won! Thief fled! A few bruises but worth it!")
                    else
                        -- Thief fights back
                        state:ModifyStat("Happiness", -15)
                        state:ModifyStat("Health", -20)
                        state.Money = math.max(0, (state.Money or 0) - 200)
                        state:AddFeed("🚗💨 Bad idea! Thief fought back! Hospital visit! Car still has damage!")
                    end
                end,
            },
            {
                text = "Call the police immediately",
                effects = {},
                feedText = "Calling 911...",
                onResolve = function(state)
                    local roll = math.random()
                    
                    if roll < 0.40 then
                        state:ModifyStat("Happiness", 5)
                        state:AddFeed("🚗💨 Police arrived fast! Caught the thief! Justice served!")
                    else
                        state:ModifyStat("Happiness", -5)
                        state.Money = math.max(0, (state.Money or 0) - 300)
                        state:AddFeed("🚗💨 Thief got away before police arrived. Minor damage to car. $300 in repairs.")
                    end
                end,
            },
            {
                text = "Set off your car alarm remotely",
                effects = { Happiness = 5 },
                feedText = "🚗💨 Alarm scared them off! No confrontation needed. Smart move!",
            },
        },
    },
    
    -- ═══════════════════════════════════════════════════════════════════════════════
    -- CRITICAL FIX: More car-specific events to make purchases meaningful
    -- User complaint: "bought a ferrari and no car stuff popped up"
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_mechanic_find",
        title = "Finding a Good Mechanic",
        emoji = "🔧",
        text = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local vehicleName = vehicle and vehicle.name or "your car"
            if tier == "exotic" or tier == "luxury" then
                return string.format("Your %s needs a specialized mechanic. Not everyone can work on supercars.", vehicleName)
            else
                return string.format("Your %s needs some work. Time to find a trustworthy mechanic.", vehicleName)
            end
        end,
        question = "How do you find a mechanic?",
        minAge = 18, maxAge = 70,
        baseChance = 0.25,
        cooldown = 8,
        stage = STAGE,
        category = "vehicle",
        tags = { "car", "mechanic", "maintenance" },
        blockedByFlags = { in_prison = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Go to the dealership (expensive but reliable)",
                effects = {},
                feedText = "Going to the official dealer...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local cost
                    if tier == "exotic" then
                        cost = math.random(2000, 6000)
                    elseif tier == "luxury" then
                        cost = math.random(1000, 3000)
                    else
                        cost = math.random(400, 1200)
                    end
                    state.Money = math.max(0, (state.Money or 0) - cost)
                    state:ModifyStat("Happiness", 5)
                    state.Flags = state.Flags or {}
                    state.Flags.dealer_serviced = true
                    state:AddFeed(string.format("🔧 Dealership service: $%d. Pricey but peace of mind!", cost))
                end,
            },
            {
                text = "Find an independent shop",
                effects = {},
                feedText = "Looking for a local shop...",
                onResolve = function(state)
                    local roll = math.random()
                    if roll < 0.7 then
                        local cost = math.random(200, 600)
                        state.Money = math.max(0, (state.Money or 0) - cost)
                        state:ModifyStat("Happiness", 8)
                        state.Flags = state.Flags or {}
                        state.Flags.has_mechanic = true
                        state:AddFeed(string.format("🔧 Found a great local shop! Only $%d! Saved a fortune!", cost))
                    else
                        local cost = math.random(300, 800)
                        state.Money = math.max(0, (state.Money or 0) - cost)
                        state:ModifyStat("Happiness", -5)
                        state:AddFeed(string.format("🔧 Shop seemed sketchy. $%d and not sure they did it right...", cost))
                    end
                end,
            },
            {
                text = "Ask friends for recommendations",
                effects = { Happiness = 5 },
                feedText = "A friend recommended their guy!",
                onResolve = function(state)
                    local cost = math.random(250, 500)
                    state.Money = math.max(0, (state.Money or 0) - cost)
                    state.Flags = state.Flags or {}
                    state.Flags.has_mechanic = true
                    state:AddFeed(string.format("🔧 Friend's mechanic was great! $%d and good work!", cost))
                end,
            },
        },
    },
    
    {
        id = "vehicle_parking_lot_encounter",
        title = "Parking Lot Moment",
        emoji = "🅿️",
        text = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local vehicleName = vehicle and vehicle.name or "your car"
            if tier == "exotic" or tier == "luxury" then
                return string.format("As you're walking to your %s, you notice people gathered around admiring it.", vehicleName)
            else
                return string.format("Someone left a note on your %s in the parking lot.", vehicleName)
            end
        end,
        question = "What happens?",
        minAge = 18, maxAge = 70,
        baseChance = 0.20,
        cooldown = 6,
        stage = STAGE,
        category = "vehicle",
        tags = { "car", "social", "parking" },
        blockedByFlags = { in_prison = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "It's compliments and questions!",
                effects = { Happiness = 10 },
                feedText = "People are genuinely impressed with your car!",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    if tier == "exotic" or tier == "luxury" then
                        state.Fame = math.min(100, (state.Fame or 0) + 2)
                        state:AddFeed("🚗 You spent 10 minutes answering questions about your car!")
                    else
                        state:AddFeed("🚗 Someone left a nice note saying they love your car!")
                    end
                end,
            },
            {
                text = "Someone dinged your door!",
                effects = { Happiness = -10 },
                feedText = "There's a new dent...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local cost
                    if tier == "exotic" then
                        cost = math.random(1000, 3000)
                    elseif tier == "luxury" then
                        cost = math.random(500, 1500)
                    else
                        cost = math.random(200, 500)
                    end
                    state.Money = math.max(0, (state.Money or 0) - cost)
                    state:AddFeed(string.format("😤 Door ding! Paintless dent repair: $%d. No note left!", cost))
                end,
            },
            {
                text = "A kid asks for a photo",
                effects = { Happiness = 12, Karma = 5 },
                feedText = "You made a car enthusiast's day!",
                onResolve = function(state)
                    state:AddFeed("📸 Let them take a photo. Their excitement was priceless!")
                end,
            },
        },
    },
    
    {
        id = "vehicle_gas_station",
        title = "At the Gas Station",
        emoji = "⛽",
        text = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local vehicleName = vehicle and vehicle.name or "your car"
            if tier == "exotic" then
                return string.format("Filling up your %s at the gas station. Premium fuel only, of course.", vehicleName)
            else
                return string.format("Stopping to fill up your %s.", vehicleName)
            end
        end,
        question = "Something happens while you're pumping gas.",
        minAge = 18, maxAge = 75,
        baseChance = 0.15,
        cooldown = 6,
        stage = STAGE,
        category = "vehicle",
        tags = { "car", "gas", "daily" },
        blockedByFlags = { in_prison = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return (state.Money or 0) >= 50
        end,
        
        choices = {
            {
                text = "Someone asks about your car",
                effects = { Happiness = 8 },
                feedText = "A car conversation starts...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    if tier == "exotic" or tier == "luxury" then
                        state:AddFeed("⛽ They couldn't believe the price tag! You had a fun chat.")
                    else
                        state:AddFeed("⛽ Turns out they have the same car! You swapped tips.")
                    end
                end,
            },
            {
                text = "A rough-looking person approaches",
                effects = { Happiness = -5 },
                feedText = "Someone walks up to you...",
                onResolve = function(state)
                    local roll = math.random()
                    if roll < 0.6 then
                        state:AddFeed("⛽ They just wanted directions. Whew!")
                    elseif roll < 0.9 then
                        state.Money = math.max(0, (state.Money or 0) - 5)
                        state:AddFeed("⛽ Asked for $5. You gave it to them to avoid trouble.")
                    else
                        state:ModifyStat("Happiness", -10)
                        state:AddFeed("⛽ Uncomfortable encounter. They were aggressive but left.")
                    end
                end,
            },
            {
                text = "Pay at the pump and leave quickly",
                effects = { Happiness = 2 },
                feedText = "⛽ In and out. No complications. Just the way you like it.",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local cost
                    if tier == "exotic" then
                        cost = math.random(80, 150)
                    elseif tier == "luxury" then
                        cost = math.random(60, 100)
                    else
                        cost = math.random(30, 60)
                    end
                    state.Money = math.max(0, (state.Money or 0) - cost)
                end,
            },
        },
    },
    
    {
        id = "vehicle_car_meet",
        title = "Car Meet Invitation",
        emoji = "🚗",
        text = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local vehicleName = vehicle and vehicle.name or "your car"
            if tier == "exotic" or tier == "luxury" then
                return string.format("Someone saw your %s and invited you to an exclusive car meet this weekend!", vehicleName)
            else
                return string.format("There's a local car meet happening! You could bring your %s.", vehicleName)
            end
        end,
        question = "Do you want to attend?",
        minAge = 18, maxAge = 60,
        baseChance = 0.25,
        cooldown = 8,
        stage = STAGE,
        category = "vehicle",
        tags = { "car", "social", "meet" },
        blockedByFlags = { in_prison = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "Show up and show off!",
                effects = { Happiness = 15 },
                feedText = "Rolling up to the meet...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    state.Flags = state.Flags or {}
                    state.Flags.car_enthusiast = true
                    
                    if tier == "exotic" then
                        state.Fame = math.min(100, (state.Fame or 0) + 5)
                        state.Flags.car_community = true
                        state:AddFeed("🚗 Your supercar was the star of the show! Made tons of car friends!")
                    elseif tier == "luxury" then
                        state.Fame = math.min(100, (state.Fame or 0) + 2)
                        state:AddFeed("🚗 Great reception! Your car fit right in with the luxury crowd!")
                    else
                        if math.random() < 0.5 then
                            state:ModifyStat("Happiness", 10)
                            state:AddFeed("🚗 Met awesome people! Doesn't matter what you drive - passion counts!")
                        else
                            state:ModifyStat("Happiness", -5)
                            state:AddFeed("🚗 Some snobs looked down on your car. Whatever. It's YOUR car!")
                        end
                    end
                end,
            },
            {
                text = "Nah, not really my scene",
                effects = { Happiness = 2 },
                feedText = "You passed on the meet. There will be others.",
            },
            {
                text = "Go just to spectate",
                effects = { Happiness = 8 },
                feedText = "You just walked around looking at cool cars!",
                onResolve = function(state)
                    state:AddFeed("🚗 Saw some incredible cars! Got some dream car ideas!")
                    if math.random() < 0.3 then
                        state.Flags = state.Flags or {}
                        state.Flags.wants_car_upgrade = true
                    end
                end,
            },
        },
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- VEHICLE UPGRADE & CUSTOMIZATION EVENTS
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_upgrade_opportunity",
        title = "Pimp Your Ride!",
        emoji = "🔧",
        textVariants = {
            "You're at the auto shop and they're running a deal on performance upgrades! Your car could be SO much better.",
            "Your mechanic friend says they can hook you up with some upgrades at a discount price. Tempting!",
            "You saw a car just like yours but CUSTOMIZED. Tinted windows, new wheels, performance exhaust. That could be YOUR car!",
            "A custom car shop opened in your area. They're doing free consultations on modifications and upgrades.",
        },
        text = "Your car could use some upgrades! Performance mods, cosmetic customization, or comfort upgrades are available.",
        question = "🔧 What do you want to upgrade?",
        minAge = 18, maxAge = 60,
        baseChance = 0.15,
        cooldown = 5,
        stage = STAGE,
        category = "vehicle",
        tags = { "upgrade", "customization", "performance", "car" },
        blockedByFlags = { in_prison = true, dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        choices = {
            {
                text = "⚡ Performance upgrades ($3,000) - faster, better handling",
                effects = {},
                feedText = "Time for more power!",
                eligibility = function(state) return (state.Money or 0) >= 3000, "💸 Need $3,000 for performance mods" end,
                onResolve = function(state)
                    state.Money = math.max(0, (state.Money or 0) - 3000)
                    state.Flags = state.Flags or {}
                    state.Flags.car_performance_upgraded = true
                    state.Flags.car_upgrades = (state.Flags.car_upgrades or 0) + 1
                    state:ModifyStat("Happiness", 12)
                    
                    -- Increase car value AND performanceTier
                    local vehicle = state.Assets and state.Assets.Vehicles and state.Assets.Vehicles[1]
                    if vehicle then
                        vehicle.value = (vehicle.value or 0) + 4000
                        vehicle.performanceTier = math.min(5, (vehicle.performanceTier or 0) + 1)
                        vehicle.condition = math.max(0, (vehicle.condition or 50) - 5) -- Mods stress engine
                        local vName = vehicle.name or "your car"
                        local tier = vehicle.performanceTier
                        state:AddFeed(string.format("⚡ %s upgraded to Stage %d! New exhaust, tuned engine, better brakes. This thing FLIES!", vName, tier))
                    else
                        state:AddFeed("⚡ PERFORMANCE UPGRADED! New exhaust, tuned engine, better brakes. This thing FLIES now!")
                    end
                end,
            },
            {
                text = "🎨 Cosmetic customization ($2,000) - look amazing",
                effects = {},
                feedText = "Making it look fresh!",
                eligibility = function(state) return (state.Money or 0) >= 2000, "💸 Need $2,000 for cosmetic mods" end,
                onResolve = function(state)
                    state.Money = math.max(0, (state.Money or 0) - 2000)
                    state.Flags = state.Flags or {}
                    state.Flags.car_customized = true
                    state.Flags.car_upgrades = (state.Flags.car_upgrades or 0) + 1
                    state:ModifyStat("Happiness", 10)
                    state:ModifyStat("Looks", 2)
                    
                    local vehicle = state.Assets and state.Assets.Vehicles and state.Assets.Vehicles[1]
                    if vehicle then
                        vehicle.value = (vehicle.value or 0) + 2500
                        vehicle.styleTier = math.min(5, (vehicle.styleTier or 0) + 1)
                        local wraps = {"Matte Black", "Satin White", "Racing Stripes", "Carbon Fiber Accents", "Chrome Delete", "Deep Blue Pearl"}
                        local wrap = wraps[math.random(1, #wraps)]
                        vehicle.styleTag = wrap
                        local vName = vehicle.name or "your car"
                        state:AddFeed(string.format("🎨 %s wrap: %s! New rims, tinted windows. Everyone stares when you drive by!", vName, wrap))
                    else
                        state:AddFeed("🎨 CUSTOM PAINT JOB! New rims, tinted windows, custom wrap. Everyone stares when you drive by!")
                    end
                end,
            },
            {
                text = "🔊 Sound system ($1,500) - premium audio",
                effects = {},
                feedText = "Time for some bass!",
                eligibility = function(state) return (state.Money or 0) >= 1500, "💸 Need $1,500 for sound system" end,
                onResolve = function(state)
                    state.Money = math.max(0, (state.Money or 0) - 1500)
                    state.Flags = state.Flags or {}
                    state.Flags.car_sound_system = true
                    state:ModifyStat("Happiness", 8)
                    state:AddFeed("🔊 BOOM! Premium sound system installed! The bass shakes the windows. Every drive is a concert now!")
                end,
            },
            {
                text = "🚫 My car is fine as is",
                effects = {},
                feedText = "Keeping it stock.",
            },
        },
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- VEHICLE BREAKDOWN / REPAIR EVENTS
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_breakdown_major",
        title = "Car Trouble!",
        emoji = "🚗💨",
        text = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local vName = vehicle and vehicle.name or "Your car"
            local condition = vehicle and vehicle.condition or 50
            local perfTier = vehicle and vehicle.performanceTier or 0
            
            -- Different breakdowns based on car condition and mods
            local breakdowns = {}
            if condition < 30 then
                breakdowns = {
                    vName .. "'s engine seized up completely! Years of neglect caught up - metal grinding on metal. This is BAD.",
                    "The transmission on your " .. vName .. " finally gave out. It's been slipping for weeks and now it's dead.",
                    vName .. " won't start at all. Starter motor, alternator, or worse - the ECU is fried. Tow truck time.",
                }
            elseif perfTier >= 2 then
                breakdowns = {
                    "The aftermarket turbo on your " .. vName .. " blew a seal! Boost leak everywhere. Those mods aren't cheap to fix.",
                    vName .. "'s modified exhaust cracked at the headers. Custom parts + labor = $$$ at the shop.",
                    "The ECU tune on your " .. vName .. " caused a misfire. Check engine light is flashing. Need a retune ASAP.",
                }
            else
                breakdowns = {
                    vName .. " made a TERRIBLE grinding noise from the front left. Sounds like a wheel bearing failure.",
                    "Check engine light on your " .. vName .. " came on AND it started overheating. Possible head gasket issue.",
                    vName .. "'s battery died and the alternator isn't charging. Stranded in a parking lot.",
                    "The brakes on " .. vName .. " are metal-on-metal. Scary grinding sound every time you stop.",
                    vName .. "'s AC compressor seized. It's the middle of summer and every drive is a sauna.",
                }
            end
            return breakdowns[math.random(1, #breakdowns)]
        end,
        question = "🚗 How do you handle the repair?",
        minAge = 16, maxAge = 80,
        baseChance = 0.15,
        cooldown = 4,
        stage = STAGE,
        category = "vehicle",
        tags = { "breakdown", "repair", "emergency", "car" },
        blockedByFlags = { in_prison = true, dead = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        -- CRITICAL: Cheap cars AND low-condition cars break down more
        getWeight = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local baseWeight = 100
            -- Tier-based weight
            if tier == "economy" then baseWeight = 160
            elseif tier == "standard" then baseWeight = 120
            elseif tier == "sport" then baseWeight = 80
            elseif tier == "luxury" then baseWeight = 50
            else baseWeight = 30 end
            -- Condition modifier: Low condition = much more likely to break down
            local condition = vehicle and vehicle.condition or 50
            if condition < 20 then baseWeight = baseWeight + 100 -- Critical condition!
            elseif condition < 40 then baseWeight = baseWeight + 50
            elseif condition > 80 then baseWeight = math.max(20, baseWeight - 40) -- Well-maintained
            end
            return baseWeight
        end,
        choices = {
            {
                text = "🔧 Take it to the mechanic",
                effects = {},
                feedText = "Getting it checked out...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vName = vehicle and vehicle.name or "your car"
                    local baseCost = tier == "economy" and math.random(300, 800)
                        or tier == "standard" and math.random(500, 1500)
                        or tier == "sport" and math.random(1000, 3000)
                        or tier == "luxury" and math.random(2000, 6000)
                        or math.random(3000, 10000)
                    
                    -- Specific repair descriptions
                    local repairs = {
                        string.format("🔧 Mechanic replaced the faulty part on %s. Cost $%d. Running smooth again!", vName, baseCost),
                        string.format("🔧 %s needed new brake pads + rotors and a fluid flush. $%d total. Stops like new!", vName, baseCost),
                        string.format("🔧 Alternator and serpentine belt replaced on %s. $%d. No more warning lights!", vName, baseCost),
                        string.format("🔧 %s got a new water pump and thermostat. $%d. No more overheating!", vName, baseCost),
                    }
                    
                    if (state.Money or 0) >= baseCost then
                        state.Money = math.max(0, (state.Money or 0) - baseCost)
                        state:ModifyStat("Happiness", 3)
                        -- Restore some condition
                        if vehicle then vehicle.condition = math.min(100, (vehicle.condition or 50) + 20) end
                        state:AddFeed(repairs[math.random(1, #repairs)])
                    else
                        state:ModifyStat("Happiness", -10)
                        -- Lower condition further
                        if vehicle then vehicle.condition = math.max(0, (vehicle.condition or 50) - 10) end
                        state:AddFeed(string.format("🔧 Mechanic says %s needs $%d in repairs but you can't afford it! Condition dropping...", vName, baseCost))
                        state.Flags = state.Flags or {}
                        state.Flags.car_needs_repair = true
                    end
                end,
            },
            {
                text = "🔧 Try to fix it yourself",
                effects = { Health = -2 },
                feedText = "Getting under the hood...",
                onResolve = function(state)
                    local smarts = (state.Stats and state.Stats.Smarts) or 50
                    local handy = (state.Flags or {}).handy_homeowner
                    local roll = math.random(1, 100)
                    local successChance = 20 + (smarts / 3) + (handy and 15 or 0)
                    
                    if roll <= successChance then
                        state:ModifyStat("Happiness", 12)
                        state:ModifyStat("Smarts", 3)
                        state:AddFeed("🔧 You FIXED IT! Saved hundreds in mechanic fees! YouTube University ROCKS!")
                        state.Flags = state.Flags or {}
                        state.Flags.car_mechanic_skills = true
                    else
                        local extraCost = math.random(500, 2000)
                        state.Money = math.max(0, (state.Money or 0) - extraCost)
                        state:ModifyStat("Happiness", -8)
                        state:AddFeed(string.format("🔧 Made it WORSE! Had to tow it to the mechanic. Cost $%d total. Stick to what you know.", extraCost))
                    end
                end,
            },
            {
                text = "🗑️ Scrap it and buy a new car",
                effects = {},
                feedText = "Time for an upgrade anyway!",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local scrapValue = tier == "economy" and math.random(200, 500)
                        or tier == "standard" and math.random(1000, 3000)
                        or math.random(2000, 5000)
                    
                    state.Money = (state.Money or 0) + scrapValue
                    -- Remove vehicle
                    if state.Assets and state.Assets.Vehicles and #state.Assets.Vehicles > 0 then
                        table.remove(state.Assets.Vehicles, 1)
                    end
                    state.Flags = state.Flags or {}
                    if #(state.Assets and state.Assets.Vehicles or {}) == 0 then
                        state.Flags.has_car = nil
                        state.Flags.owns_car = nil
                        state.Flags.has_vehicle = nil
                    end
                    state:AddFeed(string.format("🗑️ Scrapped the old car for $%d. Time to shop for something better!", scrapValue))
                end,
            },
        },
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- ROAD TRIP EVENT - Deep multi-choice adventure
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_road_trip_adventure",
        title = "Road Trip!",
        emoji = "🛣️",
        textVariants = {
            "Long weekend coming up! Perfect weather for a road trip! Where do you go?",
            "You and your friends are planning a road trip! Windows down, music up, open road ahead!",
            "You need to get away from it all. Your car. The open road. Freedom.",
            "Spontaneous road trip! GPS set to 'wherever.' Gas tank full. Let's GO!",
        },
        text = "The perfect opportunity for a road trip! Load up the car, pick a playlist, and hit the road!",
        question = "🛣️ Where are you heading?",
        minAge = 18, maxAge = 65,
        baseChance = 0.12,
        cooldown = 6,
        stage = STAGE,
        category = "vehicle",
        tags = { "road_trip", "adventure", "travel" },
        blockedByFlags = { in_prison = true, dead = true, car_needs_repair = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return (state.Money or 0) >= 200
        end,
        choices = {
            {
                text = "🏖️ Beach trip! ($200)",
                effects = { Money = -200 },
                feedText = "Heading to the coast!",
                eligibility = function(state) return (state.Money or 0) >= 200, "💸 Need $200 for beach trip" end,
                onResolve = function(state)
                    state:ModifyStat("Happiness", 15)
                    state:ModifyStat("Health", 3)
                    local roll = math.random(1, 100)
                    if roll <= 30 then
                        state:AddFeed("🏖️ PERFECT road trip! Sun, sand, surf. Made memories that'll last forever. Feeling so refreshed!")
                    elseif roll <= 70 then
                        state:AddFeed("🏖️ Great beach trip! Got a tan, ate amazing seafood, watched the sunset. Needed this!")
                    else
                        state:ModifyStat("Health", -5)
                        state:AddFeed("🏖️ Got a terrible sunburn but still had fun! The drive back was painful though.")
                    end
                end,
            },
            {
                text = "🏔️ Mountain adventure! ($300)",
                effects = { Money = -300 },
                feedText = "Into the mountains!",
                eligibility = function(state) return (state.Money or 0) >= 300, "💸 Need $300 for mountain trip" end,
                onResolve = function(state)
                    state:ModifyStat("Happiness", 12)
                    state:ModifyStat("Health", 5)
                    state:AddFeed("🏔️ Mountain road trip was INCREDIBLE! Scenic views, fresh air, feeling at peace with the world!")
                    state.Flags = state.Flags or {}
                    state.Flags.adventurous = true
                end,
            },
            {
                text = "🏙️ Big city exploration! ($500)",
                effects = { Money = -500 },
                feedText = "City bound!",
                eligibility = function(state) return (state.Money or 0) >= 500, "💸 Need $500" end,
                onResolve = function(state)
                    state:ModifyStat("Happiness", 18)
                    state:ModifyStat("Smarts", 3)
                    state:AddFeed("🏙️ City road trip was AMAZING! Museums, restaurants, nightlife, culture! Best trip ever!")
                end,
            },
            {
                text = "🤷 Stay home - gas is expensive",
                effects = { Happiness = -3 },
                feedText = "Maybe next time...",
            },
        },
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- BEATER CAR WITH ENGINE UPGRADES: Fun events when a cheap car has good perf
    -- Creates funny/satisfying moments when your janky car surprises everyone
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_sleeper_car_moment",
        title = "🏁 Sleeper Car Moment!",
        emoji = "😎",
        text = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local vName = vehicle and vehicle.name or "your car"
            local perfTier = vehicle and vehicle.performanceTier or 0
            return string.format("Someone in a fancy sports car pulls up next to your %s at a red light and revs their engine. They're LAUGHING at your car. Little do they know you've got a Stage %d engine under that hood...", vName, perfTier)
        end,
        question = "The light turns green. What do you do?",
        minAge = 18, maxAge = 50,
        baseChance = 0.25,
        cooldown = 8,
        stage = STAGE,
        category = "vehicle",
        tags = { "sleeper", "racing", "funny", "car" },
        blockedByFlags = { in_prison = true },
        -- Only triggers for cheap cars with performance upgrades (the sleeper combo!)
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            local vehicle, tier = getPlayerVehicle(state)
            if not vehicle then return false end
            local perfTier = vehicle.performanceTier or 0
            -- Must be a non-exotic car with at least Stage 2 upgrades
            return (tier == "economy" or tier == "standard") and perfTier >= 2
        end,
        
        choices = {
            {
                text = "Floor it and show them what's under the hood! 🏁",
                effects = {},
                feedText = "LAUNCHING...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vName = vehicle and vehicle.name or "your car"
                    local perfTier = vehicle and vehicle.performanceTier or 0
                    
                    state:ModifyStat("Happiness", 25)
                    state.Flags = state.Flags or {}
                    state.Flags.sleeper_car_legend = true
                    
                    local msgs = {
                        string.format("😎 Their JAW DROPPED! Your %s LAUNCHED past their sports car! The look on their face was PRICELESS! Stage %d sleeper for the WIN!", vName, perfTier),
                        string.format("😎 You left them in the DUST! Your humble %s with that Stage %d engine absolutely DESTROYED their ego! They couldn't believe it!", vName, perfTier),
                        string.format("😎 SMOKED THEM! Your %s might look basic but that Stage %d engine told a different story! They pulled over in shock!", vName, perfTier),
                    }
                    state:AddFeed(msgs[math.random(1, #msgs)])
                end,
            },
            {
                text = "Just smile and drive normally 😏",
                effects = { Happiness = 8 },
                feedText = "😏 You know what your car can do. Don't need to prove anything. That quiet confidence hits different.",
            },
        },
    },

    -- ═══════════════════════════════════════════════════════════════════════════════
    -- SPEED-RELATED EVENTS: Events that reference your car's actual performance tier
    -- ═══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_highway_speed_run",
        title = "🏎️ Open Road",
        emoji = "🛣️",
        text = function(state)
            local vehicle, tier = getPlayerVehicle(state)
            local vName = vehicle and vehicle.name or "your car"
            local perfTier = vehicle and vehicle.performanceTier or 0
            if perfTier >= 3 then
                return string.format("Empty highway stretch. Your Stage %d %s is BEGGING to be unleashed. The speedometer has numbers you've never tested...", perfTier, vName)
            elseif perfTier >= 1 then
                return string.format("Empty highway ahead. Your modified %s has more power than stock. Time to see what those upgrades actually did?", vName)
            else
                return string.format("Beautiful empty highway stretches ahead. Your %s is cruising comfortably.", vName)
            end
        end,
        question = "No traffic, no cops in sight. What do you do?",
        minAge = 18, maxAge = 60,
        baseChance = 0.20,
        cooldown = 6,
        stage = STAGE,
        category = "vehicle",
        tags = { "speed", "highway", "thrill" },
        blockedByFlags = { in_prison = true },
        eligibility = function(state)
            local canTrigger, reason = masterVehicleEligibility(state)
            if not canTrigger then return false, reason end
            return true
        end,
        
        choices = {
            {
                text = "🏎️ Open it up! Let's see what she can do!",
                effects = {},
                feedText = "Pedal to the metal...",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vName = vehicle and vehicle.name or "your car"
                    local perfTier = vehicle and vehicle.performanceTier or 0
                    local condition = vehicle and vehicle.condition or 50
                    local roll = math.random(1, 100)
                    
                    -- Better upgrades = more thrilling + safer at speed
                    if condition < 30 and roll <= 30 then
                        -- Poor condition car at high speed = risk!
                        state:ModifyStat("Happiness", -10)
                        state:ModifyStat("Health", -5)
                        if vehicle then vehicle.condition = math.max(0, (vehicle.condition or 50) - 15) end
                        state:AddFeed(string.format("🏎️ BAD IDEA! %s started shaking violently at speed! Pulled over with a blown tire. Condition is critical!", vName))
                    elseif roll <= 15 then
                        -- Got caught!
                        local fine = 300 + (perfTier * 100)
                        state.Money = math.max(0, (state.Money or 0) - fine)
                        state:ModifyStat("Happiness", -5)
                        state.Flags = state.Flags or {}
                        state.Flags.speeding_ticket = true
                        state:AddFeed(string.format("🚨 COP! Got pulled over doing way too much in the %s. $%d ticket!", vName, fine))
                    else
                        -- Pure adrenaline!
                        local happyBonus = 10 + (perfTier * 3)
                        state:ModifyStat("Happiness", happyBonus)
                        if perfTier >= 3 then
                            state:AddFeed(string.format("🏎️ INCREDIBLE! Your Stage %d %s hit speeds you didn't think were possible! Pure adrenaline! The upgrades are WORTH IT!", perfTier, vName))
                        elseif perfTier >= 1 then
                            state:AddFeed(string.format("🏎️ Those mods make a REAL difference! Your %s pulls way harder than stock! Wind in your hair, smile on your face!", vName))
                        else
                            state:AddFeed(string.format("🏎️ Fun cruise in the %s! Not the fastest car on the road but freedom is freedom!", vName))
                        end
                    end
                end,
            },
            {
                text = "🛣️ Cruise at the speed limit",
                effects = { Happiness = 5 },
                feedText = function(state)
                    local vehicle = getPlayerVehicle(state)
                    local vName = vehicle and vehicle.name or "your car"
                    return "🛣️ Enjoyable cruise in " .. vName .. ". Sometimes the journey matters more than the speed."
                end,
            },
        },
    },

    -- ══════════════════════════════════════════════════════════════════════════════
    -- CAR DEALERSHIP EVENT - Buy/Sell/Trade vehicles
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_dealership_visit",
        emoji = "🏪",
        title = "Car Dealership Visit",
        text = "You're browsing the car dealership. Some amazing cars here!",
        category = "vehicle",
        weight = 12,
        minAge = 16, maxAge = 80,
        baseChance = 0.30,
        cooldown = 4,
        stage = STAGE,
        eligibility = function(state)
            return (state.Age or 0) >= 16 and (state.Money or 0) >= 5000
        end,
        blockedByFlags = { in_prison = true },

        choices = {
            {
                text = "Buy a new car",
                effects = { Happiness = 15 },
                feedText = "Shopping for wheels!",
                onResolve = function(state)
                    local budget = state.Money or 0
                    local carOptions = {
                        { name = "Used Sedan", price = 5000, emoji = "🚗", tier = "economy" },
                        { name = "Compact Car", price = 12000, emoji = "🚗", tier = "economy" },
                        { name = "SUV", price = 28000, emoji = "🚙", tier = "standard" },
                        { name = "Sports Car", price = 45000, emoji = "🏎️", tier = "sport" },
                        { name = "Luxury Sedan", price = 75000, emoji = "✨", tier = "luxury" },
                        { name = "Premium SUV", price = 120000, emoji = "🚘", tier = "luxury" },
                        { name = "Supercar", price = 300000, emoji = "🏎️", tier = "exotic" },
                    }

                    local affordable = {}
                    for _, car in ipairs(carOptions) do
                        if budget >= car.price then
                            table.insert(affordable, car)
                        end
                    end

                    if #affordable > 0 then
                        local chosen = affordable[math.random(1, #affordable)]
                        state.Money = (state.Money or 0) - chosen.price
                        state.Flags = state.Flags or {}
                        state.Flags.has_car = true
                        state.Flags.owns_car = true
                        state.Flags.has_vehicle = true
                        if state.AddAsset then
                            state:AddAsset("Vehicles", {
                                id = "car_" .. tostring(state.Age or 0) .. "_" .. math.random(1000, 9999),
                                name = chosen.name,
                                emoji = chosen.emoji,
                                value = chosen.price,
                                price = chosen.price,
                                condition = 95 + math.random(0, 5),
                                year = state.Year or 2025,
                                tier = chosen.tier,
                                performanceTier = 0,
                            })
                        end
                        state:AddFeed(string.format("%s NEW CAR! You bought a %s for $%s! That new car smell!", chosen.emoji, chosen.name, tostring(chosen.price)))
                    else
                        state:AddFeed("🏪 Everything is too expensive right now. Save up and come back!")
                    end
                end,
            },
            {
                text = "Trade in your current car",
                effects = { Happiness = 5 },
                feedText = "Time for an upgrade?",
                onResolve = function(state)
                    local vehicle = getPlayerVehicle(state)
                    if vehicle then
                        local tradeValue = math.floor((vehicle.value or vehicle.price or 5000) * 0.6)
                        state.Money = (state.Money or 0) + tradeValue
                        state:AddFeed(string.format("🔄 Traded in your %s for $%s! Time to find something better!", vehicle.name or "old car", tostring(tradeValue)))
                    else
                        state:AddFeed("🏪 You don't have a car to trade in!")
                    end
                end,
            },
            {
                text = "Just window shop",
                effects = { Happiness = 3 },
                feedText = "Nice to dream...",
            },
        },
    },

    -- ══════════════════════════════════════════════════════════════════════════════
    -- DRAG RACING EVENT
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_drag_race",
        emoji = "🏁",
        title = "Drag Race Challenge!",
        text = "Someone at the red light revs their engine at you. They want to race!",
        category = "vehicle",
        weight = 10,
        minAge = 16, maxAge = 60,
        baseChance = 0.25,
        cooldown = 5,
        stage = STAGE,
        eligibility = hasVehicle,
        blockedByFlags = { in_prison = true },

        choices = {
            {
                text = "Accept the challenge!",
                effects = { Happiness = 10 },
                feedText = "LET'S GO!",
                onResolve = function(state)
                    local vehicle, tier = getPlayerVehicle(state)
                    local vName = vehicle and vehicle.name or "your car"
                    local perfTier = vehicle and vehicle.performanceTier or 0
                    local winChance = 30 + (perfTier * 15)
                    if tier == "exotic" then winChance = winChance + 20
                    elseif tier == "sport" then winChance = winChance + 10
                    end

                    local roll = math.random(1, 100)
                    if roll <= winChance then
                        local prize = math.random(200, 1000) + (perfTier * 200)
                        state.Money = (state.Money or 0) + prize
                        state:ModifyStat("Happiness", 20)
                        state.Flags = state.Flags or {}
                        state.Flags.drag_race_winner = true
                        state:AddFeed(string.format("🏁 YOU WON! Your %s DESTROYED them! Won $%d in the wager! SPEED DEMON!", vName, prize))
                    elseif roll <= winChance + 20 then
                        state:ModifyStat("Happiness", -5)
                        state:AddFeed(string.format("🏁 Lost the race in your %s. They were just too fast. Need more power!", vName))
                    else
                        local fine = math.random(200, 500)
                        state.Money = math.max(0, (state.Money or 0) - fine)
                        state:ModifyStat("Happiness", -10)
                        state.Flags = state.Flags or {}
                        state.Flags.street_racing_record = true
                        state:AddFeed(string.format("🚨 COPS! Both cars pulled over! $%d fine for illegal street racing!", fine))
                    end
                end,
            },
            {
                text = "Ignore them",
                effects = { Happiness = -2 },
                feedText = "Not worth the risk.",
            },
        },
    },

    -- ══════════════════════════════════════════════════════════════════════════════
    -- CAR WASH & DETAIL EVENT
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_car_wash",
        emoji = "🧽",
        title = "Car Needs a Wash!",
        text = "Your car is looking pretty grimy. Time for some TLC?",
        category = "vehicle",
        weight = 10,
        minAge = 16, maxAge = 80,
        baseChance = 0.30,
        cooldown = 3,
        stage = STAGE,
        eligibility = hasVehicle,
        blockedByFlags = { in_prison = true },

        choices = {
            {
                text = "Full detail ($150)",
                effects = { Happiness = 10, Looks = 1 },
                feedText = "The works!",
                onResolve = function(state)
                    state.Money = math.max(0, (state.Money or 0) - 150)
                    local vehicle = getPlayerVehicle(state)
                    if vehicle then
                        vehicle.condition = math.min(100, (vehicle.condition or 50) + 10)
                    end
                    state:AddFeed("🧽 Car looks BRAND NEW! Full interior and exterior detail. Smells amazing!")
                end,
            },
            {
                text = "Quick wash ($15)",
                effects = { Happiness = 3 },
                feedText = "Good enough!",
                onResolve = function(state)
                    state.Money = math.max(0, (state.Money or 0) - 15)
                    state:AddFeed("🧽 Quick wash done. Looking decent!")
                end,
            },
            {
                text = "Wash it yourself",
                effects = { Happiness = 5, Health = 2 },
                feedText = "DIY car wash!",
                onResolve = function(state)
                    state:AddFeed("🧽 Spent the afternoon washing your car. Good exercise and it looks great!")
                end,
            },
        },
    },

    -- ══════════════════════════════════════════════════════════════════════════════
    -- PERFORMANCE MOD SHOP
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_performance_shop",
        emoji = "🔧",
        title = "Performance Shop Visit",
        text = "You stop by a performance auto shop. They have some serious mods available!",
        category = "vehicle",
        weight = 8,
        minAge = 18, maxAge = 65,
        baseChance = 0.20,
        cooldown = 4,
        stage = STAGE,
        eligibility = function(state)
            return hasVehicle(state) and (state.Money or 0) >= 2000
        end,
        blockedByFlags = { in_prison = true },

        choices = {
            {
                text = "Turbo/Supercharger Kit ($5,000)",
                effects = { Happiness = 20 },
                feedText = "MORE POWER!",
                onResolve = function(state)
                    if (state.Money or 0) >= 5000 then
                        state.Money = state.Money - 5000
                        local vehicle = getPlayerVehicle(state)
                        if vehicle then
                            vehicle.performanceTier = (vehicle.performanceTier or 0) + 1
                            vehicle.value = (vehicle.value or 10000) + 3000
                        end
                        state.Flags = state.Flags or {}
                        state.Flags.car_upgraded = true
                        state.Flags.fast_car = true
                        state:AddFeed("🔧 TURBO INSTALLED! Your car sounds MEAN now! Noticeably faster off the line! Stage " .. tostring(vehicle and vehicle.performanceTier or 1) .. " complete!")
                    else
                        state:AddFeed("🔧 Can't afford the turbo kit right now. $5,000 needed.")
                    end
                end,
            },
            {
                text = "Exhaust System ($2,000)",
                effects = { Happiness = 12 },
                feedText = "That SOUND!",
                onResolve = function(state)
                    if (state.Money or 0) >= 2000 then
                        state.Money = state.Money - 2000
                        local vehicle = getPlayerVehicle(state)
                        if vehicle then
                            vehicle.performanceTier = math.max(vehicle.performanceTier or 0, 1)
                            vehicle.value = (vehicle.value or 10000) + 1000
                        end
                        state.Flags = state.Flags or {}
                        state.Flags.car_customized = true
                        state:AddFeed("🔧 New exhaust system! Your car RUMBLES! Everyone turns their head when you drive by!")
                    else
                        state:AddFeed("🔧 $2,000 for the exhaust. Come back when you can afford it!")
                    end
                end,
            },
            {
                text = "Custom Wheels ($3,000)",
                effects = { Happiness = 10, Looks = 1 },
                feedText = "Fresh kicks for the car!",
                onResolve = function(state)
                    if (state.Money or 0) >= 3000 then
                        state.Money = state.Money - 3000
                        local vehicle = getPlayerVehicle(state)
                        if vehicle then
                            vehicle.value = (vehicle.value or 10000) + 1500
                        end
                        state.Flags = state.Flags or {}
                        state.Flags.car_customized = true
                        state:AddFeed("🔧 Custom wheels installed! Your ride looks INCREDIBLE! Turning heads everywhere!")
                    else
                        state:AddFeed("🔧 $3,000 for the wheels. Need more cash!")
                    end
                end,
            },
            {
                text = "Just browsing",
                effects = { Happiness = 2 },
                feedText = "Window shopping at the mod shop.",
            },
        },
    },

    -- ══════════════════════════════════════════════════════════════════════════════
    -- FIRST CAR EVENT (milestone)
    -- ══════════════════════════════════════════════════════════════════════════════
    {
        id = "vehicle_first_car",
        emoji = "🚗",
        title = "Your First Car!",
        text = "You've been saving up! Time to buy your very first car!",
        category = "vehicle",
        weight = 15,
        minAge = 16, maxAge = 25,
        baseChance = 0.40,
        cooldown = 99,
        oneTime = true,
        stage = STAGE,
        eligibility = function(state)
            if state.Flags and (state.Flags.has_car or state.Flags.owns_car) then return false end
            return (state.Money or 0) >= 2000
        end,
        blockedByFlags = { in_prison = true, has_car = true },

        choices = {
            {
                text = "Buy something cheap but yours!",
                effects = { Happiness = 25 },
                feedText = "MY FIRST CAR!",
                onResolve = function(state)
                    local prices = { 2000, 3000, 4000, 5000 }
                    local names = { "Beat-Up Honda", "Old Toyota", "Used Ford", "Rusty Chevy" }
                    local idx = math.random(1, #prices)
                    local price = prices[idx]
                    if (state.Money or 0) >= price then
                        state.Money = state.Money - price
                        state.Flags = state.Flags or {}
                        state.Flags.has_car = true
                        state.Flags.owns_car = true
                        state.Flags.has_vehicle = true
                        state.Flags.has_first_car = true
                        if state.AddAsset then
                            state:AddAsset("Vehicles", {
                                id = "first_car_" .. tostring(state.Age or 0),
                                name = names[idx],
                                emoji = "🚗",
                                value = price,
                                price = price,
                                condition = 40 + math.random(0, 30),
                                year = (state.Year or 2025) - math.random(5, 15),
                                tier = "economy",
                                performanceTier = 0,
                            })
                        end
                        state:AddFeed(string.format("🚗 YOUR FIRST CAR! A %s for $%d! It's not pretty but it's YOURS! Freedom on four wheels!", names[idx], price))
                    end
                end,
            },
            {
                text = "Save up for something better",
                effects = { Happiness = -5, Smarts = 2 },
                feedText = "Patience is a virtue...",
                onResolve = function(state)
                    state:AddFeed("🚗 You'll keep saving. One day you'll have the car of your dreams!")
                end,
            },
        },
    },
}

return VehicleEvents
