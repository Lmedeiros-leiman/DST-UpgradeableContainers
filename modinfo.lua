local pt = locale == "pt" or locale == "br"
local function T(en, ptbr)
    return pt and ptbr or en
end

name = "Frytura's Expandable Containers"
description = "Fill chests and backpacks with materials to make them bigger while they take up the same space.\n\n"
    .. "Put the material shown in each slot, then close the chest or drop the backpack. "
    .. "Backpacks slow you down as they get bigger. Every container has its own upgrade effect.\n\n"
    .. "To undo an upgrade, hit the chest or the dropped backpack with a hammer.\n\n"
    .. "Every balancing detail is configurable."
author = "Frytura"
version = "0.2.1"

api_version = 10
icon_atlas = "modicon.xml"
icon = "modicon.tex"
dst_compatible = true
dont_starve_compatible = false
reign_of_giants_compatible = false

-- Clients build the same container sizes and draw the page buttons.
all_clients_require_mod = true
client_only_mod = false

server_filter_tags = { "storage", "chest", "backpack" }

-- The options screen is one flat list, 11 rows tall. An option whose only choice
-- has no text shows as a section title. Room for text there: label 300 px, hover
-- two lines, a choice's own hover one line (about 30, 130 and 80 letters).
local function section(name, label)
    return { name = name, label = label, options = { { description = "", data = "" } }, default = "" }
end

local function choice(label, options, default, name, hover)
    return { name = name, label = label, hover = hover, options = options, default = default }
end

local function toggle(name, label, hover, off, on)
    return choice(label, {
        { description = T("On", "Ligado"), data = true, hover = on },
        { description = T("Off", "Desligado"), data = false, hover = off },
    }, true, name, hover)
end

local function percents(name, label, hover, values, default, zero)
    local options = {}
    for i = 1, #values do -- modinfo runs without ipairs/pairs
        options[i] = { description = values[i] .. "%", data = values[i] / 100, hover = values[i] == 0 and zero or nil }
    end
    return choice(label, options, default / 100, name, hover)
end

local KEEPS = T("Ones already expanded keep their size.", "Os já ampliados mantêm o tamanho.")
local RAW_STAYS = T("Raw ingredients still come back, unless you turn that off below.", "Ingredientes ainda voltam, se não desligar isso abaixo.")

configuration_options = {
    section("title_chests", T("Chests", "Baús")),
    toggle("chest", T("Chest", "Baú"),
        T("Boards in every border slot, then close the lid.", "Tábuas em todos os slots da borda, depois feche a tampa."), KEEPS),
    choice(T("Scaled Chest", "Baú de escamas"), {
        { description = T("Boards + scale", "Tábuas + escama"), data = true, hover = T("Boards, plus a dragon scale in the center slot.", "Tábuas, mais uma escama no slot do centro.") },
        { description = T("Boards only", "Só tábuas"), data = "boards" },
        { description = T("Off", "Desligado"), data = false, hover = KEEPS },
    }, true, "dragonflychest",
        T("Boards in every border slot, then close the lid. The scale is a Dragonfly drop, so upgrades cost more.", "Tábuas em todos os slots da borda, depois feche a tampa. A escama vem da Libélula, então ampliar custa mais.")),
    toggle("icebox", T("Ice Box", "Geladeira"),
        T("Gears along the top row, a blue gem in the center, cut stone in the other border slots.", "Engrenagens na linha de cima, pedra preciosa azul no centro, pedra cortada no resto da borda."), KEEPS),
    choice(T("Salt Box", "Caixa de Sal"), {
        { description = T("1 salt, then 2", "1 sal, depois 2"), data = true, hover = T("1 per border slot for 5x5, 2 per slot for each size after that.", "1 por slot da borda para 5x5, 2 por slot em cada tamanho depois disso.") },
        { description = T("Always 1 salt", "Sempre 1 sal"), data = "one", hover = T("1 per border slot at every size.", "1 por slot da borda em todos os tamanhos.") },
        { description = T("Off", "Desligado"), data = false, hover = KEEPS },
    }, true, "saltbox",
        T("Salt crystals in every border slot and a blue gem in the center.", "Cristais de sal em todos os slots da borda e uma pedra preciosa azul no centro.")),
    toggle("fish_box", T("Tin Fishin' Bin", "Lata para Peixes"),
        T("Rope in every border slot, then close the lid.", "Corda em todos os slots da borda, depois feche a tampa."), KEEPS),
    choice(T("Largest chest size", "Tamanho máximo do baú"), {
        { description = "5x5", data = 2, hover = T("Scaled Chest 5x6, Tin Fishin' Bin 7x6", "Baú de escamas 5x6, Lata para Peixes 7x6") },
        { description = "7x7", data = 4, hover = T("Scaled Chest 7x8, Tin Fishin' Bin 9x8", "Baú de escamas 7x8, Lata para Peixes 9x8") },
        { description = "9x9", data = 6, hover = T("Scaled Chest 9x10, Tin Fishin' Bin 11x10", "Baú de escamas 9x10, Lata para Peixes 11x10") },
    }, 6, "max_size",
        T("Chests already bigger than this stay as they are.", "Baús que já passaram disso ficam como estão.")),
    choice(T("How chests grow", "Como os baús crescem"), {
        { description = T("Full border", "Borda inteira"), data = "ring", hover = T("Fill the whole border: the chest grows on every side.", "Encha a borda inteira: o baú cresce em todos os lados.") },
        { description = T("Row or column", "Linha ou coluna"), data = "rowcol", hover = T("Fill the right column or the bottom row: it grows on that side.", "Encha a coluna da direita ou a linha de baixo: cresce naquele lado.") },
        { description = T("Both", "Os dois"), data = "both", hover = T("Players choose which slots to fill.", "O jogador escolhe quais slots encher.") },
    }, "ring", "mode",
        T("Which slots to fill. A row or column is smaller and cheaper. The materials above are for the full border.", "Quais slots encher. Linha ou coluna cresce menos e custa menos. Os materiais acima são os da borda inteira.")),
    choice(T("Elastispacer + upgrades", "Elastispaçador + ampliação"), {
        { description = T("Not together", "Não juntos"), data = true, hover = T("Each chest takes one or the other.", "Cada baú aceita um ou outro.") },
        { description = T("Allowed", "Permitido"), data = false, hover = T("A 9x9 chest can hold endless stacks.", "Um baú 9x9 pode ter pilhas infinitas.") },
    }, true, "kit_exclusive",
        T("The Elastispacer gives a chest endless stacks. Can the same chest also be made bigger?", "O Elastispaçador dá pilhas infinitas ao baú. O mesmo baú também pode ser ampliado?")),

    section("title_packs", T("Backpacks", "Mochilas")),
    choice(T("Expand backpacks", "Ampliar mochilas"), {
        { description = T("Fill all pages", "Encher todas"), data = true, hover = T("Fill every page: each new page costs more than the last.", "Encha todas as páginas: cada página nova custa mais que a anterior.") },
        { description = T("Fill first page", "Encher a 1ª"), data = "first", hover = T("Fill only the first page: every page costs the same.", "Encha só a primeira página: toda página custa o mesmo.") },
        { description = T("Off", "Desligado"), data = false, hover = T("Ones already expanded keep their size.", "As já ampliadas mantêm o tamanho.") },
    }, true, "packs",
        T("Fill the slots with rope (some packs take doodads, nitre or pig skin), then take the backpack off: it gains a page.", "Encha os slots de corda (algumas pedem treco elétrico, salitre ou pele de porco) e tire a mochila: ela ganha uma página.")),
    choice(T("Backpack slot limit", "Limite de slots da mochila"), {
        { description = "32", data = 32, hover = T("Pages: Backpack 4, Chef Pouch 5, Piggyback 2, Krampus 3 (42 slots)", "Páginas: Mochila 4, Mestre-cuca 5, Porco 2, Krampus 3 (42 slots)") },
        { description = "48", data = 48, hover = T("Pages: Backpack 6, Chef Pouch 8, Piggyback 4, Krampus 4 (56 slots)", "Páginas: Mochila 6, Mestre-cuca 8, Porco 4, Krampus 4 (56 slots)") },
        { description = "64", data = 64, hover = T("Pages: Backpack 8, Chef Pouch 10, Piggyback 5, Krampus 5 (70 slots)", "Páginas: Mochila 8, Mestre-cuca 10, Porco 5, Krampus 5 (70 slots)") },
        { description = T("Max", "Máximo"), data = 110, hover = T("Pages: Backpack 13, Chef Pouch 18, Piggyback 9, Krampus 7 (98 slots)", "Páginas: Mochila 13, Mestre-cuca 18, Porco 9, Krampus 7 (98 slots)") },
    }, 48, "pack_cap",
        T("A backpack stops gaining pages at this many slots. The Krampus Sack may go a little over.", "A mochila para de ganhar páginas neste número de slots. A do Krampus pode passar um pouco.")),
    choice(T("Backpack slowdown", "Lentidão da mochila"), {
        { description = T("Off", "Desligado"), data = "off" },
        { description = T("Light", "Leve"), data = "light", hover = T("A Backpack with 6 pages walks at 80% speed.", "Mochila com 6 páginas: 80% da velocidade.") },
        { description = T("Normal", "Normal"), data = "normal", hover = T("A Backpack with 6 pages walks at 60% speed.", "Mochila com 6 páginas: 60% da velocidade.") },
        { description = T("Heavy", "Pesada"), data = "heavy", hover = T("A Backpack with 6 pages walks at 48% speed.", "Mochila com 6 páginas: 48% da velocidade.") },
    }, "normal", "pack_slow",
        T("Each extra page slows the wearer. Past 48 slots the weight grows faster and faster, until you can barely walk.", "Cada página extra atrasa quem veste. Acima de 48 slots, o peso cresce cada vez mais rápido, até quase não dar para andar.")),
    toggle("craters", T("Heavy packs crack the ground", "Mochila pesada racha o chão"),
        T("Walk with a backpack that cuts your speed to about half and Antlion craters open under you. They harm nothing.", "Ande com uma mochila que corta sua velocidade para perto da metade e crateras do Antlion se abrem. Não causam dano.")),
    choice(T("Insulated Pack: cold pages", "Mochila térmica: frio"), {
        { description = T("First page", "Só a primeira"), data = true, hover = T("The cold slots are blue; the other pages are plain storage.", "Os slots frios ficam azuis; as outras páginas são espaço comum.") },
        { description = T("All pages", "Todas"), data = false },
    }, true, "insulated_first_page",
        T("Which pages keep food fresh for longer.", "Quais páginas conservam a comida por mais tempo.")),

    section("title_slow", T("Who the slowdown affects", "Quem sente a lentidão")),
    choice(T("Riders, mighty Wolfgang", "Montados, Wolfgang forte"), {
        { description = T("None", "Nada"), data = 0 },
        { description = T("Half", "Metade"), data = 0.5, hover = T("More the heavier the pack. Past about 90 slots a mount won't budge.", "Mais, quanto mais pesada a mochila. Acima de uns 90 slots a montaria empaca.") },
        { description = T("All", "Tudo"), data = 1 },
    }, 0.5, "mount_weight",
        T("Slow gear normally doesn't affect them. How much of the backpack slowdown they feel.", "Normalmente, equipamento lento não os afeta. Quanto da lentidão da mochila eles sentem.")),
    toggle("wimpy_wolfgang", T("Wimpy Wolfgang is slower", "Wolfgang fraco mais lento"),
        T("Backpack pages slow wimpy Wolfgang a bit more: 54% speed instead of 60% with a 6-page Backpack.", "As páginas atrasam mais o Wolfgang fraco: 54% da velocidade em vez de 60% com a Mochila de 6 páginas.")),
    choice(T("Wortox: shorter soul hops", "Wortox: saltos mais curtos"), {
        { description = T("Weight + map", "Peso + mapa"), data = "explore", hover = T("Shorter on an unexplored map, almost normal once it is all explored.", "Mais curto no mapa inexplorado, quase normal com tudo explorado.") },
        { description = T("Weight only", "Só o peso"), data = "weight", hover = T("Hops shrink as much as the extra pages slow him.", "O salto encurta tanto quanto as páginas extras o atrasam.") },
        { description = T("Off", "Desligado"), data = "off" },
    }, "explore", "wortox_hops",
        T("Expanded backpacks shorten his soul hops. If one slows him by over a third, he can't hop. The Krampus Sack doesn't count.", "Mochila ampliada encurta o salto de alma. Se atrasar mais de um terço, ele não salta. A do Krampus não conta.")),
    choice(T("Characters complain", "Personagens reclamam"), {
        { description = T("Off", "Desligado"), data = 0, hover = T("Wortox still says when a backpack stops his hops.", "O Wortox ainda avisa quando a mochila impede o salto.") },
        { description = T("10% slower", "10% mais lento"), data = 0.10 },
        { description = T("20% slower", "20% mais lento"), data = 0.20 },
        { description = T("30% slower", "30% mais lento"), data = 0.30 },
    }, 0.20, "heavy_lines",
        T("They say a line when they put on an expanded backpack that slows walking at least this much.", "Eles soltam uma fala ao vestir uma mochila ampliada que atrasa o andar pelo menos isto.")),

    section("title_back", T("Getting materials back", "Materiais de volta")),
    toggle("hammer_downgrade", T("Undo with a hammer", "Desfazer com martelo"),
        T("Hammering a chest, or a backpack on the ground, takes off one upgrade at a time.", "Martelar um baú, ou uma mochila no chão, tira uma ampliação por vez."),
        T("Hammering breaks the whole chest and does nothing to backpacks.", "Martelar quebra o baú inteiro e não faz nada com mochilas."),
        T("A chest with no upgrades left breaks as usual.", "Um baú sem ampliações quebra normalmente.")),
    percents("refund_staff", T("Deconstruction Staff returns", "Cajado devolve"),
        T("Share of the first upgrade's materials you get back when you use the Deconstruction Staff.", "Parte dos materiais da primeira ampliação que volta ao usar o Cajado da desconstrução."), { 0, 25, 50, 60, 80, 100 }, 80, RAW_STAYS),
    percents("refund_hammer", T("Hammer returns", "Martelo devolve"),
        T("Share you get back when you hammer an upgrade off, or when a monster or explosion breaks the chest.", "Parte que volta ao tirar uma ampliação com o martelo, ou quando um monstro ou explosão quebra o baú."), { 0, 25, 50, 75, 100 }, 50, RAW_STAYS),
    percents("refund_fire", T("Fire leaves", "Fogo deixa"),
        T("Share of the first upgrade's materials left on the ground when the container burns.", "Parte dos materiais da primeira ampliação que sobra no chão quando queima."), { 0, 10, 20, 30, 50 }, 20, RAW_STAYS),
    toggle("refund_decay", T("Later upgrades return less", "Seguintes devolvem menos"),
        T("Each later upgrade gives back a smaller share than the one before.", "Cada ampliação seguinte devolve uma parte menor que a anterior."),
        T("Every upgrade gives back the full share.", "Toda ampliação devolve a parte cheia."),
        T("With the staff at 80%: 80, 68, 56, 44, then 32%.", "Com o cajado em 80%: 80, 68, 56, 44, depois 32%.")),
    choice(T("Return raw ingredients", "Devolver ingredientes"), {
        { description = T("Off", "Desligado"), data = "off" },
        { description = T("Normal", "Normal"), data = "normal", hover = T("Staff and hammer 25%, fire 10%", "Cajado e martelo 25%, fogo 10%") },
        { description = T("High", "Alto"), data = "high", hover = T("Staff and hammer 50%, fire 20%", "Cajado e martelo 50%, fogo 20%") },
    }, "normal", "raw",
        T("Part of the boards, rope, cut stone and doodads you lose comes back as logs, grass, rocks and so on.", "Parte das tábuas, cordas, pedras e trecos perdidos volta como toras, grama, rochas e assim por diante.")),
    percents("smolder", T("Fire leftovers smolder", "Sobras do fogo fumegam"),
        T("Chance that each stack that can burn is left smoldering and may burn too.", "Chance de cada pilha inflamável que sobra sair fumegando e poder queimar também."), { 0, 10, 30, 50 }, 0),
    choice(T("Krampus Sack: staff returns", "Krampus: cajado devolve"), {
        { description = T("Off", "Desligado"), data = 0, hover = T("The staff does nothing to a Krampus Sack.", "O cajado não faz nada na Mochila do Krampus.") },
        { description = "25%", data = 0.25 },
        { description = "50%", data = 0.5 },
        { description = "75%", data = 0.75 },
        { description = "100%", data = 1 },
    }, 0.5, "krampus_factor",
        T("The staff takes only the extra pages off a Krampus Sack on the ground. Share of the normal staff return.", "O cajado tira só as páginas extras de uma Mochila do Krampus no chão. Parte da devolução normal do cajado.")),

    section("title_other", T("Visuals and other mods", "Visual e outros mods")),
    toggle("hints", T("Show needed materials", "Mostrar materiais"),
        T("Empty slots show a faded picture of what the next upgrade needs.", "Slots vazios mostram uma imagem apagada do que a próxima ampliação pede.")),
    toggle("effects", T("Upgrade effects", "Efeitos ao ampliar"),
        T("Each container moves and sounds its own way when it is upgraded or undone. Only for show.", "Cada container se mexe e soa do seu jeito ao ser ampliado ou desfeito. Só visual.")),
    toggle("other_mods", T("Containers from other mods", "Containers de outros mods"),
        T("Other mods can make their own chests and backpacks expandable with this one.", "Outros mods podem tornar seus baús e mochilas ampliáveis com este."), KEEPS),
}
