-- Text by language code: modmain looks up a language pack's code
-- (LanguageTranslator.defaultlang), then the game's locale; the alias block at
-- the bottom maps other codes for the same languages; en is the fallback.
-- Translations keep each character's voice as the game's own translation
-- renders it. HEAVY, KIT, WORTOX and MOUNT are spoken by index (talker chatter):
-- every language needs the same keys, and the same number of lines per list.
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
        -- Riding, with a backpack so heavy that the mount stays put.
        MOUNT = {
            "It won't budge with all this on my back.",
            "Too much weight. We're not going anywhere.",
            "I'd get there faster on foot.",
        },
        -- Trying the Elastispacer on a chest that already grew by rings. Same keys as HEAVY.
        KIT = {
            GENERIC = {
                "A chest can grow wider or stretch inside, never both at once.",
                "This chest has already grown. It can't stretch as well.",
                "This chest has already been built bigger. It won't stretch too.",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "It's grown all it can with dignity. I shan't spring it further.",
                "One stretch per chest. I shall call it a law.",
                "Extra boards AND elastic space? Science draws the line somewhere.",
            },
            WILLOW = {
                "Gross, it already grew! Don't make it weird and springy too.",
                "Already big, won't stretch. Bernie, remind me why we don't burn it.",
                "Can't stretch it once it's built bigger. Shame. Let's burn it!",
            },
            WOLFGANG = {
                "Box cannot do two trainings at once. Is big already!",
                "Is already grown box. Stretchy thing bounces off mighty wood.",
                "Is already big box! Even Wolfgang cannot force stretchy piece on.",
            },
            WENDY = {
                "A wider coffin for our clutter. It refuses to stretch any further.",
                "It has already grown. Nothing grows twice, except sorrow.",
                "It has already grown, Abigail. Nothing can stretch it further.",
            },
            WX78 = {
                "WARNING: BOX ALREADY ENLARGED. FLESHLING HOARDING EXCEEDS SPECS",
                "STORAGE UNIT CANNOT RUN TWO EXPANSIONS. PATHETIC DESIGN",
                "STORAGE CAPACITY ALREADY EXTENDED. BUILD ANOTHER BOX, MINIONS",
            },
            WICKERBOTTOM = {
                "Goodness, no. This chest has had its expanded edition already.",
                "Dear me, it's already been extended. One addendum per volume.",
                "It has already grown, dear. Elasticity and carpentry don't mix.",
            },
            WOODIE = {
                "See that, Luce? Extra lumber means that springy gizmo won't take.",
                "Can't stretch widened carpentry like maple taffy, eh? Leave 'er be.",
                "Boards or bouncy, not both. This one's already gone boards, eh?",
            },
            WAXWELL = {
                "Already expanded, and by hand, no less. It will take no more.",
                "The box has grown already. It refuses a second act.",
                "It has already been enlarged. One bargain per chest, I'm afraid.",
            },
            WATHGRITHR = {
                "By Odin, stout boards already swelled it! It scorns thy springs!",
                "The chest has had its glory. It shall take no second boon!",
                "This plunder-chest hath grown mighty! It shall stretch no further!",
            },
            WEBBER = {
                "We couldn't push it on with all eight legs. The box already grew!",
                "Even our stretchiest webs couldn't stretch a chest built this wide!",
                "Aw, it won't fit. This chest already got bigger, like we did!",
            },
            WINONA = {
                "No mountin' a spring rig on a custom-widened box. Bad tolerances.",
                "One stretch per box. That's all the job pays for.",
                "We widened this one already. Spring's got no job here.",
            },
            WARLY = {
                "Like a soufflé, a chest that already expanded cannot be stretched!",
                "Mon dieu, this chest already rose! Stretch dough twice and it tears.",
                "It grew wider already, non? Too much stuffing bursts the pastry!",
            },
            WORTOX = {
                "Hyuyu! It grew by plank and pin, no stretchy prank can wiggle in!",
                "It ate up boards to grow in size, and scorns my bouncy little prize!",
                "It grew, it grew! No room for two. Hyuyu!",
            },
            WORMWOOD = {
                "Already big-big! Bouncy thing won't take root here.",
                "Box friend grew wide already. Bark won't stretch more.",
                "Box friend grown. Spring for little friend.",
            },
            WURT = {
                "Box big as swamp hut already! No room for stretchy bit, florp.",
                "Glurgh, box already growed big! Stretchy thingy won't stick.",
                "Mermfolk make box big first. Spring too late!",
            },
            WALTER = {
                "The handbook says one stretch per chest. Probably.",
                "Whoa, this chest already grew like Wobers! It won't stretch too.",
                "No good, Wobers. This chest already grew. It won't stretch too.",
            },
            WANDA = {
                "Like an overwound watch, a widened chest refuses one more spring!",
                "It grew ages ago, or was it later? Either way, it won't stretch.",
                "In this timeline I already built it bigger. No stretching it now!",
            },
        },
    },
    -- Brazilian Portuguese
    pt = {
        PREV = "Página anterior",
        NEXT = "Próxima página",
        HEAVY = {
            GENERIC = {
                "Não vou chegar rápido a lugar nenhum com isso.",
                "Ufa. Como isso pesa.",
                "Minhas costas não vão me perdoar por isso.",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "A ciência exige sacrifícios. Principalmente da minha coluna, pelo visto.",
                "Nota mental: inventar uma mochila que se carregue sozinha.",
                "Fascinante. Descobri um método confiável para andar devagar.",
            },
            WILLOW = {
                "Ugh, essa mochila pesa uma tonelada. Posso queimar metade?",
                "Se essa mochila pegar fogo, ninguém viu nada.",
                "Tão pesada. Tão lenta. Tão chata. Credo.",
            },
            WOLFGANG = {
                "Wolfgang carrega tudo! Wolfgang só carrega devagar.",
                "Ha! Mochila pesada é treino de graça pra Wolfgang!",
                "Pernas diz não. Wolfgang diz sim!",
            },
            WENDY = {
                "Carrego o peso do mundo. E também um monte de pedras.",
                "Cada passo é uma pequena marcha fúnebre.",
                "Este saco me arrasta para a terra. A terra é paciente.",
            },
            WX78 = {
                "VELOCIDADE REDUZIDA A NÍVEIS DE SACO DE CARNE. QUE HUMILHANTE",
                "REDIRECIONANDO TODA A ENERGIA PARA OS ATUADORES DAS PERNAS. NÃO É SUFICIENTE",
                "AVISO: CARGA EXCEDE AS ESPECIFICAÇÕES DO CHASSI. LOCOMOÇÃO DEGRADADA",
            },
            WICKERBOTTOM = {
                "Pobre de mim. Sobrecarreguei isto mais do que uma estante envergada.",
                "Céus, enchi isto como uma seção de referência inteira.",
                "Massa vezes gravidade, meu caro. Nem uma bibliotecária está isenta.",
            },
            WOODIE = {
                "Devagar e sempre, hã? Que nem seiva em janeiro.",
                "Mais pesada que tora de bétula encharcada. Vai com calma, Lucy.",
                "Ainda bem que sou forte que nem um alce. Mais ou menos. Algumas noites.",
            },
            WAXWELL = {
                "Já reinei sobre este mundo inteiro. Agora carrego a bagagem dele.",
                "Minha coluna nunca fez parte do pacto que firmei.",
                "Decerto um dos meus fantoches poderia carregar isto. Decerto.",
            },
            WATHGRITHR = {
                "Este fardo dará um belo verso em minha saga. Hff!",
                "Até as Valquírias gemeriam sob esta carga!",
                "Uma donzela guerreira carrega seu saque, por mais que pese!",
            },
            WEBBER = {
                "Nossas pernas estão ficando cansadas. Todas as oito!",
                "A mamãe nunca fez a gente levar TUDO isso pra escola!",
                "Tudo bem, hoje a gente pode fingir que é uma tartaruga!",
            },
            WINONA = {
                "Sobrecarregada e mal paga. Que nem nos tempos da fábrica.",
                "Mais pesada que um caixote de rebites. Nada que eu não aguente.",
                "Alguém tem que bancar a mula de carga. Que seja eu, então.",
            },
            WARLY = {
                "Minhas costas estão dobrando feito um crepe!",
                "Mon dieu, isso pesa tanto quanto minha panela de barro!",
                "Ingredientes demais na panela estragam o prato, non?",
            },
            WORTOX = {
                "Casco arrastando, rabo caindo, mas que butim mais lindo!",
                "Que peso, que peso, este saco recheado! Ao menos meu salto não foi cancelado.",
                "Todos os mimos do Krampus, nenhum dos músculos. Ufa, meus cascos!",
            },
            WORMWOOD = {
                "Amiga Mochila comeu demais. Agora devagar",
                "Raízes querem ficar paradas. Mochila cheia demais",
                "Andando devagar, igual brotinho de novo",
            },
            WURT = {
                "Soldado do povo-peixe devia carregar isso. Eu não! Flort!",
                "Perninhas de girino... não feitas pra carregar isso, florp...",
                "Pés devagar igual presos na lama, mas sem lama! Não é justo!",
            },
            WALTER = {
                "O guia manda levar pouca coisa. Eu, hã, devo ter pulado esse capítulo.",
                "Ei, Woby, quer trocar? Você leva isso e eu levo você. Heh.",
                "Tem medalha pra quem carrega tudo de uma vez? Devia ter. Heh.",
            },
            WANDA = {
                "Da próxima vez levo menos coisa. Ou da última. O que vier primeiro.",
                "Ai, que amolação! Não tenho tempo pra me arrastar com tudo isso!",
                "Minhas costas envelhecem mais rápido que eu. E olha que isso é difícil.",
            },
        },
        KIT = {
            GENERIC = {
                "Um baú pode ficar mais largo ou esticar por dentro, nunca os dois.",
                "Este baú já cresceu. Não dá para esticar também.",
                "Este baú já foi ampliado. Não vai esticar também.",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "Cresceu o quanto podia com dignidade. Não vou lhe impor molas.",
                "Uma esticada por baú. Vou chamar isso de lei.",
                "Tábuas extras E espaço elástico? A ciência tem seus limites.",
            },
            WILLOW = {
                "Credo, ele já cresceu! Não vai ficar esquisito e cheio de mola também.",
                "Já tá grande, não estica. Bernie, me lembra por que a gente não queima ele.",
                "Não dá pra esticar depois de ampliado. Que pena. Vamos queimar!",
            },
            WOLFGANG = {
                "Caixa não pode fazer dois treinos ao mesmo tempo. Já é grande!",
                "É caixa já crescida. Coisa esticante quica na madeira poderosa.",
                "Já é caixa grande! Nem Wolfgang consegue forçar peça esticante.",
            },
            WENDY = {
                "Um caixão mais largo para nossa tralha. Recusa-se a esticar mais.",
                "Já cresceu. Nada cresce duas vezes, exceto a tristeza.",
                "Já cresceu, Abigail. Nada pode esticá-lo mais.",
            },
            WX78 = {
                "AVISO: CAIXA JÁ AMPLIADA. ACÚMULO DOS SACOS DE CARNE EXCEDE AS ESPECIFICAÇÕES",
                "UNIDADE DE ARMAZENAMENTO NÃO EXECUTA DUAS EXPANSÕES. PROJETO PATÉTICO",
                "CAPACIDADE DE ARMAZENAMENTO JÁ ESTENDIDA. CONSTRUAM OUTRA CAIXA, LACAIOS",
            },
            WICKERBOTTOM = {
                "Céus, não. Este baú já teve sua edição ampliada.",
                "Pobre de mim, já foi ampliado. Um adendo por volume.",
                "Ele já cresceu, meu caro. Elasticidade e carpintaria não se misturam.",
            },
            WOODIE = {
                "Tá vendo, Lucy? Madeira a mais e essa geringonça de mola não pega.",
                "Marcenaria alargada não estica que nem puxa-puxa de bordo, hã? Deixa quieto.",
                "Tábua ou mola, os dois não dá. Esse aqui já foi de tábua, hã?",
            },
            WAXWELL = {
                "Já ampliado, e à mão, ainda por cima. Não aceitará mais nada.",
                "A caixa já cresceu. Recusa-se a um segundo ato.",
                "Já foi ampliado. Um pacto por baú, receio.",
            },
            WATHGRITHR = {
                "Por Odin, tábuas robustas já o alargaram! Ele desdenha de tuas molas!",
                "O baú já teve sua glória. Não aceitará segunda dádiva!",
                "Este baú de saques já se fez poderoso! Não se esticará mais!",
            },
            WEBBER = {
                "Nem com as oito pernas a gente conseguiu encaixar. O baú já cresceu!",
                "Nem nossas teias mais elásticas esticam um baú tão largo!",
                "Ah, não cabe. Esse baú já ficou maior, que nem a gente!",
            },
            WINONA = {
                "Não dá pra montar mola em caixa alargada sob medida. Tolerância ruim.",
                "Uma esticada por caixa. É só isso que o serviço paga.",
                "Essa aqui a gente já alargou. A mola não tem serviço aqui.",
            },
            WARLY = {
                "Como um soufflé, um baú que já cresceu não pode ser esticado!",
                "Mon dieu, este baú já cresceu! Massa esticada duas vezes rasga.",
                "Ele já ficou mais largo, non? Recheio demais estoura a massa!",
            },
            WORTOX = {
                "Huehue! Com tábua e prego ele cresceu, e pro truque da mola espaço não deu!",
                "Comeu tábuas pra ficar grandão, e despreza minha molinha de estimação!",
                "Cresceu, cresceu! Pra dois não deu. Huehue!",
            },
            WORMWOOD = {
                "Já grandão! Coisa que pula não cria raiz aqui.",
                "Amiga Caixa já cresceu pros lados. Casca não estica mais.",
                "Amiga Caixa cresceu. Mola pra amiga pequena.",
            },
            WURT = {
                "Caixa já grande igual cabana do pântano! Sem lugar pra coisa que estica, florp.",
                "Glurgh, caixa já cresceu grandona! Coisinha que estica não gruda.",
                "Povo-peixe fez caixa grande primeiro. Mola tarde demais!",
            },
            WALTER = {
                "O guia diz que é uma esticada por baú. Provavelmente.",
                "Uau, esse baú já cresceu que nem a Woby! Não vai esticar também.",
                "Não deu, Woby. Esse baú já cresceu. Não vai esticar também.",
            },
            WANDA = {
                "Como relógio com corda demais, um baú alargado recusa mais uma mola!",
                "Ele cresceu faz tempo, ou será que foi depois? Tanto faz, não estica.",
                "Nesta linha do tempo eu já o ampliei. Agora não dá mais pra esticar!",
            },
        },
        WORTOX = {
            "Diabrete de mochila? Com esse trambolho, meu salto vacila!",
            "Saco de mortal, pesado pra saltar? Que fiasco de amargar!",
            "Meus saltos se prenderam na bagagem! Alguém leve um pouco nessa viagem!",
        },
        MOUNT = {
            "Com tudo isso nas minhas costas, daqui ninguém sai.",
            "É peso demais. Não vamos a lugar nenhum.",
            "A pé eu chegaria mais rápido.",
        },
    },
    -- Spanish
    es = {
        PREV = "Página anterior",
        NEXT = "Página siguiente",
        HEAVY = {
            GENERIC = {
                "Con esto encima no llegaré rápido a ninguna parte.",
                "Uf. Cómo pesa esto.",
                "Mi espalda no me lo va a perdonar.",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "La ciencia exige sacrificios. Sobre todo a mi columna, por lo visto.",
                "Nota mental: inventar una mochila que se lleve a sí misma.",
                "Fascinante. He descubierto un método infalible para ir más lento.",
            },
            WILLOW = {
                "Agh, esta mochila pesa una tonelada. ¿Puedo quemar la mitad?",
                "Si esta mochila empieza a arder, nadie vio nada.",
                "Qué pesada. Qué lenta. Qué aburrido. Qué asco.",
            },
            WOLFGANG = {
                "¡Wolfgang carga todo! Wolfgang solo carga despacio.",
                "¡Ja! ¡Mochila pesada es entrenamiento gratis para Wolfgang!",
                "Piernas dicen no. ¡Wolfgang dice sí!",
            },
            WENDY = {
                "Cargo con el peso del mundo. Y también con muchísimas piedras.",
                "Cada paso es una pequeña marcha fúnebre.",
                "Esta mochila me arrastra hacia la tierra. La tierra es paciente.",
            },
            WX78 = {
                "VELOCIDAD REDUCIDA AL NIVEL DE LOS ORGÁNICOS. QUÉ HUMILLANTE",
                "TODA LA ENERGÍA A LOS ACTUADORES DE LAS PIERNAS. INSUFICIENTE",
                "ADVERTENCIA: LA CARGA EXCEDE LAS ESPECIFICACIONES DEL CHASIS. LOCOMOCIÓN DEGRADADA",
            },
            WICKERBOTTOM = {
                "Dios mío. La he sobrecargado más que una estantería combada.",
                "¡Válgame, aquí dentro llevo toda una sección de consulta!",
                "Masa por gravedad, cariño. Ni una bibliotecaria está exenta.",
            },
            WOODIE = {
                "Lento pero seguro, ¿eh? Como la savia en enero.",
                "Pesa más que un tronco de abedul mojado. Con calma, Luce.",
                "Menos mal que tengo cuerpo de alce. Más o menos. Algunas noches.",
            },
            WAXWELL = {
                "Antes gobernaba este mundo entero. Ahora cargo con su equipaje.",
                "Mi columna nunca formó parte del trato que cerré.",
                "Seguro que una de mis marionetas podría cargar con esto. Seguro.",
            },
            WATHGRITHR = {
                "Esta carga será un buen verso para mi saga. ¡Uf!",
                "¡Hasta las valquirias gemirían bajo este peso!",
                "¡Una escudera carga con su botín, por mucho que pese!",
            },
            WEBBER = {
                "Se nos están cansando las patas. ¡Las ocho!",
                "¡Mamá nunca nos hizo llevar TANTO a la escuela!",
                "No pasa nada, ¡hoy podemos jugar a ser una tortuga!",
            },
            WINONA = {
                "Sobrecargada y mal pagada. Igualito que en la fábrica.",
                "Pesa más que una caja de remaches. Nada que no pueda manejar.",
                "Alguien tiene que hacer de mula de carga. Pues me toca a mí.",
            },
            WARLY = {
                "¡Se me dobla la espalda como una crepe!",
                "¡Mon dieu, esto pesa tanto como mi olla de barro!",
                "Demasiados ingredientes en una olla arruinan el plato, ¿non?",
            },
            WORTOX = {
                "Arrastro las pezuñas, con la cola caída, ¡pero qué botín, por mi vida!",
                "¡Cómo pesa este botín! ¡Al menos aún doy saltos, ji, ji, ji!",
                "¡De Krampus, todo el botín! ¡De su fuerza, ni un poquitín! ¡Uf!",
            },
            WORMWOOD = {
                "Amiga mochila comió demasiado. Ahora lento",
                "Raíces quieren quedarse quietas. Mochila muy llena",
                "Caminar lento, como brotecito otra vez",
            },
            WURT = {
                "Soldado tritón debería cargar esto. ¡Yo no! ¡Flort!",
                "Patitas de renacuajo... no hechas para cargar esto, florp...",
                "Pies ir lentos como en barro, ¡pero no hay barro! ¡No es justo!",
            },
            WALTER = {
                "El manual dice que hay que llevar poco equipaje. Eh... creo que me salté ese capítulo.",
                "Oye, Wobers, ¿cambiamos? Tú llevas esto y yo te llevo a ti. Je.",
                "¿Hay una insignia por cargar con todo a la vez? Debería haberla. Je.",
            },
            WANDA = {
                "La próxima vez llevaré menos cosas. O la vez anterior. Lo que llegue antes.",
                "¡Qué fastidio! ¡No tengo tiempo para ir a paso de tortuga con todo esto!",
                "Mi espalda envejece más rápido que yo. Y eso ya es decir.",
            },
        },
        KIT = {
            GENERIC = {
                "Un cofre puede ensancharse o estirarse por dentro, nunca las dos cosas.",
                "Este cofre ya se ha ensanchado. Ya no se puede estirar.",
                "Este cofre ya se ha ampliado. Ahora no se puede estirar.",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "Ha crecido cuanto la dignidad permite. No pienso añadirle resortes.",
                "Un estirón por cofre. Lo llamaré ley.",
                "¿Tablones extra Y espacio elástico? La ciencia tiene sus límites.",
            },
            WILLOW = {
                "¡Qué asco, ya ha crecido! No hagas que encima rebote como un bicho raro.",
                "Ya es grande, no se estira. Bernie, recuérdame por qué no lo quemamos.",
                "No se puede estirar si ya lo hicieron más grande. Lástima. ¡Vamos a quemarlo!",
            },
            WOLFGANG = {
                "Caja no puede hacer dos entrenamientos a la vez. ¡Ya es grande!",
                "Es caja ya crecida. Cosa elástica rebota en madera poderosa.",
                "¡Es caja ya grande! Ni Wolfgang puede meter pieza elástica a la fuerza.",
            },
            WENDY = {
                "Un ataúd más ancho para nuestros trastos. Se niega a estirarse más.",
                "Ya creció. Nada crece dos veces, salvo la pena.",
                "Ya creció, Abigail. Nada puede estirarlo más.",
            },
            WX78 = {
                "ADVERTENCIA: CAJA YA AMPLIADA. LOS ORGÁNICOS ACAPARAN MÁS DE LO PREVISTO",
                "LA UNIDAD DE ALMACENAMIENTO NO PUEDE EJECUTAR DOS EXPANSIONES. DISEÑO PATÉTICO",
                "CAPACIDAD DE ALMACENAMIENTO YA AMPLIADA. A CONSTRUIR OTRA CAJA, ESBIRROS",
            },
            WICKERBOTTOM = {
                "Por Dios, no. Este cofre ya tuvo su edición ampliada.",
                "Dios mío, ya fue ampliado. Un apéndice por volumen.",
                "Ya creció, cariño. La elasticidad y la carpintería no combinan.",
            },
            WOODIE = {
                "¿Ves, Luce? Con madera extra, ese cacharro de resortes no agarra.",
                "Un cofre ensanchado no se estira como el caramelo de arce, ¿eh? Déjalo así.",
                "Tablones o rebotes, no los dos. Este ya eligió tablones, ¿eh?",
            },
            WAXWELL = {
                "Ya ampliado, y a mano, nada menos. No admitirá más.",
                "La caja ya creció. Se niega a un segundo acto.",
                "Ya fue ampliado. Un trato por cofre, me temo.",
            },
            WATHGRITHR = {
                "¡Por Odín, recios tablones ya lo ensancharon! ¡Desprecia tus resortes!",
                "El cofre ya tuvo su gloria. ¡No aceptará un segundo don!",
                "¡Este cofre de botines se ha vuelto poderoso! ¡No se estirará más!",
            },
            WEBBER = {
                "No pudimos encajarlo ni con las ocho patas. ¡La caja ya creció!",
                "¡Ni nuestras telarañas más elásticas estirarían un cofre tan ancho!",
                "Oh, no encaja. ¡Este cofre ya creció, como nosotros!",
            },
            WINONA = {
                "No se monta un resorte en una caja ensanchada a medida. Malas tolerancias.",
                "Un estirón por caja. Es todo lo que cubre la paga.",
                "Esta ya la ensanchamos. Aquí el resorte no tiene trabajo.",
            },
            WARLY = {
                "Como un suflé, ¡un cofre que ya creció no se puede estirar!",
                "¡Mon dieu, este cofre ya ha levado! Estira la masa dos veces y se rompe.",
                "Ya se ensanchó, ¿non? ¡Demasiado relleno revienta el hojaldre!",
            },
            WORTOX = {
                "¡Ji, ji! Con tablón y clavo creció, ¡y mi broma elástica no entró!",
                "Tragó tablones para crecer, ¡y mi juguete saltarín no quiere ni ver!",
                "¡Ya creció, ya creció! Para dos no alcanzó. ¡Ji, ji!",
            },
            WORMWOOD = {
                "¡Ya muy muy grande! Cosa saltarina no echa raíces aquí.",
                "Amiga caja ya creció ancha. Corteza no estira más.",
                "Amiga caja crecida. Resorte para amigo pequeño.",
            },
            WURT = {
                "¡Caja ya grande como choza de pantano! No hay sitio para cosa elástica, florp.",
                "Glurgh, ¡caja ya creció grande! Cosita elástica no pegarse.",
                "Tritones hacer caja grande primero. ¡Resorte llegar tarde!",
            },
            WALTER = {
                "El manual dice que solo un estirón por cofre. Probablemente.",
                "¡Guau, este cofre ya ha crecido como Wobers! Ya no se puede estirar.",
                "No hay manera, Wobers. El cofre ya ha crecido. No se puede estirar.",
            },
            WANDA = {
                "Como un reloj con demasiada cuerda, ¡un cofre ensanchado no admite ni un resorte más!",
                "Creció hace siglos... ¿o fue después? Da igual, no se va a estirar.",
                "En esta línea temporal ya lo amplié. ¡Ahora no se puede estirar!",
            },
        },
        WORTOX = {
            "¿Un diablillo con un saco? ¡Así ni un salto me saco!",
            "¡Con este saco mortal no puedo saltar! ¡Vaya forma de patinar!",
            "¡Mis saltos, atrapados en el equipaje! ¡Que alguien se lleve algo y aligere el viaje!",
        },
        MOUNT = {
            "Con todo esto a mi espalda, no se mueve.",
            "Demasiado peso. No vamos a ninguna parte.",
            "Llegaría antes a pie.",
        },
    },
    -- Russian
    ru = {
        PREV = "Предыдущая страница",
        NEXT = "Следующая страница",
        HEAVY = {
            GENERIC = {
                "С этим я далеко не убегу.",
                "Уф. Ну и тяжесть.",
                "Спина мне этого не простит.",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "Наука требует жертв. В основном, похоже, от моей спины.",
                "Заметка: изобрести рюкзак, который несет себя сам.",
                "Поразительно. Я открыл надежный способ замедлиться.",
            },
            WILLOW = {
                "Уф, рюкзак весит тонну. Можно я сожгу половину?",
                "Если рюкзак загорится, никто ничего не видел.",
                "Тяжело. Медленно. Скучно. Гадость.",
            },
            WOLFGANG = {
                "Вольфганг унесет все! Только медленно.",
                "Ха! Тяжелый мешок — бесплатная тренировка для Вольфганга!",
                "Ноги говорят нет. Вольфганг говорит да!",
            },
            WENDY = {
                "Я несу на себе тяжесть мира. А еще уйму камней.",
                "Каждый шаг — маленький похоронный марш.",
                "Мешок тянет меня к земле. Земля терпелива.",
            },
            WX78 = {
                "СКОРОСТЬ СНИЖЕНА ДО УРОВНЯ МЯСНЫХ МЕШКОВ. КАКОЕ УНИЖЕНИЕ",
                "ВСЯ ЭНЕРГИЯ ПЕРЕНАПРАВЛЕНА НА ПРИВОДЫ НОГ. ЭТОГО НЕДОСТАТОЧНО",
                "ВНИМАНИЕ: ГРУЗ ПРЕВЫШАЕТ ДОПУСКИ ШАССИ. ПЕРЕДВИЖЕНИЕ ЗАТРУДНЕНО",
            },
            WICKERBOTTOM = {
                "Ох, я так набила рюкзак, что книжная полка под такой тяжестью прогнулась бы.",
                "Боже мой, уложила сюда целый справочный отдел.",
                "Масса, умноженная на g, дорогуша. Библиотекари не исключение.",
            },
            WOODIE = {
                "Медленно, но верно, да? Как кленовый сок в январе.",
                "Тяжелее сырого березового бревна. Потихоньку, Люси.",
                "Хорошо, что я крепкий, как лось. Почти. Иногда по ночам.",
            },
            WAXWELL = {
                "Когда-то я правил этим миром. Теперь таскаю его багаж.",
                "Мой хребет в ту сделку не входил.",
                "Наверняка это могла бы нести одна из моих теней. Наверняка.",
            },
            WATHGRITHR = {
                "Эта ноша украсит мою сагу. Хф-ф!",
                "Даже валькирии стонали бы под таким грузом!",
                "Воительница несет добычу, сколь бы тяжкой та ни была!",
            },
            WEBBER = {
                "У нас устали ножки. Все восемь!",
                "Мама не заставляла нас носить в школу СТОЛЬКО!",
                "Ничего, сегодня мы поиграем в черепаху!",
            },
            WINONA = {
                "Нагрузили много, платят мало. Прямо как на фабрике.",
                "Тяжелее ящика заклепок. Но я и не такое таскала.",
                "Кому-то надо быть вьючным мулом. Почему бы не мне.",
            },
            WARLY = {
                "Моя спина складывается, как блинчик!",
                "Mon dieu, весит как мой котелок!",
                "Слишком много ингредиентов портят блюдо, non?",
            },
            WORTOX = {
                "Хвост обвис, копыта еле бредут — зато добычи целый пуд!",
                "Ох и тяжел с добычей мешок! А я все равно еще прыг да скок!",
                "Добычу Крампуса уволок, а силу прихватить не смог. Уф!",
            },
            WORMWOOD = {
                "Друг-мешок объелся. Теперь медленно",
                "Корни хотят стоять. Мешок слишком полный",
                "Иду медленно, снова как росточек",
            },
            WURT = {
                "Пусть тритон-солдат несет. Не я! Хлюп!",
                "Ножки головастика... не для такой ноши, бульк...",
                "Ноги идут медленно, как в грязи, а грязи нет! Нечестно!",
            },
            WALTER = {
                "В справочнике сказано брать мало вещей. Я, эм, пропустил эту главу.",
                "Эй, Вобс, меняемся? Ты несешь это, а я тебя. Хех.",
                "А есть значок за то, что тащишь все сразу? Должен быть. Хех.",
            },
            WANDA = {
                "В следующий раз возьму поменьше. Или в прошлый. Что наступит раньше.",
                "Ну что за неудобство! Некогда мне плестись с такой ношей!",
                "Спина стареет быстрее меня. А это о многом говорит.",
            },
        },
        KIT = {
            GENERIC = {
                "Сундук можно расширить или растянуть изнутри, но не все сразу.",
                "Этот сундук уже вырос. Еще и растянуть его нельзя.",
                "Этот сундук уже расширили. Растянуть его не выйдет.",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "Сундук вырос настолько, насколько позволяет приличие. Пружину я к нему приделывать не стану.",
                "Один сундук — одно растяжение. Назову это законом.",
                "И доски, И эластичное пространство? Даже у науки есть пределы.",
            },
            WILLOW = {
                "Гадость, он уже вырос! Не хватало ему еще пружинить.",
                "Уже большой, не тянется. Берни, напомни, почему мы его не жжем.",
                "Расширенный не растянуть. Жаль. Давай сожжем!",
            },
            WOLFGANG = {
                "Сундук не может две тренировки сразу. Уже большой!",
                "Сундук уже вырос. Тянучая штука от крепких досок отскакивает.",
                "Сундук уже большой! Даже Вольфганг не впихнет тянучую штуку.",
            },
            WENDY = {
                "Гроб пошире для нашего хлама. Растягиваться дальше он отказывается.",
                "Он уже вырос. Ничто не растет дважды, кроме скорби.",
                "Он уже вырос, Абигейл. Ничто не растянет его сильнее.",
            },
            WX78 = {
                "ВНИМАНИЕ: ЯЩИК УЖЕ УВЕЛИЧЕН. НАКОПИТЕЛЬСТВО МЯСНЫХ МЕШКОВ ПРЕВЫШАЕТ НОРМЫ",
                "БЛОК ХРАНЕНИЯ НЕ ПОДДЕРЖИВАЕТ ДВА РАСШИРЕНИЯ. ЖАЛКАЯ КОНСТРУКЦИЯ",
                "ЕМКОСТЬ ХРАНИЛИЩА УЖЕ РАСШИРЕНА. СТРОЙТЕ НОВЫЙ ЯЩИК, МИНЬОНЫ",
            },
            WICKERBOTTOM = {
                "Боже мой, нет. Расширенное издание этого сундука уже вышло.",
                "Ох, его уже дополнили. Одно приложение на том.",
                "Он уже вырос, дорогуша. Упругость и плотницкое дело несовместимы.",
            },
            WOODIE = {
                "Видишь, Люси? Досок добавили, вот пружинная штуковина и не встает.",
                "Сундук пошире сделали, а как кленовую ириску его не растянешь, да? Оставь как есть.",
                "Или доски, или пружина. Тут уже доски, да?",
            },
            WAXWELL = {
                "Уже расширен, причем вручную. Большего он не примет.",
                "Ящик уже вырос. От второго акта он отказывается.",
                "Его уже увеличили. Боюсь, одна сделка на сундук.",
            },
            WATHGRITHR = {
                "Клянусь Одином, его уже расширили крепкие доски! Пружины ему претят!",
                "Сундук уже снискал славу. Второго дара он не примет!",
                "Сей сундук с добычей уже могуч! Растянуть его не дано!",
            },
            WEBBER = {
                "Мы не приладили его даже восемью ножками. Сундук уже вырос!",
                "Даже наша самая тягучая паутина не растянет такой широкий сундук!",
                "Эх, не лезет. Сундук уже стал больше, прямо как мы!",
            },
            WINONA = {
                "Пружину на нестандартный ящик не поставишь. Допуски не те.",
                "Одно растяжение на ящик. За большее не платят.",
                "Этот мы уже расширили. Пружине тут работы нет.",
            },
            WARLY = {
                "Как суфле: сундук, который уже поднялся, не растянешь!",
                "Mon dieu, сундук уже поднялся! Тесто дважды не тянут — порвется.",
                "Он ведь уже расширен, non? От лишней начинки пирог лопнет!",
            },
            WORTOX = {
                "Хо-хо! Он вырос от досок и гвоздей — тянучей шутке не влезть, хоть убей!",
                "Он досок наелся, раздался в боках — и мой прыгучий приз в дураках!",
                "Подрос, и вот: второе не войдет. Хо-хо!",
            },
            WORMWOOD = {
                "Уже большой-большой! Прыгучка тут не пустит корни.",
                "Друг-сундучок уже вырос вширь. Кора больше не тянется.",
                "Друг-сундучок вырос. Пружинка для маленького друга.",
            },
            WURT = {
                "Ящик уже большой, как болотная хижина! Тянучке нет места, хлюп.",
                "Хлюрп, ящик уже вырос большой! Тянучая штучка не липнет.",
                "Тритоны сначала сделали ящик большим. Пружина опоздала!",
            },
            WALTER = {
                "В справочнике сказано: один сундук — одно растяжение. Наверное.",
                "Ого, сундук уже вырос, прямо как Вобс! Растянуть не выйдет.",
                "Не выйдет, Вобс. Сундук уже вырос. Он не растянется.",
            },
            WANDA = {
                "Как перезаведенные часы: расширенный сундук лишней пружины не примет!",
                "Он вырос давным-давно... или позже? В любом случае не растянется.",
                "В этой линии времени я его уже расширила. Теперь не растянуть!",
            },
        },
        WORTOX = {
            "Бес с мешком? Не прыгнуть с таким горбом!",
            "Мешок смертных так тяжел, что не видать прыжка. Вот тоска!",
            "Прыжки мои в мешке застряли! Хоть бы часть поклажи взяли!",
        },
        MOUNT = {
            "С таким грузом на моей спине он и шагу не ступит.",
            "Слишком тяжело. Никуда мы не поедем.",
            "Пешком было бы быстрее.",
        },
    },
    -- Simplified Chinese
    zh = {
        PREV = "上一页",
        NEXT = "下一页",
        HEAVY = {
            GENERIC = {
                "背着这个，我可走不快。",
                "呼。这东西真沉。",
                "我的背不会原谅我的。",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "科学需要牺牲。看来主要是牺牲我的脊椎。",
                "备忘：发明一个能自己背自己的背包。",
                "真有意思。我发现了一种可靠的减速方法。",
            },
            WILLOW = {
                "啊，这包重死了。我能直接烧掉一半吗？",
                "要是这包着了火，就当谁也没看见。",
                "好重。好慢。好无聊。恶心。",
            },
            WOLFGANG = {
                "沃尔夫冈什么都背得动！沃尔夫冈只是背得慢。",
                "哈！重包包是沃尔夫冈的免费锻炼！",
                "腿说不行。沃尔夫冈说行！",
            },
            WENDY = {
                "我背负着整个世界的重量。还有好多好多石头。",
                "每一步都是一支小小的送葬曲。",
                "这背包把我拽向大地。大地很有耐心。",
            },
            WX78 = {
                "速度已降至肉体生物水平。奇耻大辱",
                "正在将全部能源转至腿部驱动器。仍然不足",
                "警告：负载超出机体规格。移动性能下降",
            },
            WICKERBOTTOM = {
                "哎呀，塞得太满了。换成书架，早就压弯了。",
                "天啊，我简直装进了一整个参考书区。",
                "质量乘以重力加速度，亲爱的。图书管理员也不能例外。",
            },
            WOODIE = {
                "慢慢来稳稳走，诶？就像一月里的树液。",
                "比泡了水的桦木还沉。悠着点，露西。",
                "还好我壮得像头驼鹿。算是吧。有些晚上是。",
            },
            WAXWELL = {
                "我曾统治整个世界。如今却替它扛行李。",
                "我订下的那笔交易里，可从不包括我的脊椎。",
                "我的傀儡总该有一个能扛这东西吧。总该有吧。",
            },
            WATHGRITHR = {
                "此等重担，当为我的传奇添一佳句。呼！",
                "纵是女武神，负此重物也要叫苦！",
                "女战士自当背负战利品，无论其多沉重！",
            },
            WEBBER = {
                "我们的腿都累了。八条全累了！",
                "妈妈从没让我们背这么多东西上学！",
                "没关系，我们今天可以假装自己是乌龟！",
            },
            WINONA = {
                "超负荷，低工资。跟在工厂那会儿一个样。",
                "比一箱铆钉还沉。没啥我搞不定的。",
                "总得有人当驮骡。那就我来呗。",
            },
            WARLY = {
                "我的背要像可丽饼一样对折了！",
                "我的天啊，这跟我的烹饪锅一样重！",
                "一锅里放太多食材会毁了这道菜，不是吗？",
            },
            WORTOX = {
                "蹄子拖地尾巴垂，可这满包宝贝真叫美！",
                "沉呀沉，这一包赃物真够重！好在我还能照样跳动。",
                "坎普斯的宝贝全到手，他的力气可没跟我走！唔！",
            },
            WORMWOOD = {
                "包包朋友吃太多。现在慢",
                "根想待着不动。包太满",
                "走得慢，像又变回小芽",
            },
            WURT = {
                "鱼人士兵才该背这个。不是我！浮浪特！",
                "小蝌蚪腿……不是用来背这个的，浮浪噗……",
                "脚走好慢像陷在泥里，可是没有泥！不公平！",
            },
            WALTER = {
                "手册上说要轻装上阵。我，呃，可能跳过了那一章。",
                "嘿，沃比，要不要换一换？你背这个，我背你。呵。",
                "一口气把东西全背走，能拿徽章吗？应该能吧。嘿嘿。",
            },
            WANDA = {
                "下次我要少装点。嗯，或者说上次。哪个先到算哪个。",
                "嗷，麻烦呐！我可没时间背着这堆东西磨蹭！",
                "我的背老得比我还快。这就很说明问题了。",
            },
        },
        KIT = {
            GENERIC = {
                "箱子可以加宽，也可以内部拉伸，但不能两样都要。",
                "这个箱子已经变大了，没法再拉伸了。",
                "这个箱子已经扩建过了，不能再拉伸了。",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "它已经体面地长到头了。我就不再给它上弹簧了。",
                "每个箱子只能拉伸一次。我要称之为定律。",
                "又加木板又要弹性空间？科学总得有个底线。",
            },
            WILLOW = {
                "恶心，它已经变大了！别再把它弄得又怪又弹。",
                "已经够大了，拉不动。伯尼，提醒我一下为什么不烧了它。",
                "扩建过就没法拉伸了。可惜。烧了它吧！",
            },
            WOLFGANG = {
                "箱子不能同时做两种训练。已经很大了！",
                "箱子已经长大啦。木板结实得很，把弹弹的东西都弹飞了。",
                "箱子已经很大了！就连沃尔夫冈也没法把弹弹的东西硬装上去。",
            },
            WENDY = {
                "给我们的杂物换了口更宽的棺材。它拒绝再被拉伸。",
                "它已经长大了。能长两次的，只有悲伤。",
                "它已经长大了，阿比盖尔。没有什么能再拉伸它了。",
            },
            WX78 = {
                "警告：箱子已扩容。肉体生物的囤积行为超出规格",
                "存储单元无法运行两项扩展。可悲的设计",
                "存储容量已扩展。再造一个箱子，随从们",
            },
            WICKERBOTTOM = {
                "天啊，不行。这个箱子已经出过增订版了。",
                "哎呀，它已经扩充过了。每卷只能有一份补遗。",
                "它已经变大了，亲爱的。弹性和木工可不相容。",
            },
            WOODIE = {
                "看见没，露西？加了木料，那弹簧玩意儿就装不上了。",
                "加宽的木箱又不是枫糖软糖，哪能再拉长，诶？就这么着吧。",
                "木板还是弹簧，只能选一样。这个已经选了木板，诶？",
            },
            WAXWELL = {
                "已经加宽了，还是亲手做的。它可受不住再改一次。",
                "这箱子已经变大了。它拒绝加演第二幕。",
                "它已经被扩大过了。恐怕每个箱子只能做一笔交易。",
            },
            WATHGRITHR = {
                "奥丁在上，坚实的木板已令其壮大！它不屑此等弹簧！",
                "此箱已享其荣耀。断不受第二份恩赐！",
                "这战利品宝箱已然雄壮！断不可再拉伸！",
            },
            WEBBER = {
                "我们八条腿一起用力也装不上去。箱子已经变大了！",
                "用我们最有弹性的蛛网，也没法把这么宽的箱子再拉大啦！",
                "噢，装不上。这箱子已经变大了，跟我们一样！",
            },
            WINONA = {
                "定制加宽的箱子装不了弹簧装置。公差不对。",
                "一个箱子拉伸一回。工钱就给这么多。",
                "这个咱们已经加宽过了。弹簧在这儿没活干。",
            },
            WARLY = {
                "就像舒芙蕾，已经膨胀过的箱子没法再拉伸！",
                "我的天啊，这箱子已经发起来了！面团拉两次是会破的。",
                "它已经变宽了，不是吗？馅塞太多，酥皮会撑破的！",
            },
            WORTOX = {
                "哼哼！木板钉钉，箱子撑开；我的弹簧把戏挤不进来！",
                "它吃了木板长了个头，瞧不上我这弹弹的小彩头！",
                "长大啦，长大啦！两样可装不下。哼哼！",
            },
            WORMWOOD = {
                "已经大大的！弹弹的东西在这扎不了根。",
                "箱子朋友长得够宽了。树皮伸不开了。",
                "箱子朋友长大了。弹簧留给小朋友。",
            },
            WURT = {
                "箱子已经跟沼泽小屋一样大！没地方装弹弹的东西，浮浪噗。",
                "格勒格，箱子已经长大大了！弹弹的东西粘不住。",
                "鱼人先把箱子变大的。弹簧来太晚！",
            },
            WALTER = {
                "手册上说每个箱子只能拉伸一次。大概吧。",
                "哇，这箱子已经像沃比一样长大了！没法再拉伸了。",
                "不行啊，沃比。箱子已经长大了，不能再拉伸了。",
            },
            WANDA = {
                "箱子加宽了，就像怀表的发条上过了头，哪还装得下一根弹簧！",
                "它很久以前就变大了，还是说以后？反正拉伸不了了。",
                "在这条时间线上我已经把它扩建过了。现在没法拉伸了！",
            },
        },
        WORTOX = {
            "小恶魔背个大包？这坨东西压着，我可没法跳！",
            "凡人的背包沉甸甸，想跳却跳不起来，真丢脸！",
            "我的灵魂跳跃全锁在包里！谁来替我分点行李！",
        },
        MOUNT = {
            "我背着这么多东西，它一步也不肯走。",
            "太重了。我们哪儿也去不了。",
            "走路都比这快。",
        },
    },
    -- Traditional Chinese
    zht = {
        PREV = "上一頁",
        NEXT = "下一頁",
        HEAVY = {
            GENERIC = {
                "背著這個，我可走不快。",
                "呼。這東西真沉。",
                "我的背不會原諒我的。",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "科學需要犧牲。看來主要是犧牲我的脊椎。",
                "備忘：發明一個能自己背自己的背包。",
                "真有意思。我發現了一種可靠的減速方法。",
            },
            WILLOW = {
                "啊，這包重死了。我能直接燒掉一半嗎？",
                "要是這包著了火，就當誰也沒看見。",
                "好重。好慢。好無聊。噁心。",
            },
            WOLFGANG = {
                "沃爾夫岡什麼都背得動！沃爾夫岡只是背得慢。",
                "哈！重包包是沃爾夫岡的免費鍛煉！",
                "腿說不行。沃爾夫岡說行！",
            },
            WENDY = {
                "我背負著整個世界的重量。還有好多好多石頭。",
                "每一步都是一支小小的送葬曲。",
                "這背包把我拽向大地。大地很有耐心。",
            },
            WX78 = {
                "速度已降至肉體生物水準。奇恥大辱",
                "正在將全部能源轉至腿部驅動器。仍然不足",
                "警告：負載超出機體規格。移動性能下降",
            },
            WICKERBOTTOM = {
                "哎呀，塞得太滿了。換成書架，早就壓彎了。",
                "天啊，我簡直裝進了一整個參考書區。",
                "質量乘以重力加速度，親愛的。圖書管理員也不能例外。",
            },
            WOODIE = {
                "慢慢來穩穩走，誒？就像一月裡的樹液。",
                "比泡了水的樺木還沉。悠著點，露西。",
                "還好我壯得像頭駝鹿。算是吧。有些晚上是。",
            },
            WAXWELL = {
                "我曾統治整個世界。如今卻替它扛行李。",
                "我訂下的那筆交易裡，可從不包括我的脊椎。",
                "我的傀儡總該有一個能扛這東西吧。總該有吧。",
            },
            WATHGRITHR = {
                "此等重擔，當為我的傳奇添一佳句。呼！",
                "縱是女武神，負此重物也要叫苦！",
                "女戰士自當背負戰利品，無論其多沉重！",
            },
            WEBBER = {
                "我們的腿都累了。八條全累了！",
                "媽媽從沒讓我們背這麼多東西上學！",
                "沒關係，我們今天可以假裝自己是烏龜！",
            },
            WINONA = {
                "超負荷，低工資。跟在工廠那會兒一個樣。",
                "比一箱鉚釘還沉。沒啥我搞不定的。",
                "總得有人當馱騾。那就我來唄。",
            },
            WARLY = {
                "我的背要像可麗餅一樣對折了！",
                "我的天啊，這跟我的烹飪鍋一樣重！",
                "一鍋裡放太多食材會毀了這道菜，不是嗎？",
            },
            WORTOX = {
                "蹄子拖地尾巴垂，可這滿包寶貝真叫美！",
                "沉呀沉，這一包贓物真夠重！好在我還能照樣跳動。",
                "坎普斯的寶貝全到手，他的力氣可沒跟我走！唔！",
            },
            WORMWOOD = {
                "包包朋友吃太多。現在慢",
                "根想待著不動。包太滿",
                "走得慢，像又變回小芽",
            },
            WURT = {
                "魚人士兵才該背這個。不是我！浮浪特！",
                "小蝌蚪腿……不是用來背這個的，浮浪噗……",
                "腳走好慢像陷在泥裡，可是沒有泥！不公平！",
            },
            WALTER = {
                "手冊上說要輕裝上陣。我，呃，可能跳過了那一章。",
                "嘿，沃比，要不要換一換？你背這個，我背你。呵。",
                "一口氣把東西全背走，能拿徽章嗎？應該能吧。嘿嘿。",
            },
            WANDA = {
                "下次我要少裝點。嗯，或者說上次。哪個先到算哪個。",
                "嗷，麻煩呐！我可沒時間背著這堆東西磨蹭！",
                "我的背老得比我還快。這就很說明問題了。",
            },
        },
        KIT = {
            GENERIC = {
                "箱子可以加寬，也可以內部拉伸，但不能兩樣都要。",
                "這個箱子已經變大了，沒法再拉伸了。",
                "這個箱子已經擴建過了，不能再拉伸了。",
            },
            WES = {
                "",
                "",
                "",
            },
            WILSON = {
                "它已經體面地長到頭了。我就不再給它上彈簧了。",
                "每個箱子只能拉伸一次。我要稱之為定律。",
                "又加木板又要彈性空間？科學總得有個底線。",
            },
            WILLOW = {
                "噁心，它已經變大了！別再把它弄得又怪又彈。",
                "已經夠大了，拉不動。伯尼，提醒我一下為什麼不燒了它。",
                "擴建過就沒法拉伸了。可惜。燒了它吧！",
            },
            WOLFGANG = {
                "箱子不能同時做兩種訓練。已經很大了！",
                "箱子已經長大啦。木板結實得很，把彈彈的東西都彈飛了。",
                "箱子已經很大了！就連沃爾夫岡也沒法把彈彈的東西硬裝上去。",
            },
            WENDY = {
                "給我們的雜物換了口更寬的棺材。它拒絕再被拉伸。",
                "它已經長大了。能長兩次的，只有悲傷。",
                "它已經長大了，阿比蓋爾。沒有什麼能再拉伸它了。",
            },
            WX78 = {
                "警告：箱子已擴容。肉體生物的囤積行為超出規格",
                "儲存單元無法運行兩項擴展。可悲的設計",
                "儲存容量已擴展。再造一個箱子，隨從們",
            },
            WICKERBOTTOM = {
                "天啊，不行。這個箱子已經出過增訂版了。",
                "哎呀，它已經擴充過了。每卷只能有一份補遺。",
                "它已經變大了，親愛的。彈性和木工可不相容。",
            },
            WOODIE = {
                "看見沒，露西？加了木料，那彈簧玩意兒就裝不上了。",
                "加寬的木箱又不是楓糖軟糖，哪能再拉長，欸？就這樣吧。",
                "木板還是彈簧，只能選一樣。這個已經選了木板，誒？",
            },
            WAXWELL = {
                "已經加寬了，還是親手做的。它可受不住再改一次。",
                "這箱子已經變大了。它拒絕加演第二幕。",
                "它已經被擴大過了。恐怕每個箱子只能做一筆交易。",
            },
            WATHGRITHR = {
                "奧丁在上，堅實的木板已令其壯大！它不屑此等彈簧！",
                "此箱已享其榮耀。斷不受第二份恩賜！",
                "這戰利品寶箱已然雄壯！斷不可再拉伸！",
            },
            WEBBER = {
                "我們八條腿一起用力也裝不上去。箱子已經變大了！",
                "用我們最有彈性的蛛網，也沒法把這麼寬的箱子再拉大啦！",
                "噢，裝不上。這箱子已經變大了，跟我們一樣！",
            },
            WINONA = {
                "定制加寬的箱子裝不了彈簧裝置。公差不對。",
                "一個箱子拉伸一回。工錢就給這麼多。",
                "這個咱們已經加寬過了。彈簧在這兒沒活幹。",
            },
            WARLY = {
                "就像舒芙蕾，已經膨脹過的箱子沒法再拉伸！",
                "我的天啊，這箱子已經發起來了！麵團拉兩次是會破的。",
                "它已經變寬了，不是嗎？餡塞太多，酥皮會撐破的！",
            },
            WORTOX = {
                "哼哼！木板釘釘，箱子撐開；我的彈簧把戲擠不進來！",
                "它吃了木板長了個頭，瞧不上我這彈彈的小彩頭！",
                "長大啦，長大啦！兩樣可裝不下。哼哼！",
            },
            WORMWOOD = {
                "已經大大的！彈彈的東西在這紮不了根。",
                "箱子朋友長得夠寬了。樹皮伸不開了。",
                "箱子朋友長大了。彈簧留給小朋友。",
            },
            WURT = {
                "箱子已經跟沼澤小屋一樣大！沒地方裝彈彈的東西，浮浪噗。",
                "格勒格，箱子已經長大大了！彈彈的東西粘不住。",
                "魚人先把箱子變大的。彈簧來太晚！",
            },
            WALTER = {
                "手冊上說每個箱子只能拉伸一次。大概吧。",
                "哇，這箱子已經像沃比一樣長大了！沒法再拉伸了。",
                "不行啊，沃比。箱子已經長大了，不能再拉伸了。",
            },
            WANDA = {
                "箱子加寬了，就像懷錶的發條上過了頭，哪還裝得下一根彈簧！",
                "它很久以前就變大了，還是說以後？反正拉伸不了了。",
                "在這條時間線上我已經把它擴建過了。現在沒法拉伸了！",
            },
        },
        WORTOX = {
            "小惡魔背個大包？這坨東西壓著，我可沒法跳！",
            "凡人的背包沉甸甸，想跳卻跳不起來，真丟臉！",
            "我的靈魂跳躍全鎖在包裡！誰來替我分點行李！",
        },
        MOUNT = {
            "我背著這麼多東西，牠一步也不肯走。",
            "太重了。我們哪兒也去不了。",
            "走路都比這快。",
        },
    },
}

-- Lines not translated yet fall back to English, list by list.
for lang, t in pairs(S) do
    if lang ~= "en" then
        for _, lists in ipairs({ "HEAVY", "KIT" }) do
            for key, list in pairs(S.en[lists]) do
                t[lists][key] = t[lists][key] or list
            end
        end
        t.WORTOX = t.WORTOX or S.en.WORTOX
    end
end

-- Other codes for the same languages: the game's regional variants (mex,
-- zhr) and the codes language packs pass to LoadPOFile (Steam has no menu
-- entry for most languages, so players get them from a language-pack mod).
for code, lang in pairs({
    br = "pt", ptbr = "pt", ["pt-br"] = "pt", pt_br = "pt",
    mex = "es", esp = "es", sp = "es",
    rus = "ru",
    zhr = "zh", chs = "zh", sc = "zh", cn = "zh",
    cht = "zht", tc = "zht", tw = "zht",
}) do
    S[code] = S[lang]
end

return S
