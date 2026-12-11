-- Text by locale code (LOC.GetLocaleCode()); en is the fallback.
-- HEAVY and WORTOX are spoken by index (talker chatter): every language needs
-- the same keys, and the same number of lines in each list.
local S = {
    en = {
        PREV = "Previous page",
        NEXT = "Next page",
        -- Putting on a backpack whose pages slow the wearer past the option's
        -- threshold. One list per character (prefab in capitals); GENERIC for
        -- characters from other mods. Wes mimes: empty lines play his mime.
        HEAVY = {
            GENERIC = {
                "I'm not getting anywhere fast with this on.",
                "Oof. This thing is heavy.",
                "My back won't forgive me for this.",
            },
            WES = { "", "", "" },
            WILSON = {
                "Science demands sacrifice. Mostly from my spine, it seems.",
                "Note to self: invent a backpack that carries itself.",
                "Fascinating. I've discovered a reliable way to slow down.",
            },
            WILLOW = {
                "Ugh, this bag weighs a ton. Can I just burn half of it?",
                "If this bag catches fire, nobody saw anything.",
                "So heavy. So slow. So boring. Gross.",
            },
            WOLFGANG = {
                "Wolfgang carry everything! Wolfgang just carry it slow.",
                "Ha! Heavy bag is free workout for Wolfgang!",
                "Legs say no. Wolfgang say yes!",
            },
            WENDY = {
                "I carry the weight of the world. Also, a great many rocks.",
                "Every step is a small funeral march.",
                "This sack drags me toward the earth. The earth is patient.",
            },
            WX78 = {
                "SPEED REDUCED TO FLESHLING LEVELS. HOW HUMILIATING",
                "REROUTING ALL POWER TO LEG ACTUATORS. IT IS NOT ENOUGH",
                "WARNING: PAYLOAD EXCEEDS CHASSIS SPECIFICATIONS. LOCOMOTION DEGRADED",
            },
            WICKERBOTTOM = {
                "Dear me. I've overburdened this worse than a sagging bookshelf.",
                "Goodness, I've packed this like an entire reference section.",
                "Mass times gravity, dear. Not even a librarian is exempt.",
            },
            WOODIE = {
                "Slow and steady, eh? Like sap in January.",
                "Heavier than a soggy birch log. Easy does it, Luce.",
                "Good thing I'm built like a moose. Sorta. Some nights.",
            },
            WAXWELL = {
                "I once ruled this whole world. Now I lug its baggage.",
                "My spine was never part of the bargain I struck.",
                "Surely one of my puppets could carry this. Surely.",
            },
            WATHGRITHR = {
                "This burden shall make a fine verse in my saga. Hff!",
                "Even the Valkyries would groan beneath this load!",
                "A shieldmaiden bears her plunder, no matter its heft!",
            },
            WEBBER = {
                "Our legs are getting tired. All eight of them!",
                "Mum never made us carry THIS much to school!",
                "It's okay, we can pretend to be a turtle today!",
            },
            WINONA = {
                "Overloaded and underpaid. Just like the factory days.",
                "Heavier than a crate of rivets. Nothin' I can't handle.",
                "Somebody's gotta play pack mule. Might as well be me.",
            },
            WARLY = {
                "My back is folding like a crepe!",
                "Mon dieu, this weighs as much as my crock pot!",
                "Too many ingredients in one pot spoil the dish, non?",
            },
            WORTOX = {
                "My hooves drag and my tail sags, but oh, what lovely swag!",
                "Heavy, heavy, this sack of loot! At least I can still hop to boot.",
                "All of Krampus's goodies, none of his muscle. Hoof!",
            },
            WORMWOOD = {
                "Bag friend ate too much. Now slow",
                "Roots want to stay put. Bag too full",
                "Walking slow, like little sprout again",
            },
            WURT = {
                "Mermfolk soldier should carry this. Not me! Flort!",
                "Little tadpole legs... not made for carry this, florp...",
                "Feet go slow like stuck in mud, but no mud! Not fair!",
            },
            WALTER = {
                "Handbook says pack light. I uh, may have skipped that chapter.",
                "Hey Wobers, wanna trade? You carry this and I'll carry you. Heh.",
                "Is there a badge for hauling everything at once? There should be. Heh.",
            },
            WANDA = {
                "Next time I'll pack lighter. Well, last time. Whichever comes first.",
                "Oh botheration! I don't have time to dawdle under all this!",
                "My back's aging faster than I am. And that's saying something.",
            },
        },
        -- Wortox putting on an upgraded backpack that isn't the Krampus Sack (no soul hops).
        WORTOX = {
            "An imp in a pack? I can't hop with this lump on my back!",
            "A mortal sack, too heavy to hop? What a dreadful flop!",
            "My hops are trapped inside this pack! Somebody take some back!",
        },
    },
    pt = {
        PREV = "Página anterior",
        NEXT = "Próxima página",
        HEAVY = {
            GENERIC = {
                "Com isso nas costas eu não chego a lugar nenhum.",
                "Nossa, que pesado.",
                "Minhas costas não vão me perdoar por isso.",
            },
        },
    },
}

-- Lines not translated yet fall back to English, list by list.
for lang, t in pairs(S) do
    if lang ~= "en" then
        for key, list in pairs(S.en.HEAVY) do
            t.HEAVY[key] = t.HEAVY[key] or list
        end
        t.WORTOX = t.WORTOX or S.en.WORTOX
    end
end

return S
