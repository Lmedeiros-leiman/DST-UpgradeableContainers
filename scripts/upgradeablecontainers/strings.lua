-- Text by locale code (LOC.GetLocaleCode()); en is the fallback.
-- HEAVY and WORTOX are spoken by index (talker chatter): every language needs
-- the same number of lines in each list.
return {
    en = {
        PREV = "Previous page",
        NEXT = "Next page",
        -- Anyone, putting on a backpack whose pages slow them past the option's threshold.
        HEAVY = {
            "Oof. This thing is heavy.",
            "My back won't forgive me for this.",
            "Who packed all of this?",
            "Heavy, heavy, heavy...",
            "I'm not getting anywhere fast with this on.",
        },
        -- Wortox, putting on (or hopping in) an upgraded backpack that isn't the Krampus Sack.
        WORTOX = {
            "Hyuyu, this sack nails my hooves to the ground! No hopping today.",
            "Too much stuff, too little soul. My hops are grounded!",
            "An imp in a pack? I can't hop with this lump on my back!",
        },
    },
    pt = {
        PREV = "Página anterior",
        NEXT = "Próxima página",
        HEAVY = {
            "Nossa, que pesado.",
            "Minhas costas não vão me perdoar por isso.",
            "Quem enfiou tudo isso aqui dentro?",
            "Pesado, pesado, pesado...",
            "Com isso nas costas eu não chego a lugar nenhum.",
        },
        WORTOX = {
            "Huehue, este saco prende meus cascos no chão! Nada de saltos hoje.",
            "Coisa demais, alma de menos. Meus saltos ficaram de castigo!",
            "Um diabrete de mochila? Não salto com esse trambolho nas costas!",
        },
    },
}
