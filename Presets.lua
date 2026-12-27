local _, ns = ...

-- Smart default presets per class (only spells you actually know are shown!).
-- Format: { id, name, dir ("UP"|"DOWN"|"LEFT"|"RIGHT"), spells = { ... }, x, y }
ns.CLASS_PRESETS = {
    HUNTER = {
        {
            id = "aspects",
            name = "Aspects",
            dir = "UP",
            x = -60, y = -180,
            spells = {
                "Aspect of the Hawk",
                "Aspect of the Monkey",
                "Aspect of the Cheetah",
                "Aspect of the Pack",
                "Aspect of the Beast",
                "Aspect of the Wild",
            },
        },
        {
            id = "tracking",
            name = "Tracking",
            dir = "UP",
            x = -16, y = -180,
            spells = {
                "Track Beasts",
                "Track Humanoids",
                "Track Undead",
                "Track Hidden",
                "Track Elementals",
                "Track Demons",
                "Track Giants",
                "Track Dragonkin",
                "Find Herbs",
                "Find Minerals",
            },
        },
    },
    PALADIN = {
        {
            id = "auras",
            name = "Auras",
            dir = "UP",
            x = -60, y = -180,
            spells = {
                "Devotion Aura",
                "Retribution Aura",
                "Concentration Aura",
                "Shadow Resistance Aura",
                "Frost Resistance Aura",
                "Fire Resistance Aura",
            },
        },
        {
            id = "blessings",
            name = "Blessings",
            dir = "UP",
            x = -16, y = -180,
            spells = {
                "Blessing of Might",
                "Blessing of Wisdom",
                "Blessing of Kings",
                "Blessing of Salvation",
                "Blessing of Light",
                "Blessing of Sanctuary",
            },
        },
    },
    WARLOCK = {
        {
            id = "demons",
            name = "Demons",
            dir = "UP",
            x = -60, y = -180,
            spells = {
                "Summon Imp",
                "Summon Voidwalker",
                "Summon Succubus",
                "Summon Felhunter",
            },
        },
        {
            id = "armors",
            name = "Armors",
            dir = "UP",
            x = -16, y = -180,
            spells = {
                "Demon Armor",
                "Demon Skin",
            },
        },
    },
    MAGE = {
        {
            id = "armors",
            name = "Armors",
            dir = "UP",
            x = -40, y = -180,
            spells = {
                "Frost Armor",
                "Ice Armor",
                "Mage Armor",
            },
        },
    },
    SHAMAN = {
        {
            id = "weapons",
            name = "Imbues",
            dir = "UP",
            x = -40, y = -180,
            spells = {
                "Rockbiter Weapon",
                "Flametongue Weapon",
                "Frostbrand Weapon",
                "Windfury Weapon",
            },
        },
    },
    DRUID = {
        {
            id = "forms",
            name = "Forms",
            dir = "UP",
            x = -40, y = -180,
            spells = {
                "Bear Form",
                "Dire Bear Form",
                "Cat Form",
                "Travel Form",
                "Aquatic Form",
            },
        },
    },
    PRIEST = {
        {
            id = "protection",
            name = "Buffs",
            dir = "UP",
            x = -40, y = -180,
            spells = {
                "Inner Fire",
                "Shadowform",
                "Power Word: Fortitude",
            },
        },
    },
}
