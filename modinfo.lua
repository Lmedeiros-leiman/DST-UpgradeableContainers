local pt = locale == "pt" or locale == "br"
local function T(en, ptbr)
    return pt and ptbr or en
end

name = "Frytura's Expandable Containers"
description = T(
    "Grow chests and backpacks by filling them with materials.\n\n"
        .. "Chests: material in every border slot, close the lid, and the grid grows by a ring (3x3 to 5x5 and on). "
        .. "Backpacks: fill every slot with the material and unequip to add a page; every page weighs you down.\n"
        .. "A lone hammer inside undoes the last upgrade. Staff, hammer and fire return part of the materials.\n\n"
        .. "Inspired by \"Upgradeable Chest\", a great mod that gets overpowered in places. This is Frytura's take on keeping it interesting. "
        .. "Every balance rule has an option to turn it off or relax it.",
    "Amplie baús e mochilas enchendo-os de materiais.\n\n"
        .. "Baús: material em cada slot da borda, feche a tampa e a grade cresce um anel (3x3 vira 5x5 e assim por diante). "
        .. "Mochilas: encha todos os slots com o material e desequipe para ganhar uma página; cada página pesa.\n"
        .. "Um martelo sozinho dentro desfaz o último upgrade. Cajado, martelo e fogo devolvem parte dos materiais.\n\n"
        .. "Inspirado no \"Upgradeable Chest\", um ótimo mod que fica forte demais em alguns pontos. Esta é a visão do Frytura para mantê-lo interessante. "
        .. "Toda regra de balanço tem uma opção para desligar ou afrouxar."
)
author = "Frytura"
version = "0.2.0"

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
    toggle("saltbox", T("Upgrade Salt Box", "Ampliar Caixa de Sal"), T("Salt crystals in every border slot (2 in each, unless changed below), a blue gem in the center.", "Cristais de sal na borda (2 em cada slot, se não mudar abaixo), gema azul no centro.")),
    toggle("fish_box", T("Upgrade Tin Fishbin", "Ampliar Peixeira"), T("Rope in every border slot.", "Corda em cada slot da borda.")),
    toggle("packs", T("Upgrade backpacks", "Ampliar mochilas"), T("Fill every slot with the material and unequip: rope, electrical doodads, nitre, pig skin.", "Encha todos os slots com o material e desequipe: corda, doodad elétrico, salitre, pele de porco.")),
    toggle("other_mods", T("Containers registered by other mods", "Containers registrados por outros mods"), T("Allow upgrades for containers declared in UPGRADEABLECONTAINERS_DEFS.", "Permite ampliar containers declarados em UPGRADEABLECONTAINERS_DEFS.")),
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
        name = "pack_fill",
        label = T("Backpack upgrade cost", "Custo de ampliar a mochila"),
        hover = T("Slots that must hold the material to add a page.", "Slots que precisam ter o material para ganhar uma página."),
        options = {
            { description = T("Every slot", "Todos os slots"), data = "all", hover = T("Every slot of every page: each new page costs more than the last.", "Todos os slots de todas as páginas: cada página nova custa mais que a anterior.") },
            { description = T("First page", "Primeira página"), data = "first", hover = T("Only the first page: every page costs the same.", "Só a primeira página: toda página custa o mesmo.") },
        },
        default = "all",
    },
    {
        name = "pack_cap",
        label = T("Backpack slot cap", "Limite de slots da mochila"),
        hover = T("Most slots a backpack can reach with pages. The Krampus Sack may pass it with its last page.", "Máximo de slots que uma mochila alcança com páginas. O Saco do Krampus pode passar com a última página."),
        options = {
            { description = "32", data = 32 },
            { description = "48", data = 48, hover = T("Backpack 6 pages, Spicepack 8, Piggyback 4, Krampus Sack 4 (56)", "Mochila 6 páginas, Spicepack 8, Piggyback 4, Saco do Krampus 4 (56)") },
            { description = "64", data = 64 },
            { description = T("Max (110)", "Máximo (110)"), data = 110, hover = T("As many pages as fit in 110 slots. Unbalanced: pair it with a light or no slowdown at your own risk.", "Quantas páginas couberem em 110 slots. Desbalanceado: combine com lentidão leve ou desligada por sua conta e risco.") },
        },
        default = 48,
    },
    {
        name = "pack_slow",
        label = T("Backpack slowdown", "Lentidão da mochila"),
        hover = T("Each extra page slows the wearer; the first pages cost the most. Normal, at 48 slots: Backpack 0.60, Piggyback 0.72, Krampus Sack 0.67.", "Cada página extra deixa quem veste mais lento; as primeiras pesam mais. Normal, com 48 slots: Mochila 0,60, Piggyback 0,72, Saco do Krampus 0,67."),
        options = {
            { description = T("Off", "Desligado"), data = "off" },
            { description = T("Light", "Leve"), data = "light", hover = T("Half the normal weight", "Metade do peso normal") },
            { description = T("Normal", "Normal"), data = "normal" },
            { description = T("Heavy", "Pesada"), data = "heavy", hover = T("30% more than normal", "30% a mais que o normal") },
        },
        default = "normal",
    },
    {
        name = "mount_weight",
        label = T("Weight while riding or mighty", "Peso montado ou forte"),
        hover = T("Riding and mighty Wolfgang ignore slow gear in vanilla. Share of the page weight they still carry.", "Montado e Wolfgang forte ignoram equipamento lento no vanilla. Parte do peso das páginas que eles ainda sentem."),
        options = {
            { description = T("None", "Nada"), data = 0 },
            { description = T("Half", "Metade"), data = 0.5 },
            { description = T("All", "Tudo"), data = 1 },
        },
        default = 0.5,
    },
    toggle("wimpy_wolfgang", T("Wimpy Wolfgang carries more", "Wolfgang fraco sente mais"), T("Wimpy Wolfgang feels 25% more of the page weight.", "O Wolfgang fraco sente 25% a mais do peso das páginas.")),
    toggle("insulated_first_page", T("Insulated Pack: page 1 is cold", "Insulated Pack: só a página 1 gela"), T("Only the Insulated Pack's first page keeps food fresh (shown in blue); extra pages are plain storage.", "Só a primeira página da Insulated Pack conserva comida (em azul); as páginas extras são espaço comum.")),
    toggle("kit_exclusive", T("Elastispacer or rings", "Elastispacer ou anéis"), T("A chest takes either the Elastispacer or ring upgrades, not both.", "Um baú aceita o Elastispacer ou anéis, não os dois.")),
    toggle("salt_two_per_slot", T("Salt Box: 2 salt per slot", "Caixa de Sal: 2 sais por slot"), T("Each border slot of a Salt Box needs 2 salt crystals.", "Cada slot da borda da Caixa de Sal pede 2 cristais de sal.")),
    toggle("scale_in_center", T("Scaled Chest: scale in the center", "Baú Escamoso: escama no centro"), T("Each Scaled Chest ring also needs a dragon scale in the center slot.", "Cada anel do Baú Escamoso também pede uma escama no slot do centro.")),
    toggle("hints", T("Show upgrade materials", "Mostrar materiais de ampliação"), T("Empty slots show a faded picture of the material the next upgrade needs. Not on chests with the Elastispacer.", "Slots vazios mostram uma imagem apagada do material que o próximo upgrade pede. Não em baús com o Elastispacer.")),
    toggle("effects", T("Upgrade effects", "Efeitos de ampliação"), T("Each container shows its own animation when an upgrade works: a chest rattles, a Piggyback swells up, and so on. Undoing one with the hammer looks different.", "Cada recipiente tem sua animação quando o upgrade funciona: o baú chacoalha, o Piggyback incha e assim por diante. Desfazer com o martelo tem outro visual.")),
    toggle("wortox_no_hop", T("Wortox: heavy packs shorten hops", "Wortox: mochila pesada encurta saltos"), T("In an upgraded backpack, Wortox's soul hops reach as far as the pack lets him walk (a pack at 0.76 speed: 76% of the range; map hops cost souls to match). Past 1.5x the weight (speed under 0.67) he can't hop at all, and says so when he puts it on. The Krampus Sack is his own and doesn't count.", "Com mochila ampliada, o salto de alma do Wortox alcança o quanto a mochila o deixa andar (mochila a 0,76 de velocidade: 76% do alcance; salto pelo mapa gasta almas na mesma proporção). Passando de 1,5x o peso (velocidade abaixo de 0,67) ele não salta, e avisa ao vestir. O Saco do Krampus é dele e não conta.")),
    toggle("wortox_explore", T("Wortox: exploring eases heavy hops", "Wortox: explorar alivia saltos pesados"), T("A heavy pack shortens Wortox's hops more at first (the weight counts 1.5x), and less the more of the map he explores, fast at first, down to a tenth of it with the whole map (a pack at 0.76: 68% of the range unexplored, 88% at half the map, 97% at all of it). The no-hop cut past 1.5x stays. No skill needed. Off: the range just follows the pack's speed.", "A mochila pesada encurta mais o salto do Wortox no começo (o peso conta 1,5x) e menos quanto mais ele explora o mapa, rápido no início, até um décimo com o mapa todo (mochila a 0,76: 68% do alcance sem explorar, 88% com metade do mapa, 97% com tudo). O corte acima de 1,5x continua. Não precisa de habilidade. Desligada: o alcance só segue a velocidade da mochila.")),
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
    percents("refund_staff", T("Staff refund", "Reembolso do cajado"), T("Share of the first upgrade's materials the Deconstruction Staff returns. Each earlier ring or page cuts that by 15% more, down to 40% of it (a column or row counts a quarter), unless \"Later upgrades return less\" is off.", "Parte dos materiais do primeiro upgrade que o Cajado de Desconstrução devolve. Cada anel ou página anterior corta mais 15% disso, até 40% dele (coluna ou linha conta um quarto), a menos que \"Upgrades seguintes devolvem menos\" esteja desligado."), { 0, 25, 50, 60, 80, 100 }, 80),
    percents("refund_hammer", T("Hammer refund", "Reembolso do martelo"), T("Same, for hammering or blowing up the container.", "O mesmo, para martelar ou explodir o container."), { 0, 25, 50, 75, 100 }, 50),
    percents("refund_fire", T("Fire refund", "Reembolso do fogo"), T("Same, when the container burns.", "O mesmo, quando o container queima."), { 0, 10, 20, 30, 50 }, 20),
    toggle("refund_decay", T("Later upgrades return less", "Upgrades seguintes devolvem menos"), T("On: each earlier ring or page cuts the refund by 15% more, down to 40%. Off: every upgrade returns the full rate.", "Ligado: cada anel ou página anterior corta o reembolso em mais 15%, até 40%. Desligado: todo upgrade devolve a taxa cheia.")),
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
    percents("smolder", T("Smoldering refund", "Reembolso em brasa"), T("Chance each stack returned by fire starts smoldering.", "Chance de cada pilha devolvida pelo fogo já sair em brasa."), { 0, 10, 30, 50 }, 0),
    toggle("krampus_staff", T("Krampus Sack staff", "Cajado no Saco do Krampus"), T("The Deconstruction Staff can take the extra pages off a Krampus Sack on the ground. The sack stays.", "O Cajado de Desconstrução tira as páginas extras de um Saco do Krampus no chão. O saco fica.")),
    percents("krampus_factor", T("Krampus Sack refund factor", "Fator de reembolso do Saco do Krampus"), T("Multiplies the staff refund for Krampus Sack pages.", "Multiplica o reembolso do cajado nas páginas do Saco do Krampus."), { 25, 50, 75, 100 }, 50),
}
