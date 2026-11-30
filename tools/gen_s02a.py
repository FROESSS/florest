from s02_lib import *
CH = {}; DOCS = {}; ITEMS = {}; PUZ = {}; CHO = {}; CUT = {}; MEM = {}

# ===================== 201 DEPOIS DA EXPLOSÃO =====================
DOCS["s2_boletim"] = {"title": "Boletim de incidente (danificado)", "chapter": 201, "body": "BOLETIM DE INCIDENTE — Nível B\n\nData: ██/12/1978 [ilegível]\n\nÀs 03h40 o reator do Nível B sofreu sobrecarga. A contenção do TNC falhou em ████ pontos. O laboratório foi evacuado, exceto os sujeitos nos setores B-2 e B-4.\n\nA viga de sustentação do corredor leste cedeu. Só uma carga sobre a placa de pressão do contrapeso volta a levantá-la.\n\n[o restante está queimado]"}
DOCS["s2_cracha"] = {"title": "Crachá chamuscado", "chapter": 201, "body": "FUNDAÇÃO AURORA — Nível B\n\nFuncionária: M. REIS — Cuidadora-chefe\nAcesso: TODOS OS SETORES\n\n(o crachá está rachado; alguém o carregou até aqui e o deixou cair)"}
ROOM1 = room("Ruínas do Laboratório", [34, 18], "ruina", 0.2, "amb_house",
  {"inicio": [3, 15]},
  [txt("lembrete", "poster", 4, 1, "Aviso rasgado", "'EM CASO DE ALARME: SIGA A SINALIZAÇÃO VERMELHA' — o resto da parede caiu.", prompt="Ler"),
   doc("boletim", "note", 5, 14, "Papel chamuscado", "s2_boletim", important=True),
   doc("cracha", "note", 11, 14, "Crachá", "s2_cracha"),
   O("caixote", "crate", 17, 14, name="Caixote pesado", prompt="Empurrar", push=True, solid=True,
     push_target={"tile": [19, 14], "flag": "s2c01_placa", "toast": "Clique! A placa de pressão cedeu."}),
   O("placa", "hatch", 19, 14, px=[16, 16], solid=False, flat=True),
   O("alavanca", "panel", 18, 1, name="Alavanca de ventilação", prompt="Puxar", important=True, once=True,
     effects=[{"sfx": "door_open"}, {"flag": "s2c01_ventilacao"}, {"text": "A ventilação religa com um rugido. A fumaça começa a sair pelos dutos."}]),
   O("trap_viga", "trap", 12, 12, name="Viga solta", prompt="Examinar", solid=False,
     effects=[{"text": "Uma viga pendurada por um fio de ferro. Melhor não passar embaixo."}],
     hazard={"hurt": 1, "text": "A viga despenca e raspa o ombro de Elias.", "sfx": "drop"}),
   O("viga_dica", "bucket", 22, 14, px=[12, 12], name="Barril tombado", prompt="Examinar", solid=True, effects=[{"text": "Marcas de arrasto no chão, de um caixote pesado até uma placa metálica embutida no piso, mais à direita."}]),
   O("saida", "stairs", 31, 3, 2, 1, px=[32, 16], name="Escada para a superfície", prompt="Subir", solid=False, flat=True, important=True, gated_by_barrier=True,
     effects=[{"text": "A escada está inteira. Lá em cima, um retângulo de céu cinzento."}, {"chapter": 202}]),
   dict(kit("kit1", 30, 14), gated_by_barrier=True),
   O("pedra1", "rubble", 4, 5, 2, 2, solid=True), O("pedra2", "rubble", 25, 13, 2, 2, solid=True), O("pedra3", "rubble", 30, 8, 2, 1, solid=True)],
  blocks=[[8, 2, 2, 9], [14, 8, 2, 9], [20, 2, 2, 9], [26, 8, 2, 9]],
  barriers=[{"id": "viga", "kind": "rubble", "rect": [28, 2, 1, 6], "removed_if": {"flags": ["s2c01_placa"]}}],
  zones_fx=[{"rect": [14, 2, 6, 6], "kind": "smoke", "clears_if": {"flags": ["s2c01_ventilacao"]}}],
  lights=[light(6, 13, 90, 0.7, "#ff9040", True), light(17, 5, 90, 0.6, "#ff9040", True), light(24, 14, 90, 0.6, "#ff9040", True), light(31, 4, 70, 0.5, "#a0c0ff")],
  recovery=[[3, 15], [22, 13]], overgrowth=0.0, clutter=0.07,
  triggers=[{"id": "t_acordar", "rect": [1, 2, 6, 15], "effects": [{"text": ["...", "A cabeça lateja. O teto está no chão, o chão está em cima da cabeça.", "Preciso sair daqui antes que o resto desabe."]}, {"hint": "Empurre objetos leves com E. A fumaça cansa: evite ficar nela. Escombros pesados cedem com contrapeso.", "hint_time": 12}]}])
CH[201] = {"title": "Depois da Explosão", "subtitle": "O que desabou não era só o teto.", "start_room": "s2c01_escombros", "start_spawn": "inicio",
  "objective": "Encontrar uma saída para a superfície.", "intro_lines": ["Poeira. Cheiro de metal queimado.", "Elias abre os olhos: está preso entre os escombros do Nível B."],
  "end_lines": ["A escada leva para cima. O ar tem gosto de cinza e de chuva.", "Lá fora, alguém passou antes dele."], "rooms": {"s2c01_escombros": ROOM1}}

# ===================== 202 O CAMINHO DOS SOBREVIVENTES =====================
DOCS["s2_diario_fugitivo"] = {"title": "Diário de um fugitivo", "chapter": 202, "body": "Dia 3. Saímos pelo túnel de serviço: eu, o Beto e mais dois. Ninguém olhou para trás.\n\nDia 4. Os homens de verde patrulham a estrada. Eles não gritam. Eles só olham e anotam.\n\nDia 5. Se alguém ler isto: sigam a trilha pelo norte, onde as árvores são mais altas. O posto de observação fica depois da torre de rádio. Evitem o sul: é mais curto, mas é onde eles andam."}
ITEMS["mochila_fugitivo"] = {"name": "Mochila rasgada", "icon": "box", "desc": "Alguém a largou às pressas."}
ROOM2 = room("Mata Fechada", [40, 20], "exterior", 0.38, "amb_house",
  {"inicio": [3, 10], "leste": [37, 10]},
  [txt("rastro1", "note", 6, 9, "Pegadas na lama", "Pegadas de três pessoas: uma menor, descalça. Seguem para o leste... e depois se separam: duas pelo norte, uma pelo sul.", prompt="Examinar", px=[8, 8], solid=False, important=True),
   txt("lata", "bucket", 12, 12, "Lata de comida aberta", "Aberta há poucos dias. Ainda tem cheiro. Eles passaram por aqui recentemente.", px=[12, 12]),
   txt("arrasto", "note", 22, 6, "Marcas de arrasto", "Alguém foi arrastado por aqui... ou arrastou algo pesado. As marcas continuam para o sul, onde há luz de lanterna.", px=[8, 8], solid=False),
   doc("mochila", "box", 20, 16, "Mochila abandonada", "s2_diario_fugitivo", prompt="Revirar", important=True, px=[12, 12], solid=True),
   batt("pilha1", 21, 17, 40), kit("kit1", 30, 17),
   O("carro", "car", 15, 3, 3, 2, variant="red", px=[48, 32], name="Carro destruído", prompt="Examinar", effects=[{"text": "Banco coberto de folhas. No painel, um mapa rasgado: a torre de rádio fica ao norte."}]),
   hide("moita1", "bush", 10, 5, 2, 1, "Moita densa"), hide("moita2", "bush", 25, 4, 2, 1, "Moita densa"), hide("moita3", "bush", 14, 16, 2, 1, "Moita densa"),
   door("trilha", 39, 10, "s2c03_comunicacao", "oeste", "Trilha para o leste", prompt="Seguir", effects=[{"chapter": 203}]) ,
   O("arvore1", "tree", 28, 3, 2, 2, solid=True, px=[32, 32]), O("arvore2", "tree", 33, 4, 2, 2, solid=True, px=[32, 32]), O("arvore3", "tree", 34, 15, 2, 2, solid=True, px=[32, 32])],
  blocks=[[8, 7, 24, 6]],
  lights=[light(4, 10, 80, 0.5, "#a0b0d0"), light(20, 3, 100, 0.4, "#a0b0d0"), light(20, 18, 90, 0.5, "#ffd080", True)],
  enemies=[guard("vigia_sul", 12, 16, [[10, 16], [20, 17], [27, 16], [20, 14]], vision=1.0)],
  recovery=[[3, 10], [20, 3]], overgrowth=0.0, clutter=0.06,
  triggers=[{"id": "t_patrulha", "rect": [9, 13, 4, 5], "effects": [{"text": "Há alguém de uniforme verde andando em círculos mais adiante. Se eu observar o trajeto, posso passar entre uma ronda e outra."}]}])
# a porta de saída é um objeto com "door" -> efeitos: troque por efeito de capítulo
for o in ROOM2["objects"]:
    if o["id"] == "trilha":
        o.pop("door"); o["effects"] = [{"text": "A trilha desce para uma estrutura de concreto parcialmente enterrada."}, {"chapter": 203}]
CH[202] = {"title": "O Caminho dos Sobreviventes", "subtitle": "Quem fugiu antes deixou rastros.", "start_room": "s2c02_trilha", "start_spawn": "inicio",
  "objective": "Seguir os rastros até a instalação de observação, evitando o patrulheiro.", "intro_lines": ["A superfície é verde demais.", "Pegadas na lama: alguém fugiu antes dele."],
  "end_lines": ["A trilha termina numa porta de concreto meio enterrada.", "De dentro, vem um chiado."], "rooms": {"s2c02_trilha": ROOM2}}

# ===================== 203 VOZES NA ESCURIDÃO =====================
DOCS["s2_manual_radio"] = {"title": "Manual do operador de rádio", "chapter": 203, "body": "ESTAÇÃO DE COMUNICAÇÃO C-3\n\nO painel de liberação aceita um código de TRÊS dígitos, formado pelos primeiros dígitos citados nas três transmissões oficiais (FM 88,1 · 97,3 · 104,5), na ordem da frequência.\n\nTransmissões em outras frequências são ruído de fundo ou interferência. Não confie em vozes que pedem para você 'seguir a luz'."}
for k, (freq, frag) in {"a": ("88,1", "'...quatro, repito, quatro unidades no setor norte...' (a transmissão se repete)"), "b": ("97,3", "'...oito, repito, oito horas até o fechamento do posto...' (a transmissão se repete)"), "c": ("104,5", "'...dois, repito, dois pontos de saída abertos...' (a transmissão se repete)")}.items():
    CHO["s2_radio_" + k] = {"repeatable": True, "prompt": "O rádio chia. Qual frequência sintonizar?", "options": [
        {"text": "Sintonizar %s MHz" % freq, "effects": [{"sfx": "whisper", "db": -2}, {"text": frag}, {"flag": "s2c03_ouviu_" + k}]},
        {"text": "Sintonizar 91,7 MHz", "effects": [{"sfx": "whisper", "db": 0, "sub": "[Voz distorcida]"}, {"text": "'...siga a luz... siga a luz... aqui, aqui...' Uma voz que não respira entre as palavras. O som sai alto demais."}, {"noise": {"radius": 170, "source": "radio"}}]},
        {"text": "Desligar", "effects": []}]}
PUZ["p_s2c03_painel"] = {"type": "code", "title": "Painel de liberação", "digits": 3, "solution": "482", "prompt": "Três dígitos. As transmissões oficiais citam números. O manual do operador explica quais frequências valem e em que ordem.", "clues": ["doc:s2_manual_radio"], "info": ["88,1", "97,3", "104,5"], "cross_room": True}
ROOM3 = room("Estação de Comunicação C-3", [36, 18], "concreto", 0.14, "amb_lab",
  {"oeste": [2, 9], "leste": [34, 9]},
  [O("radio_a", "radio", 5, 2, px=[16, 16], name="Rádio de campo A", prompt="Sintonizar", important=True, effects=[{"choice": "s2_radio_a"}], once=False),
   O("radio_b", "radio", 29, 2, px=[16, 16], name="Rádio de campo B", prompt="Sintonizar", important=True, effects=[{"choice": "s2_radio_b"}]),
   O("radio_c", "radio", 17, 15, px=[16, 16], name="Rádio de campo C", prompt="Sintonizar", important=True, effects=[{"choice": "s2_radio_c"}]),
   doc("manual", "note", 7, 12, "Manual do operador", "s2_manual_radio", important=True),
   O("painel", "terminal", 31, 15, name="Painel de liberação", prompt="Usar", important=True,
     effects=[{"puzzle": "p_s2c03_painel", "silent_repeat": True, "on_solved": [{"sfx": "door_open"}, {"flag": "s2c03_liberado"}, {"text": "As travas soltam. Uma última transmissão, limpa: 'Rota de saída: leste, depois a estrada.'"}]}]),
   O("saida", "labdoor", 35, 9, name="Saída leste", prompt="Abrir", requires={"flags": ["s2c03_liberado"]}, locked_text="Trancada pelo painel de liberação.", effects=[{"sfx": "door_open"}, {"chapter": 204}]),
   hide("armario", "locker", 14, 2, 1, 2, "Armário metálico"), hide("armario2", "locker", 26, 14, 1, 2, "Armário metálico"),
   batt("pilha1", 3, 15, 40), kit("kit1", 33, 3),
   O("mesa", "desk", 12, 9, 3, 1, name="Mesa de operação", prompt="Examinar", effects=[{"text": "Fones, fita adesiva e um copo com café mofado. Alguém saiu às pressas."}])],
  blocks=[[10, 5, 2, 8], [20, 2, 2, 7], [24, 10, 2, 8]],
  lights=[light(6, 3, 80, 0.5, "#80ffa0", True), light(30, 3, 80, 0.5, "#80ffa0"), light(18, 14, 90, 0.5, "#ff8060", True), light(34, 8, 60, 0.5)],
  enemies=[guard("chiado", 16, 9, [[14, 6], [18, 12], [28, 6], [30, 13]], style="figura", vision=0.8)],
  recovery=[[2, 9], [3, 14]], overgrowth=0.0, clutter=0.06)
CH[203] = {"title": "Vozes na Escuridão", "subtitle": "Nem toda voz é humana.", "start_room": "s2c03_comunicacao", "start_spawn": "oeste",
  "objective": "Sintonizar as transmissões oficiais, montar o código e abrir a saída.", "intro_lines": ["Chiado. Estática. Uma voz que pede para segui-la.", "Elias sabe que nem todas as vozes dizem a verdade."],
  "end_lines": ["A última transmissão aponta a estrada.", "Atrás dele, o chiado ainda repete: siga a luz."], "rooms": {"s2c03_comunicacao": ROOM3}}

# ===================== 204 A ESTRADA ABANDONADA =====================
DOCS["s2_isolamento"] = {"title": "Ordem de isolamento da estrada", "chapter": 204, "body": "FUNDAÇÃO AURORA — Segurança\n\nA estrada municipal será bloqueada em ambos os sentidos 'por obras'. Nenhuma obra será realizada.\n\nVeículos abandonados devem permanecer onde estão. O isolamento deve parecer acidental.\n\n— Dep. de Continuidade"}
ITEMS["pe_de_cabra"] = {"name": "Pé de cabra", "icon": "key", "desc": "Ferro pesado. Serve para forçar grades e cadeados."}
CHO["s2_alarme_estrada"] = {"prompt": "O porta-malas guarda um pé de cabra... e um alarme antigo ligado a ele.", "options": [{"text": "Pegar o pé de cabra assim mesmo.", "effects": [{"give": "pe_de_cabra"}, {"sfx": "alarm", "db": 0, "sub": "[Alarme de carro]"}, {"flag": "s2c04_alarme"}, {"text": "O alarme dispara! Algo desperta ao oeste."}]}]}
ROOM4 = room("Estrada Municipal", [44, 14], "estrada", 0.3, "amb_house",
  {"oeste": [2, 7], "leste": [41, 7]},
  [O("carro_a", "car", 8, 5, 3, 2, variant="blue", px=[48, 32], name="Carro azul", prompt="Examinar", effects=[{"text": "Vidros quebrados por dentro. Quem estava aqui saiu correndo."}]),
   O("carro_ferr", "car", 12, 8, 3, 2, variant="white", px=[48, 32], name="Carro branco", prompt="Abrir porta-malas", important=True, effects=[{"choice": "s2_alarme_estrada"}]),
   O("carro_c", "car", 22, 4, 3, 2, variant="red", px=[48, 32], name="Carro vermelho", prompt="Empurrar", push=True,
     push_target={"tile": [24, 4], "flag": "s2c04_rampa", "toast": "O carro encosta na cerca: dá para subir nele."}),
   O("carro_d", "car", 30, 7, 3, 2, variant="blue", px=[48, 32], name="Carro destroçado", prompt="Examinar", effects=[{"text": "Capô amassado contra um poste. As marcas de freada começam muito antes: ele fugia de algo."}]),
   doc("placa", "poster", 20, 3, "Placa de obra", "s2_isolamento", important=True),
   O("poste", "pillar", 17, 3, px=[16, 16], solid=True), O("poste2", "pillar", 36, 4, px=[16, 16], solid=True),
   O("kiosque", "poster", 29, 1, name="Posto de gasolina", prompt="Examinar", gated_by_barrier=True,
     effects=[{"text": "Uma cerca baixa isola o posto. A portinhola está trancada, mas um carro empurrado contra ela serviria de degrau."}]),
   dict(kit("kit1", 29, 3, True), gated_by_barrier=True), dict(batt("pilha1", 31, 3, 40), gated_by_barrier=True), batt("pilha2", 38, 3, 40),
   O("grade", "labdoor", 43, 7, name="Portão de metal", prompt="Forçar", requires={"items": ["pe_de_cabra"]}, locked_text="Fechado por correntes. Preciso de algo para forçar.", effects=[{"sfx": "drop"}, {"text": "As correntes cedem com um estalo."}, {"chapter": 205}]),
   hide("carro_h", "bush", 29, 9, 2, 1, "Moita à beira da estrada")],
  blocks=[[1, 2, 6, 2], [34, 11, 8, 2], [14, 11, 8, 2], [26, 2, 1, 2], [33, 2, 1, 2]],
  barriers=[{"id": "cerca", "kind": "rubble", "rect": [27, 4, 6, 1], "removed_if": {"flags": ["s2c04_rampa"]}}],
  lights=[light(9, 6, 100, 0.4, "#a0b0d0"), light(25, 6, 100, 0.4, "#a0b0d0"), light(41, 6, 90, 0.5, "#ffd080")],
  enemies=[{"id": "perseguidor", "type": "caretaker", "tile": [4, 8], "style": "rastreador", "start_chase": True, "chase_speed": 90, "active_if": {"flags": ["s2c04_alarme"]}}],
  recovery=[[2, 7], [41, 7]], clutter=0.05)
CH[204] = {"title": "A Estrada Abandonada", "subtitle": "O isolamento foi planejado.", "start_room": "s2c04_estrada", "start_spawn": "oeste",
  "objective": "Atravessar a estrada e forçar o portão do posto de observação.", "intro_lines": ["Uma estrada reta, sem fim aparente.", "Os carros estão parados como se o tempo tivesse esquecido de passar."],
  "end_lines": ["O portão cede.", "O posto de observação está iluminado por dentro."], "rooms": {"s2c04_estrada": ROOM4}}
