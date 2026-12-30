Config = {}
Config.OpenMenu = 'I'             -- The key of the menu. Each player can change it in Settings > ZexM
Config.UseMPH = true              -- true: MPH, false: KM/H
Config.MaxSpeed = 160             -- The speed that fills the dial, in this unit

-- Names shown next to the compass. ZexM can't tell a script the name of a street, so these are yours:
-- { name = 'Police station', x = 100.0, y = 200.0, radius = 80.0 },
Config.Places = {}

-- Stress
Config.DisableStress = false      -- If true will disable stress completely for all players
Config.StressRelief = 2           -- Stress that goes away by itself each minute. 0: only with items
Config.StressChance = 0.1         -- Default: 10% -- Percentage Stress Chance When Shooting (0-1)
Config.MinimumStress = 50         -- Minimum Stress Level For Screen Shaking
Config.MinimumSpeed = 100         -- Going Over This Speed Will Cause Stress
Config.MinimumSpeedUnbuckled = 50 -- The Same Without The Seatbelt. Only Used With A Seatbelt Script

Config.WhitelistedWeaponArmed = { -- Disable showing armed icon from weapons in this table
    -- miscellaneous
    [`weapon_petrolcan`] = true,
    [`weapon_hazardcan`] = true,
    [`weapon_fireextinguisher`] = true,
    -- melee
    [`weapon_dagger`] = true,
    [`weapon_bat`] = true,
    [`weapon_bottle`] = true,
    [`weapon_crowbar`] = true,
    [`weapon_flashlight`] = true,
    [`weapon_golfclub`] = true,
    [`weapon_hammer`] = true,
    [`weapon_hatchet`] = true,
    [`weapon_knuckle`] = true,
    [`weapon_knife`] = true,
    [`weapon_machete`] = true,
    [`weapon_switchblade`] = true,
    [`weapon_nightstick`] = true,
    [`weapon_wrench`] = true,
    [`weapon_battleaxe`] = true,
    [`weapon_poolcue`] = true,
    [`weapon_briefcase`] = true,
    [`weapon_briefcase_02`] = true,
    [`weapon_garbagebag`] = true,
    [`weapon_handcuffs`] = true,
    [`weapon_bread`] = true,
    [`weapon_stone_hatchet`] = true,
    -- throwables
    [`weapon_grenade`] = true,
    [`weapon_bzgas`] = true,
    [`weapon_molotov`] = true,
    [`weapon_stickybomb`] = true,
    [`weapon_proxmine`] = true,
    [`weapon_snowball`] = true,
    [`weapon_pipebomb`] = true,
    [`weapon_ball`] = true,
    [`weapon_smokegrenade`] = true,
    [`weapon_flare`] = true
}

Config.WhitelistedWeaponStress = { -- Disable gaining stress from weapons in this table
    [`weapon_petrolcan`] = true,
    [`weapon_hazardcan`] = true,
    [`weapon_fireextinguisher`] = true
}

-- Gaining stress from speeding, by the category of the vehicle in ascend-base/shared/vehicles.lua.
-- A category that is not here gives stress.
Config.VehicleStress = {
    cycles = false,
    boats = false,
    helicopters = false,
    planes = false,
    emergency = false,
    military = false,
    commercial = false
}

Config.WhitelistedVehicles = { -- Disable gaining stress from speeding in any vehicle in this table
    --[`adder`] = true
}

Config.WhitelistedJobs = { -- Disable stress completely for players with matching job or job type
    ['leo'] = true,
    ['ambulance'] = true
}

Config.Intensity = {
    ['blur'] = {
        [1] = {
            min = 50,
            max = 60,
            intensity = 1500,
        },
        [2] = {
            min = 60,
            max = 70,
            intensity = 2000,
        },
        [3] = {
            min = 70,
            max = 80,
            intensity = 2500,
        },
        [4] = {
            min = 80,
            max = 90,
            intensity = 2700,
        },
        [5] = {
            min = 90,
            max = 100,
            intensity = 3000,
        },
    }
}

Config.EffectInterval = {
    [1] = {
        min = 50,
        max = 60,
        timeout = math.random(50000, 60000)
    },
    [2] = {
        min = 60,
        max = 70,
        timeout = math.random(40000, 50000)
    },
    [3] = {
        min = 70,
        max = 80,
        timeout = math.random(30000, 40000)
    },
    [4] = {
        min = 80,
        max = 90,
        timeout = math.random(20000, 30000)
    },
    [5] = {
        min = 90,
        max = 100,
        timeout = math.random(15000, 20000)
    }
}

-- What a new player starts with. They can change all of it in the menu.
Config.Menu = {
    -- Map and compass
    minimap = true,
    minimapOnlyInVehicle = true,
    minimapBorder = true,
    compass = true,
    compassOnlyInVehicle = true,
    compassFollowCam = true, -- false: it follows the character
    streets = true,          -- your places, and the distance of the waypoint
    pointer = true,
    degrees = true,

    -- true: always on the screen. false: only when it is not full (or not empty, for armor, stress and nitro)
    alwaysHealth = true,
    alwaysArmor = false,
    alwaysHunger = false,
    alwaysThirst = false,
    alwaysStress = false,
    alwaysEngine = false,
    alwaysNitro = false,

    -- Smoother, and more work for the PC
    smoothSpeedometer = false,
    smoothCompass = false,

    -- Sounds and messages
    menuSounds = true,
    resetSounds = true,
    clickSounds = true,
    lowFuelAlert = true,
    cinematicMessages = true
}
