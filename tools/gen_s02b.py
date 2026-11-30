from gen_s02a import *
# ===================== 205 O POSTO DE OBSERVAÇÃO =====================
DOCS["s2_diagrama"] = {"title": "Diagrama elétrico do posto", "chapter": 205, "body": "POSTO DE OBSERVAÇÃO P-7 — Diagrama elétrico\n\nLinhas de alimentação (do painel, de 1 a 5):\n• Linhas 1, 3 e 4: alimentam o posto. Mantenha LIGADAS.\n• Linhas 2 e 5: em curto desde o incidente. Mantenha DESLIGADAS, ou o gerador desarma.\n\n(Nota a lápis: 'o gerador fica no fundo do corredor principal')"}
DOCS["s2_escala"] = {"title": "Escala de vigias", "chapter": 205, "body": "ESCALA DE VIGIAS — P-7\n\nTurno 1: Soares, Moreira.\nTurno 2: Ribeiro.\n\nRegras: os vigias fazem ronda pelo corredor principal. Qualquer porta aberta fora do horário deve ser investigada. Não use a força: 'anote e acompanhe'."}
DOCS["s2_fugitivos"] = {"title": "Registro de fugitivos", "chapter": 205, "body": "FUGITIVOS DO NÍVEL B — acompanhamento\n\nL-07 — localizada, recolhida.\nL-11 (Beto) — em fuga, sem contato.\nL-04 (Tomás) — não localizado.\n\nTodos os sujeitos fora do perímetro devem ser 'observados, não detidos', conforme o contrato de continuidade."}
DOCS["s2_registro_elias"] = {"title": "Registro L-12 — status", "chapter": 205, "body": "L-12 — 'ELIAS'\n\nStatus: ATIVO, FORA DO PERÍMETRO.\nÚltima posição: ruínas do Nível B (03h40, 1978?). Data do registro: [corrigida à mão, várias vezes].\n\nObservação: 'o sujeito foi visto pela última vez saindo da câmara de contenção sem ter entrado nela.'"}
PUZ["p_s2c05_energia"] = {"type": "toggles", "title": "Quadro de alimentação", "labels": ["Linha 1", "Linha 2", "Linha 3", "Linha 4", "Linha 5"], "solution": [1, 0, 1, 1, 0], "prompt": "Cinco linhas de alimentação. Uma etiqueta quase apagada: 'conferir diagrama'.", "clues": ["doc:s2_diagrama"], "info": ["1, 3 e 4", "2 e 5"], "cross_room": True}
def noisy_door(id, x, y, to, spawn, name, kind="labdoor", **kw):
    return O(id, kind, x, y, name=name, prompt="Abrir", effects=[{"noise": {"radius": 130}}, {"sfx": "door_open"}, {"goto": {"room": to, "spawn": spawn}}], **kw)
POSTO = room("Posto de Observação P-7", [38, 16], "concreto", 0.18, "amb_lab", {"estrada": [2, 8], "vig": [18, 3], "secreto": [34, 11]},
  [O("gerador", "generator", 30, 3, 2, 2, px=[32, 32], name="Gerador", prompt="Examinar", effects=[{"if": {"flags": ["s2c05_energia"]}, "then": [{"text": "O gerador roda em marcha lenta, estável."}], "else": [{"text": "Mudo e frio. O painel de alimentação, na parede, controla as linhas."}]}]),
   O("painel_en", "panel", 28, 1, name="Painel de alimentação", prompt="Operar", important=True,
     effects=[{"puzzle": "p_s2c05_energia", "on_solved": [{"sfx": "alarm", "db": -6}, {"flag": "s2c05_energia"}, {"text": "O gerador pega. As luzes do posto acendem e os monitores zumbem."}, {"objective": "Usar os monitores e descobrir o que está escondido no posto."}]}]),
   noisy_door("d_vig", 18, 1, "s2c05_vigilancia", "porta", "Sala de vigilância"),
   O("monitor", "terminal", 8, 2, name="Monitor de câmeras", prompt="Usar", important=True,
     effects=[{"if": {"flags": ["s2c05_energia"]}, "then": [{"text": "As câmeras acendem uma a uma."}, {"peek": {"tile": [34, 12], "seconds": 3.5, "text": "Câmera 4: um vigia aperta um interruptor escondido atrás do painel falso, no canto sudeste do posto. A parede se abre."}}, {"flag": "s2c05_viu"}], "else": [{"text": "Sem energia."}]}]),
   doc("escala", "poster", 12, 1, "Quadro de escalas", "s2_escala"),
   noisy_door("d_secreto", 35, 13, "s2c05_secreto", "porta", "Porta oculta", visible_if={"flags": ["s2c05_viu"]}, gated_by_barrier=True),
   hide("arm1", "locker", 4, 2, 1, 2, "Armário metálico"), hide("arm2", "locker", 22, 12, 1, 2, "Armário metálico"),
   dict(kit("kit1", 33, 11), gated_by_barrier=True), batt("pilha1", 6, 13, 40)],
  blocks=[[10, 5, 2, 7], [16, 9, 8, 2], [26, 6, 2, 5], [32, 10, 1, 4]],
  barriers=[{"id": "falso", "kind": "rubble", "rect": [32, 14, 5, 1], "removed_if": {"flags": ["s2c05_viu"]}}],
  lights=[light(5, 7, 90, 0.5, "#e8f0ff", True), light(20, 6, 90, 0.5, "#e8f0ff"), light(31, 5, 80, 0.5, "#ffb060"), light(34, 12, 60, 0.4, "#ff8060")],
  enemies=[guard("vigia1", 14, 13, [[6, 8], [20, 7], [24, 13], [14, 13]], style="vigia")],
  recovery=[[2, 8], [20, 4]], overgrowth=0.0, clutter=0.05)
VIGIL = room("Sala de Vigilância", [24, 12], "concreto", 0.2, "amb_lab", {"porta": [3, 3]},
  [noisy_door("volta", 3, 1, "s2c05_posto", "vig", "Corredor principal"),
   doc("diagrama", "note", 12, 6, "Diagrama pregado na parede", "s2_diagrama", important=True),
   O("mesa", "desk", 8, 3, 3, 1, name="Mesa de vigia", prompt="Examinar", effects=[{"text": "Binóculos, uma garrafa térmica e um caderno com pontos de rádio marcados a lápis."}]),
   doc("registro_fug", "cabinet", 20, 2, "Arquivo de fugitivos", "s2_fugitivos", prompt="Abrir", w=1, h=2, important=True) if False else O("registro_fug", "cabinet", 20, 2, 1, 2, name="Arquivo de fugitivos", prompt="Abrir", effects=[{"doc": "s2_fugitivos"}]),
   hide("arm", "locker", 18, 2, 1, 2, "Armário")],
  lights=[light(12, 5, 90, 0.6, "#e8f0ff", True)], recovery=[[3, 3]], clutter=0.05)
SECRETO = room("Arquivo Oculto", [20, 10], "concreto", 0.16, "amb_lab", {"porta": [10, 7]},
  [O("saida_s", "labdoor", 10, 9, name="Porta oculta", prompt="Abrir", effects=[{"sfx": "door_open"}, {"goto": {"room": "s2c05_posto", "spawn": "secreto"}}]),
   O("arq1", "cabinet", 6, 2, 1, 2, name="Arquivo: fugitivos", prompt="Abrir", effects=[{"doc": "s2_fugitivos"}]),
   O("arq2", "cabinet", 13, 2, 1, 2, name="Arquivo: L-12", prompt="Abrir", important=True,
     effects=[{"doc": "s2_registro_elias"}, {"text": "Meu nome. Meu número. 'Ativo, fora do perímetro.' Eles sabiam onde eu estava antes de mim."}, {"if": {"not_flags": ["s2c05_concluido"]}, "then": [{"flag": "s2c05_concluido"}, {"chapter": 206}]}])],
  lights=[light(10, 5, 90, 0.6, "#ff8060", True)], recovery=[[10, 7]], clutter=0.05)
CH[205] = {"title": "O Posto de Observação", "subtitle": "Alguém vigia quem escapou.", "start_room": "s2c05_posto", "start_spawn": "estrada",
  "objective": "Restaurar a energia, usar as câmeras e descobrir o que o posto esconde.", "intro_lines": ["Luzes de emergência. Câmeras que ainda giram.", "O posto observa a estrada há muito tempo."],
  "end_lines": ["O registro de Elias está no meio dos outros.", "Alguém escreveu e reescreveu a data."], "rooms": {"s2c05_posto": POSTO, "s2c05_vigilancia": VIGIL, "s2c05_secreto": SECRETO}}

# ===================== 206 O HOMEM NA JANELA =====================
DOCS["s2_diario_vila"] = {"title": "Diário do padeiro", "chapter": 206, "body": "Não é ninguém da vila. Ele só aparece à noite, parado, atrás do vidro. Primeiro na janela da padaria; no dia seguinte, na da escola; e só então na da igreja, sempre nessa ordem.\n\nQuando alguém se aproxima, ele já não está lá. Mas a poeira do peitoril continua marcada, como se ele tivesse encostado a mão."}
DOCS["s2_nota_figura"] = {"title": "Bilhete na mão da figura", "chapter": 206, "body": "(escrito a carvão, em letra de criança)\n\n'A casa onde a Clara dormia fica depois do rio. Procure a que tem a cerca branca.'"}
PUZ["p_s2c06_ordem"] = {"type": "order", "title": "Portão da vila", "prompt": "O portão trava com três janelas. Escolha as janelas na ordem em que a figura apareceu, conforme quem viveu aqui.", "items": [{"id": "escola", "label": "Janela da escola"}, {"id": "igreja", "label": "Janela da igreja"}, {"id": "padaria", "label": "Janela da padaria"}], "solution": ["padaria", "escola", "igreja"], "clues": ["doc:s2_diario_vila"], "info": ["padaria", "escola", "igreja"], "cross_room": True}
CHO["s2_figura"] = {"prompt": "No fim da rua, a figura aparece de novo, parada, apontando para o sul.", "options": [
    {"text": "Seguir a figura.", "effects": [{"flag": "s2c06_seguiu"}, {"doc": "s2_nota_figura"}, {"text": "Ela some quando chego. No chão, um bilhete. Atrás de mim, passos pesados."}]},
    {"text": "Escolher a rota segura.", "effects": [{"flag": "s2c06_segura"}, {"text": "Prefiro não seguir quem se esconde dentro de janelas."}]}]}
def figure(k, x, y):
    return O("figura%d" % k, "npc", x, y, style="figura", ghost=True, name="Figura na janela", prompt="Chamar", visible_if={"flags": ["fig%d" % k]}, effects=[{"text": "Ela não responde. Não parece respirar."}])
def trig_pair(k, far, near):
    return [{"id": "far%d" % k, "rect": far, "once": False, "conditions": {"not_flags": ["fig%d" % k, "figdone%d" % k]}, "effects": [{"flag": "fig%d" % k}, {"sfx": "whisper", "db": -6, "sub": "[Algo se mexe atrás do vidro]"}]},
            {"id": "near%d" % k, "rect": near, "once": False, "conditions": {"flags": ["fig%d" % k]}, "effects": [{"flag": "fig%d" % k, "value": False}, {"flag": "figdone%d" % k}, {"text": "Quando chego perto, não há ninguém. Só a marca de uma mão no peitoril."}]}]
VILA = room("Vila Abandonada", [40, 20], "exterior", 0.3, "amb_house", {"oeste": [3, 10], "sul": [20, 17]},
  [txt("janela1", "window", 7, 7, "Janela da padaria", "Pão duro sobre o balcão. Marcas de mão no peitoril, do lado de dentro.", w=2, prompt="Olhar", important=True),
   txt("janela2", "window", 19, 7, "Janela da escola", "Carteiras empilhadas. Um desenho de giz num quadro: uma figura alta, sem rosto.", w=2, prompt="Olhar", important=True),
   txt("janela3", "window", 31, 7, "Janela da igreja", "Bancos virados. Em cima do altar, algo parece uma mão aberta.", w=2, prompt="Olhar", important=True),
   figure(1, 7, 8), figure(2, 19, 8), figure(3, 31, 8),
   doc("diario", "note", 12, 12, "Diário do padeiro", "s2_diario_vila", important=True),
   O("portao", "labdoor", 39, 10, name="Portão da vila", prompt="Abrir", important=True, once=False,
     effects=[{"puzzle": "p_s2c06_ordem", "silent_repeat": True, "on_solved": [{"sfx": "door_open"}, {"text": "O portão cede. Na estrada além dele, a figura espera."}]},
              {"if": {"flags": ["solved_p_s2c06_ordem"], "not_flags": ["s2c06_seguiu", "s2c06_segura"]}, "then": [{"choice": "s2_figura"}]},
              {"if": {"any_flags": ["s2c06_seguiu", "s2c06_segura"]}, "then": [{"chapter": 207}]}]),
   hide("carro", "car", 25, 13, 3, 2, "Carro abandonado") if False else hide("moita", "bush", 24, 14, 2, 1, "Moita"),
   batt("pilha1", 11, 15, 40), kit("kit1", 30, 15)],
  blocks=[[4, 3, 8, 4], [16, 3, 8, 4], [28, 3, 8, 4], [4, 14, 6, 3], [30, 14, 6, 3]],
  triggers=trig_pair(1, [3, 8, 6, 6], [6, 8, 4, 2]) + trig_pair(2, [14, 8, 6, 6], [18, 8, 4, 2]) + trig_pair(3, [26, 8, 6, 6], [30, 8, 4, 2]),
  lights=[light(5, 9, 80, 0.5, "#a0b0d0"), light(18, 9, 80, 0.5, "#a0b0d0"), light(31, 9, 80, 0.5, "#ffd080", True)],
  enemies=[{"id": "rastreador", "type": "caretaker", "tile": [28, 17], "style": "rastreador", "start_chase": True, "active_if": {"flags": ["s2c06_seguiu"]}}],
  recovery=[[3, 10], [20, 17]], clutter=0.06)
CH[206] = {"title": "O Homem na Janela", "subtitle": "Ele só aparece quando ninguém olha.", "start_room": "s2c06_vila", "start_spawn": "oeste",
  "objective": "Investigar as janelas, abrir o portão e decidir se segue a figura.", "intro_lines": ["Uma vila pequena e vazia.", "Em cada janela, a sensação de ser observado."], "end_lines": ["A figura já não está lá.", "Só o bilhete continua, como prova de que ela existiu."], "rooms": {"s2c06_vila": VILA}}

# ===================== 207 VESTÍGIOS DE CLARA =====================
DOCS["s2_carta_procurando"] = {"title": "Carta de quem procura Clara", "chapter": 207, "body": "Ainda procuro a Clara. Guardei as fotografias na ordem em que ela mudou. A primeira, no jardim, quando ela ainda ria. Depois a da cozinha, com a mulher que a criou. Depois a do uniforme, no dia em que a levaram. E por último a da cadeira, a que eu nunca devia ter visto.\n\nSe a encontrar, diga que o pai nunca parou de esperar."}
DOCS["s2_carta_fundacao"] = {"title": "Carta da Fundação Aurora", "chapter": 207, "body": "FUNDAÇÃO AURORA — Departamento de Pesquisa\n\nPrezado Sr. V.: o 'processo de reconstituição' prosseguirá no Nível B. Qualquer contato com a paciente C. é desaconselhado.\n\n(carimbo oficial: PROJETO LÁZARO — CONFIDENCIAL)"}
DOCS["s2_gravacao_clara"] = {"title": "[Gravação] Uma menina canta", "kind": "audio", "chapter": 207, "body": "[GRAVAÇÃO — fita doméstica]\n\nUma menina canta uma cantiga. Uma voz de homem pede: 'repete, Clara, o nome da casa'.\n\n'Santa... Aurora.'\n\n'Muito bem.' A fita termina com uma risada que se prolonga demais."}
PUZ["p_s2c07_fotos"] = {"type": "order", "title": "Mural de fotografias", "prompt": "Quatro fotografias soltas. Coloque-as na ordem em que foram tiradas.", "items": [{"id": "cadeira", "label": "Foto: Clara numa cadeira com tiras"}, {"id": "cozinha", "label": "Foto: Clara e uma mulher na cozinha"}, {"id": "jardim", "label": "Foto: Clara rindo no jardim"}, {"id": "uniforme", "label": "Foto: Clara de uniforme"}], "solution": ["jardim", "cozinha", "uniforme", "cadeira"], "clues": ["doc:s2_carta_procurando"], "info": ["jardim", "cozinha", "uniforme", "cadeira"], "cross_room": True}
CAB = room("Cabana", [28, 14], "quarto", 0.22, "amb_house", {"porta": [3, 8], "sotao": [24, 3]},
  [O("mural", "poster", 12, 1, 2, 1, name="Mural de fotos", prompt="Arrumar", important=True,
     effects=[{"puzzle": "p_s2c07_fotos", "silent_repeat": True, "on_solved": [{"text": ["As fotos se encaixam. Atrás do mural, uma gaveta escondida com uma carta timbrada."]}, {"doc": "s2_carta_fundacao"}, {"objective": "Sair da cabana."}]}]),
   txt("foto1", "photo", 6, 3, "Foto no chão", "Uma menina de vestido claro, rindo. No verso, escrito: 'jardim'.", px=[8, 8]),
   txt("foto2", "photo", 20, 9, "Foto na estante", "A mesma menina, uma mulher ao lado. No verso: 'cozinha'.", px=[8, 8]),
   txt("foto3", "photo", 4, 11, "Foto na cama", "A menina de uniforme cinza. No verso: 'uniforme'.", px=[8, 8]),
   txt("foto4", "photo", 14, 6, "Foto no criado", "A menina numa cadeira com tiras. No verso: 'cadeira'. Não quero lembrar disto.", px=[8, 8]),
   O("cama", "bed", 3, 3, 1, 2, name="Cama de criança", prompt="Esconder-se", hide=True),
   O("estante", "shelf", 22, 8, 2, 2, name="Estante", prompt="Examinar", effects=[{"text": "Livros infantis, todos com o mesmo nome escrito a lápis na capa: Clara."}]),
   O("escada", "stairs", 24, 2, 2, 1, px=[32, 16], name="Escada para o sótão", prompt="Subir", solid=False, flat=True, requires={"flags": ["solved_p_s2c07_fotos"]}, locked_text="A escada está recolhida. Há uma alavanca atrás do mural.", effects=[{"goto": {"room": "s2c07_sotao", "spawn": "escada"}}]),
   O("saida", "door", 26, 13, name="Porta dos fundos", prompt="Abrir", requires={"flags": ["doc_s2_carta_fundacao"]}, locked_text="Ainda não encontrei o que vim procurar aqui.", effects=[{"sfx": "door_open"}, {"chapter": 208}]),
   kit("kit1", 22, 11), batt("pilha1", 8, 12, 40)],
  blocks=[[10, 6, 2, 6]], lights=[light(6, 6, 90, 0.6, "#ffd9a0", True), light(20, 6, 90, 0.5, "#a0b0d0")], recovery=[[3, 8]], clutter=0.05)
SOT = room("Sótão", [16, 10], "quarto", 0.14, "amb_house", {"escada": [3, 3]},
  [O("descer", "stairs", 2, 2, 2, 1, px=[32, 16], name="Escada", prompt="Descer", solid=False, flat=True, effects=[{"goto": {"room": "s2c07_cabana", "spawn": "sotao"}}]),
   doc("carta", "note", 8, 5, "Carta amarrada com fita", "s2_carta_procurando", important=True),
   O("gravador", "musicbox", 12, 3, px=[10, 8], name="Gravador de fita", prompt="Ouvir", important=True, effects=[{"doc": "s2_gravacao_clara"}])],
  lights=[light(8, 5, 80, 0.5, "#ffd9a0")], recovery=[[3, 3]], clutter=0.04)
CH[207] = {"title": "Vestígios de Clara", "subtitle": "Alguém ainda a procura.", "start_room": "s2c07_cabana", "start_spawn": "porta",
  "objective": "Reconstituir a ordem das fotografias e descobrir quem procurava Clara.", "intro_lines": ["Uma cabana de madeira, cheia de coisas de criança.", "Em todas elas, o mesmo nome."], "end_lines": ["O carimbo é o do Projeto Lázaro.", "A história de Clara não terminou com o orfanato."], "rooms": {"s2c07_cabana": CAB, "s2c07_sotao": SOT}}
