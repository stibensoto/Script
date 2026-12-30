--[[
═══════════════════════════════════════════════════════════════════════════
   ██╗   ██╗███████╗██████╗ ███████╗   ██╗  ██╗██╗   ██╗██████╗
   ╚██╗ ██╔╝██╔════╝██╔══██╗██╔════╝   ██║  ██║██║   ██║██╔══██╗
    ╚████╔╝ █████╗  ██████╔╝█████╗     ███████║██║   ██║██████╔╝
     ╚██╔╝  ██╔══╝  ██╔══██╗██╔══╝     ██╔══██║██║   ██║██╔══██╗
      ██║   ███████╗██║  ██║███████╗   ██║  ██║╚██████╔╝██████╔╝
      ╚═╝   ╚══════╝╚═╝  ╚═╝╚══════╝   ╚═╝  ╚═╝ ╚═════╝ ╚═════╝

   YERE HUB  v2.1 — BLOX FRUITS AUTO EVERYTHING + ANTI-BAN
   Hecho para: Yeremi   |   Ejecutor: Delta (Android)
   Uso: copia todo -> pega en Delta -> Run (ya dentro del juego)

   v2.1 (29/12):
   - Politica de movimiento unificada: Auto Chest / Auto Fruit / Auto Farm
     ya funcionan cada uno por su lado (antes estaban atados al Auto Farm).
   - Cofres: deteccion por nombre (Chest / SilverChest / GoldChest / BronzeChest),
     touch real con firetouchinterest + reintento, cache cada 3s.
   - Quests: contador de kills real, reclamo automatico al completar,
     reintento si el mob no aparece, nombres de mob con tolerancia.
   - Panel reconstruido desde cero (UI profesional, 5 pestanas, toggles con
     animacion, sliders, selector de stat, toast, teleport por mar, info en vivo).
   - Se limpian paneles viejos al ejecutar (no mas paneles duplicados).
═══════════════════════════════════════════════════════════════════════════
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local RS = ReplicatedStorage
local LP = Players.LocalPlayer

-- Evita bucles duplicados si ejecutas el script dos veces sin rejoin
local GENV = (typeof(getgenv) == "function" and getgenv()) or _G
GENV.YereHubGen = (GENV.YereHubGen or 0) + 1
local MY_GEN = GENV.YereHubGen

local START_TIME = os.clock()

-------------------------------------------------------------------------------
-- CONFIG / ESTADO
-------------------------------------------------------------------------------
local Config = {
    Farm = {
        Enabled     = true,
        AutoQuest   = true,
        AutoAttack  = false,   -- aura: ataca a todos los enemigos cerca
        EquipMelee  = true,
        AutoStat    = false,
        Stat        = "Melee",
        Range       = 120,     -- rango de ataque (studs)
        AttackDelay = 0.15,
    },
    Chest = {
        Enabled  = true,
        Cooldown = 2.5,
    },
    Fruit = {
        Collect  = true,
        ESP      = false,
        ChestESP = false,
    },
    Haki = {
        Ken  = false,
        Buso = false,
    },
    Safety = {
        PauseOnStaff = true,
        AntiAfk      = true,
        FlySpeed     = 200,
    },
}
local STATS = { "Melee", "Defense", "Sword", "Gun", "Blox Fruit" }

local State = {
    Running       = true,
    Staff         = false,
    HitId         = nil,
    Hooked        = false,
    Combo         = 0,
    Sea           = "Sea1",
    FlyTween      = nil,
    QuestKey      = nil,
    QuestMob      = "-",
    KillCount     = 0,
    KillReq       = 8,
    PrevAlive     = nil,
    LastQuestAt   = 0,
    NoMobSince    = nil,
    LastChestAt   = 0,
    ChestCollected = setmetatable({}, { __mode = "k" }),
    FruitTries    = setmetatable({}, { __mode = "k" }),
    FruitSkip     = setmetatable({}, { __mode = "k" }),
}

local function alive()
    return State.Running and GENV.YereHubGen == MY_GEN
end

local function rnd(a, b)
    return a + math.random() * (b - a)
end

local function canAct()
    if not alive() then return false end
    if Config.Safety.PauseOnStaff and State.Staff then return false end
    return true
end

-------------------------------------------------------------------------------
-- DATOS: QUESTS (por mar), KILLS y SPAWNS
-------------------------------------------------------------------------------
local Sea1 = {
    { id = "BanditQuest1",  tier = 1, level = 1,   mob = "Bandit",              label = "Bandit (Lv 1)" },
    { id = "JungleQuest",   tier = 1, level = 10,  mob = "Monkey",              label = "Monkey (Lv 10)" },
    { id = "JungleQuest",   tier = 2, level = 15,  mob = "Gorilla",             label = "Gorilla (Lv 15)" },
    { id = "BuggyQuest1",   tier = 1, level = 30,  mob = "Pirate",              label = "Pirate (Lv 30)" },
    { id = "BuggyQuest1",   tier = 2, level = 40,  mob = "Brute",               label = "Brute (Lv 40)" },
    { id = "DesertQuest",   tier = 1, level = 60,  mob = "Desert Bandit",       label = "Desert Bandit (Lv 60)" },
    { id = "DesertQuest",   tier = 2, level = 75,  mob = "Desert Officer",      label = "Desert Officer (Lv 75)" },
    { id = "SnowQuest",     tier = 1, level = 90,  mob = "Snow Bandit",         label = "Snow Bandit (Lv 90)" },
    { id = "SnowQuest",     tier = 2, level = 100, mob = "Snowman",             label = "Snowman (Lv 100)" },
    { id = "MarineQuest2",  tier = 1, level = 120, mob = "Chief Petty Officer", label = "Chief Petty Officer (Lv 120)" },
    { id = "MarineQuest2",  tier = 2, level = 130, mob = "Vice Admiral",        label = "Vice Admiral (Lv 130)" },
    { id = "SkyQuest",      tier = 1, level = 150, mob = "Sky Bandit",          label = "Sky Bandit (Lv 150)" },
    { id = "SkyQuest",      tier = 2, level = 175, mob = "Dark Master",         label = "Dark Master (Lv 175)" },
    { id = "PrisonerQuest", tier = 1, level = 190, mob = "Prisoner",            label = "Prisoner (Lv 190)" },
    { id = "PrisonerQuest", tier = 2, level = 210, mob = "Dangerous Prisoner",  label = "Dangerous Prisoner (Lv 210)" },
    { id = "ColosseumQuest",tier = 1, level = 250, mob = "Toga Warrior",        label = "Toga Warrior (Lv 250)" },
    { id = "ColosseumQuest",tier = 2, level = 275, mob = "Gladiator",           label = "Gladiator (Lv 275)" },
    { id = "MagmaQuest",    tier = 1, level = 300, mob = "Military Soldier",    label = "Military Soldier (Lv 300)" },
    { id = "MagmaQuest",    tier = 2, level = 325, mob = "Military Spy",        label = "Military Spy (Lv 325)" },
    { id = "FishmanQuest",  tier = 1, level = 375, mob = "Fishman Warrior",     label = "Fishman Warrior (Lv 375)" },
    { id = "FishmanQuest",  tier = 2, level = 400, mob = "Fishman Commando",    label = "Fishman Commando (Lv 400)" },
    { id = "SkyExp1Quest",  tier = 1, level = 450, mob = "God's Guard",         label = "God's Guard (Lv 450)" },
    { id = "SkyExp1Quest",  tier = 2, level = 475, mob = "Shanda",              label = "Shanda (Lv 475)" },
    { id = "SkyExp2Quest",  tier = 1, level = 525, mob = "Royal Squad",         label = "Royal Squad (Lv 525)" },
    { id = "SkyExp2Quest",  tier = 2, level = 550, mob = "Royal Soldier",       label = "Royal Soldier (Lv 550)" },
    { id = "FountainQuest", tier = 1, level = 625, mob = "Galley Pirate",       label = "Galley Pirate (Lv 625)" },
    { id = "FountainQuest", tier = 2, level = 650, mob = "Galley Captain",      label = "Galley Captain (Lv 650)" },
}
local Sea2 = {
    { id = "Area1Quest",        tier = 1, level = 700,  mob = "Raider",            label = "Raider (Lv 700)" },
    { id = "Area1Quest",        tier = 2, level = 725,  mob = "Mercenary",         label = "Mercenary (Lv 725)" },
    { id = "Area2Quest",        tier = 1, level = 775,  mob = "Swan Pirate",       label = "Swan Pirate (Lv 775)" },
    { id = "Area2Quest",        tier = 2, level = 800,  mob = "Factory Staff",     label = "Factory Staff (Lv 800)" },
    { id = "MarineQuest3",      tier = 1, level = 875,  mob = "Marine Lieutenant", label = "Marine Lieutenant (Lv 875)" },
    { id = "MarineQuest3",      tier = 2, level = 900,  mob = "Marine Captain",    label = "Marine Captain (Lv 900)" },
    { id = "ZombieQuest",       tier = 1, level = 950,  mob = "Zombie",            label = "Zombie (Lv 950)" },
    { id = "ZombieQuest",       tier = 2, level = 975,  mob = "Vampire",           label = "Vampire (Lv 975)" },
    { id = "SnowMountainQuest", tier = 1, level = 1000, mob = "Snow Trooper",      label = "Snow Trooper (Lv 1000)" },
    { id = "SnowMountainQuest", tier = 2, level = 1050, mob = "Winter Warrior",    label = "Winter Warrior (Lv 1050)" },
    { id = "IceSideQuest",      tier = 1, level = 1100, mob = "Lab Subordinate",   label = "Lab Subordinate (Lv 1100)" },
    { id = "IceSideQuest",      tier = 2, level = 1125, mob = "Horned Warrior",    label = "Horned Warrior (Lv 1125)" },
    { id = "FireSideQuest",     tier = 1, level = 1175, mob = "Magma Ninja",       label = "Magma Ninja (Lv 1175)" },
    { id = "FireSideQuest",     tier = 2, level = 1200, mob = "Lava Pirate",       label = "Lava Pirate (Lv 1200)" },
    { id = "ShipQuest1",        tier = 1, level = 1250, mob = "Ship Deckhand",     label = "Ship Deckhand (Lv 1250)" },
    { id = "ShipQuest1",        tier = 2, level = 1275, mob = "Ship Engineer",     label = "Ship Engineer (Lv 1275)" },
    { id = "ShipQuest2",        tier = 1, level = 1300, mob = "Ship Steward",      label = "Ship Steward (Lv 1300)" },
    { id = "ShipQuest2",        tier = 2, level = 1325, mob = "Ship Officer",      label = "Ship Officer (Lv 1325)" },
    { id = "FrostQuest",        tier = 1, level = 1350, mob = "Arctic Warrior",    label = "Arctic Warrior (Lv 1350)" },
    { id = "FrostQuest",        tier = 2, level = 1375, mob = "Snow Lurker",       label = "Snow Lurker (Lv 1375)" },
    { id = "ForgottenQuest",    tier = 1, level = 1425, mob = "Sea Soldier",       label = "Sea Soldier (Lv 1425)" },
    { id = "ForgottenQuest",    tier = 2, level = 1450, mob = "Water Fighter",     label = "Water Fighter (Lv 1450)" },
}
local Sea3 = {
    { id = "PiratePortQuest",     tier = 1,  level = 1500, mob = "Pirate Millionaire",    label = "Pirate Millionaire (Lv 1500)" },
    { id = "PiratePortQuest",     tier = 2,  level = 1525, mob = "Pistol Billionaire",   label = "Pistol Billionaire (Lv 1525)" },
    { id = "DragonCrewQuest",     tier = 1,  level = 1575, mob = "Dragon Crew Warrior",  label = "Dragon Crew Warrior (Lv 1575)" },
    { id = "VenomCrewQuest",      tier = 4,  level = 1700, mob = "Marine Commodore",     label = "Marine Commodore (Lv 1700)" },
    { id = "VenomCrewQuest",      tier = 5,  level = 1725, mob = "Marine Rear Admiral",  label = "Marine Rear Admiral (Lv 1725)" },
    { id = "VenomCrewQuest",      tier = 7,  level = 1775, mob = "Fishman Raider",       label = "Fishman Raider (Lv 1775)" },
    { id = "VenomCrewQuest",      tier = 8,  level = 1800, mob = "Fishman Captain",      label = "Fishman Captain (Lv 1800)" },
    { id = "VenomCrewQuest",      tier = 9,  level = 1825, mob = "Forest Pirate",        label = "Forest Pirate (Lv 1825)" },
    { id = "VenomCrewQuest",      tier = 10, level = 1850, mob = "Mythological Pirate",  label = "Mythological Pirate (Lv 1850)" },
    { id = "VenomCrewQuest",      tier = 12, level = 1900, mob = "Jungle Pirate",        label = "Jungle Pirate (Lv 1900)" },
    { id = "VenomCrewQuest",      tier = 13, level = 1925, mob = "Musketeer Pirate",     label = "Musketeer Pirate (Lv 1925)" },
    { id = "HauntedQuest1",       tier = 1,  level = 1975, mob = "Reborn Skeleton",      label = "Reborn Skeleton (Lv 1975)" },
    { id = "HauntedQuest1",       tier = 2,  level = 2000, mob = "Living Zombie",        label = "Living Zombie (Lv 2000)" },
    { id = "HauntedQuest2",       tier = 2,  level = 2050, mob = "Posessed Mummy",       label = "Posessed Mummy (Lv 2050)" },
    { id = "NutsIslandQuest",     tier = 1,  level = 2075, mob = "Peanut Scout",         label = "Peanut Scout (Lv 2075)" },
    { id = "NutsIslandQuest",     tier = 2,  level = 2100, mob = "Peanut President",     label = "Peanut President (Lv 2100)" },
    { id = "IceCreamIslandQuest", tier = 1,  level = 2125, mob = "Ice Cream Chef",       label = "Ice Cream Chef (Lv 2125)" },
    { id = "IceCreamIslandQuest", tier = 2,  level = 2150, mob = "Ice Cream Commander",  label = "Ice Cream Commander (Lv 2150)" },
    { id = "CakeQuest2",          tier = 1,  level = 2250, mob = "Baking Staff",         label = "Baking Staff (Lv 2250)" },
    { id = "CakeQuest2",          tier = 2,  level = 2275, mob = "Head Baker",           label = "Head Baker (Lv 2275)" },
    { id = "ChocQuest1",          tier = 1,  level = 2300, mob = "Cocoa Warrior",        label = "Cocoa Warrior (Lv 2300)" },
    { id = "ChocQuest1",          tier = 2,  level = 2325, mob = "Chocolate Bar Battler",label = "Chocolate Bar Battler (Lv 2325)" },
    { id = "ChocQuest2",          tier = 1,  level = 2350, mob = "Sweet Thief",          label = "Sweet Thief (Lv 2350)" },
    { id = "ChocQuest2",          tier = 2,  level = 2375, mob = "Candy Rebel",          label = "Candy Rebel (Lv 2375)" },
    { id = "CandyQuest1",         tier = 1,  level = 2400, mob = "Candy Pirate",         label = "Candy Pirate (Lv 2400)" },
    { id = "CandyQuest1",         tier = 2,  level = 2425, mob = "Snow Demon",           label = "Snow Demon (Lv 2425)" },
    { id = "TikiQuest1",          tier = 1,  level = 2450, mob = "Isle Outlaw",          label = "Isle Outlaw (Lv 2450)" },
    { id = "TikiQuest1",          tier = 2,  level = 2475, mob = "Island Boy",           label = "Island Boy (Lv 2475)" },
    { id = "TikiQuest2",          tier = 1,  level = 2500, mob = "Sun-kissed Warrior",   label = "Sun-kissed Warrior (Lv 2500)" },
    { id = "TikiQuest2",          tier = 2,  level = 2525, mob = "Isle Champion",        label = "Isle Champion (Lv 2525)" },
    { id = "TikiQuest3",          tier = 1,  level = 2550, mob = "Serpent Hunter",       label = "Serpent Hunter (Lv 2550)" },
    { id = "TikiQuest3",          tier = 2,  level = 2575, mob = "Skull Slayer",         label = "Skull Slayer (Lv 2575)" },
    { id = "SubmergedQuest1",     tier = 1,  level = 2600, mob = "Reef Bandit",          label = "Reef Bandit (Lv 2600)" },
    { id = "SubmergedQuest1",     tier = 2,  level = 2625, mob = "Coral Pirate",         label = "Coral Pirate (Lv 2625)" },
    { id = "SubmergedQuest2",     tier = 1,  level = 2650, mob = "Sea Chanter",          label = "Sea Chanter (Lv 2650)" },
    { id = "SubmergedQuest2",     tier = 2,  level = 2675, mob = "Ocean Prophet",        label = "Ocean Prophet (Lv 2675)" },
    { id = "SubmergedQuest3",     tier = 2,  level = 2700, mob = "Grand Devotee",        label = "Grand Devotee (Lv 2700)" },
}

local Kills = {
    Bandit = 5, Monkey = 6, Gorilla = 8, Pirate = 8, Brute = 8,
    ["Desert Bandit"] = 8, ["Desert Officer"] = 6, ["Snow Bandit"] = 7, Snowman = 8,
    ["Chief Petty Officer"] = 8, ["Vice Admiral"] = 1, ["Sky Bandit"] = 7, ["Dark Master"] = 8,
    Prisoner = 8, ["Dangerous Prisoner"] = 8, ["Toga Warrior"] = 7, Gladiator = 8,
    ["Military Soldier"] = 7, ["Military Spy"] = 8, ["Fishman Warrior"] = 8, ["Fishman Commando"] = 7,
    Shanda = 9, ["Royal Squad"] = 8, ["Royal Soldier"] = 8, ["Galley Pirate"] = 8, ["Galley Captain"] = 9,
    Raider = 8, Mercenary = 8, ["Swan Pirate"] = 8, ["Factory Staff"] = 8,
    ["Marine Lieutenant"] = 8, ["Marine Captain"] = 9, Zombie = 8, Vampire = 8,
    ["Snow Trooper"] = 8, ["Winter Warrior"] = 9, ["Lab Subordinate"] = 8, ["Horned Warrior"] = 9,
    ["Magma Ninja"] = 8, ["Lava Pirate"] = 8, ["Ship Deckhand"] = 8, ["Ship Engineer"] = 8,
    ["Ship Steward"] = 8, ["Ship Officer"] = 8, ["Arctic Warrior"] = 8, ["Snow Lurker"] = 8,
    ["Sea Soldier"] = 8, ["Water Fighter"] = 8,
    ["Pirate Millionaire"] = 8, ["Pistol Billionaire"] = 8, ["Dragon Crew Warrior"] = 8,
    ["Marine Commodore"] = 8, ["Marine Rear Admiral"] = 8, ["Fishman Raider"] = 8, ["Fishman Captain"] = 8,
    ["Forest Pirate"] = 8, ["Mythological Pirate"] = 8, ["Jungle Pirate"] = 8, ["Musketeer Pirate"] = 8,
    ["Reborn Skeleton"] = 8, ["Living Zombie"] = 8, ["Posessed Mummy"] = 8, ["Peanut Scout"] = 8,
    ["Peanut President"] = 8, ["Ice Cream Chef"] = 8, ["Ice Cream Commander"] = 8, ["Baking Staff"] = 8,
    ["Head Baker"] = 8, ["Cocoa Warrior"] = 8, ["Chocolate Bar Battler"] = 8, ["Sweet Thief"] = 8,
    ["Candy Rebel"] = 8, ["Candy Pirate"] = 8, ["Snow Demon"] = 8, ["Isle Outlaw"] = 8, ["Island Boy"] = 8,
    ["Sun-kissed Warrior"] = 8, ["Isle Champion"] = 8, ["Serpent Hunter"] = 8, ["Skull Slayer"] = 8,
    ["Reef Bandit"] = 8, ["Coral Pirate"] = 8, ["Sea Chanter"] = 8, ["Ocean Prophet"] = 8, ["Grand Devotee"] = 8,
}

local Spawns = {
    ["Bandit"] = Vector3.new(1038, 15, 1550),
    ["Monkey"] = Vector3.new(-1866.3, 29.9, 21.6),
    ["Gorilla"] = Vector3.new(-1266.6, 14.5, -462.0),
    ["Pirate"] = Vector3.new(-981.0, 30.4, 3966.8),
    ["Brute"] = Vector3.new(-1085.9, 28.1, 4342.7),
    ["Desert Bandit"] = Vector3.new(999.9, 7.6, 4490.3),
    ["Desert Officer"] = Vector3.new(1523.8, 15.3, 4095.4),
    ["Snow Bandit"] = Vector3.new(1519.5, 78.0, -1510.9),
    ["Snowman"] = Vector3.new(1121.5, 98.2, -1669.0),
    ["Chief Petty Officer"] = Vector3.new(-4763.7, 13.4, 4288.8),
    ["Sky Bandit"] = Vector3.new(-4973.7, 280.7, -1119.4),
    ["Dark Master"] = Vector3.new(-5283.2, 505.1, -221.0),
    ["Prisoner"] = Vector3.new(5278.6, 7.1, 391.6),
    ["Dangerous Prisoner"] = Vector3.new(5058.3, 9.1, 900.9),
    ["Toga Warrior"] = Vector3.new(-1973.1, 9.0, -2744.9),
    ["Gladiator"] = Vector3.new(-1161.9, 11.6, -3097.2),
    ["Military Soldier"] = Vector3.new(-5623.8, 17.0, 8314.1),
    ["Military Spy"] = Vector3.new(-5952.5, 76.9, 8742.4),
    ["Fishman Warrior"] = Vector3.new(60736.8, 23.8, 1396.3),
    ["Fishman Commando"] = Vector3.new(61808.1, 24.6, 1328.6),
    ["God's Guard"] = Vector3.new(-4082.9, 1087.3, -414.1),
    ["Shanda"] = Vector3.new(-6040.2, 5468.0, 1734.2),
    ["Royal Squad"] = Vector3.new(-6706.9, 5551.4, 1155.4),
    ["Royal Soldier"] = Vector3.new(-7138.5, 5541.1, 1050.8),
    ["Galley Pirate"] = Vector3.new(5430.4, 78.0, 3953.6),
    ["Galley Captain"] = Vector3.new(5409.5, 77.7, 4687.0),
    ["Raider"] = Vector3.new(-612.4, 40.0, 2557.4),
    ["Mercenary"] = Vector3.new(-1135.9, 72.9, 1248.3),
    ["Swan Pirate"] = Vector3.new(1067.0, 72.8, 1080.9),
    ["Factory Staff"] = Vector3.new(386.1, 72.8, 91.8),
    ["Marine Lieutenant"] = Vector3.new(-2583.9, 71.0, -3039.6),
    ["Marine Captain"] = Vector3.new(-2103.9, 73.0, -3259.3),
    ["Zombie"] = Vector3.new(-5615.0, 49.3, -938.5),
    ["Vampire"] = Vector3.new(-6132.4, 9.0, -1466.2),
    ["Snow Trooper"] = Vector3.new(484.3, 400.8, -5472.4),
    ["Winter Warrior"] = Vector3.new(1226.3, 428.8, -5216.0),
    ["Lab Subordinate"] = Vector3.new(-5998.3, 90.0, -4386.5),
    ["Horned Warrior"] = Vector3.new(-6540.0, 29.2, -5718.0),
    ["Magma Ninja"] = Vector3.new(-5711.4, 47.4, -5658.5),
    ["Lava Pirate"] = Vector3.new(-5111.3, 32.2, -5115.9),
    ["Ship Deckhand"] = Vector3.new(1157.3, 125.6, 32930.1),
    ["Ship Engineer"] = Vector3.new(834.8, 43.7, 32720.9),
    ["Ship Steward"] = Vector3.new(801.4, 125.8, 33505.2),
    ["Ship Officer"] = Vector3.new(694.5, 179.9, 33112.6),
    ["Arctic Warrior"] = Vector3.new(6271.3, 27.6, -6151.5),
    ["Snow Lurker"] = Vector3.new(5524.2, 27.6, -6583.8),
    ["Sea Soldier"] = Vector3.new(-2550.9, 28.5, -9840.0),
    ["Water Fighter"] = Vector3.new(-3331.7, 239.1, -10553.4),
    ["Pirate Millionaire"] = Vector3.new(-232.9, 57.0, 5757.8),
    ["Pistol Billionaire"] = Vector3.new(-54.8, 83.8, 5947.8),
    ["Dragon Crew Warrior"] = Vector3.new(7217.8, 56.6, -680.8),
    ["Marine Commodore"] = Vector3.new(2577.3, 75.6, -7739.9),
    ["Marine Rear Admiral"] = Vector3.new(3920.1, 146.2, -7175.2),
    ["Fishman Raider"] = Vector3.new(-10223.1, 332.6, -8482.5),
    ["Fishman Captain"] = Vector3.new(-10736.7, 331.8, -8807.6),
    ["Forest Pirate"] = Vector3.new(-13105.5, 332.2, -7705.8),
    ["Mythological Pirate"] = Vector3.new(-13221.0, 519.1, -6689.0),
    ["Jungle Pirate"] = Vector3.new(-12321.3, 331.4, -10669.3),
    ["Musketeer Pirate"] = Vector3.new(-13556.1, 391.4, -9735.9),
    ["Reborn Skeleton"] = Vector3.new(-8710.1, 141.0, 6112.9),
    ["Living Zombie"] = Vector3.new(-10170.9, 141.2, 6159.6),
    ["Posessed Mummy"] = Vector3.new(-9399.6, 12.2, 6118.8),
    ["Peanut Scout"] = Vector3.new(-1924.0, 37.3, -10199.7),
    ["Peanut President"] = Vector3.new(-1993.4, 37.2, -10682.9),
    ["Ice Cream Chef"] = Vector3.new(-502.4, 64.6, -10873.8),
    ["Ice Cream Commander"] = Vector3.new(-366.8, 64.7, -11094.4),
    ["Baking Staff"] = Vector3.new(-1774.1, 34.7, -12850.5),
    ["Head Baker"] = Vector3.new(-2389.2, 51.0, -13018.3),
    ["Cocoa Warrior"] = Vector3.new(-128.7, 26.2, -12249.8),
    ["Chocolate Bar Battler"] = Vector3.new(598.8, 25.6, -12395.1),
    ["Sweet Thief"] = Vector3.new(-77.6, 25.6, -12765.6),
    ["Candy Rebel"] = Vector3.new(166.8, 25.6, -13035.3),
    ["Candy Pirate"] = Vector3.new(-1226.8, 36.3, -14777.6),
    ["Snow Demon"] = Vector3.new(-936.2, 14.0, -14552.5),
    ["Isle Outlaw"] = Vector3.new(-16351.8, 23.5, -282.5),
    ["Island Boy"] = Vector3.new(-16736.2, 22.2, -131.7),
    ["Sun-kissed Warrior"] = Vector3.new(-16413.5, 56.7, 1054.4),
    ["Isle Champion"] = Vector3.new(-16735.7, 23.3, 1110.6),
    ["Serpent Hunter"] = Vector3.new(-16536.0, 106.9, 1347.1),
    ["Skull Slayer"] = Vector3.new(-16829.4, 193.2, 1753.4),
    ["Reef Bandit"] = Vector3.new(10899.9, -2145.2, 9279.3),
    ["Coral Pirate"] = Vector3.new(10703.7, -2087.3, 9255.4),
    ["Sea Chanter"] = Vector3.new(10680.1, -2056.7, 9933.9),
    ["Ocean Prophet"] = Vector3.new(11129.8, -2007.8, 10051.5),
    ["Grand Devotee"] = Vector3.new(9559.2, -1994.4, 9798.7),
}

-- Islas y jefes (para el teleport)
local Islands1 = {
    { name = "Middle Town",         pos = Vector3.new(-1193.9, 12, -549.8) },
    { name = "Pirate Starter",      pos = Vector3.new(1038, 15, 1550) },
    { name = "Marine Starter",      pos = Vector3.new(-2674.5, 32.1, 2187.0) },
    { name = "Jungle",              pos = Vector3.new(-1866.3, 29.9, 21.6) },
    { name = "Buggy Island",        pos = Vector3.new(-981.0, 30.4, 3966.8) },
    { name = "Desert Island",       pos = Vector3.new(999.9, 7.6, 4490.3) },
    { name = "Snow Island",         pos = Vector3.new(1519.5, 78.0, -1510.9) },
    { name = "Marineford",          pos = Vector3.new(-4763.7, 13.4, 4288.8) },
    { name = "Sky Islands",         pos = Vector3.new(-4973.7, 280.7, -1119.4) },
    { name = "Impel Down",          pos = Vector3.new(5278.6, 7.1, 391.6) },
    { name = "Colosseum",           pos = Vector3.new(-1973.1, 9.0, -2744.9) },
    { name = "Volcano",             pos = Vector3.new(-5623.8, 17.0, 8314.1) },
    { name = "Fishman Island",      pos = Vector3.new(3894.3, 4.0, -1915.2) },
    { name = "Upper Sky Islands",   pos = Vector3.new(-6040.2, 5468.0, 1734.2) },
    { name = "Water 7",             pos = Vector3.new(5430.4, 78.0, 3953.6) },
}
local Islands2 = {
    { name = "Kingdom of Rose",  pos = Vector3.new(-195.1, 155.3, 279.9) },
    { name = "Café",             pos = Vector3.new(-380.4, 72.8, 303.2) },
    { name = "Mansion",          pos = Vector3.new(-393.3, 367.3, 687.5) },
    { name = "Colosseum",        pos = Vector3.new(-1836.4, 72.8, 1360.2) },
    { name = "Swan's Room",      pos = Vector3.new(2293.7, 12.5, 663.1) },
    { name = "Factory",          pos = Vector3.new(431.0, 238.4, -433.2) },
    { name = "Green Zone",       pos = Vector3.new(-2340.8, 155.3, -3396.3) },
    { name = "Dark Arena",       pos = Vector3.new(3807.1, 11.8, -3452.2) },
    { name = "Graveyard Island", pos = Vector3.new(-5577.9, 87.6, -782.2) },
    { name = "Snow Mountain",    pos = Vector3.new(856.2, 50.3, -5278.3) },
    { name = "Hot and Cold",     pos = Vector3.new(-5734.3, 49.4, -5146.4) },
    { name = "Cursed Ship",      pos = Vector3.new(900.9, 144.0, 33072.6) },
    { name = "Ice Castle",       pos = Vector3.new(6062.3, 155.3, -6880.9) },
    { name = "Forgotten Island", pos = Vector3.new(-3194.2, 155.3, -10795.3) },
}
local Islands3 = {
    { name = "Port Town",               pos = Vector3.new(-610.4, 57.8, 6436.3) },
    { name = "Dragon Dojo",             pos = Vector3.new(5704.4, 1168.1, 937.0) },
    { name = "Castle on the Sea",       pos = Vector3.new(-5436.6, 815.6, -2701.7) },
    { name = "Floating Turtle",         pos = Vector3.new(-12164.6, -548.9, -8454.9) },
    { name = "Friendly Arena",          pos = Vector3.new(5012.8, 72.8, -1570.6) },
    { name = "Great Tree",              pos = Vector3.new(3036.3, 815.6, -7149.9) },
    { name = "Haunted Castle",          pos = Vector3.new(-9530.6, -132.9, 5763.1) },
    { name = "Beautiful Pirate Domain", pos = Vector3.new(5366.6, 71.2, -225.9) },
    { name = "North Pole",              pos = Vector3.new(-1141.1, 57.8, -14480.7) },
    { name = "Sea of Treats",           pos = Vector3.new(-1505.3, 57.8, -10724.1) },
    { name = "Secret Temple",           pos = Vector3.new(5226.2, 63.5, 858.8) },
    { name = "Tiki Outpost",            pos = Vector3.new(-16641.5, 213.3, 435.4) },
    { name = "Heavenly Dimension",      pos = Vector3.new(-22709.6, 5259.0, 3886.6) },
    { name = "Hell Dimension",          pos = Vector3.new(-22737.6, 5120.0, 2234.6) },
}
local Bosses1 = {
    { name = "Chef",           pos = Vector3.new(-1120.5, 54.7, 4121.2) },
    { name = "Yeti",           pos = Vector3.new(1181.7, 104.0, -1616.9) },
    { name = "Mob Boss",       pos = Vector3.new(-2880.7, 6.7, 5430.9) },
    { name = "Saber Expert",   pos = Vector3.new(-1527.2, 34.1, -33.2) },
    { name = "Warden",         pos = Vector3.new(5623.2, 1.4, 733.8) },
    { name = "Magma General",  pos = Vector3.new(-5625.7, 55.4, 8623.0) },
    { name = "Fishman Lord",   pos = Vector3.new(61352.9, 67.2, 1029.1) },
    { name = "Sky Warlord",    pos = Vector3.new(-6271.6, 5472.8, 1887.8) },
    { name = "Cyborg",         pos = Vector3.new(6252.4, 9.3, 4941.4) },
    { name = "Ice Admiral",    pos = Vector3.new(1212.4, 20.4, -1429.6) },
}
local Bosses2 = {
    { name = "Diamond",               pos = Vector3.new(-1711.4, 206.0, -97.1) },
    { name = "Jeremy",                pos = Vector3.new(2338.0, 451.4, 700.1) },
    { name = "Smoke Admiral",         pos = Vector3.new(-4857.4, 233.7, -5583.2) },
    { name = "Awakened Ice Admiral",  pos = Vector3.new(6551.8, 325.3, -6989.9) },
    { name = "rip_indra",             pos = Vector3.new(-26952.3, 21.5, 329.4) },
}
local Bosses3 = {
    { name = "Kilo Admiral",      pos = Vector3.new(2998.3, 508.8, -7344.3) },
    { name = "Captain Elephant",  pos = Vector3.new(-13365.5, 321.2, -8485.0) },
    { name = "Longma",            pos = Vector3.new(-10156.2, 337.8, -9445.9) },
    { name = "Cake Queen",        pos = Vector3.new(-678.5, 381.9, -11114.3) },
    { name = "Cake Prince",       pos = Vector3.new(-2089.9, 4536.9, -14800.0) },
}

-------------------------------------------------------------------------------
-- UTILIDADES DEL JUEGO
-------------------------------------------------------------------------------
local function dataValue(name)
    local ok, v = pcall(function() return LP.Data[name].Value end)
    if ok then return v end
    return nil
end

local function getLevel()
    return tonumber(dataValue("Level")) or 1
end

local function getHRP()
    local ch = LP.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local ch = LP.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end

local function getRemotes()
    return RS:FindFirstChild("Remotes")
end

local function commF()
    local r = getRemotes()
    return r and r:FindFirstChild("CommF_")
end

local function commE()
    local r = getRemotes()
    return r and r:FindFirstChild("CommE")
end

local function getNet()
    local mods = RS:FindFirstChild("Modules")
    local n = mods and mods:FindFirstChild("Net")
    if not n then return nil, nil end
    return n:FindFirstChild("RE/RegisterAttack"), n:FindFirstChild("RE/RegisterHit")
end

local function detectSea()
    local ok, sea = pcall(function()
        return require(RS.Util.Realm).getCurrentSeaAsync()
    end)
    if ok and (sea == "Sea1" or sea == "Sea2" or sea == "Sea3") then
        return sea
    end
    local lv = getLevel()
    if lv >= 1500 then return "Sea3" end
    if lv >= 700 then return "Sea2" end
    return "Sea1"
end

local function currentList()
    if State.Sea == "Sea3" then return Sea3 end
    if State.Sea == "Sea2" then return Sea2 end
    return Sea1
end

local function bestForLevel()
    local list = currentList()
    local lv = getLevel()
    local best = list[1]
    for _, q in ipairs(list) do
        if q.level <= lv then best = q else break end
    end
    return best
end

local function flyTo(pos)
    local hrp = getHRP()
    if not (hrp and typeof(pos) == "Vector3") then return end
    if State.FlyTween then pcall(function() State.FlyTween:Cancel() end) end
    local dist = (hrp.Position - pos).Magnitude
    local t = math.clamp(dist / math.max(Config.Safety.FlySpeed, 1), 0.05, 60)
    local tw = TweenService:Create(hrp, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = CFrame.new(pos) })
    State.FlyTween = tw
    tw.Completed:Connect(function()
        if State.FlyTween == tw then State.FlyTween = nil end
    end)
    tw:Play()
    return t
end

-------------------------------------------------------------------------------
-- COMBATE
-------------------------------------------------------------------------------
local function isRod(t)
    if not t then return false end
    local tip = t.ToolTip
    if tip and (tostring(tip):find("Fishing") or tostring(tip):find("Rod")) then return true end
    return t.Name:find("Rod") ~= nil
end

local function isChip(t)
    return t and t.Name:find("Microchip") ~= nil
end

local function ensureNotRod()
    local ch = LP.Character
    local eq = ch and ch:FindFirstChildOfClass("Tool")
    if eq and (isRod(eq) or isChip(eq)) then
        local hum = getHum()
        if hum then pcall(function() hum:UnequipTools() end) end
    end
end

local function equipTool(kind)
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not (ch and hum) then return end
    local eq = ch:FindFirstChildOfClass("Tool")
    if eq and eq.ToolTip == kind then return end
    local pools = { ch, LP:FindFirstChild("Backpack") }
    for _, pool in ipairs(pools) do
        if pool then
            for _, t in ipairs(pool:GetChildren()) do
                if t:IsA("Tool") and t.ToolTip == kind and not isRod(t) and not isChip(t) then
                    pcall(function() hum:EquipTool(t) end)
                    return
                end
            end
        end
    end
end

local function installHitCapture()
    if State.Hooked then return end
    if not (hookmetamethod and getnamecallmethod and checkcaller and newcclosure) then return end
    local _, RegisterHit = getNet()
    if not RegisterHit then return end
    State.Hooked = true
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if self == RegisterHit and getnamecallmethod() == "FireServer" and not checkcaller() then
            local a = { ... }
            if a[4] ~= nil then
                State.HitId = a[4]
            elseif #a == 1 and type(a[1]) == "string" then
                State.HitId = a[1]
            end
        end
        return old(self, ...)
    end))
end

local function setupHitId()
    installHitCapture()
    task.spawn(function()
        ensureNotRod()
        local hum = getHum()
        local ch = LP.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if tool and (isRod(tool) or isChip(tool)) then tool = nil end
        if not tool then
            local bp = LP:FindFirstChild("Backpack")
            if bp then
                for _, t in ipairs(bp:GetChildren()) do
                    if t:IsA("Tool") and not isRod(t) and not isChip(t) then
                        tool = t
                        break
                    end
                end
            end
        end
        if hum and tool then
            pcall(function() hum:UnequipTools() end)
            task.wait(0.15)
            pcall(function() hum:EquipTool(tool) end)
        end
        task.wait(0.5)
        if State.HitId ~= nil then return end
        local _, RegisterHit = getNet()
        if RegisterHit then
            local id = tostring(LP.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15)
            pcall(function() RegisterHit:FireServer(id) end)
            State.HitId = id
        end
    end)
end

local function attackOnce(enemy)
    if not enemy then return false end
    ensureNotRod()
    local RegisterAttack, RegisterHit = getNet()
    if not (RegisterAttack and RegisterHit) then
        -- Fallback: activar el arma equipada
        local ch = LP.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if tool then pcall(function() tool:Activate() end) end
        return false
    end
    local part = enemy:FindFirstChild("HumanoidRootPart") or enemy.PrimaryPart or enemy:FindFirstChildWhichIsA("BasePart")
    if not part then return false end
    State.Combo = (State.Combo % 4) + 1
    pcall(function() RegisterAttack:FireServer(0.4, State.Combo) end)
    pcall(function() RegisterHit:FireServer(part, {}, nil, State.HitId) end)
    return true
end

-------------------------------------------------------------------------------
-- ENEMIGOS / QUESTS
-------------------------------------------------------------------------------
local function getEnemyFolder()
    return Workspace:FindFirstChild("Enemies")
end

local function mobMatches(full, low)
    local n = full:lower()
    if n == low then return true end
    if n:sub(1, #low) ~= low then return false end
    local rest = n:sub(#low + 1)
    return rest == "" or rest:match("^%d+$") ~= nil or rest:match("^%s*%d+$") ~= nil
end

local function aliveMobs(name)
    local folder = getEnemyFolder()
    local list = {}
    if folder then
        local low = name:lower()
        for _, e in ipairs(folder:GetChildren()) do
            if mobMatches(e.Name, low) then
                local hum = e:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    list[#list + 1] = e
                end
            end
        end
    end
    return list
end

local function nearestMob(name)
    local folder = getEnemyFolder()
    local h = getHRP()
    if not (folder and h) then return nil end
    local low = name:lower()
    local best, bestD
    for _, e in ipairs(folder:GetChildren()) do
        if mobMatches(e.Name, low) then
            local hum = e:FindFirstChildOfClass("Humanoid")
            local part = e:FindFirstChild("HumanoidRootPart") or e.PrimaryPart
            if hum and hum.Health > 0 and part then
                local d = (part.Position - h.Position).Magnitude
                if not bestD or d < bestD then
                    best, bestD = e, d
                end
            end
        end
    end
    return best
end

local function startQuest(q)
    if not Config.Farm.AutoQuest then return end
    local c = commF()
    if not c then return end
    q = q or bestForLevel()
    pcall(function() c:InvokeServer("StartQuest", q.id, q.tier) end)
    State.LastQuestAt = os.clock()
end

-------------------------------------------------------------------------------
-- COFRES / FRUTAS
-------------------------------------------------------------------------------
local ChestCache = { list = {}, time = 0 }
local CHEST_NAMES = { Chest = true, SilverChest = true, GoldChest = true, BronzeChest = true }

local function isChestModel(d)
    return d:IsA("Model") and CHEST_NAMES[d.Name] == true
end

local function scanChests()
    local list = {}
    local seen = {}
    local function add(d)
        if not seen[d] and isChestModel(d) then
            local ok, pos = pcall(function() return d:GetPivot().Position end)
            if ok and pos then
                seen[d] = true
                list[#list + 1] = { model = d, pos = pos }
            end
        end
    end
    for _, c in ipairs(Workspace:GetChildren()) do
        add(c)
    end
    for _, folderName in ipairs({ "Chests", "ChestFolder", "ChestsFolder" }) do
        local f = Workspace:FindFirstChild(folderName)
        if f then
            for _, d in ipairs(f:GetDescendants()) do add(d) end
        end
    end
    return list
end

local function getChests(force)
    local now = os.clock()
    if not force and now - ChestCache.time < 3 then return ChestCache.list end
    ChestCache.time = now
    ChestCache.list = scanChests()
    return ChestCache.list
end

local function touchPart(part)
    local h = getHRP()
    if not (h and part) then return false end
    if firetouchinterest then
        pcall(firetouchinterest, part, h, 0)
        task.wait(0.05)
        pcall(firetouchinterest, part, h, 1)
        return true
    end
    return false
end

local function touchChest(model)
    local part = model:FindFirstChildWhichIsA("BasePart")
    if part then return touchPart(part) end
    return false
end

-- Un cofre abierto deja de existir; si a los 30s sigue ahi, se reintenta
local function chestDone(model)
    local t = State.ChestCollected[model]
    if not t then return false end
    if os.clock() - t > 30 then
        State.ChestCollected[model] = nil
        return false
    end
    return true
end

local function nearestPendingChest(range)
    local h = getHRP()
    if not h then return nil end
    local best, bestD
    for _, ch in ipairs(getChests(false)) do
        if not chestDone(ch.model) then
            local d = (ch.pos - h.Position).Magnitude
            if (not range or d <= range) and (not bestD or d < bestD) then
                best, bestD = ch, d
            end
        end
    end
    return best
end

local function groundFruits()
    local t = {}
    for _, c in ipairs(Workspace:GetChildren()) do
        if c:IsA("Tool") and (c:GetAttribute("OriginalName") or c.Name:find("-")) then
            local part = c:FindFirstChild("Handle") or c:FindFirstChildWhichIsA("BasePart")
            if part then
                t[#t + 1] = { tool = c, part = part }
            end
        end
    end
    return t
end

local function nearestFruit(range)
    local h = getHRP()
    if not h then return nil end
    local best, bestD
    for _, f in ipairs(groundFruits()) do
        if not State.FruitSkip[f.tool] then
            local d = (f.part.Position - h.Position).Magnitude
            if (not range or d <= range) and (not bestD or d < bestD) then
                best, bestD = f, d
            end
        end
    end
    return best
end

-------------------------------------------------------------------------------
-- PASOS DE LOS LOOPS
-------------------------------------------------------------------------------
local function collectFruit(f, waitAfter)
    local h = getHRP()
    local d = h and (f.part.Position - h.Position).Magnitude or 0
    flyTo(f.part.Position)
    task.wait(math.clamp(d / Config.Safety.FlySpeed, 0.15, 6) + 0.35)
    touchPart(f.part)
    task.wait(0.15)
    if f.tool.Parent then
        touchPart(f.part)
    end
    State.FruitTries[f.tool] = (State.FruitTries[f.tool] or 0) + 1
    if State.FruitTries[f.tool] > 6 then
        State.FruitSkip[f.tool] = true
    end
    if waitAfter then task.wait(waitAfter) end
end

local function collectChest(ch, waitAfter)
    local h = getHRP()
    local d = h and (ch.pos - h.Position).Magnitude or 0
    flyTo(ch.pos + Vector3.new(0, 3, 0))
    task.wait(math.clamp(d / Config.Safety.FlySpeed, 0.2, 10) + 0.3)
    touchChest(ch.model)
    task.wait(0.15)
    if ch.model.Parent then
        touchChest(ch.model)
    end
    State.ChestCollected[ch.model] = os.clock()
    if waitAfter then task.wait(waitAfter) end
end

local function farmStep()
    local q = bestForLevel()
    State.QuestMob = q.mob
    local key = q.id .. "#" .. tostring(q.tier)

    if State.QuestKey ~= key then
        State.QuestKey = key
        State.KillCount = 0
        State.KillReq = q.kills or Kills[q.mob] or 8
        State.PrevAlive = nil
        State.NoMobSince = nil
        startQuest(q)
    end

    -- Contar kills por desaparicion / muerte de mobs
    local list = aliveMobs(q.mob)
    local curr = {}
    for _, e in ipairs(list) do curr[e] = true end
    if State.PrevAlive then
        for e in pairs(State.PrevAlive) do
            if not curr[e] or not e.Parent then
                State.KillCount = State.KillCount + 1
            end
        end
    end
    State.PrevAlive = curr

    -- Quest completada -> reclamar y volver a aceptar
    if State.KillCount >= State.KillReq then
        State.KillCount = 0
        State.PrevAlive = nil
        startQuest(q)
        task.wait(0.25)
        return
    end

    local target = nearestMob(q.mob)
    if target then
        local part = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
        local h = getHRP()
        if part and h then
            local d = (part.Position - h.Position).Magnitude
            if d > 60 then
                flyTo(part.Position + Vector3.new(0, 8, 0))
                task.wait(math.clamp(d / Config.Safety.FlySpeed, 0.15, 8))
            end
        end
        if Config.Farm.EquipMelee then equipTool("Melee") end
        attackOnce(target)
        State.NoMobSince = nil
        task.wait(Config.Farm.AttackDelay)
    else
        if not State.NoMobSince then State.NoMobSince = os.clock() end
        local sp = Spawns[q.mob]
        local h = getHRP()
        if sp and h and (sp - h.Position).Magnitude > 150 then
            local d = (sp - h.Position).Magnitude
            flyTo(sp + Vector3.new(0, 10, 0))
            task.wait(math.clamp(d / Config.Safety.FlySpeed, 0.3, 10))
        else
            task.wait(0.7)
        end
        if os.clock() - State.NoMobSince > 12 and os.clock() - State.LastQuestAt > 12 then
            startQuest(q)
            State.NoMobSince = os.clock()
        end
    end
end

local function auraStep()
    local h = getHRP()
    local folder = getEnemyFolder()
    if not (h and folder) then return end
    if Config.Farm.EquipMelee then equipTool("Melee") end
    local range = Config.Farm.Range
    for _, e in ipairs(folder:GetChildren()) do
        local hum = e:FindFirstChildOfClass("Humanoid")
        local part = e:FindFirstChild("HumanoidRootPart") or e.PrimaryPart
        if hum and hum.Health > 0 and part and (part.Position - h.Position).Magnitude <= range then
            attackOnce(e)
        end
    end
end

-------------------------------------------------------------------------------
-- ESP
-------------------------------------------------------------------------------
local FruitEsp, ChestEsp = {}, {}

local function clearEsp(map)
    for k, hl in pairs(map) do
        pcall(function() hl:Destroy() end)
        map[k] = nil
    end
end

local function updateFruitEsp()
    local live = {}
    for _, f in ipairs(groundFruits()) do
        live[f.tool] = true
        if not FruitEsp[f.tool] then
            local hl = Instance.new("Highlight")
            hl.FillColor = Color3.fromRGB(90, 205, 255)
            hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            hl.FillTransparency = 0.45
            hl.Adornee = f.tool
            hl.Parent = f.tool
            FruitEsp[f.tool] = hl
        end
    end
    for tool, hl in pairs(FruitEsp) do
        if not live[tool] then
            pcall(function() hl:Destroy() end)
            FruitEsp[tool] = nil
        end
    end
end

local function updateChestEsp()
    local live = {}
    for _, ch in ipairs(getChests(false)) do
        live[ch.model] = true
        if not ChestEsp[ch.model] then
            local hl = Instance.new("Highlight")
            hl.FillColor = Color3.fromRGB(255, 205, 70)
            hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            hl.FillTransparency = 0.45
            hl.Adornee = ch.model
            hl.Parent = ch.model
            ChestEsp[ch.model] = hl
        end
    end
    for model, hl in pairs(ChestEsp) do
        if not live[model] then
            pcall(function() hl:Destroy() end)
            ChestEsp[model] = nil
        end
    end
end

-------------------------------------------------------------------------------
-- STAFF / ANTI-BAN
-------------------------------------------------------------------------------
local StaffNames = {
    ["BloxFruits"] = true,
    ["rip_indra"] = true,
    ["Zioles"] = true,
    ["Yuzuki"] = true,
    ["Mudakes"] = true,
}

local function checkStaff()
    local found = false
    for _, p in ipairs(Players:GetPlayers()) do
        if StaffNames[p.Name] or p:GetAttribute("IsAdmin") or p:GetAttribute("Admin") then
            found = true
            break
        end
    end
    State.Staff = found
    return found
end

-------------------------------------------------------------------------------
-- UI
-------------------------------------------------------------------------------
local Theme = {
    bg      = Color3.fromRGB(16, 17, 23),
    side    = Color3.fromRGB(21, 23, 31),
    card    = Color3.fromRGB(29, 32, 43),
    cardHi  = Color3.fromRGB(42, 46, 62),
    stroke  = Color3.fromRGB(58, 63, 84),
    accent  = Color3.fromRGB(124, 92, 255),
    accent2 = Color3.fromRGB(0, 209, 255),
    green   = Color3.fromRGB(46, 213, 145),
    orange  = Color3.fromRGB(255, 176, 68),
    text    = Color3.fromRGB(240, 242, 248),
    dim     = Color3.fromRGB(150, 156, 180),
}

local notify = function() end
local refreshTP = function() end

local function buildUI()
    -- Borra paneles de versiones anteriores (evita "paneles bifurcados")
    local host
    if gethui then pcall(function() host = gethui() end) end
    if not host then pcall(function() host = game:GetService("CoreGui") end) end
    if not host then host = LP:FindFirstChild("PlayerGui") end
    local hostKids = {}
    pcall(function() hostKids = host:GetChildren() end)
    for _, c in ipairs(hostKids) do
        local nm = c.Name
        if nm == "YereHub_UI" or nm == "YereHub_BloxFruits" or nm == "BF_AutoEverything"
            or nm:find("YereHub") or nm:find("Yere Hub") or nm:find("YERE") then
            pcall(function() c:Destroy() end)
        end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, c in ipairs(pg:GetChildren()) do
            if c.Name == "YereHub_UI" or c.Name == "YereHub_BloxFruits" or c.Name == "BF_AutoEverything" then
                pcall(function() c:Destroy() end)
            end
        end
    end

    local function new(class, props, parent)
        local o = Instance.new(class)
        for k, v in pairs(props) do o[k] = v end
        if parent then o.Parent = parent end
        return o
    end
    local function corner(o, r)
        return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
    end
    local function stroke(o, color, thickness, trans)
        return new("UIStroke", {
            Color = color or Theme.stroke,
            Thickness = thickness or 1,
            Transparency = trans or 0.35,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, o)
    end
    local gradient = function(o, c1, c2)
        local g = new("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, c1),
                ColorSequenceKeypoint.new(1, c2),
            }),
            Rotation = 0,
        }, o)
        return g
    end

    local gui = new("ScreenGui", {
        Name = "YereHub_UI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 999,
    }, host)

    local W, H = 600, 410
    local root = new("Frame", {
        Name = "Root",
        Size = UDim2.fromOffset(W, H),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.bg,
        BorderSizePixel = 0,
    }, gui)
    corner(root, 14)
    stroke(root, Theme.stroke, 1, 0.3)
    local rootScale = new("UIScale", { Scale = 1 }, root)
    local pill -- se crea mas abajo; debe existir antes de los closures de la pagina Ajustes

    -- Línea de acento superior
    local accentBar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 3),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 5,
    }, root)
    corner(accentBar, 2)
    gradient(accentBar, Theme.accent, Theme.accent2)

    -- HEADER
    local HEADER_H = 54
    local header = new("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, HEADER_H),
        BackgroundTransparency = 1,
        ZIndex = 4,
    }, root)

    local logo = new("Frame", {
        Size = UDim2.fromOffset(32, 32),
        Position = UDim2.fromOffset(16, 12),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, header)
    corner(logo, 9)
    gradient(logo, Theme.accent, Theme.accent2)
    new("TextLabel", {
        Text = "Y", Font = Enum.Font.GothamBlack, TextSize = 18,
        TextColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
    }, logo)

    new("TextLabel", {
        Text = "YERE HUB", Font = Enum.Font.GothamBlack, TextSize = 16,
        TextColor3 = Theme.text, BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.fromOffset(180, 18), Position = UDim2.fromOffset(58, 9),
    }, header)
    new("TextLabel", {
        Text = "Blox Fruits • by Yeremi", Font = Enum.Font.Gotham, TextSize = 11,
        TextColor3 = Theme.dim, BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.fromOffset(220, 14), Position = UDim2.fromOffset(58, 27),
    }, header)

    local verPill = new("Frame", {
        Size = UDim2.fromOffset(46, 20),
        Position = UDim2.new(1, -102, 0, 17),
        BackgroundColor3 = Theme.accent,
        BorderSizePixel = 0,
    }, header)
    corner(verPill, 10)
    new("TextLabel", {
        Text = "v2.2", Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
    }, verPill)

    local function headerBtn(text, x, color)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(28, 28),
            Position = UDim2.new(1, x, 0, 13),
            BackgroundColor3 = Theme.card,
            BorderSizePixel = 0,
            Text = text,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            TextColor3 = color or Theme.dim,
            AutoButtonColor = true,
        }, header)
        corner(b, 8)
        return b
    end
    local minBtn = headerBtn("—", -62)
    local closeBtn = headerBtn("✕", -30, Color3.fromRGB(255, 110, 128))

    -- SIDEBAR
    local SIDE_W = 136
    local FOOTER_H = 30
    local sidebar = new("Frame", {
        Size = UDim2.new(0, SIDE_W, 1, -(HEADER_H + FOOTER_H)),
        Position = UDim2.fromOffset(0, HEADER_H),
        BackgroundColor3 = Theme.side,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, root)

    local tabList = new("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        Size = UDim2.new(1, 0, 1, 0),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 3,
    }, sidebar)
    new("UIListLayout", {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
    }, tabList)
    new("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
    }, tabList)

    -- CONTENT
    local content = new("Frame", {
        Size = UDim2.new(1, -SIDE_W, 1, -(HEADER_H + FOOTER_H)),
        Position = UDim2.fromOffset(SIDE_W, HEADER_H),
        BackgroundTransparency = 1,
        ZIndex = 2,
    }, root)

    -- FOOTER
    local footer = new("Frame", {
        Size = UDim2.new(1, 0, 0, FOOTER_H),
        Position = UDim2.new(0, 0, 1, -FOOTER_H),
        BackgroundColor3 = Theme.side,
        BorderSizePixel = 0,
        ZIndex = 3,
    }, root)
    corner(footer, 0)
    local footLine = new("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Theme.stroke,
        BorderSizePixel = 0,
        BackgroundTransparency = 0.4,
    }, footer)

    local statusDot = new("TextLabel", {
        Text = "●", Font = Enum.Font.GothamBold, TextSize = 12,
        TextColor3 = Theme.green, BackgroundTransparency = 1,
        Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(12, 8),
    }, footer)
    local statusLbl = new("TextLabel", {
        Text = "ACTIVO", Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Theme.green, BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.fromOffset(150, 14), Position = UDim2.fromOffset(28, 8),
    }, footer)
    local footStats = new("TextLabel", {
        Text = "", Font = Enum.Font.Gotham, TextSize = 11,
        TextColor3 = Theme.dim, BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Right,
        Size = UDim2.new(0, 300, 0, 14),
        Position = UDim2.new(1, -312, 0, 8),
        AnchorPoint = Vector2.new(1, 0),
    }, footer)
    footStats.Position = UDim2.new(1, -12, 0, 8)

    -- SISTEMA DE NOTIFICACIONES
    local toastHolder = new("Frame", {
        Size = UDim2.fromOffset(300, 40),
        Position = UDim2.new(0.5, 0, 1, -46),
        AnchorPoint = Vector2.new(0.5, 1),
        BackgroundColor3 = Color3.fromRGB(30, 33, 45),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 50,
    }, root)
    corner(toastHolder, 10)
    stroke(toastHolder, Theme.accent, 1, 0.3)
    local toastBar = new("Frame", {
        Size = UDim2.new(0, 3, 1, -12),
        Position = UDim2.fromOffset(8, 6),
        BackgroundColor3 = Theme.accent2,
        BorderSizePixel = 0,
    }, toastHolder)
    corner(toastBar, 2)
    local toastLbl = new("TextLabel", {
        Text = "", Font = Enum.Font.GothamMedium, TextSize = 12,
        TextColor3 = Theme.text, BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(18, 0),
    }, toastHolder)

    local toastToken = 0
    notify = function(msg)
        toastToken = toastToken + 1
        local my = toastToken
        toastLbl.Text = tostring(msg)
        toastHolder.Visible = true
        toastHolder.BackgroundTransparency = 0
        toastLbl.TextTransparency = 0
        task.delay(2.2, function()
            if my ~= toastToken then return end
            TweenService:Create(toastHolder, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
            TweenService:Create(toastLbl, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
            task.wait(0.45)
            if my == toastToken then toastHolder.Visible = false end
        end)
    end

    -- PÁGINAS
    local pages = {}
    local nextOrder = 0
    local function order(o)
        nextOrder = nextOrder + 1
        o.LayoutOrder = nextOrder
    end

    local function page(key)
        local p = new("ScrollingFrame", {
            Name = key,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 4,
            ScrollBarImageColor3 = Theme.accent,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
            ZIndex = 2,
        }, content)
        new("UIListLayout", {
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, p)
        new("UIPadding", {
            PaddingTop = UDim.new(0, 8),
            PaddingBottom = UDim.new(0, 14),
            PaddingLeft = UDim.new(0, 14),
            PaddingRight = UDim.new(0, 10),
        }, p)
        pages[key] = p
        return p
    end

    -- COMPONENTES
    local function section(p, text)
        local f = new("Frame", {
            Size = UDim2.new(1, -4, 0, 26),
            BackgroundTransparency = 1,
        }, p)
        new("TextLabel", {
            Text = string.upper(text),
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextColor3 = Theme.accent2,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(0, 220, 1, 0),
        }, f)
        new("Frame", {
            Size = UDim2.new(1, -230, 0, 1),
            Position = UDim2.new(0, 226, 0.5, 0),
            BackgroundColor3 = Theme.stroke,
            BorderSizePixel = 0,
            BackgroundTransparency = 0.35,
        }, f)
        order(f)
        return f
    end

    local function toggleRow(p, title, desc, init, onChange)
        local state = init and true or false
        local card = new("Frame", {
            Size = UDim2.new(1, -4, 0, 48),
            BackgroundColor3 = Theme.card,
            BorderSizePixel = 0,
        }, p)
        corner(card, 9)
        stroke(card, Theme.stroke, 1, 0.55)

        local titleLbl = new("TextLabel", {
            Text = title,
            Font = Enum.Font.GothamMedium,
            TextSize = 14,
            TextColor3 = Theme.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -78, 0, 18),
            Position = UDim2.fromOffset(12, 7),
        }, card)
        new("TextLabel", {
            Text = desc or "",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = Theme.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -78, 0, 14),
            Position = UDim2.fromOffset(12, 26),
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, card)

        local sw = new("Frame", {
            Size = UDim2.fromOffset(42, 24),
            Position = UDim2.new(1, -12, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = Theme.cardHi,
            BorderSizePixel = 0,
        }, card)
        corner(sw, 12)
        stroke(sw, Theme.stroke, 1, 0.4)
        local knob = new("Frame", {
            Size = UDim2.fromOffset(18, 18),
            Position = UDim2.fromOffset(3, 3),
            BackgroundColor3 = Theme.dim,
            BorderSizePixel = 0,
        }, sw)
        corner(knob, 9)

        local btn = new("TextButton", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
        }, card)

        local function refresh()
            if state then
                TweenService:Create(sw, TweenInfo.new(0.15), { BackgroundColor3 = Theme.green }):Play()
                TweenService:Create(knob, TweenInfo.new(0.15), {
                    Position = UDim2.fromOffset(21, 3),
                    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                }):Play()
                titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
            else
                TweenService:Create(sw, TweenInfo.new(0.15), { BackgroundColor3 = Theme.cardHi }):Play()
                TweenService:Create(knob, TweenInfo.new(0.15), {
                    Position = UDim2.fromOffset(3, 3),
                    BackgroundColor3 = Theme.dim,
                }):Play()
                titleLbl.TextColor3 = Theme.text
            end
        end

        btn.MouseButton1Click:Connect(function()
            state = not state
            refresh()
            if onChange then
                local ok, err = pcall(onChange, state)
                if not ok then notify("Error: " .. tostring(err)) end
            end
        end)

        refresh()
        order(card)
        return card, function() return state end, function(v) state = v; refresh() end
    end

    local function sliderRow(p, title, min, max, init, step, onChange)
        local state = init
        local card = new("Frame", {
            Size = UDim2.new(1, -4, 0, 58),
            BackgroundColor3 = Theme.card,
            BorderSizePixel = 0,
        }, p)
        corner(card, 9)
        stroke(card, Theme.stroke, 1, 0.55)

        new("TextLabel", {
            Text = title,
            Font = Enum.Font.GothamMedium,
            TextSize = 14,
            TextColor3 = Theme.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -90, 0, 18),
            Position = UDim2.fromOffset(12, 7),
        }, card)
        local valLbl = new("TextLabel", {
            Text = tostring(state),
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = Theme.accent2,
            TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(70, 18),
            Position = UDim2.new(1, -82, 0, 7),
        }, card)

        local hit = new("TextButton", {
            Size = UDim2.new(1, -24, 0, 24),
            Position = UDim2.new(0, 12, 1, -28),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
        }, card)

        local track = new("Frame", {
            Size = UDim2.new(1, 0, 0, 5),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = Theme.cardHi,
            BorderSizePixel = 0,
        }, hit)
        corner(track, 3)
        local fill = new("Frame", {
            Size = UDim2.new(0, 0, 1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
        }, track)
        corner(fill, 3)
        gradient(fill, Theme.accent, Theme.accent2)
        local knob = new("Frame", {
            Size = UDim2.fromOffset(14, 14),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
        }, hit)
        corner(knob, 7)
        stroke(knob, Theme.accent, 2, 0)

        local function apply(frac)
            frac = math.clamp(frac, 0, 1)
            local raw = min + (max - min) * frac
            if step and step > 0 then
                raw = math.floor(raw / step + 0.5) * step
            end
            state = raw
            local f2 = (raw - min) / math.max(max - min, 1e-6)
            valLbl.Text = tostring(math.floor(raw + 0.5))
            fill.Size = UDim2.new(f2, 0, 1, 0)
            knob.Position = UDim2.new(f2, 0, 0.5, 0)
            if onChange then pcall(onChange, state) end
        end

        local function fromInput(input)
            local rel = (input.Position.X - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1)
            apply(rel)
        end

        hit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                fromInput(input)
                local conn
                conn = UserInputService.InputChanged:Connect(function(mv)
                    if mv.UserInputType == Enum.UserInputType.MouseMovement or mv.UserInputType == Enum.UserInputType.Touch then
                        fromInput(mv)
                    end
                end)
                local conn2
                conn2 = UserInputService.InputEnded:Connect(function(endInput)
                    if endInput == input then
                        if conn then conn:Disconnect() end
                        if conn2 then conn2:Disconnect() end
                    end
                end)
            end
        end)

        apply((state - min) / math.max(max - min, 1e-6))
        order(card)
        return card
    end

    local function actionRow(p, label, color, onClick)
        local btn = new("TextButton", {
            Size = UDim2.new(1, -4, 0, 36),
            BackgroundColor3 = color or Theme.accent,
            BorderSizePixel = 0,
            Text = label,
            Font = Enum.Font.GothamBold,
            TextSize = 13,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            AutoButtonColor = false,
        }, p)
        corner(btn, 9)
        stroke(btn, Theme.stroke, 1, 0.5)
        btn.MouseButton1Click:Connect(function()
            local ok, err = pcall(onClick)
            if not ok then notify("Error: " .. tostring(err)) end
        end)
        order(btn)
        return btn
    end

    local function cycleRow(p, title, desc, options, getValue, onChange)
        local idx = 1
        for i, v in ipairs(options) do
            if v == getValue() then idx = i break end
        end
        local card = new("Frame", {
            Size = UDim2.new(1, -4, 0, 48),
            BackgroundColor3 = Theme.card,
            BorderSizePixel = 0,
        }, p)
        corner(card, 9)
        stroke(card, Theme.stroke, 1, 0.55)
        new("TextLabel", {
            Text = title,
            Font = Enum.Font.GothamMedium,
            TextSize = 14,
            TextColor3 = Theme.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -130, 0, 18),
            Position = UDim2.fromOffset(12, 7),
        }, card)
        new("TextLabel", {
            Text = desc or "",
            Font = Enum.Font.Gotham,
            TextSize = 11,
            TextColor3 = Theme.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -130, 0, 14),
            Position = UDim2.fromOffset(12, 26),
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, card)
        local valBtn = new("TextButton", {
            Text = options[idx],
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = Theme.accent2,
            BackgroundColor3 = Theme.cardHi,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(88, 26),
            Position = UDim2.new(1, -104, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            AutoButtonColor = false,
        }, card)
        corner(valBtn, 7)
        valBtn.MouseButton1Click:Connect(function()
            idx = (idx % #options) + 1
            valBtn.Text = options[idx]
            if onChange then pcall(onChange, options[idx]) end
        end)
        order(card)
        return card
    end

    -- TABS
    local tabDefs = {
        { key = "farm",   icon = "🌱", label = "Farm" },
        { key = "extra",  icon = "🎁", label = "Extras" },
        { key = "tp",     icon = "🗺️", label = "Teleport" },
        { key = "config", icon = "⚙️", label = "Ajustes" },
        { key = "info",   icon = "ℹ️", label = "Info" },
    }
    local tabButtons = {}
    local currentTab = nil

    local function showTab(key)
        currentTab = key
        for k, p in pairs(pages) do
            p.Visible = (k == key)
        end
        for k, t in pairs(tabButtons) do
            local on = (k == key)
            t.btn.BackgroundTransparency = on and 0 or 1
            t.bar.Visible = on
            t.icon.TextColor3 = on and Theme.accent2 or Theme.dim
            t.lbl.TextColor3 = on and Theme.text or Theme.dim
        end
        if key == "tp" then refreshTP() end
    end

    for _, def in ipairs(tabDefs) do
        local btn = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 40),
            BackgroundColor3 = Theme.card,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
        }, tabList)
        corner(btn, 9)
        local bar = new("Frame", {
            Size = UDim2.fromOffset(3, 20),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = Theme.accent,
            BorderSizePixel = 0,
            Visible = false,
        }, btn)
        corner(bar, 2)
        local icon = new("TextLabel", {
            Text = def.icon,
            Font = Enum.Font.GothamBold,
            TextSize = 15,
            TextColor3 = Theme.dim,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(24, 24),
            Position = UDim2.fromOffset(12, 8),
        }, btn)
        local lbl = new("TextLabel", {
            Text = def.label,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = Theme.dim,
            BackgroundTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left,
            Size = UDim2.new(1, -44, 1, 0),
            Position = UDim2.fromOffset(42, 0),
        }, btn)
        btn.MouseButton1Click:Connect(function()
            showTab(def.key)
        end)
        tabButtons[def.key] = { btn = btn, bar = bar, icon = icon, lbl = lbl }
    end

    ---------------------------------------------------------------------------
    -- PÁGINA: FARM
    ---------------------------------------------------------------------------
    local pFarm = page("farm")
    section(pFarm, "Automatización de farmeo")
    toggleRow(pFarm, "Auto Farm", "Mata mobs de tu quest automáticamente", Config.Farm.Enabled, function(v)
        Config.Farm.Enabled = v
        State.QuestKey = nil
        State.PrevAlive = nil
        if v then
            setupHitId()
            notify("Auto Farm: ON")
        else
            notify("Auto Farm: OFF")
        end
    end)
    toggleRow(pFarm, "Auto Quest", "Acepta la quest de tu nivel automáticamente", Config.Farm.AutoQuest, function(v)
        Config.Farm.AutoQuest = v
        State.QuestKey = nil
    end)
    toggleRow(pFarm, "Auto Attack (Aura)", "Ataca a todos los enemigos cerca de ti", Config.Farm.AutoAttack, function(v)
        Config.Farm.AutoAttack = v
        if v then setupHitId() end
        notify("Auto Attack: " .. (v and "ON" or "OFF"))
    end)
    toggleRow(pFarm, "Equipar Melee", "Equipa tu estilo de pelea al atacar", Config.Farm.EquipMelee, function(v)
        Config.Farm.EquipMelee = v
        if v then equipTool("Melee") end
    end)
    section(pFarm, "Estadísticas")
    toggleRow(pFarm, "Auto Stat", "Gasta tus puntos de nivel automáticamente", Config.Farm.AutoStat, function(v)
        Config.Farm.AutoStat = v
        notify("Auto Stat: " .. (v and "ON" or "OFF"))
    end)
    cycleRow(pFarm, "Estatua a subir", "Toca para cambiar la estadística", STATS, function() return Config.Farm.Stat end, function(v)
        Config.Farm.Stat = v
        notify("Stat: " .. v)
    end)

    ---------------------------------------------------------------------------
    -- PÁGINA: EXTRAS
    ---------------------------------------------------------------------------
    local pExtra = page("extra")
    section(pExtra, "Cofres y frutas")
    toggleRow(pExtra, "Auto Chest", "Va a por los cofres y los recolecta", Config.Chest.Enabled, function(v)
        Config.Chest.Enabled = v
        if v then
            State.ChestCollected = setmetatable({}, { __mode = "k" })
            notify("Auto Chest: ON")
        else
            notify("Auto Chest: OFF")
        end
    end)
    toggleRow(pExtra, "Auto Fruit", "Recoge frutas que aparecen en el suelo", Config.Fruit.Collect, function(v)
        Config.Fruit.Collect = v
        if v then
            State.FruitSkip = setmetatable({}, { __mode = "k" })
            State.FruitTries = setmetatable({}, { __mode = "k" })
        end
        notify("Auto Fruit: " .. (v and "ON" or "OFF"))
    end)
    toggleRow(pExtra, "Fruit ESP", "Resalta las frutas del suelo", Config.Fruit.ESP, function(v)
        Config.Fruit.ESP = v
        if not v then clearEsp(FruitEsp) end
    end)
    toggleRow(pExtra, "Chest ESP", "Resalta los cofres del mapa", Config.Fruit.ChestESP, function(v)
        Config.Fruit.ChestESP = v
        if not v then clearEsp(ChestEsp) end
    end)
    section(pExtra, "Haki")
    toggleRow(pExtra, "Auto Ken (Observación)", "Mantiene activado tu Ken", Config.Haki.Ken, function(v)
        Config.Haki.Ken = v
    end)
    toggleRow(pExtra, "Auto Buso (Armadura)", "Mantiene activado tu Busoshoku", Config.Haki.Buso, function(v)
        Config.Haki.Buso = v
    end)

    ---------------------------------------------------------------------------
    -- PÁGINA: TELEPORT
    ---------------------------------------------------------------------------
    local pTp = page("tp")
    local tpList = new("Frame", {
        Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
    }, pTp)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tpList)
    order(tpList)

    refreshTP = function()
        for _, c in ipairs(tpList:GetChildren()) do
            if c:IsA("Frame") or c:IsA("TextLabel") or c:IsA("TextButton") then
                c:Destroy()
            end
        end
        local islands, bosses
        if State.Sea == "Sea3" then
            islands, bosses = Islands3, Bosses3
        elseif State.Sea == "Sea2" then
            islands, bosses = Islands2, Bosses2
        else
            islands, bosses = Islands1, Bosses1
        end
        local function makeHeader(text)
            local f = new("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 }, tpList)
            new("TextLabel", {
                Text = string.upper(text), Font = Enum.Font.GothamBold, TextSize = 11,
                TextColor3 = Theme.accent2, TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
            }, f)
            return f
        end
        local function makeRow(label, pos)
            local b = new("TextButton", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = Theme.card,
                BorderSizePixel = 0,
                Text = "   📍  " .. label,
                Font = Enum.Font.GothamMedium,
                TextSize = 13,
                TextColor3 = Theme.text,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
            }, tpList)
            corner(b, 8)
            stroke(b, Theme.stroke, 1, 0.6)
            b.MouseButton1Click:Connect(function()
                flyTo(pos + Vector3.new(0, 10, 0))
                notify("Ir a: " .. label)
            end)
            return b
        end
        makeHeader("Islas — " .. State.Sea)
        for _, isl in ipairs(islands) do makeRow(isl.name, isl.pos) end
        makeHeader("Jefes — " .. State.Sea)
        for _, b in ipairs(bosses) do makeRow("Jefe: " .. b.name, b.pos) end
    end

    ---------------------------------------------------------------------------
    -- PÁGINA: AJUSTES
    ---------------------------------------------------------------------------
    local pCfg = page("config")
    section(pCfg, "Anti-ban y seguridad")
    toggleRow(pCfg, "Pausa con Staff", "Se detiene si detecta staff/admin en el server", Config.Safety.PauseOnStaff, function(v)
        Config.Safety.PauseOnStaff = v
    end)
    toggleRow(pCfg, "Anti-AFK", "Evita que te echen por estar inactivo", Config.Safety.AntiAfk, function(v)
        Config.Safety.AntiAfk = v
    end)
    sliderRow(pCfg, "Velocidad de vuelo", 80, 300, Config.Safety.FlySpeed, 5, function(v)
        Config.Safety.FlySpeed = math.floor(v + 0.5)
    end)
    sliderRow(pCfg, "Rango de ataque", 40, 260, Config.Farm.Range, 5, function(v)
        Config.Farm.Range = math.floor(v + 0.5)
    end)
    sliderRow(pCfg, "Retardo de ataque (ms)", 60, 400, Config.Farm.AttackDelay * 1000, 5, function(v)
        Config.Farm.AttackDelay = v / 1000
    end)
    section(pCfg, "Panel")
    actionRow(pCfg, "Ocultar panel (tecla: Right Shift)", Theme.card, function()
        root.Visible = false
        pill.Visible = true
    end)
    actionRow(pCfg, "Reiniciar hitId (si no pega)", Theme.accent, function()
        State.HitId = nil
        setupHitId()
        notify("hitId reiniciado")
    end)

    ---------------------------------------------------------------------------
    -- PÁGINA: INFO
    ---------------------------------------------------------------------------
    local pInfo = page("info")
    section(pInfo, "Jugador")
    local infoRows = {}
    local function infoRow(title)
        local card = new("Frame", {
            Size = UDim2.new(1, -4, 0, 34),
            BackgroundColor3 = Theme.card,
            BorderSizePixel = 0,
        }, pInfo)
        corner(card, 8)
        stroke(card, Theme.stroke, 1, 0.6)
        new("TextLabel", {
            Text = title, Font = Enum.Font.Gotham, TextSize = 12,
            TextColor3 = Theme.dim, TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1, Size = UDim2.new(0, 150, 1, 0), Position = UDim2.fromOffset(12, 0),
        }, card)
        local val = new("TextLabel", {
            Text = "-", Font = Enum.Font.GothamBold, TextSize = 12,
            TextColor3 = Theme.text, TextXAlignment = Enum.TextXAlignment.Right,
            BackgroundTransparency = 1, Size = UDim2.new(0, 240, 1, 0),
            Position = UDim2.new(1, -252, 0, 0),
        }, card)
        order(card)
        infoRows[title] = val
        return val
    end
    infoRow("Nivel")
    infoRow("Beli")
    infoRow("Fragmentos")
    infoRow("Mar")
    infoRow("Quest actual")
    infoRow("Kills de quest")
    infoRow("Tiempo activo")
    infoRow("Ejecutor")
    infoRow("Estado")

    local function updateInfo()
        local lv = getLevel()
        local beli = tonumber(dataValue("Beli")) or 0
        local frag = tonumber(dataValue("Fragments")) or 0
        local s = math.floor(os.clock() - START_TIME)
        local up = string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
        local ex = "Desconocido"
        pcall(function()
            local n = identifyexecutor and identifyexecutor()
            if n then ex = tostring(n) end
        end)
        if infoRows["Nivel"] then
            infoRows["Nivel"].Text = tostring(lv)
            infoRows["Beli"].Text = tostring(beli)
            infoRows["Fragmentos"].Text = tostring(frag)
            infoRows["Mar"].Text = tostring(State.Sea)
            infoRows["Quest actual"].Text = tostring(State.QuestMob or "-")
            infoRows["Kills de quest"].Text = tostring(State.KillCount) .. " / " .. tostring(State.KillReq)
            infoRows["Tiempo activo"].Text = up
            infoRows["Ejecutor"].Text = ex
            infoRows["Estado"].Text = State.Staff and "PAUSA (staff)" or "ACTIVO"
            infoRows["Estado"].TextColor3 = State.Staff and Theme.orange or Theme.green
        end
    end

    ---------------------------------------------------------------------------
    -- BOTÓN FLOTANTE (minimizado)
    ---------------------------------------------------------------------------
    pill = new("TextButton", {
        Name = "MiniPill",
        Size = UDim2.fromOffset(52, 52),
        Position = UDim2.new(1, -16, 0, 60),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Text = "YH",
        Font = Enum.Font.GothamBlack,
        TextSize = 16,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Visible = false,
        AutoButtonColor = true,
    }, gui)
    corner(pill, 26)
    gradient(pill, Theme.accent, Theme.accent2)
    stroke(pill, Color3.fromRGB(255, 255, 255), 1, 0.5)
    pill.MouseButton1Click:Connect(function()
        pill.Visible = false
        root.Visible = true
    end)

    minBtn.MouseButton1Click:Connect(function()
        root.Visible = false
        pill.Visible = true
    end)

    closeBtn.MouseButton1Click:Connect(function()
        notify("Panel oculto (Right Shift para volver)")
        root.Visible = false
        pill.Visible = true
    end)

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            if root.Visible then
                root.Visible = false
                pill.Visible = true
            else
                root.Visible = true
                pill.Visible = false
            end
        end
    end)

    -- ARRASTRAR
    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = root.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            local sc = rootScale.Scale > 0 and rootScale.Scale or 1
            root.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X / sc,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y / sc
            )
        end
    end)

    -- AJUSTE A PANTALLA (móvil)
    local function fit()
        local cam = Workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local sx = (vp.X - 20) / W
        local sy = (vp.Y - 20) / H
        rootScale.Scale = math.max(0.55, math.min(1, sx, sy))
    end
    fit()
    pcall(function()
        Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
    end)

    -- FOOTER DINÁMICO
    task.spawn(function()
        while alive() and gui.Parent do
            task.wait(0.5)
            local lvl = getLevel()
            local beli = tonumber(dataValue("Beli")) or 0
            if beli >= 1000000 then
                footStats.Text = string.format("Nv. %d  •  %.1fM Beli  •  %s", lvl, beli / 1000000, State.Sea)
            elseif beli >= 1000 then
                footStats.Text = string.format("Nv. %d  •  %.1fK Beli  •  %s", lvl, beli / 1000, State.Sea)
            else
                footStats.Text = string.format("Nv. %d  •  %d Beli  •  %s", lvl, beli, State.Sea)
            end
            if State.Staff then
                statusDot.TextColor3 = Theme.orange
                statusLbl.TextColor3 = Theme.orange
                statusLbl.Text = "PAUSA · STAFF DETECTADO"
            elseif Config.Farm.Enabled or Config.Farm.AutoAttack or Config.Chest.Enabled or Config.Fruit.Collect then
                statusDot.TextColor3 = Theme.green
                statusLbl.TextColor3 = Theme.green
                statusLbl.Text = "ACTIVO"
            else
                statusDot.TextColor3 = Theme.dim
                statusLbl.TextColor3 = Theme.dim
                statusLbl.Text = "EN ESPERA"
            end
            updateInfo()
        end
    end)

    showTab("farm")
    return gui
end

-------------------------------------------------------------------------------
-- LOOPS
-------------------------------------------------------------------------------
local function mainLoop()
    while alive() do
        local ok, err = pcall(function()
            if canAct() then
                local did = false

                -- 1) Frutas en el suelo
                if Config.Fruit.Collect then
                    local f = nearestFruit(600)
                    if f then
                        collectFruit(f, 0.25)
                        did = true
                    end
                end

                -- 2) Cofres (independiente de Auto Farm)
                if not did and Config.Chest.Enabled then
                    local ch = nearestPendingChest(700)
                    if ch then
                        collectChest(ch, Config.Chest.Cooldown)
                        did = true
                    end
                end

                -- 3) Farm de quest
                if not did and Config.Farm.Enabled then
                    local ok2 = pcall(farmStep)
                    if not ok2 then task.wait(0.4) end
                    did = true
                end

                if not did then
                    task.wait(0.35)
                end
            else
                task.wait(0.35)
            end
        end)
        if not ok then
            warn("[Yere Hub] mainLoop: " .. tostring(err))
            task.wait(0.6)
        end
    end
end

local function auraLoop()
    while alive() do
        if Config.Farm.AutoAttack and canAct() then
            pcall(auraStep)
            task.wait(Config.Farm.AttackDelay)
        else
            task.wait(0.2)
        end
    end
end

local function espLoop()
    while alive() do
        if Config.Fruit.ESP then
            pcall(updateFruitEsp)
        elseif next(FruitEsp) ~= nil then
            clearEsp(FruitEsp)
        end
        if Config.Fruit.ChestESP then
            pcall(updateChestEsp)
        elseif next(ChestEsp) ~= nil then
            clearEsp(ChestEsp)
        end
        task.wait(0.8)
    end
end

local function hakiLoop()
    while alive() do
        if (Config.Haki.Ken or Config.Haki.Buso) and canAct() then
            local ch = LP.Character
            if ch then
                local kenOn = LP:GetAttribute("KenActive") or ch:GetAttribute("KenActive")
                local busoOn = ch:GetAttribute("BusoEnabled") or LP:GetAttribute("BusoEnabled")
                if Config.Haki.Ken and not kenOn then
                    local ce = commE()
                    if ce then pcall(function() ce:FireServer("Ken", true) end) end
                end
                if Config.Haki.Buso and not busoOn then
                    local cf = commF()
                    if cf then pcall(function() cf:InvokeServer("Buso") end) end
                end
            end
            task.wait(0.6)
        else
            task.wait(0.4)
        end
    end
end

local function statLoop()
    while alive() do
        if Config.Farm.AutoStat and canAct() then
            local cf = commF()
            if cf then
                pcall(function() cf:InvokeServer("AddPoint", Config.Farm.Stat, 1) end)
            end
            task.wait(1)
        else
            task.wait(0.5)
        end
    end
end

local function staffLoop()
    while alive() do
        pcall(checkStaff)
        task.wait(2)
    end
end

local function seaLoop()
    while alive() do
        local ok, sea = pcall(detectSea)
        if ok and sea then State.Sea = sea end
        task.wait(5)
    end
end

-------------------------------------------------------------------------------
-- ANTI-AFK
-------------------------------------------------------------------------------
LP.Idled:Connect(function()
    if not (Config.Safety.AntiAfk and alive()) then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

-------------------------------------------------------------------------------
-- ARRANQUE
-------------------------------------------------------------------------------
-- Muestra errores en pantalla (para que nunca falle en silencio)
local function showBootError(msg, etapa)
    pcall(function()
        local h
        if gethui then pcall(function() h = gethui() end) end
        if not h then pcall(function() h = game:GetService("CoreGui") end) end
        if not h then h = LP:FindFirstChild("PlayerGui") end
        if not h then return end
        local sg = Instance.new("ScreenGui")
        sg.Name = "YereHub_Error"
        sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true
        sg.DisplayOrder = 1000
        local f = Instance.new("Frame")
        f.Size = UDim2.new(0.9, 0, 0, 150)
        f.Position = UDim2.fromScale(0.5, 0.25)
        f.AnchorPoint = Vector2.new(0.5, 0)
        f.BackgroundColor3 = Color3.fromRGB(60, 12, 20)
        f.BorderSizePixel = 0
        f.Parent = sg
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 10)
        c.Parent = f
        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -20, 1, -20)
        t.Position = UDim2.fromOffset(10, 10)
        t.BackgroundTransparency = 1
        t.TextColor3 = Color3.fromRGB(255, 220, 220)
        t.TextWrapped = true
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.TextYAlignment = Enum.TextYAlignment.Top
        t.TextSize = 14
        t.Font = Enum.Font.GothamMedium
        t.Text = "[Yere Hub] Error en " .. tostring(etapa) ..
            "\n" .. tostring(msg) ..
            "\n\nCopia este texto y mandaselo a Zaka (o manda screenshot)."
        t.Parent = f
        sg.Parent = h
    end)
end

pcall(function()
    local ok, sea = pcall(detectSea)
    if ok and sea then State.Sea = sea end
end)

local okUI, errUI = pcall(buildUI)
if not okUI then
    warn("[Yere Hub] ERROR buildUI: " .. tostring(errUI))
    showBootError(errUI, "UI")
end

local okHir, errHir = pcall(setupHitId)
if not okHir then
    warn("[Yere Hub] ERROR setupHitId: " .. tostring(errHir))
end

local function safeSpawn(name, fn)
    task.spawn(function()
        local ok, err = pcall(fn)
        if not ok then
            warn("[Yere Hub] ERROR " .. name .. ": " .. tostring(err))
        end
    end)
end

safeSpawn("mainLoop", mainLoop)
safeSpawn("auraLoop", auraLoop)
safeSpawn("espLoop", espLoop)
safeSpawn("hakiLoop", hakiLoop)
safeSpawn("statLoop", statLoop)
safeSpawn("staffLoop", staffLoop)
safeSpawn("seaLoop", seaLoop)

if notify then
    pcall(notify, "Yere Hub v2.2 cargado — by Yeremi")
end

print("[Yere Hub] v2.2 Blox Fruits Auto Everything + Anti-Ban — by Yeremi")
