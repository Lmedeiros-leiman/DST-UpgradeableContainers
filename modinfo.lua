local pt = locale == "pt" or locale == "br"
local function T(en, ptbr)
    return pt and ptbr or en
end

name = "Upgradeable Containers"
description = T(
    "Grow chests and backpacks by filling them with materials.\n\n"
        .. "Chests: one material in every border slot, close the lid, and the grid grows by a ring (3x3 to 5x5 and on). "
        .. "Backpacks: fill the first page with the material and unequip to add a page.\n"
        .. "A lone hammer inside undoes the last upgrade. Staff, hammer and fire return part of the upgrade materials.",
    "Amplie baús e mochilas enchendo-os de materiais.\n\n"
        .. "Baús: um material em cada slot da borda, feche a tampa e a grade cresce um anel (3x3 vira 5x5 e assim por diante). "
        .. "Mochilas: encha a primeira página com o material e desequipe para ganhar uma página.\n"
        .. "Um martelo sozinho dentro desfaz o último upgrade. Cajado, martelo e fogo devolvem parte dos materiais."
)
author = "Frytura"
version = "0.1.0"

api_version = 10
dst_compatible = true
dont_starve_compatible = false
reign_of_giants_compatible = false

-- Clients build the same container sizes and draw the page buttons.
all_clients_require_mod = true
client_only_mod = false

server_filter_tags = { "storage", "chest", "backpack" }

local function toggle(name, label, hover)
    return {
        name = name,
        label = label,
        hover = hover,
        options = {
            { description = T("On", "Ligado"), data = true },
            { description = T("Off", "Desligado"), data = false },
        },
        default = true,
    }
end

local function percents(name, label, hover, values, default)
    local options = {}
    for i = 1, #values do -- modinfo runs without ipairs/pairs
        options[i] = { description = values[i] .. "%", data = values[i] / 100 }
    end
    return { name = name, label = label, hover = hover, options = options, default = default / 100 }
end

configuration_options = {
    toggle("chest", T("Upgrade Chest", "Ampliar Baú"), T("Boards in every border slot.", "Tábuas em cada slot da borda.")),
    toggle("dragonflychest", T("Upgrade Scaled Chest", "Ampliar Baú Escamoso"), T("Boards in every border slot.", "Tábuas em cada slot da borda.")),
    toggle("icebox", T("Upgrade Ice Box", "Ampliar Geladeira"), T("Gears along the top, a blue gem in the center, cut stone in the other border slots.", "Engrenagens na linha de cima, gema azul no centro, pedra cortada no resto da borda.")),
    toggle("saltbox", T("Upgrade Salt Box", "Ampliar Caixa de Sal"), T("Salt crystals in every border slot, a blue gem in the center.", "Cristais de sal na borda, gema azul no centro.")),
    toggle("fish_box", T("Upgrade Tin Fishbin", "Ampliar Peixeira"), T("Rope in every border slot.", "Corda em cada slot da borda.")),
    toggle("packs", T("Upgrade backpacks", "Ampliar mochilas"), T("Fill page 1 with the material and unequip: rope, electrical doodads, nitre, pig skin.", "Encha a página 1 com o material e desequipe: corda, doodad elétrico, salitre, pele de porco.")),
    {
        name = "max_size",
        label = T("Max chest size", "Tamanho máximo do baú"),
        hover = T("How far a container can grow on each side. Sizes shown for the Chest.", "Quanto um container cresce em cada lado. Tamanhos do Baú."),
        options = {
            { description = "5x5", data = 2 },
            { description = "7x7", data = 4 },
            { description = "9x9", data = 6 },
        },
        default = 6,
    },
    {
        name = "mode",
        label = T("Upgrade mode", "Modo de ampliação"),
        hover = T("Ring: fill the whole border. Row/column: fill the right column or the bottom row to grow one side.", "Anel: encha a borda inteira. Linha/coluna: encha a coluna da direita ou a linha de baixo para crescer um lado."),
        options = {
            { description = T("Ring", "Anel"), data = "ring" },
            { description = T("Row/column", "Linha/coluna"), data = "rowcol" },
            { description = T("Both", "Os dois"), data = "both" },
        },
        default = "ring",
    },
    {
        name = "max_pages",
        label = T("Max backpack pages", "Máximo de páginas da mochila"),
        hover = T("Pages a backpack can reach, counting the first.", "Páginas que uma mochila alcança, contando a primeira."),
        options = {
            { description = "2", data = 2 }, { description = "3", data = 3 }, { description = "4", data = 4 },
            { description = "5", data = 5 }, { description = "6", data = 6 }, { description = "7", data = 7 },
            { description = "8", data = 8 }, { description = "9", data = 9 }, { description = "10", data = 10 },
        },
        default = 10,
    },
    {
        name = "pack_slow",
        label = T("Backpack slowdown", "Lentidão da mochila"),
        hover = T("Each extra page slows the wearer. Normal: 10% for the first, 4% for each later one (10 pages: 42% slower).", "Cada página extra deixa quem veste mais lento. Normal: 10% na primeira, 4% em cada seguinte (10 páginas: 42% mais lento)."),
        options = {
            { description = T("Off", "Desligado"), data = "off" },
            { description = T("Light", "Leve"), data = "light", hover = T("5%, then 2% per page", "5%, depois 2% por página") },
            { description = T("Normal", "Normal"), data = "normal", hover = T("10%, then 4% per page", "10%, depois 4% por página") },
            { description = T("Heavy", "Pesada"), data = "heavy", hover = T("10%, then 6% per page", "10%, depois 6% por página") },
        },
        default = "normal",
    },
    {
        name = "piggyback_slow",
        label = T("Piggyback slowdown", "Lentidão da piggyback"),
        hover = T("Extra slowdown per page, on top of the Piggyback's own 10%.", "Lentidão extra por página, além dos 10% que a Piggyback já tem."),
        options = {
            { description = T("Off", "Desligado"), data = 0 },
            { description = "1%", data = 0.01 },
            { description = "2%", data = 0.02 },
            { description = "3%", data = 0.03 },
        },
        default = 0.02,
    },
    toggle("wortox_no_hop", T("Wortox: no hops in a heavy pack", "Wortox: sem saltos com mochila pesada"), T("Wortox can wear an upgraded backpack, but can't soul hop (or map hop) in one, and says so when he puts it on. The Krampus Sack is his own and doesn't count.", "O Wortox pode vestir mochila ampliada, mas não dá salto de alma (nem pelo mapa) com ela, e avisa ao vestir. O Saco do Krampus é dele e não conta.")),
    {
        name = "heavy_lines",
        label = T("Heavy backpack lines", "Falas de mochila pesada"),
        hover = T("Characters complain when they put on an upgraded backpack that slows them this much.", "Os personagens reclamam ao vestir uma mochila ampliada que os deixa lentos assim."),
        options = {
            { description = T("Off", "Desligado"), data = 0 },
            { description = T("10% slower", "10% mais lento"), data = 0.10 },
            { description = T("20% slower", "20% mais lento"), data = 0.20 },
            { description = T("30% slower", "30% mais lento"), data = 0.30 },
        },
        default = 0.20,
    },
    toggle("hammer_downgrade", T("Hammer downgrade", "Rebaixar com martelo"), T("A container holding only a hammer loses its last upgrade when closed (backpacks: unequipped). Costs 5 hammer uses.", "Um container só com um martelo perde o último upgrade ao fechar (mochilas: ao desequipar). Gasta 5 usos do martelo.")),
    percents("refund_staff", T("Staff refund", "Reembolso do cajado"), T("Share of the first upgrade's materials the Deconstruction Staff returns. Each later upgrade returns a bit less, down to half.", "Parte dos materiais do primeiro upgrade que o Cajado de Desconstrução devolve. Cada upgrade seguinte devolve um pouco menos, até a metade."), { 0, 25, 50, 60, 80, 100 }, 80),
    percents("refund_hammer", T("Hammer refund", "Reembolso do martelo"), T("Same, for hammering or blowing up the container.", "O mesmo, para martelar ou explodir o container."), { 0, 25, 50, 75, 100 }, 50),
    percents("refund_fire", T("Fire refund", "Reembolso do fogo"), T("Same, when the container burns.", "O mesmo, quando o container queima."), { 0, 10, 20, 30, 50 }, 20),
    {
        name = "raw",
        label = T("Raw return", "Devolver ingredientes crus"),
        hover = T("Lost boards, rope, cut stone and doodads come back partly as their own ingredients.", "Tábuas, cordas, pedras cortadas e doodads perdidos voltam em parte como seus ingredientes."),
        options = {
            { description = T("Off", "Desligado"), data = "off" },
            { description = T("Normal", "Normal"), data = "normal", hover = T("Staff and hammer 25%, fire 10%", "Cajado e martelo 25%, fogo 10%") },
            { description = T("High", "Alto"), data = "high", hover = T("Staff and hammer 50%, fire 20%", "Cajado e martelo 50%, fogo 20%") },
        },
        default = "normal",
    },
    percents("smolder", T("Smoldering refund", "Reembolso em brasa"), T("Chance each stack returned by fire starts smoldering.", "Chance de cada pilha devolvida pelo fogo já sair em brasa."), { 0, 10, 30, 50 }, 30),
    toggle("krampus_staff", T("Krampus Sack staff", "Cajado no Saco do Krampus"), T("The Deconstruction Staff can take the extra pages off a Krampus Sack on the ground. The sack stays.", "O Cajado de Desconstrução tira as páginas extras de um Saco do Krampus no chão. O saco fica.")),
    percents("krampus_factor", T("Krampus Sack refund factor", "Fator de reembolso do Saco do Krampus"), T("Multiplies the staff refund for Krampus Sack pages.", "Multiplica o reembolso do cajado nas páginas do Saco do Krampus."), { 25, 50, 75, 100 }, 50),
}
