-- ActivitiesScreen.lua
-- Premium BitLife-style Activities screen
-- Triple AAA polished UI with minigames and crime

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage:WaitForChild("UIComponents"))
local C = UI.Colors or {}
local F = UI.Fonts or {}

-- ═══════════════════════════════════════════════════════════════════════════════
-- FONT SAFETY - CRITICAL FIX #953 (REVISED)
-- Ensure ALL fonts exist so Font property never gets nil!
-- Error was: "Unable to assign property Font. EnumItem, number, or string expected, got nil"
-- ═══════════════════════════════════════════════════════════════════════════════
local DEFAULT_FONT = Enum.Font.SourceSans

-- CRITICAL FIX: Force-initialize F table - completely rebuild it
F = {}

-- CRITICAL FIX: Use pcall to safely try each font with multiple fallbacks
local function tryFont(...)
	local fonts = {...}
	for _, fontName in ipairs(fonts) do
		local success, font = pcall(function()
			return Enum.Font[fontName]
		end)
		if success and font then
			return font
		end
	end
	return DEFAULT_FONT
end

-- Set all fonts with safe fallback chain
F.Title  = tryFont("GothamBold", "GothamBlack", "SourceSansBold", "SourceSans")
F.Body   = tryFont("Gotham", "GothamMedium", "SourceSans")
F.Medium = tryFont("GothamMedium", "Gotham", "SourceSans")
F.Button = tryFont("GothamBold", "GothamSemibold", "SourceSansBold", "SourceSans")
F.Bold   = tryFont("GothamBold", "GothamBlack", "SourceSansBold", "SourceSans")

-- CRITICAL FIX: Triple-check all fonts are valid
-- BUG FIX: Use typeof() == "EnumItem" instead of type() == "userdata"
for key, value in pairs(F) do
	if not value or typeof(value) ~= "EnumItem" then
		F[key] = DEFAULT_FONT
	end
end

-- CRITICAL FIX: Final fallback - directly assign if still nil
F.Bold = F.Bold or DEFAULT_FONT
F.Medium = F.Medium or DEFAULT_FONT
F.Body = F.Body or DEFAULT_FONT
F.Title = F.Title or DEFAULT_FONT
F.Button = F.Button or DEFAULT_FONT

-- ═══════════════════════════════════════════════════════════════════════════════
-- COLOR SAFETY
-- Ensure ALL colors exist so TextColor3/BackgroundColor3 never get nil.
-- ═══════════════════════════════════════════════════════════════════════════════

-- Base colors
C.Pink       = C.Pink       or Color3.fromRGB(236, 72, 153)
C.Green      = C.Green      or Color3.fromRGB(34, 197, 94)
C.Red        = C.Red        or Color3.fromRGB(239, 68, 68)
C.Purple     = C.Purple     or Color3.fromRGB(139, 92, 246)
C.Cyan       = C.Cyan       or Color3.fromRGB(6, 182, 212)
C.Blue       = C.Blue       or Color3.fromRGB(59, 130, 246)
C.Orange     = C.Orange     or Color3.fromRGB(249, 115, 22)
C.Yellow     = C.Yellow     or Color3.fromRGB(234, 179, 8)
C.White      = C.White      or Color3.fromRGB(255, 255, 255)
C.Black      = C.Black      or Color3.fromRGB(0, 0, 0)
C.Amber      = C.Amber      or Color3.fromRGB(245, 158, 11)

-- Dark variants
C.PinkDark   = C.PinkDark   or Color3.fromRGB(190, 24, 93)
C.GreenDark  = C.GreenDark  or Color3.fromRGB(22, 163, 74)
C.RedDark    = C.RedDark    or Color3.fromRGB(185, 28, 28)
C.PurpleDark = C.PurpleDark or Color3.fromRGB(109, 40, 217)
C.CyanDark   = C.CyanDark   or Color3.fromRGB(14, 116, 144)
C.BlueDark   = C.BlueDark   or Color3.fromRGB(29, 78, 216)
C.AmberDark  = C.AmberDark  or Color3.fromRGB(217, 119, 6)

-- Pale variants
C.PinkPale   = C.PinkPale   or Color3.fromRGB(252, 231, 243)
C.GreenPale  = C.GreenPale  or Color3.fromRGB(220, 252, 231)
C.RedPale    = C.RedPale    or Color3.fromRGB(254, 226, 226)
C.BluePale   = C.BluePale   or Color3.fromRGB(219, 234, 254)
C.PurplePale = C.PurplePale or Color3.fromRGB(237, 233, 254)
C.CyanPale   = C.CyanPale   or Color3.fromRGB(224, 242, 254)
C.AmberPale  = C.AmberPale  or Color3.fromRGB(254, 243, 199)

-- Grays
C.Gray100    = C.Gray100    or Color3.fromRGB(243, 244, 246)
C.Gray200    = C.Gray200    or Color3.fromRGB(229, 231, 235)
C.Gray300    = C.Gray300    or Color3.fromRGB(209, 213, 219)
C.Gray400    = C.Gray400    or Color3.fromRGB(156, 163, 175)
C.Gray500    = C.Gray500    or Color3.fromRGB(107, 114, 128)
C.Gray600    = C.Gray600    or Color3.fromRGB(75, 85, 99)
C.Gray700    = C.Gray700    or Color3.fromRGB(55, 65, 81)
C.Gray800    = C.Gray800    or Color3.fromRGB(31, 41, 55)
C.Gray900    = C.Gray900    or Color3.fromRGB(17, 24, 39)

-- Extra safety colors
C.Bg         = C.Bg         or Color3.fromRGB(246, 248, 252)

-- ═══════════════════════════════════════════════════════════════════════════════
-- DARK MODE COLOR DEFINITIONS - CRITICAL FIX: Must be defined BEFORE any functions!
-- Bug fixed: DarkColors was defined at line 9540+ but used in closures earlier
-- This caused "attempt to index nil" errors
-- ═══════════════════════════════════════════════════════════════════════════════
local DarkColors = {
	Bg = Color3.fromRGB(17, 24, 39),
	Surface = Color3.fromRGB(31, 41, 55),
	Card = Color3.fromRGB(45, 55, 72),
	CardAlt = Color3.fromRGB(55, 65, 81),
	TextPrimary = Color3.fromRGB(243, 244, 246),
	TextSecondary = Color3.fromRGB(156, 163, 175),
	TextMuted = Color3.fromRGB(107, 114, 128),
	Border = Color3.fromRGB(75, 85, 99),
}

local LightColors = {
	Bg = C.Bg or Color3.fromRGB(246, 248, 252),
	Surface = C.Gray100 or Color3.fromRGB(243, 244, 246),
	Card = C.White or Color3.fromRGB(255, 255, 255),
	CardAlt = C.Gray100 or Color3.fromRGB(243, 244, 246),
	TextPrimary = C.Gray900 or Color3.fromRGB(17, 24, 39),
	TextSecondary = C.Gray700 or Color3.fromRGB(55, 65, 81),
	TextMuted = C.Gray500 or Color3.fromRGB(107, 114, 128),
	Border = C.Gray200 or Color3.fromRGB(229, 231, 235),
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- MOBILE RESPONSIVE SYSTEM
-- ═══════════════════════════════════════════════════════════════════════════════

local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera

-- Device detection (CRITICAL FIX: Added IS_TINY_PHONE for ultra-small phones like iPhone SE)
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local IS_TABLET = IS_MOBILE and (Camera.ViewportSize.X >= 768 or Camera.ViewportSize.Y >= 768)
local IS_SMALL_PHONE = IS_MOBILE and not IS_TABLET and (Camera.ViewportSize.X < 400 or Camera.ViewportSize.Y < 700)
local IS_TINY_PHONE = IS_MOBILE and not IS_TABLET and (Camera.ViewportSize.X <= 380 or Camera.ViewportSize.Y <= 680)

local ViewportSize = Camera.ViewportSize

-- CRITICAL UI FIX: More aggressive scaling for small phones
local function getScale()
	local minDim = math.min(ViewportSize.X, ViewportSize.Y)
	if minDim < 350 then return 0.55 end  -- SUPER TINY phones
	if minDim < 380 then return 0.65 end  -- TINY phones like iPhone SE
	if minDim < 400 then return 0.72 end  -- Small phones
	if minDim < 500 then return 0.85 end
	if minDim < 768 then return 0.95 end
	return 1.0
end

local function px(baseValue) return math.floor(baseValue * getScale()) end

-- CRITICAL FIX: Better text sizing for tiny phones - more readable
local function textSize(baseSize) 
	local minSize = IS_TINY_PHONE and 10 or (IS_SMALL_PHONE and 11 or 12)
	return math.max(minSize, math.floor(baseSize * getScale())) 
end

-- CRITICAL FIX: More padding/spacing on small screens to reduce bunching
local function padSize(base) 
	if IS_TINY_PHONE then return math.max(4, math.floor(base * 0.6)) end
	if IS_SMALL_PHONE then return math.max(5, math.floor(base * 0.75)) end
	return math.floor(base * getScale())
end

-- CRITICAL FIX: Card heights that scale properly
local function cardHeight(baseHeight)
	if IS_TINY_PHONE then return math.max(70, math.floor(baseHeight * 0.7)) end
	if IS_SMALL_PHONE then return math.max(80, math.floor(baseHeight * 0.85)) end
	return baseHeight
end

-- CRITICAL FIX: Proper minimum touch target for tiny phones
local function btnHeight(baseHeight) 
	local scaled = math.floor(baseHeight * getScale())
	local minTarget = IS_TINY_PHONE and 36 or (IS_SMALL_PHONE and 40 or 44)
	return IS_MOBILE and math.max(minTarget, scaled) or scaled
end

local function cardWidth()
	if IS_TINY_PHONE then return ViewportSize.X - 8 end
	if IS_SMALL_PHONE then return ViewportSize.X - 12 end
	if IS_MOBILE then return math.min(ViewportSize.X - 20, 350) end
	return 350
end

-- CRITICAL FIX: Icon sizes that scale for small phones
local function iconSize(base)
	if IS_TINY_PHONE then return math.max(36, math.floor(base * 0.62)) end
	if IS_SMALL_PHONE then return math.max(42, math.floor(base * 0.75)) end
	return base
end

local function formatMoneyShort(amount)
	amount = tonumber(amount) or 0
	if amount >= 1000000000 then
		return string.format("$%.1fB", amount / 1000000000)
	elseif amount >= 1000000 then
		return string.format("$%.1fM", amount / 1000000)
	elseif amount >= 1000 then
		return string.format("$%.1fK", amount / 1000)
	end
	return string.format("$%d", amount)
end

-- CRITICAL FIX: formatNumber function for displaying large numbers nicely
local function formatNumber(num)
	num = tonumber(num) or 0
	if num >= 1000000000 then
		return string.format("%.1fB", num / 1000000000)
	elseif num >= 1000000 then
		return string.format("%.1fM", num / 1000000)
	elseif num >= 1000 then
		return string.format("%.1fK", num / 1000)
	end
	return tostring(math.floor(num))
end

-- ═══════════════════════════════════════════════════════════════════════════════

local FULL_EVENT_ACTIVITIES -- forward declaration; populated later in file
local ActivityEventTemplates -- forward declaration; populated later in file
local CombatEventTemplates -- forward declaration; populated later in file

local ActivitiesScreen = {}
ActivitiesScreen.__index = ActivitiesScreen

-- Remotes (optimized - fast lookup)
local remotesFolder = ReplicatedStorage:FindFirstChild("LifeRemotes") or ReplicatedStorage:WaitForChild("LifeRemotes", 3)
local function getRemote(name)
	return remotesFolder and (remotesFolder:FindFirstChild(name) or remotesFolder:WaitForChild(name, 1))
end
local DoActivity = getRemote("DoActivity")
local CommitCrime = getRemote("CommitCrime")
local DoPrisonAction = getRemote("DoPrisonAction")

-- Activity Data - Must match server's Activities IDs!
-- CRITICAL FIX: Added minigames to MORE activities for increased variety and engagement!
local MindBody = {
	-- ═══════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: All activities now show ACTUAL stat numbers!
	-- User bug: "it says +HEALTH +LOOKS BUT NOT A NUMBER AMT"
	-- ═══════════════════════════════════════════════════════════════════════════
	{ id = "read", name = "Read a Book", emoji = "📖", effect = "+5 Smarts +2 Happiness", minAge = 5, cost = 0, hasMinigame = true, minigameType = "qte" },
	{ id = "study", name = "Study", emoji = "📚", effect = "+6 Smarts", minAge = 5, cost = 0, hasMinigame = true, minigameType = "mash" },
	{ id = "meditate", name = "Meditate", emoji = "🧘", effect = "+5 Happiness +2 Health", minAge = 8, cost = 0, hasMinigame = true, minigameType = "qte" },
	{ id = "gym", name = "Go to the Gym", emoji = "💪", effect = "+8 Health +3 Looks", minAge = 14, cost = 0, hasMinigame = true, minigameType = "mash" },
	{ id = "run", name = "Go for a Run", emoji = "🏃", effect = "+7 Health +3 Happiness", minAge = 6, cost = 0, hasMinigame = true, minigameType = "mash" },
	{ id = "yoga", name = "Yoga", emoji = "🧘‍♀️", effect = "+6 Health +4 Happiness", minAge = 10, cost = 0, hasMinigame = true, minigameType = "qte" },
	{ id = "spa", name = "Spa Day", emoji = "💆", effect = "+4 Looks +8 Happiness +2 Health", minAge = 16, cost = 200, hasMinigame = true, minigameType = "qte" },
	{ id = "salon", name = "Salon Visit", emoji = "💇", effect = "+5 Looks +3 Happiness", minAge = 12, cost = 80 },
	-- CRITICAL FIX #BUG-2: Driver's license is one-time and blocked by existing license
	{ id = "drivers_license", name = "Get Driver's License", emoji = "🚗", effect = "Get your license!", minAge = 16, cost = 50, hasMinigame = true, minigameType = "qte", oneTime = true, blockedByFlags = { "has_drivers_license" } },
	{ id = "martial_arts", name = "Martial Arts Class", emoji = "🥋", effect = "+6 Health +3 Looks +2 Happiness", minAge = 8, cost = 100, hasMinigame = true, minigameType = "combat" },
	
	-- ═══════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Added medical activities for health management!
	-- User bug: "health can be hard to manage and few things gives positive health"
	-- ═══════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Medical activities - better descriptions, blocked in jail
	-- User complaint: "DOCTOR VISIT SHOULD BE LIKE BITLIFE" + "HOSPITAL TREATMENT SURGERY CHIROPRACTOR SHOULDNT LET ME DO IT WHILE IN JAIL"
	{ id = "doctor", name = "Doctor Visit", emoji = "🩺", effect = "Check your health", minAge = 0, cost = 100, isMedical = true },
	{ id = "dentist", name = "Dentist", emoji = "🦷", effect = "Dental checkup", minAge = 3, cost = 150, isMedical = true },
	{ id = "therapist", name = "Therapist", emoji = "🧠", effect = "Talk about your feelings", minAge = 10, cost = 200, isMedical = true },
	{ id = "doctor_visit", name = "Full Checkup", emoji = "🏥", effect = "Complete health screening", minAge = 0, cost = 500, isMedical = true },
	{ id = "hospital_treatment", name = "Hospital Treatment", emoji = "🏨", effect = "Treat health issues", minAge = 0, cost = 5000, isMedical = true },
	-- CRITICAL FIX #SURGERY-1: Surgery now has risk and yearly cooldown!
	-- User bug: "I CAN SPAM SURGERY AND IT GIVES +40 HEALTH?!??!! THATS WAY TO MUCH"
	{ id = "get_surgery", name = "Surgery", emoji = "🔪", effect = "+40 Health (35% risk!)", minAge = 0, cost = 20000, isMedical = true, hasRisk = true, riskPercent = 35, yearCooldown = true },
	{ id = "chiropractor", name = "Chiropractor", emoji = "🦴", effect = "Spinal adjustment", minAge = 16, cost = 100, isMedical = true },
	{ id = "diet", name = "Go on a Diet", emoji = "🥗", effect = "+5 Health +3 Looks", minAge = 14, cost = 0 },
	{ id = "swimming", name = "Go Swimming", emoji = "🏊", effect = "+7 Health +4 Happiness", minAge = 6, cost = 0 },
	{ id = "cycling", name = "Go Cycling", emoji = "🚴", effect = "+7 Health +3 Happiness", minAge = 8, cost = 0 },
	{ id = "walk", name = "Take a Walk", emoji = "🚶", effect = "+4 Health +3 Happiness", minAge = 3, cost = 0 },
	-- CRITICAL FIX: Replaced addiction-related activities with TOS-safe alternatives
	-- Old quit_smoking/quit_drinking removed per TOS compliance
	{ id = "meditation", name = "Meditation", emoji = "🧘", effect = "+3 Health +5 Happiness", minAge = 10, cost = 0 },
	{ id = "stress_management", name = "Stress Management", emoji = "🌿", effect = "+4 Health +4 Happiness", minAge = 14, cost = 50 },
	{ id = "sleep_better", name = "Improve Sleep Habits", emoji = "😴", effect = "+5 Health +3 Happiness", minAge = 12, cost = 0 },
	{ id = "healthy_cooking", name = "Healthy Cooking", emoji = "🥦", effect = "+4 Health +2 Smarts", minAge = 14, cost = 30 },
	{ id = "breathing_exercises", name = "Breathing Exercises", emoji = "🌬️", effect = "+2 Health +4 Happiness", minAge = 8, cost = 0 },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- MY STUFF TAB - Vehicle & Property upgrades that actually matter!
-- User complaint: "bought a ferrari and no car stuff popped up"
-- These get their own dedicated tab so players can find them easily
-- ═══════════════════════════════════════════════════════════════════════════
local MyStuffActivities = {
	-- VEHICLE SECTION
	-- CRITICAL FIX: Use "has_land_vehicle" instead of "has_vehicle" so Private Jets/Yachts
	-- don't show car-specific activities (car wash, performance upgrade, customize ride, etc.)
	{ id = "car_wash", name = "Wash Your Car", emoji = "🚿", effect = "+3 Happiness", minAge = 16, cost = 25, requiresFlag = "has_land_vehicle", section = "vehicle" },
	{ id = "car_maintenance", name = "Car Service", emoji = "🔧", effect = "+2 Smarts +2 Happy", minAge = 16, cost = 200, requiresFlag = "has_land_vehicle", section = "vehicle" },
	{ id = "car_upgrade", name = "Performance Upgrade", emoji = "⚡", effect = "+8 Happiness", minAge = 18, cost = 3000, requiresFlag = "has_land_vehicle", section = "vehicle" },
	{ id = "car_customize", name = "Customize Ride", emoji = "🎨", effect = "+10 Happy +3 Looks", minAge = 18, cost = 1500, requiresFlag = "has_land_vehicle", section = "vehicle" },
	-- HOME SECTION
	{ id = "home_cleaning", name = "Deep Clean", emoji = "🧹", effect = "+3 Health +3 Happy", minAge = 18, cost = 0, requiresFlag = "homeowner", section = "home" },
	{ id = "home_garden", name = "Plant a Garden", emoji = "🌻", effect = "+5 Happy +3 Health", minAge = 18, cost = 100, requiresFlag = "homeowner", section = "home" },
	{ id = "home_decorate", name = "Redecorate", emoji = "🛋️", effect = "+8 Happy +2 Looks", minAge = 18, cost = 500, requiresFlag = "homeowner", section = "home" },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- EDUCATION (Like BitLife!) - Go back to school, get GED, etc.
-- CRITICAL FIX: Added minigames to education for exam-style gameplay!
-- ═══════════════════════════════════════════════════════════════════════════
local Education = {
	-- ═══════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Education activities now show stat impacts!
	-- ═══════════════════════════════════════════════════════════════════════════
	-- SCHOOL ACTIVITIES (for current students)
	{ id = "do_homework", name = "Do Homework", emoji = "📝", effect = "+4 Smarts", minAge = 5, maxAge = 22, cost = 0 },
	{ id = "study_hard", name = "Study Hard", emoji = "📖", effect = "+6 Smarts -1 Happiness", minAge = 5, maxAge = 22, cost = 0, hasMinigame = true, minigameType = "mash" },
	{ id = "join_club", name = "Join a Club", emoji = "🎭", effect = "+3 Happiness +2 Smarts", minAge = 10, maxAge = 22, cost = 0 },
	{ id = "sports_tryout", name = "Sports Tryout", emoji = "⚽", effect = "+4 Health +2 Happiness", minAge = 10, maxAge = 22, cost = 0, hasMinigame = true, minigameType = "mash" },
	{ id = "school_play", name = "Join School Play", emoji = "🎭", effect = "+4 Happiness +2 Looks", minAge = 8, maxAge = 18, cost = 0 },
	{ id = "ask_teacher_help", name = "Ask Teacher for Help", emoji = "👩‍🏫", effect = "+5 Smarts", minAge = 5, maxAge = 22, cost = 0 },
	{ id = "library_time", name = "Library Time", emoji = "📚", effect = "+4 Smarts +1 Happiness", minAge = 5, maxAge = 22, cost = 0 },
	-- RE-ENROLLMENT OPTIONS
	-- CRITICAL FIX #BUG-6: GED should be blocked if already completed
	{ id = "get_ged", name = "Get Your GED", emoji = "📜", effect = "+10 Smarts +8 Happiness", minAge = 16, cost = 150, requiresFlag = "dropped_out_high_school", blockedByFlags = { "has_ged", "has_ged_or_diploma" }, hasMinigame = true, minigameType = "mash" },
	-- CRITICAL FIX #BUG-7: Return to high school should be blocked if already have diploma/GED
	{ id = "return_high_school", name = "Return to High School", emoji = "🏫", effect = "+5 Smarts +3 Happiness", minAge = 14, cost = 0, requiresFlag = "dropped_out_high_school", blockedByFlags = { "has_diploma", "has_ged", "has_ged_or_diploma" }, maxAge = 21 },
	-- HIGHER EDUCATION
	-- CRITICAL FIX #BUG-8: Block re-enrollment in college if already have a degree
	-- CRITICAL FIX #UI-2: Added lockedText to show WHY schools are locked!
	{ id = "community_college", name = "Community College", emoji = "🎓", effect = "+8 Smarts +5 Happiness", minAge = 18, cost = 2000, requiresFlag = "has_ged_or_diploma", blockedByFlags = { "has_degree", "has_associates" }, hasMinigame = true, minigameType = "debate", lockedText = "🔒 Need diploma or GED first" },
	-- CRITICAL FIX #BUG-9: Block re-enrollment in university if already have degree
	{ id = "university", name = "Apply to University", emoji = "🏛️", effect = "+10 Smarts +6 Happiness", minAge = 18, cost = 5000, requiresFlag = "has_ged_or_diploma", blockedByFlags = { "has_degree", "has_bachelors" }, hasMinigame = true, minigameType = "debate", lockedText = "🔒 Need diploma or GED first" },
	-- Trade school and coding bootcamp - NO diploma required (alternative paths!)
	{ id = "trade_school", name = "Trade School", emoji = "🔧", effect = "+6 Smarts +5 Happiness", minAge = 18, cost = 3000, hasMinigame = true, minigameType = "mash", oneTime = true, blockedByFlags = { "in_trade_school", "trade_certified", "trade_school_graduate" } },
	{ id = "coding_bootcamp", name = "Coding Bootcamp", emoji = "💻", effect = "+12 Smarts +4 Happiness", minAge = 18, cost = 8000, hasMinigame = true, minigameType = "hacking", oneTime = true, blockedByFlags = { "in_bootcamp", "bootcamp_graduate", "bootcamp_enrolled" } },
	-- CRITICAL FIX #BUG-5: Professional schools should be blocked if already completed
	-- CRITICAL FIX #UI-1: Added lockedText to show WHY schools are locked!
	{ id = "medical_school", name = "Medical School", emoji = "🏥", effect = "+15 Smarts +3 Happiness", minAge = 22, cost = 50000, requiresFlag = "has_degree", blockedByFlags = { "medical_degree", "doctor" }, hasMinigame = true, minigameType = "debate", lockedText = "🔒 Complete a 4-year degree first" },
	{ id = "law_school", name = "Law School", emoji = "⚖️", effect = "+14 Smarts +2 Happiness", minAge = 22, cost = 40000, requiresFlag = "has_degree", blockedByFlags = { "law_degree", "lawyer", "attorney" }, hasMinigame = true, minigameType = "debate", lockedText = "🔒 Complete a 4-year degree first" },
	{ id = "business_school", name = "Business School", emoji = "💼", effect = "+12 Smarts +4 Happiness", minAge = 22, cost = 35000, requiresFlag = "has_degree", blockedByFlags = { "mba", "business_degree" }, hasMinigame = true, minigameType = "debate", lockedText = "🔒 Complete a 4-year degree first" },
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: STUDENT LOAN PAYMENT OPTIONS
	-- User request: "I still don't know how to pay my student debt"
	-- "THIS MEANS LIKE HAVE A PAY LOAN BUTTON IN EDUCATIONSCREEN OR SOMETHING"
	-- ═══════════════════════════════════════════════════════════════════════════════
	{ id = "pay_student_loan_small", name = "Pay Student Loan ($1,000)", emoji = "💳", effect = "-$1,000 Debt", minAge = 18, cost = 1000, requiresFlag = "has_student_loans", isLoanPayment = true, loanAmount = 1000 },
	{ id = "pay_student_loan_medium", name = "Pay Student Loan ($5,000)", emoji = "💳", effect = "-$5,000 Debt", minAge = 18, cost = 5000, requiresFlag = "has_student_loans", isLoanPayment = true, loanAmount = 5000 },
	{ id = "pay_student_loan_large", name = "Pay Student Loan ($10,000)", emoji = "💳", effect = "-$10,000 Debt", minAge = 18, cost = 10000, requiresFlag = "has_student_loans", isLoanPayment = true, loanAmount = 10000 },
	{ id = "pay_off_student_loan", name = "Pay Off Entire Loan", emoji = "🎉", effect = "Clear all student debt!", minAge = 18, cost = 0, requiresFlag = "has_student_loans", isLoanPayment = true, loanAmount = "all" },
}

-- CRITICAL FIX: Added minigames to social activities for more engaging gameplay!
-- CRITICAL FIX #ROYAL-COSTS: Royalty gets more expensive, exclusive activities
local Social = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: DATING & ROMANCE ACTIVITIES - These were completely missing!
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: All activities now show ACTUAL stat numbers!
	-- ═══════════════════════════════════════════════════════════════════════════════
	{ id = "look_for_love", name = "Look for Love", emoji = "💕", effect = "+5 Happiness - Meet someone!", minAge = 16, cost = 0, requiresSingle = true },
	{ id = "online_dating", name = "Online Dating", emoji = "📱", effect = "+3 Happiness", minAge = 18, cost = 0, requiresSingle = true },
	{ id = "speed_dating", name = "Speed Dating", emoji = "⏱️", effect = "+4 Happiness", minAge = 18, cost = 50, requiresSingle = true },
	{ id = "go_on_date", name = "Go on a Date", emoji = "💑", effect = "+8 Happiness +Relationship", minAge = 16, cost = 50, requiresPartner = true },
	{ id = "romantic_dinner", name = "Romantic Dinner", emoji = "🍕", effect = "+10 Happiness +Relationship", minAge = 18, cost = 150, requiresPartner = true },
	{ id = "spend_time_partner", name = "Spend Time Together", emoji = "💞", effect = "+6 Happiness +Relationship", minAge = 16, cost = 0, requiresPartner = true },
	-- CRITICAL FIX #BUG-3: Flirt now works both single (to find love) OR with partner (to strengthen bond)
	{ id = "flirt", name = "Flirt", emoji = "😉", effect = "+4 Happiness", minAge = 16, cost = 0 },
	-- CRITICAL FIX #BUG-14: Propose should be blocked if already engaged/married
	{ id = "propose", name = "Propose", emoji = "💍", effect = "+15 Happiness 💍", minAge = 18, cost = 500, requiresPartner = true, blockedByFlags = { "engaged", "married" } },
	-- CRITICAL FIX #BUG-15: Plan wedding blocked if already married or no longer engaged
	{ id = "plan_wedding", name = "Plan Wedding", emoji = "💒", effect = "+20 Happiness 💒", minAge = 18, cost = 5000, requiresEngaged = true, blockedByFlags = { "married" } },
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- FRIEND ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	{ id = "make_friends", name = "Make New Friends", emoji = "👋", effect = "+5 Happiness", minAge = 5, cost = 0 },
	{ id = "hang_with_friends", name = "Hang with Friends", emoji = "🤝", effect = "+6 Happiness", minAge = 5, cost = 0, hasMinigame = true, minigameType = "qte" },
	-- CRITICAL FIX #BUG-4: Friend trip needs driver's license since you're driving
	{ id = "friend_trip", name = "Friends Trip", emoji = "🚗", effect = "+12 Happiness +3 Health", minAge = 16, cost = 500, requiresFlag = "has_drivers_license" },
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PARTY & SOCIAL ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	{ id = "party", name = "Go to a Party", emoji = "🎉", effect = "+5 Happiness", minAge = 14, cost = 0, hasMinigame = true, minigameType = "mash" },
	{ id = "nightclub", name = "Nightclub", emoji = "🕺", effect = "+6 Happiness -2 Health", minAge = 21, cost = 50, hasMinigame = true, minigameType = "mash" },
	{ id = "host_party", name = "Host a Party", emoji = "🎊", effect = "+8 Happiness", minAge = 16, cost = 300, hasMinigame = true, minigameType = "qte" },
	{ id = "karaoke", name = "Karaoke Night", emoji = "🎤", effect = "+6 Happiness +1 Looks", minAge = 10, cost = 20, hasMinigame = true, minigameType = "mash" },
	-- CRITICAL FIX #BUG-12: Combat activities need proper effects shown and blocking when injured
	{ id = "pick_fight", name = "Pick a Fight", emoji = "👊", effect = "-Health (risky!)", minAge = 14, cost = 0, isCombat = true, hasMinigame = true, minigameType = "combat", blockedByFlags = { "injured", "hospitalized", "recovering" } },
	-- CRITICAL FIX #DUPLICATE-1: Removed club_fight - was duplicate of pick_fight
	-- User feedback: "club fight, pick a fight inside of social tab are legit the same thing"
}

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #ROYAL-COSTS: Royal-exclusive social activities with luxury costs
-- These replace normal activities for royalty - much more expensive and exclusive!
-- ═══════════════════════════════════════════════════════════════════════════════
local RoyalSocial = {
	-- DATING (much more expensive for royalty - you're royalty, go big or go home!)
	{ id = "royal_look_for_love", name = "Royal Matchmaking", emoji = "👑💕", effect = "+8 Happiness - Meet eligible nobility!", minAge = 16, cost = 5000, requiresSingle = true },
	{ id = "royal_gala_date", name = "Private Gala Date", emoji = "👑💃", effect = "+15 Happiness +Relationship", minAge = 18, cost = 25000, requiresPartner = true },
	{ id = "royal_dinner", name = "Michelin Star Dinner", emoji = "👑🍽️", effect = "+12 Happiness +Relationship +3 Looks", minAge = 18, cost = 10000, requiresPartner = true },
	{ id = "royal_spend_time", name = "Yacht Day Together", emoji = "👑⛵", effect = "+10 Happiness +Relationship", minAge = 16, cost = 5000, requiresPartner = true },
	{ id = "royal_gift_jewelry", name = "Give Designer Jewelry Gift", emoji = "👑💎", effect = "+15 Relationship +5 Happiness", minAge = 16, cost = 50000, requiresPartner = true },
	{ id = "royal_gift_car", name = "Gift a Luxury Car", emoji = "👑🚗", effect = "+20 Relationship +10 Happiness", minAge = 18, cost = 250000, requiresPartner = true },
	{ id = "royal_propose", name = "Propose (Royal Style)", emoji = "👑💍", effect = "+20 Happiness 💍 +Fame", minAge = 18, cost = 100000, requiresPartner = true },
	{ id = "royal_plan_wedding", name = "Plan Royal Wedding", emoji = "👑💒", effect = "+25 Happiness 💒 +Popularity", minAge = 18, cost = 5000000, requiresEngaged = true },
	-- FRIENDS (royalty has expensive taste)
	{ id = "royal_polo_friends", name = "Polo Match with Friends", emoji = "👑🏇", effect = "+10 Happiness +2 Health", minAge = 12, cost = 15000 },
	{ id = "royal_ski_trip", name = "Private Ski Resort Trip", emoji = "👑⛷️", effect = "+15 Happiness +5 Health", minAge = 16, cost = 100000 },
	{ id = "royal_private_island", name = "Private Island Getaway", emoji = "👑🏝️", effect = "+20 Happiness +8 Health", minAge = 18, cost = 500000 },
	-- PARTIES (royal parties are legendary)
	{ id = "royal_ball", name = "Host a Royal Ball", emoji = "👑🎭", effect = "+12 Happiness +5 Popularity", minAge = 18, cost = 250000 },
	{ id = "royal_charity_gala", name = "Charity Gala Host", emoji = "👑❤️", effect = "+8 Happiness +10 Popularity", minAge = 16, cost = 500000 },
	{ id = "royal_vip_club", name = "VIP Members Club", emoji = "👑🥂", effect = "+8 Happiness +2 Fame", minAge = 21, cost = 10000 },
}

-- CRITICAL FIX: All Entertainment activities show stat numbers!
local Entertainment = {
	{ id = "tv", name = "Watch TV", emoji = "📺", effect = "+2 Happiness", minAge = 2, cost = 0 },
	{ id = "games", name = "Play Video Games", emoji = "🎮", effect = "+3 Happiness +1 Smarts", minAge = 5, cost = 0, hasMinigame = true, minigameType = "mash" },
	{ id = "movies", name = "Go to Movies", emoji = "🎬", effect = "+3 Happiness", minAge = 5, cost = 20, hasMinigame = true, minigameType = "qte" },
	{ id = "concert", name = "Concert", emoji = "🎤", effect = "+5 Happiness", minAge = 12, cost = 150, hasMinigame = true, minigameType = "mash" },
	{ id = "vacation", name = "Vacation", emoji = "✈️", effect = "+10 Happiness +4 Health", minAge = 5, cost = 2000, hasMinigame = true, minigameType = "qte" },
	{ id = "arcade", name = "Arcade", emoji = "🕹️", effect = "+5 Happiness +2 Smarts", minAge = 8, cost = 30, hasMinigame = true, minigameType = "mash" },
}

-- Crime IDs MUST match server's Crimes table exactly!
-- CRITICAL FIX: Added diverse minigames for ALL crimes for maximum engagement!
local Crimes = {
	-- PETTY CRIMES
	-- CRITICAL FIX: Porch pirate now has QTE minigame (grab and run!)
	{ id = "porch_pirate", name = "Porch Pirate", emoji = "📦", risk = 20, reward = "$10-$200", minAge = 10, hasMinigame = true, minigameType = "qte" },
	-- CRITICAL FIX: Shoplift now has QTE minigame (slip items and escape!)
	{ id = "shoplift", name = "Shoplift", emoji = "🛒", risk = 25, reward = "$20-$150", minAge = 8, hasMinigame = true, minigameType = "qte" },
	{ id = "pickpocket", name = "Pickpocket", emoji = "👛", risk = 35, reward = "$30-$300", minAge = 10, hasMinigame = true, minigameType = "qte" },
	-- VIOLENCE (Combat-based crimes with full combat system!)
	{ id = "assault", name = "Assault", emoji = "👊", risk = 45, reward = "$0", minAge = 14, isCombat = true, hasMinigame = true, minigameType = "combat" },
	{ id = "mugging", name = "Mugging", emoji = "🔪", risk = 55, reward = "$50-$500", minAge = 16, isCombat = true, hasMinigame = true, minigameType = "combat" },
	-- PROPERTY CRIMES
	{ id = "burglary", name = "Burglary", emoji = "🏠", risk = 50, reward = "$500-$5K", minAge = 16, hasMinigame = true, minigameType = "heist" },
	-- CRITICAL FIX: Car theft now has getaway minigame!
	{ id = "car_theft", name = "Car Theft", emoji = "🚙", risk = 50, reward = "$3K-$15K", minAge = 16, hasMinigame = true, minigameType = "getaway" },
	{ id = "gta", name = "Grand Theft Auto", emoji = "🚗", risk = 60, reward = "$2K-$20K", minAge = 16, hasMinigame = true, minigameType = "getaway" },
	-- WHITE COLLAR
	-- CRITICAL FIX: Tax fraud now has hacking minigame (cooking the books!)
	{ id = "tax_fraud", name = "Tax Fraud", emoji = "📋", risk = 35, reward = "$5K-$50K", minAge = 18, hasMinigame = true, minigameType = "hacking" },
	-- CRITICAL FIX: Identity theft now has hacking minigame!
	{ id = "identity_theft", name = "Identity Theft", emoji = "👤", risk = 40, reward = "$1K-$20K", minAge = 16, hasMinigame = true, minigameType = "hacking" },
	-- SERIOUS CRIMES
	-- CRITICAL FIX: Dealing now has QTE minigame (make the deal!)
	-- CRITICAL FIX: Changed from 💊 pill to 🔫 gun for TOS compliance (arms dealing, not drugs)
	{ id = "illegal_dealing", name = "Arms Dealing", emoji = "🔫", risk = 55, reward = "$500-$10K", minAge = 18, hasMinigame = true, minigameType = "qte" },
	-- REMOVED: Extortion (combined with intimidation in mafia operations)
	-- CRITICAL FIX: Arson now has QTE minigame (set the fire and run!)
	{ id = "arson", name = "Arson", emoji = "🔥", risk = 70, reward = "$0-$1K", minAge = 18, hasMinigame = true, minigameType = "qte" },
	-- MAJOR CRIMES
	{ id = "bank_robbery", name = "Bank Robbery", emoji = "🏦", risk = 80, reward = "$10K-$500K", minAge = 18, hasMinigame = true, minigameType = "heist" },
	-- CRITICAL FIX: Kidnapping now has combat minigame (subdue the target!)
	{ id = "kidnapping", name = "Kidnapping", emoji = "🚐", risk = 85, reward = "$10K-$200K", minAge = 18, hasMinigame = true, minigameType = "combat" },
	-- CRITICAL FIX: Murder now has combat minigame!
	{ id = "murder", name = "Murder", emoji = "🔪", risk = 90, reward = "$0-$5K", minAge = 18, hasMinigame = true, minigameType = "combat" },
}

-- CRITICAL FIX: Prison activities with stat numbers
-- CRITICAL FIX: Added bail and parole options per user review
local PrisonActivities = {
	{ id = "prison_court", name = "Request Court Date", emoji = "⚖️", effect = "Schedule your trial", minAge = 0, description = "Request a court date — trial happens at your next age-up", requiresAwaitingTrial = true },
	{ id = "prison_bail", name = "Post Bail", emoji = "💰", effect = "Pay to get out (pending trial)", minAge = 0, description = "Pay bail to be released while awaiting trial", requiresAwaitingTrial = true },
	{ id = "prison_parole", name = "Apply for Parole", emoji = "📋", effect = "Early release for good behavior", minAge = 0, description = "Apply for early release (must serve 50%+ of sentence)", requiresServingSentence = true },
	{ id = "prison_escape", name = "Escape Prison", emoji = "🔓", effect = "Freedom! (Risky)", minAge = 0, risk = 90, hasMinigame = true, minigameType = "prison_escape" },
	{ id = "prison_workout", name = "Yard Workout", emoji = "💪", effect = "+Health +Looks", minAge = 0, hasMinigame = true, minigameType = "mash" },
	{ id = "prison_study", name = "Get GED", emoji = "📚", effect = "+Smarts", minAge = 0 },
	{ id = "prison_crew", name = "Join Prison Crew", emoji = "⛓️", effect = "+Respect -Health", minAge = 0, hasMinigame = true, minigameType = "fight" },
	{ id = "prison_riot", name = "Start Riot", emoji = "🔥", effect = "-Health (Very Risky)", minAge = 0, risk = 85, hasMinigame = true, minigameType = "fight" },
	{ id = "prison_snitch", name = "Snitch", emoji = "🐀", effect = "-Years +Risk", minAge = 0 },
	{ id = "prison_appeal", name = "Appeal Sentence", emoji = "⚖️", effect = "May reduce sentence ($5K)", minAge = 0, cost = 5000 },
	{ id = "prison_goodbehavior", name = "Good Behavior", emoji = "😇", effect = "-0.5 Years (once/year)", minAge = 0, description = "Demonstrate good behavior to the parole board" },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- BABY/TODDLER MISCHIEF (Ages 0-4) - Cause trouble like a little one!
-- CRITICAL FIX: Effects now show what actually happens!
-- ═══════════════════════════════════════════════════════════════════════════
local BabyMischief = {
	{ id = "cry_loudly", name = "Cry Really Loud", emoji = "😭", effect = "+3 Happiness (Got attention!)", minAge = 0, maxAge = 4 },
	{ id = "throw_food", name = "Throw Food", emoji = "🍝", effect = "+2 Happiness (Fun!)", minAge = 0, maxAge = 4 },
	{ id = "break_toy", name = "Break a Toy", emoji = "🧸", effect = "+1 Smarts (Curious!)", minAge = 0, maxAge = 4 },
	{ id = "draw_walls", name = "Draw on the Walls", emoji = "🖍️", effect = "+2 Smarts (Artist!)", minAge = 1, maxAge = 4 },
	{ id = "refuse_nap", name = "Refuse to Nap", emoji = "😤", effect = "+2 Happiness -1 Health", minAge = 0, maxAge = 4 },
	{ id = "tantrum", name = "Throw a Tantrum", emoji = "🤬", effect = "-2 Happiness +3 Attention", minAge = 1, maxAge = 4 },
	{ id = "bite_sibling", name = "Bite Someone", emoji = "🦷", effect = "-2 Happiness (Trouble!)", minAge = 1, maxAge = 4 },
	{ id = "hide_mom_keys", name = "Hide Mom's Keys", emoji = "🔑", effect = "+3 Smarts (Sneaky!)", minAge = 2, maxAge = 4 },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- CHILD MISCHIEF (Ages 5-12) - Kid trouble!
-- CRITICAL FIX: Effects now show what actually happens!
-- ═══════════════════════════════════════════════════════════════════════════
local ChildMischief = {
	{ id = "skip_chores", name = "Skip Your Chores", emoji = "🧹", effect = "+2 Happiness -1 Looks", minAge = 5, maxAge = 12 },
	{ id = "prank_sibling", name = "Prank Your Sibling", emoji = "😈", effect = "+4 Happiness", minAge = 5, maxAge = 12 },
	{ id = "sneak_candy", name = "Sneak Candy", emoji = "🍬", effect = "+3 Happiness -1 Health", minAge = 5, maxAge = 12 },
	{ id = "stay_up_late", name = "Stay Up Late", emoji = "🌙", effect = "+3 Happiness -2 Health", minAge = 5, maxAge = 12 },
	{ id = "cheat_test", name = "Cheat on a Test", emoji = "📝", effect = "+5 Smarts (if caught: -10 Smarts)", minAge = 6, maxAge = 12, risk = 25 },
	{ id = "talk_back", name = "Talk Back to Parents", emoji = "🗣️", effect = "+2 Happiness -Relationship", minAge = 5, maxAge = 12 },
	{ id = "blame_sibling", name = "Blame Your Sibling", emoji = "👉", effect = "+1 Smarts -Relationship", minAge = 5, maxAge = 12 },
	{ id = "fake_sick", name = "Fake Being Sick", emoji = "🤒", effect = "+4 Happiness (Day off!)", minAge = 6, maxAge = 12 },
	{ id = "toilet_paper_house", name = "TP Neighbor's House", emoji = "🧻", effect = "+5 Happiness (if caught: Trouble)", minAge = 8, maxAge = 12, risk = 15 },
	{ id = "ring_doorbell_run", name = "Ding Dong Ditch", emoji = "🚪", effect = "+3 Happiness", minAge = 7, maxAge = 12, risk = 10 },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- TEEN MISCHIEF (Ages 13-17) - Rebellious teen stuff
-- CRITICAL FIX: Effects now show what actually happens!
-- ═══════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Teen Mischief now TOS-compliant (removed smoking/drinking references)
local TeenMischief = {
	{ id = "sneak_out", name = "Sneak Out at Night", emoji = "🌃", effect = "+6 Happiness", minAge = 13, maxAge = 17, risk = 20 },
	{ id = "skip_class", name = "Skip Class", emoji = "🏫", effect = "+4 Happiness -2 Smarts", minAge = 13, maxAge = 17, risk = 15 },
	{ id = "party_crash", name = "Crash a Party", emoji = "🎉", effect = "+8 Happiness", minAge = 14, maxAge = 17, risk = 25 },
	{ id = "prank_call", name = "Prank Call", emoji = "📞", effect = "+4 Happiness (Risky)", minAge = 13, maxAge = 17, risk = 15 },
	{ id = "vandalize", name = "Vandalize Something", emoji = "🎨", effect = "+3 Happiness (if caught: Jail)", minAge = 13, maxAge = 17, risk = 35 },
	{ id = "bully", name = "Bully Someone", emoji = "😠", effect = "-5 Happiness (Karma)", minAge = 13, maxAge = 17, risk = 20 },
	{ id = "steal_parents_car", name = "Steal Parents' Car", emoji = "🚗", effect = "+10 Happiness (Very risky!)", minAge = 14, maxAge = 17, risk = 50 },
	{ id = "break_curfew", name = "Break Curfew", emoji = "⏰", effect = "+4 Happiness", minAge = 13, maxAge = 17, risk = 15 },
	{ id = "pull_fire_alarm", name = "Pull Fire Alarm", emoji = "🚨", effect = "+5 Happiness (VERY risky!)", minAge = 13, maxAge = 17, risk = 40 },
	{ id = "food_fight", name = "Start Food Fight", emoji = "🍕", effect = "+6 Happiness", minAge = 13, maxAge = 17, risk = 25 },
	{ id = "hack_school_wifi", name = "Hack School WiFi", emoji = "💻", effect = "+4 Happiness +2 Smarts", minAge = 14, maxAge = 17, risk = 30 },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- BABY/TODDLER PLAY ACTIVITIES (Ages 0-4)
-- ═══════════════════════════════════════════════════════════════════════════
local BabyFun = {
	{ id = "play_toys", name = "Play with Toys", emoji = "🧸", effect = "+Happiness", minAge = 0, maxAge = 5, cost = 0 },
	{ id = "watch_cartoons", name = "Watch Cartoons", emoji = "📺", effect = "+Happiness", minAge = 0, maxAge = 5, cost = 0 },
	{ id = "play_peekaboo", name = "Play Peek-a-boo", emoji = "🙈", effect = "+Happiness", minAge = 0, maxAge = 2, cost = 0 },
	{ id = "play_blocks", name = "Play with Blocks", emoji = "🧱", effect = "+Smarts +Fun", minAge = 1, maxAge = 5, cost = 0 },
	{ id = "playground", name = "Go to Playground", emoji = "🛝", effect = "+Health +Happiness", minAge = 2, maxAge = 5, cost = 0 },
	{ id = "coloring", name = "Color a Picture", emoji = "🖍️", effect = "+Happiness +Creativity", minAge = 2, maxAge = 5, cost = 0 },
	{ id = "play_dolls", name = "Play with Dolls", emoji = "👶", effect = "+Happiness", minAge = 1, maxAge = 5, cost = 0 },
	{ id = "bubbles", name = "Blow Bubbles", emoji = "🫧", effect = "+Happiness", minAge = 1, maxAge = 5, cost = 0 },
	{ id = "nap_time", name = "Take a Nap", emoji = "😴", effect = "+Health +Energy", minAge = 0, maxAge = 5, cost = 0 },
	{ id = "play_outside", name = "Play Outside", emoji = "🌳", effect = "+Health +Happiness", minAge = 1, maxAge = 5, cost = 0 },
}

-- Debug logging
local DEBUG = false
local function log(...)
	if DEBUG then print("[ActivitiesScreen]", ...) end
end
local function logWarn(...)
	warn("[ActivitiesScreen]", ...)
end

-- CRITICAL FIX: Action print helper for tracking button clicks
local function logAction(actionType, actionId, actionName, details)
	print(string.format("[ActivitiesScreen] 🔘 ACTION: %s | ID: %s | Name: %s | %s", 
		actionType or "unknown", 
		tostring(actionId or "nil"), 
		tostring(actionName or "nil"),
		details or ""
	))
end

function ActivitiesScreen.new(screenGui, blurOverlay, showBlurFunc, hideBlurFunc, playerState, onShowEventCard, onStatsChanged)
	log("=== CREATING ActivitiesScreen ===")
	local self = setmetatable({}, ActivitiesScreen)
	self.screenGui = screenGui
	self.playerState = playerState or {}
	self.showBlur = showBlurFunc
	self.hideBlur = hideBlurFunc
	self.isVisible = false
	self.currentTab = "mindbody"
	self.isDarkMode = false -- Dark mode state for theme persistence
	-- CRITICAL FIX: Store callback for showing BitLife-style event cards
	self.onShowEventCard = onShowEventCard
	-- CRITICAL FIX: Store callback to refresh main UI stats after activities
	-- User bug: "stats don't change after I complete activities"
	self.onStatsChanged = onStatsChanged
	log("Initial state - Age:", self:getAge(), "Money:", self:getMoney(), "InJail:", self:isInJail())
	self:createUI()
	
	-- CRITICAL FIX #449: Listen for gamepass purchases to refresh UI immediately
	local MarketplaceService = game:GetService("MarketplaceService")
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	
	-- Gamepass IDs
	local GAMEPASS_IDS = {
		MAFIA = 1626238769,
		ROYALTY = 1626378001,
		CELEBRITY = 1626461980,
	}
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #520: Store reference for direct gamepass prompting
	-- ═══════════════════════════════════════════════════════════════════════════════
	self._marketplaceService = MarketplaceService
	self._player = player
	self._GAMEPASS_IDS = GAMEPASS_IDS
	
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, gamePassId, wasPurchased)
		if plr ~= player or not wasPurchased then return end
		
		-- Check if it's a relevant gamepass
		for key, id in pairs(GAMEPASS_IDS) do
			if gamePassId == id then
				log(key .. " gamepass purchased! Refreshing UI...")
				
				-- Refresh the screen if it's visible
				if self.isVisible then
					task.defer(function()
						self:switchTab(self.currentTab)
					end)
					-- Also retry after a short delay
					task.delay(0.5, function()
						if self.isVisible then
							self:switchTab(self.currentTab)
						end
					end)
				end
				break
			end
		end
	end)
	
	-- Also listen for server confirmation
	local GamepassPurchased = getRemote("GamepassPurchased")
	if GamepassPurchased then
		GamepassPurchased.OnClientEvent:Connect(function(gamepassKey)
			log("Server confirmed " .. gamepassKey .. " gamepass! Refreshing...")
			if self.isVisible then
				task.defer(function()
					self:switchTab(self.currentTab)
				end)
			end
		end)
	end
	
	log("✅ ActivitiesScreen created successfully")
	return self
end

-- ════════════════════════════════════════════════════════════════════════════
-- UI STATE HEALER
-- Validates that UI state is consistent before rendering
-- Prevents ghost tabs, invalid overlays, and state mismatches
-- ════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:healUIState(state)
	if not state then return end
	
	local flags = state.Flags or {}
	local healed = 0
	
	-- ═══════════════════════════════════════════════════════════════════════
	-- PREMIUM TAB VALIDATION
	-- Ensure premium tab flags have valid backing
	-- ═══════════════════════════════════════════════════════════════════════
	
	-- Royal tab requires actual royal state
	-- CRITICAL FIX #508: Check ALL possible royalty flags for consistency!
	-- Bug: Born royals weren't getting royal tab because born_royal wasn't checked
	local isRoyal = flags.is_royalty or flags.royal_birth or flags.born_royal or flags.is_royal or
		(state.RoyalState and state.RoyalState.isRoyal)
	local isDatingRoyal = flags.dating_royalty or flags.royal_romance
	
	if not isRoyal and not isDatingRoyal then
		-- Clear any ghost royal tab state
		if self.currentTab == "royal" or self.currentTab == "dating_royal" then
			log("[UIStateHealer] Ghost royal tab - switching to mindbody")
			self.currentTab = "mindbody"
			healed = healed + 1
		end
	end
	
	-- Mafia tab requires actual mob membership
	local isInMob = flags.in_mob or (state.MobState and state.MobState.inMob)
	
	if not isInMob then
		if self.currentTab == "mafia" then
			log("[UIStateHealer] Ghost mafia tab - switching to mindbody")
			self.currentTab = "mindbody"
			healed = healed + 1
		end
	end
	
	-- Fame tab requires actual fame career
	local hasFameCareer = flags.fame_career or (state.FameState and state.FameState.careerPath)
	
	if not hasFameCareer then
		if self.currentTab == "fame" then
			log("[UIStateHealer] Ghost fame tab - switching to mindbody")
			self.currentTab = "mindbody"
			healed = healed + 1
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════
	-- PRISON TAB VALIDATION
	-- Prison tab requires being in jail
	-- ═══════════════════════════════════════════════════════════════════════
	local inJail = state.InJail or flags.in_prison or flags.incarcerated
	
	if not inJail and self.currentTab == "prison" then
		log("[UIStateHealer] Not in jail but on prison tab - switching")
		self.currentTab = "mindbody"
		healed = healed + 1
	end
	
	-- ═══════════════════════════════════════════════════════════════════════
	-- PREMIUM PATH MUTEX - Only ONE premium path can be active (UNLESS God Mode!)
	-- CRITICAL FIX: God Mode allows ALL premium tabs to coexist!
	-- ═══════════════════════════════════════════════════════════════════════
	local primaryWish = flags.primary_wish_type
	
	-- CRITICAL FIX: Check for God Mode gamepass - allows multiple premium paths!
	local gamepassOwnership = state.GamepassOwnership or {}
	local hasGodMode = flags.god_mode_gamepass or gamepassOwnership.godMode or gamepassOwnership.god_mode
	
	-- Validate current tab against primary wish (ONLY if NOT God Mode!)
	-- God Mode users can freely switch between all premium tabs they have access to
	if primaryWish and not hasGodMode then
		if primaryWish == "royalty" and (self.currentTab == "mafia" or self.currentTab == "fame") then
			log("[UIStateHealer] Tab conflicts with primary_wish_type (royalty) - fixing")
			if isRoyal then
				self.currentTab = "royal"
			elseif isDatingRoyal then
				self.currentTab = "dating_royal"
			else
				self.currentTab = "mindbody"
			end
			healed = healed + 1
		elseif primaryWish == "mafia" and (self.currentTab == "royal" or self.currentTab == "dating_royal" or self.currentTab == "fame") then
			log("[UIStateHealer] Tab conflicts with primary_wish_type (mafia) - fixing")
			if isInMob then
				self.currentTab = "mafia"
			else
				self.currentTab = "mindbody"
			end
			healed = healed + 1
		elseif primaryWish == "celebrity" and (self.currentTab == "royal" or self.currentTab == "dating_royal" or self.currentTab == "mafia") then
			log("[UIStateHealer] Tab conflicts with primary_wish_type (celebrity) - fixing")
			if hasFameCareer then
				self.currentTab = "fame"
			else
				self.currentTab = "mindbody"
			end
			healed = healed + 1
		end
	elseif hasGodMode then
		log("[UIStateHealer] God Mode active - allowing all premium tabs to coexist")
	end
	
	if healed > 0 then
		log(string.format("[UIStateHealer] Healed %d UI state issues", healed))
	end
	
	return healed
end

function ActivitiesScreen:updateState(newState)
	log("Updating state...")

	-- Store previous jail status using the SAME logic as isInJail()
	local wasInJail = false
	local wasAge = 0
	if self.playerState then
		wasAge = self.playerState.Age or 0
		-- Priority: InJail (ExtendedState) > Flags.in_prison > Flags.incarcerated
		if self.playerState.InJail == true then
			wasInJail = true
		elseif self.playerState.InJail == false then
			wasInJail = false -- Explicit false from server means NOT in jail
		elseif self.playerState.Flags then
			wasInJail = self.playerState.Flags.in_prison == true or self.playerState.Flags.incarcerated == true
		end
	end

	if newState then
		-- Capture old flags BEFORE overwriting playerState (continue-as-child detection)
		local oldFlags = (self.playerState and self.playerState.Flags) or {}
		self.playerState = newState
		
		self:healUIState(newState) 

		local newAge = newState.Age or 0
		local isNewLife = (wasAge > 5 and newAge <= 1)
		
		local isContinuedAsChild = false
		local newFlags = newState.Flags or {}
		
		-- Only trigger if NEW state has the flag but OLD state didn't
		local newHasContinueFlag = newFlags.continued_as_child == true or
		                           newFlags.inherited_from_parent == true or
		                           newFlags.new_life_started == true
		local oldHadContinueFlag = oldFlags.continued_as_child == true or
		                           oldFlags.inherited_from_parent == true or
		                           oldFlags.new_life_started == true
		
		if newHasContinueFlag and not oldHadContinueFlag then
			isContinuedAsChild = true
			log("🔄 CONTINUE AS CHILD FLAG DETECTED (first time)")
		end
		
		-- Also detect by name change mid-life (shouldn't happen in normal gameplay)
		local wasName = self.playerState and self.playerState.Name or ""
		local newName = newState.Name or ""
		if wasAge >= 10 and newName ~= "" and wasName ~= "" and newName ~= wasName then
			isContinuedAsChild = true
			log("🔄 NAME CHANGED MID-LIFE (Continue as Child detected) - Was:", wasName, "Now:", newName)
		end
		
		-- CRITICAL FIX #TIME-MACHINE-SCREEN-1: Detect Time Machine to baby!
		-- User bug: "When i used time travel back to baby i still have my kid"
		-- When someone uses Time Machine to go back to baby, we need to rebuild UI
		local isTimeMachineToBaby = false
		if wasAge > 10 and newAge == 0 and newName ~= "" and newName == wasName then
			-- Same person but went back to baby = Time Machine
			isTimeMachineToBaby = true
			log("⏰ TIME MACHINE TO BABY DETECTED! Was age:", wasAge, "Now:", newAge)
		end
		
		if isNewLife or isContinuedAsChild or isTimeMachineToBaby then
			log("🔄 LIFE RESET DETECTED! Rebuilding activities UI completely")
			log("  isNewLife:", isNewLife, "isContinuedAsChild:", isContinuedAsChild, "isTimeMachineToBaby:", isTimeMachineToBaby)
			-- Reset to default tab for new life
			self.currentTab = "mindbody"
			-- CRITICAL FIX #SCREEN-COOLDOWN-1: Clear path action cooldowns on life reset!
			-- Without this, old life's activity cooldowns persist into new life
			self._pathActionCooldowns = {}
			if self.isVisible then
				self:rebuildTabs()
				self:updateInfoBar()
				self:switchTab(self.currentTab)
			end
			return -- Don't process jail changes for new life
		end

		-- Check if jail status changed using consistent logic
		local nowInJail = self:isInJail()

		log("State updated - Age:", self:getAge(), "Money:", self:getMoney())
		log("  InJail (ExtendedState):", newState.InJail)
		log("  Flags.in_prison:", newState.Flags and newState.Flags.in_prison)
		log("  Flags.incarcerated:", newState.Flags and newState.Flags.incarcerated)
		log("  JailYearsLeft:", self:getJailYearsLeft())
		log("  wasInJail:", wasInJail, "nowInJail:", nowInJail)

		local needsRebuild = false

		if wasInJail ~= nowInJail then
			log("🔄 JAIL STATUS CHANGED! Was:", wasInJail, "Now:", nowInJail)
			needsRebuild = true

			if nowInJail then
				self.currentTab = "prison"
			elseif self.currentTab == "prison" then
				self.currentTab = "mindbody"
			end
		end

		-- Detect premium path state changes (royalty/mafia/fame gained or lost)
		local wasRoyal = oldFlags.is_royalty or oldFlags.royal_birth or oldFlags.born_royal
		local nowRoyal = newFlags.is_royalty or newFlags.royal_birth or newFlags.born_royal
			or (newState.RoyalState and newState.RoyalState.isRoyal)
		local wasDatingRoyal = oldFlags.dating_royalty or oldFlags.royal_romance
		local nowDatingRoyal = newFlags.dating_royalty or newFlags.royal_romance
		local wasInMob = oldFlags.in_mob
		local nowInMob = newFlags.in_mob or (newState.MobState and newState.MobState.inMob)
		local wasFamous = oldFlags.fame_career or oldFlags.is_famous
		local nowFamous = newFlags.fame_career or newFlags.is_famous
			or (newState.FameState and newState.FameState.careerPath)

		if (wasRoyal ~= nil) ~= (nowRoyal ~= nil)
			or (wasDatingRoyal ~= nil) ~= (nowDatingRoyal ~= nil)
			or (wasInMob ~= nil) ~= (nowInMob ~= nil)
			or (wasFamous ~= nil) ~= (nowFamous ~= nil) then
			log("🔄 PREMIUM PATH STATE CHANGED! Rebuilding tabs")
			needsRebuild = true
		end

		if needsRebuild then
			log("Rebuilding tabs due to state change")
			self:rebuildTabs()
			self:updateInfoBar()

			if self.isVisible then
				self:switchTab(self.currentTab)
			end
		end
	end
end

function ActivitiesScreen:getAge()
	local state = self.playerState
	if not state then return 18 end
	return state.Age or (state.Stats and state.Stats.Age) or 18
end

function ActivitiesScreen:getMoney()
	local state = self.playerState
	if not state then return 1000 end
	return state.Money or (state.Stats and state.Stats.Money) or 1000
end

function ActivitiesScreen:isInJail()
	local state = self.playerState
	if not state then return false end

	-- PRIORITY ORDER:
	-- 1. ExtendedState.InJail (server authoritative - synced by _G.SyncPrisonStateFromFlags)
	-- 2. Flags.in_prison (fallback)
	-- 3. Flags.incarcerated (secondary fallback)

	-- If InJail is explicitly set (true or false), use that as authoritative
	if state.InJail == true then
		log("isInJail: TRUE (from ExtendedState.InJail)")
		return true
	elseif state.InJail == false then
		log("isInJail: FALSE (from ExtendedState.InJail)")
		return false
	end

	-- Fallback to flags only if InJail is nil (not synced yet)
	local flagsInJail = (state.Flags and state.Flags.in_prison == true) 
		or (state.Flags and state.Flags.incarcerated == true)

	log("isInJail:", flagsInJail, "(from Flags - InJail was nil)")
	return flagsInJail
end

function ActivitiesScreen:getJailYearsLeft()
	local state = self.playerState
	if not state then return 0 end
	return state.JailYearsLeft or 0
end

-- ═══════════════════════════════════════════════════════════
-- ADVANCED STAT HELPERS (for skill-based activity modifiers)
-- ═══════════════════════════════════════════════════════════

function ActivitiesScreen:getHappiness()
	local state = self.playerState
	if not state then return 50 end
	return state.Happiness or (state.Stats and state.Stats.Happiness) or 50
end

function ActivitiesScreen:getSmarts()
	local state = self.playerState
	if not state then return 50 end
	return state.Smarts or (state.Stats and state.Stats.Smarts) or 50
end

function ActivitiesScreen:getHealth()
	local state = self.playerState
	if not state then return 50 end
	return state.Health or (state.Stats and state.Stats.Health) or 50
end

function ActivitiesScreen:getFlags()
	local state = self.playerState
	if not state then return {} end
	return state.Flags or {}
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Get player gender for dynamic title display
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:getGender()
	local state = self.playerState
	if not state then return "Male" end
	return state.Gender or "Male"
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Convert hardcoded dual-gender titles to gender-specific titles
-- "King/Queen" → "King" or "Queen" based on player gender
-- "Prince/Princess" → "Prince" or "Princess" based on player gender
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:getGenderAwareTitle(title)
	if not title then return title end
	
	local isFemale = self:getGender() == "Female"
	
	-- Map of dual titles to their gender-specific versions
	local replacements = {
		["King/Queen"] = isFemale and "Queen" or "King",
		["Queen/King"] = isFemale and "Queen" or "King",
		["King/Queen's Partner"] = isFemale and "King's Partner" or "Queen's Partner",
		["Queen/King's Partner"] = isFemale and "King's Partner" or "Queen's Partner",
		["Prince/Princess"] = isFemale and "Princess" or "Prince",
		["Princess/Prince"] = isFemale and "Princess" or "Prince",
		["Young Prince/Princess"] = isFemale and "Young Princess" or "Young Prince",
		["Young Princess/Prince"] = isFemale and "Young Princess" or "Young Prince",
		["Emperor/Empress"] = isFemale and "Empress" or "Emperor",
		["Empress/Emperor"] = isFemale and "Empress" or "Emperor",
		["Duke/Duchess"] = isFemale and "Duchess" or "Duke",
		["Duchess/Duke"] = isFemale and "Duchess" or "Duke",
		["Lord/Lady"] = isFemale and "Lady" or "Lord",
		["Lady/Lord"] = isFemale and "Lady" or "Lord",
	}
	
	-- Check if the title matches any dual pattern and replace
	for pattern, replacement in pairs(replacements) do
		if title == pattern or title:find(pattern, 1, true) then
			if title == pattern then
				return replacement
			end
			return title:gsub(pattern:gsub("/", "/"):gsub("([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1"), replacement)
		end
	end
	
	return title
end

-- Calculate effectiveness preview for an activity
function ActivitiesScreen:getActivityEffectiveness(activityId)
	local happiness = self:getHappiness()
	local smarts = self:getSmarts()
	local health = self:getHealth()
	local flags = self:getFlags()

	-- Mood bonus
	local moodBonus = 1.0
	if happiness >= 80 then moodBonus = 1.3
	elseif happiness >= 60 then moodBonus = 1.15
	elseif happiness <= 20 then moodBonus = 0.7
	elseif happiness <= 40 then moodBonus = 0.85
	end

	-- Smarts bonus for learning activities
	local smartsBonus = 1.0
	if activityId == "study" or activityId == "read" then
		smartsBonus = 0.8 + (smarts / 100) * 0.5
	end

	-- Health bonus for physical activities
	local healthBonus = 1.0
	if activityId == "gym" or activityId == "run" or activityId == "yoga" then
		healthBonus = 0.8 + (health / 100) * 0.5
	end

	-- Athletic background bonus
	local athleticBonus = 1.0
	if flags.athletic_child and (activityId == "gym" or activityId == "run" or activityId == "yoga") then
		athleticBonus = 1.2
	end

	return moodBonus * smartsBonus * healthBonus * athleticBonus
end

-- Get effectiveness text/emoji for display
function ActivitiesScreen:getEffectivenessIndicator(activityId)
	local effectiveness = self:getActivityEffectiveness(activityId)

	if effectiveness >= 1.3 then
		return "🔥", C.Green -- Super effective
	elseif effectiveness >= 1.1 then
		return "⬆️", C.Blue -- Boosted
	elseif effectiveness <= 0.7 then
		return "⬇️", C.Red -- Reduced
	elseif effectiveness <= 0.85 then
		return "😔", C.Amber -- Struggling
	else
		return nil, nil -- Normal
	end
end

-- Calculate crime risk modifier for preview
function ActivitiesScreen:getCrimeRiskModifier(crimeId)
	local smarts = self:getSmarts()
	local happiness = self:getHappiness()
	local flags = self:getFlags()

	local riskModifier = 0

	-- Smarts reduces risk
	local smartsReduction = math.floor((smarts - 50) / 50 * 15)
	riskModifier = riskModifier - smartsReduction

	-- Criminal experience reduces risk
	if flags.criminal_tendencies then riskModifier = riskModifier - 5 end
	if flags.petty_thief or flags.shoplifter then riskModifier = riskModifier - 5 end
	if flags.car_thief or flags.burglar then riskModifier = riskModifier - 8 end
	if flags.crew_member then riskModifier = riskModifier - 10 end
	if flags.underboss or flags.crime_boss or flags.crew_leader then riskModifier = riskModifier - 15 end

	-- Low happiness increases risk
	if happiness <= 20 then riskModifier = riskModifier + 10
	elseif happiness <= 40 then riskModifier = riskModifier + 5
	end

	return riskModifier
end

-- Get crime risk indicator for display
function ActivitiesScreen:getCrimeRiskIndicator()
	local modifier = self:getCrimeRiskModifier()

	if modifier <= -15 then
		return "🎯", C.Green -- Expert criminal
	elseif modifier <= -8 then
		return "👌", C.Blue -- Experienced
	elseif modifier >= 10 then
		return "⚠️", C.Red -- Risky state
	elseif modifier >= 5 then
		return "😰", C.Amber -- Careless
	else
		return nil, nil -- Normal
	end
end

function ActivitiesScreen:createUI()
	-- Main overlay
	self.overlay = Instance.new("Frame")
	self.overlay.Name = "ActivitiesOverlay"
	self.overlay.Size = UDim2.fromScale(1, 1)
	self.overlay.BackgroundColor3 = C.Bg
	self.overlay.Visible = false
	self.overlay.ZIndex = 80
	self.overlay.Parent = self.screenGui
	
	local HEADER_HEIGHT = IS_TINY_PHONE and 40 or (IS_SMALL_PHONE and 44 or px(50))
	local INFO_HEIGHT = IS_TINY_PHONE and 36 or (IS_SMALL_PHONE and 40 or px(46))
	local TAB_HEIGHT = IS_TINY_PHONE and 38 or btnHeight(44)
	local GAP = IS_TINY_PHONE and 3 or padSize(6)

	-- Custom header (matches OccupationScreen for consistency)
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, HEADER_HEIGHT)
	header.BackgroundColor3 = C.Gray100
	header.BorderSizePixel = 0
	header.ZIndex = 84
	header.Parent = self.overlay

	local headerBottom = Instance.new("Frame")
	headerBottom.Name = "BottomBorder"
	headerBottom.Size = UDim2.new(1, 0, 0, 1)
	headerBottom.Position = UDim2.new(0, 0, 1, -1)
	headerBottom.BackgroundColor3 = C.Gray200
	headerBottom.BorderSizePixel = 0
	headerBottom.ZIndex = 85
	headerBottom.Parent = header

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Size = UDim2.new(1, -60, 1, 0)
	titleLabel.Position = UDim2.new(0, IS_TINY_PHONE and 8 or 12, 0, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = F.Title
	titleLabel.TextSize = IS_TINY_PHONE and 14 or 16
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextColor3 = C.Gray900
	titleLabel.Text = "🎯 Activities"
	titleLabel.ZIndex = 85
	titleLabel.Parent = header

	local closeBtnSize = IS_TINY_PHONE and 28 or 32
	local closeButton = Instance.new("TextButton")
	closeButton.Name = "CloseButton"
	closeButton.Size = UDim2.new(0, closeBtnSize, 0, closeBtnSize)
	closeButton.AnchorPoint = Vector2.new(1, 0.5)
	closeButton.Position = UDim2.new(1, -10, 0.5, 0)
	closeButton.BackgroundColor3 = C.White
	closeButton.BackgroundTransparency = 0
	closeButton.Font = Enum.Font.GothamBold
	closeButton.TextScaled = false
	closeButton.TextSize = 16
	closeButton.TextColor3 = C.Gray700
	closeButton.Text = "X"
	closeButton.AutoButtonColor = false
	closeButton.ZIndex = 86
	closeButton.Parent = header
	UI.corner(closeButton, 8)

	closeButton.MouseButton1Click:Connect(function() self:hide() end)
	closeButton.MouseEnter:Connect(function()
		UI.tween(closeButton, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(239, 68, 68), BackgroundTransparency = 0 })
	end)
	closeButton.MouseLeave:Connect(function()
		UI.tween(closeButton, TweenInfo.new(0.12), { BackgroundColor3 = C.Gray200, BackgroundTransparency = 0 })
	end)

	-- Content root (prevents UI cutoff issues)
	self.contentRoot = Instance.new("Frame")
	self.contentRoot.Name = "ContentRoot"
	self.contentRoot.BackgroundTransparency = 1
	self.contentRoot.ZIndex = 80
	self.contentRoot.Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT)
	self.contentRoot.Position = UDim2.new(0, 0, 0, HEADER_HEIGHT)
	self.contentRoot.Parent = self.overlay

	-- MOBILE FIX: Responsive padding
	local contentPad = Instance.new("UIPadding")
	contentPad.PaddingLeft = UDim.new(0, padSize(8))
	contentPad.PaddingRight = UDim.new(0, padSize(8))
	contentPad.PaddingTop = UDim.new(0, GAP)
	contentPad.PaddingBottom = UDim.new(0, padSize(8))
	contentPad.Parent = self.contentRoot

	-- Layout calculations
	local infoY = 0
	local tabY = infoY + INFO_HEIGHT + GAP
	local scrollY = tabY + TAB_HEIGHT + GAP

	-- Info bar (positioned relative to contentRoot - FIXES CUT OFF ISSUE)
	self.infoBar = Instance.new("Frame")
	self.infoBar.Name = "InfoBar"
	self.infoBar.Size = UDim2.new(1, 0, 0, INFO_HEIGHT)
	self.infoBar.Position = UDim2.new(0, 0, 0, infoY)
	self.infoBar.BackgroundColor3 = C.White
	self.infoBar.ZIndex = 84
	self.infoBar.Parent = self.contentRoot
	UI.corner(self.infoBar, 12)
	UI.stroke(self.infoBar, 1, 0.9, C.Gray200)

	local infoLayout = Instance.new("UIListLayout")
	infoLayout.FillDirection = Enum.FillDirection.Horizontal
	infoLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	infoLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	infoLayout.Padding = UDim.new(0, 8)
	infoLayout.Parent = self.infoBar

	-- CRITICAL FIX: Match OccupationScreen styling for consistent look
	-- Use proper sizing and don't use TextScaled (causes weird resizing)
	self.ageChip = UI.createInfoChip(self.infoBar, {
		name = "AgeChip", icon = "", text = "Age 18",
		bgColor = C.BluePale, textColor = C.BlueDark, order = 1, width = 75
	})
	self.ageChip.icon.Text = ""
	self.ageChip.text.Text = "Age 18"
	self.ageChip.text.Position = UDim2.new(0, 10, 0, 0)
	self.ageChip.text.Size = UDim2.new(1, -20, 1, 0)
	self.ageChip.text.TextXAlignment = Enum.TextXAlignment.Center

	self.moneyChip = UI.createInfoChip(self.infoBar, {
		name = "MoneyChip", icon = "", text = "$0",
		bgColor = C.GreenPale, textColor = C.GreenDark, order = 2, width = 90
	})
	self.moneyChip.icon.Text = ""
	self.moneyChip.text.Text = "$0"
	self.moneyChip.text.Position = UDim2.new(0, 10, 0, 0)
	self.moneyChip.text.Size = UDim2.new(1, -20, 1, 0)
	self.moneyChip.text.TextXAlignment = Enum.TextXAlignment.Center

	self.statusChip = UI.createInfoChip(self.infoBar, {
		name = "StatusChip", icon = "", text = "Adult",
		bgColor = C.AmberPale, textColor = C.AmberDark, order = 3, width = 90
	})
	self.statusChip.icon.Text = ""
	self.statusChip.text.Text = "Adult"
	self.statusChip.text.Position = UDim2.new(0, 10, 0, 0)
	self.statusChip.text.Size = UDim2.new(1, -20, 1, 0)
	self.statusChip.text.TextXAlignment = Enum.TextXAlignment.Center

	-- Tab bar (positioned relative to contentRoot)
	self.tabBar = Instance.new("Frame")
	self.tabBar.Name = "TabBar"
	self.tabBar.Size = UDim2.new(1, 0, 0, TAB_HEIGHT)
	self.tabBar.Position = UDim2.new(0, 0, 0, tabY)
	self.tabBar.BackgroundColor3 = C.Gray100
	self.tabBar.ZIndex = 84
	self.tabBar.Parent = self.contentRoot
	UI.corner(self.tabBar, 12)
	UI.pad(self.tabBar, 4, 4, 4, 4)

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = self.tabBar

	self.tabBtns = {}
	self:rebuildTabs()

	-- Scroll area (positioned relative to contentRoot)
	self.contentScroll = Instance.new("ScrollingFrame")
	self.contentScroll.Name = "ContentScroll"
	self.contentScroll.Size = UDim2.new(1, 0, 1, -scrollY)
	self.contentScroll.Position = UDim2.new(0, 0, 0, scrollY)
	self.contentScroll.BackgroundTransparency = 1
	self.contentScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	self.contentScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	self.contentScroll.ScrollBarThickness = 4
	self.contentScroll.ScrollBarImageColor3 = C.Gray300
	self.contentScroll.ZIndex = 81
	self.contentScroll.Parent = self.contentRoot

	local contentLayout = Instance.new("UIListLayout")
	contentLayout.Padding = UDim.new(0, 12)
	contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
	contentLayout.Parent = self.contentScroll

	-- Modals
	self:createResultModal()
	self:createMinigameModal()

	-- Initial populate
	self:populateMindBody()
	
	-- Bind auto-theme for dynamically created elements
	self:bindThemeAutoApply()
end

function ActivitiesScreen:rebuildTabs()
	-- Clear existing tabs
	for _, child in ipairs(self.tabBar:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	self.tabBtns = {}

	local inJail = self:isInJail()
	local age = self:getAge()
	local tabs

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Check for superpowers FIRST - powers tab shows at ANY age!
	-- User bug: "powers menu isn't showing up until 18 EVEN IF I GET MY POWERS BEFORE 18"
	-- ═══════════════════════════════════════════════════════════════════════════════
	local flags = self.playerState and self.playerState.Flags or {}
	-- CRITICAL FIX #3: Powers tab ONLY shows when superhero is the ACTIVE path!
	-- BUG: "Powers section active while im in hacker path" -- has_powers flag can be set
	-- by random superhero discovery events (triggered by common flags: bookworm, brave,
	-- hospitalized, etc.) even for players on completely different paths.
	-- Previously: has_powers == true showed the tab for EVERYONE.
	-- Now: Must be on the superhero path to see the tab.
	local currentActive = self.playerState and self.playerState.ActivePath or 
		(self.playerState and self.playerState.Paths and self.playerState.Paths.active)
	local hasPowers = false
	if currentActive == "superhero" then
		-- On superhero path: show tab if they have powers OR are pursuing them
		hasPowers = flags.has_powers == true or flags.pursuing_powers == true or flags.superhero_path_started == true
	end
	
	if inJail then
		-- PRISON MODE: ONLY Prison tab - hide other tabs since they're all locked anyway
		-- User complaint: "SENSE IM IN PRISON JUST HAVE THE PRISON TAB ONLY AND HIDE EXERCISE TAB"
		tabs = {
			{ id = "prison", text = "⛓️ Prison", color = C.Gray700 },
		}
		-- CRITICAL FIX: Even in prison, show powers tab if player has powers!
		if hasPowers then
			table.insert(tabs, { id = "powers", text = "⚡ Powers", color = Color3.fromRGB(138, 43, 226) })
		end
		self.currentTab = "prison"
	elseif age < 5 then
		-- BABY/TODDLER MODE (0-4): Only fun activities and mischief
		tabs = {
			{ id = "fun", text = "🎈 Play", color = C.Purple },
			{ id = "mischief", text = "😈 Mischief", color = C.Red },
		}
		-- CRITICAL FIX: Show powers tab at ANY age if player has powers!
		if hasPowers then
			table.insert(tabs, { id = "powers", text = "⚡ Powers", color = Color3.fromRGB(138, 43, 226) })
		end
		-- Default to fun for babies
		if self.currentTab ~= "fun" and self.currentTab ~= "mischief" and self.currentTab ~= "powers" then
			self.currentTab = "fun"
		end
	elseif age < 13 then
		-- CHILD MODE (5-12): Fun, social, and mild mischief
		tabs = {
			{ id = "fun", text = "🎮 Fun", color = C.Purple },
			{ id = "social", text = "👥 Social", color = C.Pink },
			{ id = "mischief", text = "😈 Trouble", color = C.Red },
		}
		-- CRITICAL FIX: Show powers tab at ANY age if player has powers!
		if hasPowers then
			table.insert(tabs, { id = "powers", text = "⚡ Powers", color = Color3.fromRGB(138, 43, 226) })
		end
		-- Switch to appropriate tab
		if self.currentTab == "mindbody" or self.currentTab == "crime" then
			self.currentTab = "fun"
		end
	elseif age < 18 then
		-- TEEN MODE (13-17): Mischief for 13-15, Crime tab unlocks at 16
		tabs = {
			{ id = "mindbody", text = "💪 Mind", color = C.Cyan },
			{ id = "education", text = "📚 School", color = C.Amber },
			{ id = "social", text = "👥 Social", color = C.Pink },
			{ id = "mischief", text = "😈 Trouble", color = C.Red },
		}
		if age >= 16 then
			table.insert(tabs, { id = "crime", text = "🔪 Crime", color = Color3.fromRGB(127, 29, 29) })
		end
		if hasPowers then
			table.insert(tabs, { id = "powers", text = "⚡ Powers", color = Color3.fromRGB(138, 43, 226) })
		end
		if self.currentTab == "crime" and age < 16 then
			self.currentTab = "mischief"
		end
	else
		-- ADULT MODE (18+): Full activities + Education + My Stuff (BitLife style)
		tabs = {
			{ id = "mindbody", text = "Mind", color = C.Cyan },
			{ id = "education", text = "📚 Learn", color = C.Amber },
			{ id = "mystuff", text = "🏠 Stuff", color = C.Green },
			{ id = "social", text = "Social", color = C.Pink },
			{ id = "crime", text = "Crime", color = C.Red },
		}
		
		-- CRITICAL FIX: Show powers tab for adults too if player has powers!
		if hasPowers then
			table.insert(tabs, { id = "powers", text = "⚡ Powers", color = Color3.fromRGB(138, 43, 226) })
		end
		
		-- CRITICAL FIX #3: Secrets tab ONLY shows when double_lives is the ACTIVE path!
		-- BUG: has_secret_identity flag was showing the tab for players on OTHER paths.
		-- Same cross-contamination bug as Powers tab on hacker path.
		-- Now: Must be on the double_lives path to see the tab.
		local isDoubleLivesActive = false
		if currentActive == "double_lives" then
			isDoubleLivesActive = flags.has_secret_identity == true or 
				flags.double_lives_path_started == true or flags.pursuing_secret_life == true
		end
		if isDoubleLivesActive then
			table.insert(tabs, { id = "secrets", text = "🕵️ Secrets", color = Color3.fromRGB(75, 85, 99) })
		end
		
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #88/#89: PREMIUM ACTIVITY TABS
		-- Add special tabs for premium gamepass features
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: GOD MODE allows ALL premium tabs to show simultaneously!
		-- Normal players: ONLY ONE premium tab can show (mutual exclusion)
		-- God Mode players: Can have Royal + Mafia + Fame all at once!
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- NOTE: flags already defined above for hasPowers check
		local royalState = self.playerState and self.playerState.RoyalState
		local fameState = self.playerState and self.playerState.FameState
		local mobState = self.playerState and self.playerState.MobState
		local primaryWish = flags.primary_wish_type
		
		-- CRITICAL FIX: Check for God Mode gamepass - allows multiple premium paths!
		local gamepassOwnership = self.playerState and self.playerState.GamepassOwnership or {}
		local hasGodMode = flags.god_mode_gamepass or gamepassOwnership.godMode or gamepassOwnership.god_mode
		
		-- Determine actual player states
		-- CRITICAL FIX #508b: Check ALL possible royalty flags for consistency!
		local isRoyal = flags.is_royalty or flags.royal_birth or flags.born_royal or flags.is_royal or 
			(royalState and royalState.isRoyal)
		local isDatingRoyalty = flags.dating_royalty or flags.royal_romance
		local isInMob = flags.in_mob or (mobState and mobState.inMob)
		local hasFameCareer = flags.fame_career or (fameState and fameState.careerPath)
		
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- GOD MODE: Show ALL premium tabs the player has access to!
		-- This is the main feature of God Mode - be royalty AND mafia AND celebrity!
		-- ═══════════════════════════════════════════════════════════════════════════════
		if hasGodMode then
			-- God Mode: Add ALL tabs for paths the player is actively part of
			if isRoyal then
				table.insert(tabs, { id = "royal", text = "👑 Royal", color = Color3.fromRGB(218, 165, 32) })
			elseif isDatingRoyalty then
				table.insert(tabs, { id = "dating_royal", text = "👑 Dating Royal", color = Color3.fromRGB(218, 165, 32) })
			end
			if isInMob then
				table.insert(tabs, { id = "mafia", text = "🔫 Mafia", color = Color3.fromRGB(88, 28, 28) })
			end
			if hasFameCareer then
				table.insert(tabs, { id = "fame", text = "⭐ Fame", color = Color3.fromRGB(255, 215, 0) })
			end
		else
			-- Normal players: STRICT MUTEX - only ONE premium tab
			local showRoyalTab = false
			local showMafiaTab = false
			local showFameTab = false
			
			if primaryWish == "royalty" then
				-- Player chose royalty - ONLY show royal/dating_royal tab
				showRoyalTab = isRoyal or isDatingRoyalty
			elseif primaryWish == "mafia" then
				-- Player chose mafia - ONLY show mafia tab
				showMafiaTab = isInMob
			elseif primaryWish == "celebrity" then
				-- Player chose celebrity - ONLY show fame tab
				showFameTab = hasFameCareer
			else
				-- No primary wish set - use actual state (only ONE)
				if isRoyal or isDatingRoyalty then
					showRoyalTab = true
				elseif isInMob then
					showMafiaTab = true
				elseif hasFameCareer then
					showFameTab = true
				end
			end
			
			-- Add the single premium tab (if any)
			if showRoyalTab then
				if isRoyal then
					table.insert(tabs, { id = "royal", text = "👑 Royal", color = Color3.fromRGB(218, 165, 32) })
				elseif isDatingRoyalty then
					table.insert(tabs, { id = "dating_royal", text = "👑 Dating Royal", color = Color3.fromRGB(218, 165, 32) })
				end
			elseif showMafiaTab then
				table.insert(tabs, { id = "mafia", text = "🔫 Mafia", color = Color3.fromRGB(88, 28, 28) })
			elseif showFameTab then
				table.insert(tabs, { id = "fame", text = "⭐ Fame", color = Color3.fromRGB(255, 215, 0) })
			end
		end
		
		-- Political path gets its own dedicated tab
		if currentActive == "political" then
			table.insert(tabs, 2, { id = "politics", text = "🏛️ Politics", color = Color3.fromRGB(59, 130, 246) })
		end
	end

	local tabWidth = 0.95 / #tabs

	for i, tab in ipairs(tabs) do
		local btn = Instance.new("TextButton")
		btn.Name = tab.id
		btn.Size = UDim2.new(tabWidth, 0, 1, 0)
		btn.BackgroundColor3 = (self.currentTab == tab.id or (i == 1 and not self.tabBtns[self.currentTab])) and tab.color or C.White
		btn.Font = F.Button
		btn.TextSize = 13
		btn.TextColor3 = (self.currentTab == tab.id or (i == 1 and not self.tabBtns[self.currentTab])) and C.White or C.Gray600
		btn.Text = tab.text
		btn.AutoButtonColor = false
		btn.LayoutOrder = i
		btn.ZIndex = 85
		btn.Parent = self.tabBar
		UI.corner(btn, 10)

		self.tabBtns[tab.id] = { btn = btn, color = tab.color }
		btn.MouseButton1Click:Connect(function() self:switchTab(tab.id) end)
	end
	
	-- If current tab doesn't exist, switch to first available
	if not self.tabBtns[self.currentTab] then
		self.currentTab = tabs[1].id
	end
end

function ActivitiesScreen:updateInfoBar()
	self.ageChip.text.Text = "Age " .. self:getAge()
	self.moneyChip.text.Text = UI.formatMoney(self:getMoney())

	local inJail = self:isInJail()
	local jailYears = self:getJailYearsLeft()
	local age = self:getAge()

	if inJail then
		-- Show jail time remaining
		local jailText = jailYears > 0 and string.format("⛓️%.0fy", jailYears) or "⛓️Jail"
		self.statusChip.text.Text = jailText
		self.statusChip.chip.BackgroundColor3 = C.RedPale
		self.statusChip.text.TextColor3 = C.RedDark
	else
		-- CRITICAL FIX: Show life stage instead of just "Free"
		local statusText = "Adult"
		local bgColor = C.GreenPale
		local textColor = C.GreenDark
		
		if age < 2 then
			statusText = "👶 Baby"
			bgColor = C.PurplePale or C.BluePale
			textColor = C.PurpleDark or C.BlueDark
		elseif age < 5 then
			statusText = "🧒 Toddler"
			bgColor = C.PurplePale or C.BluePale
			textColor = C.PurpleDark or C.BlueDark
		elseif age < 13 then
			statusText = "📚 Child"
			bgColor = C.BluePale
			textColor = C.BlueDark
		elseif age < 18 then
			statusText = "🎮 Teen"
			bgColor = C.AmberPale or C.Amber
			textColor = C.AmberDark
		elseif age < 30 then
			statusText = "✨ Young"
			bgColor = C.GreenPale
			textColor = C.GreenDark
		elseif age < 50 then
			statusText = "💼 Adult"
			bgColor = C.GreenPale
			textColor = C.GreenDark
		elseif age < 65 then
			statusText = "👔 Midlife"
			bgColor = C.BluePale
			textColor = C.BlueDark
		elseif age < 80 then
			statusText = "🧓 Senior"
			bgColor = C.PurplePale or C.BluePale
			textColor = C.PurpleDark or C.BlueDark
		else
			statusText = "👴 Elder"
			bgColor = C.Gray200
			textColor = C.Gray700
		end
		
		self.statusChip.text.Text = statusText
		self.statusChip.chip.BackgroundColor3 = bgColor
		self.statusChip.text.TextColor3 = textColor
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Story Path Integration with ActivitiesScreen
-- Wire StoryPathsScreen activities into ActivitiesScreen for seamless gameplay
-- ═══════════════════════════════════════════════════════════════════════════════

-- Story path definitions (synced with StoryPathsScreen)
local StoryPathData = {
	-- CRITICAL FIX #11: Political path is now FULLY IMPLEMENTED with job unlocks
	political = {
		id = "political",
		name = "Political Career",
		shortName = "Politics",
		emoji = "🏛️",
		color = Color3.fromRGB(59, 130, 246), -- Blue
		colorPale = Color3.fromRGB(219, 234, 254),
		colorDark = Color3.fromRGB(29, 78, 216),
		activities = {
			{ id = "campaign", name = "Campaign", emoji = "📢", desc = "Run a campaign to gain votes", effect = "+Votes", cost = 5000, stat = "political_influence" },
			{ id = "debate", name = "Debate Opponent", emoji = "🎤", desc = "Challenge your political rival", effect = "+Reputation", stat = "political_influence" },
			{ id = "scandal", name = "Cover Up Scandal", emoji = "🤫", desc = "Spin a scandal in your favor", effect = "⚠️ Risky", risk = 40, stat = "political_influence" },
			{ id = "rally", name = "Hold Rally", emoji = "👥", desc = "Gather supporters for your cause", effect = "+Support", cost = 10000, stat = "political_influence" },
			{ id = "tv_ad", name = "Run TV Ads", emoji = "📺", desc = "Broadcast your message", effect = "+Recognition", cost = 50000, stat = "political_influence" },
			{ id = "fundraiser", name = "Host Fundraiser", emoji = "💰", desc = "Raise money for your campaign", effect = "+Money", stat = "political_influence" },
			{ id = "town_hall", name = "Town Hall Meeting", emoji = "🏫", desc = "Meet with constituents", effect = "+Approval", stat = "political_influence" },
			{ id = "executive_order", name = "Executive Order", emoji = "✍️", desc = "Sign an executive order", effect = "+Power", stat = "political_influence",
				requiresFlags = { is_president = true }, lockedText = "🔒 Become President first" },
			{ id = "address_nation", name = "Address the Nation", emoji = "🇺🇸", desc = "Give a presidential address", effect = "+Approval", stat = "political_influence",
				requiresFlags = { is_president = true }, lockedText = "🔒 Become President first" },
			{ id = "military_operation", name = "Military Operation", emoji = "⚔️", desc = "Authorize a military operation", effect = "+Influence", cost = 100000, stat = "political_influence",
				requiresFlags = { is_president = true }, lockedText = "🔒 Become President first" },
			{ id = "foreign_diplomacy", name = "Foreign Diplomacy", emoji = "🌍", desc = "Negotiate with world leaders", effect = "+Allies", stat = "political_influence",
				requiresFlags = { is_president = true }, lockedText = "🔒 Become President first" },
			{ id = "pardon_prisoner", name = "Pardon a Prisoner", emoji = "⚖️", desc = "Grant a presidential pardon", effect = "+Legacy", stat = "political_influence",
				requiresFlags = { is_president = true }, lockedText = "🔒 Become President first" },
		}
	},
	criminal = {
		id = "criminal",
		name = "Crime Empire",
		shortName = "Crime",
		emoji = "💀",
		color = Color3.fromRGB(239, 68, 68), -- Red
		colorPale = Color3.fromRGB(254, 226, 226),
		colorDark = Color3.fromRGB(185, 28, 28),
		activities = {
			{ id = "recruit", name = "Recruit Members", emoji = "👥", desc = "Expand your crew", effect = "+Crew", stat = "crime_reputation" },
			{ id = "territory", name = "Expand Territory", emoji = "🗺️", desc = "Take over new turf", effect = "+Income", risk = 40, stat = "crime_reputation" },
			{ id = "heist", name = "Plan Heist", emoji = "🏦", desc = "Plan a big score", effect = "+Big Money", risk = 60, stat = "crime_reputation" },
			{ id = "bribe", name = "Bribe Officials", emoji = "💵", desc = "Pay off the cops", effect = "-Heat", cost = 25000, stat = "crime_reputation" },
			{ id = "turf_war", name = "Turf War", emoji = "⚔️", desc = "Fight rival gangs", effect = "Danger!", risk = 80, stat = "crime_reputation" },
			{ id = "fence_goods", name = "Fence Stolen Goods", emoji = "📦", desc = "Sell your loot", effect = "+Money", stat = "crime_reputation" },
		}
	},
	mafia = {
		id = "mafia",
		name = "Mafia Boss",
		shortName = "Mafia",
		emoji = "🔫",
		color = Color3.fromRGB(55, 55, 55),
		colorPale = Color3.fromRGB(200, 200, 200),
		colorDark = Color3.fromRGB(30, 30, 30),
		activities = {
			{ id = "collect", name = "Collect Debts", emoji = "💰", desc = "Make them pay what they owe", effect = "+Money", stat = "mafia_respect" },
			{ id = "expand", name = "Expand Influence", emoji = "🏙️", desc = "Grow your territory", effect = "+Territory", risk = 30, stat = "mafia_respect" },
			{ id = "hit", name = "Order a Hit", emoji = "🎯", desc = "Eliminate a rival", effect = "Remove threat", risk = 50, stat = "mafia_respect" },
			{ id = "launder", name = "Launder Money", emoji = "🏦", desc = "Clean your dirty cash", effect = "+Clean Cash", cost = 50000, stat = "mafia_respect" },
			{ id = "protection", name = "Run Protection", emoji = "🛡️", desc = "Collect protection money", effect = "+Income", stat = "mafia_respect" },
			{ id = "smuggle", name = "Smuggle Goods", emoji = "📦", desc = "Move contraband", effect = "+Big Money", risk = 40, stat = "mafia_respect" },
		}
	},
	celebrity = {
		id = "celebrity",
		name = "Fame & Fortune",
		shortName = "Fame",
		emoji = "⭐",
		color = Color3.fromRGB(245, 158, 11), -- Amber
		colorPale = Color3.fromRGB(254, 243, 199),
		colorDark = Color3.fromRGB(180, 83, 9),
		activities = {
			{ id = "post", name = "Post Content", emoji = "📸", desc = "Share with your followers", effect = "+Followers", stat = "fame" },
			{ id = "collab", name = "Collaborate", emoji = "🤝", desc = "Work with other creators", effect = "+Exposure", stat = "fame" },
			{ id = "interview", name = "TV Interview", emoji = "📺", desc = "Appear on a talk show", effect = "+Fame", stat = "fame" },
			{ id = "scandal", name = "Start Drama", emoji = "😱", desc = "Create controversy for attention", effect = "+Attention", risk = 30, stat = "fame" },
			{ id = "charity", name = "Charity Event", emoji = "💝", desc = "Do good for publicity", effect = "+Reputation", cost = 10000, stat = "fame" },
			{ id = "book_deal", name = "Sign Book Deal", emoji = "📖", desc = "Write your autobiography", effect = "+Money +Fame", stat = "fame" },
			{ id = "brand_launch", name = "Launch Brand", emoji = "👔", desc = "Start your own fashion or beauty line", effect = "+Money +Fame", cost = 100000, stat = "fame" },
			{ id = "world_tour", name = "World Tour", emoji = "🌍", desc = "Perform in cities around the globe", effect = "+Massive Fame", cost = 500000, stat = "fame" },
			{ id = "red_carpet", name = "Red Carpet Event", emoji = "🎬", desc = "Walk the red carpet at a premiere", effect = "+Fame +Looks", stat = "fame" },
			{ id = "podcast", name = "Start a Podcast", emoji = "🎙️", desc = "Launch your own podcast series", effect = "+Followers +Fame", stat = "fame" },
			{ id = "reality_show", name = "Reality TV Show", emoji = "📺", desc = "Film your own reality series", effect = "+Fame +Money", stat = "fame" },
			{ id = "award_campaign", name = "Award Campaign", emoji = "🏆", desc = "Campaign for a major award", effect = "+Prestige", cost = 50000, stat = "fame" },
		}
	},
	-- CRITICAL FIX: Added requiresFlags to activities so client can show locked state
	royal = {
		id = "royal",
		name = "Royal Dynasty",
		shortName = "Royal",
		emoji = "👑",
		color = Color3.fromRGB(139, 92, 246), -- Purple
		colorPale = Color3.fromRGB(237, 233, 254),
		colorDark = Color3.fromRGB(109, 40, 217),
		activities = {
			{ id = "charm", name = "Charm Royals", emoji = "😊", desc = "Win over the royal family", effect = "+Favor", stat = "royal_favor" },
			{ id = "etiquette", name = "Learn Etiquette", emoji = "🎩", desc = "Study royal protocols", effect = "+Respect", stat = "royal_favor" },
			{ id = "intrigue", name = "Palace Intrigue", emoji = "🗡️", desc = "Navigate court politics", effect = "Power play!", risk = 50, stat = "royal_favor" },
			{ id = "public_appearance", name = "Public Appearance", emoji = "👋", desc = "Wave to the commoners", effect = "+Popularity", stat = "royal_favor" },
			{ id = "royal_charity", name = "Royal Charity", emoji = "💝", desc = "Charitable works", effect = "+Love", stat = "royal_favor" },
			{ id = "state_dinner", name = "State Dinner", emoji = "🍽️", desc = "Host foreign dignitaries", effect = "+Diplomacy", stat = "royal_favor" },
			-- CRITICAL FIX: heir requires married_to_royalty flag!
			-- CRITICAL FIX #KID-FRIENDLY-ROYAL-7: Kid-friendly descriptions
			{ id = "heir", name = "Have a Royal Baby", emoji = "👶", desc = "Have a child to continue the royal family", effect = "+Family", stat = "royal_favor",
				requiresFlags = { married_to_royalty = true }, lockedText = "🔒 Marry into royalty first" },
			-- CRITICAL FIX: decree requires is_monarch flag!
			{ id = "decree", name = "Royal Order", emoji = "📜", desc = "Tell everyone what to do", effect = "Change rules", stat = "royal_favor",
				requiresFlags = { is_monarch = true }, lockedText = "🔒 Become King/Queen first" },
			{ id = "royal_tour", name = "Royal World Tour", emoji = "🌍", desc = "Visit other kingdoms and countries", effect = "+Diplomacy +Fame", stat = "royal_favor" },
			{ id = "royal_speech", name = "Give Royal Address", emoji = "🎤", desc = "Address the nation on television", effect = "+Popularity", stat = "royal_favor" },
			{ id = "throne_room", name = "Hold Court", emoji = "🏰", desc = "Hear petitions from your subjects", effect = "+Wisdom", stat = "royal_favor", requiresFlags = { is_monarch = true }, lockedText = "🔒 Become King/Queen first" },
			{ id = "royal_garden_party", name = "Host Garden Party", emoji = "🌺", desc = "Entertain aristocrats and dignitaries", effect = "+Social +Favor", cost = 25000, stat = "royal_favor" },
			{ id = "royal_patronage", name = "Become a Patron", emoji = "🎨", desc = "Sponsor arts, sports, or charities", effect = "+Legacy", cost = 50000, stat = "royal_favor" },
			{ id = "royal_military", name = "Military Service", emoji = "🎖️", desc = "Serve in the royal armed forces", effect = "+Respect +Health", stat = "royal_favor" },
		}
	},
	-- CRITICAL FIX: Added requiresFlags to activities so client can show locked state
	-- User bug: "coronation shows but says I don't meet requirements - why can I click it?"
	royal_born = {
		id = "royal_born",
		name = "Born Royal",
		shortName = "Royal",
		emoji = "👑",
		color = Color3.fromRGB(139, 92, 246), -- Purple
		colorPale = Color3.fromRGB(237, 233, 254),
		colorDark = Color3.fromRGB(109, 40, 217),
		activities = {
			{ id = "royal_duty", name = "Royal Duty", emoji = "📋", desc = "Fulfill your obligations", effect = "+Popularity", stat = "royal_favor" },
			{ id = "charity", name = "Charity Event", emoji = "💝", desc = "Help the people", effect = "+Love", stat = "royal_favor" },
			-- CRITICAL FIX #KID-FRIENDLY-ROYAL-8: Kid-friendly descriptions
			{ id = "diplomacy", name = "Meet Other Leaders", emoji = "🤝", desc = "Make friends with other countries", effect = "+Friends", stat = "royal_favor" },
			{ id = "succession", name = "Get Closer to Ruling", emoji = "📈", desc = "Move up in line to be King/Queen", effect = "+Position", stat = "royal_favor" },
			-- CRITICAL FIX: decree requires is_monarch flag!
			{ id = "decree", name = "Royal Order", emoji = "📜", desc = "Make new rules for the kingdom", effect = "Change rules", stat = "royal_favor", 
				requiresFlags = { is_monarch = true }, lockedText = "🔒 Become King/Queen first" },
			-- CRITICAL FIX: coronation_prep requires heir_apparent_reached flag!
			-- CRITICAL FIX #KID-FRIENDLY-ROYAL-20: Kid-friendly text
			{ id = "coronation_prep", name = "Get Ready to Rule", emoji = "👑", desc = "Prepare to become King/Queen", effect = "+Readiness", stat = "royal_favor",
				requiresFlags = { heir_apparent_reached = true }, lockedText = "🔒 Reach 'Next to Rule' stage" },
			{ id = "royal_education", name = "Royal Studies", emoji = "📚", desc = "Study history, law, and leadership", effect = "+Smarts +Wisdom", stat = "royal_favor" },
			{ id = "military_academy", name = "Military Academy", emoji = "🎖️", desc = "Train at a prestigious military school", effect = "+Discipline +Respect", stat = "royal_favor" },
			{ id = "commonwealth_visit", name = "Commonwealth Visit", emoji = "🌍", desc = "Tour the commonwealth nations", effect = "+Diplomacy +Popularity", stat = "royal_favor" },
			{ id = "royal_scandal_mgmt", name = "Manage Scandal", emoji = "📰", desc = "Address rumors in the tabloids", effect = "Damage control", risk = 25, stat = "royal_favor" },
			{ id = "abdicate", name = "Abdicate Throne", emoji = "💔", desc = "Give up your claim to the crown", effect = "Freedom!", stat = "royal_favor", requiresFlags = { is_monarch = true }, lockedText = "🔒 Become King/Queen first" },
			{ id = "knight_someone", name = "Knight a Subject", emoji = "⚔️", desc = "Bestow a knighthood for service", effect = "+Prestige", stat = "royal_favor", requiresFlags = { is_monarch = true }, lockedText = "🔒 Become King/Queen first" },
		}
	},
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- SUPERHERO/HIDDEN POWERS PATH
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Double Lives path data was completely missing!
	-- BUG: "Double lives legit does absolutely nothing" - no path data meant no activities
	-- ═══════════════════════════════════════════════════════════════════════════════
	double_lives = {
		id = "double_lives",
		name = "Double Lives",
		shortName = "Secrets",
		emoji = "🕵️",
		color = Color3.fromRGB(75, 85, 99),
		colorPale = Color3.fromRGB(229, 231, 235),
		colorDark = Color3.fromRGB(55, 65, 81),
		activities = {
			{ id = "gather_intel", name = "Gather Intel", emoji = "🔍", desc = "Collect information on targets", effect = "+3 Progress +5 Smarts", stat = "double_lives_progress" },
			{ id = "secret_mission", name = "Secret Mission", emoji = "🎯", desc = "Execute a covert operation", effect = "+5 Progress +$$", risk = 30, stat = "double_lives_progress" },
			{ id = "maintain_cover", name = "Maintain Cover", emoji = "🎭", desc = "Keep your secret identity safe", effect = "+2 Progress +3 Smarts", stat = "double_lives_progress" },
			{ id = "recruit_contact", name = "Recruit Contact", emoji = "🤝", desc = "Expand your network of agents", effect = "+4 Progress", risk = 20, stat = "double_lives_progress" },
			{ id = "deep_cover_op", name = "Deep Cover Operation", emoji = "💀", desc = "High-stakes covert mission", effect = "+8 Progress +$$$", risk = 50, stat = "double_lives_progress",
				requiresFlags = { mission_completed = true }, lockedText = "🔒 Complete a regular mission first" },
			{ id = "sell_secrets", name = "Sell Secrets", emoji = "💰", desc = "Trade information for cash", effect = "+4 Progress +$$$", risk = 40, stat = "double_lives_progress" },
		}
	},
	superhero = {
		id = "superhero",
		name = "Hidden Powers",
		shortName = "Powers",
		emoji = "⚡",
		color = Color3.fromRGB(138, 43, 226), -- Purple/violet
		colorPale = Color3.fromRGB(233, 213, 255),
		colorDark = Color3.fromRGB(88, 28, 135),
		activities = {
			{ id = "train_powers", name = "Train Powers", emoji = "🎯", desc = "Push your abilities to new limits", effect = "+Power Level", stat = "power_progress" },
			{ id = "power_meditation", name = "Power Meditation", emoji = "🧘", desc = "Focus and control your powers", effect = "+Control +Happiness", stat = "power_progress" },
			-- CRITICAL FIX: Use hero_path/villain_path (set by SuperheroEvents) instead of hero_alignment/villain_alignment (which are NUMBERs)
			{ id = "patrol_city", name = "Patrol City", emoji = "🦸", desc = "Protect the innocent", effect = "+Fame (Hero)", stat = "power_progress",
				requiresFlags = { hero_path = true }, lockedText = "🔒 Hero Only - pick heroic choices in story events" },
			{ id = "rescue_mission", name = "Rescue Mission", emoji = "🚨", desc = "Save lives in danger", effect = "+Fame +Progress", stat = "power_progress",
				requiresFlags = { hero_path = true }, lockedText = "🔒 Hero Only - pick heroic choices in story events" },
			{ id = "fight_villain", name = "Fight Villain", emoji = "⚔️", desc = "Battle evil!", effect = "+Fame +Progress", risk = 40, stat = "power_progress",
				requiresFlags = { hero_path = true }, lockedText = "🔒 Hero Only - pick heroic choices in story events" },
			{ id = "plan_scheme", name = "Plan Scheme", emoji = "😈", desc = "Plot your evil plans", effect = "+Smarts -Alignment", stat = "power_progress",
				requiresFlags = { villain_path = true }, lockedText = "🔒 Villain Only - pick villainous choices in story events" },
			{ id = "rob_bank", name = "Rob Bank", emoji = "🏦", desc = "Use your powers for profit", effect = "+$50K-200K", risk = 50, stat = "power_progress",
				requiresFlags = { villain_path = true }, lockedText = "🔒 Villain Only - pick villainous choices in story events" },
			{ id = "intimidate_city", name = "Intimidate City", emoji = "💀", desc = "Make them fear you", effect = "+Fear +Fame", risk = 25, stat = "power_progress",
				requiresFlags = { villain_path = true }, lockedText = "🔒 Villain Only - pick villainous choices in story events" },
			{ id = "secret_identity", name = "Maintain Secret Identity", emoji = "🎭", desc = "Keep your identity hidden", effect = "+Safety", stat = "power_progress" },
			{ id = "public_appearance", name = "Public Appearance", emoji = "📸", desc = "Show yourself to the public", effect = "+Fame", stat = "power_progress" },
		}
	},
}

function ActivitiesScreen:getActiveStoryPath()
	local state = self.playerState
	if not state then return nil end
	
	local activePath = state.ActivePath or (state.Paths and state.Paths.active)
	if activePath and activePath ~= "" then
		return activePath
	end
	
	-- CRITICAL FIX: Distinguish between born_royal and married-into royalty
	-- Bug: is_royalty without born_royal was returning "royal_born" incorrectly
	local flags = state.Flags or {}
	if flags.born_royal or flags.royal_birth then
		-- Actually born into royalty
		return "royal_born"
	elseif flags.is_royalty or flags.married_to_royalty or flags.royal_by_marriage then
		-- Married into royalty (not born royal)
		return "royal"
	end
	
	-- Superhero fallback: only when no active path is set (old saves)
	-- CRITICAL FIX: Do NOT return superhero for players on other paths!
	if flags.has_powers or flags.pursuing_powers or flags.superhero_path_started then
		return "superhero"
	end
	
	-- Double Lives fallback: only when no active path is set (old saves)
	if flags.double_lives_path_started or flags.pursuing_secret_life or flags.has_secret_identity then
		return "double_lives"
	end
	
	-- Hacker fallback: only when no active path is set (old saves)
	if flags.hacker_path_started or flags.hacker_discovered then
		return "hacker"
	end
	
	return nil
end

function ActivitiesScreen:getStoryPathInfo(pathId)
	return StoryPathData[pathId]
end

function ActivitiesScreen:getStoryPathProgress(pathId)
	local state = self.playerState
	if not state then return 0 end
	
	local flags = state.Flags or {}
	
	local function safeNum(...)
		for i = 1, select("#", ...) do
			local v = select(i, ...)
			if type(v) == "number" then return v end
		end
		return 0
	end
	
	if pathId == "mafia" then
		local mobState = state.MobState or {}
		return safeNum(mobState.respect, flags.mafia_progress)
	elseif pathId == "celebrity" then
		return safeNum(flags.celebrity_progress, state.Fame)
	elseif pathId == "criminal" then
		return safeNum(flags.crime_reputation, flags.criminal_progress)
	elseif pathId == "political" then
		return safeNum(flags.political_influence, flags.political_progress)
	elseif pathId == "royal" or pathId == "royal_born" then
		return safeNum(flags.royal_favor, flags.royal_progress)
	elseif pathId == "superhero" then
		return safeNum(flags.power_progress, flags.superhero_progress)
	elseif pathId == "double_lives" then
		return safeNum(flags.double_lives_progress, flags.mission_xp)
	end
	
	return safeNum(flags[pathId .. "_progress"])
end

function ActivitiesScreen:switchTab(tabId)
	-- CRITICAL FIX #313: Debounce to prevent flickering from rapid tab switches
	if self._switchingTab then return end
	self._switchingTab = true
	
	log("Switching tab to:", tabId)
	self.currentTab = tabId

	for id, data in pairs(self.tabBtns) do
		local isActive = id == tabId
		-- CRITICAL FIX #313: Use immediate color change instead of tween to reduce flicker
		data.btn.BackgroundColor3 = isActive and data.color or C.White
		data.btn.TextColor3 = isActive and C.White or C.Gray600
	end

	-- Clear content
	for _, child in ipairs(self.contentScroll:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	log("Populating tab content...")
	if tabId == "prison" then self:populatePrison()
	elseif tabId == "mindbody" then self:populateMindBody()
	elseif tabId == "education" then self:populateEducation()
	elseif tabId == "social" then self:populateSocial()
	elseif tabId == "fun" then self:populateFun()
	elseif tabId == "mystuff" then self:populateMyStuff()
	elseif tabId == "crime" then self:populateCrime()
	elseif tabId == "politics" then self:populatePolitics()
	elseif tabId == "mischief" then self:populateMischief()
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #88/#89/#90: PREMIUM ACTIVITY TABS
	-- ═══════════════════════════════════════════════════════════════════════════════
	elseif tabId == "royal" then self:populateRoyal()
	elseif tabId == "dating_royal" then self:populateDatingRoyal()
	elseif tabId == "fame" then self:populateFame()
	elseif tabId == "mafia" then self:populateMafia()
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Powers tab for superhero system!
	-- Shows at ANY age if player has powers (user bug fix)
	-- ═══════════════════════════════════════════════════════════════════════════════
	elseif tabId == "powers" then self:populatePowers()
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Double Lives / Secrets tab handler
	-- BUG: "Double lives legit does absolutely nothing" - no tab or populate function
	-- ═══════════════════════════════════════════════════════════════════════════════
	elseif tabId == "secrets" then self:populateSecrets()
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Story Path tab handler
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- REMOVED: storypath tab - activities now integrated into existing tabs
	end
	log("Tab content populated")
	
	-- Apply dark mode theme to newly created elements
	self:applyTheme()
	
	-- CRITICAL FIX #313: Release debounce after a short delay
	task.delay(0.1, function()
		self._switchingTab = false
	end)
end

function ActivitiesScreen:populateMindBody()
	self:updateInfoBar()

	-- Section card
	local section = Instance.new("Frame")
	section.Name = "MindBodySection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)

	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section

	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 120, 0, 32)
	badge.BackgroundColor3 = C.Cyan
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)

	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button
	badgeLabel.TextSize = 14
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = "Mind & Body"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge

	local countLabel = Instance.new("TextLabel")
	countLabel.Size = UDim2.new(0, 80, 1, 0)
	countLabel.Position = UDim2.new(0, 130, 0, 0)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = F.Medium
	countLabel.TextSize = 13
	countLabel.TextColor3 = C.Gray400
	countLabel.TextXAlignment = Enum.TextXAlignment.Left
	countLabel.Text = #MindBody .. " activities"
	countLabel.ZIndex = 84
	countLabel.Parent = header

	for i, item in ipairs(MindBody) do
		self:createActivityCard(section, item, i, C.Cyan, C.CyanPale)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- MY STUFF TAB - Vehicle & Home upgrades in their own dedicated section!
-- User request: "VEHICLE/HOME SHOULD HAVE ITS OWN TAB"
-- This makes asset ownership feel meaningful and improves retention.
-- ═══════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateMyStuff()
	self:updateInfoBar()
	
	local flags = (self.playerState and self.playerState.Flags) or {}
	local assets = (self.playerState and self.playerState.Assets) or {}
	local hasVehicle = flags.has_vehicle or flags.has_car or (assets.Vehicles and #assets.Vehicles > 0)
	local hasHome = flags.homeowner or flags.has_property or (assets.Properties and #assets.Properties > 0)
	
	-- Vehicle Section
	local vehicleSection = Instance.new("Frame")
	vehicleSection.Name = "VehicleSection"
	vehicleSection.Size = UDim2.new(1, 0, 0, 0)
	vehicleSection.AutomaticSize = Enum.AutomaticSize.Y
	vehicleSection.BackgroundColor3 = C.White
	vehicleSection.LayoutOrder = 1
	vehicleSection.ZIndex = 82
	vehicleSection.Parent = self.contentScroll
	UI.corner(vehicleSection, 18)
	UI.stroke(vehicleSection, 1, 0.88, C.Gray200)
	UI.pad(vehicleSection, 14, 14, 14, 16)
	
	local vLayout = Instance.new("UIListLayout")
	vLayout.Padding = UDim.new(0, 10)
	vLayout.SortOrder = Enum.SortOrder.LayoutOrder
	vLayout.Parent = vehicleSection
	
	-- Vehicle header
	local vHeader = Instance.new("Frame")
	vHeader.Size = UDim2.new(1, 0, 0, 36)
	vHeader.BackgroundTransparency = 1
	vHeader.LayoutOrder = 0
	vHeader.ZIndex = 83
	vHeader.Parent = vehicleSection
	
	local vBadge = Instance.new("Frame")
	vBadge.Size = UDim2.new(0, 130, 0, 32)
	vBadge.BackgroundColor3 = hasVehicle and C.Blue or C.Gray400
	vBadge.ZIndex = 84
	vBadge.Parent = vHeader
	UI.pill(vBadge)
	
	local vBadgeLabel = Instance.new("TextLabel")
	vBadgeLabel.Size = UDim2.fromScale(1, 1)
	vBadgeLabel.BackgroundTransparency = 1
	vBadgeLabel.Font = F.Button
	vBadgeLabel.TextSize = 14
	vBadgeLabel.TextColor3 = C.White
	vBadgeLabel.Text = "🚗 My Vehicles"
	vBadgeLabel.ZIndex = 85
	vBadgeLabel.Parent = vBadge
	
	if hasVehicle then
		-- Show vehicle name if available
		local vehicleName = "Your Vehicle"
		if assets.Vehicles and #assets.Vehicles > 0 then
			vehicleName = assets.Vehicles[1].name or assets.Vehicles[1].model or "Your Vehicle"
		end
		local vInfo = Instance.new("TextLabel")
		vInfo.Size = UDim2.new(1, -140, 0, 32)
		vInfo.Position = UDim2.new(0, 140, 0, 0)
		vInfo.BackgroundTransparency = 1
		vInfo.Font = F.Medium
		vInfo.TextSize = 13
		vInfo.TextColor3 = C.Gray500
		vInfo.TextXAlignment = Enum.TextXAlignment.Left
		vInfo.Text = vehicleName
		vInfo.ZIndex = 84
		vInfo.Parent = vHeader
		
		local vIdx = 0
		for _, item in ipairs(MyStuffActivities) do
			if item.section == "vehicle" then
				vIdx = vIdx + 1
				self:createActivityCard(vehicleSection, item, vIdx, C.Blue, C.BluePale or Color3.fromRGB(219, 234, 254))
			end
		end
	else
		-- No vehicle message
		local noVehicle = Instance.new("TextLabel")
		noVehicle.Size = UDim2.new(1, 0, 0, 60)
		noVehicle.BackgroundTransparency = 1
		noVehicle.Font = F.Body
		noVehicle.TextSize = 14
		noVehicle.TextColor3 = C.Gray400
		noVehicle.TextWrapped = true
		noVehicle.Text = "🚗 You don't own a vehicle yet!\nBuy one from the Assets screen to unlock car activities."
		noVehicle.LayoutOrder = 1
		noVehicle.ZIndex = 83
		noVehicle.Parent = vehicleSection
	end
	
	-- Home Section
	local homeSection = Instance.new("Frame")
	homeSection.Name = "HomeSection"
	homeSection.Size = UDim2.new(1, 0, 0, 0)
	homeSection.AutomaticSize = Enum.AutomaticSize.Y
	homeSection.BackgroundColor3 = C.White
	homeSection.LayoutOrder = 2
	homeSection.ZIndex = 82
	homeSection.Parent = self.contentScroll
	UI.corner(homeSection, 18)
	UI.stroke(homeSection, 1, 0.88, C.Gray200)
	UI.pad(homeSection, 14, 14, 14, 16)
	
	local hLayout = Instance.new("UIListLayout")
	hLayout.Padding = UDim.new(0, 10)
	hLayout.SortOrder = Enum.SortOrder.LayoutOrder
	hLayout.Parent = homeSection
	
	-- Home header
	local hHeader = Instance.new("Frame")
	hHeader.Size = UDim2.new(1, 0, 0, 36)
	hHeader.BackgroundTransparency = 1
	hHeader.LayoutOrder = 0
	hHeader.ZIndex = 83
	hHeader.Parent = homeSection
	
	local hBadge = Instance.new("Frame")
	hBadge.Size = UDim2.new(0, 120, 0, 32)
	hBadge.BackgroundColor3 = hasHome and C.Green or C.Gray400
	hBadge.ZIndex = 84
	hBadge.Parent = hHeader
	UI.pill(hBadge)
	
	local hBadgeLabel = Instance.new("TextLabel")
	hBadgeLabel.Size = UDim2.fromScale(1, 1)
	hBadgeLabel.BackgroundTransparency = 1
	hBadgeLabel.Font = F.Button
	hBadgeLabel.TextSize = 14
	hBadgeLabel.TextColor3 = C.White
	hBadgeLabel.Text = "🏠 My Home"
	hBadgeLabel.ZIndex = 85
	hBadgeLabel.Parent = hBadge
	
	if hasHome then
		local propertyName = "Your Home"
		if assets.Properties and #assets.Properties > 0 then
			propertyName = assets.Properties[1].name or "Your Home"
		end
		local hInfo = Instance.new("TextLabel")
		hInfo.Size = UDim2.new(1, -130, 0, 32)
		hInfo.Position = UDim2.new(0, 130, 0, 0)
		hInfo.BackgroundTransparency = 1
		hInfo.Font = F.Medium
		hInfo.TextSize = 13
		hInfo.TextColor3 = C.Gray500
		hInfo.TextXAlignment = Enum.TextXAlignment.Left
		hInfo.Text = propertyName
		hInfo.ZIndex = 84
		hInfo.Parent = hHeader
		
		local hIdx = 0
		for _, item in ipairs(MyStuffActivities) do
			if item.section == "home" then
				hIdx = hIdx + 1
				self:createActivityCard(homeSection, item, hIdx, C.Green, C.GreenPale or Color3.fromRGB(209, 250, 229))
			end
		end
	else
		local noHome = Instance.new("TextLabel")
		noHome.Size = UDim2.new(1, 0, 0, 60)
		noHome.BackgroundTransparency = 1
		noHome.Font = F.Body
		noHome.TextSize = 14
		noHome.TextColor3 = C.Gray400
		noHome.TextWrapped = true
		noHome.Text = "🏠 You don't own a home yet!\nBuy one from the Assets screen to unlock home activities."
		noHome.LayoutOrder = 1
		noHome.ZIndex = 83
		noHome.Parent = homeSection
	end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- EDUCATION TAB (Like BitLife!) - Go back to school, get GED, etc.
-- ═══════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateEducation()
	self:updateInfoBar()

	-- Get player state for filtering
	local state = self.playerState or {}
	local flags = state.Flags or {}
	local educationData = state.EducationData or {}
	local studentDebt = educationData.Debt or 0
	local playerMoney = state.Money or 0

	local section = Instance.new("Frame")
	section.Name = "EducationSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)

	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section

	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 120, 0, 32)
	badge.BackgroundColor3 = C.Amber
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)

	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button
	badgeLabel.TextSize = 14
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = "📚 Education"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge

	local countLabel = Instance.new("TextLabel")
	countLabel.Size = UDim2.new(0, 120, 1, 0)
	countLabel.Position = UDim2.new(0, 130, 0, 0)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = F.Medium
	countLabel.TextSize = 13
	countLabel.TextColor3 = C.Gray400
	countLabel.TextXAlignment = Enum.TextXAlignment.Left
	countLabel.Text = #Education .. " programs"
	countLabel.ZIndex = 84
	countLabel.Parent = header

	-- Info text for dropouts
	local infoText = Instance.new("TextLabel")
	infoText.Size = UDim2.new(1, 0, 0, 40)
	infoText.BackgroundTransparency = 1
	infoText.Font = F.Body
	infoText.TextSize = 12
	infoText.TextColor3 = C.Gray500
	infoText.TextWrapped = true
	infoText.TextXAlignment = Enum.TextXAlignment.Left
	infoText.Text = "💡 Dropped out? Get your GED or return to school! Need a degree? Apply to college, trade school, or professional programs!"
	infoText.LayoutOrder = 1
	infoText.ZIndex = 83
	infoText.Parent = section

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: STUDENT LOAN DISPLAY
	-- User request: "I still don't know how to pay my student debt"
	-- Show student loan balance and payment options prominently!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if studentDebt > 0 then
		local loanSection = Instance.new("Frame")
		loanSection.Name = "StudentLoanSection"
		loanSection.Size = UDim2.new(1, 0, 0, 80)
		loanSection.BackgroundColor3 = C.RedPale
		loanSection.LayoutOrder = 2
		loanSection.ZIndex = 83
		loanSection.Parent = section
		UI.corner(loanSection, 12)
		UI.stroke(loanSection, 2, 0.7, C.Red)
		UI.pad(loanSection, 12, 12, 12, 12)

		local loanTitle = Instance.new("TextLabel")
		loanTitle.Size = UDim2.new(1, 0, 0, 24)
		loanTitle.BackgroundTransparency = 1
		loanTitle.Font = F.Bold
		loanTitle.TextSize = 16
		loanTitle.TextColor3 = C.RedDark
		loanTitle.TextXAlignment = Enum.TextXAlignment.Left
		loanTitle.Text = "💳 Student Loan DEBT"
		loanTitle.ZIndex = 84
		loanTitle.Parent = loanSection

		local loanAmount = Instance.new("TextLabel")
		loanAmount.Size = UDim2.new(1, 0, 0, 28)
		loanAmount.Position = UDim2.new(0, 0, 0, 24)
		loanAmount.BackgroundTransparency = 1
		loanAmount.Font = F.Bold
		loanAmount.TextSize = 22
		loanAmount.TextColor3 = C.Red
		loanAmount.TextXAlignment = Enum.TextXAlignment.Left
		loanAmount.Text = formatMoneyShort(studentDebt)
		loanAmount.ZIndex = 84
		loanAmount.Parent = loanSection

		local loanHint = Instance.new("TextLabel")
		loanHint.Size = UDim2.new(1, 0, 0, 16)
		loanHint.Position = UDim2.new(0, 0, 0, 54)
		loanHint.BackgroundTransparency = 1
		loanHint.Font = F.Body
		loanHint.TextSize = 11
		loanHint.TextColor3 = C.Gray600
		loanHint.TextXAlignment = Enum.TextXAlignment.Left
		loanHint.Text = "⬇️ Scroll down for payment options (pay when you have money!)"
		loanHint.ZIndex = 84
		loanHint.Parent = loanSection
	end

	local layoutOrder = 3
	for i, item in ipairs(Education) do
		-- Filter loan payment options based on actual debt
		local shouldShow = true
		
		if item.isLoanPayment then
			-- Only show loan payment options if player has student loans
			if studentDebt <= 0 then
				shouldShow = false
			elseif item.loanAmount ~= "all" then
				-- Hide specific payment amounts if they exceed the debt
				local payAmount = tonumber(item.loanAmount) or 0
				if payAmount > studentDebt then
					shouldShow = false
				end
				-- CRITICAL FIX: Don't hide based on affordability!
				-- Show the option even if player can't afford it, so they know it exists
				-- The createActivityCard function will show it as disabled/grayed out
				-- because cost > playerMoney triggers canDo = false in that function
			else
				-- "Pay off entire loan" - ALWAYS show if player has debt
				-- It will appear disabled if player can't afford it
				-- CRITICAL FIX: Update the cost to match the actual debt amount
				item.cost = studentDebt
			end
		end
		
		if shouldShow then
			self:createActivityCard(section, item, layoutOrder, C.Amber, C.AmberPale)
			layoutOrder = layoutOrder + 1
		end
	end
end

function ActivitiesScreen:populateSocial()
	self:updateInfoBar()
	
	-- CRITICAL FIX: Filter activities based on relationship status
	local state = self.playerState or {}
	local flags = state.Flags or {}
	local age = self:getAge()
	local royalState = state.RoyalState
	
	-- CRITICAL FIX #ROYAL-COSTS: Check if player is royalty
	local isRoyalty = flags.is_royalty or flags.born_royal or flags.is_royal or 
		(royalState and royalState.isRoyal)
	
	-- Determine relationship status
	local hasPartner = flags.has_partner or flags.dating or flags.married or
		(state.Relationships and state.Relationships.partner ~= nil) or
		(state.Relationships and state.Relationships.spouse ~= nil)
	local isEngaged = flags.engaged or flags.getting_married
	local isMarried = flags.married
	
	-- CRITICAL FIX: Use royal activities for royalty, normal for commoners
	local sourceActivities = isRoyalty and RoyalSocial or Social
	
	-- Filter activities based on eligibility
	local filteredActivities = {}
	for _, item in ipairs(sourceActivities) do
		local eligible = true
		
		-- Age check
		if age < (item.minAge or 0) then
			eligible = false
		end
		
		-- Partner requirement check
		if item.requiresPartner and not hasPartner then
			eligible = false
		end
		if item.requiresSingle and hasPartner then
			eligible = false
		end
		if item.requiresEngaged and not isEngaged then
			eligible = false
		end
		
		-- Don't show propose if already married or engaged
		if (item.id == "propose" or item.id == "royal_propose") and (isMarried or isEngaged) then
			eligible = false
		end
		
		-- Don't show wedding planning if not engaged
		if (item.id == "plan_wedding" or item.id == "royal_plan_wedding") and not isEngaged then
			eligible = false
		end
		
		if eligible then
			table.insert(filteredActivities, item)
		end
	end

	local section = Instance.new("Frame")
	section.Name = "SocialSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)

	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section

	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section

	-- CRITICAL FIX: Royal gold colors for royalty
	local badgeColor = isRoyalty and Color3.fromRGB(218, 165, 32) or C.Pink
	local paleColor = isRoyalty and Color3.fromRGB(255, 248, 220) or C.PinkPale
	
	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, isRoyalty and 120 or 90, 0, 32)
	badge.BackgroundColor3 = badgeColor
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)

	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button
	badgeLabel.TextSize = 14
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = isRoyalty and "👑 Royal Romance" or "💕 Social & Love"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge

	local countLabel = Instance.new("TextLabel")
	countLabel.Size = UDim2.new(0, 100, 1, 0)
	countLabel.Position = UDim2.new(0, isRoyalty and 130 or 100, 0, 0)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = F.Medium
	countLabel.TextSize = 13
	countLabel.TextColor3 = C.Gray400
	countLabel.TextXAlignment = Enum.TextXAlignment.Left
	countLabel.Text = #filteredActivities .. " activities"
	countLabel.ZIndex = 84
	countLabel.Parent = header
	
	-- Status hint
	local statusHint = Instance.new("TextLabel")
	statusHint.Size = UDim2.new(1, 0, 0, 20)
	statusHint.BackgroundTransparency = 1
	statusHint.Font = F.Body or Enum.Font.Gotham
	statusHint.TextSize = 12
	statusHint.TextColor3 = C.Gray500
	statusHint.TextXAlignment = Enum.TextXAlignment.Left
	statusHint.LayoutOrder = 1
	statusHint.ZIndex = 83
	statusHint.Parent = section
	
	if hasPartner then
		if isMarried then
			statusHint.Text = isRoyalty and "👑💍 Royal marriage! Only the finest for your spouse." or "💍 You're married! Spend time with your spouse."
		elseif isEngaged then
			statusHint.Text = isRoyalty and "👑💍 Plan your royal wedding! The world is watching!" or "💍 You're engaged! Plan your wedding!"
		else
			statusHint.Text = isRoyalty and "👑💕 Royal courtship! Only the most lavish dates." or "💕 You're in a relationship! Go on dates!"
		end
	else
		statusHint.Text = isRoyalty and "👑💔 Single royalty? Let the matchmakers find you nobility!" or "💔 Single? Look for love or make new friends!"
	end

	for i, item in ipairs(filteredActivities) do
		self:createActivityCard(section, item, i + 1, badgeColor, paleColor)
	end
end

function ActivitiesScreen:populateFun()
	self:updateInfoBar()
	
	local age = self:getAge()
	
	-- Determine which activities to show based on age
	local activities
	local headerText
	local ageMessage
	
	if age < 5 then
		-- Baby/Toddler fun activities
		activities = {}
		for _, item in ipairs(BabyFun) do
			if age >= (item.minAge or 0) and age <= (item.maxAge or 99) then
				table.insert(activities, item)
			end
		end
		headerText = "🎈 Playtime!"
		ageMessage = "Things babies and toddlers love to do!"
	else
		-- Regular entertainment for older kids/adults
		activities = {}
		for _, item in ipairs(Entertainment) do
			if age >= (item.minAge or 0) then
				table.insert(activities, item)
			end
		end
		headerText = "Entertainment"
		ageMessage = nil
	end

	-- Age-appropriate message card for babies
	if ageMessage then
		local msgCard = Instance.new("Frame")
		msgCard.Size = UDim2.new(1, 0, 0, 60)
		msgCard.BackgroundColor3 = C.PurplePale or C.BluePale
		msgCard.LayoutOrder = 0
		msgCard.ZIndex = 82
		msgCard.Parent = self.contentScroll
		UI.corner(msgCard, 16)
		UI.stroke(msgCard, 1, 0.7, C.Purple)

		local msgIcon = Instance.new("TextLabel")
		msgIcon.Size = UDim2.new(0, 40, 0, 40)
		msgIcon.Position = UDim2.new(0, 12, 0.5, -20)
		msgIcon.BackgroundTransparency = 1
		msgIcon.Font = Enum.Font.GothamBold
		msgIcon.TextSize = 32
		msgIcon.Text = "👶"
		msgIcon.ZIndex = 83
		msgIcon.Parent = msgCard

		local msgText = Instance.new("TextLabel")
		msgText.Size = UDim2.new(1, -70, 1, -16)
		msgText.Position = UDim2.new(0, 60, 0, 8)
		msgText.BackgroundTransparency = 1
		msgText.Font = F.Body
		msgText.TextSize = 14
		msgText.TextColor3 = C.PurpleDark or C.BlueDark
		msgText.TextXAlignment = Enum.TextXAlignment.Left
		msgText.TextWrapped = true
		msgText.Text = ageMessage
		msgText.ZIndex = 83
		msgText.Parent = msgCard
	end

	local section = Instance.new("Frame")
	section.Name = "FunSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)

	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section

	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 125, 0, 32)
	badge.BackgroundColor3 = C.Purple
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)

	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button
	badgeLabel.TextSize = 14
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = headerText
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge

	local countLabel = Instance.new("TextLabel")
	countLabel.Size = UDim2.new(0, 80, 1, 0)
	countLabel.Position = UDim2.new(0, 135, 0, 0)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = F.Medium
	countLabel.TextSize = 13
	countLabel.TextColor3 = C.Gray400
	countLabel.TextXAlignment = Enum.TextXAlignment.Left
	countLabel.Text = #activities .. " options"
	countLabel.ZIndex = 84
	countLabel.Parent = header

	for i, item in ipairs(activities) do
		self:createActivityCard(section, item, i, C.Purple, C.PurplePale)
	end
end

function ActivitiesScreen:populateCrime()
	self:updateInfoBar()
	
	local activePath = self:getActiveStoryPath()
	local mobState = self:getMobState()
	local isInMob = mobState and mobState.inMob

	-- ═══════════════════════════════════════════════════════════════════════════
	-- STORY PATH ACTIVITIES - For players who started Crime Empire or Political paths
	-- Must have ACTUALLY started the path (state.ActivePath == "criminal" or "political")
	-- ═══════════════════════════════════════════════════════════════════════════
	if activePath == "criminal" then
		self:createPathActivitiesSection("criminal", 0)
	end

	-- Warning card (after path activities if present)
	local warningCard = Instance.new("Frame")
	warningCard.Size = UDim2.new(1, 0, 0, 60)
	warningCard.BackgroundColor3 = C.RedPale
	warningCard.LayoutOrder = 5
	warningCard.ZIndex = 82
	warningCard.Parent = self.contentScroll
	UI.corner(warningCard, 14)
	UI.stroke(warningCard, 1, 0.7, C.Red)

	local warnIcon = Instance.new("TextLabel")
	warnIcon.Size = UDim2.new(0, 36, 0, 36)
	warnIcon.Position = UDim2.new(0, 10, 0.5, -18)
	warnIcon.BackgroundColor3 = C.Red
	warnIcon.BackgroundTransparency = 0.85
	warnIcon.Font = Enum.Font.GothamBold
	warnIcon.TextSize = 22
	warnIcon.Text = "⚠️"
	warnIcon.TextColor3 = C.Red
	warnIcon.ZIndex = 83
	warnIcon.Parent = warningCard
	UI.corner(warnIcon, 10)

	local warnText = Instance.new("TextLabel")
	warnText.Size = UDim2.new(1, -60, 1, -12)
	warnText.Position = UDim2.new(0, 54, 0, 6)
	warnText.BackgroundTransparency = 1
	warnText.Font = F.Body
	warnText.TextSize = 12
	warnText.TextColor3 = C.RedDark
	warnText.TextXAlignment = Enum.TextXAlignment.Left
	warnText.TextWrapped = true
	warnText.Text = "Crime is risky! You can get caught and go to prison."
	warnText.ZIndex = 83
	warnText.Parent = warningCard

	-- Crime section (petty crimes)
	local section = Instance.new("Frame")
	section.Name = "CrimeSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 10
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)

	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section

	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 110, 0, 28)
	badge.BackgroundColor3 = C.Red
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)

	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button
	badgeLabel.TextSize = 13
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = "🔪 Petty Crime"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge

	for i, item in ipairs(Crimes) do
		self:createCrimeCard(section, item, i)
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════
	-- ORGANIZED CRIME SECTION - Only show if NOT already in mafia
	-- (If in mafia, they have the dedicated Mafia tab instead)
	-- ═══════════════════════════════════════════════════════════════════════════
	if not isInMob then
		self:createOrganizedCrimeSection()
	end
end

function ActivitiesScreen:createOrganizedCrimeSection()
	-- CRITICAL FIX #1: Only show organized crime for adults (18+)
	local age = self:getAge()
	if age < 18 then
		return -- Don't show organized crime to minors
	end
	
	local mobState = self:getMobState()
	local isInMob = mobState and mobState.inMob
	
	-- Organized Crime section card
	local section = Instance.new("Frame")
	section.Name = "OrganizedCrimeSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 10
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)
	
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section
	
	-- CRITICAL UI FIX: Mobile responsive header
	local headerH = IS_TINY_PHONE and 30 or (IS_SMALL_PHONE and 32 or 36)
	local badgeW = IS_TINY_PHONE and 120 or (IS_SMALL_PHONE and 140 or 165)
	local badgeH = IS_TINY_PHONE and 26 or (IS_SMALL_PHONE and 28 or 32)
	local crownS = IS_TINY_PHONE and 22 or (IS_SMALL_PHONE and 24 or 28)
	
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, headerH)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section
	
	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, badgeW, 0, badgeH)
	badge.BackgroundColor3 = C.Gray800
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)
	
	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button
	badgeLabel.TextSize = textSize(14)
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = IS_TINY_PHONE and "🔫 Mafia" or "🔫 Organized Crime"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge
	
	-- Crown indicator (premium) - positioned after badge
	local crownBadge = Instance.new("Frame")
	crownBadge.Size = UDim2.new(0, crownS, 0, crownS)
	crownBadge.Position = UDim2.new(0, badgeW + 8, 0, (badgeH - crownS) / 2)
	crownBadge.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
	crownBadge.ZIndex = 84
	crownBadge.Parent = header
	UI.corner(crownBadge, crownS / 2)
	
	local crownIcon = Instance.new("TextLabel")
	crownIcon.Size = UDim2.fromScale(1, 1)
	crownIcon.BackgroundTransparency = 1
	crownIcon.Font = F.Body
	crownIcon.TextSize = textSize(14)
	crownIcon.Text = "👑"
	crownIcon.ZIndex = 85
	crownIcon.Parent = crownBadge
	
	if isInMob then
		-- Show current mob status and operations
		self:createMobStatusCard(section, mobState)
		self:createMobPerksRow(section, mobState)
		self:createMobOperationsCards(section, mobState)
	else
		-- Show "Join the Mob" card (BitLife style)
		self:createJoinMobCard(section)
	end
end

function ActivitiesScreen:createJoinMobCard(parent)
	-- Crime families available
	local families = {
		{ id = "italian", name = "Italian Mafia", emoji = "🇮🇹", desc = "La Cosa Nostra" },
		{ id = "russian", name = "Russian Bratva", emoji = "🇷🇺", desc = "The Brotherhood" },
		{ id = "yakuza", name = "Japanese Yakuza", emoji = "🇯🇵", desc = "Way of Honor" },
		{ id = "cartel", name = "Mexican Cartel", emoji = "🇲🇽", desc = "Smuggling Empire" },
		{ id = "triad", name = "Chinese Triad", emoji = "🇨🇳", desc = "Ancient Society" },
	}
	
	-- CRITICAL UI FIX: Scale everything for mobile
	local cardH = IS_TINY_PHONE and 60 or (IS_SMALL_PHONE and 65 or 70)
	local iconS = IS_TINY_PHONE and 36 or (IS_SMALL_PHONE and 40 or 48)
	local btnW = IS_TINY_PHONE and 52 or (IS_SMALL_PHONE and 58 or 65)
	local btnH = IS_TINY_PHONE and 30 or (IS_SMALL_PHONE and 33 or 36)
	local nameSize = textSize(14)
	local descSize = textSize(11)
	local emojiSize = textSize(24)
	local leftPad = IS_TINY_PHONE and 6 or (IS_SMALL_PHONE and 8 or 10)
	local rightPad = IS_TINY_PHONE and 6 or (IS_SMALL_PHONE and 8 or 10)
	local textLeft = iconS + leftPad + (IS_TINY_PHONE and 4 or 8)
	local textRight = btnW + rightPad + (IS_TINY_PHONE and 8 or 16)
	
	-- Check gamepass once (not per card)
	local hasGamepass = self:checkGamepassOwnership("MAFIA")
	
	for i, family in ipairs(families) do
		local card = Instance.new("Frame")
		card.Name = "MobCard_" .. family.id
		card.Size = UDim2.new(1, 0, 0, cardH)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.BackgroundColor3 = C.White
		card.LayoutOrder = i
		card.ZIndex = 84
		card.Parent = parent
		UI.corner(card, px(14))
		UI.stroke(card, 1, 0.85, C.Gray200)
		
		-- Emoji icon
		local iconFrame = Instance.new("Frame")
		iconFrame.Size = UDim2.new(0, iconS, 0, iconS)
		iconFrame.Position = UDim2.new(0, leftPad, 0.5, -iconS/2)
		iconFrame.BackgroundColor3 = C.Gray100
		iconFrame.ZIndex = 85
		iconFrame.Parent = card
		UI.corner(iconFrame, px(12))
		
		local iconLabel = Instance.new("TextLabel")
		iconLabel.Size = UDim2.fromScale(1, 1)
		iconLabel.BackgroundTransparency = 1
		iconLabel.Font = F.Body
		iconLabel.TextSize = emojiSize
		iconLabel.Text = family.emoji
		iconLabel.ZIndex = 86
		iconLabel.Parent = iconFrame
		
		-- Family name
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -textLeft - textRight, 0, nameSize + 4)
		nameLabel.Position = UDim2.new(0, textLeft, 0, IS_TINY_PHONE and 8 or 12)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = F.Title
		nameLabel.TextSize = nameSize
		nameLabel.TextColor3 = C.Gray900
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		nameLabel.Text = IS_TINY_PHONE and family.name:gsub(" Mafia", ""):gsub(" Bratva", ""):gsub(" Yakuza", ""):gsub(" Cartel", ""):gsub(" Triad", "") or family.name
		nameLabel.ZIndex = 85
		nameLabel.Parent = card
		
		-- Description
		local descLabel = Instance.new("TextLabel")
		descLabel.Size = UDim2.new(1, -textLeft - textRight, 0, descSize + 4)
		descLabel.Position = UDim2.new(0, textLeft, 0, (IS_TINY_PHONE and 8 or 12) + nameSize + 2)
		descLabel.BackgroundTransparency = 1
		descLabel.Font = F.Body
		descLabel.TextSize = descSize
		descLabel.TextColor3 = C.Gray500
		descLabel.TextXAlignment = Enum.TextXAlignment.Left
		descLabel.TextTruncate = Enum.TextTruncate.AtEnd
		descLabel.Text = family.desc
		descLabel.ZIndex = 85
		descLabel.Parent = card
		
		-- Join button
		local joinBtn = Instance.new("TextButton")
		joinBtn.Size = UDim2.new(0, btnW, 0, btnH)
		joinBtn.AnchorPoint = Vector2.new(1, 0.5)
		joinBtn.Position = UDim2.new(1, -rightPad, 0.5, 0)
		joinBtn.BackgroundColor3 = hasGamepass and C.Red or C.Gray700
		joinBtn.Font = F.Button
		joinBtn.TextSize = textSize(12)
		joinBtn.TextColor3 = C.White
		joinBtn.Text = hasGamepass and "Join" or "👑"
		joinBtn.AutoButtonColor = false
		joinBtn.ZIndex = 86
		joinBtn.Parent = card
		UI.corner(joinBtn, px(10))
		
		joinBtn.MouseEnter:Connect(function()
			UI.tween(joinBtn, TweenInfo.new(0.12), {
				Size = UDim2.new(0, btnW + 4, 0, btnH + 4),
				BackgroundColor3 = (hasGamepass and C.RedDark or C.Gray800)
			})
		end)
		joinBtn.MouseLeave:Connect(function()
			UI.tween(joinBtn, TweenInfo.new(0.12), {
				Size = UDim2.new(0, btnW, 0, btnH),
				BackgroundColor3 = hasGamepass and C.Red or C.Gray700
			})
		end)
		
		joinBtn.MouseButton1Click:Connect(function()
			if hasGamepass then
				self:attemptJoinMob(family.id)
			else
				self:promptGamepassPurchase("MAFIA", "🔫 Organized Crime", "Join crime families, rise through ranks, run operations!")
			end
		end)
	end
end

function ActivitiesScreen:createMobStatusCard(parent, mobState)
	-- CRITICAL FIX #6: Nil safety for mobState
	if not mobState then
		return
	end
	
	-- CRITICAL UI FIX: Scale for mobile
	local cardH = IS_TINY_PHONE and 110 or (IS_SMALL_PHONE and 125 or 140)
	local pad = IS_TINY_PHONE and 6 or (IS_SMALL_PHONE and 8 or 10)
	local titleSize = textSize(16)
	local labelSize = textSize(13)
	local heatSize = textSize(10)
	local barH = IS_TINY_PHONE and 6 or 8
	
	local card = Instance.new("Frame")
	card.Name = "MobStatusCard"
	card.Size = UDim2.new(1, 0, 0, cardH)
	card.BackgroundColor3 = C.Gray800
	card.LayoutOrder = 1
	card.ZIndex = 84
	card.Parent = parent
	UI.corner(card, px(14))
	
	-- Family name
	local familyLabel = Instance.new("TextLabel")
	familyLabel.Size = UDim2.new(1, -pad*2, 0, titleSize + 8)
	familyLabel.Position = UDim2.new(0, pad, 0, pad)
	familyLabel.BackgroundTransparency = 1
	familyLabel.Font = F.Title
	familyLabel.TextSize = titleSize
	familyLabel.TextColor3 = C.White
	familyLabel.TextXAlignment = Enum.TextXAlignment.Left
	familyLabel.TextTruncate = Enum.TextTruncate.AtEnd
	familyLabel.Text = (mobState.familyEmoji or "🔫") .. " " .. (mobState.familyName or "Crime Family")
	familyLabel.ZIndex = 85
	familyLabel.Parent = card
	
	-- Rank + Respect row
	local row2Y = pad + titleSize + 6
	local rowH = labelSize + 4
	
	local rankLabel = Instance.new("TextLabel")
	rankLabel.Size = UDim2.new(0.5, -pad, 0, rowH)
	rankLabel.Position = UDim2.new(0, pad, 0, row2Y)
	rankLabel.BackgroundTransparency = 1
	rankLabel.Font = F.Medium
	rankLabel.TextSize = labelSize
	rankLabel.TextColor3 = C.Gray300
	rankLabel.TextXAlignment = Enum.TextXAlignment.Left
	rankLabel.TextTruncate = Enum.TextTruncate.AtEnd
	rankLabel.Text = (mobState.rankEmoji or "") .. " " .. (mobState.rankName or "Associate")
	rankLabel.ZIndex = 85
	rankLabel.Parent = card
	
	local respectLabel = Instance.new("TextLabel")
	respectLabel.Size = UDim2.new(0.5, -pad, 0, rowH)
	respectLabel.Position = UDim2.new(0.5, 0, 0, row2Y)
	respectLabel.BackgroundTransparency = 1
	respectLabel.Font = F.Medium
	respectLabel.TextSize = labelSize
	respectLabel.TextColor3 = C.Gray300
	respectLabel.TextXAlignment = Enum.TextXAlignment.Left
	respectLabel.Text = "💪 " .. (mobState.respect or 0)
	respectLabel.ZIndex = 85
	respectLabel.Parent = card
	
	-- Heat bar
	local barY = row2Y + rowH + 4
	local heatBg = Instance.new("Frame")
	heatBg.Size = UDim2.new(1, -pad*2, 0, barH)
	heatBg.Position = UDim2.new(0, pad, 0, barY)
	heatBg.BackgroundColor3 = C.Gray600
	heatBg.ZIndex = 85
	heatBg.Parent = card
	UI.corner(heatBg, px(4))
	
	local heatFill = Instance.new("Frame")
	heatFill.Size = UDim2.new((mobState.heat or 0) / 100, 0, 1, 0)
	heatFill.BackgroundColor3 = C.Red
	heatFill.ZIndex = 86
	heatFill.Parent = heatBg
	UI.corner(heatFill, px(4))
	
	local heatLabel = Instance.new("TextLabel")
	heatLabel.Size = UDim2.new(1, -pad*2, 0, heatSize + 4)
	heatLabel.Position = UDim2.new(0, pad, 0, barY + barH + 2)
	heatLabel.BackgroundTransparency = 1
	heatLabel.Font = F.Body
	heatLabel.TextSize = heatSize
	heatLabel.TextColor3 = C.Gray400
	heatLabel.TextXAlignment = Enum.TextXAlignment.Left
	heatLabel.TextTruncate = Enum.TextTruncate.AtEnd
	local heatVal = mobState.heat or 0
	local heatStatus = heatVal > 70 and "Cops watching!" or (heatVal > 40 and "Noticed" or "Laying low")
	heatLabel.Text = "🔥 " .. heatVal .. "% - " .. heatStatus
	heatLabel.ZIndex = 85
	heatLabel.Parent = card

	if mobState.lastEvent then
		local eventLabel = Instance.new("TextLabel")
		eventLabel.Size = UDim2.new(1, -pad*2, 0, textSize(10) + 10)
		eventLabel.Position = UDim2.new(0, pad, 0, barY + barH + heatSize + 10)
		eventLabel.BackgroundTransparency = 1
		eventLabel.Font = F.Body
		eventLabel.TextSize = textSize(10)
		eventLabel.TextColor3 = C.Gray300
		eventLabel.TextXAlignment = Enum.TextXAlignment.Left
		eventLabel.TextYAlignment = Enum.TextYAlignment.Top
		eventLabel.TextWrapped = true
		eventLabel.Text = "Last update: " .. mobState.lastEvent
		eventLabel.ZIndex = 85
		eventLabel.Parent = card
	end
end

function ActivitiesScreen:createMobPerksRow(parent, mobState)
	if not mobState then
		return
	end

	local row = Instance.new("Frame")
	row.Name = "MobPerksRow"
	row.Size = UDim2.new(1, 0, 0, IS_TINY_PHONE and 58 or (IS_SMALL_PHONE and 64 or 72))
	row.BackgroundTransparency = 1
	row.LayoutOrder = 2
	row.ZIndex = 83
	row.Parent = parent

	local perks = {
		{ label = "Respect", value = mobState.respect or 0, icon = "💪", color = C.Red },
		{ label = "Heat", value = mobState.heat or 0, icon = "🔥", color = C.Orange },
		{ label = "Loyalty", value = mobState.loyalty or 0, icon = "🤝", color = C.Green },
	}

	local grid = Instance.new("UIGridLayout")
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = #perks
	grid.CellPadding = UDim2.new(0, IS_TINY_PHONE and 6 or (IS_SMALL_PHONE and 8 or 10), 0, 0)
	grid.CellSize = UDim2.new(1 / #perks, -(IS_TINY_PHONE and 6 or 10), 1, 0)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
	grid.VerticalAlignment = Enum.VerticalAlignment.Center
	grid.Parent = row

	for _, perk in ipairs(perks) do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1 / #perks, 0, 1, 0)
		card.BackgroundColor3 = Color3.fromRGB(248, 250, 252)
		card.ZIndex = 84
		card.Parent = row
		UI.corner(card, px(12))
		UI.stroke(card, 1, 0.9, C.Gray200)

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -12, 0, textSize(11) + 2)
		label.Position = UDim2.new(0, 6, 0, 6)
		label.BackgroundTransparency = 1
		label.Font = F.Medium
		label.TextSize = textSize(11)
		label.TextColor3 = C.Gray600
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = perk.icon .. " " .. perk.label
		label.ZIndex = 85
		label.Parent = card

		local valueLabel = Instance.new("TextLabel")
		valueLabel.Size = UDim2.new(1, -12, 0, textSize(16) + 2)
		valueLabel.Position = UDim2.new(0, 6, 0, 6 + textSize(11) + 4)
		valueLabel.BackgroundTransparency = 1
		valueLabel.Font = F.Title
		valueLabel.TextSize = textSize(16)
		valueLabel.TextColor3 = perk.color or C.Gray800
		valueLabel.TextXAlignment = Enum.TextXAlignment.Left
		valueLabel.Text = tostring(perk.value)
		valueLabel.ZIndex = 85
		valueLabel.Parent = card
	end
end

function ActivitiesScreen:createMobOperationsCards(parent, mobState)
	-- CRITICAL FIX #5: Nil safety for mobState
	if not mobState then
		return
	end
	
	-- Get available operations based on state data
	local operations = {}
	if mobState.operations and #mobState.operations > 0 then
		for _, op in ipairs(mobState.operations) do
			local minReward = op.minReward or 0
			local maxReward = op.maxReward or minReward
			local rewardText
			if maxReward > minReward then
				rewardText = formatMoneyShort(minReward) .. " - " .. formatMoneyShort(maxReward)
			else
				rewardText = formatMoneyShort(minReward)
			end
			table.insert(operations, {
				id = op.id,
				name = op.name,
				shortName = op.shortName or op.name,
				emoji = op.emoji or "💣",
				risk = op.risk or 0,
				reward = rewardText,
				minRank = op.minRank or op.rankRequired or 1,
				description = op.description,
			})
		end
	end

	if #operations == 0 then
		operations = {
			{ id = "protection", name = "Protection Racket", shortName = "Protection", emoji = "💰", risk = 20, reward = "$2K", minRank = 1, description = "Collect envelopes from shop owners." },
			{ id = "gambling", name = "Run Gambling Ring", shortName = "Gambling", emoji = "🎰", risk = 30, reward = "$5K", minRank = 1, description = "Operate an underground casino." },
			{ id = "smuggling", name = "Smuggle Goods", shortName = "Smuggle", emoji = "📦", risk = 40, reward = "$10K", minRank = 2, description = "Move contraband through the docks." },
			{ id = "heist", name = "Plan a Heist", shortName = "Heist", emoji = "🏦", risk = 60, reward = "$100K", minRank = 3, description = "Coordinate a high-stakes robbery." },
			{ id = "hitjob", name = "Hit Job", shortName = "Hit", emoji = "🎯", risk = 80, reward = "$25K", minRank = 4, description = "Take out a rival target." },
		}
	end

	table.sort(operations, function(a, b)
		return (a.minRank or 1) < (b.minRank or 1)
	end)

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, textSize(13) + 10)
	header.BackgroundTransparency = 1
	header.Font = F.Medium
	header.TextSize = textSize(13)
	header.TextColor3 = C.Gray600
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = "Family Operations"
	header.LayoutOrder = 3
	header.ZIndex = 83
	header.Parent = parent
	
	-- CRITICAL UI FIX: Scale for mobile
	local cardH = IS_TINY_PHONE and 70 or (IS_SMALL_PHONE and 78 or 86)
	local iconS = IS_TINY_PHONE and 32 or (IS_SMALL_PHONE and 38 or 44)
	local btnW = IS_TINY_PHONE and 42 or (IS_SMALL_PHONE and 48 or 55)
	local btnH = IS_TINY_PHONE and 26 or (IS_SMALL_PHONE and 29 or 32)
	local pad = IS_TINY_PHONE and 6 or (IS_SMALL_PHONE and 8 or 10)
	local nameSize = textSize(13)
	local infoSize = textSize(11)
	local descSize = textSize(10)
	local emojiSize = textSize(20)
	local textLeft = iconS + pad + (IS_TINY_PHONE and 4 or 8)
	local textRight = btnW + pad + (IS_TINY_PHONE and 6 or 12)
	
	local currentRank = (mobState and mobState.rankLevel) or 1
	
	for i, op in ipairs(operations) do
		local requiredRank = op.minRank or 1
		local unlocked = currentRank >= requiredRank
		
		local card = Instance.new("Frame")
		card.Name = "OpCard_" .. op.id
		card.Size = UDim2.new(1, 0, 0, cardH)
		card.BackgroundColor3 = unlocked and C.White or C.Gray100
		card.LayoutOrder = i + 10
		card.ZIndex = 84
		card.Parent = parent
		UI.corner(card, px(14))
		UI.stroke(card, 1, 0.85, C.Gray200)
		
		-- Emoji
		local iconFrame = Instance.new("Frame")
		iconFrame.Size = UDim2.new(0, iconS, 0, iconS)
		iconFrame.Position = UDim2.new(0, pad, 0.5, -iconS/2)
		iconFrame.BackgroundColor3 = unlocked and C.RedPale or C.Gray200
		iconFrame.ZIndex = 85
		iconFrame.Parent = card
		UI.corner(iconFrame, px(12))
		
		local iconLabel = Instance.new("TextLabel")
		iconLabel.Size = UDim2.fromScale(1, 1)
		iconLabel.BackgroundTransparency = 1
		iconLabel.Font = F.Body
		iconLabel.TextSize = emojiSize
		iconLabel.Text = unlocked and op.emoji or "🔒"
		iconLabel.ZIndex = 86
		iconLabel.Parent = iconFrame
		
		-- Name (use shortName for tiny phones)
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -textLeft - textRight, 0, nameSize + 4)
		nameLabel.Position = UDim2.new(0, textLeft, 0, IS_TINY_PHONE and 6 or 10)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = F.Title
		nameLabel.TextSize = nameSize
		nameLabel.TextColor3 = unlocked and C.Gray900 or C.Gray400
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		nameLabel.Text = IS_TINY_PHONE and op.shortName or op.name
		nameLabel.ZIndex = 85
		nameLabel.Parent = card
		
		-- Risk/Reward
		local infoLabel = Instance.new("TextLabel")
		infoLabel.Size = UDim2.new(1, -textLeft - textRight, 0, infoSize + 4)
		infoLabel.Position = UDim2.new(0, textLeft, 0, (IS_TINY_PHONE and 6 or 10) + nameSize + 2)
		infoLabel.BackgroundTransparency = 1
		infoLabel.Font = F.Body
		infoLabel.TextSize = infoSize
		infoLabel.TextColor3 = C.Gray500
		infoLabel.TextXAlignment = Enum.TextXAlignment.Left
		infoLabel.TextTruncate = Enum.TextTruncate.AtEnd
		local rewardText = op.reward or "$$$"
		infoLabel.Text = unlocked and (string.format("%d%% • %s", op.risk or 0, rewardText)) or ("Rank " .. requiredRank)
		infoLabel.ZIndex = 85
		infoLabel.Parent = card

		if op.description then
			local descLabel = Instance.new("TextLabel")
			descLabel.Size = UDim2.new(1, -textLeft - textRight, 0, descSize + 6)
			descLabel.Position = UDim2.new(0, textLeft, 0, (IS_TINY_PHONE and 6 or 10) + nameSize + infoSize + 6)
			descLabel.BackgroundTransparency = 1
			descLabel.Font = F.Body
			descLabel.TextSize = descSize
			descLabel.TextColor3 = C.Gray500
			descLabel.TextXAlignment = Enum.TextXAlignment.Left
			descLabel.TextWrapped = true
			descLabel.Text = op.description
			descLabel.ZIndex = 85
			descLabel.AutomaticSize = Enum.AutomaticSize.Y
			descLabel.Parent = card
		end
		
		-- Do button
		local doBtn = Instance.new("TextButton")
		doBtn.Size = UDim2.new(0, btnW, 0, btnH)
		doBtn.AnchorPoint = Vector2.new(1, 0.5)
		doBtn.Position = UDim2.new(1, -pad, 0.5, 0)
		doBtn.BackgroundColor3 = unlocked and C.Red or C.Gray300
		doBtn.Font = F.Button
		doBtn.TextSize = textSize(12)
		doBtn.TextColor3 = C.White
		doBtn.Text = unlocked and "Do" or "🔒"
		doBtn.AutoButtonColor = false
		doBtn.ZIndex = 86
		doBtn.Parent = card
		UI.corner(doBtn, px(8))
		
		if unlocked then
			doBtn.MouseButton1Click:Connect(function()
				self:doMobOperation(op.id, op.name)
			end)
		end
	end
	
	-- Leave family button (scaled for mobile)
	local leaveCardH = IS_TINY_PHONE and 40 or (IS_SMALL_PHONE and 45 or 50)
	local leaveBtnH = IS_TINY_PHONE and 28 or (IS_SMALL_PHONE and 32 or 36)
	local leavePad = IS_TINY_PHONE and 6 or (IS_SMALL_PHONE and 8 or 10)
	
	local leaveCard = Instance.new("Frame")
	leaveCard.Name = "LeaveCard"
	leaveCard.Size = UDim2.new(1, 0, 0, leaveCardH)
	leaveCard.BackgroundColor3 = C.White
	leaveCard.LayoutOrder = 100
	leaveCard.ZIndex = 84
	leaveCard.Parent = parent
	UI.corner(leaveCard, px(14))
	UI.stroke(leaveCard, 1, 0.85, C.Gray200)
	
	local leaveBtn = Instance.new("TextButton")
	leaveBtn.Size = UDim2.new(1, -leavePad*2, 0, leaveBtnH)
	leaveBtn.Position = UDim2.new(0, leavePad, 0.5, -leaveBtnH/2)
	leaveBtn.BackgroundColor3 = C.Gray200
	leaveBtn.Font = F.Button
	leaveBtn.TextSize = textSize(13)
	leaveBtn.TextColor3 = C.Gray700
	leaveBtn.Text = IS_TINY_PHONE and "🚪 Leave" or "🚪 Leave the Family (Risky!)"
	leaveBtn.AutoButtonColor = false
	leaveBtn.ZIndex = 85
	leaveBtn.Parent = leaveCard
	UI.corner(leaveBtn, px(10))
	
	leaveBtn.MouseButton1Click:Connect(function()
		self:attemptLeaveMob()
	end)
end

function ActivitiesScreen:attemptJoinMob(familyId)
	-- CRITICAL FIX: Enhanced action logging for debugging
	logAction("JOIN_MOB", familyId, "Join Crime Family", string.format("Age: %d", self:getAge()))
	
	log("Attempting to join mob:", familyId)
	local JoinMob = getRemote("JoinMob")
	if JoinMob then
		-- CRITICAL FIX #4: Add pcall protection
		local success, result = pcall(function()
			return JoinMob:InvokeServer(familyId)
		end)
		if success and result and result.success then
			-- CRITICAL FIX #26: Update local state with mob info immediately
			if self.playerState then
				self.playerState.MobState = result.mobState or {
					inMob = true,
					familyId = familyId,
					familyName = result.familyName or "Crime Family",
					familyEmoji = result.familyEmoji or "🔫",
					rankLevel = 1,
					rankName = "Associate",
					rankEmoji = "🔰",
					respect = 0,
					heat = 0,
					loyalty = 50,
				}
				self.playerState.Flags = self.playerState.Flags or {}
				self.playerState.Flags.in_mob = true
				self.playerState.Flags.mafia_member = true
			end
			-- Also update self.state for getMobState()
			if self.state then
				self.state.MobState = self.playerState and self.playerState.MobState or result.mobState
				self.state.Flags = self.state.Flags or {}
				self.state.Flags.in_mob = true
			end
			self:showActivityResult(true, result.message or "You've been initiated into the family!", {id = "join_mob", name = "Join Crime Family", emoji = "🔫"}, "🔫")
			-- CRITICAL FIX #34: Delay refresh to allow state to propagate
			task.delay(0.3, function()
				self:switchTab("crime") -- Refresh to show mob operations
			end)
		elseif success and result then
			self:showActivityResult(false, result.message or "The family rejected you.", {id = "join_mob", name = "Join Crime Family", emoji = "🔫"}, "❌")
		else
			self:showActivityResult(false, "Connection error. Try again.", {id = "join_mob", name = "Join Crime Family", emoji = "🔫"}, "❌")
		end
	else
		-- Fallback for testing - also update local state
		if self.playerState then
			self.playerState.MobState = {
				inMob = true,
				familyId = familyId,
				familyName = "Crime Family",
				familyEmoji = "🔫",
				rankLevel = 1,
				rankName = "Associate",
				rankEmoji = "🔰",
				respect = 0,
				heat = 0,
				loyalty = 50,
			}
			self.playerState.Flags = self.playerState.Flags or {}
			self.playerState.Flags.in_mob = true
		end
		self:showActivityResult(true, "You've joined the crime family! Rise through the ranks...", {id = "join_mob", name = "Join Crime Family", emoji = "🔫"}, "🔫")
		task.delay(0.3, function()
			self:switchTab("crime")
		end)
	end
end

function ActivitiesScreen:attemptLeaveMob()
	-- CRITICAL FIX: Enhanced action logging for debugging
	logAction("LEAVE_MOB", "leave_mob", "Leave Crime Family", "Risky action!")
	
	log("Attempting to leave mob")
	local LeaveMob = getRemote("LeaveMob")
	if LeaveMob then
		-- CRITICAL FIX #4: Add pcall protection
		local success, result = pcall(function()
			return LeaveMob:InvokeServer()
		end)
		if success and result and result.success then
			self:showActivityResult(true, result.message or "You've left the family. Watch your back...", {id = "leave_mob", name = "Leave Crime Family", emoji = "🚪"}, "🚪")
			self:switchTab("crime") -- Refresh
		elseif success and result then
			self:showActivityResult(false, result.message or "You can't leave... not alive anyway.", {id = "leave_mob", name = "Leave Crime Family", emoji = "💀"}, "💀")
		else
			self:showActivityResult(false, "Connection error. Try again.", {id = "leave_mob", name = "Leave Crime Family", emoji = "❌"}, "❌")
		end
	else
		self:showActivityResult(true, "You've left the crime family. They won't forget this...", {id = "leave_mob", name = "Leave Crime Family", emoji = "🚪"}, "🚪")
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #704: Combat-based mafia operations from ActivitiesScreen
-- User feedback: "minigames even if successful still jail me"
-- Operations done from ActivitiesScreen MUST also support minigames!
-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Combat-based mafia operations that require minigames
-- "intimidate" uses "confrontation" minigame for intimidation dialogue!
local CombatMafiaOpsFromActivities = {
	enforcer_hit = true,
	intimidation = true,
	protection = true,
	heist = true,
	intimidate = true,  -- CRITICAL FIX: Added intimidate - uses confrontation minigame
}

function ActivitiesScreen:doMobOperation(opId, opName)
	-- CRITICAL FIX: Enhanced action logging for debugging
	logAction("MOB_OPERATION", opId, opName, "Mafia activity")
	
	log("Doing mob operation:", opId)
	local DoMobOp = getRemote("DoMobOperation")
	if not DoMobOp then
		-- Fallback for testing
		self:showActivityResult(true, opName .. " completed! You earned cash and respect.", {id = opId, name = opName, emoji = "💰"}, "💰")
		return
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #704: Combat-based operations require minigame!
	-- Without this, players doing operations from ActivitiesScreen get jailed randomly
	-- ═══════════════════════════════════════════════════════════════════════════════
	if CombatMafiaOpsFromActivities[opId] then
		log("[ActivitiesScreen] Combat operation detected:", opId)
		
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local MinigamesModule = ReplicatedStorage:FindFirstChild("Minigames")
		
		if MinigamesModule then
			local Minigames = require(MinigamesModule)
			local minigameInstance = Minigames.new(self.screenGui)
			
			-- Determine minigame type and options
			-- CRITICAL FIX: "intimidate" uses "confrontation" minigame!
			-- User complaint: "INTIMIDATION MINIGAME IT SAYS THEY SNEER..."
			local minigameType
			if opId == "heist" then
				minigameType = "heist"
			elseif opId == "intimidate" or opId == "intimidation" then
				minigameType = "confrontation"  -- Use dialogue-based intimidation minigame!
			else
				minigameType = "combat"
			end
			
			-- ═══════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Pass proper options to minigame!
			-- User bug: "plan heist causes fail even when minigame succeeds"
			-- The heist minigame needs risk info to use proper difficulty.
			-- Heist operations have 60% risk - this is a high-risk crime!
			-- ═══════════════════════════════════════════════════════════════════════════
			local minigameOptions = {
				risk = (opId == "heist") and 60 or ((opId == "intimidate") and 25 or 50),
				difficulty = (opId == "heist") and "hard" or "medium",
				context = opId,
			}
			
			log("[ActivitiesScreen] Starting minigame for operation:", opId, "type:", minigameType, "options:", minigameOptions)
			minigameInstance:play(minigameType, function(won, minigameResult)
				log("[ActivitiesScreen] Minigame result - Won:", won)
				
				-- ═══════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Build modifiers with minigame result
			-- User complaint: "plan heist still go jail even if correctly do minigame"
			-- Issue: The `and won or nil` pattern returns `nil` when `won = false`
			-- This causes server to fallback to random roll instead of respecting loss
			-- Fix: Explicitly check minigameType and always pass the boolean result
			-- ═══════════════════════════════════════════════════════════════════════════
				local modifiers = {
					minigameResult = minigameResult,
				}
				
				if minigameType == "combat" then
					modifiers.combatCompleted = true
					modifiers.combatWon = won  -- Explicit boolean (true/false)
				elseif minigameType == "heist" then
					modifiers.heistCompleted = true
					modifiers.heistSuccess = won  -- Explicit boolean (true/false)
				elseif minigameType == "confrontation" then
					-- CRITICAL FIX: Handle intimidation/confrontation minigame
					modifiers.intimidationCompleted = true
					modifiers.intimidationWon = won  -- Explicit boolean (true/false)
				end
				
				log(string.format("[MOB_MINIGAME] Type: %s | Won: %s | Modifiers: %s", 
					tostring(minigameType), tostring(won), tostring(modifiers.heistSuccess or modifiers.combatWon or modifiers.intimidationWon)))
				
				-- Call server with minigame results
				local success, result = pcall(function()
					return DoMobOp:InvokeServer(opId, modifiers)
				end)
				
				if success and result and result.success then
					local msg = result.message or string.format("Operation successful! +$%s +%d respect", result.money or 0, result.respect or 0)
					self:showActivityResult(true, msg, {id = opId, name = opName, emoji = "💰"}, "💰")
					
					-- Update local mob state
					if self.state and self.state.MobState then
						if result.respect then
							self.state.MobState.respect = (self.state.MobState.respect or 0) + result.respect
						end
						if result.promoted then
							task.delay(0.5, function()
								self:switchTab("crime")
							end)
						end
					end
			elseif success and result then
				local msg = result.message or "The operation failed..."
				if result.arrested and self.state then
					self.state.InJail = true
					-- CRITICAL FIX: Update flags too for consistent jail detection
					self.state.Flags = self.state.Flags or {}
					self.state.Flags.in_prison = true
					self.state.Flags.incarcerated = true
				end
				self:showActivityResult(false, msg, {id = opId, name = opName, emoji = result.arrested and "🚔" or "❌"}, result.arrested and "🚔" or "❌", result.arrested)
			else
				self:showActivityResult(false, "Connection error. Try again.", {id = opId, name = opName, emoji = "❌"}, "❌")
			end
			
			self:updateInfoBar()
			-- CRITICAL FIX: Switch to prison tab if arrested, not crime tab!
			if result and result.arrested then
				self:rebuildTabs()
				self:switchTab("prison")
			else
				self:switchTab("crime")
			end
			end, minigameOptions)  -- CRITICAL FIX: Pass options so heist uses proper difficulty!
			return -- Wait for minigame callback
		end
	end
	
	-- Standard operation (no minigame required)
	local success, result = pcall(function()
		return DoMobOp:InvokeServer(opId)
	end)
	
	if success and result and result.success then
		local msg = result.message or string.format("Operation successful! +$%s +%d respect", result.money or 0, result.respect or 0)
		self:showActivityResult(true, msg, {id = opId, name = opName, emoji = "💰"}, "💰")
		
		-- CRITICAL FIX: Update local mob state after operation
		if self.state and self.state.MobState then
			if result.respect then
				self.state.MobState.respect = (self.state.MobState.respect or 0) + result.respect
			end
			if result.promoted then
				task.delay(0.5, function()
					self:switchTab("crime")
				end)
			end
		end
	elseif success and result then
		local msg = result.message or "The operation failed..."
		-- CRITICAL FIX: If arrested, update local state
		if result.arrested and self.state then
			self.state.InJail = true
			-- CRITICAL FIX: Update flags too for consistent jail detection
			self.state.Flags = self.state.Flags or {}
			self.state.Flags.in_prison = true
			self.state.Flags.incarcerated = true
		end
		self:showActivityResult(false, msg, {id = opId, name = opName, emoji = result.arrested and "🚔" or "❌"}, result.arrested and "🚔" or "❌", result.arrested)
	else
		self:showActivityResult(false, "Connection error. Try again.", {id = opId, name = opName, emoji = "❌"}, "❌")
	end
	self:updateInfoBar()
	-- CRITICAL FIX: Switch to prison tab if arrested, not crime tab!
	if result and result.arrested then
		self:rebuildTabs()
		self:switchTab("prison")
	else
		self:switchTab("crime") -- Refresh
	end
end

function ActivitiesScreen:getMobState()
	-- CRITICAL FIX #21 & #34: Check both playerState and state for MobState
	if self.playerState and self.playerState.MobState then
		return self.playerState.MobState
	end
	if self.state and self.state.MobState then
		return self.state.MobState
	end
	-- Also check flags to ensure consistency
	local flags = (self.playerState and self.playerState.Flags) or (self.state and self.state.Flags)
	if flags and flags.in_mob then
		-- Return a minimal mob state if we know they're in mob but don't have full state
		return {
			inMob = true,
			familyId = flags.mob_family_id,
			familyName = flags.mob_family_name or "Crime Family",
			familyEmoji = "🔫",
			rankLevel = flags.mob_rank or 1,
			rankName = "Associate",
			rankEmoji = "🔰",
			respect = 0,
			heat = 0,
			loyalty = 50,
		}
	end
	return nil
end

function ActivitiesScreen:checkGamepassOwnership(gamepassKey)
	-- CRITICAL FIX #2: Add pcall protection for remote calls
	local CheckGamepass = getRemote("CheckGamepass")
	if CheckGamepass then
		local success, owns = pcall(function()
			return CheckGamepass:InvokeServer(gamepassKey)
		end)
		if success then
			return owns == true
		end
	end
	return false
end

function ActivitiesScreen:promptGamepassPurchase(gamepassKey, title, description)
	-- Show purchase prompt modal (BitLife style)
	self:showGamepassPrompt(gamepassKey, title, description)
end

function ActivitiesScreen:showGamepassPrompt(gamepassKey, title, description)
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Premium BitLife-style purchase prompt with proper mobile scaling
	-- Matches the quality of AssetsScreen result modal
	-- ═══════════════════════════════════════════════════════════════════════════════
	if self.gamepassPromptOverlay then
		self.gamepassPromptOverlay:Destroy()
	end
	
	-- CRITICAL: Mobile-responsive dimensions
	local modalWidth = IS_TINY_PHONE and 280 or (IS_SMALL_PHONE and 300 or 340)
	local modalHeight = IS_TINY_PHONE and 280 or (IS_SMALL_PHONE and 300 or 340)
	local padX = IS_TINY_PHONE and 12 or (IS_SMALL_PHONE and 16 or 20)
	local padY = IS_TINY_PHONE and 10 or (IS_SMALL_PHONE and 14 or 18)
	local crownSize = IS_TINY_PHONE and 44 or (IS_SMALL_PHONE and 52 or 64)
	local titleSize = textSize(IS_TINY_PHONE and 16 or 20)
	local descSize = textSize(IS_TINY_PHONE and 12 or 14)
	local btnTextSize = textSize(IS_TINY_PHONE and 14 or 16)
	local btnHeight = IS_TINY_PHONE and 40 or (IS_SMALL_PHONE and 44 or 50)
	
	-- Overlay background
	local overlay = Instance.new("Frame")
	overlay.Name = "GamepassPromptOverlay"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = C.Black
	overlay.BackgroundTransparency = 0.35
	overlay.ZIndex = 200
	overlay.Parent = self.screenGui
	self.gamepassPromptOverlay = overlay
	
	-- Click outside to close (BEHIND container)
	local closeArea = Instance.new("TextButton")
	closeArea.Size = UDim2.fromScale(1, 1)
	closeArea.BackgroundTransparency = 1
	closeArea.Text = ""
	closeArea.ZIndex = 200
	closeArea.Parent = overlay
	closeArea.MouseButton1Click:Connect(function()
		overlay:Destroy()
	end)
	
	-- Premium shadow
	local shadowOffset = IS_TINY_PHONE and 6 or 10
	local shadow = Instance.new("Frame")
	shadow.Size = UDim2.new(0, modalWidth + shadowOffset, 0, modalHeight + shadowOffset)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Position = UDim2.new(0.5, shadowOffset/2, 0.5, shadowOffset/2)
	shadow.BackgroundColor3 = C.Black
	shadow.BackgroundTransparency = 0.65
	shadow.ZIndex = 201
	shadow.Parent = overlay
	UI.corner(shadow, IS_TINY_PHONE and 22 or 28)
	
	-- Gold outer shell (premium feel)
	local shell = Instance.new("Frame")
	shell.Size = UDim2.new(0, modalWidth, 0, modalHeight)
	shell.AnchorPoint = Vector2.new(0.5, 0.5)
	shell.Position = UDim2.fromScale(0.5, 0.5)
	shell.BackgroundColor3 = Color3.fromRGB(255, 200, 50) -- Rich gold
	shell.ZIndex = 202
	shell.Parent = overlay
	UI.corner(shell, IS_TINY_PHONE and 20 or 26)
	
	-- Gold stroke for extra premium
	local shellStroke = Instance.new("UIStroke")
	shellStroke.Color = Color3.fromRGB(200, 150, 0)
	shellStroke.Thickness = 2
	shellStroke.Parent = shell
	
	-- White inner card
	local inner = Instance.new("Frame")
	inner.Size = UDim2.new(1, -8, 1, -8)
	inner.Position = UDim2.new(0, 4, 0, 4)
	inner.BackgroundColor3 = C.White
	inner.ZIndex = 203
	inner.Parent = shell
	UI.corner(inner, IS_TINY_PHONE and 18 or 24)
	
	-- Crown icon frame (circular gold bg)
	local crownFrame = Instance.new("Frame")
	crownFrame.Size = UDim2.new(0, crownSize, 0, crownSize)
	crownFrame.AnchorPoint = Vector2.new(0.5, 0)
	crownFrame.Position = UDim2.new(0.5, 0, 0, padY)
	crownFrame.BackgroundColor3 = Color3.fromRGB(255, 240, 180)
	crownFrame.ZIndex = 204
	crownFrame.Parent = inner
	UI.corner(crownFrame, crownSize/2)
	
	local crownLabel = Instance.new("TextLabel")
	crownLabel.Size = UDim2.fromScale(1, 1)
	crownLabel.BackgroundTransparency = 1
	crownLabel.Font = F.Body
	crownLabel.TextSize = IS_TINY_PHONE and 28 or (IS_SMALL_PHONE and 34 or 40)
	crownLabel.Text = "👑"
	crownLabel.ZIndex = 205
	crownLabel.Parent = crownFrame
	
	-- Title (properly positioned below crown)
	local titleY = padY + crownSize + (IS_TINY_PHONE and 8 or 14)
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -padX*2, 0, titleSize + 8)
	titleLabel.Position = UDim2.new(0, padX, 0, titleY)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = F.Title
	titleLabel.TextSize = titleSize
	titleLabel.TextColor3 = C.Gray900
	titleLabel.Text = title
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	titleLabel.ZIndex = 204
	titleLabel.Parent = inner
	
	-- Description (properly spaced below title)
	local descY = titleY + titleSize + (IS_TINY_PHONE and 6 or 12)
	local descLabel = Instance.new("TextLabel")
	descLabel.Size = UDim2.new(1, -padX*2, 0, IS_TINY_PHONE and 40 or 56)
	descLabel.Position = UDim2.new(0, padX, 0, descY)
	descLabel.BackgroundTransparency = 1
	descLabel.Font = F.Body
	descLabel.TextSize = descSize
	descLabel.TextColor3 = C.Gray500
	descLabel.TextWrapped = true
	descLabel.TextYAlignment = Enum.TextYAlignment.Top
	descLabel.Text = description
	descLabel.ZIndex = 204
	descLabel.Parent = inner
	
	-- Buy button (positioned from bottom)
	local btnGap = IS_TINY_PHONE and 8 or 12
	local buyBtn = Instance.new("TextButton")
	buyBtn.Size = UDim2.new(1, -padX*2, 0, btnHeight)
	buyBtn.Position = UDim2.new(0, padX, 1, -(btnHeight*2 + btnGap + padY))
	buyBtn.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
	buyBtn.Font = F.Button
	buyBtn.TextSize = btnTextSize
	buyBtn.TextColor3 = C.Gray900
	buyBtn.Text = "👑 Unlock Now"
	buyBtn.AutoButtonColor = false
	buyBtn.ZIndex = 204
	buyBtn.Parent = inner
	UI.corner(buyBtn, IS_TINY_PHONE and 10 or 14)
	
	-- Hover effect
	buyBtn.MouseEnter:Connect(function()
		UI.tween(buyBtn, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(255, 180, 30) })
	end)
	buyBtn.MouseLeave:Connect(function()
		UI.tween(buyBtn, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(255, 200, 50) })
	end)
	
	buyBtn.MouseButton1Click:Connect(function()
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #521: Use direct client-side MarketplaceService prompt!
		-- This bypasses the server's cooldown and ALWAYS shows the Roblox purchase popup!
		-- ═══════════════════════════════════════════════════════════════════════════════
		local gamepassId = self._GAMEPASS_IDS and self._GAMEPASS_IDS[gamepassKey]
		if gamepassId and self._marketplaceService and self._player then
			pcall(function()
				self._marketplaceService:PromptGamePassPurchase(self._player, gamepassId)
			end)
		else
			-- Fallback to server if direct prompt not available
			local PromptPurchase = getRemote("PromptGamepass")
			if PromptPurchase then
				PromptPurchase:FireServer(gamepassKey, true)
			end
		end
		overlay:Destroy()
	end)
	
	-- Close button (below buy button)
	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(1, -padX*2, 0, btnHeight - 8)
	closeBtn.Position = UDim2.new(0, padX, 1, -(btnHeight - 8 + padY))
	closeBtn.BackgroundColor3 = C.Gray100
	closeBtn.Font = F.Button
	closeBtn.TextSize = textSize(IS_TINY_PHONE and 12 or 14)
	closeBtn.TextColor3 = C.Gray500
	closeBtn.Text = "Maybe Later"
	closeBtn.AutoButtonColor = false
	closeBtn.ZIndex = 204
	closeBtn.Parent = inner
	UI.corner(closeBtn, IS_TINY_PHONE and 8 or 12)
	
	closeBtn.MouseEnter:Connect(function()
		UI.tween(closeBtn, TweenInfo.new(0.12), { BackgroundColor3 = C.Gray200 })
	end)
	closeBtn.MouseLeave:Connect(function()
		UI.tween(closeBtn, TweenInfo.new(0.12), { BackgroundColor3 = C.Gray100 })
	end)
	
	closeBtn.MouseButton1Click:Connect(function()
		overlay:Destroy()
	end)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- POLITICS TAB - Political Career Path activities
-- ═══════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populatePolitics()
	self:updateInfoBar()
	
	local flags = self.playerState and self.playerState.Flags or {}
	local jobName = self.playerState and self.playerState.CurrentJob and self.playerState.CurrentJob.name or "Politician"
	local progress = self:getStoryPathProgress("political")
	
	local titleText = "🏛️ " .. jobName
	local subtitleText = "Political Influence: " .. tostring(progress)
	if flags.is_president then
		local approval = type(flags.president_approval) == "number" and flags.president_approval or 50
		local term = type(flags.president_term) == "number" and flags.president_term or 1
		subtitleText = "Term " .. term .. " | Approval: " .. approval .. "% | Influence: " .. tostring(progress)
	elseif flags.president_eligible and not flags.president_election_won then
		subtitleText = "🗳️ Eligible to run for President! | Influence: " .. tostring(progress)
	elseif flags.former_president then
		subtitleText = "Former President | Influence: " .. tostring(progress)
	end
	
	local headerCard = Instance.new("Frame")
	headerCard.Size = UDim2.new(1, 0, 0, 64)
	headerCard.BackgroundColor3 = Color3.fromRGB(30, 58, 138)
	headerCard.LayoutOrder = -1
	headerCard.ZIndex = 82
	headerCard.Parent = self.contentScroll
	UI.corner(headerCard, 14)
	
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -20, 0, 28)
	titleLabel.Position = UDim2.new(0, 10, 0, 6)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 17
	titleLabel.TextColor3 = Color3.new(1, 1, 1)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Text = titleText
	titleLabel.ZIndex = 83
	titleLabel.Parent = headerCard
	
	local subtitleLabel = Instance.new("TextLabel")
	subtitleLabel.Size = UDim2.new(1, -20, 0, 22)
	subtitleLabel.Position = UDim2.new(0, 10, 0, 34)
	subtitleLabel.BackgroundTransparency = 1
	subtitleLabel.Font = Enum.Font.Gotham
	subtitleLabel.TextSize = 13
	subtitleLabel.TextColor3 = Color3.fromRGB(191, 219, 254)
	subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	subtitleLabel.Text = subtitleText
	subtitleLabel.ZIndex = 83
	subtitleLabel.Parent = headerCard
	
	self:createPathActivitiesSection("political", 0)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- MISCHIEF TAB - Age-appropriate troublemaking!
-- ═══════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateMischief()
	self:updateInfoBar()
	
	local age = self:getAge()
	
	-- Determine which mischief activities based on age
	local activities = {}
	local headerText
	local headerColor
	local warningText
	
	if age < 5 then
		-- Baby/Toddler mischief
		for _, item in ipairs(BabyMischief) do
			if age >= (item.minAge or 0) and age <= (item.maxAge or 99) then
				table.insert(activities, item)
			end
		end
		headerText = "😈 Baby Mischief"
		headerColor = C.Red
		warningText = "Be a little troublemaker! These are normal baby things... mostly."
	elseif age < 13 then
		-- Child mischief
		for _, item in ipairs(ChildMischief) do
			if age >= (item.minAge or 0) and age <= (item.maxAge or 99) then
				table.insert(activities, item)
			end
		end
		headerText = "😈 Kid Trouble"
		headerColor = C.Red
		warningText = "Being a kid means getting into trouble sometimes. Just don't get caught!"
	else
		-- Teen mischief
		for _, item in ipairs(TeenMischief) do
			if age >= (item.minAge or 0) and age <= (item.maxAge or 99) then
				table.insert(activities, item)
			end
		end
		headerText = "😈 Teen Rebellion"
		headerColor = C.Red
		warningText = "Being a teenager is about pushing limits. Some of these could get you in real trouble!"
	end

	-- Warning/Info card
	local warningCard = Instance.new("Frame")
	warningCard.Size = UDim2.new(1, 0, 0, 70)
	warningCard.BackgroundColor3 = C.RedPale
	warningCard.LayoutOrder = 0
	warningCard.ZIndex = 82
	warningCard.Parent = self.contentScroll
	UI.corner(warningCard, 16)
	UI.stroke(warningCard, 1, 0.7, C.Red)

	local warnIcon = Instance.new("TextLabel")
	warnIcon.Size = UDim2.new(0, 44, 0, 44)
	warnIcon.Position = UDim2.new(0, 12, 0.5, -22)
	warnIcon.BackgroundTransparency = 1
	warnIcon.Font = Enum.Font.GothamBold
	warnIcon.TextSize = 32
	if age < 5 then
		warnIcon.Text = "👶"
	elseif age < 13 then
		warnIcon.Text = "🧒"
	else
		warnIcon.Text = "😈"
	end
	warnIcon.ZIndex = 83
	warnIcon.Parent = warningCard

	local warnText = Instance.new("TextLabel")
	warnText.Size = UDim2.new(1, -75, 1, -16)
	warnText.Position = UDim2.new(0, 65, 0, 8)
	warnText.BackgroundTransparency = 1
	warnText.Font = F.Body
	warnText.TextSize = 13
	warnText.TextColor3 = C.RedDark
	warnText.TextXAlignment = Enum.TextXAlignment.Left
	warnText.TextWrapped = true
	warnText.Text = warningText
	warnText.ZIndex = 83
	warnText.Parent = warningCard

	-- Mischief section
	local section = Instance.new("Frame")
	section.Name = "MischiefSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)

	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section

	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 140, 0, 32)
	badge.BackgroundColor3 = headerColor
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)

	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button
	badgeLabel.TextSize = 14
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = headerText
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge

	local countLabel = Instance.new("TextLabel")
	countLabel.Size = UDim2.new(0, 80, 1, 0)
	countLabel.Position = UDim2.new(0, 150, 0, 0)
	countLabel.BackgroundTransparency = 1
	countLabel.Font = F.Medium
	countLabel.TextSize = 13
	countLabel.TextColor3 = C.Gray400
	countLabel.TextXAlignment = Enum.TextXAlignment.Left
	countLabel.Text = #activities .. " options"
	countLabel.ZIndex = 84
	countLabel.Parent = header

	-- Create cards for each mischief activity
	for i, item in ipairs(activities) do
		self:createMischiefCard(section, item, i)
	end
end

-- Create a mischief activity card
function ActivitiesScreen:createMischiefCard(parent, item, index)
	local age = self:getAge()
	local card = Instance.new("Frame")
	card.Name = "MischiefCard_" .. item.id
	card.Size = UDim2.new(1, 0, 0, 65)
	card.BackgroundColor3 = C.White
	card.LayoutOrder = index
	card.ZIndex = 84
	card.Parent = parent
	UI.corner(card, 14)
	UI.stroke(card, 1, 0.85, C.Gray200)

	-- Emoji icon
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 48, 0, 48)
	iconFrame.Position = UDim2.new(0, 8, 0.5, -24)
	iconFrame.BackgroundColor3 = C.RedPale
	iconFrame.ZIndex = 85
	iconFrame.Parent = card
	UI.corner(iconFrame, 12)

	-- CRITICAL UI FIX: Responsive text sizes for crime cards
	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.fromScale(1, 1)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.TextSize = IS_TINY_PHONE and 20 or (IS_SMALL_PHONE and 22 or 26)
	iconLabel.Text = item.emoji
	iconLabel.ZIndex = 86
	iconLabel.Parent = iconFrame

	-- Name - CRITICAL UI FIX: Bigger, responsive text
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, IS_TINY_PHONE and -100 or -130, 0, IS_TINY_PHONE and 20 or 22)
	nameLabel.Position = UDim2.new(0, IS_TINY_PHONE and 55 or 65, 0, IS_TINY_PHONE and 8 or 10)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = F.Medium or Enum.Font.GothamMedium
	nameLabel.TextSize = IS_TINY_PHONE and 14 or (IS_SMALL_PHONE and 15 or 17)
	nameLabel.TextColor3 = C.Gray900
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Text = item.name
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.ZIndex = 85
	nameLabel.Parent = card

	-- Effect - CRITICAL UI FIX: Bigger, responsive text
	local effectLabel = Instance.new("TextLabel")
	effectLabel.Size = UDim2.new(1, IS_TINY_PHONE and -100 or -130, 0, IS_TINY_PHONE and 16 or 18)
	effectLabel.Position = UDim2.new(0, IS_TINY_PHONE and 55 or 65, 0, IS_TINY_PHONE and 28 or 34)
	effectLabel.BackgroundTransparency = 1
	effectLabel.Font = F.Body
	effectLabel.TextSize = IS_TINY_PHONE and 12 or (IS_SMALL_PHONE and 13 or 14)
	effectLabel.TextColor3 = C.Gray500
	effectLabel.TextXAlignment = Enum.TextXAlignment.Left
	effectLabel.Text = item.effect or ""
	effectLabel.TextTruncate = Enum.TextTruncate.AtEnd
	effectLabel.ZIndex = 85
	effectLabel.Parent = card

	-- Risk indicator if present - CRITICAL UI FIX: Responsive sizing
	if item.risk and item.risk > 0 then
		local riskLabel = Instance.new("TextLabel")
		riskLabel.Size = UDim2.new(0, IS_TINY_PHONE and 42 or 50, 0, IS_TINY_PHONE and 18 or 20)
		riskLabel.AnchorPoint = Vector2.new(1, 0.5)
		riskLabel.Position = UDim2.new(1, IS_TINY_PHONE and -50 or -60, 0.5, 0)
		riskLabel.BackgroundColor3 = C.RedPale
		riskLabel.Font = F.Medium
		riskLabel.TextSize = IS_TINY_PHONE and 10 or 11
		riskLabel.TextColor3 = C.RedDark
		riskLabel.Text = "⚠️" .. item.risk .. "%"
		riskLabel.ZIndex = 85
		riskLabel.Parent = card
		UI.pill(riskLabel)
	end

	-- Do button - CRITICAL UI FIX: Responsive sizing
	local doBtn = Instance.new("TextButton")
	doBtn.Size = UDim2.new(0, IS_TINY_PHONE and 44 or 50, 0, IS_TINY_PHONE and 32 or 36)
	doBtn.AnchorPoint = Vector2.new(1, 0.5)
	doBtn.Position = UDim2.new(1, IS_TINY_PHONE and -4 or -8, 0.5, 0)
	doBtn.BackgroundColor3 = C.Red
	doBtn.Font = F.Button
	doBtn.TextSize = IS_TINY_PHONE and 11 or 13
	doBtn.TextColor3 = C.White
	doBtn.Text = "Do It!"
	doBtn.AutoButtonColor = false
	doBtn.ZIndex = 86
	doBtn.Parent = card
	UI.corner(doBtn, IS_TINY_PHONE and 8 or 10)

	doBtn.MouseEnter:Connect(function()
		UI.tween(doBtn, TweenInfo.new(0.1), { BackgroundColor3 = C.RedDark or C.Red })
	end)
	doBtn.MouseLeave:Connect(function()
		UI.tween(doBtn, TweenInfo.new(0.1), { BackgroundColor3 = C.Red })
	end)

	doBtn.MouseButton1Click:Connect(function()
		-- CRITICAL FIX: Log action when mischief button is clicked
		logAction("MISCHIEF_BTN_CLICK", item.id, item.name, "Trouble time!")
		self:doMischief(item)
	end)
end

-- Execute mischief activity
function ActivitiesScreen:doMischief(item)
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: CLIENT-SIDE RATE LIMITING FOR MISCHIEF
	-- User bug: "THERES STILL MANY EVENTS LIKE MICHEIF ETC U CAN SPAM"
	-- Prevent rapid clicking - mischief has even stricter limits
	-- ═══════════════════════════════════════════════════════════════════════════════
	local currentTime = tick()
	self._mischiefRateLimits = self._mischiefRateLimits or {
		lastMischiefTime = 0,
		lastMischiefId = nil,
	}
	
	-- Minimum 1 second between ANY mischief
	local MIN_MISCHIEF_INTERVAL = 1.0
	local timeSinceLastMischief = currentTime - (self._mischiefRateLimits.lastMischiefTime or 0)
	if timeSinceLastMischief < MIN_MISCHIEF_INTERVAL then
		log("Rate limited - mischief clicking too fast")
		self:showQuickToast("Slow down, troublemaker! Wait a moment before causing more chaos.", 0.5)
		return
	end

	-- Minimum 2 seconds between SAME mischief
	local MIN_SAME_MISCHIEF_INTERVAL = 2.0
	if self._mischiefRateLimits.lastMischiefId == item.id and timeSinceLastMischief < MIN_SAME_MISCHIEF_INTERVAL then
		log("Rate limited - same mischief clicked too soon")
		self:showQuickToast("Wait a moment before trying the same mischief again!", 0.5)
		return
	end
	
	-- Update rate limit state
	self._mischiefRateLimits.lastMischiefTime = currentTime
	self._mischiefRateLimits.lastMischiefId = item.id
	
	-- CRITICAL FIX: Enhanced action logging for debugging
	logAction("MISCHIEF", item.id, item.name, string.format("Age: %d", self:getAge()))
	
	log("Doing mischief:", item.id, item.name)
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Use event card system for mischief activities!
	-- User request: "have trouble do cardresult popups too and can get u introuble"
	-- Show proper BitLife-style event cards with choices and consequences!
	-- CRITICAL FIX: Check if FULL_EVENT_ACTIVITIES exists (defined later in file)
	-- ═══════════════════════════════════════════════════════════════════════════════
	if FULL_EVENT_ACTIVITIES and FULL_EVENT_ACTIVITIES[item.id] and self.onShowEventCard then
		-- Use the full event card system for this mischief activity
		self:showMischiefEventCard(item)
		return
	end
	
	-- Fallback: Use DoActivity remote for mischief (server handles it)
	-- CRITICAL FIX: Add pcall protection for robust error handling
	if DoActivity then
		local success, result = pcall(function()
			return DoActivity:InvokeServer(item.id)
		end)
		if success and result then
			if result.success then
				-- CRITICAL FIX: Use proper BitLife-style mischief result card
				self:showActivityResult(true, result.message or ("You " .. string.lower(item.name) .. "!"), item, item.emoji)
			else
				self:showActivityResult(false, result.message or "That didn't work out...", item, "😅")
			end
		elseif not success then
			-- Server error - use fallback message
			local messages = {
				cry_loudly = "You cry SO LOUD! Everyone comes running!",
				throw_food = "SPLAT! Food goes everywhere! Mom is NOT happy.",
				break_toy = "Oops! The toy is in pieces now...",
				draw_walls = "Your artistic masterpiece covers the whole wall!",
				refuse_nap = "NO NAP! You're cranky but victorious!",
				tantrum = "You SCREAM and kick! Maximum drama!",
				bite_sibling = "CHOMP! Your sibling runs away crying!",
				hide_mom_keys = "The keys are hidden REALLY well. Mom searches for an hour!",
				skip_chores = "You sneak away from chores. Hope no one notices!",
				prank_sibling = "GOTCHA! Your sibling falls for it!",
				sneak_candy = "You grab candy when no one's looking. Sweet success!",
				stay_up_late = "You watch TV under the covers until midnight!",
				cheat_test = "You peek at your neighbor's paper...",
				talk_back = "You give your parents some ATTITUDE!",
				blame_sibling = "It wasn't ME, it was THEM!",
				fake_sick = "Cough cough... you're suddenly 'too sick' for school!",
				toilet_paper_house = "The neighbor's house is now decorated in TP!",
				ring_doorbell_run = "DING DONG... and you're GONE!",
				sneak_out = "You climb out the window into the night!",
				skip_class = "You ditch class and hang out instead!",
				party_crash = "You show up uninvited but act like you belong!",
				fake_id = "You get a fake ID... hope it works!",
				vandalize = "You leave your mark on something...",
				bully = "You pick on someone smaller...",
				steal_parents_car = "You take the car for a joyride!",
				break_curfew = "It's way past curfew and you're still out!",
			-- TOS-COMPLIANT: Replaced with safe alternatives
			prank_call = "You make some prank calls... hilarious!",
			pull_fire_alarm = "You pulled the fire alarm... chaos ensues!",
			food_fight = "Food is flying everywhere!",
			hack_school_wifi = "You're in the system... elite hacker moves!",
			}
			
			local msg = messages[item.id] or ("You " .. string.lower(item.name) .. "!")
			self:showActivityResult(true, msg, item, item.emoji)
		end
	else
		logWarn("DoActivity remote not found!")
		self:showActivityResult(false, "Something went wrong!", item, "❌")
	end
	
	-- Update UI
	self:updateInfoBar()
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- MISCHIEF EVENT CARD - Shows choices with potential consequences (fights/trouble)
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:showMischiefEventCard(item)
	if not self.onShowEventCard then
		self:showActivityResult(true, "You did some mischief!", item, item.emoji)
		return
	end
	
	local templates = ActivityEventTemplates and ActivityEventTemplates[item.id]
	local template = templates and templates[math.random(#templates)]
	
	if not template then
		-- Fallback - create generic mischief event
		template = {
			title = item.emoji .. " " .. item.name,
			emoji = item.emoji,
			texts = { "Time to cause some trouble!" },
			choices = {
				{ text = "😈 Do it!", feed = "Mischief managed!" },
				{ text = "🙅 Back out", feed = "Maybe not today." },
			},
		}
	end
	
	-- Pick random text
	local eventText = template.texts[math.random(#template.texts)]
	
	-- Create the event card
	local eventCard = {
		id = "mischief_" .. item.id .. "_" .. math.random(10000),
		title = template.title,
		emoji = template.emoji,
		text = eventText,
		question = template.question or "What do you do?",
		choices = template.choices,
		category = "mischief",
	}
	
	-- Show the event card
	self.onShowEventCard(eventCard, function(choiceIndex, choiceData)
		log("Mischief choice made:", choiceIndex)
		
		local feedText = choiceData and choiceData.feed or "You caused some trouble!"
		local gotInTrouble = false
		local gotInFight = false
		
		-- Check for trouble consequences
		if choiceData and choiceData.triggersTrouble then
			local troubleChance = choiceData.troubleChance or 30
			local roll = math.random(100)
			if roll <= troubleChance then
				gotInTrouble = true
				feedText = feedText .. " 🚨 You got CAUGHT!"
			end
		end
		
		-- Check for fight consequences  
		if choiceData and choiceData.triggersFight then
			local fightChance = choiceData.fightChance or 20
			local roll = math.random(100)
			if roll <= fightChance then
				gotInFight = true
				feedText = feedText .. " 👊 Someone wanted to fight!"
			end
		end
		
		-- Show result based on consequences
		if gotInFight then
			-- Trigger a fight!
			self:showActivityResult(false, feedText, item, "👊")
			-- Could trigger combat minigame here if desired
		elseif gotInTrouble then
			self:showActivityResult(false, feedText, item, "🚨")
		else
			self:showActivityResult(true, feedText, item, item.emoji)
		end
		
		-- Call server to process mischief
		if DoActivity then
			pcall(function()
				DoActivity:InvokeServer(item.id, {
					gotCaught = gotInTrouble,
					gotInFight = gotInFight,
					choiceId = choiceData and choiceData.text or nil,
				})
			end)
		end
		
		self:updateInfoBar()
	end)
end

function ActivitiesScreen:populatePrison()
	log("=== POPULATING PRISON VIEW ===")
	self:updateInfoBar()

	local jailYears = self:getJailYearsLeft()
	log("Jail years remaining:", jailYears)

	-- Prison status header
	local headerCard = Instance.new("Frame")
	headerCard.Size = UDim2.new(1, 0, 0, 95)
	headerCard.BackgroundColor3 = C.Gray800
	headerCard.LayoutOrder = 0
	headerCard.ZIndex = 82
	headerCard.Parent = self.contentScroll
	UI.corner(headerCard, 18)

	-- Prison emoji icon
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 55, 0, 55)
	iconFrame.Position = UDim2.new(0, 16, 0.5, -27.5)
	iconFrame.BackgroundColor3 = C.Gray700
	iconFrame.ZIndex = 83
	iconFrame.Parent = headerCard
	UI.corner(iconFrame, 12)

	local headerIcon = Instance.new("TextLabel")
	headerIcon.Size = UDim2.fromScale(1, 1)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Font = F.Body
	headerIcon.TextSize = 32
	headerIcon.Text = "⛓️"
	headerIcon.TextColor3 = C.White
	headerIcon.ZIndex = 84
	headerIcon.Parent = iconFrame

	local headerText = Instance.new("TextLabel")
	headerText.Size = UDim2.new(1, -85, 0, 26)
	headerText.Position = UDim2.new(0, 80, 0, 14)
	headerText.BackgroundTransparency = 1
	headerText.Font = F.Title
	headerText.TextSize = 20
	headerText.TextColor3 = C.White
	headerText.TextXAlignment = Enum.TextXAlignment.Left
	headerText.Text = "You're in Prison"
	headerText.ZIndex = 83
	headerText.Parent = headerCard

	-- Sentence badge
	local sentenceBadge = Instance.new("Frame")
	sentenceBadge.Size = UDim2.new(0, 120, 0, 26)
	sentenceBadge.Position = UDim2.new(0, 80, 0, 42)
	sentenceBadge.BackgroundColor3 = C.RedPale
	sentenceBadge.ZIndex = 83
	sentenceBadge.Parent = headerCard
	UI.pill(sentenceBadge)

	local sentenceText = Instance.new("TextLabel")
	sentenceText.Size = UDim2.fromScale(1, 1)
	sentenceText.BackgroundTransparency = 1
	sentenceText.Font = F.Medium
	sentenceText.TextSize = 12
	sentenceText.TextColor3 = C.RedDark
	-- MINOR BUG FIX #15: Use integer display with proper singular/plural
	local yearText = jailYears == 1 and "year" or "years"
	sentenceText.Text = jailYears > 0 and string.format("%d %s left", jailYears, yearText) or "Sentence pending"
	sentenceText.ZIndex = 84
	sentenceText.Parent = sentenceBadge

	local subText = "Choose your actions wisely..."
	local subColor = C.Gray400
	local fl = self:getFlags()
	if fl.awaiting_trial and not fl.serving_sentence then
		if fl.court_date_scheduled then
			subText = string.format("Court date scheduled — age %s", tostring(fl.court_date_age or "?"))
			subColor = Color3.fromRGB(59, 130, 246)
		else
			subText = "Awaiting trial — request a court date or post bail"
			subColor = Color3.fromRGB(234, 179, 8)
		end
	end

	local headerSub = Instance.new("TextLabel")
	headerSub.Size = UDim2.new(1, -85, 0, 20)
	headerSub.Position = UDim2.new(0, 80, 0, 70)
	headerSub.BackgroundTransparency = 1
	headerSub.Font = F.Body
	headerSub.TextSize = 13
	headerSub.TextColor3 = subColor
	headerSub.TextXAlignment = Enum.TextXAlignment.Left
	headerSub.Text = subText
	headerSub.ZIndex = 83
	headerSub.Parent = headerCard

	-- Prison section
	local section = Instance.new("Frame")
	section.Name = "PrisonSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)

	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section

	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 130, 0, 32)
	badge.BackgroundColor3 = C.Gray600
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)

	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button
	badgeLabel.TextSize = 14
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = "Prison Actions"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge

	local flags = self:getFlags()
	local isAwaitingTrial = flags.awaiting_trial == true
	local isServingSentence = flags.serving_sentence == true or flags.convicted_this_case == true
	local courtScheduled = flags.court_date_scheduled == true

	local filteredIndex = 0
	for _, item in ipairs(PrisonActivities) do
		local show = true
		if item.requiresAwaitingTrial and not isAwaitingTrial then
			show = false
		end
		if item.requiresServingSentence and not isServingSentence then
			show = false
		end
		if item.id == "prison_court" and courtScheduled then
			show = false
		end
		if show then
			filteredIndex = filteredIndex + 1
			self:createPrisonCard(section, item, filteredIndex)
		end
	end
end

function ActivitiesScreen:createActivityCard(parent, item, order, accentColor, paleColor)
	local age = self:getAge()
	local money = self:getMoney()
	local flags = self:getFlags()
	local cost = item.cost or 0
	local accentDark = accentColor:Lerp(C.Black, 0.2)
	
	-- CRITICAL FIX: Check for activity-specific flags like requiresFlag and maxAge
	local meetsFlag = true
	if item.requiresFlag then
		if item.requiresFlag == "has_land_vehicle" then
			-- CRITICAL FIX: "has_land_vehicle" means the player must own an actual car/motorcycle,
			-- NOT a yacht or private jet. This prevents car upgrades/wash/customize showing for jets.
			local assets = (self.playerState and self.playerState.Assets) or {}
			local hasLandVehicle = false
			local NON_CAR_IDS = { jet = true, yacht = true, boat = true, helicopter = true }
			if assets.Vehicles then
				for _, v in ipairs(assets.Vehicles) do
					local vid = type(v) == "table" and v.id or v
					if not NON_CAR_IDS[vid] then
						hasLandVehicle = true
						break
					end
				end
			end
			meetsFlag = hasLandVehicle
		else
			meetsFlag = flags[item.requiresFlag] == true
		end
	end
	local meetsMaxAge = true
	if item.maxAge then
		meetsMaxAge = age <= item.maxAge
	end
	
	-- CRITICAL FIX: Default minAge to 0 if not specified to prevent nil comparison error
	local canDo = age >= (item.minAge or 0) and money >= cost and not self:isInJail() and meetsFlag and meetsMaxAge

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL REVAMP: Premium Card with Shell Structure (like LifeClient popup)
	-- Container -> Shadow -> Shell -> Inner Card
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Container (holds everything)
	local container = Instance.new("Frame")
	container.Name = item.id .. "_Container"
	container.Size = UDim2.new(1, 0, 0, 95)
	container.BackgroundTransparency = 1
	container.LayoutOrder = order
	container.ZIndex = 82
	container.Parent = parent
	
	-- Shadow layer (premium depth)
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Size = UDim2.new(1, 4, 1, 4)
	shadow.Position = UDim2.new(0, 2, 0, 2)
	shadow.BackgroundColor3 = C.Black
	shadow.BackgroundTransparency = canDo and 0.92 or 0.96
	shadow.ZIndex = 82
	shadow.Parent = container
	UI.corner(shadow, 18)
	
	-- Colored shell (accent border)
	local shell = Instance.new("Frame")
	shell.Name = "Shell"
	shell.Size = UDim2.new(1, 0, 1, 0)
	shell.BackgroundColor3 = canDo and accentColor or C.Gray300
	shell.ZIndex = 83
	shell.Parent = container
	UI.corner(shell, 16)
	
	-- Inner white card
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Size = UDim2.new(1, -6, 1, -6)
	card.Position = UDim2.new(0, 3, 0, 3)
	card.BackgroundColor3 = C.White
	card.ZIndex = 84
	card.Parent = shell
	UI.corner(card, 14)
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PREMIUM HOVER & PRESS EFFECTS
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	if canDo then
		-- CRITICAL FIX: Reduced width to not cover the action button on the right
		local pressArea = Instance.new("TextButton")
		pressArea.Name = "PressArea"
		pressArea.Size = UDim2.new(1, -95, 1, 0)  -- Leave 95px for button
		pressArea.BackgroundTransparency = 1
		pressArea.Text = ""
		pressArea.ZIndex = 90
		pressArea.Parent = container
		
		local isHovering = false
		local isPressed = false
		
		pressArea.MouseEnter:Connect(function()
			if isPressed then return end
			isHovering = true
			-- Premium hover: lift and brighten - use dark mode colors if enabled
			local hoverColor = self.isDarkMode and paleColor:Lerp(Color3.fromRGB(55, 65, 81), 0.7) or paleColor:Lerp(C.White, 0.85)
			UI.tween(container, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
				Size = UDim2.new(1, 0, 0, 99)
			})
			UI.tween(shell, TweenInfo.new(0.12), { BackgroundColor3 = accentDark })
			UI.tween(shadow, TweenInfo.new(0.12), {
				BackgroundTransparency = 0.85,
				Position = UDim2.new(0, 3, 0, 4)
			})
			UI.tween(card, TweenInfo.new(0.12), { BackgroundColor3 = hoverColor })
		end)
		
		pressArea.MouseLeave:Connect(function()
			isHovering = false
			isPressed = false
			-- Return to normal - use dark mode color if enabled
			local cardBgColor = self.isDarkMode and Color3.fromRGB(45, 55, 72) or C.White
			UI.tween(container, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
				Size = UDim2.new(1, 0, 0, 95)
			})
			UI.tween(shell, TweenInfo.new(0.12), { BackgroundColor3 = accentColor })
			UI.tween(shadow, TweenInfo.new(0.12), {
				BackgroundTransparency = 0.92,
				Position = UDim2.new(0, 2, 0, 2)
			})
			UI.tween(card, TweenInfo.new(0.12), { BackgroundColor3 = cardBgColor })
		end)
		
		pressArea.MouseButton1Down:Connect(function()
			isPressed = true
			-- Press down effect
			UI.tween(container, TweenInfo.new(0.08), {
				Size = UDim2.new(1, 0, 0, 91)
			})
			UI.tween(shell, TweenInfo.new(0.08), { BackgroundColor3 = accentDark:Lerp(C.Black, 0.1) })
		end)
		
		pressArea.MouseButton1Up:Connect(function()
			isPressed = false
			if isHovering then
				UI.tween(container, TweenInfo.new(0.1), {
					Size = UDim2.new(1, 0, 0, 99)
				})
				UI.tween(shell, TweenInfo.new(0.1), { BackgroundColor3 = accentDark })
			end
		end)
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ICON (with gradient and ring)
	-- ═══════════════════════════════════════════════════════════════════════════════

	-- Icon ring
	local iconRing = Instance.new("Frame")
	iconRing.Size = UDim2.new(0, 62, 0, 62)
	iconRing.Position = UDim2.new(0, 10, 0.5, -31)
	iconRing.BackgroundColor3 = canDo and accentColor or C.Gray400
	iconRing.ZIndex = 85
	iconRing.Parent = card
	UI.corner(iconRing, 16)
	
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(1, -6, 1, -6)
	iconFrame.Position = UDim2.new(0, 3, 0, 3)
	iconFrame.BackgroundColor3 = canDo and paleColor or C.Gray200
	iconFrame.ZIndex = 86
	iconFrame.Parent = iconRing
	UI.corner(iconFrame, 14)
	
	-- Gradient for premium look
	if canDo then
		local iconGrad = Instance.new("UIGradient")
		iconGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, paleColor:Lerp(C.White, 0.3)),
		})
		iconGrad.Rotation = 135
		iconGrad.Parent = iconFrame
	end

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.fromScale(1, 1)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Font = F.Body
	iconLabel.TextSize = IS_TINY_PHONE and 24 or (IS_SMALL_PHONE and 26 or 30)
	iconLabel.TextColor3 = canDo and accentColor or C.Gray500
	iconLabel.TextTransparency = canDo and 0 or 0.3
	iconLabel.Text = item.emoji
	iconLabel.ZIndex = 87
	iconLabel.Parent = iconFrame

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- TITLE & DETAILS - CRITICAL UI FIX: Responsive text sizes for mobile
	-- ═══════════════════════════════════════════════════════════════════════════════

	-- Title (CRITICAL FIX: Responsive sizing + truncation)
	local titleTextSize = IS_TINY_PHONE and 14 or (IS_SMALL_PHONE and 15 or 17)
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(0.5, IS_TINY_PHONE and -70 or -90, 0, IS_TINY_PHONE and 20 or 24)
	titleLabel.Position = UDim2.new(0, IS_TINY_PHONE and 70 or 84, 0, IS_TINY_PHONE and 6 or 8)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = F.Title
	titleLabel.TextSize = titleTextSize
	titleLabel.TextColor3 = canDo and C.Gray900 or C.Gray500
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	titleLabel.Text = item.name
	titleLabel.ZIndex = 85
	titleLabel.Parent = card

	-- Effect badge (CRITICAL FIX: Dynamic width + responsive)
	local effectText = item.effect or ""
	local displayEffect = effectText
	if cost > 0 then
		displayEffect = effectText .. " 💵$" .. cost
	end
	
	local effectTextSize = IS_TINY_PHONE and 11 or (IS_SMALL_PHONE and 12 or 13)
	local effectBadge = Instance.new("Frame")
	effectBadge.Size = UDim2.new(0, math.min(IS_TINY_PHONE and 150 or 180, #displayEffect * (IS_TINY_PHONE and 6 or 7) + 16), 0, IS_TINY_PHONE and 20 or 24)
	effectBadge.Position = UDim2.new(0, IS_TINY_PHONE and 70 or 84, 0, IS_TINY_PHONE and 28 or 34)
	effectBadge.BackgroundColor3 = canDo and (cost > 0 and C.AmberPale or C.GreenPale) or C.Gray100
	effectBadge.ZIndex = 85
	effectBadge.Parent = card
	UI.pill(effectBadge)

	local effectLabel = Instance.new("TextLabel")
	effectLabel.Size = UDim2.fromScale(1, 1)
	effectLabel.BackgroundTransparency = 1
	effectLabel.Font = F.Medium
	effectLabel.TextSize = effectTextSize
	effectLabel.TextColor3 = canDo and (cost > 0 and C.AmberDark or C.GreenDark) or C.Gray500
	effectLabel.TextTruncate = Enum.TextTruncate.AtEnd
	effectLabel.Text = displayEffect
	effectLabel.ZIndex = 86
	effectLabel.Parent = effectBadge

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #LOCK-TEXT-1: Show lock reason INSTEAD of minigame badge when locked!
	-- User bug: "IT DOSENT EVEN SAY I NEED TO GO TO COLLEGE"
	-- When locked, replace minigame badge with the lock reason text
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isLockedDueToFlag = not meetsFlag and item.requiresFlag
	
	if isLockedDueToFlag and item.lockedText then
		-- Show locked reason text instead of minigame badge
		local lockBadge = Instance.new("Frame")
		lockBadge.Size = UDim2.new(0, IS_TINY_PHONE and 180 or 220, 0, IS_TINY_PHONE and 20 or 24)
		lockBadge.Position = UDim2.new(0, IS_TINY_PHONE and 70 or 84, 0, IS_TINY_PHONE and 52 or 62)
		lockBadge.BackgroundColor3 = C.RedPale or Color3.fromRGB(254, 226, 226)
		lockBadge.ZIndex = 85
		lockBadge.Parent = card
		UI.pill(lockBadge)
		
		local lockLabel = Instance.new("TextLabel")
		lockLabel.Size = UDim2.fromScale(1, 1)
		lockLabel.BackgroundTransparency = 1
		lockLabel.Font = F.Medium
		lockLabel.TextSize = IS_TINY_PHONE and 10 or (IS_SMALL_PHONE and 11 or 12)
		lockLabel.TextColor3 = C.Red or Color3.fromRGB(220, 38, 38)
		lockLabel.TextTruncate = Enum.TextTruncate.AtEnd
		lockLabel.Text = item.lockedText
		lockLabel.ZIndex = 86
		lockLabel.Parent = lockBadge
	elseif item.hasMinigame then
		-- Minigame badge (more visible) - CRITICAL UI FIX: Responsive sizing
		local miniBadge = Instance.new("Frame")
		miniBadge.Size = UDim2.new(0, IS_TINY_PHONE and 65 or 75, 0, IS_TINY_PHONE and 18 or 20)
		miniBadge.Position = UDim2.new(0, IS_TINY_PHONE and 70 or 84, 0, IS_TINY_PHONE and 52 or 64)
		miniBadge.BackgroundColor3 = canDo and C.PurplePale or C.Gray100
		miniBadge.ZIndex = 85
		miniBadge.Parent = card
		UI.pill(miniBadge)
		
		local miniLabel = Instance.new("TextLabel")
		miniLabel.Size = UDim2.fromScale(1, 1)
		miniLabel.BackgroundTransparency = 1
		miniLabel.Font = F.Button
		miniLabel.TextSize = IS_TINY_PHONE and 9 or (IS_SMALL_PHONE and 10 or 11)
		miniLabel.TextColor3 = canDo and C.Purple or C.Gray500
		miniLabel.Text = "🎮 Minigame"
		miniLabel.ZIndex = 86
		miniLabel.Parent = miniBadge
	end

	-- Effectiveness indicator
	if canDo then
		local effectEmoji, effectColor = self:getEffectivenessIndicator(item.id)
		if effectEmoji and effectColor then
			local effectIndicator = Instance.new("Frame")
			effectIndicator.Size = UDim2.new(0, 30, 0, 30)
			effectIndicator.Position = UDim2.new(1, -100, 0, 8)
			effectIndicator.BackgroundColor3 = effectColor:Lerp(C.White, 0.7)
			effectIndicator.ZIndex = 85
			effectIndicator.Parent = card
			UI.corner(effectIndicator, 15)

			local effectLbl = Instance.new("TextLabel")
			effectLbl.Size = UDim2.fromScale(1, 1)
			effectLbl.BackgroundTransparency = 1
			effectLbl.Font = F.Body
			effectLbl.TextSize = 15
			effectLbl.TextColor3 = effectColor
			effectLbl.Text = effectEmoji
			effectLbl.ZIndex = 86
			effectLbl.Parent = effectIndicator
		end
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ACTION BUTTON (premium with shadow)
	-- ═══════════════════════════════════════════════════════════════════════════════

	-- Button shadow (CRITICAL FIX: Must be SIBLING of button, not child, so emoji shows properly)
	local btnShadow
	if canDo then
		btnShadow = Instance.new("Frame")
		btnShadow.Name = "ActionBtnShadow"
		btnShadow.Size = UDim2.new(0, 79, 0, 54)
		btnShadow.AnchorPoint = Vector2.new(1, 0.5)
		btnShadow.Position = UDim2.new(1, -6, 0.5, 2)
		btnShadow.BackgroundColor3 = accentDark
		btnShadow.BackgroundTransparency = 0.6
		btnShadow.ZIndex = 94
		btnShadow.Parent = card
		UI.corner(btnShadow, 14)
	end

	-- CRITICAL UI FIX: Responsive action button
	local actionBtnW = IS_TINY_PHONE and 60 or (IS_SMALL_PHONE and 68 or 75)
	local actionBtnH = IS_TINY_PHONE and 40 or (IS_SMALL_PHONE and 45 or 50)
	local actionBtn = Instance.new("TextButton")
	actionBtn.Name = "ActionBtn"
	actionBtn.Size = UDim2.new(0, actionBtnW, 0, actionBtnH)
	actionBtn.AnchorPoint = Vector2.new(1, 0.5)
	actionBtn.Position = UDim2.new(1, IS_TINY_PHONE and -4 or -8, 0.5, 0)
	actionBtn.BackgroundColor3 = canDo and accentColor or C.Gray300
	actionBtn.Font = F.Button
	actionBtn.TextSize = IS_TINY_PHONE and 12 or (IS_SMALL_PHONE and 13 or 15)
	actionBtn.TextColor3 = canDo and C.White or C.Gray500
	actionBtn.AutoButtonColor = false
	actionBtn.ZIndex = 95  -- Higher than shadow and pressArea
	actionBtn.Parent = card
	UI.corner(actionBtn, IS_TINY_PHONE and 10 or 14)

	if canDo then
		local isLoading = false
		actionBtn.Text = item.hasMinigame and "🎮 Play" or "→ Go!"
		
		actionBtn.MouseEnter:Connect(function()
			if isLoading then return end
			UI.tween(actionBtn, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
				BackgroundColor3 = accentDark,
				Size = UDim2.new(0, 80, 0, 54)
			})
			if btnShadow then
				UI.tween(btnShadow, TweenInfo.new(0.12), {
					Size = UDim2.new(0, 84, 0, 58)
				})
			end
		end)
		actionBtn.MouseLeave:Connect(function()
			if isLoading then return end
			UI.tween(actionBtn, TweenInfo.new(0.12), {
				BackgroundColor3 = accentColor,
				Size = UDim2.new(0, 75, 0, 50)
			})
			if btnShadow then
				UI.tween(btnShadow, TweenInfo.new(0.12), {
					Size = UDim2.new(0, 79, 0, 54)
				})
			end
		end)
		actionBtn.MouseButton1Click:Connect(function()
			if isLoading then return end
			isLoading = true
			
			-- CRITICAL FIX: Log action when button is clicked
			logAction("ACTIVITY_BTN_CLICK", item.id, item.name, item.hasMinigame and "Minigame" or "Direct")
			
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Pre-check cooldowns/caps BEFORE starting minigame!
			-- BUG: "Action cap check happens after minigame" - player completes minigame
			-- then gets told "you can't do more". Check FIRST, reject BEFORE minigame starts.
			-- ═══════════════════════════════════════════════════════════════════════════════
			if item.hasMinigame then
				-- Quick client-side pre-check: oneTime items that are already done
				if item.oneTime and item.blockedByFlags and self.playerState and self.playerState.Flags then
					for _, flag in ipairs(item.blockedByFlags) do
						if self.playerState.Flags[flag] then
							isLoading = false
							self:showActivityResult(false, "You've already completed this! " .. (item.name or ""), item, "✅")
							return
						end
					end
				end
				-- Quick client-side pre-check: cost check
				if item.cost and item.cost > 0 and self:getMoney() < item.cost then
					isLoading = false
					self:showActivityResult(false, "Not enough money! You need $" .. tostring(item.cost), item, "💸")
					return
				end
				-- Quick client-side pre-check: age check
				local playerAge = self:getAge()
				if item.minAge and playerAge < item.minAge then
					isLoading = false
					self:showActivityResult(false, "You're too young for this! (min age: " .. item.minAge .. ")", item, "🔒")
					return
				end
			end
			
			-- Loading state
			actionBtn.Text = "⏳..."
			UI.tween(actionBtn, TweenInfo.new(0.1), { BackgroundColor3 = C.Gray400 })
			
			task.spawn(function()
				task.wait(0.1)
				if item.hasMinigame then
					self:showMinigame(item, accentColor)
				else
					self:doActivity(item)
				end
				
				-- Reset after completion
				task.wait(0.5)
				if actionBtn and actionBtn.Parent then
					isLoading = false
					actionBtn.Text = item.hasMinigame and "🎮 Play" or "→ Go!"
					actionBtn.BackgroundColor3 = accentColor
				end
			end)
		end)
	else
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX #312: More helpful error messages for locked activities
		-- CRITICAL FIX #LOCK-TEXT-2: Button text should be SHORT - details are in the lock badge!
		-- User bug: "$35000 text is completely out of the grey lock button"
		-- ═══════════════════════════════════════════════════════════════════════════════
		local btnText = "🔒"
		if age < (item.minAge or 0) then
			btnText = "🔒 Age " .. (item.minAge or 0)
		elseif money < cost then
			-- CRITICAL FIX: Format cost nicely - use K for thousands
			if cost >= 1000 then
				btnText = "💵 $" .. math.floor(cost / 1000) .. "K"
			else
				btnText = "💵 $" .. cost
			end
		elseif self:isInJail() then
			btnText = "⛓️ Jailed"
		elseif not meetsFlag then
			-- CRITICAL FIX #LOCK-TEXT-3: Just show "🔒 Locked" - the lock badge shows WHY
			btnText = "🔒 Locked"
		elseif not meetsMaxAge then
			btnText = "🔒 Too Old"
		else
			btnText = "🔒 N/A"
		end
		actionBtn.Text = btnText
	end
end

function ActivitiesScreen:createCrimeCard(parent, item, order)
	local age = self:getAge()
	local canDo = age >= item.minAge and not self:isInJail()

	local card = Instance.new("Frame")
	card.Name = item.id
	card.Size = UDim2.new(1, 0, 0, 90)
	card.BackgroundColor3 = C.White
	card.LayoutOrder = order
	card.ZIndex = 83
	card.Parent = parent
	UI.corner(card, 14)
	UI.stroke(card, canDo and 1 or 1, canDo and 0.7 or 0.88, canDo and C.Red or C.Gray200)
	
	-- CRITICAL UI FIX: Add subtle shadow
	if UI.createShadow then
		UI.createShadow(card, 2, 8, C.Black, canDo and 0.92 or 0.96)
	end

	-- Icon with emoji
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 56, 0, 56)
	iconFrame.Position = UDim2.new(0, 12, 0.5, -28)
	iconFrame.BackgroundColor3 = C.RedPale
	iconFrame.ZIndex = 84
	iconFrame.Parent = card
	UI.corner(iconFrame, 12)

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.fromScale(1, 1)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Font = F.Body
	iconLabel.TextSize = 28
	iconLabel.TextColor3 = C.Red
	iconLabel.Text = item.emoji
	iconLabel.ZIndex = 85
	iconLabel.Parent = iconFrame

	-- Title (CRITICAL FIX: Added truncation to prevent overflow)
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(0.5, -85, 0, 22)  -- Adjusted width with margin
	titleLabel.Position = UDim2.new(0, 80, 0, 10)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = F.Title
	titleLabel.TextSize = 14  -- Slightly smaller to fit better
	titleLabel.TextColor3 = canDo and C.Gray900 or C.Gray500
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	titleLabel.Text = item.name
	titleLabel.ZIndex = 84
	titleLabel.Parent = card

	-- Risk badge
	local riskColor = item.risk >= 60 and C.RedPale or item.risk >= 40 and C.AmberPale or C.GreenPale
	local riskText = item.risk >= 60 and C.RedDark or item.risk >= 40 and C.AmberDark or C.GreenDark

	local riskBadge = Instance.new("Frame")
	riskBadge.Size = UDim2.new(0, 85, 0, 24)
	riskBadge.Position = UDim2.new(0, 80, 0, 34)
	riskBadge.BackgroundColor3 = riskColor
	riskBadge.ZIndex = 84
	riskBadge.Parent = card
	UI.pill(riskBadge)

	local riskLabel = Instance.new("TextLabel")
	riskLabel.Size = UDim2.fromScale(1, 1)
	riskLabel.BackgroundTransparency = 1
	riskLabel.Font = F.Medium
	riskLabel.TextSize = 11
	riskLabel.TextColor3 = riskText
	riskLabel.Text = "Risk: " .. item.risk .. "%"
	riskLabel.ZIndex = 85
	riskLabel.Parent = riskBadge

	-- Reward
	local rewardLabel = Instance.new("TextLabel")
	rewardLabel.Size = UDim2.new(0.4, 0, 0, 18)
	rewardLabel.Position = UDim2.new(0, 80, 0, 62)
	rewardLabel.BackgroundTransparency = 1
	rewardLabel.Font = F.Body
	rewardLabel.TextSize = 12
	rewardLabel.TextColor3 = C.Gray500
	rewardLabel.TextXAlignment = Enum.TextXAlignment.Left
	rewardLabel.Text = "Reward: " .. item.reward
	rewardLabel.ZIndex = 84
	rewardLabel.Parent = card

	-- Skill modifier indicator (shows how your stats affect this crime)
	if canDo then
		local crimeEmoji, crimeColor = self:getCrimeRiskIndicator()
		if crimeEmoji and crimeColor then
			local skillIndicator = Instance.new("Frame")
			skillIndicator.Size = UDim2.new(0, 28, 0, 28)
			skillIndicator.Position = UDim2.new(1, -100, 0, 10)
			skillIndicator.BackgroundColor3 = crimeColor
			skillIndicator.BackgroundTransparency = 0.85
			skillIndicator.ZIndex = 84
			skillIndicator.Parent = card
			UI.corner(skillIndicator, 14)

			local skillLabel = Instance.new("TextLabel")
			skillLabel.Size = UDim2.fromScale(1, 1)
			skillLabel.BackgroundTransparency = 1
			skillLabel.Font = F.Body
			skillLabel.TextSize = 14
			skillLabel.TextColor3 = crimeColor
			skillLabel.Text = crimeEmoji
			skillLabel.ZIndex = 85
			skillLabel.Parent = skillIndicator
		end
	end

	-- Button shadow (CRITICAL FIX: Must be SIBLING of button so emoji/text shows properly)
	local btnShadow
	if canDo then
		btnShadow = Instance.new("Frame")
		btnShadow.Name = "ActionBtnShadow"
		btnShadow.Size = UDim2.new(0, 82, 0, 48)
		btnShadow.AnchorPoint = Vector2.new(1, 0.5)
		btnShadow.Position = UDim2.new(1, -10, 0.5, 2)
		btnShadow.BackgroundColor3 = C.RedDark
		btnShadow.BackgroundTransparency = 0.6
		btnShadow.ZIndex = 84
		btnShadow.Parent = card
		UI.corner(btnShadow, 12)
	end

	-- Action button
	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0, 78, 0, 44)
	actionBtn.AnchorPoint = Vector2.new(1, 0.5)
	actionBtn.Position = UDim2.new(1, -12, 0.5, 0)
	actionBtn.BackgroundColor3 = canDo and C.Red or C.Gray300
	actionBtn.Font = F.Button
	actionBtn.TextSize = 13
	actionBtn.TextColor3 = canDo and C.White or C.Gray500
	actionBtn.AutoButtonColor = false
	actionBtn.ZIndex = 85  -- Higher than shadow
	actionBtn.Parent = card
	UI.corner(actionBtn, 12)

	if canDo then
		-- CRITICAL FIX: Show minigame indicator for crimes that have minigames (e.g., bank robbery)
		local crimeButtonLabels = {
			pickpocket = "🎮 Steal", assault = "🎮 Fight", arson = "🎮 Burn",
			bank_robbery = "🎮 Heist", grand_theft_auto = "🎮 Steal",
			burglary = "🎮 Break In", mugging = "🎮 Rob",
		}
		actionBtn.Text = item.hasMinigame and (crimeButtonLabels[item.id] or "🎮 Play") or "🔓 Commit"
		local isLoading = false
		
		actionBtn.MouseEnter:Connect(function()
			if isLoading then return end
			UI.tween(actionBtn, TweenInfo.new(0.12), { BackgroundColor3 = C.RedDark })
			if btnShadow then
				UI.tween(btnShadow, TweenInfo.new(0.12), { Size = UDim2.new(0, 86, 0, 52) })
			end
		end)
		actionBtn.MouseLeave:Connect(function()
			if isLoading then return end
			UI.tween(actionBtn, TweenInfo.new(0.12), { BackgroundColor3 = C.Red })
			if btnShadow then
				UI.tween(btnShadow, TweenInfo.new(0.12), { Size = UDim2.new(0, 82, 0, 48) })
			end
		end)
		actionBtn.MouseButton1Click:Connect(function()
			if isLoading then return end
			isLoading = true
			
			-- CRITICAL FIX: Log action when crime button is clicked
			logAction("CRIME_BTN_CLICK", item.id, item.name, string.format("Risk: %d%% | Minigame: %s", item.risk or 0, tostring(item.hasMinigame)))
			
			actionBtn.Text = "⏳..."
			
			-- CRITICAL FIX: Check for minigame BEFORE committing crime
			task.spawn(function()
				task.wait(0.1)
				if item.hasMinigame then
					-- Show crime minigame (bank robbery heist)
					self:showCrimeMinigame(item)
				else
					-- Normal crime - no minigame
					self:doCrime(item)
				end
				
				-- Reset button
				task.wait(0.5)
				if actionBtn and actionBtn.Parent then
					isLoading = false
					local resetLabels = {
						pickpocket = "🎮 Steal", assault = "🎮 Fight", arson = "🎮 Burn",
						bank_robbery = "🎮 Heist", grand_theft_auto = "🎮 Steal",
						burglary = "🎮 Break In", mugging = "🎮 Rob",
					}
					actionBtn.Text = item.hasMinigame and (resetLabels[item.id] or "🎮 Play") or "🔓 Commit"
					actionBtn.BackgroundColor3 = C.Red
				end
			end)
		end)
	else
		actionBtn.Text = age < item.minAge and "Age " .. item.minAge .. "+" or "Jailed"
	end
end

function ActivitiesScreen:createPrisonCard(parent, item, order)
	local money = self:getMoney()
	local cost = item.cost or 0
	local canDo = money >= cost

	local card = Instance.new("Frame")
	card.Name = item.id
	card.Size = UDim2.new(1, 0, 0, 90)
	card.BackgroundColor3 = C.White
	card.LayoutOrder = order
	card.ZIndex = 83
	card.Parent = parent
	UI.corner(card, 14)
	UI.stroke(card, 1, canDo and 0.7 or 0.88, canDo and C.Gray600 or C.Gray200)
	
	-- CRITICAL UI FIX: Add subtle shadow
	if UI.createShadow then
		UI.createShadow(card, 2, 8, C.Black, 0.94)
	end

	-- Icon with emoji
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 56, 0, 56)
	iconFrame.Position = UDim2.new(0, 12, 0.5, -28)
	iconFrame.BackgroundColor3 = item.risk and C.RedPale or C.Gray100
	iconFrame.ZIndex = 84
	iconFrame.Parent = card
	UI.corner(iconFrame, 12)

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.fromScale(1, 1)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Font = F.Body
	iconLabel.TextSize = 28
	iconLabel.TextColor3 = item.risk and C.Red or C.Gray600
	iconLabel.Text = item.emoji
	iconLabel.ZIndex = 85
	iconLabel.Parent = iconFrame

	-- Title (CRITICAL FIX: Added truncation to prevent overflow)
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(0.5, -85, 0, 22)  -- Adjusted width with margin
	titleLabel.Position = UDim2.new(0, 80, 0, 12)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = F.Title
	titleLabel.TextSize = 14  -- Slightly smaller to fit better
	titleLabel.TextColor3 = C.Gray900
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	titleLabel.Text = item.name
	titleLabel.ZIndex = 84
	titleLabel.Parent = card

	-- Badge (CRITICAL FIX: Dynamic width for longer text)
	local badgeText = item.risk and ("Risk: " .. item.risk .. "%") or item.effect or ""
	local badgeBg = item.risk and C.RedPale or C.GreenPale
	local badgeColor = item.risk and C.RedDark or C.GreenDark

	local effectBadge = Instance.new("Frame")
	effectBadge.Size = UDim2.new(0, math.min(140, #badgeText * 7 + 16), 0, 24)  -- Dynamic width
	effectBadge.Position = UDim2.new(0, 80, 0, 38)
	effectBadge.BackgroundColor3 = badgeBg
	effectBadge.ZIndex = 84
	effectBadge.Parent = card
	UI.pill(effectBadge)

	local effectLabel = Instance.new("TextLabel")
	effectLabel.Size = UDim2.fromScale(1, 1)
	effectLabel.BackgroundTransparency = 1
	effectLabel.Font = F.Medium
	effectLabel.TextSize = 11
	effectLabel.TextColor3 = badgeColor
	effectLabel.Text = badgeText .. (cost > 0 and " | $" .. cost or "")
	effectLabel.ZIndex = 85
	effectLabel.Parent = effectBadge

	-- Button shadow (CRITICAL FIX: Must be SIBLING of button so text shows properly)
	local accentColor = canDo and (item.risk and C.Red or C.Amber) or C.Gray300
	local accentDark = canDo and (item.risk and C.RedDark or C.AmberDark) or C.Gray400
	
	local btnShadow
	if canDo then
		btnShadow = Instance.new("Frame")
		btnShadow.Name = "ActionBtnShadow"
		btnShadow.Size = UDim2.new(0, 72, 0, 46)
		btnShadow.AnchorPoint = Vector2.new(1, 0.5)
		btnShadow.Position = UDim2.new(1, -10, 0.5, 2)
		btnShadow.BackgroundColor3 = accentDark
		btnShadow.BackgroundTransparency = 0.6
		btnShadow.ZIndex = 84
		btnShadow.Parent = card
		UI.corner(btnShadow, 12)
	end

	-- Action button
	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0, 68, 0, 42)
	actionBtn.AnchorPoint = Vector2.new(1, 0.5)
	actionBtn.Position = UDim2.new(1, -12, 0.5, 0)
	actionBtn.BackgroundColor3 = accentColor
	actionBtn.Font = F.Button
	actionBtn.TextSize = 14
	actionBtn.TextColor3 = canDo and C.White or C.Gray500
	actionBtn.Text = canDo and "→ Go!" or "Need $"
	actionBtn.AutoButtonColor = false
	actionBtn.ZIndex = 85  -- Higher than shadow
	actionBtn.Parent = card
	UI.corner(actionBtn, 12)

	if canDo then
		actionBtn.MouseEnter:Connect(function()
			UI.tween(actionBtn, TweenInfo.new(0.12), { BackgroundColor3 = accentDark })
			if btnShadow then
				UI.tween(btnShadow, TweenInfo.new(0.12), { Size = UDim2.new(0, 76, 0, 50) })
			end
		end)
		actionBtn.MouseLeave:Connect(function()
			UI.tween(actionBtn, TweenInfo.new(0.12), { BackgroundColor3 = accentColor })
			if btnShadow then
				UI.tween(btnShadow, TweenInfo.new(0.12), { Size = UDim2.new(0, 72, 0, 46) })
			end
		end)
		actionBtn.MouseButton1Click:Connect(function()
			-- CRITICAL FIX: Log action when prison activity button is clicked
			logAction("PRISON_BTN_CLICK", item.id, item.name, item.risk and ("Risk: " .. item.risk .. "%") or "No Risk")
			self:doPrisonActivity(item)
		end)
	end
end

function ActivitiesScreen:createResultModal()
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL REVAMP: Premium Result Modal with AUTO-SIZING LAYOUT
	-- Fixed: Button cutoff on mobile by using UIListLayout instead of fixed positions
	-- Now matches LifeClient ResultUI styling for consistency
	-- ═══════════════════════════════════════════════════════════════════════════════

	self.resultModal = {}

	-- Close/dim overlay
	local closeArea = Instance.new("TextButton")
	closeArea.Name = "ResultModalCloseArea"
	closeArea.Size = UDim2.fromScale(1, 1)
	closeArea.BackgroundColor3 = C.Black
	closeArea.BackgroundTransparency = 0.35
	closeArea.Text = ""
	closeArea.AutoButtonColor = false
	closeArea.ZIndex = 98
	closeArea.Visible = false
	closeArea.Parent = self.screenGui
	self.resultModal.closeArea = closeArea
	self.resultModal.overlay = closeArea  -- Alias for compatibility

	-- Container - AUTO-SIZES to fit content!
	local modalWidth = IS_TINY_PHONE and 280 or (IS_SMALL_PHONE and 300 or 340)

	local container = Instance.new("Frame")
	container.Name = "ResultModalContainer"
	container.Size = UDim2.new(0, modalWidth, 0, 0)  -- Height auto-sizes
	container.AutomaticSize = Enum.AutomaticSize.Y
	container.AnchorPoint = Vector2.new(0.5, 0.5)
	container.Position = UDim2.fromScale(0.5, 0.5)
	container.BackgroundTransparency = 1
	container.ZIndex = 99
	container.Parent = closeArea
	self.resultModal.container = container

	-- Colored shell (accent border) - AUTO-SIZES
	local shellMargin = IS_TINY_PHONE and 2 or 4
	local shell = Instance.new("Frame")
	shell.Name = "Shell"
	shell.Size = UDim2.new(1, 0, 0, 0)
	shell.AutomaticSize = Enum.AutomaticSize.Y
	shell.BackgroundColor3 = C.Green
	shell.ZIndex = 100
	shell.Parent = container
	UI.corner(shell, IS_TINY_PHONE and 16 or 22)
	self.resultModal.shell = shell

	-- Shell stroke for extra polish
	local shellStroke = Instance.new("UIStroke")
	shellStroke.Color = C.GreenDark
	shellStroke.Thickness = IS_TINY_PHONE and 1 or 2
	shellStroke.Transparency = 0.4
	shellStroke.Parent = shell
	self.resultModal.shellStroke = shellStroke

	-- Inner white card - AUTO-SIZES with UIListLayout
	local cardMargin = IS_TINY_PHONE and 4 or 6
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Size = UDim2.new(1, -cardMargin * 2, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Position = UDim2.new(0, cardMargin, 0, cardMargin)
	card.BackgroundColor3 = C.White
	card.ZIndex = 101
	card.Parent = shell
	UI.corner(card, IS_TINY_PHONE and 14 or 20)

	-- Add shell bottom padding to account for card margin
	local shellPad = Instance.new("UIPadding")
	shellPad.PaddingBottom = UDim.new(0, cardMargin)
	shellPad.Parent = shell

	-- UIListLayout for proper auto-sizing content
	local cardLayout = Instance.new("UIListLayout")
	cardLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cardLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cardLayout.Padding = UDim.new(0, IS_TINY_PHONE and 6 or 10)
	cardLayout.Parent = card

	-- Card padding
	local cardPadding = IS_TINY_PHONE and 12 or 16
	local cardPad = Instance.new("UIPadding")
	cardPad.PaddingTop = UDim.new(0, cardPadding)
	cardPad.PaddingBottom = UDim.new(0, cardPadding)
	cardPad.PaddingLeft = UDim.new(0, cardPadding)
	cardPad.PaddingRight = UDim.new(0, cardPadding)
	cardPad.Parent = card

	-- Emoji frame
	local emojiSize = IS_TINY_PHONE and 48 or (IS_SMALL_PHONE and 56 or 70)
	local emojiFrame = Instance.new("Frame")
	emojiFrame.Size = UDim2.new(0, emojiSize, 0, emojiSize)
	emojiFrame.BackgroundColor3 = C.GreenPale
	emojiFrame.LayoutOrder = 1
	emojiFrame.ZIndex = 102
	emojiFrame.Parent = card
	UI.corner(emojiFrame, emojiSize / 2)
	self.resultModal.emojiFrame = emojiFrame

	-- Emoji label
	local emojiLabel = Instance.new("TextLabel")
	emojiLabel.Size = UDim2.fromScale(1, 1)
	emojiLabel.BackgroundTransparency = 1
	emojiLabel.Font = F.Body
	emojiLabel.TextSize = IS_TINY_PHONE and 28 or (IS_SMALL_PHONE and 34 or 42)
	emojiLabel.Text = "🎉"
	emojiLabel.ZIndex = 103
	emojiLabel.Parent = emojiFrame
	self.resultModal.emojiLabel = emojiLabel

	-- Title - AUTO-SIZES height
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, 0, 0, 0)
	titleLabel.AutomaticSize = Enum.AutomaticSize.Y
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = F.Title
	titleLabel.TextSize = IS_TINY_PHONE and 16 or (IS_SMALL_PHONE and 18 or 22)
	titleLabel.TextColor3 = C.GreenDark
	titleLabel.TextWrapped = true
	titleLabel.TextXAlignment = Enum.TextXAlignment.Center
	titleLabel.Text = "Activity Complete!"
	titleLabel.LayoutOrder = 2
	titleLabel.ZIndex = 102
	titleLabel.Parent = card
	self.resultModal.titleLabel = titleLabel

	-- Message - AUTO-SIZES height
	local messageLabel = Instance.new("TextLabel")
	messageLabel.Size = UDim2.new(1, 0, 0, 0)
	messageLabel.AutomaticSize = Enum.AutomaticSize.Y
	messageLabel.BackgroundTransparency = 1
	messageLabel.Font = F.Body
	messageLabel.TextSize = IS_TINY_PHONE and 13 or (IS_SMALL_PHONE and 14 or 16)
	messageLabel.TextColor3 = C.Gray700
	messageLabel.TextWrapped = true
	messageLabel.TextXAlignment = Enum.TextXAlignment.Center
	messageLabel.LineHeight = 1.3
	messageLabel.Text = "You did it!"
	messageLabel.LayoutOrder = 3
	messageLabel.ZIndex = 102
	messageLabel.Parent = card
	self.resultModal.messageLabel = messageLabel

	-- OK Button container (for centering)
	local btnContainer = Instance.new("Frame")
	btnContainer.Size = UDim2.new(1, 0, 0, IS_TINY_PHONE and 40 or (IS_SMALL_PHONE and 44 or 50))
	btnContainer.BackgroundTransparency = 1
	btnContainer.LayoutOrder = 4
	btnContainer.ZIndex = 102
	btnContainer.Parent = card

	-- OK Button (premium styling)
	local btnHeight = IS_TINY_PHONE and 36 or (IS_SMALL_PHONE and 40 or 46)
	local okBtn = Instance.new("TextButton")
	okBtn.Name = "OkBtn"
	okBtn.Size = UDim2.new(0.85, 0, 0, btnHeight)
	okBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	okBtn.Position = UDim2.fromScale(0.5, 0.5)
	okBtn.BackgroundColor3 = C.Green
	okBtn.Font = F.Button
	okBtn.TextSize = IS_TINY_PHONE and 14 or (IS_SMALL_PHONE and 15 or 17)
	okBtn.TextColor3 = C.White
	okBtn.Text = "👍 Awesome!"
	okBtn.AutoButtonColor = false
	okBtn.ZIndex = 103
	okBtn.Parent = btnContainer
	UI.corner(okBtn, IS_TINY_PHONE and 10 or 12)
	self.resultModal.okButton = okBtn

	-- Store reference to btnShadow for compatibility (no longer used but kept for safety)
	self.resultModal.okBtnShadow = nil

	-- Button hover effects
	okBtn.MouseEnter:Connect(function()
		UI.tween(okBtn, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			BackgroundColor3 = shell.BackgroundColor3:Lerp(C.Black, 0.15)
		})
	end)
	okBtn.MouseLeave:Connect(function()
		UI.tween(okBtn, TweenInfo.new(0.12), {
			BackgroundColor3 = shell.BackgroundColor3
		})
	end)

	-- CRITICAL FIX #3: When dismissing result modal, ALWAYS rebuild tabs and update UI
	local function onResultDismiss()
		local inJail = self:isInJail()
		log("Result modal dismissed - checking state. InJail:", inJail)
		self:rebuildTabs()
		self:updateInfoBar()
		if inJail and self.currentTab ~= "prison" then
			self.currentTab = "prison"
		elseif not inJail and self.currentTab == "prison" then
			self.currentTab = "mindbody"
		end
		self:switchTab(self.currentTab)
	end

	-- Custom show/hide methods
	self.resultModal.show = function()
		closeArea.Visible = true
		closeArea.BackgroundTransparency = 1
		container.Position = UDim2.new(0.5, 0, 0.5, 30)
		shell.BackgroundTransparency = 0.3
		card.BackgroundTransparency = 0.3

		UI.tween(closeArea, TweenInfo.new(0.2), { BackgroundTransparency = 0.35 })
		UI.tween(container, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0.5, 0.5)
		})
		UI.tween(shell, TweenInfo.new(0.2), { BackgroundTransparency = 0 })
		UI.tween(card, TweenInfo.new(0.2), { BackgroundTransparency = 0 })
	end

	self.resultModal.hide = function(callback)
		UI.tween(closeArea, TweenInfo.new(0.15), { BackgroundTransparency = 1 })
		UI.tween(container, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0.5, 20)
		})
		UI.tween(shell, TweenInfo.new(0.15), { BackgroundTransparency = 0.5 })
		UI.tween(card, TweenInfo.new(0.15), { BackgroundTransparency = 0.5 })
		task.delay(0.15, function()
			closeArea.Visible = false
			if callback then callback() end
		end)
	end

	closeArea.MouseButton1Click:Connect(function()
		-- CRITICAL FIX: Don't auto-close if we're in a chain popup (plea deal, etc.)
		-- Chain popups have their own click handlers for each choice button
		if self._inChainPopup then return end
		self.resultModal.hide(onResultDismiss)
	end)
	okBtn.MouseButton1Click:Connect(function()
		-- CRITICAL FIX: Don't auto-close if we're in a chain popup (plea deal, etc.)
		if self._inChainPopup then return end
		self.resultModal.hide(onResultDismiss)
	end)
end

function ActivitiesScreen:createMinigameModal()
	self.minigameOverlay = Instance.new("Frame")
	self.minigameOverlay.Size = UDim2.fromScale(1, 1)
	self.minigameOverlay.BackgroundColor3 = C.Black
	self.minigameOverlay.BackgroundTransparency = 0.4
	self.minigameOverlay.Visible = false
	self.minigameOverlay.ZIndex = 96
	self.minigameOverlay.Parent = self.screenGui

	-- CRITICAL FIX: Made card taller to prevent cramped UI
	local card = Instance.new("Frame")
	card.Size = UDim2.new(0.92, 0, 0, 520) -- Taller for escape grid
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.BackgroundColor3 = C.White
	card.ZIndex = 97
	card.Parent = self.minigameOverlay
	UI.corner(card, 24)
	self.minigameCard = card

	-- Title - positioned lower to give breathing room
	self.minigameTitle = Instance.new("TextLabel")
	self.minigameTitle.Size = UDim2.new(1, -20, 0, 45)
	self.minigameTitle.Position = UDim2.new(0, 10, 0, 8)
	self.minigameTitle.BackgroundTransparency = 1
	self.minigameTitle.Font = F.Title
	self.minigameTitle.TextSize = 20
	self.minigameTitle.TextColor3 = C.Gray900
	self.minigameTitle.Text = "Tap to Workout!"
	self.minigameTitle.TextWrapped = true
	self.minigameTitle.ZIndex = 98
	self.minigameTitle.Parent = card

	-- Progress bar (for tap games)
	local progressBg = Instance.new("Frame")
	progressBg.Name = "ProgressBg"
	progressBg.Size = UDim2.new(0.85, 0, 0, 26)
	progressBg.AnchorPoint = Vector2.new(0.5, 0)
	progressBg.Position = UDim2.new(0.5, 0, 0, 60)
	progressBg.BackgroundColor3 = C.Gray200
	progressBg.ZIndex = 98
	progressBg.Parent = card
	UI.pill(progressBg)
	self.progressBg = progressBg

	self.progressFill = Instance.new("Frame")
	self.progressFill.Size = UDim2.new(0, 0, 1, 0)
	self.progressFill.BackgroundColor3 = C.Green
	self.progressFill.ZIndex = 99
	self.progressFill.Parent = progressBg
	UI.pill(self.progressFill)

	-- Tap area (for tap games)
	self.tapArea = Instance.new("TextButton")
	self.tapArea.Name = "TapArea"
	self.tapArea.Size = UDim2.new(0.65, 0, 0, 190)
	self.tapArea.AnchorPoint = Vector2.new(0.5, 0)
	self.tapArea.Position = UDim2.new(0.5, 0, 0, 100)
	self.tapArea.BackgroundColor3 = C.Cyan
	self.tapArea.Font = F.Title
	self.tapArea.TextSize = 50
	self.tapArea.TextColor3 = C.White
	self.tapArea.Text = "TAP!"
	self.tapArea.AutoButtonColor = false
	self.tapArea.ZIndex = 98
	self.tapArea.Parent = card
	UI.corner(self.tapArea, 24)

	-- Counter
	self.tapCounter = Instance.new("TextLabel")
	self.tapCounter.Size = UDim2.new(1, 0, 0, 45)
	self.tapCounter.AnchorPoint = Vector2.new(0.5, 0)
	self.tapCounter.Position = UDim2.new(0.5, 0, 0, 300)
	self.tapCounter.BackgroundTransparency = 1
	self.tapCounter.Font = F.Title
	self.tapCounter.TextSize = 32
	self.tapCounter.TextColor3 = C.Gray700
	self.tapCounter.Text = "0 / 20"
	self.tapCounter.ZIndex = 98
	self.tapCounter.Parent = card

	-- CRITICAL FIX: Instructions repositioned - at bottom of card, below buttons
	self.minigameInstructions = Instance.new("TextLabel")
	self.minigameInstructions.Name = "Instructions"
	self.minigameInstructions.Size = UDim2.new(1, -20, 0, 40)
	self.minigameInstructions.AnchorPoint = Vector2.new(0.5, 1)
	self.minigameInstructions.Position = UDim2.new(0.5, 0, 1, -10)
	self.minigameInstructions.BackgroundTransparency = 1
	self.minigameInstructions.Font = F.Body
	self.minigameInstructions.TextSize = 13
	self.minigameInstructions.TextColor3 = C.Gray500
	self.minigameInstructions.TextWrapped = true
	self.minigameInstructions.Text = "Tap as fast as you can!"
	self.minigameInstructions.ZIndex = 98
	self.minigameInstructions.Parent = card

	-- ===== PRISON ESCAPE GRID (hidden by default) =====
	self.escapeGrid = Instance.new("Frame")
	self.escapeGrid.Name = "EscapeGrid"
	self.escapeGrid.Size = UDim2.new(0, 280, 0, 280)
	self.escapeGrid.AnchorPoint = Vector2.new(0.5, 0)
	self.escapeGrid.Position = UDim2.new(0.5, 0, 0, 60)
	self.escapeGrid.BackgroundColor3 = C.Gray800
	self.escapeGrid.Visible = false
	self.escapeGrid.ZIndex = 98
	self.escapeGrid.Parent = card
	UI.corner(self.escapeGrid, 12)

	-- Grid cells (8x8 grid)
	self.gridSize = 8
	self.cellSize = 35
	self.gridCells = {}
	for row = 1, self.gridSize do
		self.gridCells[row] = {}
		for col = 1, self.gridSize do
			local cell = Instance.new("Frame")
			cell.Name = "Cell_" .. row .. "_" .. col
			cell.Size = UDim2.new(0, self.cellSize - 2, 0, self.cellSize - 2)
			cell.Position = UDim2.new(0, (col - 1) * self.cellSize, 0, (row - 1) * self.cellSize)
			cell.BackgroundColor3 = C.Gray700
			cell.ZIndex = 99
			cell.Parent = self.escapeGrid
			UI.corner(cell, 4)
			self.gridCells[row][col] = cell
		end
	end

	-- Player icon (green)
	self.playerCell = Instance.new("TextLabel")
	self.playerCell.Name = "Player"
	self.playerCell.Size = UDim2.new(0, self.cellSize - 6, 0, self.cellSize - 6)
	self.playerCell.BackgroundColor3 = C.Green
	self.playerCell.Font = F.Body
	self.playerCell.TextSize = 20
	self.playerCell.TextColor3 = C.White
	self.playerCell.Text = "🏃"
	self.playerCell.ZIndex = 100
	self.playerCell.Parent = self.escapeGrid
	UI.corner(self.playerCell, 6)

	-- Cop icon (red)
	self.copCell = Instance.new("TextLabel")
	self.copCell.Name = "Cop"
	self.copCell.Size = UDim2.new(0, self.cellSize - 6, 0, self.cellSize - 6)
	self.copCell.BackgroundColor3 = C.Red
	self.copCell.Font = F.Body
	self.copCell.TextSize = 20
	self.copCell.TextColor3 = C.White
	self.copCell.Text = "👮"
	self.copCell.ZIndex = 100
	self.copCell.Parent = self.escapeGrid
	UI.corner(self.copCell, 6)

	-- Exit icon (yellow)
	self.exitCell = Instance.new("TextLabel")
	self.exitCell.Name = "Exit"
	self.exitCell.Size = UDim2.new(0, self.cellSize - 6, 0, self.cellSize - 6)
	self.exitCell.BackgroundColor3 = C.Amber
	self.exitCell.Font = F.Body
	self.exitCell.TextSize = 20
	self.exitCell.TextColor3 = C.Black
	self.exitCell.Text = "🚪"
	self.exitCell.ZIndex = 100
	self.exitCell.Parent = self.escapeGrid
	UI.corner(self.exitCell, 6)

	-- CRITICAL FIX: Direction buttons repositioned to not cover text
	-- Grid is 280px ending at Y=340, so buttons start at Y=355
	self.dirButtons = Instance.new("Frame")
	self.dirButtons.Name = "DirectionButtons"
	self.dirButtons.Size = UDim2.new(0, 150, 0, 100)
	self.dirButtons.AnchorPoint = Vector2.new(0.5, 0)
	self.dirButtons.Position = UDim2.new(0.5, 0, 0, 360)
	self.dirButtons.BackgroundTransparency = 1
	self.dirButtons.Visible = false
	self.dirButtons.ZIndex = 98
	self.dirButtons.Parent = card

	local dirData = {
		{ dir = "up", text = "⬆️", pos = UDim2.new(0.5, -22, 0, 0) },
		{ dir = "down", text = "⬇️", pos = UDim2.new(0.5, -22, 0, 55) },
		{ dir = "left", text = "⬅️", pos = UDim2.new(0, 0, 0, 27) },
		{ dir = "right", text = "➡️", pos = UDim2.new(1, -44, 0, 27) },
	}

	self.dirBtns = {}
	for _, d in ipairs(dirData) do
		local btn = Instance.new("TextButton")
		btn.Name = d.dir
		btn.Size = UDim2.new(0, 40, 0, 40)
		btn.Position = d.pos
		btn.BackgroundColor3 = C.Gray600
		btn.Font = F.Body
		btn.TextSize = 22
		btn.TextColor3 = C.White
		btn.Text = d.text
		btn.AutoButtonColor = false
		btn.ZIndex = 99
		btn.Parent = self.dirButtons
		UI.corner(btn, 10)
		self.dirBtns[d.dir] = btn

		btn.MouseButton1Click:Connect(function()
			self:movePlayer(d.dir)
		end)
	end

	-- Variables
	self.tapCount = 0
	self.tapGoal = 20
	self.minigameActive = false
	self.currentMinigameItem = nil
	self.minigameAccent = C.Cyan
	self.minigameType = "tap" -- "tap" or "escape"

	-- Escape game state
	self.playerPos = { row = 1, col = 1 }
	self.copPos = { row = 8, col = 8 }
	self.exitPos = { row = 8, col = 1 }
	self.movesLeft = 20

	-- Tap handler (CRITICAL FIX: Also handles crime_tap for crime minigames)
	self.tapArea.MouseButton1Click:Connect(function()
		-- CRITICAL FIX: Accept both "tap" and "crime_tap" minigame types
		if not self.minigameActive then return end
		if self.minigameType ~= "tap" and self.minigameType ~= "crime_tap" then return end
		
		self.tapCount = self.tapCount + 1
		self.tapCounter.Text = self.tapCount .. " / " .. self.tapGoal

		-- Pulse
		UI.tween(self.tapArea, TweenInfo.new(0.05), { Size = UDim2.new(0.62, 0, 0, 185) })
		task.delay(0.05, function()
			UI.tween(self.tapArea, TweenInfo.new(0.1), { Size = UDim2.new(0.65, 0, 0, 190) })
		end)

		-- Progress
		local progress = math.clamp(self.tapCount / self.tapGoal, 0, 1)
		UI.tween(self.progressFill, TweenInfo.new(0.1), { Size = UDim2.new(progress, 0, 1, 0) })

		-- Win check
		if self.tapCount >= self.tapGoal then
			self.minigameActive = false
			-- CRITICAL FIX: Route to correct completion handler
			if self.minigameType == "crime_tap" then
				self:completeCrimeMinigame(true)
			else
				self:completeMinigame(true)
			end
		end
	end)
end

function ActivitiesScreen:setGridPosition(element, row, col)
	local x = (col - 1) * self.cellSize + 2
	local y = (row - 1) * self.cellSize + 2
	element.Position = UDim2.new(0, x, 0, y)
end

function ActivitiesScreen:movePlayer(direction)
	if not self.minigameActive or self.minigameType ~= "escape" then return end

	log("=== ESCAPE MINIGAME MOVE ===")
	log("Direction:", direction)
	log("Player pos before:", self.playerPos.row, self.playerPos.col)
	log("Moves left:", self.movesLeft)

	local newRow, newCol = self.playerPos.row, self.playerPos.col

	if direction == "up" then newRow = newRow - 1
	elseif direction == "down" then newRow = newRow + 1
	elseif direction == "left" then newCol = newCol - 1
	elseif direction == "right" then newCol = newCol + 1
	end

	-- Boundary check
	if newRow < 1 or newRow > self.gridSize or newCol < 1 or newCol > self.gridSize then
		log("Move blocked - out of bounds")
		return
	end

	-- Wall check - can't walk through walls!
	if self:isWall(newRow, newCol) then
		log("Move blocked - wall at", newRow, newCol)
		-- Flash the wall red briefly to indicate collision
		local wallCell = self.gridCells[newRow][newCol]
		if wallCell then
			UI.tween(wallCell, TweenInfo.new(0.1), { BackgroundColor3 = C.Red })
			task.delay(0.15, function()
				if wallCell and wallCell.Parent then
					UI.tween(wallCell, TweenInfo.new(0.1), { BackgroundColor3 = C.Gray900 })
				end
			end)
		end
		return
	end

	-- Move player
	self.playerPos.row, self.playerPos.col = newRow, newCol
	self:setGridPosition(self.playerCell, newRow, newCol)
	self.movesLeft = self.movesLeft - 1
	self.tapCounter.Text = "Moves: " .. self.movesLeft

	log("Player pos after:", self.playerPos.row, self.playerPos.col)

	-- Check win (reached exit)
	if self.playerPos.row == self.exitPos.row and self.playerPos.col == self.exitPos.col then
		log("ESCAPED! Player reached exit!")
		self.minigameActive = false
		self:completeMinigame(true)
		return
	end

	-- Move cop towards player (after player moves)
	self:moveCop()

	-- Check if cop caught player
	if self.playerPos.row == self.copPos.row and self.playerPos.col == self.copPos.col then
		log("CAUGHT! Cop caught player!")
		self.minigameActive = false
		self:completeMinigame(false)
		return
	end

	-- Check out of moves
	if self.movesLeft <= 0 then
		log("OUT OF MOVES!")
		self.minigameActive = false
		self:completeMinigame(false)
		return
	end
end

function ActivitiesScreen:moveCop()
	-- Cop moves toward player using simple pathfinding that respects walls
	local dRow = self.playerPos.row - self.copPos.row
	local dCol = self.playerPos.col - self.copPos.col

	log("Cop AI - dRow:", dRow, "dCol:", dCol, "from", self.copPos.row, self.copPos.col)

	-- Try to move in the direction with greatest difference first
	local moved = false
	local tryMoves = {}

	-- Prioritize directions based on distance to player
	if math.abs(dRow) >= math.abs(dCol) then
		-- Prefer vertical movement
		if dRow > 0 then
			table.insert(tryMoves, { row = 1, col = 0 }) -- down
		elseif dRow < 0 then
			table.insert(tryMoves, { row = -1, col = 0 }) -- up
		end
		if dCol > 0 then
			table.insert(tryMoves, { row = 0, col = 1 }) -- right
		elseif dCol < 0 then
			table.insert(tryMoves, { row = 0, col = -1 }) -- left
		end
	else
		-- Prefer horizontal movement
		if dCol > 0 then
			table.insert(tryMoves, { row = 0, col = 1 }) -- right
		elseif dCol < 0 then
			table.insert(tryMoves, { row = 0, col = -1 }) -- left
		end
		if dRow > 0 then
			table.insert(tryMoves, { row = 1, col = 0 }) -- down
		elseif dRow < 0 then
			table.insert(tryMoves, { row = -1, col = 0 }) -- up
		end
	end

	-- Try each move in order of priority
	for _, move in ipairs(tryMoves) do
		local newRow = self.copPos.row + move.row
		local newCol = self.copPos.col + move.col

		-- Check bounds and walls
		if newRow >= 1 and newRow <= self.gridSize and
			newCol >= 1 and newCol <= self.gridSize and
			not self:isWall(newRow, newCol) then
			self.copPos.row = newRow
			self.copPos.col = newCol
			moved = true
			log("Cop moved to:", newRow, newCol)
			break
		end
	end

	-- If no direct move worked, try random adjacent cells (cop is stuck)
	if not moved then
		local randomMoves = {
			{ row = -1, col = 0 }, { row = 1, col = 0 },
			{ row = 0, col = -1 }, { row = 0, col = 1 },
		}
		-- Shuffle
		for i = #randomMoves, 2, -1 do
			local j = math.random(i)
			randomMoves[i], randomMoves[j] = randomMoves[j], randomMoves[i]
		end

		for _, move in ipairs(randomMoves) do
			local newRow = self.copPos.row + move.row
			local newCol = self.copPos.col + move.col
			if newRow >= 1 and newRow <= self.gridSize and
				newCol >= 1 and newCol <= self.gridSize and
				not self:isWall(newRow, newCol) then
				self.copPos.row = newRow
				self.copPos.col = newCol
				log("Cop randomly moved to:", newRow, newCol)
				break
			end
		end
	end

	self:setGridPosition(self.copCell, self.copPos.row, self.copPos.col)
end

-- Generate a maze with walls that create corridors
function ActivitiesScreen:generateMaze()
	log("=== GENERATING MAZE ===")

	-- Initialize all cells as passable (false = no wall)
	self.walls = {}
	for row = 1, self.gridSize do
		self.walls[row] = {}
		for col = 1, self.gridSize do
			self.walls[row][col] = false
		end
	end

	-- Create maze patterns - several predefined layouts that are challenging but fair
	local mazePatterns = {
		-- Pattern 1: Classic L-shapes
		{
			{0,0,0,0,0,0,0,0},
			{0,1,1,0,1,1,1,0},
			{0,0,0,0,0,0,1,0},
			{0,1,1,1,1,0,0,0},
			{0,0,0,0,1,0,1,1},
			{1,1,1,0,0,0,0,0},
			{0,0,0,0,1,1,0,1},
			{0,0,1,0,0,0,0,0},
		},
		-- Pattern 2: Zigzag corridors
		{
			{0,0,0,1,0,0,0,0},
			{1,1,0,1,0,1,1,0},
			{0,0,0,0,0,0,1,0},
			{0,1,1,1,1,0,0,0},
			{0,0,0,0,0,1,1,0},
			{0,1,1,0,0,0,0,0},
			{0,0,0,0,1,1,1,0},
			{0,1,0,0,0,0,0,0},
		},
		-- Pattern 3: Center maze
		{
			{0,0,0,0,0,0,0,0},
			{0,1,1,1,1,1,1,0},
			{0,1,0,0,0,0,1,0},
			{0,0,0,1,1,0,0,0},
			{0,1,0,0,1,0,1,0},
			{0,1,0,0,0,0,1,0},
			{0,1,1,1,0,1,1,0},
			{0,0,0,0,0,0,0,0},
		},
		-- Pattern 4: Prison block style
		{
			{0,0,0,0,1,0,0,0},
			{0,1,0,0,1,0,1,0},
			{0,1,0,1,1,0,1,0},
			{0,0,0,0,0,0,0,0},
			{1,1,0,1,0,1,1,0},
			{0,0,0,1,0,0,0,0},
			{0,1,0,1,0,1,0,1},
			{0,0,0,0,0,0,0,0},
		},
		-- Pattern 5: Spiral approach
		{
			{0,0,0,0,0,0,0,0},
			{1,1,1,1,1,1,0,0},
			{0,0,0,0,0,0,0,1},
			{0,1,1,1,1,1,0,0},
			{0,0,0,0,0,1,0,1},
			{1,1,0,1,0,0,0,0},
			{0,0,0,1,0,1,1,0},
			{0,0,0,0,0,0,0,0},
		},
	}

	-- Pick a random maze pattern
	local pattern = mazePatterns[math.random(#mazePatterns)]

	-- Apply pattern to walls
	for row = 1, self.gridSize do
		for col = 1, self.gridSize do
			self.walls[row][col] = (pattern[row][col] == 1)
		end
	end

	-- Always ensure start and exit are clear
	self.walls[1][4] = false -- Player start
	self.walls[8][1] = false -- Exit
	self.walls[8][5] = false -- Cop start

	-- Clear path around exit
	self.walls[7][1] = false
	self.walls[8][2] = false

	log("Maze generated with pattern")

	return self.walls
end

-- Check if a position is blocked by a wall
function ActivitiesScreen:isWall(row, col)
	if row < 1 or row > self.gridSize or col < 1 or col > self.gridSize then
		return true -- Out of bounds = wall
	end
	return self.walls and self.walls[row] and self.walls[row][col] == true
end

function ActivitiesScreen:showEscapeMinigame()
	log("=== STARTING ESCAPE MINIGAME ===")

	self.minigameType = "escape"
	self.minigameActive = true

	-- Hide tap elements
	self.tapArea.Visible = false
	self.progressBg.Visible = false

	-- Show escape elements
	self.escapeGrid.Visible = true
	self.dirButtons.Visible = true

	-- Generate maze with walls
	self:generateMaze()

	-- Reset positions
	self.playerPos = { row = 1, col = 4 }
	self.copPos = { row = 8, col = 5 }
	self.exitPos = { row = 8, col = 1 }
	self.movesLeft = 30 -- More moves due to maze

	self:setGridPosition(self.playerCell, self.playerPos.row, self.playerPos.col)
	self:setGridPosition(self.copCell, self.copPos.row, self.copPos.col)
	self:setGridPosition(self.exitCell, self.exitPos.row, self.exitPos.col)

	-- Update grid visuals - walls are dark brick, passable are gray, exit is yellow
	for row = 1, self.gridSize do
		for col = 1, self.gridSize do
			local cell = self.gridCells[row][col]

			-- Clear any existing wall label
			local existingLabel = cell:FindFirstChild("WallLabel")
			if existingLabel then existingLabel:Destroy() end

			if self:isWall(row, col) then
				-- Wall cell - brick color with brick emoji
				cell.BackgroundColor3 = Color3.fromRGB(80, 50, 30) -- Brown brick color
				cell.BorderSizePixel = 0

				-- Add brick emoji
				local brickLabel = Instance.new("TextLabel")
				brickLabel.Name = "WallLabel"
				brickLabel.Size = UDim2.new(1, 0, 1, 0)
				brickLabel.Position = UDim2.new(0, 0, 0, 0)
				brickLabel.BackgroundTransparency = 1
				brickLabel.Font = Enum.Font.SourceSans
				brickLabel.TextSize = 18
				brickLabel.Text = "🧱"
				brickLabel.ZIndex = 99
				brickLabel.Parent = cell
			elseif row == self.exitPos.row and col == self.exitPos.col then
				-- Exit cell - highlighted with green glow
				cell.BackgroundColor3 = Color3.fromRGB(50, 120, 50) -- Green for exit
			else
				-- Normal passable cell - floor tile look
				cell.BackgroundColor3 = Color3.fromRGB(60, 65, 70) -- Dark floor
			end
		end
	end

	self.minigameTitle.Text = "🔓 ESCAPE PRISON!"
	self.tapCounter.Text = "Moves: " .. self.movesLeft
	self.minigameInstructions.Text = "Navigate the maze! Reach the 🚪 door before the 👮 cop catches you!"

	-- Show modal
	self.minigameOverlay.Visible = true
	self.minigameCard.Position = UDim2.new(0.5, 0, 0.5, 50)
	self.minigameCard.BackgroundTransparency = 1

	UI.tween(self.minigameCard, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 0
	})

	log("Escape minigame started with maze - Player:", self.playerPos.row, self.playerPos.col, "Cop:", self.copPos.row, self.copPos.col, "Exit:", self.exitPos.row, self.exitPos.col)
	log("Wall count:", self:countWalls())
end

function ActivitiesScreen:countWalls()
	local count = 0
	for row = 1, self.gridSize do
		for col = 1, self.gridSize do
			if self:isWall(row, col) then count = count + 1 end
		end
	end
	return count
end

function ActivitiesScreen:showMinigame(item, accentColor)
	log("=== STARTING ACTIVITY MINIGAME ===")
	log("Item:", item.id, "MinigameType:", item.minigameType or "tap", "Accent:", tostring(accentColor))

	self.currentMinigameItem = item
	self.minigameAccent = accentColor
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Use proper minigame system based on activity type!
	-- Different activities use different minigames for variety
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	local minigameType = item.minigameType or "mash"  -- Default to mash (tap)
	
	-- Try to use the global Minigames module if available
	local MinigamesModule = game.ReplicatedStorage:FindFirstChild("Minigames")
	if MinigamesModule then
		local success, Minigames = pcall(function() return require(MinigamesModule) end)
		if success and Minigames and Minigames.new then
			-- Create minigames instance if needed
			if not self._minigamesInstance then
				local ok, mg = pcall(function() return Minigames.new(self.screenGui) end)
				if ok and mg then
					self._minigamesInstance = mg
				end
			end
			
			if self._minigamesInstance and self._minigamesInstance.play then
				log("Using Minigames module for:", minigameType)
				
				-- CRITICAL FIX: Add context for debate minigame to show correct title!
				local debateContext = "general"
				local debateTitle = nil
				if minigameType == "debate" then
					if item.id == "community_college" or item.id == "university" then
						debateContext = "college"
						debateTitle = "🎓 ADMISSIONS QUIZ"
					elseif item.id == "medical_school" then
						debateContext = "medical"
						debateTitle = "🏥 MCAT EXAM"
					elseif item.id == "law_school" then
						debateContext = "law"
						debateTitle = "⚖️ LSAT EXAM"
					elseif item.id == "business_school" then
						debateContext = "business"
						debateTitle = "💼 GMAT EXAM"
					end
				end

				if item.id == "train_powers" then
					local powerType = self.playerState and self.playerState.Flags and self.playerState.Flags.power_type
					local powerTitles = {
						strength = "💪 STRENGTH TRAINING",
						speed = "⚡ SPEED DRILL",
						telepathy = "🧠 MIND FOCUS",
						flight = "🦅 FLIGHT CONTROL",
						invisibility = "👻 STEALTH TRAINING",
						elemental = "🔥 ELEMENT MASTERY",
						healing = "💚 HEALING FOCUS",
						tech = "🤖 TECH CALIBRATION",
					}
					debateContext = "power_training"
					debateTitle = powerTitles[powerType] or "⚡ POWER TRAINING"
				elseif item.id == "power_meditation" then
					debateContext = "meditation"
					debateTitle = "🧘 POWER MEDITATION"
				elseif item.id == "fight_crime" then
					debateContext = "hero_patrol"
				end
				
				-- Power-specific minigame context
				local powerContext = nil
				local powerTitle = nil
				if item.id == "train_powers" then
					local flags = self.playerState and self.playerState.Flags or {}
					local powerType = flags.superhero_power_type or flags.power_type
					local powerTitles = {
						strength = "💪 STRENGTH TRAINING",
						speed = "⚡ SPEED DRILL",
						telepathy = "🧠 MIND FOCUS",
						flight = "🦅 FLIGHT CONTROL",
						invisibility = "👻 STEALTH TRAINING",
						elemental = "🔥 ELEMENT CONTROL",
						healing = "💚 HEALING FOCUS",
						tech = "🤖 TECH CALIBRATION",
					}
					powerTitle = powerTitles[powerType] or "⚡ POWER TRAINING"
					powerContext = "power_training"
				elseif item.id == "power_meditation" then
					powerTitle = "🧘 POWER MEDITATION"
					powerContext = "meditation"
				elseif item.id == "fight_crime" then
					powerContext = "hero_patrol"
				end
				
				self._minigamesInstance:play(minigameType, function(won, stats)
					log("Minigame result - Won:", won)
					
					-- ═══════════════════════════════════════════════════════════════════════════════
					-- CRITICAL FIX: Check if this is a MAFIA operation (heist, intimidate, etc.)
					-- User bug: "I DID HEIST SUCCESSFULLY AND STILL GO TO JAIL"
					-- The issue was: Mafia operations were going through doActivity instead of doMobOp!
					-- Mafia operations MUST use DoMobOp with proper heistCompleted/heistSuccess flags!
					-- ═══════════════════════════════════════════════════════════════════════════════
					local mafiaOpIds = {
						heist = true, intimidate = true, collect_protection = true,
						contraband_run = true, hit_job = true, recruit = true,
						bribe_cops = true, lay_low = true,
					}
					
					if mafiaOpIds[item.id] then
						log("MAFIA OPERATION detected! Routing to DoMobOp with minigame result")
						local modifiers = { minigameResult = stats }
						
						if minigameType == "heist" then
							modifiers.heistCompleted = true
							modifiers.heistSuccess = won
						elseif minigameType == "confrontation" then
							modifiers.intimidationCompleted = true
							modifiers.intimidationWon = won
						elseif minigameType == "combat" then
							modifiers.combatCompleted = true
							modifiers.combatWon = won
						end
						
						-- Call the mafia operation handler instead of activity handler!
						local DoMobOp = game.ReplicatedStorage:WaitForChild("LifeRemotes"):FindFirstChild("DoMobOperation")
						if DoMobOp then
							local success, result = pcall(function()
								return DoMobOp:InvokeServer(item.id, modifiers)
							end)
							
							if success and result then
								if won and result.success then
									self:showActivityResult(true, result.message or "Operation successful!", item, "💰")
								elseif not won then
									self:showActivityResult(false, result.message or "The operation failed...", item, "💨")
								else
									-- Won minigame but server said fail? Show what server says
									local emoji = result.arrested and "🚔" or "❌"
									self:showActivityResult(false, result.message or "Something went wrong...", item, emoji)
								end
							else
								-- Server call failed, but player won minigame - show success anyway
								if won then
									self:showActivityResult(true, "Operation completed!", item, "💰")
								else
									self:showActivityResult(false, "Operation failed!", item, "💨")
								end
							end
						else
							-- No DoMobOp remote, fallback to showing result
							if won then
								self:showActivityResult(true, "Success!", item, "💰")
							else
								self:showActivityResult(false, "Failed!", item, "😅")
							end
						end
					elseif won then
						self:doActivity(item, true)  -- Regular activity - bonus for winning minigame
					else
						-- CRITICAL FIX: Use BitLife-style result card
						self:showActivityResult(false, "You didn't complete the challenge. No gains today!", item, "😅")
					end
			end, {
				difficulty = (item.id == "gym" and "medium") or (item.id == "heist" and "hard") or "easy",
				taps = item.id == "gym" and 25 or 15,
				context = debateContext,
				title = debateTitle,
				risk = item.risk,
				powerType = powerType,
			})
				return
			end
		end
	end
	
	-- Fallback to built-in tap minigame if Minigames module not available
	log("Falling back to built-in tap minigame")
	self.minigameType = "tap"
	self.tapCount = 0
	self.tapGoal = item.id == "gym" and 25 or 15
	self.minigameActive = true

	-- Show tap elements, hide escape elements
	self.tapArea.Visible = true
	self.progressBg.Visible = true
	self.escapeGrid.Visible = false
	self.dirButtons.Visible = false

	-- Proper minigame titles for each activity type
	local title
	if item.id == "gym" then
		title = "💪 Tap to Workout!"
	elseif item.id == "study" then
		title = "📚 Tap to Study!"
	elseif item.id == "drivers_license" then
		title = "🚗 Tap to Pass Your Driving Test!"
	elseif item.id == "meditate" then
		title = "🧘 Tap at the Right Moment!"
	elseif item.id == "martial_arts" then
		title = "🥋 Tap to Practice!"
	else
		title = "👆 Tap to Complete!"
	end

	self.minigameTitle.Text = title
	self.tapArea.Text = "TAP!"
	self.tapArea.BackgroundColor3 = accentColor
	self.progressFill.BackgroundColor3 = accentColor
	self.progressFill.Size = UDim2.new(0, 0, 1, 0)
	self.tapCounter.Text = "0 / " .. self.tapGoal
	
	local instructions
	if item.id == "drivers_license" then
		instructions = "Tap to answer driving test questions!"
	elseif item.id == "meditate" then
		instructions = "Tap when the circle is centered!"
	else
		instructions = "Tap as fast as you can!"
	end
	self.minigameInstructions.Text = instructions

	self.minigameOverlay.Visible = true
	self.minigameCard.Position = UDim2.new(0.5, 0, 0.5, 50)
	self.minigameCard.BackgroundTransparency = 1

	UI.tween(self.minigameCard, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 0
	})

	-- Timeout
	task.delay(10, function()
		if self.minigameActive and self.minigameOverlay.Visible and self.minigameType == "tap" then
			self.minigameActive = false
			self:completeMinigame(self.tapCount >= self.tapGoal * 0.5)
		end
	end)
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Crime Minigame (Bank Robbery Heist!)
-- This was never being called because crime cards skipped minigame check
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:showCrimeMinigame(item)
	log("=== STARTING CRIME MINIGAME ===")
	log("Crime:", item.id, "MinigameType:", item.minigameType or "heist")

	self.currentMinigameItem = item
	self.minigameAccent = C.Red
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Use proper minigame system based on crime type!
	-- Different crimes use different minigames:
	-- - Bank Robbery/Burglary -> Heist (crack the safe)
	-- - GTA -> Getaway (escape the cops)
	-- - Pickpocket -> QTE (quick reaction)
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	local minigameType = item.minigameType or "heist"  -- Default to heist
	
	-- Try to use the global Minigames module if available
	local MinigamesModule = game.ReplicatedStorage:FindFirstChild("Minigames")
	if MinigamesModule then
		local success, Minigames = pcall(function() return require(MinigamesModule) end)
		if success and Minigames and Minigames.new then
			-- Create minigames instance if needed
			if not self._minigamesInstance then
				local ok, mg = pcall(function() return Minigames.new(self.screenGui) end)
				if ok and mg then
					self._minigamesInstance = mg
				end
			end
			
			if self._minigamesInstance and self._minigamesInstance.play then
				log("Using Minigames module for crime:", minigameType)
				
				-- CRITICAL FIX: Add context for debate minigame (extortion)
				local crimeContext = nil
				local crimeTitle = nil
				-- CRITICAL FIX: Extortion removed - intimidation is now mafia-only operation
				-- Keep this for backwards compatibility in case old crime calls come through
				if minigameType == "debate" then
					crimeContext = "intimidation"
					crimeTitle = "😤 INTIMIDATION"
				end
				
				self._minigamesInstance:play(minigameType, function(won, stats)
					log("Crime minigame result - Won:", won)
					self:doCrimeWithBonus(item, won)
				end, {
					difficulty = item.risk and item.risk >= 60 and "hard" or "medium",
					context = crimeContext,
					title = crimeTitle,
				})
				return
			end
		end
	end
	
	-- Fallback to built-in tap minigame if Minigames module not available
	log("Falling back to built-in crime tap minigame")
	self.minigameType = "crime_tap"
	self.tapCount = 0
	self.tapGoal = item.id == "bank_robbery" and 30 or 20
	self.minigameActive = true

	-- Show tap elements, hide escape elements
	self.tapArea.Visible = true
	self.progressBg.Visible = true
	self.escapeGrid.Visible = false
	self.dirButtons.Visible = false

	-- Crime-specific minigame titles
	local title
	if item.id == "bank_robbery" then
		title = "🏦 TAP TO CRACK THE SAFE!"
	elseif item.id == "burglary" then
		title = "🏠 TAP TO BREAK IN!"
	elseif item.id == "gta" then
		title = "🚗 TAP TO HOTWIRE THE CAR!"
	elseif item.id == "pickpocket" then
		title = "👛 TAP AT THE RIGHT MOMENT!"
	else
		title = "🔓 TAP TO COMPLETE THE HEIST!"
	end

	self.minigameTitle.Text = title
	self.tapArea.Text = "TAP!"
	self.tapArea.BackgroundColor3 = C.Red
	self.progressFill.BackgroundColor3 = C.Red
	self.progressFill.Size = UDim2.new(0, 0, 1, 0)
	self.tapCounter.Text = "0 / " .. self.tapGoal
	
	local instructions = item.id == "bank_robbery" and "Crack the vault before security arrives!" or "Tap fast to complete the crime!"
	self.minigameInstructions.Text = instructions

	self.minigameOverlay.Visible = true
	self.minigameCard.Position = UDim2.new(0.5, 0, 0.5, 50)
	self.minigameCard.BackgroundTransparency = 1

	UI.tween(self.minigameCard, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 0
	})

	-- Timeout - shorter for crime (8 seconds - alarm triggered!)
	task.delay(8, function()
		if self.minigameActive and self.minigameOverlay.Visible and self.minigameType == "crime_tap" then
			self.minigameActive = false
			self:completeCrimeMinigame(self.tapCount >= self.tapGoal)
		end
	end)
end

function ActivitiesScreen:completeCrimeMinigame(success)
	log("=== CRIME MINIGAME COMPLETE ===")
	log("Success:", success)

	task.delay(0.3, function()
		self.minigameOverlay.Visible = false

		-- Reset UI elements
		self.escapeGrid.Visible = false
		self.dirButtons.Visible = false
		self.tapArea.Visible = true
		self.progressBg.Visible = true

		if success then
			-- Player completed the heist minigame - bonus success chance!
			log("Heist minigame success! Calling server with bonus...")
			self:doCrimeWithBonus(self.currentMinigameItem, true)
		else
			-- Player failed minigame - higher chance of getting caught
			log("Heist minigame failed! Calling server without bonus...")
			self:doCrimeWithBonus(self.currentMinigameItem, false)
		end
	end)
end

function ActivitiesScreen:doCrimeWithBonus(item, bonus)
	-- CRITICAL FIX: Enhanced action logging for debugging
	logAction("CRIME_MINIGAME", item.id, item.name, string.format("Bonus: %s", tostring(bonus)))
	
	log("=== COMMITTING CRIME (WITH MINIGAME RESULT) ===")
	log("Crime:", item.id, "Bonus:", bonus)

	if not CommitCrime then
		logWarn("CommitCrime remote not available!")
		self:showActivityResult(false, "Server not available", item, "Error")
		return
	end

	-- Pass bonus flag to server - indicates minigame success
	-- CRITICAL FIX: Add pcall protection
	local success, result = pcall(function()
		return CommitCrime:InvokeServer(item.id, bonus)
	end)
	log("Server response:", success and (result and "received" or "nil") or "error")

	if success and result then
		log("Success:", result.success, "Caught:", result.caught, "Message:", result.message)
		local emoji = result.caught and "🚔" or (result.success and "💰" or "❌")
		
		-- CRITICAL FIX: User complained about contradictory results!
		-- "CRIME SUCCESSFUL YOU PARTICIPATED IN A HEIST... AND GOT CAUGHT! EARNED $50K-500K +40 HEAT"
		-- The issue is showing the RANGE ($50K-500K) instead of ACTUAL amount earned
		-- Also contradictory text ("successful" + "got caught")
		-- Fix: Use server's message which has actual amounts, and create clean item copy
		local cleanItem = {
			id = item.id,
			name = item.name,
			emoji = item.emoji,
			risk = item.risk,
			-- CRITICAL FIX: Remove the 'reward' range and 'effect' text
			-- so it doesn't show "$50K-500K" after the crime is done
			reward = nil,
			effect = nil,
			-- If server returned actual money, store it for display
			actualEarnings = result.money,
		}
		
		-- ═══════════════════════════════════════════════════════════════════
		-- PLEA DEAL CHAIN POPUP SYSTEM
		-- When caught, show sequential popups: charges -> attorney -> plea deal
		-- Like superhero crisis event chain system
		-- ═══════════════════════════════════════════════════════════════════
		if result.caught and result.pleaDealChain and #result.pleaDealChain > 0 then
			log("=== PLEA DEAL CHAIN DETECTED ===")
			log("Chain steps:", #result.pleaDealChain)
			self:showPleaDealChain(result.pleaDealChain, result.pleaDealMeta, cleanItem)
			return
		end
		
		-- CRITICAL FIX: Build a clear, non-contradictory message
		local displayMessage = result.message
		if result.caught then
			-- Caught - don't say "successful" anywhere
			displayMessage = displayMessage or string.format("You got caught! Sentenced to prison.")
		elseif result.success and result.money then
			-- Success with actual earnings - show exact amount
			displayMessage = displayMessage or string.format("Crime succeeded! You got away with %s!", formatMoneyShort(result.money))
		end
		
		self:showActivityResult(result.success, displayMessage, cleanItem, emoji, result.caught)
	else
		logWarn("Server returned nil!")
		self:showActivityResult(false, "Server error", item, "Error")
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- PLEA DEAL CHAIN POPUP SYSTEM
-- Shows sequential popups when player is caught committing a crime:
-- 1. Criminal charges filed
-- 2. Attorney selection  
-- 3. Plea deal offer (accept/reject)
-- 4. Trial verdict (if rejected)
-- Works like superhero crisis event chains
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:showPleaDealChain(chain, meta, crimeItem)
	-- CRITICAL: Clean up any leftover state from previous chains
	self._inChainPopup = false
	if self._chainPopupConnection then
		self._chainPopupConnection:Disconnect()
		self._chainPopupConnection = nil
	end
	if self.resultModal and self.resultModal.shell then
		local old = self.resultModal.shell:FindFirstChild("ChainChoices")
		if not old then
			-- Check inside Card
			for _, child in ipairs(self.resultModal.shell:GetChildren()) do
				if child:IsA("Frame") and child.Name == "Card" then
					old = child:FindFirstChild("ChainChoices")
					break
				end
			end
		end
		if old then old:Destroy() end
	end
	
	if not chain or #chain == 0 then
		log("Empty plea deal chain, showing default result")
		self:showActivityResult(false, "You were caught and arrested!", crimeItem, "🚔", true)
		return
	end
	
	local currentStep = 1
	local selectedAttorney = "public"
	local attorneyCost = 0
	
	local ResolvePleaDeal = nil
	pcall(function()
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local remotes = ReplicatedStorage:FindFirstChild("LifeRemotes")
		if remotes then
			ResolvePleaDeal = remotes:FindFirstChild("ResolvePleaDeal")
		end
	end)
	
	local function showChainStep(stepIndex)
		local step = chain[stepIndex]
		if not step then
			log("No more chain steps at index:", stepIndex)
			return
		end
		
		log("Showing plea deal chain step:", stepIndex, "Title:", step.title)
		
		-- Build the event item for display
		local eventItem = {
			id = step.id or "plea_chain_" .. stepIndex,
			name = step.title or "Court Proceedings",
			emoji = step.emoji or "⚖️",
		}
		
		-- For the trial verdict step, we need server resolution first
		if step.isTrialStep then
			-- Resolve trial on server
			if ResolvePleaDeal then
				log("Resolving trial on server...")
				local trialSuccess, trialResult = pcall(function()
					return ResolvePleaDeal:InvokeServer({
						rejectedPlea = true,
						attorneyChoice = selectedAttorney,
						attorneyCost = attorneyCost,
					})
				end)
				
				-- CRITICAL: End chain mode before showing final result
				self._inChainPopup = false
				
				if trialSuccess and trialResult then
					log("Trial result:", trialResult.acquitted and "ACQUITTED" or "GUILTY")
					local verdictEmoji = trialResult.acquitted and "🎉" or "⚖️"
					local verdictText = trialResult.verdictText or trialResult.message or "The verdict has been reached."
					self:showActivityResult(trialResult.acquitted or false, verdictText, eventItem, verdictEmoji, not trialResult.acquitted)
				else
					self:showActivityResult(false, "The trial concluded. You were found guilty.", eventItem, "⚖️", true)
				end
			else
				self._inChainPopup = false
				self:showActivityResult(false, "The trial concluded.", eventItem, "⚖️", true)
			end
			return
		end
		
		-- Build choices for the popup
		local choiceTexts = {}
		for _, choice in ipairs(step.choices or {}) do
			table.insert(choiceTexts, choice.text)
		end
		
		-- If no choices, add default continue button
		if #choiceTexts == 0 then
			choiceTexts = { "Continue" }
		end
		
		-- Show the chain step as an activity result with choices
		-- Use a custom popup that supports multiple choices
		local text = step.text or ""
		
		-- Create and show the chain popup
		self:showChainPopup(step.title, step.emoji, text, choiceTexts, function(choiceIndex)
			local choice = step.choices and step.choices[choiceIndex]
			if not choice then
				log("No choice found at index:", choiceIndex)
				return
			end
			
			-- Track attorney selection
			if choice.selectedAttorney then
				selectedAttorney = choice.selectedAttorney
				if choice.attorneyCost then
					attorneyCost = choice.attorneyCost
				end
				log("Attorney selected:", selectedAttorney, "Cost:", attorneyCost)
			end
			
			-- Handle plea deal acceptance
			if choice.acceptedPlea then
				log("Player ACCEPTED plea deal")
				-- CRITICAL: End chain mode before showing final result
				self._inChainPopup = false
				if ResolvePleaDeal then
					local pleaSuccess, pleaResult = pcall(function()
						return ResolvePleaDeal:InvokeServer({
							acceptedPlea = true,
						})
					end)
					if pleaSuccess and pleaResult then
						self:showActivityResult(false, pleaResult.message or "Plea deal accepted.", eventItem, "⚖️", true)
					else
						self:showActivityResult(false, "Plea deal accepted. Proceeding to prison.", eventItem, "⚖️", true)
					end
				else
					self:showActivityResult(false, "Plea deal accepted.", eventItem, "⚖️", true)
				end
				return
			end
			
			-- Continue to next step if flagged
			if choice.continueChain and stepIndex < #chain then
				showChainStep(stepIndex + 1)
			else
				-- End of chain - reset flag
				log("End of plea deal chain")
				self._inChainPopup = false
			end
		end)
	end
	
	-- Start the chain!
	showChainStep(1)
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CHAIN POPUP - Uses the existing resultModal UI properly
-- Directly controls the modal's elements and visibility without calling
-- show()/hide() which have animation race conditions. Sets content,
-- manages choice buttons inside the card, and controls closeArea directly.
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:showChainPopup(title, emoji, text, choices, callback)
	log("=== SHOWING CHAIN POPUP ===")
	log("Title:", title, "Choices:", #choices)
	
	local modal = self.resultModal
	if not modal or not modal.closeArea then
		log("No result modal for chain popup")
		self._inChainPopup = false
		if callback then callback(1) end
		return
	end
	
	self._inChainPopup = true
	
	-- Clean up previous chain choice buttons
	if self._chainPopupConnection then
		self._chainPopupConnection:Disconnect()
		self._chainPopupConnection = nil
	end
	if modal.shell then
		local old = modal.shell:FindFirstChild("ChainChoices")
		if old then old:Destroy() end
	end
	
	-- Court/legal blue theme colors
	local accentColor = Color3.fromRGB(59, 130, 246)
	local accentDark = Color3.fromRGB(29, 78, 216)
	local accentPale = Color3.fromRGB(219, 234, 254)
	
	-- Set content on the existing modal elements
	if modal.shell then modal.shell.BackgroundColor3 = accentColor end
	if modal.shellStroke then modal.shellStroke.Color = accentDark end
	if modal.emojiFrame then modal.emojiFrame.BackgroundColor3 = accentPale end
	if modal.emojiLabel then modal.emojiLabel.Text = emoji or "⚖️" end
	if modal.titleLabel then
		modal.titleLabel.Text = title or "Court Proceedings"
		modal.titleLabel.TextColor3 = accentDark
	end
	if modal.messageLabel then modal.messageLabel.Text = text or "" end
	
	-- Hide the default OK button - we'll use our own choice buttons
	if modal.okButton then
		modal.okButton.Visible = false
	end
	
	-- Create choice buttons inside the card (using proper LayoutOrder)
	local choiceContainer = Instance.new("Frame")
	choiceContainer.Name = "ChainChoices"
	choiceContainer.Size = UDim2.new(1, 0, 0, 0)
	choiceContainer.AutomaticSize = Enum.AutomaticSize.Y
	choiceContainer.BackgroundTransparency = 1
	choiceContainer.LayoutOrder = 5 -- After message (LayoutOrder 3) and btnContainer (4)
	choiceContainer.ZIndex = 102
	choiceContainer.Parent = modal.shell:FindFirstChild("Card") or modal.shell
	
	-- Find the actual card to parent to (it's the inner white frame)
	for _, child in ipairs(modal.shell:GetChildren()) do
		if child:IsA("Frame") and child.Name == "Card" then
			choiceContainer.Parent = child
			break
		end
	end
	
	local choiceLayout = Instance.new("UIListLayout")
	choiceLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	choiceLayout.Padding = UDim.new(0, 8)
	choiceLayout.SortOrder = Enum.SortOrder.LayoutOrder
	choiceLayout.Parent = choiceContainer
	
	local connections = {}
	
	for i, choiceText in ipairs(choices) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.85, 0, 0, 44)
		btn.BackgroundColor3 = i == 1 and accentColor or Color3.fromRGB(107, 114, 128)
		btn.Text = choiceText
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 14
		btn.TextWrapped = true
		btn.ZIndex = 103
		btn.AutoButtonColor = true
		btn.LayoutOrder = i
		btn.Parent = choiceContainer
		UI.corner(btn, 10)
		
		local conn = btn.MouseButton1Click:Connect(function()
			-- Disconnect all choice button handlers
			for _, c in ipairs(connections) do
				pcall(function() c:Disconnect() end)
			end
			connections = {}
			
			-- Remove choice buttons
			choiceContainer:Destroy()
			
			-- Restore OK button
			if modal.okButton then
				modal.okButton.Visible = true
			end
			
			-- End chain mode
			self._inChainPopup = false
			
			-- Hide the modal directly (no animation call, just set invisible)
			if modal.closeArea then
				modal.closeArea.Visible = false
			end
			
			-- Fire callback
			if callback then
				callback(i)
			end
		end)
		table.insert(connections, conn)
	end
	
	-- Show the modal directly - set visible + position without show() animation
	-- This avoids any race conditions with the animation system
	if modal.closeArea then
		modal.closeArea.Visible = true
		modal.closeArea.BackgroundTransparency = 0.35
	end
	if modal.container then
		modal.container.Position = UDim2.fromScale(0.5, 0.5)
	end
	if modal.shell then
		modal.shell.BackgroundTransparency = 0
	end
	-- Find card and make it visible too
	for _, child in ipairs(modal.shell:GetChildren()) do
		if child:IsA("Frame") and child.Name == "Card" then
			child.BackgroundTransparency = 0
			break
		end
	end
	
	log("Chain popup displayed with", #choices, "choices")
end

function ActivitiesScreen:completeMinigame(success)
	log("=== MINIGAME COMPLETE ===")
	log("Type:", self.minigameType, "Success:", success)

	task.delay(0.3, function()
		self.minigameOverlay.Visible = false

		-- Reset UI elements
		self.escapeGrid.Visible = false
		self.dirButtons.Visible = false
		self.tapArea.Visible = true
		self.progressBg.Visible = true

		if self.minigameType == "escape" then
			-- Prison escape minigame
			if success then
				log("Escape successful! Calling server...")
				self:doPrisonActivityAfterMinigame(true)
			else
				log("Escape failed!")
				self:doPrisonActivityAfterMinigame(false)
			end
		else
			-- Tap minigame (fallback for when Minigames module not available)
			local item = self.currentMinigameItem
			
			-- ═══════════════════════════════════════════════════════════════════════════════
			-- CRITICAL FIX: Check if this is a MAFIA operation in fallback path too!
			-- User bug: "heist success still go to jail" - fallback path was calling doActivity
			-- Mafia operations MUST use DoMobOp even in the fallback tap minigame!
			-- ═══════════════════════════════════════════════════════════════════════════════
			local mafiaOpIds = {
				heist = true, intimidate = true, collect_protection = true,
				contraband_run = true, hit_job = true, recruit = true,
				bribe_cops = true, lay_low = true,
			}
			
			if item and mafiaOpIds[item.id] then
				log("MAFIA OPERATION (fallback path)! Routing to DoMobOp")
				local modifiers = {
					heistCompleted = item.id == "heist",
					heistSuccess = success and item.id == "heist",
					combatCompleted = item.id == "intimidate" or item.id == "hit_job",
					combatWon = success and (item.id == "intimidate" or item.id == "hit_job"),
				}
				
				local DoMobOp = game.ReplicatedStorage:WaitForChild("LifeRemotes"):FindFirstChild("DoMobOperation")
				if DoMobOp then
					local ok, result = pcall(function()
						return DoMobOp:InvokeServer(item.id, modifiers)
					end)
					
					if ok and result then
						if success and result.success then
							self:showActivityResult(true, result.message or "Operation successful!", item, "💰")
						elseif not success then
							self:showActivityResult(false, result.message or "The operation failed...", item, "💨")
						else
							local emoji = result.arrested and "🚔" or "❌"
							self:showActivityResult(false, result.message or "Something went wrong...", item, emoji)
						end
					else
						if success then
							self:showActivityResult(true, "Operation completed!", item, "💰")
						else
							self:showActivityResult(false, "Operation failed!", item, "💨")
						end
					end
				else
					if success then
						self:showActivityResult(true, "Success!", item, "💰")
					else
						self:showActivityResult(false, "Failed!", item, "😅")
					end
				end
			elseif success then
				self:doActivity(item, true)
			else
				-- CRITICAL FIX: Use BitLife-style result card
				self:showActivityResult(false, "You gave up halfway through. No gains today!", item, "😅")
			end
		end
	end)
end

function ActivitiesScreen:doPrisonActivityAfterMinigame(escaped)
	-- CRITICAL FIX: Enhanced action logging
	logAction("PRISON_ESCAPE_RESULT", "prison_escape", "Prison Escape", escaped and "SUCCESS" or "FAILED")
	
	log("=== PRISON ESCAPE MINIGAME RESULT ===")
	log("Escaped:", escaped)

	if not DoPrisonAction then
		logWarn("DoPrisonAction remote not available!")
		self:showActivityResult(false, "Server not available", {id = "prison_escape", name = "Prison Escape", emoji = "🚨"}, "Error")
		return
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX #804: Hide activities screen BEFORE showing escape result
	-- User complaint: "escape card shows behind activity screen, I had to close it"
	-- The result popup was appearing behind the ActivitiesScreen!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Hide the activities screen to prevent result showing behind it
	if self.mainFrame then
		self.mainFrame.Visible = false
	end
	if self.container then
		self.container.Visible = false
	end
	
	-- The server handles the actual escape logic, but we pass the minigame result
	if escaped then
		-- CRITICAL FIX: Add pcall protection
		local success, result = pcall(function()
			return DoPrisonAction:InvokeServer("prison_escape")
		end)
		if success and result then
			log("Server response:", result.success, result.message)
			-- CRITICAL FIX #804: Show the result card ON TOP of everything
			-- Create a high-ZIndex result popup
			local message = result.message or "🔓 ESCAPE SUCCESSFUL! Against all odds, you made it over the wall and into freedom!"
			self:showActivityResult(true, message, {id = "prison_escape", name = "Prison Escape", emoji = "🔓"}, "🔓", false)
			
			-- CRITICAL FIX: Update local state to reflect escape
			if self.state then
				self.state.InJail = false
				self.state.JailYearsLeft = 0
				if self.state.Flags then
					self.state.Flags.in_prison = nil
					self.state.Flags.incarcerated = nil
					self.state.Flags.escaped_prison = true
					self.state.Flags.on_the_run = true
				end
			end
		else
			self:showActivityResult(false, "Server error", {id = "prison_escape", name = "Prison Escape", emoji = "🚨"}, "Error")
		end
	else
		-- Player failed minigame - got caught
		-- Call server first to add time, THEN show the result
		-- CRITICAL FIX: Add pcall protection
		local callSuccess, serverResult = pcall(function()
			return DoPrisonAction:InvokeServer("prison_escape_failed")
		end)
		if callSuccess and serverResult then
			log("Server response for failed escape:", serverResult.success, serverResult.message)
			-- CRITICAL FIX: Use BitLife-style result card
			self:showActivityResult(false, serverResult.message or "You got caught trying to escape! More time added to your sentence.", {id = "prison_escape", name = "Prison Escape", emoji = "🚔"}, "🚔", true)
		else
			self:showActivityResult(false, "You got caught trying to escape! More time added to your sentence.", {id = "prison_escape", name = "Prison Escape", emoji = "🚔"}, "🚔", true)
		end
	end
end

-- Activities that should show full BitLife-style event cards
-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #BORING-1: Added Royal and Mafia activities to this list
-- User complaint: "activies in royalty tab inside activityscreen it just pops up saying u did bla bla"
-- User complaint: "ensure mafia and royalty tab works greatly and isnt boring"
-- Now these activities will show proper event cards with choices like regular activities!
-- ═══════════════════════════════════════════════════════════════════════════════
-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Only activities with proper templates should show event cards!
-- Activities without templates will show simple result popups instead
-- This prevents "generic" boring event cards that look half-baked
-- ═══════════════════════════════════════════════════════════════════════════════
FULL_EVENT_ACTIVITIES = {
	-- These ALL have matching templates in ActivityEventTemplates
	gym = true,
	meditate = true,
	party = true,
	study = true,
	read = true,
	vacation = true,
	nightclub = true,
	yoga = true,
	spa = true,
	run = true,
	concert = true,
	movies = true,
	martial_arts = true,
	beach = true,
	-- Medical activities with proper templates
	doctor = true,
	doctor_visit = true,
	dentist = true,
	therapist = true,
	hospital_treatment = true,
	get_surgery = true,
	chiropractor = true,
	-- CRITICAL FIX: ROYAL ACTIVITIES (no longer boring!)
	public_appearance = true,
	charity_visit = true,
	state_dinner = true,
	open_parliament = true,
	knight_ceremony = true,
	royal_wedding = true,
	military_review = true,
	charity_gala = true,
	royal_date = true,
	meet_the_family = true,
	royal_tour = true,
	proposal_planning = true,
	-- CRITICAL FIX: MAFIA ACTIVITIES (no longer boring!)
	collect_debts = true,
	run_numbers = true,
	do_hits = true,
	smuggle_goods = true,
	launder_money = true,
	intimidate = true,
	bribe_official = true,
	expand_territory = true,
	recruit_soldiers = true,
	mob_meeting = true,
	pick_fight = true,
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MISCHIEF/TROUBLE ACTIVITIES - Show event cards with consequences!
	-- User request: "have the trouble do cardresult popups too and can get u introuble"
	-- ═══════════════════════════════════════════════════════════════════════════════
	sneak_out = true,
	skip_class = true,
	party_crash = true,
	vandalize = true,
	bully = true,
	steal_parents_car = true,
	break_curfew = true,
	-- TOS-COMPLIANT: Removed drink_underage, added safe alternatives
	prank_call = true,
	pull_fire_alarm = true,
	food_fight = true,
	hack_school_wifi = true,
	toilet_paper_house = true,
	ring_doorbell_run = true,
	cheat_test = true,
	prank_sibling = true,
}

-- Combat event templates for fight activities
CombatEventTemplates = {
	pick_fight = {
		{
			title = "👊 Looking for Trouble",
			emoji = "👊",
			texts = {
				"You're feeling aggressive. Time to pick a fight...",
				"Your blood is boiling. You need to let off some steam.",
				"Someone is going to regret crossing you today.",
			},
			question = "Who do you confront?",
			choices = {
				{ text = "🤼 Someone at the club", feed = "You started a fight at the club!", triggersCombat = true, context = "club_fight" },
				{ text = "😤 A stranger on the street", feed = "You picked a fight with a random person!", triggersCombat = true, context = "street_random" },
				{ text = "🙅 Actually, never mind", feed = "You thought better of it." },
			},
		},
	},
	martial_arts = {
		{
			title = "🥋 Martial Arts Class",
			emoji = "🥋",
			texts = {
				"You arrived at the dojo for training.",
				"Time to practice your combat skills!",
				"The instructor pairs you with a sparring partner.",
			},
			choices = {
				{ text = "🥊 Practice sparring", feed = "You practiced your moves!", triggersCombat = true, context = "sparring" },
				{ text = "📚 Learn techniques", feed = "You focused on form and technique." },
				{ text = "💪 Conditioning only", feed = "You worked on your fitness." },
			},
		},
	},
}

function ActivitiesScreen:doActivity(item, bonus)
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: CLIENT-SIDE RATE LIMITING
	-- User bug: "THERES STILL MANY EVENTS LIKE MICHEIF ETC U CAN SPAM"
	-- Prevent rapid clicking on the client side for faster feedback (server also validates)
	-- ═══════════════════════════════════════════════════════════════════════════════
	local currentTime = tick()
	self._activityRateLimits = self._activityRateLimits or {
		lastActivityTime = 0,
		lastActivityId = nil,
	}
	
	-- Minimum 0.5 seconds between ANY activity
	local MIN_ACTIVITY_INTERVAL = 0.5
	local timeSinceLastActivity = currentTime - (self._activityRateLimits.lastActivityTime or 0)
	if timeSinceLastActivity < MIN_ACTIVITY_INTERVAL then
		log("Rate limited - clicking too fast")
		-- Show brief visual feedback instead of silently ignoring
		self:showQuickToast("Slow down! Please wait a moment before trying another activity.", 0.5)
		return
	end

	-- Minimum 1.5 seconds between SAME activity
	local MIN_SAME_ACTIVITY_INTERVAL = 1.5
	if self._activityRateLimits.lastActivityId == item.id and timeSinceLastActivity < MIN_SAME_ACTIVITY_INTERVAL then
		log("Rate limited - same activity clicked too soon")
		self:showQuickToast("Please wait a moment before trying this activity again.", 0.5)
		return
	end
	
	-- Update rate limit state
	self._activityRateLimits.lastActivityTime = currentTime
	self._activityRateLimits.lastActivityId = item.id
	
	-- CRITICAL FIX: Enhanced action logging for debugging
	logAction("ACTIVITY", item.id, item.name, string.format("Bonus: %s | Age: %d | Money: %d", 
		tostring(bonus or false), self:getAge(), self:getMoney()))
	
	log("=== DOING ACTIVITY ===")
	log("Activity ID:", item.id, "Name:", item.name, "Bonus:", bonus or false)
	log("Player Age:", self:getAge(), "Money:", self:getMoney())

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- INTERACTIVE CHOICE ACTIVITIES: Show choice popup before sending to server!
	-- This makes upgrades/service/cleaning feel like REAL choices, not just stat bumps.
	-- The client shows a modal, player picks an option, then we send the choice to server.
	-- ═══════════════════════════════════════════════════════════════════════════════
	local CHOICE_ACTIVITIES = {
		car_upgrade = {
			title = "⚡ Performance Upgrade",
			subtitle = "What do you want to upgrade?",
			choices = {
				{ id = "cheap", text = "🔧 Backyard Mechanic ($2,000)", desc = "Cheap ECU tune + air filter. 30% risk of damage!", color = Color3.fromRGB(234, 179, 8) },
				{ id = "normal", text = "🏪 Turbo Kit + Exhaust ($5,000)", desc = "Cold air intake, sport exhaust. Reliable power boost", color = Color3.fromRGB(59, 130, 246) },
				{ id = "premium", text = "⭐ Full Engine Build ($10,000)", desc = "Forged internals, big turbo. Maximum performance!", color = Color3.fromRGB(168, 85, 247) },
			},
		},
		car_maintenance = {
			title = "🔧 Car Service",
			subtitle = "What service do you need?",
			choices = {
				{ id = "oil_change", text = "🛢️ Oil Change ($80)", desc = "Synthetic oil + filter. Keeps engine healthy", color = Color3.fromRGB(234, 179, 8) },
				{ id = "full_service", text = "🔧 Full Service ($400)", desc = "Brakes, tires, fluids, belts - complete overhaul", color = Color3.fromRGB(59, 130, 246) },
				{ id = "diagnostic", text = "🔍 Engine Diagnostic ($150)", desc = "OBD2 scan to find hidden issues before they break", color = Color3.fromRGB(168, 85, 247) },
			},
		},
		car_customize = {
			title = "🎨 Style Your Ride",
			subtitle = "How do you want to stand out?",
			choices = {
				{ id = "wrap", text = "🎨 Custom Wrap ($1,500)", desc = "Matte Black, Carbon, Chrome Delete, Racing Stripes", color = Color3.fromRGB(234, 179, 8) },
				{ id = "wheels", text = "🛞 Wheels + Tint + LEDs ($2,500)", desc = "Forged rims, ceramic tint, underglow LEDs", color = Color3.fromRGB(59, 130, 246) },
				{ id = "full_kit", text = "🔥 Widebody Kit ($5,000)", desc = "Widebody fenders, big wing, diffuser - SHOW CAR", color = Color3.fromRGB(168, 85, 247) },
			},
		},
		home_cleaning = {
			title = "🧹 Clean Your Home",
			subtitle = "How thorough?",
			choices = {
				{ id = "quick", text = "⚡ Quick Tidy (Free)", desc = "Dishes, vacuum, 15 min", color = Color3.fromRGB(234, 179, 8) },
				{ id = "deep", text = "🧹 Deep Clean (Free)", desc = "Everything scrubbed, takes all day", color = Color3.fromRGB(59, 130, 246) },
				{ id = "hire", text = "🧑‍🔧 Hire Cleaner ($300)", desc = "Professional deep clean + pest prevention", color = Color3.fromRGB(168, 85, 247) },
			},
		},
		home_garden = {
			title = "🌱 Garden Time!",
			subtitle = "What do you want to plant?",
			choices = {
				{ id = "veggies", text = "🥕 Vegetables", desc = "Harvest for food ($) + health boost", color = Color3.fromRGB(34, 197, 94) },
				{ id = "flowers", text = "🌸 Flowers", desc = "Beautiful garden + happiness + looks", color = Color3.fromRGB(236, 72, 153) },
				{ id = "herbs", text = "🌿 Herbs", desc = "Cooking herbs + smarts + health", color = Color3.fromRGB(168, 85, 247) },
			},
		},
	}
	
	local choiceConfig = CHOICE_ACTIVITIES[item.id]
	if choiceConfig and bonus == nil then
		-- CRITICAL FIX: Reset rate limit when opening a choice modal!
		-- BUG: Clicking "Go" set the rate limit, then picking an option within 1.5s
		-- triggered "Please wait a moment" because it counted as clicking the same activity.
		-- Opening the choice menu is NOT doing the activity - only the final choice is.
		self._activityRateLimits.lastActivityTime = 0
		self._activityRateLimits.lastActivityId = nil
		-- Show choice modal - player picks, then we call doActivity again with the choice
		log("CHOICE ACTIVITY: Showing choices for", item.id)
		
		-- ═══════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: Match the existing resultModal pattern used throughout the app
		-- Uses same ZIndex range (98-103), same structure, same styling approach
		-- Matches ActivitiesScreen:createResultModal() and LifeClient ResultUI
		-- ═══════════════════════════════════════════════════════════════════════════
		
		-- Close/dim overlay (same pattern as resultModal)
		local overlay = Instance.new("TextButton")
		overlay.Name = "ChoiceModalOverlay"
		overlay.Size = UDim2.fromScale(1, 1)
		overlay.BackgroundColor3 = C.Black
		overlay.BackgroundTransparency = 0.45
		overlay.Text = ""
		overlay.AutoButtonColor = false
		overlay.ZIndex = 98
		overlay.Active = true  -- Block clicks through to underlying UI
		overlay.Parent = self.screenGui
		
		-- Container for centering
		local modalWidth = IS_TINY_PHONE and 280 or (IS_SMALL_PHONE and 300 or 340)
		local container = Instance.new("Frame")
		container.Name = "ChoiceModalContainer"
		container.Size = UDim2.new(0, modalWidth, 0, 0)
		container.AutomaticSize = Enum.AutomaticSize.Y
		container.AnchorPoint = Vector2.new(0.5, 0.5)
		container.Position = UDim2.fromScale(0.5, 0.5)
		container.BackgroundTransparency = 1
		container.ZIndex = 99
		container.Parent = overlay
		
		-- Colored shell border (matches resultModal pattern - accent color around card)
		local accentColor = (choiceConfig.choices[1] and choiceConfig.choices[1].color) or C.Blue
		local shell = Instance.new("Frame")
		shell.Name = "Shell"
		shell.Size = UDim2.new(1, 0, 0, 0)
		shell.AutomaticSize = Enum.AutomaticSize.Y
		shell.BackgroundColor3 = accentColor
		shell.ZIndex = 100
		shell.Parent = container
		UI.corner(shell, IS_TINY_PHONE and 16 or 22)
		
		local shellStroke = Instance.new("UIStroke")
		shellStroke.Color = accentColor
		shellStroke.Thickness = IS_TINY_PHONE and 1 or 2
		shellStroke.Transparency = 0.4
		shellStroke.Parent = shell
		
		-- Inner white card (matches resultModal)
		local cardMargin = IS_TINY_PHONE and 4 or 6
		local card = Instance.new("Frame")
		card.Name = "Card"
		card.Size = UDim2.new(1, -cardMargin * 2, 0, 0)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.Position = UDim2.new(0, cardMargin, 0, cardMargin)
		card.BackgroundColor3 = C.White
		card.ZIndex = 101
		card.Parent = shell
		UI.corner(card, IS_TINY_PHONE and 13 or 18)
		
		-- Card padding & layout
		local padH = IS_TINY_PHONE and 12 or 16
		local padV = IS_TINY_PHONE and 14 or 18
		UI.pad(card, padV, padV, padH, padH)
		
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, IS_TINY_PHONE and 8 or 10)
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = card
		
		-- Emoji circle (matches resultModal emojiFrame)
		local emojiSize = IS_TINY_PHONE and 48 or (IS_SMALL_PHONE and 54 or 64)
		local emojiFrame = Instance.new("Frame")
		emojiFrame.Size = UDim2.new(0, emojiSize, 0, emojiSize)
		emojiFrame.BackgroundColor3 = accentColor
		emojiFrame.BackgroundTransparency = 0.85
		emojiFrame.LayoutOrder = 1
		emojiFrame.ZIndex = 102
		emojiFrame.Parent = card
		UI.corner(emojiFrame, emojiSize / 2)
		
		local emojiLabel = Instance.new("TextLabel")
		emojiLabel.Size = UDim2.fromScale(1, 1)
		emojiLabel.BackgroundTransparency = 1
		emojiLabel.Font = Enum.Font.GothamBold
		emojiLabel.TextSize = IS_TINY_PHONE and 24 or 30
		emojiLabel.Text = item.emoji or "⚡"
		emojiLabel.ZIndex = 103
		emojiLabel.Parent = emojiFrame
		
		-- Title
		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, 0, 0, 0)
		title.AutomaticSize = Enum.AutomaticSize.Y
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBold
		title.TextSize = IS_TINY_PHONE and 16 or 18
		title.TextColor3 = C.Gray900 or Color3.fromRGB(17, 24, 39)
		title.Text = choiceConfig.title
		title.TextWrapped = true
		title.ZIndex = 102
		title.LayoutOrder = 2
		title.Parent = card
		
		-- Subtitle
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, 0, 0, 0)
		sub.AutomaticSize = Enum.AutomaticSize.Y
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.GothamMedium
		sub.TextSize = IS_TINY_PHONE and 12 or 13
		sub.TextColor3 = C.Gray500 or Color3.fromRGB(107, 114, 128)
		sub.Text = choiceConfig.subtitle
		sub.TextWrapped = true
		sub.ZIndex = 102
		sub.LayoutOrder = 3
		sub.Parent = card
		
		-- Choice buttons
		for choiceIdx, choice in ipairs(choiceConfig.choices) do
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, 0, 0, IS_TINY_PHONE and 52 or 60)
			btn.BackgroundColor3 = choice.color or C.Blue
			btn.AutoButtonColor = false
			btn.Text = ""
			btn.ZIndex = 102
			btn.LayoutOrder = 3 + choiceIdx
			btn.Parent = card
			UI.corner(btn, IS_TINY_PHONE and 10 or 12)
			
			-- Button inner layout for text + desc stacked
			local btnInnerLayout = Instance.new("UIListLayout")
			btnInnerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			btnInnerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			btnInnerLayout.Padding = UDim.new(0, 2)
			btnInnerLayout.Parent = btn
			UI.pad(btn, 6, 6, 10, 10)
			
			local btnText = Instance.new("TextLabel")
			btnText.Size = UDim2.new(1, 0, 0, 20)
			btnText.BackgroundTransparency = 1
			btnText.Font = Enum.Font.GothamBold
			btnText.TextSize = IS_TINY_PHONE and 13 or 14
			btnText.TextColor3 = C.White
			btnText.Text = choice.text
			btnText.TextWrapped = true
			btnText.ZIndex = 103
			btnText.Parent = btn
			
			local btnDesc = Instance.new("TextLabel")
			btnDesc.Size = UDim2.new(1, 0, 0, 14)
			btnDesc.BackgroundTransparency = 1
			btnDesc.Font = Enum.Font.Gotham
			btnDesc.TextSize = IS_TINY_PHONE and 10 or 11
			btnDesc.TextColor3 = C.White
			btnDesc.TextTransparency = 0.25
			btnDesc.Text = choice.desc
			btnDesc.TextWrapped = true
			btnDesc.ZIndex = 103
			btnDesc.Parent = btn
			
			btn.MouseButton1Click:Connect(function()
				overlay:Destroy()
				self:doActivity(item, { choiceId = choice.id })
			end)
		end
		
		-- Cancel button
		local cancelBtn = Instance.new("TextButton")
		cancelBtn.Size = UDim2.new(1, 0, 0, IS_TINY_PHONE and 34 or 40)
		cancelBtn.BackgroundColor3 = C.Gray200 or Color3.fromRGB(229, 231, 235)
		cancelBtn.Font = Enum.Font.GothamMedium
		cancelBtn.TextSize = IS_TINY_PHONE and 12 or 13
		cancelBtn.TextColor3 = C.Gray600 or Color3.fromRGB(75, 85, 99)
		cancelBtn.Text = "Cancel"
		cancelBtn.ZIndex = 102
		cancelBtn.LayoutOrder = 100
		cancelBtn.Parent = card
		UI.corner(cancelBtn, IS_TINY_PHONE and 8 or 10)
		
		cancelBtn.MouseButton1Click:Connect(function()
			overlay:Destroy()
		end)
		
		-- Also close on backdrop click
		overlay.MouseButton1Click:Connect(function()
			overlay:Destroy()
		end)
		
		-- Entrance animation (same as resultModal.show pattern)
		overlay.BackgroundTransparency = 1
		container.Position = UDim2.new(0.5, 0, 0.5, 30)
		UI.tween(overlay, TweenInfo.new(0.2), { BackgroundTransparency = 0.45 })
		UI.tween(container, TweenInfo.new(0.25, Enum.EasingStyle.Back), {
			Position = UDim2.fromScale(0.5, 0.5)
		})
		
		return -- Wait for player choice
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- COMBAT ACTIVITIES: Trigger the full combat minigame!
	-- Activities like "Pick a Fight" and "Club Fight" use the interactive combat system
	-- CRITICAL FIX: If bonus is already set (from hasMinigame callback), the minigame
	-- already ran - DON'T launch another combat! Just let it fall through to server call.
	-- BUG: pick_fight has BOTH isCombat=true AND hasMinigame=true, causing double popup.
	-- ═══════════════════════════════════════════════════════════════════════════════
	if item.isCombat and bonus == nil then
		log("COMBAT ACTIVITY DETECTED! Launching combat minigame for:", item.id)
		logAction("COMBAT_START", item.id, item.name, "Launching interactive combat minigame")
		
		-- Hide this screen first
		if self.hide then
			self:hide()
		end
		
		-- Determine combat context based on activity
		local combatContext = "street"
		if item.id == "club_fight" then
			combatContext = "club"
		elseif item.id == "martial_arts" then
			combatContext = "school"
		elseif item.id == "pick_fight" then
			combatContext = math.random() > 0.5 and "street" or "random"
		end
		
		-- Get minigames reference and start combat
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local MinigamesModule = ReplicatedStorage:FindFirstChild("Minigames")
		if MinigamesModule then
			local Minigames = require(MinigamesModule)
			local minigameInstance = Minigames.new(self.screenGui)
			
			log("Starting COMBAT minigame with context:", combatContext)
			minigameInstance:play("combat", function(won, combatResult)
				log("Combat result - Won:", won, "Stats:", combatResult)
				logAction("COMBAT_END", item.id, won and "VICTORY" or "DEFEAT", 
					string.format("Rounds: %d | Damage Dealt: %d | Damage Taken: %d", 
						combatResult.rounds or 0, combatResult.damageDealt or 0, combatResult.damageTaken or 0))
				
				-- Call server to process combat outcome
				local serverSuccess, serverResult = pcall(function()
					return DoActivity:InvokeServer(item.id, {
						isCombat = true,
						won = won,
						combatResult = combatResult,
					})
				end)
				
				-- Show result card
				local resultTitle = won and "🏆 Victory!" or "😵 Defeated!"
				local resultMessage = won 
					and "You won the fight! " .. (combatResult.technique or "")
					or "You lost the fight. " .. (combatResult.technique or "")
				
				if combatResult.escaped then
					resultTitle = "🏃 Escaped!"
					resultMessage = "You managed to run away from the fight."
				end
				
				-- Show proper result after combat
				self:show()
				self:showActivityResult(won, resultMessage, item, resultTitle)
			end, { 
				context = combatContext,
				difficulty = item.id == "martial_arts" and "weak" or "average"
			})
		else
			log("Minigames module not found! Falling back to server-only handling.")
			-- Fallback: Call server directly if minigames unavailable
			local success, result = pcall(function()
				return DoActivity:InvokeServer(item.id, bonus or false)
			end)
			if result then
				self:showActivityResult(result.success, result.message, item, result.success and "Done!" or "Failed")
			end
		end
		return
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- REGULAR ACTIVITIES: Standard server call with event cards
	-- ═══════════════════════════════════════════════════════════════════════════════
	if not DoActivity then
		logWarn("DoActivity remote not available!")
		self:showActivityResult(false, "Server not available", item, "Error")
		return
	end

	log("Invoking server DoActivity...")
	-- CRITICAL FIX: Add pcall protection for server calls
	local success, result = pcall(function()
		return DoActivity:InvokeServer(item.id, bonus or false)
	end)
	if not success then
		logWarn("DoActivity call failed:", result)
		self:showActivityResult(false, "Server error - " .. tostring(result), item, "Error")
		return
	end
	log("Server response:", result and "received" or "nil")

	if result then
		log("Success:", result.success, "Message:", result.message)
		
		-- CRITICAL FIX: Apply stat changes from server to local state immediately!
		-- User bug: "stats don't change after I complete activities"
		-- The server applies stats but they weren't syncing to client until age up!
		if result.statChanges and result.success then
			log("Applying stat changes to local state:", result.statChanges)
			local state = self.playerState or self.state
			if state then
				state.Stats = state.Stats or {}
				for stat, delta in pairs(result.statChanges) do
					if stat == "Money" or stat == "money" then
						state.Money = math.max(0, (state.Money or 0) + delta)
					elseif stat == "Health" or stat == "H" then
						-- CRITICAL FIX: Read current value from EITHER location (server uses state.Health, we use state.Stats.Health)
						local currentVal = state.Health or state.Stats.Health or 50
						local newVal = math.min(100, math.max(0, currentVal + delta))
						state.Stats.Health = newVal
						state.Health = newVal  -- Update BOTH locations!
						log("Health changed:", currentVal, "->", newVal, "(delta:", delta, ")")
					elseif stat == "Happiness" or stat == "Happy" then
						local currentVal = state.Happiness or state.Stats.Happiness or 50
						local newVal = math.min(100, math.max(0, currentVal + delta))
						state.Stats.Happiness = newVal
						state.Happiness = newVal
						log("Happiness changed:", currentVal, "->", newVal, "(delta:", delta, ")")
					elseif stat == "Smarts" then
						local currentVal = state.Smarts or state.Stats.Smarts or 50
						local newVal = math.min(100, math.max(0, currentVal + delta))
						state.Stats.Smarts = newVal
						state.Smarts = newVal
						log("Smarts changed:", currentVal, "->", newVal, "(delta:", delta, ")")
					elseif stat == "Looks" then
						local currentVal = state.Looks or state.Stats.Looks or 50
						local newVal = math.min(100, math.max(0, currentVal + delta))
						state.Stats.Looks = newVal
						state.Looks = newVal
						log("Looks changed:", currentVal, "->", newVal, "(delta:", delta, ")")
					end
				end
				-- CRITICAL FIX: Update money from cost on client too!
				-- The server deducted it but we need to reflect it locally immediately
				if result.cost and result.cost > 0 then
					state.Money = math.max(0, (state.Money or 0) - result.cost)
				end
				
				-- Update UI to reflect the new stats
				if self.updateInfoBar then
					self:updateInfoBar()
				end
				
				-- CRITICAL FIX: Notify LifeClient to refresh main stat bars!
				-- User bug: "stats don't change after I complete activities"
				if self.onStatsChanged then
					self.onStatsChanged()
				end
			end
		end
		
		-- CRITICAL FIX: Use full BitLife-style event cards for supported activities
		-- These show as proper popups in the main UI like real BitLife events
		if result.success and FULL_EVENT_ACTIVITIES and FULL_EVENT_ACTIVITIES[item.id] and self.onShowEventCard then
			self:showActivityEventCard(item.id, result.success, result.message, item)
		else
			-- Fall back to in-screen result modal for other activities
			-- CRITICAL FIX: Pass stat changes to result popup so player sees what they gained!
			self:showActivityResult(result.success, result.message, item, result.success and "Done!" or "Failed", false, result.statChanges)
		end
	else
		logWarn("Server returned nil!")
		self:showActivityResult(false, "Server error - no response", item, "Error")
	end
end

function ActivitiesScreen:doCrime(item)
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: CLIENT-SIDE RATE LIMITING FOR CRIMES
	-- Prevent rapid crime clicking exploitation
	-- ═══════════════════════════════════════════════════════════════════════════════
	local currentTime = tick()
	self._crimeRateLimits = self._crimeRateLimits or {
		lastCrimeTime = 0,
		lastCrimeId = nil,
	}
	
	-- Minimum 1.5 seconds between ANY crime
	local MIN_CRIME_INTERVAL = 1.5
	local timeSinceLastCrime = currentTime - (self._crimeRateLimits.lastCrimeTime or 0)
	if timeSinceLastCrime < MIN_CRIME_INTERVAL then
		log("Rate limited - crime clicking too fast")
		self:showQuickToast("Slow down, criminal! Wait a moment before your next move.", 0.5)
		return
	end

	-- Minimum 3 seconds between SAME crime
	local MIN_SAME_CRIME_INTERVAL = 3.0
	if self._crimeRateLimits.lastCrimeId == item.id and timeSinceLastCrime < MIN_SAME_CRIME_INTERVAL then
		log("Rate limited - same crime clicked too soon")
		self:showQuickToast("Lay low for a moment before trying this crime again...", 0.5)
		return
	end
	
	-- Update rate limit state
	self._crimeRateLimits.lastCrimeTime = currentTime
	self._crimeRateLimits.lastCrimeId = item.id
	
	-- CRITICAL FIX: Enhanced action logging for debugging
	logAction("CRIME", item.id, item.name, string.format("Risk: %d%% | Age: %d | Money: %d", 
		item.risk or 0, self:getAge(), self:getMoney()))
	
	log("=== COMMITTING CRIME ===")
	log("Crime ID:", item.id, "Name:", item.name, "Risk:", item.risk)
	log("Player Age:", self:getAge(), "Money:", self:getMoney())

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- COMBAT-BASED CRIMES: Trigger full combat minigame for assault/mugging
	-- ═══════════════════════════════════════════════════════════════════════════════
	if item.isCombat then
		log("COMBAT CRIME DETECTED! Launching combat minigame for:", item.id)
		logAction("COMBAT_CRIME_START", item.id, item.name, "Launching combat for crime")
		
		-- Hide this screen first
		if self.hide then
			self:hide()
		end
		
		-- Determine combat context based on crime
		local combatContext = "street"
		if item.id == "assault" then
			combatContext = "revenge"
		elseif item.id == "mugging" then
			combatContext = "defense" -- Victim might fight back
		end
		
		-- Get minigames reference and start combat
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local MinigamesModule = ReplicatedStorage:FindFirstChild("Minigames")
		if MinigamesModule then
			local Minigames = require(MinigamesModule)
			local minigameInstance = Minigames.new(self.screenGui)
			
			log("Starting COMBAT minigame for crime:", item.id, "context:", combatContext)
			minigameInstance:play("combat", function(won, combatResult)
				log("Combat crime result - Won:", won)
				logAction("COMBAT_CRIME_END", item.id, won and "VICTORY" or "DEFEAT", 
					string.format("Rounds: %d | Crime: %s", combatResult.rounds or 0, item.id))
				
				-- Call server to process combat crime outcome
				local serverSuccess, serverResult = pcall(function()
					return CommitCrime:InvokeServer(item.id, {
						isCombat = true,
						won = won,
						combatResult = combatResult,
					})
				end)
				
				-- Determine result
				local crimeSuccess = won and not combatResult.escaped
				local resultTitle
				local resultMessage
				local emoji
				
				if combatResult.escaped then
					resultTitle = "🏃 Ran Away!"
					resultMessage = "You fled the scene before completing the crime."
					emoji = "🏃"
				elseif won then
					-- Won the fight - crime potentially successful
					if serverResult and serverResult.success then
						resultTitle = "💰 Crime Successful!"
						resultMessage = serverResult.message or "You got away with it!"
						emoji = "💰"
					elseif serverResult and serverResult.caught then
						resultTitle = "🚔 Caught!"
						resultMessage = serverResult.message or "The cops showed up!"
						emoji = "🚔"
					else
						resultTitle = "👊 Assault Complete"
						resultMessage = "You beat them down."
						emoji = "👊"
					end
				else
					-- Lost the fight - GOT KNOCKED OUT!
					-- CRITICAL FIX: Show proper "knocked out" message with health loss
					-- User feedback: "I GOT KNOCKED OUT AND IT SAID CRIME SUCCESSFUL INSTEAD OF BE LIKE DAMN EMBARESSING"
					if serverResult and serverResult.knockedOut then
						-- Server confirmed knockout - use server message which includes health loss
						resultTitle = "😵 Knocked Out!"
						resultMessage = serverResult.message or "They knocked you out cold!"
						if serverResult.healthLost then
							resultMessage = resultMessage .. string.format("\n\n💔 -%d Health", serverResult.healthLost)
						end
						if serverResult.caught then
							emoji = "🚔"
						else
							emoji = "😵"
						end
					else
						-- Fallback if server didn't send knockedOut flag
						resultTitle = "😵 Humiliating Defeat!"
						resultMessage = "Your victim fought back and knocked you out! That's embarrassing..."
						if serverResult and serverResult.caught then
							resultMessage = resultMessage .. "\n\n🚔 And the cops got you too!"
							emoji = "🚔"
						else
							emoji = "😵"
						end
					end
				end
				
				-- Show proper result after combat
				-- CRITICAL FIX: Use server's success value for display, NOT just combat win
				-- If knocked out, crimeSuccess must be false even if server somehow says success
				local actualSuccess = crimeSuccess and not (serverResult and serverResult.knockedOut)
				self:show()
				
				-- PLEA DEAL CHAIN: Check if caught with plea deal chain data
				if serverResult and serverResult.caught and serverResult.pleaDealChain and #serverResult.pleaDealChain > 0 then
					log("=== PLEA DEAL CHAIN (COMBAT CRIME) ===")
					self:showPleaDealChain(serverResult.pleaDealChain, serverResult.pleaDealMeta, item)
				else
					self:showActivityResult(actualSuccess, resultMessage, item, emoji, serverResult and serverResult.caught)
				end
			end, { 
				context = combatContext,
				difficulty = item.id == "mugging" and "weak" or "average" -- Mugging targets are usually weaker
			})
		else
			log("Minigames module not found! Falling back to server-only handling.")
			-- Fallback to regular crime handling
			local success, result = pcall(function()
				return CommitCrime:InvokeServer(item.id)
			end)
			if result then
				self:show()
				-- PLEA DEAL CHAIN: Check for chain data in fallback path too
				if result.caught and result.pleaDealChain and #result.pleaDealChain > 0 then
					self:showPleaDealChain(result.pleaDealChain, result.pleaDealMeta, item)
				else
					self:showActivityResult(result.success, result.message, item, result.caught and "🚔" or "💰", result.caught)
				end
			end
		end
		return
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- REGULAR CRIMES: Standard server call
	-- ═══════════════════════════════════════════════════════════════════════════════
	if not CommitCrime then
		logWarn("CommitCrime remote not available!")
		self:showActivityResult(false, "Server not available", item, "Error")
		return
	end

	log("Invoking server CommitCrime...")
	-- CRITICAL FIX: Add pcall protection for server calls
	local success, result = pcall(function()
		return CommitCrime:InvokeServer(item.id)
	end)
	if not success then
		logWarn("CommitCrime call failed:", result)
		self:showActivityResult(false, "Server error - " .. tostring(result), item, "Error")
		return
	end
	log("Server response:", result and "received" or "nil")

	if result then
		log("Success:", result.success, "Caught:", result.caught, "Message:", result.message)
		local emoji = result.caught and "🚔" or (result.success and "💰" or "❌")
		-- CRITICAL FIX: Create clean item without reward range/effect for crime result
		-- User complained: "EARNED $50K-500K" showing instead of actual amount
		local cleanItem = {
			id = item.id,
			name = item.name,
			emoji = item.emoji,
			risk = item.risk,
			reward = nil, -- Remove range like "$10K-500K"
			effect = nil, -- Remove effect text like "+40 Heat"
			actualEarnings = result.money,
		}
		
		-- PLEA DEAL CHAIN: Check if caught with plea deal chain data
		if result.caught and result.pleaDealChain and #result.pleaDealChain > 0 then
			log("=== PLEA DEAL CHAIN (REGULAR CRIME) ===")
			self:showPleaDealChain(result.pleaDealChain, result.pleaDealMeta, cleanItem)
		else
			self:showActivityResult(result.success, result.message, cleanItem, emoji, result.caught)
		end
	else
		logWarn("Server returned nil!")
		self:showActivityResult(false, "Server error - no response", item, "Error")
	end
end

function ActivitiesScreen:doPrisonActivity(item)
	-- CRITICAL FIX: Enhanced action logging for debugging
	logAction("PRISON", item.id, item.name, string.format("Money: %d | Years Left: %d", 
		self:getMoney(), self:getJailYearsLeft() or 0))
	
	log("=== DOING PRISON ACTIVITY ===")
	log("Prison Activity ID:", item.id, "Name:", item.name)
	log("Player Money:", self:getMoney())

	-- Prison escape has a minigame!
	if item.id == "prison_escape" then
		log("Starting prison escape minigame...")
		self:showEscapeMinigame()
		return
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Prison Workout and other mash minigame activities
	-- User complaint: "IN JAIL I CANT DO EXCERSISE IT SAYS JAILED"
	-- Prison workout should have a tap/mash minigame!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if item.id == "prison_workout" and item.hasMinigame then
		log("Starting prison workout mash minigame...")
		
		-- Get minigames module
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local MinigamesModule = ReplicatedStorage:FindFirstChild("Minigames")
		if MinigamesModule then
			local Minigames = require(MinigamesModule)
			local minigameInstance = Minigames.new(self.screenGui)
			
			-- Start mash minigame for workout
			minigameInstance:play("mash", function(won, stats)
				log("Prison workout result - Won:", won)
				
				-- Call server with result
				local serverSuccess, serverResult = pcall(function()
					return DoPrisonAction:InvokeServer(item.id, {
						minigameCompleted = true,
						minigameWon = won,
					})
				end)
				
				-- Show result
				if won then
					self:showActivityResult(true, "💪 Great workout! You're getting buff in the yard!", item, "💪")
				else
					self:showActivityResult(false, "You gave up on your workout... try harder next time!", item, "😅")
				end
			end, {
				title = "💪 Prison Yard Workout",
				instruction = "Tap fast to pump iron!",
				targetTaps = 20, -- CRITICAL FIX: Reduced from 30 - easier for all ages
				timeLimit = 8,
			})
		else
			-- Fallback: just call server directly if minigames not available
			log("Minigames not available, calling server directly for workout")
			local success, result = pcall(function()
				return DoPrisonAction:InvokeServer(item.id)
			end)
			if result then
				self:showActivityResult(result.success, result.message or "You worked out in the yard!", item, "💪")
			end
		end
		return
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PRISON COMBAT ACTIVITIES: Join crew, riot, fight - use combat minigame!
	-- ═══════════════════════════════════════════════════════════════════════════════
	if item.isCombat or item.id == "prison_crew" or item.id == "prison_riot" then
		log("PRISON COMBAT ACTIVITY DETECTED! Launching combat minigame for:", item.id)
		logAction("PRISON_COMBAT_START", item.id, item.name, "Launching prison combat")
		
		-- Hide this screen
		if self.hide then
			self:hide()
		end
		
		-- Prison combat context
		local combatContext = "prison"
		local combatDifficulty = "strong" -- Prison inmates are tough
		
		if item.id == "prison_crew" then
			combatDifficulty = "trained" -- Gang initiation is brutal
		elseif item.id == "prison_riot" then
			combatDifficulty = "average"
		end
		
		-- Get minigames and start combat
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local MinigamesModule = ReplicatedStorage:FindFirstChild("Minigames")
		if MinigamesModule then
			local Minigames = require(MinigamesModule)
			local minigameInstance = Minigames.new(self.screenGui)
			
			log("Starting PRISON COMBAT minigame:", item.id, "difficulty:", combatDifficulty)
			minigameInstance:play("combat", function(won, combatResult)
				log("Prison combat result - Won:", won)
				logAction("PRISON_COMBAT_END", item.id, won and "VICTORY" or "DEFEAT", 
					string.format("Rounds: %d | Activity: %s", combatResult.rounds or 0, item.id))
				
				-- Call server with combat result
				local serverSuccess, serverResult = pcall(function()
					return DoPrisonAction:InvokeServer(item.id, {
						combatCompleted = true,
						combatWon = won,
						combatResult = combatResult,
					})
				end)
				
				-- Determine result
				local resultTitle
				local resultMessage
				local emoji
				
				if item.id == "prison_crew" then
					if won then
						resultTitle = "⛓️ Earned Your Place!"
						resultMessage = "You proved yourself in the yard. You're now part of the crew."
						emoji = "⛓️"
					else
						resultTitle = "😵 Initiation Failed"
						resultMessage = "You got beat down. The crew doesn't want weaklings."
						emoji = "😵"
					end
				elseif item.id == "prison_riot" then
					if won then
						resultTitle = "🔥 Riot Success!"
						resultMessage = serverResult and serverResult.message or "The riot went off! Chaos erupted!"
						emoji = "🔥"
					else
						resultTitle = "🚔 Riot Crushed"
						resultMessage = "Guards put down the riot. You're in solitary now."
						emoji = "🚔"
					end
				else
					resultTitle = won and "👊 Victory" or "😵 Beaten"
					resultMessage = won and "You won the prison fight!" or "You got beat up in the yard."
					emoji = won and "👊" or "😵"
				end
				
				-- Apply server result if available
				if serverSuccess and serverResult then
					if serverResult.message then
						resultMessage = serverResult.message
					end
					if serverResult.caught or serverResult.extraTime then
						resultMessage = resultMessage .. " Guards added time to your sentence!"
						emoji = "🚔"
					end
				end
				
				-- Show result
				self:show()
				self:showActivityResult(won, resultMessage, item, emoji)
			end, {
				context = combatContext,
				difficulty = combatDifficulty,
			})
		else
			log("Minigames not available, falling back to server")
			self:show()
			local success, result = pcall(function()
				return DoPrisonAction:InvokeServer(item.id)
			end)
			if result then
				self:showActivityResult(result.success, result.message, item, result.success and "✅" or "❌")
			end
		end
		return
	end

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- REGULAR PRISON ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	if not DoPrisonAction then
		logWarn("DoPrisonAction remote not available!")
		self:showActivityResult(false, "Server not available", item, "Error")
		return
	end

	log("Invoking server DoPrisonAction...")
	-- CRITICAL FIX: Add pcall protection for server calls
	local success, result = pcall(function()
		return DoPrisonAction:InvokeServer(item.id)
	end)
	if not success then
		logWarn("DoPrisonAction call failed:", result)
		self:showActivityResult(false, "Server error - " .. tostring(result), item, "Error")
		return
	end
	log("Server response:", result and "received" or "nil")

	if result then
		log("Success:", result.success, "Message:", result.message)
		local emoji = result.success and "✅" or "❌"
		if item.id == "prison_snitch" then emoji = result.success and "🤫" or "😱" end
		if item.id == "prison_workout" then emoji = result.success and "💪" or "❌" end
		if item.id == "prison_study" then emoji = result.success and "📚" or "❌" end
		-- CRITICAL FIX: Use proper BitLife-style prison activity result card
		self:showActivityResult(result.success, result.message, item, emoji)
	else
		logWarn("Server returned nil!")
		self:showActivityResult(false, "Server error - no response", item, "Error")
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #88: ROYAL ACTIVITIES TAB
-- Activities specific to players who are royalty (have royalty gamepass + is_royalty)
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateRoyal()
	self:updateInfoBar()
	
	local royalState = self.playerState and self.playerState.RoyalState or {}
	local isMonarch = royalState.isMonarch
	local popularity = royalState.popularity or 50
	local countryName = royalState.countryName or "Kingdom"
	-- CRITICAL FIX #KID-FRIENDLY-ROYAL-10: Kid-friendly default title
	-- CRITICAL FIX: Apply gender-aware title - "King/Queen" becomes "King" or "Queen" based on gender
	local defaultTitle = isMonarch and (self:getGender() == "Female" and "Queen" or "King") or "Royal"
	local title = royalState.title or defaultTitle
	-- Also convert any existing dual-gender title
	title = self:getGenderAwareTitle(title)
	
	-- Royal status header
	local headerCard = Instance.new("Frame")
	headerCard.Size = UDim2.new(1, 0, 0, 100)
	headerCard.BackgroundColor3 = Color3.fromRGB(218, 165, 32) -- Gold
	headerCard.LayoutOrder = 0
	headerCard.ZIndex = 82
	headerCard.Parent = self.contentScroll
	UI.corner(headerCard, 18)
	
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 55, 0, 55)
	iconFrame.Position = UDim2.new(0, 16, 0.5, -27.5)
	iconFrame.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
	iconFrame.ZIndex = 83
	iconFrame.Parent = headerCard
	UI.corner(iconFrame, 12)
	
	local headerIcon = Instance.new("TextLabel")
	headerIcon.Size = UDim2.fromScale(1, 1)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Font = F.Body or Enum.Font.Gotham
	headerIcon.TextSize = 32
	headerIcon.Text = isMonarch and "👑" or "🏰"
	headerIcon.ZIndex = 84
	headerIcon.Parent = iconFrame
	
	local headerText = Instance.new("TextLabel")
	headerText.Size = UDim2.new(1, -85, 0, 26)
	headerText.Position = UDim2.new(0, 80, 0, 14)
	headerText.BackgroundTransparency = 1
	headerText.Font = F.Title or Enum.Font.GothamBold
	headerText.TextSize = 18
	headerText.TextColor3 = C.White
	headerText.TextXAlignment = Enum.TextXAlignment.Left
	headerText.Text = title .. " of " .. countryName
	headerText.ZIndex = 83
	headerText.Parent = headerCard
	
	local popBadge = Instance.new("Frame")
	popBadge.Size = UDim2.new(0, 140, 0, 26)
	popBadge.Position = UDim2.new(0, 80, 0, 42)
	popBadge.BackgroundColor3 = Color3.fromRGB(255, 255, 200)
	popBadge.ZIndex = 83
	popBadge.Parent = headerCard
	UI.pill(popBadge)
	
	local popText = Instance.new("TextLabel")
	popText.Size = UDim2.fromScale(1, 1)
	popText.BackgroundTransparency = 1
	popText.Font = F.Medium or Enum.Font.GothamMedium
	popText.TextSize = 12
	popText.TextColor3 = Color3.fromRGB(139, 69, 19)
	popText.Text = "👥 Popularity: " .. popularity .. "%"
	popText.ZIndex = 84
	popText.Parent = popBadge
	
	-- Royal duties section
	-- CRITICAL FIX #107: Added minAge to all items to prevent nil comparison error
	-- CRITICAL FIX: Show actual stat numbers! User complaint: "+Popularity" not "+5 Popularity"
	local RoyalDuties = {
		{ id = "public_appearance", name = "Public Appearance", emoji = "📸", effect = "+5 Popularity", cost = 0, minAge = 5 },
		{ id = "charity_visit", name = "Visit Charity", emoji = "❤️", effect = "+8 Popularity +3 Happiness", cost = 10000, minAge = 8 },
		{ id = "state_dinner", name = "Host State Dinner", emoji = "🍽️", effect = "+10 Diplomacy", cost = 50000, minAge = 18 },
		{ id = "open_parliament", name = "Open Parliament", emoji = "🏛️", effect = "+15 Respect +5 Popularity", cost = 0, monarchOnly = true, minAge = 21 },
		{ id = "knight_ceremony", name = "Knight Someone", emoji = "⚔️", effect = "+8 Popularity +5 Respect", cost = 0, monarchOnly = true, minAge = 21 },
		{ id = "royal_wedding", name = "Attend Royal Wedding", emoji = "💒", effect = "+5 Happiness +3 Popularity", cost = 0, minAge = 5 },
		{ id = "military_review", name = "Military Review", emoji = "🎖️", effect = "+6 Popularity +3 Respect", cost = 0, minAge = 16 },
		{ id = "charity_gala", name = "Host Charity Gala", emoji = "🎭", effect = "+12 Popularity +5 Fame", cost = 100000, minAge = 18 },
		{ id = "ribbon_cutting", name = "Ribbon Cutting", emoji = "✂️", effect = "+4 Popularity", cost = 0, minAge = 10 },
		{ id = "hospital_visit", name = "Visit Hospital", emoji = "🏥", effect = "+6 Popularity +5 Happiness", cost = 0, minAge = 10 },
		{ id = "school_visit", name = "Visit Schools", emoji = "🏫", effect = "+5 Popularity +3 Smarts", cost = 0, minAge = 10 },
		{ id = "royal_address", name = "National Address", emoji = "📺", effect = "+10 Popularity +5 Respect", cost = 0, monarchOnly = true, minAge = 21 },
		{ id = "diplomatic_reception", name = "Diplomatic Reception", emoji = "🤝", effect = "+8 Diplomacy +4 Popularity", cost = 25000, minAge = 18 },
		{ id = "environmental_campaign", name = "Environmental Campaign", emoji = "🌿", effect = "+7 Popularity +4 Happiness", cost = 50000, minAge = 16 },
		{ id = "trooping_colour", name = "Trooping the Colour", emoji = "🏇", effect = "+10 Popularity +5 Respect", cost = 0, monarchOnly = true, minAge = 21 },
		{ id = "christmas_speech", name = "Royal Christmas Speech", emoji = "🎄", effect = "+8 Popularity +5 Happiness", cost = 0, monarchOnly = true, minAge = 21 },
		{ id = "award_honours", name = "Award Honours", emoji = "🏅", effect = "+6 Popularity +8 Respect", cost = 0, monarchOnly = true, minAge = 21 },
		{ id = "royal_garden_party_duty", name = "Garden Party", emoji = "🌹", effect = "+5 Popularity +4 Happiness", cost = 30000, minAge = 16 },
	}
	
	local section = Instance.new("Frame")
	section.Name = "RoyalDutiesSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)
	
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section
	
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section
	
	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 120, 0, 32)
	badge.BackgroundColor3 = Color3.fromRGB(218, 165, 32)
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)
	
	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button or Enum.Font.GothamBold
	badgeLabel.TextSize = 14
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = "👑 Royal Duties"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge
	
	for i, duty in ipairs(RoyalDuties) do
		if not duty.monarchOnly or isMonarch then
			self:createActivityCard(section, duty, i, Color3.fromRGB(218, 165, 32), Color3.fromRGB(255, 248, 220))
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════
	-- STORY PATH ACTIVITIES: Add Royal path activities if active
	-- ═══════════════════════════════════════════════════════════════════════════
	local activePath = self:getActiveStoryPath()
	if activePath == "royal" or activePath == "royal_born" then
		self:createPathActivitiesSection(activePath, 10)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: DATING ROYALTY ACTIVITIES TAB
-- Activities for players dating a royal (before becoming royalty themselves)
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateDatingRoyal()
	self:updateInfoBar()
	
	local flags = self.playerState and self.playerState.Flags or {}
	local relationships = self.playerState and self.playerState.Relationships or {}
	local partner = relationships.partner or {}
	local partnerName = partner.name or "Royal Partner"
	local royalCountry = partner.royalCountry or "European Kingdom"
	
	-- Dating Royal status header
	local headerCard = Instance.new("Frame")
	headerCard.Size = UDim2.new(1, 0, 0, 110)
	headerCard.BackgroundColor3 = Color3.fromRGB(218, 165, 32) -- Gold
	headerCard.LayoutOrder = 0
	headerCard.ZIndex = 82
	headerCard.Parent = self.contentScroll
	UI.corner(headerCard, 18)
	
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 55, 0, 55)
	iconFrame.Position = UDim2.new(0, 16, 0.5, -27.5)
	iconFrame.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
	iconFrame.ZIndex = 83
	iconFrame.Parent = headerCard
	UI.corner(iconFrame, 12)
	
	local headerIcon = Instance.new("TextLabel")
	headerIcon.Size = UDim2.fromScale(1, 1)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Font = F.Body or Enum.Font.Gotham
	headerIcon.TextSize = 32
	headerIcon.Text = "💕"
	headerIcon.ZIndex = 84
	headerIcon.Parent = iconFrame
	
	local headerText = Instance.new("TextLabel")
	headerText.Size = UDim2.new(1, -85, 0, 26)
	headerText.Position = UDim2.new(0, 80, 0, 14)
	headerText.BackgroundTransparency = 1
	headerText.Font = F.Title or Enum.Font.GothamBold
	headerText.TextSize = 16
	headerText.TextColor3 = C.White
	headerText.TextXAlignment = Enum.TextXAlignment.Left
	headerText.Text = "Dating " .. partnerName
	headerText.ZIndex = 83
	headerText.Parent = headerCard
	
	local statusBadge = Instance.new("Frame")
	statusBadge.Size = UDim2.new(0, 160, 0, 26)
	statusBadge.Position = UDim2.new(0, 80, 0, 44)
	statusBadge.BackgroundColor3 = Color3.fromRGB(255, 255, 200)
	statusBadge.ZIndex = 83
	statusBadge.Parent = headerCard
	UI.pill(statusBadge)
	
	local statusText = Instance.new("TextLabel")
	statusText.Size = UDim2.fromScale(1, 1)
	statusText.BackgroundTransparency = 1
	statusText.Font = F.Medium or Enum.Font.GothamMedium
	statusText.TextSize = 11
	statusText.TextColor3 = Color3.fromRGB(139, 69, 19)
	statusText.Text = "👑 Royal Romance in Progress!"
	statusText.ZIndex = 84
	statusText.Parent = statusBadge
	
	local tipText = Instance.new("TextLabel")
	tipText.Size = UDim2.new(1, -85, 0, 20)
	tipText.Position = UDim2.new(0, 80, 0, 76)
	tipText.BackgroundTransparency = 1
	tipText.Font = F.Body or Enum.Font.Gotham
	tipText.TextSize = 11
	tipText.TextColor3 = Color3.fromRGB(255, 250, 220)
	tipText.TextXAlignment = Enum.TextXAlignment.Left
	tipText.Text = "💍 A royal proposal may be coming..."
	tipText.ZIndex = 83
	tipText.Parent = headerCard
	
	-- Dating Royal activities section
	local DatingRoyalActivities = {
		{ id = "royal_date", name = "Go on Royal Date", emoji = "💑", effect = "+8 Happiness +5 Relationship", cost = 0, minAge = 16 },
		{ id = "palace_visit", name = "Visit Their Palace", emoji = "🏰", effect = "+10 Happiness +5 Looks", cost = 0, minAge = 16 },
		{ id = "meet_royal_family", name = "Meet the Royal Family", emoji = "👨‍👩‍👧‍👦", effect = "+3 Relationship (risky!)", cost = 0, minAge = 16 },
		{ id = "royal_event", name = "Attend Royal Event", emoji = "🎭", effect = "+5 Fame +5 Happiness", cost = 500, minAge = 16 },
		{ id = "learn_etiquette", name = "Learn Royal Etiquette", emoji = "📖", effect = "+5 Smarts +3 Looks", cost = 200, minAge = 16 },
		{ id = "royal_shopping", name = "Royal Shopping Spree", emoji = "👗", effect = "+8 Looks +5 Happiness", cost = 5000, minAge = 16 },
		{ id = "romantic_getaway", name = "Romantic Getaway", emoji = "✈️", effect = "+12 Happiness +8 Relationship", cost = 10000, minAge = 18 },
		{ id = "propose_marriage", name = "Propose Marriage", emoji = "💍", effect = "Could become royalty!", cost = 50000, minAge = 18 },
		{ id = "charity_together", name = "Charity Work Together", emoji = "💝", effect = "+6 Relationship +5 Popularity", cost = 5000, minAge = 16 },
		{ id = "media_training", name = "Media Training", emoji = "📺", effect = "+5 Smarts +3 Looks", cost = 2000, minAge = 16 },
		{ id = "language_lessons", name = "Learn Their Language", emoji = "🗣️", effect = "+8 Smarts +3 Relationship", cost = 1000, minAge = 16 },
		{ id = "yacht_cruise", name = "Private Yacht Cruise", emoji = "🛥️", effect = "+15 Happiness +10 Relationship", cost = 25000, minAge = 18 },
		{ id = "royal_gala_date", name = "Attend Royal Gala", emoji = "🥂", effect = "+8 Fame +6 Happiness +4 Looks", cost = 2000, minAge = 18 },
		{ id = "paparazzi_dodge", name = "Dodge Paparazzi", emoji = "📷", effect = "+5 Happiness (risky!)", cost = 0, minAge = 16 },
	}
	
	local section = Instance.new("Frame")
	section.Name = "DatingRoyalSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)
	
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section
	
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section
	
	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 160, 0, 32)
	badge.BackgroundColor3 = Color3.fromRGB(218, 165, 32)
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)
	
	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button or Enum.Font.GothamBold
	badgeLabel.TextSize = 14
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = "💕 Royal Romance"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge
	
	for i, activity in ipairs(DatingRoyalActivities) do
		self:createActivityCard(section, activity, i, Color3.fromRGB(218, 165, 32), Color3.fromRGB(255, 248, 220))
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #89: FAME ACTIVITIES TAB
-- Activities specific to players with a celebrity career
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateFame()
	self:updateInfoBar()
	
	local fameState = self.playerState and self.playerState.FameState or {}
	local fame = (self.playerState and self.playerState.Fame) or 0
	local careerPath = fameState.careerPath or "Celebrity"
	local followers = fameState.followers or 0
	
	-- Fame status header
	local headerCard = Instance.new("Frame")
	headerCard.Size = UDim2.new(1, 0, 0, 100)
	headerCard.BackgroundColor3 = Color3.fromRGB(255, 215, 0) -- Gold
	headerCard.LayoutOrder = 0
	headerCard.ZIndex = 82
	headerCard.Parent = self.contentScroll
	UI.corner(headerCard, 18)
	
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 55, 0, 55)
	iconFrame.Position = UDim2.new(0, 16, 0.5, -27.5)
	iconFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 200)
	iconFrame.ZIndex = 83
	iconFrame.Parent = headerCard
	UI.corner(iconFrame, 12)
	
	local headerIcon = Instance.new("TextLabel")
	headerIcon.Size = UDim2.fromScale(1, 1)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Font = F.Body or Enum.Font.Gotham
	headerIcon.TextSize = 32
	headerIcon.Text = "⭐"
	headerIcon.ZIndex = 84
	headerIcon.Parent = iconFrame
	
	local headerText = Instance.new("TextLabel")
	headerText.Size = UDim2.new(1, -85, 0, 26)
	headerText.Position = UDim2.new(0, 80, 0, 14)
	headerText.BackgroundTransparency = 1
	headerText.Font = F.Title or Enum.Font.GothamBold
	headerText.TextSize = 18
	headerText.TextColor3 = C.White
	headerText.TextXAlignment = Enum.TextXAlignment.Left
	headerText.Text = string.upper(careerPath) .. " Career"
	headerText.ZIndex = 83
	headerText.Parent = headerCard
	
	local fameBadge = Instance.new("Frame")
	fameBadge.Size = UDim2.new(0, 200, 0, 26)
	fameBadge.Position = UDim2.new(0, 80, 0, 42)
	fameBadge.BackgroundColor3 = Color3.fromRGB(255, 255, 200)
	fameBadge.ZIndex = 83
	fameBadge.Parent = headerCard
	UI.pill(fameBadge)
	
	local fameText = Instance.new("TextLabel")
	fameText.Size = UDim2.fromScale(1, 1)
	fameText.BackgroundTransparency = 1
	fameText.Font = F.Medium or Enum.Font.GothamMedium
	fameText.TextSize = 12
	fameText.TextColor3 = Color3.fromRGB(139, 69, 19)
	fameText.Text = "🌟 Fame: " .. fame .. "% | 👥 " .. formatNumber(followers) .. " followers"
	fameText.ZIndex = 84
	fameText.Parent = fameBadge
	
	-- Fame activities
	-- CRITICAL FIX #108: Added minAge to all items to prevent nil comparison error
	local FameActivities = {
		{ id = "audition", name = "Go to Audition", emoji = "🎬", effect = "+Fame +Money", cost = 0, minAge = 16 },
		{ id = "social_post", name = "Post on Social Media", emoji = "📱", effect = "+Followers", cost = 0, minAge = 13 },
		{ id = "interview", name = "Do an Interview", emoji = "🎤", effect = "+Fame", cost = 0, minAge = 14 },
		{ id = "photoshoot", name = "Do a Photoshoot", emoji = "📸", effect = "+Looks +Fame", cost = 500, minAge = 16 },
		{ id = "endorsement", name = "Seek Endorsement", emoji = "💼", effect = "+Money", cost = 0, minAge = 18 },
		{ id = "publicity_stunt", name = "Publicity Stunt", emoji = "🎪", effect = "+Fame +Risk", cost = 5000, minAge = 18 },
		{ id = "charity_event", name = "Charity Event", emoji = "❤️", effect = "+Fame +Happiness", cost = 10000, minAge = 16 },
		{ id = "album_tour", name = "Go on Tour", emoji = "🎸", effect = "+Fame +Money -Health", cost = 50000, minAge = 18 },
		{ id = "fan_meetup", name = "Fan Meet & Greet", emoji = "🤳", effect = "+Followers +Happiness", cost = 0, minAge = 14 },
		{ id = "award_show", name = "Attend Award Show", emoji = "🏆", effect = "+Fame +Looks", cost = 2000, minAge = 18 },
		{ id = "brand_deal", name = "Sign Brand Deal", emoji = "🤑", effect = "+Money +Fame", cost = 0, minAge = 16 },
		{ id = "music_video", name = "Film Music Video", emoji = "🎵", effect = "+Fame +Followers", cost = 25000, minAge = 16 },
		{ id = "workout_routine", name = "Post Workout Routine", emoji = "💪", effect = "+Followers +Health +Looks", cost = 0, minAge = 14 },
		{ id = "fragrance_launch", name = "Launch Fragrance", emoji = "🌸", effect = "+Money +Fame", cost = 200000, minAge = 21 },
		{ id = "podcast_guest", name = "Guest on Podcast", emoji = "🎙️", effect = "+Fame +Smarts", cost = 0, minAge = 16 },
		{ id = "celeb_party", name = "Host VIP Party", emoji = "🥳", effect = "+Fame +Happiness", cost = 50000, minAge = 21 },
	}
	
	local section = Instance.new("Frame")
	section.Name = "FameSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)
	
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section
	
	for i, activity in ipairs(FameActivities) do
		self:createActivityCard(section, activity, i, Color3.fromRGB(255, 215, 0), Color3.fromRGB(255, 248, 220))
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════
	-- STORY PATH ACTIVITIES: Add Celebrity path activities if active
	-- ═══════════════════════════════════════════════════════════════════════════
	local activePath = self:getActiveStoryPath()
	if activePath == "celebrity" then
		self:createPathActivitiesSection("celebrity", 10)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX #90: MAFIA ACTIVITIES TAB
-- Activities specific to players in the mob
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateMafia()
	self:updateInfoBar()
	
	local mobState = self.playerState and self.playerState.MobState or {}
	local familyName = mobState.familyName or "Crime Family"
	local rankName = mobState.rankName or "Associate"
	local respect = mobState.respect or 0
	local heat = mobState.heat or 0
	
	-- Mafia status header
	local headerCard = Instance.new("Frame")
	headerCard.Size = UDim2.new(1, 0, 0, 100)
	headerCard.BackgroundColor3 = Color3.fromRGB(88, 28, 28) -- Dark red
	headerCard.LayoutOrder = 0
	headerCard.ZIndex = 82
	headerCard.Parent = self.contentScroll
	UI.corner(headerCard, 18)
	
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 55, 0, 55)
	iconFrame.Position = UDim2.new(0, 16, 0.5, -27.5)
	iconFrame.BackgroundColor3 = Color3.fromRGB(120, 40, 40)
	iconFrame.ZIndex = 83
	iconFrame.Parent = headerCard
	UI.corner(iconFrame, 12)
	
	local headerIcon = Instance.new("TextLabel")
	headerIcon.Size = UDim2.fromScale(1, 1)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Font = F.Body or Enum.Font.Gotham
	headerIcon.TextSize = 32
	headerIcon.Text = mobState.rankEmoji or "🔫"
	headerIcon.ZIndex = 84
	headerIcon.Parent = iconFrame
	
	local headerText = Instance.new("TextLabel")
	headerText.Size = UDim2.new(1, -85, 0, 26)
	headerText.Position = UDim2.new(0, 80, 0, 14)
	headerText.BackgroundTransparency = 1
	headerText.Font = F.Title or Enum.Font.GothamBold
	headerText.TextSize = 18
	headerText.TextColor3 = C.White
	headerText.TextXAlignment = Enum.TextXAlignment.Left
	headerText.Text = rankName .. " - " .. familyName
	headerText.ZIndex = 83
	headerText.Parent = headerCard
	
	local statsBadge = Instance.new("Frame")
	statsBadge.Size = UDim2.new(0, 200, 0, 26)
	statsBadge.Position = UDim2.new(0, 80, 0, 42)
	statsBadge.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
	statsBadge.ZIndex = 83
	statsBadge.Parent = headerCard
	UI.pill(statsBadge)
	
	local statsText = Instance.new("TextLabel")
	statsText.Size = UDim2.fromScale(1, 1)
	statsText.BackgroundTransparency = 1
	statsText.Font = F.Medium or Enum.Font.GothamMedium
	statsText.TextSize = 12
	statsText.TextColor3 = C.White
	statsText.Text = "💪 Respect: " .. respect .. " | 🔥 Heat: " .. heat .. "%"
	statsText.ZIndex = 84
	statsText.Parent = statsBadge
	
	-- Mafia operations
	-- CRITICAL FIX #109: Added minAge to all items to prevent nil comparison error
	-- CRITICAL FIX: Show actual stat numbers! User complaint: stats showed without numbers
	local MafiaOperations = {
		{ id = "collect_protection", name = "Collect Protection", emoji = "💰", effect = "+$5K-15K | +10 Heat", risk = 20, minAge = 18, cost = 0 },
		{ id = "contraband_run", name = "Contraband Run", emoji = "📦", effect = "+$10K-40K | +15 Heat", risk = 35, minAge = 18, cost = 0 },
		{ id = "hit_job", name = "Hit Job", emoji = "🔫", effect = "+20 Respect | +25 Heat", risk = 50, minAge = 18, cost = 0 },
		{ id = "heist", name = "Plan a Heist", emoji = "🏦", effect = "+$50K-500K | +40 Heat", risk = 60, hasMinigame = true, minigameType = "heist", minAge = 18, cost = 0 },
		{ id = "intimidate", name = "Intimidate Someone", emoji = "😠", effect = "+15 Respect | +8 Heat", risk = 25, minAge = 18, cost = 0 },
		{ id = "recruit", name = "Recruit Members", emoji = "👥", effect = "+10 Loyalty | +5 Respect", risk = 10, minAge = 18, cost = 0 },
		{ id = "bribe_cops", name = "Bribe Police", emoji = "👮", effect = "-30 Heat", cost = 50000, minAge = 18 },
		{ id = "lay_low", name = "Lay Low", emoji = "🏠", effect = "-15 Heat", cost = 0, minAge = 18 },
	}
	
	local section = Instance.new("Frame")
	section.Name = "MafiaSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)
	
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section
	
	for i, op in ipairs(MafiaOperations) do
		self:createActivityCard(section, op, i, Color3.fromRGB(139, 0, 0), Color3.fromRGB(255, 220, 220))
	end
	
	-- CRITICAL FIX #314: Info card about getting a legitimate job while in mafia
	local jobInfoCard = Instance.new("Frame")
	jobInfoCard.Name = "JobInfoCard"
	jobInfoCard.Size = UDim2.new(1, 0, 0, 70)
	jobInfoCard.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
	jobInfoCard.LayoutOrder = 999
	jobInfoCard.ZIndex = 82
	jobInfoCard.Parent = self.contentScroll
	UI.corner(jobInfoCard, 14)
	
	local jobIcon = Instance.new("TextLabel")
	jobIcon.Size = UDim2.new(0, 40, 0, 40)
	jobIcon.Position = UDim2.new(0, 12, 0.5, -20)
	jobIcon.BackgroundTransparency = 1
	jobIcon.Font = F.Body or Enum.Font.Gotham
	jobIcon.TextSize = 28
	jobIcon.Text = "💼"
	jobIcon.ZIndex = 83
	jobIcon.Parent = jobInfoCard
	
	local jobTitle = Instance.new("TextLabel")
	jobTitle.Size = UDim2.new(1, -70, 0, 22)
	jobTitle.Position = UDim2.new(0, 60, 0, 10)
	jobTitle.BackgroundTransparency = 1
	jobTitle.Font = F.Title or Enum.Font.GothamBold
	jobTitle.TextSize = 14
	jobTitle.TextColor3 = Color3.fromRGB(200, 200, 220)
	jobTitle.TextXAlignment = Enum.TextXAlignment.Left
	jobTitle.Text = "💡 Want a Cover Job?"
	jobTitle.ZIndex = 83
	jobTitle.Parent = jobInfoCard
	
	local jobDesc = Instance.new("TextLabel")
	jobDesc.Size = UDim2.new(1, -70, 0, 30)
	jobDesc.Position = UDim2.new(0, 60, 0, 32)
	jobDesc.BackgroundTransparency = 1
	jobDesc.Font = F.Body or Enum.Font.Gotham
	jobDesc.TextSize = 11
	jobDesc.TextColor3 = Color3.fromRGB(160, 160, 180)
	jobDesc.TextXAlignment = Enum.TextXAlignment.Left
	jobDesc.TextWrapped = true
	jobDesc.Text = "You can get a regular job in the Jobs tab as a cover. Having legit income helps hide your criminal activities!"
	jobDesc.ZIndex = 83
	jobDesc.Parent = jobInfoCard
	
	-- ═══════════════════════════════════════════════════════════════════════════
	-- STORY PATH ACTIVITIES: Add Mafia path activities if active
	-- ═══════════════════════════════════════════════════════════════════════════
	local activePath = self:getActiveStoryPath()
	if activePath == "mafia" then
		self:createPathActivitiesSection("mafia", 15)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Powers tab for superhero system!
-- Shows at ANY age if player has powers (user bug fix)
-- "powers menu isn't showing up until 18 EVEN IF I GET MY POWERS BEFORE 18"
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populatePowers()
	self:updateInfoBar()
	
	local flags = self.playerState and self.playerState.Flags or {}
	local powerType = flags.power_type or "unknown"
	local powerLevel = flags.power_level or 1
	local heroAlign = type(flags.hero_alignment) == "number" and flags.hero_alignment or 0
	local villainAlign = type(flags.villain_alignment) == "number" and flags.villain_alignment or 0
	local alignment = heroAlign - villainAlign
	local isHero = flags.hero_path or flags.is_hero or flags.hero_mindset or flags.protected_innocent
	local isVillain = flags.villain_path or flags.is_villain or flags.villain_mindset or flags.aided_crime
	
	-- Determine alignment text
	local alignmentText = "Neutral"
	local alignmentColor = Color3.fromRGB(100, 100, 100)
	if isHero then
		alignmentText = "Hero"
		alignmentColor = Color3.fromRGB(50, 150, 255)
	elseif isVillain then
		alignmentText = "Villain"
		alignmentColor = Color3.fromRGB(180, 50, 50)
	end
	
	-- Power name based on type
	-- CRITICAL FIX: Match power types from SuperheroEvents!
	-- SuperheroEvents uses: strength, speed, telepathy, flight, invisibility, elemental, healing, tech
	local powerNames = {
		strength = "💪 Super Strength",
		speed = "⚡ Super Speed",
		telepathy = "🧠 Telepathy",
		flight = "🦅 Flight",
		invisibility = "👻 Invisibility",
		elemental = "🔥 Elemental Control",
		healing = "💚 Healing Powers",
		tech = "🤖 Tech Genius",
		time_manipulation = "⏳ Time Control",
		reality_warp = "🌀 Reality Warping",
		shadow = "🌑 Shadow Control",
		cosmic = "🌌 Cosmic Energy",
		-- Legacy power type names (backwards compatibility)
		fire = "🔥 Pyrokinesis",
		mental = "🧠 Telepathy",
		vision = "👁️ X-Ray Vision",
		defense = "🛡️ Invulnerability",
		unknown = "⚡ Unknown Power",
	}
	local powerName = powerNames[powerType] or powerNames.unknown
	
	-- Powers status header
	local headerCard = Instance.new("Frame")
	headerCard.Size = UDim2.new(1, 0, 0, 100)
	headerCard.BackgroundColor3 = Color3.fromRGB(138, 43, 226) -- Purple for powers
	headerCard.LayoutOrder = 0
	headerCard.ZIndex = 82
	headerCard.Parent = self.contentScroll
	UI.corner(headerCard, 18)
	
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 55, 0, 55)
	iconFrame.Position = UDim2.new(0, 16, 0.5, -27.5)
	iconFrame.BackgroundColor3 = Color3.fromRGB(170, 80, 255)
	iconFrame.ZIndex = 83
	iconFrame.Parent = headerCard
	UI.corner(iconFrame, 12)
	
	local headerIcon = Instance.new("TextLabel")
	headerIcon.Size = UDim2.fromScale(1, 1)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Font = F.Body or Enum.Font.Gotham
	headerIcon.TextSize = 32
	headerIcon.Text = isHero and "🦸" or (isVillain and "😈" or "⚡")
	headerIcon.ZIndex = 84
	headerIcon.Parent = iconFrame
	
	local headerText = Instance.new("TextLabel")
	headerText.Size = UDim2.new(1, -85, 0, 26)
	headerText.Position = UDim2.new(0, 80, 0, 14)
	headerText.BackgroundTransparency = 1
	headerText.Font = F.Title or Enum.Font.GothamBold
	headerText.TextSize = 18
	headerText.TextColor3 = C.White
	headerText.TextXAlignment = Enum.TextXAlignment.Left
	headerText.Text = powerName
	headerText.ZIndex = 83
	headerText.Parent = headerCard
	
	local statsBadge = Instance.new("Frame")
	statsBadge.Size = UDim2.new(0, 220, 0, 26)
	statsBadge.Position = UDim2.new(0, 80, 0, 42)
	statsBadge.BackgroundColor3 = alignmentColor
	statsBadge.ZIndex = 83
	statsBadge.Parent = headerCard
	UI.pill(statsBadge)
	
	local statsText = Instance.new("TextLabel")
	statsText.Size = UDim2.fromScale(1, 1)
	statsText.BackgroundTransparency = 1
	statsText.Font = F.Medium or Enum.Font.GothamMedium
	statsText.TextSize = 12
	statsText.TextColor3 = C.White
	local progressVal = type(flags.power_progress) == "number" and flags.power_progress or 0
	statsText.Text = alignmentText .. " | Power Lvl: " .. powerLevel .. " | Progress: " .. progressVal .. "%"
	statsText.ZIndex = 84
	statsText.Parent = statsBadge
	
	-- Powers activities
	local PowerActivities = {
		{ id = "train_powers", name = "Train Powers", emoji = "🎯", effect = "+Power Level", cost = 0, minAge = 0, hasMinigame = true, minigameType = "qte" },
		{ id = "power_meditation", name = "Power Meditation", emoji = "🧘", effect = "+Control +5 Happiness", cost = 0, minAge = 0, hasMinigame = true, minigameType = "qte" },
		{ id = "study_powers", name = "Study Your Powers", emoji = "🔬", effect = "+10 Smarts", cost = 0, minAge = 8 },
	}
	
	-- Hero activities
	if isHero then
		table.insert(PowerActivities, { id = "patrol_city", name = "Patrol the City", emoji = "🦸", effect = "+10 Happiness +Fame", cost = 0, minAge = 12 })
		table.insert(PowerActivities, { id = "rescue_mission", name = "Rescue Mission", emoji = "🚒", effect = "+15 Happiness +Fame", cost = 0, minAge = 14 })
		table.insert(PowerActivities, { id = "fight_crime", name = "Fight Crime", emoji = "👊", effect = "+Fame +Alignment", cost = 0, risk = 20, minAge = 16, hasMinigame = true, minigameType = "combat" })
		table.insert(PowerActivities, { id = "public_appearance", name = "Public Appearance", emoji = "🎤", effect = "+20 Fame +Happiness", cost = 0, minAge = 16 })
		table.insert(PowerActivities, { id = "mentor_sidekick", name = "Mentor a Sidekick", emoji = "🦸‍♂️", effect = "+Team +Happiness", cost = 0, minAge = 20 })
	end
	
	-- Villain activities
	if isVillain then
		table.insert(PowerActivities, { id = "plan_scheme", name = "Plan Scheme", emoji = "😈", effect = "+Smarts -Alignment", cost = 0, minAge = 12 })
		table.insert(PowerActivities, { id = "rob_bank", name = "Rob a Bank", emoji = "🏦", effect = "+$50K-500K", cost = 0, risk = 50, minAge = 16 })
		table.insert(PowerActivities, { id = "intimidate_city", name = "Intimidate the City", emoji = "💀", effect = "+Fear +Fame", cost = 0, risk = 30, minAge = 16 })
		table.insert(PowerActivities, { id = "recruit_minions", name = "Recruit Minions", emoji = "👥", effect = "+Power -Alignment", cost = 10000, minAge = 18 })
		table.insert(PowerActivities, { id = "build_lair", name = "Build a Lair", emoji = "🏰", effect = "+Power +Safety", cost = 100000, minAge = 20 })
	end
	
	-- Neutral activities (always available)
	table.insert(PowerActivities, { id = "secret_identity", name = "Maintain Secret Identity", emoji = "🎭", effect = "+Safety", cost = 0, minAge = 12 })
	
	-- Create section
	local section = Instance.new("Frame")
	section.Name = "PowersSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)
	
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section
	
	local age = self:getAge()
	for i, activity in ipairs(PowerActivities) do
		if age >= (activity.minAge or 0) then
			self:createActivityCard(section, activity, i, Color3.fromRGB(138, 43, 226), Color3.fromRGB(230, 210, 255))
		end
	end
	
	-- CRITICAL FIX: Improved alignment guidance card for neutral/antihero players
	-- BUG: Old message said "An event will appear soon" which was vague. Now explains
	-- exactly what to expect and reassures players that hero/villain activities unlock
	-- when they make their alignment choice in story events.
	if not isHero and not isVillain then
		local alignInfoCard = Instance.new("Frame")
		alignInfoCard.Name = "AlignInfoCard"
		alignInfoCard.Size = UDim2.new(1, 0, 0, 85)
		alignInfoCard.BackgroundColor3 = Color3.fromRGB(80, 60, 100)
		alignInfoCard.LayoutOrder = 999
		alignInfoCard.ZIndex = 82
		alignInfoCard.Parent = self.contentScroll
		UI.corner(alignInfoCard, 14)
		
		local alignIcon = Instance.new("TextLabel")
		alignIcon.Size = UDim2.new(0, 40, 0, 40)
		alignIcon.Position = UDim2.new(0, 12, 0.5, -20)
		alignIcon.BackgroundTransparency = 1
		alignIcon.Font = F.Body or Enum.Font.Gotham
		alignIcon.TextSize = 28
		alignIcon.Text = "⚖️"
		alignIcon.ZIndex = 83
		alignIcon.Parent = alignInfoCard
		
		local alignTitle = Instance.new("TextLabel")
		alignTitle.Size = UDim2.new(1, -70, 0, 22)
		alignTitle.Position = UDim2.new(0, 60, 0, 8)
		alignTitle.BackgroundTransparency = 1
		alignTitle.Font = F.Title or Enum.Font.GothamBold
		alignTitle.TextSize = 14
		alignTitle.TextColor3 = Color3.fromRGB(220, 200, 255)
		alignTitle.TextXAlignment = Enum.TextXAlignment.Left
		alignTitle.Text = "🦸 Hero or 😈 Villain?"
		alignTitle.ZIndex = 83
		alignTitle.Parent = alignInfoCard
		
		local alignDesc = Instance.new("TextLabel")
		alignDesc.Size = UDim2.new(1, -70, 0, 48)
		alignDesc.Position = UDim2.new(0, 60, 0, 30)
		alignDesc.BackgroundTransparency = 1
		alignDesc.Font = F.Body or Enum.Font.Gotham
		alignDesc.TextSize = 11
		alignDesc.TextColor3 = Color3.fromRGB(180, 170, 200)
		alignDesc.TextXAlignment = Enum.TextXAlignment.Left
		alignDesc.TextWrapped = true
		alignDesc.Text = "Keep aging up! A story event will appear asking you to choose Hero or Villain. Your choice unlocks special activities like Patrol City (Hero) or Rob Bank (Villain)!"
		alignDesc.ZIndex = 83
		alignDesc.Parent = alignInfoCard
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Double Lives / Secrets tab for secret identity path
-- BUG: "Double lives legit does absolutely nothing" - completely missing populate function
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateSecrets()
	self:updateInfoBar()
	
	local flags = self.playerState and self.playerState.Flags or {}
	local activePath = self:getActiveStoryPath()
	
	-- Show double lives activities ONLY if double_lives is the active path
	-- (Tab visibility is already gated by active path check in buildTabs)
	if activePath == "double_lives" then
		self:createPathActivitiesSection("double_lives", 0)
	else
		-- Show message if somehow on secrets tab without double_lives path
		local msg = Instance.new("TextLabel")
		msg.Size = UDim2.new(1, 0, 0, 80)
		msg.BackgroundTransparency = 1
		msg.Font = Enum.Font.GothamMedium
		msg.TextSize = 14
		msg.TextColor3 = Color3.fromRGB(107, 114, 128)
		msg.TextWrapped = true
		msg.Text = "🕵️ Start the Double Lives story path to unlock secret identity activities!"
		msg.ZIndex = 83
		msg.Parent = self.contentScroll
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Path Activities Section for existing tabs
-- Adds story path progress and activities as a section within existing tabs
-- (Crime, Fame, Mafia, Royal, Superhero, Double Lives) 
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:createPathActivitiesSection(pathId, layoutOrder)
	local pathInfo = self:getStoryPathInfo(pathId)
	if not pathInfo then return end

	local pathColor = pathInfo.color or C.Gray700
	local pathColorPale = pathInfo.colorPale or C.Gray100
	local pathColorDark = pathInfo.colorDark or C.Gray800
	
	-- Don't show activities for paths that aren't fully implemented
	if pathInfo.notFullyImplemented then return end
	
	local progress = self:getStoryPathProgress(pathId)
	local maxProgress = 100 -- Approximate for display
	
	-- Get stage thresholds for this path
	-- CRITICAL FIX: Thresholds MUST match LifeBackend StoryPathStageThresholds!
	-- Bug: UI was showing wrong progress because thresholds were out of sync
	local pathThresholds = {
		political = { {0, "Local Office"}, {30, "Mayor"}, {60, "Governor"}, {100, "Senator"}, {150, "President"} },
		criminal = { {0, "Hustler"}, {25, "Operator"}, {50, "Lieutenant"}, {80, "Underboss"}, {120, "Crime Boss"} },
		mafia = { {0, "Associate"}, {100, "Soldier"}, {500, "Capo"}, {2000, "Underboss"}, {10000, "Don"} },
		celebrity = { {0, "Aspiring"}, {20, "Influencer"}, {50, "Rising Star"}, {80, "Celebrity"}, {120, "Icon"} },
		-- SYNCED with LifeBackend: royal thresholds reduced for balance
		-- CRITICAL FIX #KID-FRIENDLY-ROYAL-11: Kid-friendly stage names
		royal = { {0, "Newcomer"}, {15, "Palace Friend"}, {35, "Royal Helper"}, {60, "Royal Spouse"}, {100, "Queen/King's Partner"} },
		royal_born = { {0, "Young Prince/Princess"}, {15, "Growing Royal"}, {35, "Working Royal"}, {60, "Next to Rule"}, {100, "King/Queen"} },
		-- SUPERHERO/HIDDEN POWERS PATH THRESHOLDS
		superhero = { {0, "Awakening"}, {15, "In Training"}, {35, "Rising Power"}, {60, "Renowned"}, {100, "Legendary"} },
		-- DOUBLE LIVES/SECRET IDENTITY PATH THRESHOLDS
		double_lives = { {0, "Recruited"}, {20, "Operative"}, {50, "Professional"}, {80, "Elite"}, {120, "Master"} },
	}
	
	local thresholds = pathThresholds[pathId] or {}
	local currentStageIdx = 1
	local nextStageName = nil
	local nextThreshold = nil
	
	for i, t in ipairs(thresholds) do
		if progress >= t[1] then
			currentStageIdx = i
			maxProgress = math.max(maxProgress, t[1] + 50)
		end
	end
	
	if currentStageIdx < #thresholds then
		nextStageName = thresholds[currentStageIdx + 1][2]
		nextThreshold = thresholds[currentStageIdx + 1][1]
	end
	
	-- Path Progress Section
	local section = Instance.new("Frame")
	section.Name = "PathProgressSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = pathColorPale
	section.LayoutOrder = layoutOrder
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 2, 0.6, pathColor)
	UI.pad(section, 14, 14, 14, 16)
	
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section
	
	-- Header with path info
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 50)
	header.BackgroundTransparency = 1
	header.LayoutOrder = 0
	header.ZIndex = 83
	header.Parent = section
	
	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 160, 0, 30)
	badge.BackgroundColor3 = pathColor
	badge.ZIndex = 84
	badge.Parent = header
	UI.pill(badge)
	
	local badgeLabel = Instance.new("TextLabel")
	badgeLabel.Size = UDim2.fromScale(1, 1)
	badgeLabel.BackgroundTransparency = 1
	badgeLabel.Font = F.Button or Enum.Font.GothamBold
	badgeLabel.TextSize = 13
	badgeLabel.TextColor3 = C.White
	badgeLabel.Text = pathInfo.emoji .. " " .. pathInfo.name .. " Path"
	badgeLabel.ZIndex = 85
	badgeLabel.Parent = badge
	
	-- Progress bar
	local progressFrame = Instance.new("Frame")
	progressFrame.Size = UDim2.new(1, 0, 0, 8)
	progressFrame.Position = UDim2.new(0, 0, 0, 36)
	progressFrame.BackgroundColor3 = C.White
	progressFrame.ZIndex = 84
	progressFrame.Parent = header
	UI.pill(progressFrame)
	
	local progressPct = math.clamp(progress / (nextThreshold or maxProgress), 0, 1)
	local progressFill = Instance.new("Frame")
	progressFill.Size = UDim2.new(progressPct, 0, 1, 0)
	progressFill.BackgroundColor3 = pathColor
	progressFill.ZIndex = 85
	progressFill.Parent = progressFrame
	UI.pill(progressFill)
	
	-- Progress text
	local progressText = Instance.new("TextLabel")
	progressText.Size = UDim2.new(1, 0, 0, 22)
	progressText.Position = UDim2.new(0, 170, 0, 4)
	progressText.BackgroundTransparency = 1
	progressText.Font = F.Medium or Enum.Font.GothamMedium
	progressText.TextSize = 12
	progressText.TextColor3 = pathColorDark
	progressText.TextXAlignment = Enum.TextXAlignment.Left
	progressText.ZIndex = 84
	if nextThreshold then
		-- CRITICAL FIX: Apply gender-aware title conversion
		local displayNextStage = self:getGenderAwareTitle(nextStageName)
		progressText.Text = "📈 " .. math.floor(progress) .. "/" .. nextThreshold .. " → " .. displayNextStage
	else
		progressText.Text = "👑 MAX RANK! (" .. math.floor(progress) .. " pts)"
	end
	progressText.Parent = header
	
	-- Tip text
	local tipText = Instance.new("TextLabel")
	tipText.Size = UDim2.new(1, 0, 0, 18)
	tipText.BackgroundTransparency = 1
	tipText.Font = F.Body or Enum.Font.Gotham
	tipText.TextSize = 11
	tipText.TextColor3 = pathColorDark
	tipText.TextTransparency = 0.3
	tipText.TextXAlignment = Enum.TextXAlignment.Left
	tipText.LayoutOrder = 1
	tipText.ZIndex = 83
	if nextStageName then
		-- CRITICAL FIX: Apply gender-aware title conversion
		local displayNextStage = self:getGenderAwareTitle(nextStageName)
		tipText.Text = "💡 Complete activities below to reach " .. displayNextStage .. " and unlock new jobs!"
	else
		tipText.Text = "🏆 You've reached the top! All path jobs unlocked in Occupation tab!"
	end
	tipText.Parent = section
	
	-- Add activity cards
	local activities = pathInfo.activities or {}
	for i, activity in ipairs(activities) do
		self:createStoryPathActivityCard(section, activity, i + 1, pathInfo)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- REMOVED: populateStoryPath - Activities now integrated into existing tabs
-- This function kept for backwards compatibility but should not be called
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:populateStoryPath()
	self:updateInfoBar()
	
	local activePath = self:getActiveStoryPath()
	if not activePath then
		-- No active path - show message
		self:showNoActivePathMessage()
		return
	end
	
	local pathInfo = self:getStoryPathInfo(activePath)
	if not pathInfo then
		self:showNoActivePathMessage()
		return
	end
	
	local progress = self:getStoryPathProgress(activePath)
	local flags = self.playerState and self.playerState.Flags or {}
	
	-- Path header card with progress
	local headerCard = Instance.new("Frame")
	headerCard.Size = UDim2.new(1, 0, 0, 110)
	headerCard.BackgroundColor3 = pathInfo.color
	headerCard.LayoutOrder = 0
	headerCard.ZIndex = 82
	headerCard.Parent = self.contentScroll
	UI.corner(headerCard, 18)
	UI.gradient(headerCard, pathInfo.color, pathInfo.colorDark, 160)
	
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 55, 0, 55)
	iconFrame.Position = UDim2.new(0, 16, 0, 14)
	iconFrame.BackgroundColor3 = pathInfo.colorPale
	iconFrame.ZIndex = 83
	iconFrame.Parent = headerCard
	UI.corner(iconFrame, 12)
	
	local headerIcon = Instance.new("TextLabel")
	headerIcon.Size = UDim2.fromScale(1, 1)
	headerIcon.BackgroundTransparency = 1
	headerIcon.Font = F.Body or Enum.Font.Gotham
	headerIcon.TextSize = 32
	headerIcon.Text = pathInfo.emoji
	headerIcon.ZIndex = 84
	headerIcon.Parent = iconFrame
	
	local headerText = Instance.new("TextLabel")
	headerText.Size = UDim2.new(1, -85, 0, 26)
	headerText.Position = UDim2.new(0, 80, 0, 14)
	headerText.BackgroundTransparency = 1
	headerText.Font = F.Title or Enum.Font.GothamBold
	headerText.TextSize = 18
	headerText.TextColor3 = C.White
	headerText.TextXAlignment = Enum.TextXAlignment.Left
	headerText.Text = pathInfo.name
	headerText.ZIndex = 83
	headerText.Parent = headerCard
	
	-- Progress bar
	local progressBg = Instance.new("Frame")
	progressBg.Size = UDim2.new(0.55, 0, 0, 14)
	progressBg.Position = UDim2.new(0, 80, 0, 44)
	progressBg.BackgroundColor3 = C.White
	progressBg.BackgroundTransparency = 0.7
	progressBg.ZIndex = 83
	progressBg.Parent = headerCard
	UI.pill(progressBg)
	
	-- Calculate progress percentage (assuming max of 150 for most paths)
	local maxProgress = 150
	local progressPct = math.clamp(progress / maxProgress, 0, 1)
	
	local progressFill = Instance.new("Frame")
	progressFill.Size = UDim2.new(progressPct, 0, 1, 0)
	progressFill.BackgroundColor3 = C.White
	progressFill.ZIndex = 84
	progressFill.Parent = progressBg
	UI.pill(progressFill)
	
	-- Get stage thresholds for this path
	-- CRITICAL FIX #THRESHOLDS-2: This table was MISSING royal and royal_born entries!
	-- Bug: Royal players couldn't see their progress in this section
	local pathThresholds = {
		political = { {0, "Local Office"}, {30, "Mayor"}, {60, "Governor"}, {100, "Senator"}, {150, "President"} },
		criminal = { {0, "Hustler"}, {25, "Operator"}, {50, "Lieutenant"}, {80, "Underboss"}, {120, "Crime Boss"} },
		mafia = { {0, "Associate"}, {100, "Soldier"}, {500, "Capo"}, {2000, "Underboss"}, {10000, "Don"} },
		celebrity = { {0, "Aspiring"}, {20, "Influencer"}, {50, "Rising Star"}, {80, "Celebrity"}, {120, "Icon"} },
		-- CRITICAL FIX: Added missing royal thresholds (synced with LifeBackend)
		-- CRITICAL FIX #KID-FRIENDLY-ROYAL-12: Kid-friendly stage names
		royal = { {0, "Newcomer"}, {15, "Palace Friend"}, {35, "Royal Helper"}, {60, "Royal Spouse"}, {100, "Queen/King's Partner"} },
		royal_born = { {0, "Young Prince/Princess"}, {15, "Growing Royal"}, {35, "Working Royal"}, {60, "Next to Rule"}, {100, "King/Queen"} },
	}
	
	local thresholds = pathThresholds[activePath] or {}
	local currentStageIdx = 1
	local nextStageIdx = nil
	local nextThreshold = nil
	local nextStageName = nil
	
	for i, t in ipairs(thresholds) do
		if progress >= t[1] then
			currentStageIdx = i
		end
	end
	
	if currentStageIdx < #thresholds then
		nextStageIdx = currentStageIdx + 1
		nextThreshold = thresholds[nextStageIdx][1]
		nextStageName = thresholds[nextStageIdx][2]
	end
	
	local progressLabel = Instance.new("TextLabel")
	progressLabel.Size = UDim2.new(1, -80, 0, 20)
	progressLabel.Position = UDim2.new(0, 80, 0, 62)
	progressLabel.BackgroundTransparency = 1
	progressLabel.Font = F.Medium or Enum.Font.GothamMedium
	progressLabel.TextSize = 12
	progressLabel.TextColor3 = C.White
	progressLabel.TextTransparency = 0.2
	progressLabel.TextXAlignment = Enum.TextXAlignment.Left
	if nextThreshold then
		-- CRITICAL FIX: Apply gender-aware title conversion
		local displayNextStage = self:getGenderAwareTitle(nextStageName)
		progressLabel.Text = "📈 " .. math.floor(progress) .. "/" .. nextThreshold .. " pts to " .. displayNextStage
	else
		progressLabel.Text = "👑 MAX RANK - " .. math.floor(progress) .. " pts"
	end
	progressLabel.ZIndex = 83
	progressLabel.Parent = headerCard
	
	-- Tip text showing job unlock
	local tipLabel = Instance.new("TextLabel")
	tipLabel.Size = UDim2.new(1, -30, 0, 18)
	tipLabel.Position = UDim2.new(0, 16, 1, -26)
	tipLabel.BackgroundTransparency = 1
	tipLabel.Font = F.Body or Enum.Font.Gotham
	tipLabel.TextSize = 11
	tipLabel.TextColor3 = C.White
	tipLabel.TextTransparency = 0.35
	tipLabel.TextXAlignment = Enum.TextXAlignment.Left
	if nextStageName then
		tipLabel.Text = "🔓 Reach " .. nextStageName .. " to unlock new job in Occupation tab!"
	else
		tipLabel.Text = "👑 Path complete! All jobs unlocked!"
	end
	tipLabel.ZIndex = 83
	tipLabel.Parent = headerCard
	
	-- Activities section
	local section = Instance.new("Frame")
	section.Name = "StoryPathSection"
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = C.White
	section.LayoutOrder = 1
	section.ZIndex = 82
	section.Parent = self.contentScroll
	UI.corner(section, 18)
	UI.stroke(section, 1, 0.88, C.Gray200)
	UI.pad(section, 14, 14, 14, 16)
	
	local sectionLayout = Instance.new("UIListLayout")
	sectionLayout.Padding = UDim.new(0, 10)
	sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sectionLayout.Parent = section
	
	-- Section header
	local sectionHeader = Instance.new("Frame")
	sectionHeader.Size = UDim2.new(1, 0, 0, 36)
	sectionHeader.BackgroundTransparency = 1
	sectionHeader.LayoutOrder = 0
	sectionHeader.ZIndex = 83
	sectionHeader.Parent = section
	
	local sectionTitle = Instance.new("TextLabel")
	sectionTitle.Size = UDim2.new(0.7, 0, 1, 0)
	sectionTitle.BackgroundTransparency = 1
	sectionTitle.Font = F.Title or Enum.Font.GothamBold
	sectionTitle.TextSize = 16
	sectionTitle.TextColor3 = pathInfo.colorDark
	sectionTitle.TextXAlignment = Enum.TextXAlignment.Left
	sectionTitle.Text = pathInfo.emoji .. " Path Activities"
	sectionTitle.ZIndex = 84
	sectionTitle.Parent = sectionHeader
	
	-- Create activity cards for this path
	local activities = pathInfo.activities or {}
	for i, activity in ipairs(activities) do
		self:createStoryPathActivityCard(section, activity, i, pathInfo)
	end
	
	-- Info card about checking StoryPathsScreen for stages
	local stagesInfoCard = Instance.new("Frame")
	stagesInfoCard.Name = "StagesInfoCard"
	stagesInfoCard.Size = UDim2.new(1, 0, 0, 70)
	stagesInfoCard.BackgroundColor3 = pathInfo.colorPale
	stagesInfoCard.LayoutOrder = 999
	stagesInfoCard.ZIndex = 82
	stagesInfoCard.Parent = self.contentScroll
	UI.corner(stagesInfoCard, 14)
	
	local stagesIcon = Instance.new("TextLabel")
	stagesIcon.Size = UDim2.new(0, 40, 0, 40)
	stagesIcon.Position = UDim2.new(0, 12, 0.5, -20)
	stagesIcon.BackgroundTransparency = 1
	stagesIcon.Font = F.Body or Enum.Font.Gotham
	stagesIcon.TextSize = 28
	stagesIcon.Text = "📊"
	stagesIcon.ZIndex = 83
	stagesIcon.Parent = stagesInfoCard
	
	local stagesTitle = Instance.new("TextLabel")
	stagesTitle.Size = UDim2.new(1, -70, 0, 22)
	stagesTitle.Position = UDim2.new(0, 60, 0, 10)
	stagesTitle.BackgroundTransparency = 1
	stagesTitle.Font = F.Title or Enum.Font.GothamBold
	stagesTitle.TextSize = 14
	stagesTitle.TextColor3 = pathInfo.colorDark
	stagesTitle.TextXAlignment = Enum.TextXAlignment.Left
	stagesTitle.Text = "📊 Check Your Journey"
	stagesTitle.ZIndex = 83
	stagesTitle.Parent = stagesInfoCard
	
	local stagesDesc = Instance.new("TextLabel")
	stagesDesc.Size = UDim2.new(1, -70, 0, 30)
	stagesDesc.Position = UDim2.new(0, 60, 0, 32)
	stagesDesc.BackgroundTransparency = 1
	stagesDesc.Font = F.Body or Enum.Font.Gotham
	stagesDesc.TextSize = 11
	stagesDesc.TextColor3 = pathInfo.colorDark
	stagesDesc.TextTransparency = 0.3
	stagesDesc.TextXAlignment = Enum.TextXAlignment.Left
	stagesDesc.TextWrapped = true
	stagesDesc.Text = "Visit the Story Paths screen to see your stages and unlock promotions as you progress!"
	stagesDesc.ZIndex = 83
	stagesDesc.Parent = stagesInfoCard
end

function ActivitiesScreen:showNoActivePathMessage()
	local messageCard = Instance.new("Frame")
	messageCard.Size = UDim2.new(1, 0, 0, 150)
	messageCard.BackgroundColor3 = C.PurplePale
	messageCard.LayoutOrder = 0
	messageCard.ZIndex = 82
	messageCard.Parent = self.contentScroll
	UI.corner(messageCard, 18)
	
	local icon = Instance.new("TextLabel")
	icon.Size = UDim2.new(1, 0, 0, 50)
	icon.Position = UDim2.new(0, 0, 0, 20)
	icon.BackgroundTransparency = 1
	icon.Font = F.Body or Enum.Font.Gotham
	icon.TextSize = 40
	icon.Text = "🌟"
	icon.ZIndex = 83
	icon.Parent = messageCard
	
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -30, 0, 26)
	title.Position = UDim2.new(0, 15, 0, 75)
	title.BackgroundTransparency = 1
	title.Font = F.Title or Enum.Font.GothamBold
	title.TextSize = 18
	title.TextColor3 = C.PurpleDark
	title.Text = "No Active Story Path"
	title.ZIndex = 83
	title.Parent = messageCard
	
	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, -30, 0, 40)
	desc.Position = UDim2.new(0, 15, 0, 102)
	desc.BackgroundTransparency = 1
	desc.Font = F.Body or Enum.Font.Gotham
	desc.TextSize = 13
	desc.TextColor3 = C.PurpleDark
	desc.TextTransparency = 0.3
	desc.TextWrapped = true
	desc.Text = "Visit the Story Paths screen to start a path and unlock special activities!"
	desc.ZIndex = 83
	desc.Parent = messageCard
end

function ActivitiesScreen:createStoryPathActivityCard(parent, activity, order, pathInfo)
	local pathColor = pathInfo.color or C.Gray700
	local pathColorPale = pathInfo.colorPale or C.Gray100
	local pathColorDark = pathInfo.colorDark or C.Gray800

	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Check if player meets requirements for this activity
	-- User bug: "coronation shows but says I don't meet requirements - why can I click it?"
	-- Now shows locked state for activities with unmet requiresFlags
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isLocked = false
	-- CRITICAL FIX: Apply gender-aware title conversion to locked messages
	local lockedMsg = self:getGenderAwareTitle(activity.lockedText or "🔒 Requirements not met")
	local flags = self.playerState and self.playerState.Flags or {}
	
	-- CRITICAL FIX: Retroactive hero_path/villain_path recovery for existing players
	-- BUG: modifyAlignment() had threshold of 30 but initial hero choice only gave +20,
	-- so hero_path was never set even though player explicitly chose "Be a hero!"
	-- This fallback detects players who chose hero/villain (via hero_mindset/villain_mindset)
	-- but never got hero_path/villain_path set due to the old threshold bug.
	if not flags.hero_path and flags.hero_mindset then
		flags.hero_path = true
		flags.is_hero = true
	end
	if not flags.villain_path and flags.villain_mindset then
		flags.villain_path = true
		flags.is_villain = true
	end
	
	if activity.requiresFlags then
		for flagName, requiredValue in pairs(activity.requiresFlags) do
			if requiredValue == true and not flags[flagName] then
				isLocked = true
				break
			elseif type(requiredValue) ~= "boolean" and flags[flagName] ~= requiredValue then
				isLocked = true
				break
			end
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Check cooldown status for this activity
	-- User feedback: "I can spam the storypath activity options and get unlimited points"
	-- Show visual indicator if activity is on cooldown this year
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isOnCooldown = false
	local cooldownMsg = ""
	local currentAge = self:getAge()
	
	-- Initialize local cooldown tracking if not exists
	self._pathActionCooldowns = self._pathActionCooldowns or {}
	local cooldownKey = pathInfo.id .. "_" .. activity.id
	local localCooldown = self._pathActionCooldowns[cooldownKey]
	
	-- Determine max uses per year based on activity type
	local highImpactActions = {
		tv_interview = 1, ad = 1, tv_ad = 1, press_conference = 1,
		viral_video = 1, record_deal = 1, movie_role = 1, brand_deal = 1,
		heist = 1, big_score = 1, territory_war = 1, assassination = 1,
		coronation_prep = 1, state_dinner = 1, royal_wedding = 1, interview = 1,
		book_deal = 1, hit = 1, war = 1, turf_war = 1, decree = 1, heir = 1,
		public_appearance = 2, campaign = 2, rally = 2, fundraiser = 2,
	}
	local maxUsesPerYear = highImpactActions[activity.id] or 2
	
	if localCooldown and localCooldown.lastAge == currentAge then
		if localCooldown.usesThisYear >= maxUsesPerYear then
			isOnCooldown = true
			if maxUsesPerYear == 1 then
				cooldownMsg = "Once per year"
			else
				cooldownMsg = maxUsesPerYear .. "x/year used"
			end
		end
	end
	
	-- Combined disabled state
	local isDisabled = isLocked or isOnCooldown
	
	local cardContainer = Instance.new("Frame")
	cardContainer.Name = activity.id .. "_container"
	cardContainer.Size = UDim2.new(1, 0, 0, isLocked and 97 or 87)
	cardContainer.BackgroundTransparency = 1
	cardContainer.LayoutOrder = isLocked and (order + 100) or order
	cardContainer.ZIndex = 82
	cardContainer.Parent = parent

	local cardShadow = Instance.new("Frame")
	cardShadow.Name = "shadow"
	cardShadow.Size = UDim2.new(1, 2, 0, isLocked and 95 or 85)
	cardShadow.Position = UDim2.new(0, 1, 0, 2)
	cardShadow.BackgroundColor3 = isDisabled and C.Gray300 or pathColor
	cardShadow.BackgroundTransparency = 0.92
	cardShadow.ZIndex = 82
	cardShadow.Parent = cardContainer
	UI.corner(cardShadow, 16)

	local card = Instance.new("Frame")
	card.Name = activity.id
	card.Size = UDim2.new(1, 0, 0, isLocked and 95 or 85)
	card.BackgroundColor3 = isDisabled and Color3.fromRGB(245, 245, 250) or C.White
	card.ZIndex = 83
	card.Parent = cardContainer
	UI.corner(card, 14)
	UI.stroke(card, 1, isDisabled and 0.7 or 0.85, isDisabled and C.Gray400 or pathColor)
	
	-- Activity icon
	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.new(0, 50, 0, 50)
	iconFrame.Position = UDim2.new(0, 12, 0.5, isLocked and -30 or -25)
	iconFrame.BackgroundColor3 = isLocked and C.Gray200 or pathColorPale
	iconFrame.ZIndex = 84
	iconFrame.Parent = card
	UI.corner(iconFrame, 12)
	
	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.fromScale(1, 1)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Font = F.Body or Enum.Font.Gotham
	iconLabel.TextSize = 26
	iconLabel.Text = isLocked and "🔒" or activity.emoji
	iconLabel.TextTransparency = isLocked and 0.3 or 0
	iconLabel.ZIndex = 85
	iconLabel.Parent = iconFrame
	
	-- Activity name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(0.55, 0, 0, 22)
	nameLabel.Position = UDim2.new(0, 72, 0, 12)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = F.Bold or Enum.Font.GothamBold
	nameLabel.TextSize = 15
	nameLabel.TextColor3 = C.Gray800
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Text = activity.name
	nameLabel.ZIndex = 84
	nameLabel.Parent = card
	
	-- Activity description
	-- CRITICAL FIX: Apply gender-aware title conversion to description
	local descLabel = Instance.new("TextLabel")
	descLabel.Size = UDim2.new(0.55, 0, 0, 18)
	descLabel.Position = UDim2.new(0, 72, 0, 34)
	descLabel.BackgroundTransparency = 1
	descLabel.Font = F.Body or Enum.Font.Gotham
	descLabel.TextSize = 12
	descLabel.TextColor3 = C.Gray500
	descLabel.TextXAlignment = Enum.TextXAlignment.Left
	descLabel.Text = self:getGenderAwareTitle(activity.desc or activity.effect)
	descLabel.ZIndex = 84
	descLabel.Parent = card
	
	-- Effect badge
	local effectBadge = Instance.new("Frame")
	effectBadge.Size = UDim2.new(0, 90, 0, 22)
	effectBadge.Position = UDim2.new(0, 72, 0, 55)
	effectBadge.BackgroundColor3 = pathColorPale
	effectBadge.ZIndex = 84
	effectBadge.Parent = card
	UI.pill(effectBadge)
	
	local effectLabel = Instance.new("TextLabel")
	effectLabel.Size = UDim2.fromScale(1, 1)
	effectLabel.BackgroundTransparency = 1
	effectLabel.Font = F.Medium or Enum.Font.GothamMedium
	effectLabel.TextSize = 10
	effectLabel.TextColor3 = pathColorDark
	effectLabel.Text = activity.effect
	effectLabel.ZIndex = 85
	effectLabel.Parent = effectBadge
	
	-- Risk badge (if risky)
	if activity.risk and activity.risk > 0 then
		local riskBadge = Instance.new("Frame")
		riskBadge.Size = UDim2.new(0, 60, 0, 22)
		riskBadge.Position = UDim2.new(0, 168, 0, 55)
		riskBadge.BackgroundColor3 = activity.risk >= 50 and C.RedPale or C.AmberPale
		riskBadge.ZIndex = 84
		riskBadge.Parent = card
		UI.pill(riskBadge)
		
		local riskLabel = Instance.new("TextLabel")
		riskLabel.Size = UDim2.fromScale(1, 1)
		riskLabel.BackgroundTransparency = 1
		riskLabel.Font = F.Medium or Enum.Font.GothamMedium
		riskLabel.TextSize = 10
		riskLabel.TextColor3 = activity.risk >= 50 and C.RedDark or C.AmberDark
		riskLabel.Text = "⚠️ " .. activity.risk .. "% Risk"
		riskLabel.ZIndex = 85
		riskLabel.Parent = riskBadge
	end
	
	-- CRITICAL FIX: Add locked reason label if activity is locked
	if isLocked then
		local lockedReasonLabel = Instance.new("TextLabel")
		lockedReasonLabel.Size = UDim2.new(1, -80, 0, 16)
		lockedReasonLabel.Position = UDim2.new(0, 72, 1, -20)
		lockedReasonLabel.BackgroundTransparency = 1
		lockedReasonLabel.Font = F.Medium or Enum.Font.GothamMedium
		lockedReasonLabel.TextSize = 11
		lockedReasonLabel.TextColor3 = C.RedDark or Color3.fromRGB(185, 28, 28)
		lockedReasonLabel.TextXAlignment = Enum.TextXAlignment.Left
		lockedReasonLabel.Text = lockedMsg
		lockedReasonLabel.ZIndex = 85
		lockedReasonLabel.Parent = card
	end
	
	-- Action button
	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0, 70, 0, 50)
	actionBtn.AnchorPoint = Vector2.new(1, 0.5)
	actionBtn.Position = UDim2.new(1, -12, 0.5, isLocked and -5 or 0)
	actionBtn.BackgroundColor3 = isDisabled and C.Gray400 or pathColor
	actionBtn.Font = F.Button or Enum.Font.GothamBold
	actionBtn.TextSize = 12
	actionBtn.TextColor3 = C.White
	actionBtn.AutoButtonColor = false
	actionBtn.ZIndex = 84
	actionBtn.Parent = card
	UI.corner(actionBtn, 12)
	
	-- Show locked, cost, cooldown, or "Do" button
	if isLocked then
		actionBtn.Text = "🔒"
		actionBtn.TextSize = 20
	elseif isOnCooldown then
		actionBtn.Text = "⏳ Wait"
		actionBtn.TextSize = 10
	elseif activity.cost and activity.cost > 0 then
		actionBtn.Text = formatMoneyShort(activity.cost)
	else
		actionBtn.Text = "Do It"
	end
	
	-- Add cooldown indicator badge if on cooldown (and not locked)
	if isOnCooldown and not isLocked then
		local cooldownBadge = Instance.new("Frame")
		cooldownBadge.Size = UDim2.new(0, 80, 0, 18)
		cooldownBadge.Position = UDim2.new(1, -92, 0, 4)
		cooldownBadge.BackgroundColor3 = C.AmberPale or Color3.fromRGB(254, 243, 199)
		cooldownBadge.ZIndex = 85
		cooldownBadge.Parent = card
		UI.pill(cooldownBadge)
		
		local cooldownLabel = Instance.new("TextLabel")
		cooldownLabel.Size = UDim2.fromScale(1, 1)
		cooldownLabel.BackgroundTransparency = 1
		cooldownLabel.Font = F.Medium or Enum.Font.GothamMedium
		cooldownLabel.TextSize = 9
		cooldownLabel.TextColor3 = C.AmberDark or Color3.fromRGB(180, 83, 9)
		cooldownLabel.Text = "⏳ " .. cooldownMsg
		cooldownLabel.ZIndex = 86
		cooldownLabel.Parent = cooldownBadge
	end
	
	-- Hover effects (only if not disabled)
	if not isDisabled then
		actionBtn.MouseEnter:Connect(function()
			UI.tween(actionBtn, TweenInfo.new(0.12), { 
				BackgroundColor3 = pathInfo.colorDark,
				Size = UDim2.new(0, 74, 0, 54)
			})
			UI.tween(card, TweenInfo.new(0.12), { Position = UDim2.new(0, 0, 0, -1) })
			UI.tween(cardShadow, TweenInfo.new(0.12), { BackgroundTransparency = 0.85 })
		end)
		actionBtn.MouseLeave:Connect(function()
			UI.tween(actionBtn, TweenInfo.new(0.12), { 
				BackgroundColor3 = pathInfo.color,
				Size = UDim2.new(0, 70, 0, 50)
			})
			UI.tween(card, TweenInfo.new(0.12), { Position = UDim2.new(0, 0, 0, 0) })
			UI.tween(cardShadow, TweenInfo.new(0.12), { BackgroundTransparency = 0.92 })
		end)
	end
	
	-- Click handler
	actionBtn.MouseButton1Click:Connect(function()
		if isLocked then
			-- CRITICAL FIX: Show clear, specific locked message instead of generic "keep progressing"
			-- BUG: Old message always said "Keep progressing to unlock this activity!" even when
			-- the issue was choosing hero/villain alignment, not progression. This confused users
			-- who had already picked hero but saw "keep progressing" as if they needed more XP.
			local lockExplanation = lockedMsg
			-- Add context-specific unlock guidance based on what flag is missing
			if activity.requiresFlags then
				if activity.requiresFlags.hero_path then
					lockExplanation = lockExplanation .. "\n\n🦸 Make heroic choices when story events appear! Choose to help people and protect the innocent."
				elseif activity.requiresFlags.villain_path then
					lockExplanation = lockExplanation .. "\n\n😈 Make villainous choices when story events appear! Choose power and self-interest."
				elseif activity.requiresFlags.is_monarch then
					lockExplanation = lockExplanation .. "\n\n👑 Keep progressing on the Royal path to become King/Queen!"
				elseif activity.requiresFlags.married_to_royalty then
					lockExplanation = lockExplanation .. "\n\n💍 You need to marry into the royal family first!"
				elseif activity.requiresFlags.heir_apparent_reached then
					lockExplanation = lockExplanation .. "\n\n📈 Keep gaining royal favor to reach the 'Next to Rule' stage!"
				elseif activity.requiresFlags.mission_completed then
					lockExplanation = lockExplanation .. "\n\n🎯 Complete a regular mission first to unlock this!"
				elseif activity.requiresFlags.is_president then
					lockExplanation = lockExplanation .. "\n\n🇺🇸 Rise through the political ranks to become President of the United States!"
				else
					lockExplanation = lockExplanation .. "\n\n📈 Keep progressing to unlock this activity!"
				end
			else
				lockExplanation = lockExplanation .. "\n\n📈 Keep progressing to unlock this activity!"
			end
			self:showActivityResult(false, lockExplanation, activity, "🔒")
			return
		end
		if isOnCooldown then
			self:showActivityResult(false, "You've already done this activity this year! Wait until next year.", activity, "⏳")
			return
		end
		self:doStoryPathActivity(activity, pathInfo)
	end)
end

function ActivitiesScreen:doStoryPathActivity(activity, pathInfo)
	log("=== DOING STORY PATH ACTIVITY ===")
	log("Path:", pathInfo.id, "Activity:", activity.id)
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: Track local cooldowns to prevent spam
	-- ═══════════════════════════════════════════════════════════════════════════════
	local currentAge = self:getAge()
	self._pathActionCooldowns = self._pathActionCooldowns or {}
	local cooldownKey = pathInfo.id .. "_" .. activity.id
	
	-- Check cost
	if activity.cost and activity.cost > 0 then
		local money = self:getMoney()
		if money < activity.cost then
			self:showActivityResult(false, "Not enough money! You need " .. formatMoneyShort(activity.cost), activity, "💸")
			return
		end
	end
	
	-- Get the DoPathAction remote
	local DoPathAction = getRemote("DoPathAction")
	
	if DoPathAction then
		local success, result = pcall(function()
			return DoPathAction:InvokeServer(pathInfo.id, activity.id)
		end)
		
		if success and result then
			log("Server response:", result.success, result.message)
			log("Promoted:", result.promoted, "New title:", result.newTitle, "Progress gained:", result.progressGain)
			
			if result.success then
				-- ═══════════════════════════════════════════════════════════════════════════════
				-- CRITICAL FIX: Update local cooldown tracking on successful activity
				-- ═══════════════════════════════════════════════════════════════════════════════
				local localCooldown = self._pathActionCooldowns[cooldownKey] or { lastAge = currentAge, usesThisYear = 0 }
				if localCooldown.lastAge ~= currentAge then
					localCooldown.lastAge = currentAge
					localCooldown.usesThisYear = 0
				end
				localCooldown.usesThisYear = localCooldown.usesThisYear + 1
				self._pathActionCooldowns[cooldownKey] = localCooldown
				
				-- Deduct cost locally for immediate feedback
				if activity.cost and activity.cost > 0 and self.playerState then
					self.playerState.Money = (self.playerState.Money or 0) - activity.cost
				end
				
				-- Update progress locally based on server response
				if self.playerState and self.playerState.Flags then
					local statKey = activity.stat or (pathInfo.id .. "_progress")
					local progressGain = result.progressGain or 10
					local currentProgress = self.playerState.Flags[statKey] or 0
					self.playerState.Flags[statKey] = currentProgress + progressGain
					
					-- Also update specific path flags from server
					if result.newFlags then
						for flagName, flagValue in pairs(result.newFlags) do
							self.playerState.Flags[flagName] = flagValue
						end
					end
				end
				
				self:updateInfoBar()
				
				-- CRITICAL FIX: Show special promotion message if promoted
				if result.promoted and result.newTitle then
					-- Show promotion popup with fanfare!
					local promotionMsg = "🎉 PROMOTED TO " .. string.upper(result.newTitle) .. "!\n\n" .. (result.message or "")
					if result.unlockedJob then
						promotionMsg = promotionMsg .. "\n\n🔓 New job unlocked: " .. result.unlockedJob
					end
					self:showActivityResult(true, promotionMsg, activity, "🎉")
				else
					-- Normal success
					local msg = result.message or "Activity completed!"
					if result.progressGain and result.progressGain > 0 then
						msg = msg .. " (+" .. result.progressGain .. " progress)"
					end
					self:showActivityResult(true, msg, activity, pathInfo.emoji)
				end
				
				-- Refresh the current tab to show updated progress and cooldowns
				task.delay(0.5, function()
					if self.currentTab then
						self:switchTab(self.currentTab)
					end
				end)
			else
				self:showActivityResult(false, result.message or "Activity failed!", activity, "❌")
			end
		else
			-- Fallback - simulate locally
			self:simulateStoryPathActivity(activity, pathInfo)
		end
	else
		-- No remote - simulate locally
		self:simulateStoryPathActivity(activity, pathInfo)
	end
end

function ActivitiesScreen:simulateStoryPathActivity(activity, pathInfo)
	log("Simulating story path activity locally:", activity.id)
	
	-- Track cooldowns for simulation fallback too
	local currentAge = self:getAge()
	self._pathActionCooldowns = self._pathActionCooldowns or {}
	local cooldownKey = pathInfo.id .. "_" .. activity.id
	
	-- Check risk
	local caught = false
	if activity.risk and activity.risk > 0 then
		local roll = math.random(1, 100)
		caught = roll <= activity.risk
	end
	
	if caught then
		self:showActivityResult(false, "Things didn't go as planned... You got caught!", activity, "🚨")
	else
		-- Update local cooldown tracking
		local localCooldown = self._pathActionCooldowns[cooldownKey] or { lastAge = currentAge, usesThisYear = 0 }
		if localCooldown.lastAge ~= currentAge then
			localCooldown.lastAge = currentAge
			localCooldown.usesThisYear = 0
		end
		localCooldown.usesThisYear = localCooldown.usesThisYear + 1
		self._pathActionCooldowns[cooldownKey] = localCooldown
		
		-- Deduct cost
		if activity.cost and activity.cost > 0 and self.playerState then
			self.playerState.Money = (self.playerState.Money or 0) - activity.cost
		end
		
		-- Add progress with proper stat tracking
		local progressGain = math.random(8, 18)
		local statKey = activity.stat or (pathInfo.id .. "_progress")
		
		if self.playerState then
			self.playerState.Flags = self.playerState.Flags or {}
			local currentProgress = self.playerState.Flags[statKey] or 0
			local newProgress = currentProgress + progressGain
			self.playerState.Flags[statKey] = newProgress
			
			-- Check for stage advancement locally
			-- CRITICAL FIX: Thresholds MUST match LifeBackend StoryPathStageThresholds!
			local thresholds = {
				political = { 0, 30, 60, 100, 150 },
				criminal = { 0, 25, 50, 80, 120 },
				celebrity = { 0, 20, 50, 80, 120 },
				mafia = { 0, 100, 500, 2000, 10000 },
				-- CRITICAL FIX: royal and royal_born were {0, 25, 50, 80, 120} but should be {0, 15, 35, 60, 100}
				royal = { 0, 15, 35, 60, 100 },
				royal_born = { 0, 15, 35, 60, 100 },
			}
			local stageNames = {
				political = { "Local Office", "Mayor", "Governor", "Senator", "President" },
				criminal = { "Hustler", "Operator", "Lieutenant", "Underboss", "Crime Boss" },
				celebrity = { "Aspiring", "Influencer", "Rising Star", "Celebrity", "Icon" },
				mafia = { "Associate", "Soldier", "Capo", "Underboss", "Don" },
				-- CRITICAL FIX #KID-FRIENDLY-ROYAL-13: Kid-friendly stage names
				royal = { "Newcomer", "Palace Friend", "Royal Helper", "Royal Spouse", "Queen/King's Partner" },
				royal_born = { "Young Prince/Princess", "Growing Royal", "Working Royal", "Next to Rule", "King/Queen" },
			}
			
			local pathThresholds = thresholds[pathInfo.id]
			local pathStages = stageNames[pathInfo.id]
			
			if pathThresholds and pathStages then
				local oldStage = 1
				local newStage = 1
				
				for i, threshold in ipairs(pathThresholds) do
					if currentProgress >= threshold then oldStage = i end
					if newProgress >= threshold then newStage = i end
				end
				
				-- Promotion!
				if newStage > oldStage then
					local newTitle = pathStages[newStage]
					-- President stage requires election - don't say "PROMOTED"
					local flags = self.playerState and self.playerState.Flags or {}
					if pathInfo.id == "political" and newTitle == "President" and not flags.is_president then
						newTitle = "Presidential Candidate"
						self:updateInfoBar()
						self:showActivityResult(true, "🗳️ YOU'RE ELIGIBLE TO RUN FOR PRESIDENT!\n\nYou've built enough influence. A presidential election event will appear soon!", activity, "🗳️")
					else
						-- CRITICAL FIX: Apply gender-aware title conversion
						newTitle = self:getGenderAwareTitle(newTitle)
						self:updateInfoBar()
						self:showActivityResult(true, "🎉 PROMOTED TO " .. string.upper(newTitle) .. "!\n\nYou've advanced on your path!", activity, "🎉")
					end
					
					-- Refresh the current tab to show updated progress
					task.delay(0.5, function()
						if self.currentTab then
							self:switchTab(self.currentTab)
						end
					end)
					return
				end
			end
		end
		
		self:updateInfoBar()
		self:showActivityResult(true, "Success! " .. activity.effect .. " (+" .. progressGain .. " progress)", activity, pathInfo.emoji)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: BitLife-Style Full Event Cards for Activities
-- This shows activities as proper event cards in the main UI, just like real BitLife
-- Activities now trigger narrative events with choices, outcomes, and consequences
-- ═══════════════════════════════════════════════════════════════════════════════

-- ═══════════════════════════════════════════════════════════════════════════════
-- COMPREHENSIVE Activity Event Templates for FULL BitLife-Style Experiences
-- Expanded with 50+ unique event types with multiple variations, choices, and outcomes
-- ═══════════════════════════════════════════════════════════════════════════════
ActivityEventTemplates = {
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- FITNESS & HEALTH ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	gym = {
		{
			title = "💪 Crushing It at the Gym!",
			emoji = "💪",
			texts = {
				"You hit the weights hard today. The burn feels amazing!",
				"You finished an intense workout session at the gym.",
				"You pushed yourself to new limits during today's training.",
				"The gym is your second home. Another great session!",
			},
			choices = {
				{ text = "💪 Flex in the mirror", feed = "Looking swole! You admire your progress!" },
				{ text = "📸 Post a gym selfie", feed = "Your followers are impressed! #GymLife" },
				{ text = "🏃 One more set!", feed = "You pushed through for extra gains!" },
				{ text = "🚿 Hit the showers", feed = "Time to clean up and recover." },
			},
		},
		{
			title = "🏋️ Personal Record!",
			emoji = "🏋️",
			texts = {
				"You just lifted more than ever before!",
				"NEW PR! Your hard work is paying off!",
				"The weights felt light today - you're getting stronger!",
			},
			choices = {
				{ text = "🎉 Celebrate!", feed = "You earned this victory!" },
				{ text = "📝 Log it", feed = "Tracking progress is key!" },
				{ text = "🎯 Set new goal", feed = "Always pushing higher!" },
			},
		},
	},
	meditate = {
		{
			title = "🧘 Deep Meditation",
			emoji = "🧘",
			texts = {
				"You found a quiet spot and cleared your mind...",
				"Deep breaths. Your thoughts slowly fade away...",
				"You achieved a state of pure relaxation and clarity.",
				"The world's chaos melts away as you find inner peace.",
			},
			choices = {
				{ text = "☮️ Namaste", feed = "You feel completely at peace with yourself." },
				{ text = "🌸 Embrace the calm", feed = "Inner peace achieved. Stress melted away." },
				{ text = "🧠 Practice mindfulness", feed = "Your mind feels clearer than ever." },
			},
		},
	},
	run = {
		{
			title = "🏃 Morning Run",
			emoji = "🏃",
			texts = {
				"The pavement flies beneath your feet!",
				"You're in the zone - runner's high achieved!",
				"Fresh air fills your lungs as you push forward.",
			},
			choices = {
				{ text = "🏃 Sprint finish!", feed = "You gave it everything at the end!" },
				{ text = "📱 Check your pace", feed = "Not bad! You're getting faster!" },
				{ text = "🧘 Cool down stretch", feed = "Proper recovery is important." },
			},
		},
	},
	yoga = {
		{
			title = "🧘‍♀️ Yoga Session",
			emoji = "🧘‍♀️",
			texts = {
				"You flow through poses with grace.",
				"Mind, body, and spirit in harmony.",
				"Flexibility and strength in perfect balance.",
			},
			choices = {
				{ text = "🙏 Savasana", feed = "Pure relaxation washes over you." },
				{ text = "💪 Try a harder pose", feed = "You challenged yourself today!" },
				{ text = "🌅 Sun salutation", feed = "Energized and centered." },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- SOCIAL & PARTY ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	party = {
		{
			title = "🎉 Epic Party!",
			emoji = "🎉",
			texts = {
				"The party is in full swing! Music pumping, people dancing!",
				"You arrived at the party and the energy is electric!",
				"What a night! The party is absolutely wild!",
				"Everyone who's anyone is here tonight!",
			},
			choices = {
				{ text = "🕺 Own the dance floor", feed = "You danced like nobody was watching!" },
				{ text = "🍹 Get refreshments", feed = "You grabbed something tasty." },
				{ text = "💬 Work the room", feed = "You made tons of new friends!" },
				{ text = "📸 Take pics", feed = "These memories will last forever!" },
			},
		},
	},
	nightclub = {
		{
			title = "🪩 Club Night!",
			emoji = "🪩",
			texts = {
				"The bass is pumping and the lights are flashing!",
				"You hit the hottest club in town!",
				"The nightclub is packed and the energy is insane!",
				"VIP vibes only tonight!",
			},
			choices = {
				{ text = "💃 Dance all night", feed = "You danced until your feet hurt!" },
				{ text = "🥂 VIP section", feed = "Living that high life!" },
				{ text = "🎧 Request a song", feed = "The DJ played your jam!" },
				{ text = "🏠 Head home", feed = "What a legendary night!" },
			},
		},
	},
	bar = {
		{
			title = "🍹 Hangout Spot",
			emoji = "🍹",
			texts = {
				"You head to your favorite juice bar to unwind.",
				"The vibe at the hangout spot is perfect tonight.",
				"Music plays as you settle in at the lounge.",
			},
			choices = {
				{ text = "💬 Chat with strangers", feed = "You might have just made a new friend!" },
				{ text = "🎱 Play some pool", feed = "Winner stays on!" },
				{ text = "🎤 Karaoke time!", feed = "You killed it on the mic!" },
			},
		},
	},
	concert = {
		{
			title = "🎵 Live Concert!",
			emoji = "🎵",
			texts = {
				"The crowd roars as the band takes the stage!",
				"You're at the show of a lifetime!",
				"The energy is absolutely electric!",
			},
			choices = {
				{ text = "🤘 Rock out!", feed = "You lost your voice screaming!" },
				{ text = "📱 Record a clip", feed = "The sound quality isn't great but memories!" },
				{ text = "👕 Get merch", feed = "New favorite shirt acquired!" },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- EDUCATION & LEARNING ACTIVITIES  
	-- ═══════════════════════════════════════════════════════════════════════════════
	study = {
		{
			title = "📚 Study Session",
			emoji = "📚",
			texts = {
				"You opened your books and got to work...",
				"Time to hit the books and expand your knowledge!",
				"You settled in for some serious studying.",
				"The library is your domain today.",
			},
			choices = {
				{ text = "📖 Deep focus mode", feed = "You absorbed so much knowledge!" },
				{ text = "☕ Study break", feed = "A quick break helps retention." },
				{ text = "👥 Form study group", feed = "Studying together is more fun!" },
			},
		},
	},
	read = {
		{
			title = "📖 Lost in a Book",
			emoji = "📖",
			texts = {
				"You picked up a book and got lost in its pages...",
				"You found a quiet spot to read.",
				"You immersed yourself in a captivating story.",
				"Page after page, you couldn't put it down.",
			},
			choices = {
				{ text = "📚 One more chapter", feed = "Just one more... okay maybe two." },
				{ text = "💭 Reflect on themes", feed = "This book really makes you think." },
				{ text = "⭐ Rate it 5 stars", feed = "Adding to your favorites list!" },
			},
		},
	},
	library = {
		{
			title = "📚 Library Visit",
			emoji = "🏛️",
			texts = {
				"The quiet of the library embraces you.",
				"Rows and rows of knowledge await!",
				"You find your favorite corner in the library.",
			},
			choices = {
				{ text = "📖 Browse new arrivals", feed = "So many interesting titles!" },
				{ text = "💻 Use the computers", feed = "Research time!" },
				{ text = "📝 Find a study spot", feed = "Perfect quiet space found." },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- VACATION & TRAVEL ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	vacation = {
		{
			title = "✈️ Dream Vacation!",
			emoji = "🏝️",
			texts = {
				"You arrived at your vacation destination! Paradise!",
				"The vacation is everything you dreamed of!",
				"Sun, relaxation, and no responsibilities!",
				"This is what life is all about!",
			},
			choices = {
				{ text = "🏖️ Beach day", feed = "The sand between your toes feels amazing!" },
				{ text = "🎢 Adventure time", feed = "You explored every attraction!" },
				{ text = "🍹 Pool lounging", feed = "Maximum relaxation achieved." },
				{ text = "📸 Tourist mode", feed = "Your camera roll is full of memories!" },
			},
		},
	},
	beach = {
		{
			title = "🏖️ Beach Day!",
			emoji = "🏖️",
			texts = {
				"White sand, crystal clear water, perfect weather!",
				"The waves call your name!",
				"Beach vibes only today!",
			},
			choices = {
				{ text = "🏄 Try surfing", feed = "Cowabunga! You caught a wave!" },
				{ text = "🐚 Collect shells", feed = "You found some beautiful treasures!" },
				{ text = "☀️ Work on your tan", feed = "Golden hour glow achieved." },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MEDICAL & WELLNESS ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MEDICAL ACTIVITIES - Simple, clean templates with NO hidden costs!
	-- All choices are FREE once you've paid for the activity itself
	-- ═══════════════════════════════════════════════════════════════════════════════
	doctor = {
		{
			title = "🩺 Doctor's Visit",
			emoji = "🩺",
			texts = {
				"The doctor sees you for your appointment.",
				"Time for your checkup!",
				"The nurse takes your vitals. Everything looks good.",
			},
			choices = {
				{ text = "👍 Thanks, doc!", feed = "The doctor gave you a clean bill of health! +8 Health" },
			},
		},
	},
	doctor_visit = {
		{
			title = "🏥 Full Checkup",
			emoji = "🏥",
			texts = {
				"You get a comprehensive health screening.",
				"The doctor runs all the standard tests.",
				"Time for your annual physical!",
			},
			choices = {
				{ text = "👍 Great to know!", feed = "Everything checked out fine! You're healthy. +8 Health" },
			},
		},
	},
	hospital_treatment = {
		{
			title = "🏨 Hospital Treatment",
			emoji = "🏨",
			texts = {
				"The medical team takes excellent care of you.",
				"Modern medicine works its magic.",
				"You're in good hands at the hospital.",
			},
			choices = {
				{ text = "🙏 Thank you!", feed = "The treatment worked! You're feeling much better. +25 Health" },
			},
		},
	},
	get_surgery = {
		-- CRITICAL FIX #SURGERY-2: Surgery now has success/failure outcomes!
		-- Success outcome (65% chance)
		{
			title = "🔪 Surgery Successful!",
			emoji = "🔪",
			isSuccess = true,
			texts = {
				"The surgery was a success!",
				"You wake up from anesthesia feeling groggy but alive.",
				"The surgical team did an excellent job.",
			},
			choices = {
				{ text = "😌 What a relief!", feed = "Full recovery expected! +40 Health" },
			},
		},
		-- Failure outcome (35% chance)
		{
			title = "😰 Surgery Gone Wrong!",
			emoji = "😰",
			isFailure = true,
			texts = {
				"Something went wrong during the surgery...",
				"The doctors look concerned when you wake up.",
				"There were complications during the procedure.",
			},
			choices = {
				{ text = "😱 Oh no! What happened?!", feed = "Complications! -20 Health -15 Happiness" },
			},
		},
	},
	chiropractor = {
		{
			title = "🦴 Chiropractor",
			emoji = "🦴",
			texts = {
				"Crack! Pop! Your spine feels aligned.",
				"The chiropractor works out all the kinks.",
				"Ahh... that's the spot!",
			},
			choices = {
				{ text = "😌 Much better!", feed = "Your back feels great! +5 Health +3 Happiness" },
			},
		},
	},
	therapist = {
		{
			title = "🧠 Therapy Session",
			emoji = "🧠",
			texts = {
				"Your therapist listens attentively.",
				"A safe space to work through your thoughts.",
				"Mental health is just as important as physical health.",
			},
			choices = {
				{ text = "😌 I feel better", feed = "Talking really helped! +8 Happiness +2 Health" },
			},
		},
	},
	spa = {
		{
			title = "💆 Spa Day",
			emoji = "💆",
			texts = {
				"Pure relaxation and rejuvenation!",
				"You deserve this self-care day!",
				"Time to pamper yourself!",
			},
			choices = {
				{ text = "😌 So relaxing!", feed = "All tension has melted away! +4 Looks +8 Happiness +2 Health" },
			},
		},
	},
	dentist = {
		{
			title = "🦷 Dentist Visit",
			emoji = "🦷",
			texts = {
				"Open wide! Time for your dental checkup.",
				"The dentist gives your teeth a thorough cleaning.",
				"Keeping those pearly whites healthy!",
			},
			choices = {
				{ text = "😁 Pearly whites!", feed = "Your teeth are sparkling clean! +3 Health +2 Looks" },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- HOBBY ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	music = {
		{
			title = "🎵 Making Music",
			emoji = "🎵",
			texts = {
				"You pick up your instrument and start playing.",
				"The notes flow naturally today.",
				"Music is your therapy.",
			},
			choices = {
				{ text = "🎸 Practice scales", feed = "Your technique is improving!" },
				{ text = "🎤 Try a new song", feed = "Nailed it on the third try!" },
				{ text = "🎹 Just jam", feed = "Creative expression at its finest!" },
			},
		},
	},
	art = {
		{
			title = "🎨 Creating Art",
			emoji = "🎨",
			texts = {
				"Canvas ready, inspiration flowing!",
				"Time to express yourself through art.",
				"Creativity wants to come out and play!",
			},
			choices = {
				{ text = "🖌️ Paint freely", feed = "Your creation is beautiful!" },
				{ text = "✏️ Sketch something", feed = "Quick but satisfying art!" },
				{ text = "🧪 Experiment", feed = "Art is all about trying new things!" },
			},
		},
	},
	gaming = {
		{
			title = "🎮 Gaming Time!",
			emoji = "🎮",
			texts = {
				"Controller in hand, game loaded. Let's go!",
				"Time for some quality gaming!",
				"The virtual world awaits!",
			},
			choices = {
				{ text = "🏆 Play ranked", feed = "You climbed the leaderboards!" },
				{ text = "👥 Play with friends", feed = "Best squad ever!" },
				{ text = "🎯 Just for fun", feed = "Games are meant to be enjoyed!" },
			},
		},
	},
	cooking = {
		{
			title = "👨‍🍳 Cooking Up Something",
			emoji = "👨‍🍳",
			texts = {
				"Time to make something delicious!",
				"The kitchen is your domain.",
				"Let's see what masterpiece you can create!",
			},
			choices = {
				{ text = "📖 Follow a recipe", feed = "It turned out perfectly!" },
				{ text = "🧪 Improvise", feed = "Your culinary experiment was a success!" },
				{ text = "🍰 Make dessert", feed = "Sweet treats are the best!" },
			},
		},
	},
	gardening = {
		{
			title = "🌱 Garden Time",
			emoji = "🌱",
			texts = {
				"Hands in the dirt, seeds ready to plant!",
				"Your garden needs some attention.",
				"There's something therapeutic about gardening.",
			},
			choices = {
				{ text = "🌺 Plant flowers", feed = "Beautiful blooms in your future!" },
				{ text = "🥕 Grow veggies", feed = "Farm to table lifestyle!" },
				{ text = "🌿 Tend to plants", feed = "Your green babies are thriving!" },
			},
		},
	},
	photography = {
		{
			title = "📷 Photo Walk",
			emoji = "📷",
			texts = {
				"Camera in hand, ready to capture the world.",
				"There's beauty everywhere if you look for it.",
				"Time to find the perfect shot!",
			},
			choices = {
				{ text = "🌅 Landscape shot", feed = "That golden hour light is perfect!" },
				{ text = "🐕 Wildlife/pets", feed = "Captured the cutest moment!" },
				{ text = "🏙️ Street photography", feed = "Urban stories in every frame!" },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MOVIES & ENTERTAINMENT
	-- ═══════════════════════════════════════════════════════════════════════════════
	movies = {
		{
			title = "🎬 Movie Time!",
			emoji = "🎬",
			texts = {
				"Popcorn? Check. Comfy seat? Check. Let's go!",
				"The previews are starting!",
				"Nothing beats a good movie!",
			},
			choices = {
				{ text = "🍿 Action movie", feed = "The explosions were epic!" },
				{ text = "😂 Comedy", feed = "You laughed until you cried!" },
				{ text = "💕 Romance", feed = "Right in the feels!" },
				{ text = "😱 Horror", feed = "You definitely didn't scream... much." },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- PRISON ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	prison_workout = {
		{
			title = "💪 Yard Workout",
			emoji = "💪",
			texts = {
				"Time to get swole in the yard.",
				"The prison weights are your best friend.",
				"Working out passes the time inside.",
			},
			choices = {
				{ text = "🏋️ Hit the weights", feed = "Your strength is growing!" },
				{ text = "🏃 Run laps", feed = "Cardio keeps you sharp." },
				{ text = "💪 Calisthenics", feed = "Bodyweight gains!" },
			},
		},
	},
	prison_study = {
		{
			title = "📚 Prison Library",
			emoji = "📚",
			texts = {
				"Knowledge is freedom, even behind bars.",
				"The prison library is quiet today.",
				"Time to work on your education.",
			},
			choices = {
				{ text = "📖 Study law", feed = "Working on that appeal!" },
				{ text = "📚 Read novels", feed = "Books are an escape." },
				{ text = "✍️ Write letters", feed = "Staying connected to the outside." },
			},
		},
	},
	prison_job = {
		{
			title = "🔧 Prison Work",
			emoji = "🔧",
			texts = {
				"Another day on work detail.",
				"The job keeps you busy at least.",
				"Earning good time through work.",
			},
			choices = {
				{ text = "👍 Work hard", feed = "Guards noticed your effort." },
				{ text = "🤷 Do the minimum", feed = "Just getting through the day." },
				{ text = "👀 Look for opportunities", feed = "You noticed something useful..." },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- ROYAL ACTIVITIES
	-- ═══════════════════════════════════════════════════════════════════════════════
	royal_duty = {
		{
			title = "👑 Royal Duties",
			emoji = "👑",
			texts = {
				"Your subjects await your presence!",
				"Time to fulfill your royal obligations.",
				"The crown weighs heavy, but duty calls.",
			},
			choices = {
				{ text = "🎀 Open a charity event", feed = "The people love your generosity!" },
				{ text = "🤝 Meet with nobles", feed = "Political alliances strengthened." },
				{ text = "📜 Sign royal decrees", feed = "Your word is law!" },
			},
		},
	},
	royal_leisure = {
		{
			title = "🏰 Royal Leisure",
			emoji = "🏰",
			texts = {
				"Even royalty needs time to relax.",
				"The palace gardens are beautiful this time of day.",
				"A rare moment of peace in royal life.",
			},
			choices = {
				{ text = "🏇 Horseback riding", feed = "A gallant ride through the grounds!" },
				-- CRITICAL FIX #KID-FRIENDLY-ROYAL-14: Kid-friendly text
				{ text = "🎺 Royal concert", feed = "Music fit for royalty!" },
				{ text = "🍵 Tea in the garden", feed = "Refined and relaxing." },
			},
		},
	},
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- MISCHIEF/TROUBLE ACTIVITIES - BitLife-style consequences!
	-- User request: "have trouble do cardresult popups, can get u introuble or fight"
	-- ═══════════════════════════════════════════════════════════════════════════════
	sneak_out = {
		{
			title = "🌃 Sneaking Out!",
			emoji = "🌃",
			texts = {
				"Everyone's asleep... time to make your escape!",
				"You carefully open the window and slip out into the night.",
				"The house is quiet. Perfect time to sneak out!",
			},
			question = "Where do you go?",
			choices = {
				{ text = "🎉 Meet friends at a party", feed = "Wild night with friends!", triggersTrouble = true, troubleChance = 30 },
				{ text = "🚶 Just walk around town", feed = "A peaceful midnight stroll." },
				{ text = "💑 Meet up with someone special", feed = "Secret rendezvous!", triggersTrouble = true, troubleChance = 20 },
				{ text = "🏃 Quick, back inside!", feed = "You chickened out. Smart move?" },
			},
		},
	},
	skip_class = {
		{
			title = "🏫 Skipping Class!",
			emoji = "🏫",
			texts = {
				"School is SO boring today. Maybe you should skip...",
				"You duck into the bathroom and consider ditching class.",
				"The bell rings but you don't feel like going to class.",
			},
			question = "What do you do?",
			choices = {
				{ text = "🍟 Go get food", feed = "Freedom tastes like fries!", triggersTrouble = true, troubleChance = 40 },
				{ text = "🎮 Go home and play games", feed = "Best gaming session ever!", triggersTrouble = true, troubleChance = 50 },
				{ text = "🛒 Hang at the mall", feed = "Mall adventure instead of math!", triggersTrouble = true, troubleChance = 35 },
				{ text = "📚 Actually, go to class", feed = "You decided education matters." },
			},
		},
	},
	party_crash = {
		{
			title = "🎉 Crashing a Party!",
			emoji = "🎉",
			texts = {
				"You heard about a party you weren't invited to...",
				"There's a party tonight. You're not on the list. So what?",
				"A party is happening. Time to invite yourself!",
			},
			question = "How do you get in?",
			choices = {
				{ text = "🚪 Just walk in confidently", feed = "Act like you belong!", triggersTrouble = true, troubleChance = 25 },
				{ text = "🪟 Sneak in the back", feed = "Stealth mode activated!", triggersTrouble = true, troubleChance = 35 },
				{ text = "😎 Pretend you know the host", feed = "Of course I was invited!", triggersTrouble = true, troubleChance = 30 },
				{ text = "🙅 Maybe this isn't a good idea", feed = "Wisdom prevails." },
			},
		},
	},
	vandalize = {
		{
			title = "🎨 Vandalism!",
			emoji = "🎨",
			texts = {
				"You're feeling rebellious. Maybe leave your mark somewhere?",
				"The spray can feels heavy in your hand...",
				"That blank wall is just begging to be tagged.",
			},
			question = "What do you do?",
			choices = {
				{ text = "🖍️ Write your name", feed = "Your tag is now famous!", triggersTrouble = true, troubleChance = 45, triggersFight = true, fightChance = 10 },
				{ text = "🎨 Draw something artistic", feed = "Modern art or vandalism?", triggersTrouble = true, troubleChance = 40 },
				{ text = "💔 Write something mean", feed = "That's just mean...", triggersTrouble = true, troubleChance = 50, triggersFight = true, fightChance = 20 },
				{ text = "🚶 Walk away", feed = "You thought better of it." },
			},
		},
	},
	bully = {
		{
			title = "😠 Being a Bully",
			emoji = "😠",
			texts = {
				"You see someone smaller than you...",
				"An easy target crosses your path.",
				"Maybe you can assert dominance over this kid...",
			},
			question = "What do you do?",
			choices = {
				{ text = "👊 Push them around", feed = "You're a jerk.", triggersTrouble = true, troubleChance = 35, triggersFight = true, fightChance = 40 },
				{ text = "🗣️ Make fun of them", feed = "Words can hurt too.", triggersTrouble = true, troubleChance = 30 },
				{ text = "💰 Take their lunch money", feed = "Theft is theft.", triggersTrouble = true, troubleChance = 45 },
				{ text = "🤝 Actually be nice", feed = "You chose kindness. Respect." },
			},
		},
	},
	steal_parents_car = {
		{
			title = "🚗 Taking the Car!",
			emoji = "🚗",
			texts = {
				"The car keys are just sitting there...",
				"Your parents are asleep. The car is calling to you.",
				"How hard can driving be, really?",
			},
			question = "What do you do?",
			choices = {
				{ text = "🛣️ Just a quick joyride", feed = "Wind in your hair!", triggersTrouble = true, troubleChance = 60 },
				{ text = "🎉 Pick up friends", feed = "You're the cool friend now!", triggersTrouble = true, troubleChance = 70 },
				{ text = "🏎️ Go fast!", feed = "SPEED!", triggersTrouble = true, troubleChance = 80 },
				{ text = "🔑 Put the keys back", feed = "Not worth the risk." },
			},
		},
	},
	break_curfew = {
		{
			title = "⏰ Breaking Curfew!",
			emoji = "⏰",
			texts = {
				"It's way past your curfew but the night is young!",
				"You should be home by now but you're having too much fun.",
				"Curfew? What curfew?",
			},
			question = "How late do you stay out?",
			choices = {
				{ text = "🕐 Just 30 more minutes", feed = "Reasonable rebellion.", triggersTrouble = true, troubleChance = 20 },
				{ text = "🕑 A couple more hours", feed = "Living dangerously!", triggersTrouble = true, troubleChance = 45 },
				{ text = "🌅 All night!", feed = "You're gonna be in SO much trouble!", triggersTrouble = true, troubleChance = 75 },
				{ text = "🏃 Rush home now!", feed = "Smart choice." },
			},
		},
	},
	-- TOS-COMPLIANT: Replaced underage drinking with safe alternatives
	prank_call = {
		{
			title = "📞 Prank Calling!",
			emoji = "📞",
			texts = {
				"You've got a phone and some free time...",
				"Time to make some prank calls!",
				"Who should you call and prank?",
			},
			question = "What prank do you pull?",
			choices = {
				{ text = "🍕 Order fake pizza to neighbor's house", feed = "Classic!", triggersTrouble = true, troubleChance = 20 },
				{ text = "👻 Pretend to be a ghost", feed = "Ooooooooh spooky!", triggersTrouble = true, troubleChance = 15 },
				{ text = "🎤 Do a funny voice", feed = "Your impression was hilarious!", triggersTrouble = true, troubleChance = 10 },
				{ text = "📵 Actually... nevermind", feed = "You hung up." },
			},
		},
	},
	pull_fire_alarm = {
		{
			title = "🚨 The Fire Alarm!",
			emoji = "🚨",
			texts = {
				"You're standing near the fire alarm...",
				"The temptation is real...",
				"One pull and chaos erupts!",
			},
			question = "Do you do it?",
			choices = {
				{ text = "🚨 PULL IT!", feed = "ALARM BLARING! Everyone evacuates!", triggersTrouble = true, troubleChance = 50 },
				{ text = "🤔 Look around first", feed = "You check for cameras...", triggersTrouble = true, troubleChance = 35 },
				{ text = "🚶 Walk away", feed = "Not worth the risk." },
			},
		},
	},
	food_fight = {
		{
			title = "🍕 Food Fight Time!",
			emoji = "🍕",
			texts = {
				"The cafeteria is buzzing with energy...",
				"Someone's mashed potatoes look like a perfect projectile...",
				"It's now or never!",
			},
			question = "How do you start it?",
			choices = {
				{ text = "🥧 Throw a pie!", feed = "PIE TO THE FACE! It's ON!", triggersTrouble = true, troubleChance = 40 },
				{ text = "🍝 Fling some spaghetti", feed = "Noodles flying everywhere!", triggersTrouble = true, troubleChance = 35 },
				{ text = "🥗 Toss a salad", feed = "Healthy chaos!", triggersTrouble = true, troubleChance = 30 },
				{ text = "😇 Keep eating", feed = "You're a good kid." },
			},
		},
	},
	toilet_paper_house = {
		{
			title = "🧻 TP'ing a House!",
			emoji = "🧻",
			texts = {
				"Armed with toilet paper, you approach your target...",
				"The neighbor's house will look great covered in TP!",
				"It's time to decorate someone's yard!",
			},
			question = "How thorough are you?",
			choices = {
				{ text = "🌳 Just the trees", feed = "A tasteful decoration!", triggersTrouble = true, troubleChance = 20 },
				{ text = "🏠 The whole house", feed = "Maximum coverage achieved!", triggersTrouble = true, troubleChance = 40 },
				{ text = "🚗 Include their car", feed = "You went ALL out!", triggersTrouble = true, troubleChance = 55 },
				{ text = "🏃 Run away before starting", feed = "Cold feet." },
			},
		},
	},
	ring_doorbell_run = {
		{
			title = "🔔 Ding Dong Ditch!",
			emoji = "🔔",
			texts = {
				"Classic prank time! Ring and run!",
				"You creep up to the front door...",
				"The doorbell is right there. You know what to do.",
			},
			question = "What's your strategy?",
			choices = {
				{ text = "🔔 Ring once and bolt!", feed = "Speed is key!", triggersTrouble = true, troubleChance = 15 },
				{ text = "🔔🔔 Ring multiple times", feed = "Maximum annoyance!", triggersTrouble = true, troubleChance = 30, triggersFight = true, fightChance = 10 },
				{ text = "👀 Wait and watch them open it", feed = "Risky but satisfying!", triggersTrouble = true, troubleChance = 40 },
				{ text = "🚶 Walk away casually", feed = "Maybe not today." },
			},
		},
	},
	-- TOS-COMPLIANT: Removed alcohol and gambling references
	hack_school_wifi = {
		{
			title = "💻 Hacking the WiFi!",
			emoji = "💻",
			texts = {
				"You've been studying network security...",
				"The school WiFi password is too easy...",
				"Time to show off your hacker skills!",
			},
			question = "What do you do once you're in?",
			choices = {
				{ text = "📶 Just use free WiFi", feed = "Unlimited data!", triggersTrouble = true, troubleChance = 15 },
				{ text = "🎵 Change the playlist", feed = "Rick Roll the whole school!", triggersTrouble = true, troubleChance = 30 },
				{ text = "🖥️ Access the admin panel", feed = "You're in deep now...", triggersTrouble = true, troubleChance = 50 },
				{ text = "🚫 Log out immediately", feed = "You got scared." },
			},
		},
	},
	cheat_test = {
		{
			title = "📝 Cheating on a Test!",
			emoji = "📝",
			texts = {
				"The test is impossible. You didn't study at all.",
				"Your neighbor's answers are right there...",
				"Desperate times call for desperate measures.",
			},
			question = "How do you cheat?",
			choices = {
				{ text = "👀 Peek at neighbor's paper", feed = "Subtle glances...", triggersTrouble = true, troubleChance = 35 },
				{ text = "📱 Hidden phone", feed = "Technology to the rescue!", triggersTrouble = true, troubleChance = 45 },
				{ text = "✍️ Notes on your hand", feed = "Classic cheat method!", triggersTrouble = true, troubleChance = 30 },
				{ text = "📖 Actually try to remember", feed = "You did your best honestly." },
			},
		},
	},
	prank_sibling = {
		{
			title = "😈 Pranking Your Sibling!",
			emoji = "😈",
			texts = {
				"Your sibling has it coming...",
				"Time to get some revenge on your brother/sister!",
				"The perfect prank opportunity has arrived!",
			},
			question = "What prank do you pull?",
			choices = {
				{ text = "🕷️ Fake spider in their bed", feed = "SCREAM! Totally worth it!", triggersFight = true, fightChance = 25 },
				{ text = "💦 Water bucket above door", feed = "SPLASH! Drenched!", triggersFight = true, fightChance = 30 },
				{ text = "🌶️ Hot sauce in their food", feed = "Their face turned RED!", triggersFight = true, fightChance = 40 },
				{ text = "🤗 Maybe just a harmless joke", feed = "Kept it light-hearted." },
			},
		},
	},
}

function ActivitiesScreen:showActivityEventCard(activityId, success, serverMessage, item)
	-- Check if we have the callback and should show full event cards
	if not self.onShowEventCard then
		-- Fall back to simple result modal
		self:showActivityResult(success, serverMessage, item, item and item.emoji or "✨")
		return
	end
	
	-- Check for combat event templates first
	local templates = (CombatEventTemplates and CombatEventTemplates[activityId]) or (ActivityEventTemplates and ActivityEventTemplates[activityId])
	local template = templates and templates[math.random(#templates)]
	
	-- If no specific template, create a generic one
	if not template then
		local itemEmoji = item and item.emoji or "✨"
		local itemName = item and item.name or "Activity"
		
		template = {
			title = itemEmoji .. " " .. itemName,
			emoji = itemEmoji,
			texts = { serverMessage or "You completed the activity!" },
			choices = {
				{ text = success and "👍 Nice!" or "😔 Oh well", feed = success and "Done!" or "Better luck next time." },
			},
		}
	end
	
	-- Pick a random text from the template
	local eventText = template.texts[math.random(#template.texts)]
	
	-- Add the server result message if it's different
	if serverMessage and serverMessage ~= eventText then
		eventText = eventText .. "\n\n" .. serverMessage
	end
	
	-- CRITICAL FIX #SURGERY-EFFECT: Don't show effect text when activity fails!
	-- User bug: "ON THE SURGERY IT SAYS COMPLICATIONS -20 HEALTH -15 HAPPINESS AND THEN +40 HEALTH (35% RISK) UNDER IT"
	-- Only show effect info if activity succeeded AND it's not a failure template
	local isFailureResult = not success or (template and template.isFailure)
	if item and item.effect and item.effect ~= "??" and not isFailureResult then
		eventText = eventText .. "\n\n📊 " .. item.effect
	end
	
	-- Create the event card
	local eventCard = {
		id = "activity_" .. activityId .. "_" .. math.random(10000),
		title = template.title,
		emoji = template.emoji,
		text = eventText,
		question = template.question or "What happened?",
		choices = template.choices,
		category = success and "activity" or "disaster",
		isCombatEvent = item and item.isCombat,
	}
	
	-- Show the event card via the callback
	self.onShowEventCard(eventCard, function(choiceIndex, choiceData)
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: ALWAYS show result after activity choice
		-- User feedback: "I CLICK ONE OF THE CHOICES AND IT JUST DISAPPEARS NUN ELSE POPUPS"
		-- The callback was only logging the choice but not showing any result!
		-- ═══════════════════════════════════════════════════════════════════════════════
		
		-- Handle combat event choices
		if choiceData and choiceData.triggersCombat then
			log("Combat triggered! Context:", choiceData.context)
			-- The server would handle actual combat
			-- Show a combat result
			self:showActivityResult(true, "The fight went down! " .. (choiceData.feed or ""), item, "👊")
		else
			-- Regular activity event choice - SHOW THE RESULT!
			log("Activity event choice made:", choiceIndex)
			
			-- Get the feed text from the choice (what happened)
			local feedText = choiceData and choiceData.feed
			if feedText then
				-- Show result with the choice's feedback
				self:showActivityResult(success, feedText, item, template.emoji or item.emoji or "✨")
			elseif choiceData and choiceData.text then
				-- Use choice text as result
				self:showActivityResult(success, "You chose: " .. choiceData.text, item, template.emoji or item.emoji or "✨")
			else
				-- Generic success message based on original server message
				self:showActivityResult(success, serverMessage or "Activity complete!", item, template.emoji or item.emoji or "✨")
			end
		end
	end)
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: BitLife-Style Activity Result Card
-- This creates a proper event-style card for activity completion, matching the
-- look and feel of the main life event cards for a premium experience
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:showActivityResult(success, message, item, emoji, wasCaught, serverStatChanges)
	-- CRITICAL FIX: Don't show activity result if we're in a chain popup!
	-- Bug: Chain popup shows, then showActivityResult immediately overwrites/closes it
	if self._inChainPopup then
		log("SKIPPING showActivityResult - chain popup is active")
		return
	end
	
	-- CRITICAL: Log the result for debugging
	log("=== SHOWING ACTIVITY RESULT ===")
	log("Success:", success, "Message:", message, "Item:", item and item.name or "nil", "Emoji:", emoji, "wasCaught:", wasCaught)
	if serverStatChanges then
		log("Server stat changes received:", serverStatChanges)
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: If wasCaught is true, ALWAYS show RED card (failure)
	-- User feedback: "I WON IT SAYS I GOT CAUGHT AND WENT 4 YEARS AND THE CARD WAS GREEN STILL"
	-- The minigame win reduces risk but doesn't guarantee success - if caught, show RED
	-- ═══════════════════════════════════════════════════════════════════════════════
	local isActualSuccess = success and not wasCaught
	
	-- Determine the title based on context
	local title = "Activity Complete!"
	local itemName = item and item.name or "Activity"
	local itemEmoji = item and item.emoji or emoji or "📋"
	
	-- CRITICAL FIX: Distinguish "locked" activities from "failed" activities
	-- BUG: Clicking a locked activity showed "Activity Failed" which is misleading.
	-- Users thought the activity broke, not that it's intentionally locked.
	-- The lock emoji ("🔒") is passed when the activity is locked, so check for it.
	local isLockedActivity = (emoji == "🔒")
	
	-- Determine appropriate title based on the type of activity
	local isCrimeActivity = item and item.isCrime == true
	if not isCrimeActivity and item and item.stat then
		local statId = item.stat or ""
		if statId == "political_influence" or statId == "royal_favor" or statId == "fame" 
			or statId == "power_progress" or statId == "double_lives_progress"
			or statId == "mob_respect" or statId == "mafia_progress" then
			isCrimeActivity = false
		end
	end
	if not isCrimeActivity and item and item.risk then
		local itemId = item.id or ""
		local crimeIds = {pickpocket=1, shoplifting=1, vandalism=1, assault=1, burglary=1, 
			robbery=1, bank_robbery=1, grand_theft_auto=1, arson=1, mugging=1, 
			drug_dealing=1, fraud=1, hacking_crime=1, identity_theft=1, counterfeiting=1}
		isCrimeActivity = crimeIds[itemId] ~= nil
	end

	if isLockedActivity then
		title = "🔒 Not Available Yet"
	elseif wasCaught then
		title = "🚔 Busted!"
	elseif item then
		if isCrimeActivity then
			title = isActualSuccess and "Crime Successful!" or "Crime Failed!"
		elseif item.id and (item.id:find("prison") or item.id:find("jail")) then
			title = isActualSuccess and "Prison Activity" or "That Backfired!"
		elseif item.id and (item.id:find("mischief") or item.id:find("prank") or item.id:find("sneak") or item.id:find("trouble")) then
			title = isActualSuccess and "Mischief Managed! 😈" or "Caught in the Act!"
		elseif item.risk and not isActualSuccess then
			title = "Activity Failed"
		elseif item.effect then
			title = isActualSuccess and (itemName or "Activity Complete!") or "Activity Failed"
		else
			title = isActualSuccess and "Done!" or "Uh oh..."
		end
	else
		title = isActualSuccess and "Success!" or "Failed!"
	end
	
	-- CRITICAL FIX: Use isActualSuccess for colors (caught = ALWAYS RED)
	-- CRITICAL FIX: Locked activities show AMBER/WARNING color, not RED failure color
	-- BUG: Locked activities showed red "Activity Failed" card - looked broken, not locked
	local shellColor, shellStroke, pale
	if isLockedActivity then
		-- Amber/warning color for locked activities
		shellColor = C.Amber or Color3.fromRGB(245, 158, 11)
		shellStroke = C.AmberDark or Color3.fromRGB(180, 83, 9)
		pale = C.AmberPale or Color3.fromRGB(254, 243, 199)
	elseif isActualSuccess then
		shellColor = C.Green
		shellStroke = C.GreenDark
		pale = C.GreenPale
	else
		shellColor = C.Red
		shellStroke = C.RedDark
		pale = C.RedPale
	end
	
	-- Update the result modal UI
	self.resultModal.shell.BackgroundColor3 = shellColor
	self.resultModal.shellStroke.Color = shellStroke
	self.resultModal.emojiFrame.BackgroundColor3 = pale
	
	-- CRITICAL UI FIX: Better emoji display
	local displayEmoji = emoji
	if not displayEmoji or displayEmoji == "OK" or displayEmoji == "Done!" then
		displayEmoji = success and (itemEmoji or "✨") or "😔"
	elseif displayEmoji == "X" or displayEmoji == "Error" or displayEmoji == "Failed" then
		displayEmoji = "❌"
	elseif displayEmoji == "Success!" then
		displayEmoji = itemEmoji or "💰"
	elseif displayEmoji == "Caught!" then
		displayEmoji = "🚔"
	elseif displayEmoji == "Chaos!" then
		displayEmoji = "🔥"
	elseif displayEmoji == "Snitched!" then
		displayEmoji = "🤫"
	end
	self.resultModal.emojiLabel.Text = displayEmoji
	
	-- Set title with activity name context
	self.resultModal.titleLabel.Text = title
	self.resultModal.titleLabel.TextColor3 = isActualSuccess and C.GreenDark or C.RedDark
	
	-- CRITICAL FIX: Better message formatting for BitLife-style
	local displayMessage = message or (isActualSuccess and "You did it!" or "Something went wrong...")
	
	-- Add activity context if message is too generic
	if displayMessage == "Activity completed." or displayMessage == "You did it!" then
		if item and item.name then
			displayMessage = "You successfully completed " .. string.lower(item.name) .. "!"
		end
	end
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: SHOW STAT CHANGES IN RESULT POPUP!
	-- User bug: "I CLICKED OK IT DIDNT GIVE THE STAT IT SAID"
	-- The stats ARE applied on server - now we show what actually changed!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- Get stat changes from the 6th argument (passed from doActivity)
	-- The function signature is: showActivityResult(success, message, item, emoji, wasCaught, statChanges)
	-- We access it via the passed arguments (statChanges would be arg 6 if we add it)
	
	-- Build stat changes display string
	local statChangesText = ""
	
	-- ═══════════════════════════════════════════════════════════════════════════════
	-- CRITICAL FIX: PRIORITIZE SERVER STAT CHANGES!
	-- User complaint: "Activities like happiness or any stat doesn't actually give it 
	-- nicely to me like how LifeClient cardpop ups do"
	-- Now we use actual server-provided stat changes when available!
	-- ═══════════════════════════════════════════════════════════════════════════════
	
	-- First priority: Use actual stat changes from server if available
	if serverStatChanges and type(serverStatChanges) == "table" and isActualSuccess then
		local statParts = {}
		for stat, amount in pairs(serverStatChanges) do
			if type(amount) == "number" and amount ~= 0 then
				local sign = amount >= 0 and "+" or ""
				-- Emoji mapping for all stat types
				local statEmoji = ""
				if stat == "Happiness" then statEmoji = "😊"
				elseif stat == "Health" then statEmoji = "💪"
				elseif stat == "Smarts" then statEmoji = "🧠"
				elseif stat == "Looks" then statEmoji = "✨"
				elseif stat == "Popularity" then statEmoji = "👥"
				elseif stat == "Fame" then statEmoji = "⭐"
				elseif stat == "Respect" then statEmoji = "🤝"
				elseif stat == "Money" then statEmoji = "💰"
				elseif stat == "Diplomacy" then statEmoji = "🌍"
				elseif stat == "Heat" then statEmoji = "🔥"
				elseif stat == "Karma" then statEmoji = "☯️"
				elseif stat == "Followers" then statEmoji = "📱"
				elseif stat == "Charisma" then statEmoji = "💬"
				elseif stat == "Fitness" then statEmoji = "🏃"
				elseif stat == "Willpower" then statEmoji = "🧘"
				elseif stat == "Craziness" then statEmoji = "🤪"
				elseif stat == "Crime" then statEmoji = "💣"
				else statEmoji = "📊"
				end
				-- Format money differently (with $ and commas)
				local valueText
				if stat == "Money" then
					if math.abs(amount) >= 1000000 then
						valueText = string.format("%s$%.1fM", sign, amount / 1000000)
					elseif math.abs(amount) >= 1000 then
						valueText = string.format("%s$%dk", sign, math.floor(amount / 1000))
					else
						valueText = string.format("%s$%d", sign, amount)
					end
				else
					valueText = string.format("%s%d %s", sign, amount, stat)
				end
				table.insert(statParts, string.format("%s %s", statEmoji, valueText))
			end
		end
		if #statParts > 0 then
			statChangesText = "\n\n" .. table.concat(statParts, "  ")
			log("Using server stat changes:", statChangesText)
		end
	-- Second priority: Check if the item has effect text we can display
	-- CRITICAL FIX: Only show effect text if it doesn't contain ranges like "$50K-500K"
	-- CRITICAL FIX #SURGERY-EFFECT-2: Don't show effect for risky activities (hasRisk)
	elseif item and item.effect and isActualSuccess then
		local effectText = item.effect
		-- Don't show effects that have ranges (indicated by "-" in dollar amounts)
		-- or are just descriptions of what MIGHT happen
		-- ALSO don't show for hasRisk activities - their effect is conditional!
		local hasRange = effectText:match("%$%d+[KkMm]?%s*%-%s*%$?%d+") or effectText:match("%$%d+[KkMm]?%s*%-%s*%d+")
		local isRiskyActivity = item.risk or item.hasRisk
		if not hasRange and not isRiskyActivity then
			-- Only show for non-crime/non-risky activities without reward ranges
			statChangesText = "\n\n📊 " .. effectText
		end
	end
	
	-- Third priority: Use hardcoded effectItems mapping as fallback
	-- This is used when server doesn't provide stat changes but we know what they should be
	if statChangesText == "" and item and item.id then
		-- ═══════════════════════════════════════════════════════════════════════════════
		-- CRITICAL FIX: EXPANDED effectItems mapping for ALL activities!
		-- User complaint: "Royal activities show +Popularity not +5 Popularity"
		-- Added: Royal, Crime, Mafia, Fame, and all other activity stat changes
		-- ═══════════════════════════════════════════════════════════════════════════════
		local effectItems = {
			-- Standard Mind activities
			read = { Smarts = 5, Happiness = 2 },
			study = { Smarts = 6 },
			meditate = { Happiness = 5, Health = 4 },  -- BUFFED: Meditation gives more health
			library = { Smarts = 4, Happiness = 2 },
			puzzle = { Smarts = 4 },
			chess = { Smarts = 5 },
			learn_instrument = { Smarts = 3, Happiness = 4 },
			
			-- Body/Health activities
			-- CRITICAL FIX: Buffed health gains - user feedback "health is hard to manage"
			gym = { Health = 8, Looks = 3 },  -- BUFFED from 6/2
			run = { Health = 7, Happiness = 3 },  -- BUFFED from 5/2
			yoga = { Health = 6, Happiness = 4 },  -- BUFFED from 4/3
			spa = { Looks = 3, Happiness = 4, Health = 2 },  -- Added health bonus
			salon = { Looks = 3, Happiness = 2 },
			martial_arts = { Health = 6, Looks = 3 },  -- BUFFED from 4/2
			swimming = { Health = 7, Happiness = 4 },  -- BUFFED from 5/3
			cycling = { Health = 7, Happiness = 3 },  -- BUFFED from 5/2
			walk = { Health = 4, Happiness = 3 },  -- BUFFED from 3/2
			doctor = { Health = 8 },  -- BUFFED from 5
			dentist = { Health = 3 },  -- BUFFED from 2
			
			-- Social activities
			party = { Happiness = 5 },
			hang_with_friends = { Happiness = 6 },
			nightclub = { Happiness = 6, Health = -2 },
			tv = { Happiness = 2 },
			games = { Happiness = 4, Smarts = 1 },
			movies = { Happiness = 3 },
			concert = { Happiness = 5 },
			vacation = { Happiness = 8, Health = 2 },
			arcade = { Happiness = 3, Smarts = 1 },
			karaoke = { Happiness = 4 },
			shopping = { Happiness = 4, Looks = 2 },
			beach = { Happiness = 5, Health = 2 },
			camping = { Happiness = 4, Health = 3 },
			
			-- ═══════════════════════════════════════════════════════════════════════════
			-- ROYAL ACTIVITIES - Show actual stat numbers!
			-- ═══════════════════════════════════════════════════════════════════════════
			public_appearance = { Popularity = 5, Happiness = 3 },
			charity_visit = { Popularity = 8, Happiness = 3 },
			state_dinner = { Popularity = 10, Smarts = 2 },
			open_parliament = { Popularity = 15, Respect = 5 },
			knight_ceremony = { Popularity = 8, Respect = 5 },
			royal_wedding = { Happiness = 5, Popularity = 3 },
			military_review = { Popularity = 6, Respect = 3 },
			charity_gala = { Popularity = 12, Fame = 5 },
			royal_polo = { Health = 5, Happiness = 8 },
			royal_hunt = { Health = 5, Happiness = 5 },
			royal_yacht = { Happiness = 15, Health = 3 },
			royal_ball = { Happiness = 12, Fame = 5 },
			royal_council = { Smarts = 5, Popularity = 3 },
			royal_decree = { Fame = 10, Popularity = 8 },
			royal_tutor = { Smarts = 8, Happiness = 2 },
			royal_languages = { Smarts = 5 },
			royal_etiquette = { Smarts = 3, Looks = 2 },
			royal_charity_gala = { Fame = 8, Happiness = 10 },
			royal_state_visit = { Fame = 8, Happiness = 6 },
			royal_ceremony = { Fame = 8, Happiness = 12 },
			royal_public_appearance = { Fame = 5, Happiness = 8 },
			
			-- ═══════════════════════════════════════════════════════════════════════════
			-- CRIME ACTIVITIES - REMOVED hardcoded money values!
			-- BUG FIX: Was showing extra "$500" or "$2k" text after crime success message
			-- because server already sends actual amount earned - don't need fallback
			-- Crime results get their money from server response, not effectItems
			-- ═══════════════════════════════════════════════════════════════════════════
			
			-- ═══════════════════════════════════════════════════════════════════════════
			-- MAFIA ACTIVITIES - REMOVED hardcoded money values!
			-- BUG FIX: Mafia operations have 'risk' so they're already guarded, but
			-- these entries used wrong IDs anyway (mob_collection vs collect_protection)
			-- Server already sends actual money earned for mafia ops
			-- Only keeping non-money stat effects for activities without risk
			-- ═══════════════════════════════════════════════════════════════════════════
			
			-- ═══════════════════════════════════════════════════════════════════════════
			-- FAME/CELEBRITY ACTIVITIES
			-- ═══════════════════════════════════════════════════════════════════════════
			photo_shoot = { Fame = 5, Looks = 3 },
			interview = { Fame = 8 },
			red_carpet = { Fame = 10, Looks = 5 },
			music_video = { Fame = 12, Happiness = 5 },
			album_recording = { Fame = 10, Money = 50000 },
			concert_tour = { Fame = 20, Money = 100000 },
			movie_role = { Fame = 15, Money = 75000 },
			tv_appearance = { Fame = 8, Money = 10000 },
			endorsement = { Fame = 5, Money = 25000 },
			social_media_post = { Fame = 3 },
			autograph_signing = { Fame = 5, Happiness = 3 },
			fan_meet = { Fame = 5, Happiness = 5 },
		}
		
		local activityStats = effectItems[item.id]
		-- CRITICAL FIX: Skip effectItems for crimes (items with risk) because
		-- server already sends actual money earned - don't want duplicate display
		-- Bug report: "burglary shows $500 under the success message"
		if activityStats and isActualSuccess and not item.risk then
			local statParts = {}
			for stat, amount in pairs(activityStats) do
				local sign = amount >= 0 and "+" or ""
				-- ═══════════════════════════════════════════════════════════════════════════
				-- CRITICAL FIX: EXPANDED emoji mapping for all stat types!
				-- User complaint: "Royal activities show +Popularity not +5 Popularity"
				-- Now shows actual numbers with appropriate emojis for ALL stats
				-- ═══════════════════════════════════════════════════════════════════════════
				local emoji = ""
				if stat == "Happiness" then emoji = "😊"
				elseif stat == "Health" then emoji = "💪"
				elseif stat == "Smarts" then emoji = "🧠"
				elseif stat == "Looks" then emoji = "✨"
				elseif stat == "Popularity" then emoji = "👥"
				elseif stat == "Fame" then emoji = "⭐"
				elseif stat == "Respect" then emoji = "🤝"
				elseif stat == "Money" then emoji = "💰"
				elseif stat == "Diplomacy" then emoji = "🤝"
				elseif stat == "Heat" then emoji = "🔥"
				elseif stat == "Karma" then emoji = "☯️"
				elseif stat == "Followers" then emoji = "📱"
				elseif stat == "Charisma" then emoji = "💬"
				elseif stat == "Fitness" then emoji = "🏃"
				else emoji = "📊"
				end
				-- Format money differently (with $ and commas)
				local valueText
				if stat == "Money" then
					if amount >= 1000 then
						valueText = string.format("$%dk", math.floor(amount / 1000))
					else
						valueText = string.format("$%d", amount)
					end
				else
					valueText = string.format("%s%d %s", sign, amount, stat)
				end
				table.insert(statParts, string.format("%s %s", emoji, valueText))
			end
			if #statParts > 0 then
				statChangesText = "\n\n" .. table.concat(statParts, "  ")
			end
		end
	end
	
	displayMessage = displayMessage .. statChangesText
	
	self.resultModal.messageLabel.Text = displayMessage
	self.resultModal.okButton.BackgroundColor3 = shellColor
	self.resultModal.okButton.Text = isActualSuccess and "👍 Awesome!" or "😔 Okay..."

	-- Show the modal
	if self.resultModal.show then
		self.resultModal.show()
	elseif UI.showModal then
		UI.showModal(self.resultModal)
	end
end

-- Legacy showResult for backwards compatibility
function ActivitiesScreen:showResult(success, message, emoji)
	local shellColor = success and C.Green or C.Red
	local shellStroke = success and C.GreenDark or C.RedDark
	local pale = success and C.GreenPale or C.RedPale

	self.resultModal.shell.BackgroundColor3 = shellColor
	self.resultModal.shellStroke.Color = shellStroke
	self.resultModal.emojiFrame.BackgroundColor3 = pale
	
	-- CRITICAL UI FIX: Better default emojis
	local displayEmoji = emoji
	if not displayEmoji or displayEmoji == "OK" or displayEmoji == "Done!" then
		displayEmoji = success and "✨" or "😔"
	elseif displayEmoji == "X" or displayEmoji == "Error" or displayEmoji == "Failed" then
		displayEmoji = "❌"
	elseif displayEmoji == "Success!" then
		displayEmoji = "💰"
	elseif displayEmoji == "Caught!" then
		displayEmoji = "🚔"
	elseif displayEmoji == "Chaos!" then
		displayEmoji = "🔥"
	elseif displayEmoji == "Snitched!" then
		displayEmoji = "🤫"
	end
	self.resultModal.emojiLabel.Text = displayEmoji
	
	-- CRITICAL UI FIX: More descriptive titles based on context
	local title = success and "Activity Complete!" or "Uh oh..."
	if emoji == "Caught!" then title = "Busted!" end
	if emoji == "Chaos!" then title = "Prison Riot!" end
	
	self.resultModal.titleLabel.Text = title
	self.resultModal.titleLabel.TextColor3 = success and C.GreenDark or C.RedDark
	self.resultModal.messageLabel.Text = message or (success and "You did it!" or "Something went wrong...")
	self.resultModal.okButton.BackgroundColor3 = shellColor
	self.resultModal.okButton.Text = success and "👍 Awesome!" or "😔 Okay..."

	-- Use custom show method if available, fallback to UI.showModal
	if self.resultModal.show then
		self.resultModal.show()
	elseif UI.showModal then
		UI.showModal(self.resultModal)
	end
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Silently ignore rate-limited clicks
-- User feedback: "its weird theres like two wait things... we dont need two of those things only 1"
-- Previously this showed a full result popup, which was annoying and redundant
-- Now we show a proper rate limit popup with hourglass
-- ═══════════════════════════════════════════════════════════════════════════════
function ActivitiesScreen:showQuickToast(message, duration)
	-- Show a proper rate limit modal using the result modal system
	-- Use hourglass emoji for the button to indicate "wait"
	-- Red borders to match failure styling
	self.resultModal.shell.BackgroundColor3 = C.Red
	self.resultModal.shellStroke.Color = C.RedDark
	self.resultModal.emojiFrame.BackgroundColor3 = C.RedPale
	self.resultModal.emojiLabel.Text = "⏳"
	self.resultModal.titleLabel.Text = "Please Wait"
	self.resultModal.titleLabel.TextColor3 = C.RedDark
	self.resultModal.messageLabel.Text = message or "Activity failed, please wait a moment"
	self.resultModal.okButton.BackgroundColor3 = C.Red
	self.resultModal.okButton.Text = "⏳ Okay"

	if self.resultModal.show then
		self.resultModal.show()
	else
		self.resultModal.overlay.Visible = true
	end
end

function ActivitiesScreen:show()
	log("=== SHOWING ActivitiesScreen ===")
	local inJail = self:isInJail()
	log("Current state - Age:", self:getAge(), "Money:", self:getMoney(), "InJail:", inJail, "JailYearsLeft:", self:getJailYearsLeft())

	-- Rebuild tabs (jail vs normal mode)
	self:rebuildTabs()
	self:updateInfoBar()

	-- Set appropriate starting tab
	if inJail then
		self.currentTab = "prison"
	elseif self.currentTab == "prison" then
		-- Was viewing prison but no longer in jail - switch to normal tab
		self.currentTab = "mindbody"
	end

	self:switchTab(self.currentTab)
	self:applyTheme() -- Apply theme after rebuilding UI
	UI.slideInScreen(self.overlay, "right")
	self.isVisible = true
	log("✅ ActivitiesScreen is now visible")
end

function ActivitiesScreen:hide()
	log("=== HIDING ActivitiesScreen ===")
	UI.slideOutScreen(self.overlay, "right", function()
		self.resultModal.overlay.Visible = false
		self.minigameOverlay.Visible = false
		log("✅ ActivitiesScreen hidden, modals cleaned up")
	end)
	self.isVisible = false
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- DARK MODE SUPPORT - Helper functions
-- NOTE: DarkColors and LightColors are now defined at the TOP of the file
-- ═══════════════════════════════════════════════════════════════════════════════

-- Helper: Check if two colors are similar (within tolerance)
local function colorsMatch(c1, c2, tolerance)
	tolerance = tolerance or 15
	local r1, g1, b1 = c1.R * 255, c1.G * 255, c1.B * 255
	local r2, g2, b2 = c2.R * 255, c2.G * 255, c2.B * 255
	return math.abs(r1 - r2) <= tolerance and math.abs(g1 - g2) <= tolerance and math.abs(b1 - b2) <= tolerance
end

-- Helper: Check if color is "white-ish" (light background)
local function isWhitish(color)
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	return r > 230 and g > 230 and b > 230
end

-- Helper: Check if color is "light gray" (Gray50-Gray200 range)
local function isLightGray(color)
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	return r > 200 and g > 200 and b > 200 and r < 255
end

-- Helper: Check if color is "dark text" (Gray600-Gray900 range)
local function isDarkText(color)
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	return r < 120 and g < 120 and b < 140
end

-- Helper: Check if color is "medium gray text" (Gray400-Gray600 range)
local function isMediumGrayText(color)
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	return r >= 75 and r <= 160 and g >= 80 and g <= 170 and b >= 90 and b <= 180
end

-- ═══════════════════════════════════════════════════════════════════════════════
-- CRITICAL FIX: Helper functions to detect DARK colors (for light mode restoration)
-- ═══════════════════════════════════════════════════════════════════════════════

-- Map dark mode colors back to their correct light equivalents
local function matchDarkColor(color)
	local r, g, b = math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)
	local function near(a, b) return math.abs(a - b) <= 5 end
	if near(r, 55) and near(g, 65) and near(b, 81) then return "CardAlt" end
	if near(r, 45) and near(g, 55) and near(b, 72) then return "Card" end
	if near(r, 31) and near(g, 41) and near(b, 55) then return "Surface" end
	if near(r, 17) and near(g, 24) and near(b, 39) then return "Bg" end
	if r < 80 and g < 90 and b < 110 then return "Bg" end
	return nil
end

-- Helper: Check if color is "light text" (used in dark mode)
local function isLightText(color)
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	return r > 200 and g > 200 and b > 200
end

-- Helper: Check if color is "gray light text" (secondary text in dark mode)
local function isGrayLightText(color)
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	return r >= 140 and r <= 200 and g >= 150 and g <= 200 and b >= 160 and b <= 210
end

-- Helper: Apply current theme state (BOTH directions)
function ActivitiesScreen:applyTheme()
	self:setDarkMode(self.isDarkMode)
end

-- Helper: Auto-apply theme to newly created elements
function ActivitiesScreen:bindThemeAutoApply()
	if self._themeConn then self._themeConn:Disconnect() end
	self._themeConn = self.overlay.DescendantAdded:Connect(function(child)
		if self.isDarkMode then
			task.defer(function()
				self:setDarkMode(true)
			end)
		end
	end)
end

function ActivitiesScreen:setDarkMode(enabled)
	if not self.overlay then return end
	self.isDarkMode = enabled -- Store the state!
	
	local colors = enabled and DarkColors or LightColors
	
	-- Main overlay
	self.overlay.BackgroundColor3 = colors.Bg
	
	-- Header
	if self.header then
		self.header.BackgroundColor3 = colors.Surface
		local title = self.header:FindFirstChild("Title")
		if title then title.TextColor3 = colors.TextPrimary end
		local closeBtn = self.header:FindFirstChild("CloseButton")
		if closeBtn then
			closeBtn.BackgroundColor3 = colors.Card
			closeBtn.TextColor3 = colors.TextSecondary
		end
		local border = self.header:FindFirstChild("BottomBorder")
		if border then border.BackgroundColor3 = colors.Border end
	end
	
	-- Info bar
	if self.infoBar then
		self.infoBar.BackgroundColor3 = colors.Card
	end
	
	-- Tab bar
	if self.tabBar then
		self.tabBar.BackgroundColor3 = colors.Surface
	end
	
	-- Update ALL descendants with smart color detection
	-- CRITICAL FIX: Now handles BOTH directions (light→dark AND dark→light)
	local function updateDescendants(parent)
		for _, child in ipairs(parent:GetDescendants()) do
			-- Skip elements that have accent colors (keep colored buttons colored)
			local skipElement = false
			if child:IsA("Frame") or child:IsA("TextButton") or child:IsA("TextLabel") then
				local bg = child:IsA("Frame") and child.BackgroundColor3 or (child:IsA("TextButton") and child.BackgroundColor3)
				if bg then
					-- Skip if it's a colored element (not white/gray)
					local r, g, b = bg.R * 255, bg.G * 255, bg.B * 255
					local isGrayScale = math.abs(r - g) < 30 and math.abs(g - b) < 30
					if not isGrayScale and child.BackgroundTransparency < 0.5 then
						skipElement = true -- Keep accent-colored elements
					end
				end
			end
			
			if not skipElement then
			if (child:IsA("Frame") or child:IsA("TextButton")) and child.BackgroundTransparency < 0.5 then
				local bg = child.BackgroundColor3
				if enabled then
					if isWhitish(bg) then
						child.BackgroundColor3 = colors.Card
					elseif isLightGray(bg) then
						child.BackgroundColor3 = child:IsA("TextButton") and colors.CardAlt or colors.Surface
					end
				else
					local darkMatch = matchDarkColor(bg)
					if darkMatch then
						child.BackgroundColor3 = colors[darkMatch]
					end
				end
			end
			end
			
			-- Update text colors
			if child:IsA("TextLabel") or child:IsA("TextButton") then
				local tc = child.TextColor3
				if enabled then
					-- Going TO dark mode: convert dark text to light
					if isDarkText(tc) then
						child.TextColor3 = colors.TextPrimary
					elseif isMediumGrayText(tc) then
						child.TextColor3 = colors.TextSecondary
					end
				else
					-- Going TO light mode: convert light text to dark
					if isLightText(tc) then
						child.TextColor3 = colors.TextPrimary
					elseif isGrayLightText(tc) then
						child.TextColor3 = colors.TextSecondary
					end
				end
			end
			
			-- Scrollbars
			if child:IsA("ScrollingFrame") then
				child.ScrollBarImageColor3 = colors.Border
			end
		end
	end
	
	-- Update content
	if self.contentRoot then
		updateDescendants(self.contentRoot)
	end
	if self.scrollFrame then
		updateDescendants(self.scrollFrame)
	end
	updateDescendants(self.overlay)
	
	self.isDarkMode = enabled
end

return ActivitiesScreen
