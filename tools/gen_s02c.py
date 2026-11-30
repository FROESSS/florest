from gen_s02b import *
# ===================== 208 A CASA SEM MORADORES =====================
DOCS["s2_desaparecidos"] = {"title": "Recortes de jornal", "chapter": 208, "body": "'FAMÍLIA DESAPARECE EM NOITE DE TEMPESTADE' — os três moradores da casa de cerca branca sumiram sem levar nada.\n\n'A polícia não encontrou sinais de arrombamento. A mesa estava posta para quatro.'\n\nUm quarto recorte, sem data: 'Quem mora no porão?'"}
DOCS["s2_receita"] = {"title": "Bilhete na geladeira", "chapter": 208, "body": "Lembrar: o código do cofrinho da Bia é o do dia em que o gato fugiu (circulado no calendário), a hora em que o relógio da sala quebrou e o número da vaga na garagem. Nessa ordem."}
ITEMS["chave_porao"] = {"name": "Chave do porão", "icon": "key", "desc": "Pequena chave de latão presa a uma fita desbotada."}
PUZ["p_s2c08_cofrinho"] = {"type": "code", "title": "Cofrinho da Bia", "digits": 3, "solution": "742", "prompt": "Três dígitos. Um bilhete diz de onde vêm: o dia no calendário, a hora no relógio e o número da vaga na garagem, nessa ordem.", "clues": ["doc:s2_receita"], "info": ["calendário", "relógio", "garagem"], "cross_room": True}
CASA = room("Casa de Cerca Branca", [40, 22], "quarto", 0.2, "amb_house", {"entrada": [3, 11], "porao": [30, 18]},
  [O("calendario", "poster", 5, 1, name="Calendário da cozinha", prompt="Examinar", effects=[{"text": "Um dia circulado a caneta vermelha: o 7. Ao lado, uma anotação: 'gato fugiu'."}], important=True),
   doc("receita", "note", 8, 8, "Bilhete na geladeira", "s2_receita", important=True),
   O("fogao", "stove", 10, 2, px=[16, 16], name="Fogão", prompt="Examinar", effects=[{"text": "Uma panela com algo que já foi sopa. Quatro pratos na mesa, ninguém para comer."}]),
   O("relogio", "mirror", 18, 1, name="Relógio de parede", prompt="Examinar", effects=[{"text": "Parado às quatro horas. O vidro está rachado por dentro."}], important=True),
   doc("recortes", "note", 22, 8, "Recortes na cama", "s2_desaparecidos"),
   O("cama_a", "bed", 15, 3, 1, 2, name="Cama de casal", prompt="Esconder-se", hide=True),
   O("cama_b", "bed", 36, 3, 1, 2, name="Cama de criança", prompt="Esconder-se", hide=True),
   O("cofrinho", "musicbox", 32, 8, px=[10, 8], name="Cofrinho da Bia", prompt="Abrir", important=True, effects=[{"puzzle": "p_s2c08_cofrinho", "silent_repeat": True, "on_solved": [{"text": "O cofrinho abre. Dentro, uma chavinha com fita: 'porão'."}, {"give": "chave_porao"}]}]),
   O("placa_vaga", "poster", 26, 12, name="Vaga da garagem", prompt="Examinar", effects=[{"text": "Número pintado no chão: 2. A outra vaga está tomada por manchas escuras."}], important=True),
   O("carro", "car", 22, 15, 3, 2, variant="white", px=[48, 32], name="Carro da família", prompt="Examinar", effects=[{"text": "Cheio de poeira. No banco de trás, uma mochila escolar pequena, ainda com a lancheira."}]),
   hide("armario1", "wardrobe", 4, 12, 2, 2, "Guarda-roupa"), hide("armario2", "wardrobe", 33, 13, 2, 2, "Armário de ferramentas"),
   O("porta_porao", "labdoor", 30, 19, name="Porta do porão", prompt="Abrir", requires={"items": ["chave_porao"]}, locked_text="Trancada. A fechadura é pequena, de latão.", effects=[{"sfx": "door_open"}, {"goto": {"room": "s2c08_porao", "spawn": "escada"}}]),
   kit("kit1", 9, 17), batt("pilha1", 36, 17, 40)],
  blocks=[[13, 2, 1, 6], [26, 2, 1, 6], [1, 10, 11, 1], [16, 10, 22, 1], [13, 12, 1, 7]],
  lights=[light(7, 5, 80, 0.5, "#ffd9a0", True), light(20, 5, 80, 0.4, "#a0b0d0"), light(33, 5, 80, 0.4, "#a0b0d0"), light(24, 15, 90, 0.4, "#ff9060", True)],
  enemies=[guard("presenca", 18, 13, [[5, 14], [20, 6], [32, 6], [20, 17], [8, 17]], style="rastreador", vision=0.9)],
  recovery=[[3, 11], [37, 11]], clutter=0.06)
PORAO = room("Porão", [18, 12], "concreto", 0.14, "amb_organic", {"escada": [3, 3]},
  [O("sobe", "stairs", 2, 2, 2, 1, px=[32, 16], name="Escada", prompt="Subir", solid=False, flat=True, effects=[{"goto": {"room": "s2c08_casa", "spawn": "porao"}}]),
   txt("camas", "bed", 6, 5, "Camas de campanha", "Quatro camas de campanha, quatro cobertores dobrados. Marcas no chão de quem foi arrastado para cima.", w=1, h=2),
   O("passagem", "hatch", 14, 8, 2, 2, px=[32, 32], name="Passagem metálica", prompt="Descer", important=True, solid=False, flat=True,
     effects=[{"text": ["Atrás da última cama há uma tampa de ferro com o símbolo da Fundação.", "Um túnel de serviço leva a um ponto de comunicação."]}, {"chapter": 209}])],
  lights=[light(9, 6, 80, 0.5, "#ffb060", True)], recovery=[[3, 3]], clutter=0.05)
CH[208] = {"title": "A Casa Sem Moradores", "subtitle": "A mesa estava posta para quatro.", "start_room": "s2c08_casa", "start_spawn": "entrada",
  "objective": "Reunir as pistas dos cômodos, abrir o cofrinho e achar a passagem do porão.", "intro_lines": ["Uma casa de cerca branca.", "A mesa está posta, a luz está acesa. Não há ninguém."], "end_lines": ["O símbolo da Fundação está também aqui.", "A casa nunca foi só uma casa."], "rooms": {"s2c08_casa": CASA, "s2c08_porao": PORAO}}

# ===================== 209 O SINAL DE EMERGÊNCIA =====================
ITEMS["antena"] = {"name": "Antena dobrável", "icon": "key", "desc": "Haste metálica com conectores."}
ITEMS["valvula"] = {"name": "Válvula de rádio", "icon": "key", "desc": "Válvula termiônica frágil."}
ITEMS["bateria_rad"] = {"name": "Bateria do transmissor", "icon": "battery", "desc": "Célula pesada, ainda carregada."}
DOCS["s2_coordenadas"] = {"title": "Coordenadas recebidas", "chapter": 209, "body": "RESPOSTA AO SINAL\n\nOrigem: RÁDIO COMUNITÁRIA — CIDADE\nCoordenadas: 'região urbana, bairro do rio, a doze quilômetros ao sul'.\n\n'Se vocês estão vivos, venham. Não há mais ninguém aqui... exceto os desaparecidos.'"}
CHO["s2_transmitir"] = {"prompt": "O transmissor está pronto. Que mensagem enviar?", "options": [
    {"text": "Pedir ajuda, sem detalhes.", "effects": [{"flag": "s2c09_msg_simples"}]},
    {"text": "Enviar o registro de Elias.", "requires": {"flags": ["doc_s2_registro_elias"]}, "effects": [{"flag": "s2c09_msg_elias"}, {"text": "A resposta demora. Quando vem, a voz do outro lado chama Elias pelo nome."}]},
    {"text": "Enviar o diário do fugitivo.", "requires": {"flags": ["doc_s2_diario_fugitivo"]}, "effects": [{"flag": "s2c09_msg_diario"}, {"text": "A voz agradece e pede para que Elias avise os outros, 'se houver'."}]},
    {"text": "Enviar o boletim do incidente.", "requires": {"flags": ["doc_s2_boletim"]}, "effects": [{"flag": "s2c09_msg_boletim"}, {"text": "Silêncio. Depois: 'Nós também perdemos alguém no Nível B.'"}]}]}
def slot(id, x, y, item, flag, nome, wave_flag):
    return O(id, "console", x, y, 2, 1, name=nome, prompt="Instalar", important=True, requires={"items": [item]}, locked_text="Falta uma peça para este encaixe.", once=True,
             effects=[{"take": item}, {"sfx": "pickup"}, {"flag": flag}, {"flag": wave_flag}, {"sfx": "alarm", "db": -4, "sub": "[Algo se aproxima da estação]"}, {"text": "Encaixe feito. Lá fora, algo ouviu o equipamento."}])
EST = room("Estação de Comunicação E-9", [38, 18], "concreto", 0.16, "amb_lab", {"tunel": [3, 9], "deposito": [34, 14]},
  [O("antena_item", "antenna", 6, 3, px=[16, 24], name="Antena dobrável", prompt="Pegar", important=True, solid=False, vanish_when_done=True, effects=[{"give": "antena"}]),
   slot("slot_antena", 14, 2, "antena", "s2c09_inst_antena", "Encaixe da antena", "s2c09_onda1"),
   slot("slot_valvula", 17, 2, "valvula", "s2c09_inst_valvula", "Encaixe da válvula", "s2c09_onda2"),
   slot("slot_bateria", 20, 2, "bateria_rad", "s2c09_inst_bateria", "Encaixe da bateria", "s2c09_onda3"),
   O("transmissor", "radio", 17, 4, px=[16, 16], name="Transmissor de emergência", prompt="Transmitir", important=True, once=False,
     requires={"flags": ["s2c09_inst_antena", "s2c09_inst_valvula", "s2c09_inst_bateria"]}, locked_text="Faltam componentes: antena, válvula e bateria.",
     effects=[{"choice": "s2_transmitir"}, {"if": {"any_flags": ["s2c09_msg_simples", "s2c09_msg_elias", "s2c09_msg_diario", "s2c09_msg_boletim"], "not_flags": ["s2c09_transmitiu"]}, "then": [{"flag": "s2c09_transmitiu"}, {"doc": "s2_coordenadas"}, {"objective": "Seguir para a região urbana, a leste."}]}]),
   O("saida", "labdoor", 37, 9, name="Saída leste", prompt="Abrir", requires={"flags": ["s2c09_transmitiu"]}, locked_text="Preciso enviar o pedido de ajuda antes de partir.", effects=[{"sfx": "door_open"}, {"chapter": 210}]),
   O("porta_dep", "labdoor", 35, 15, name="Depósito", prompt="Abrir", effects=[{"noise": {"radius": 120}}, {"sfx": "door_open"}, {"goto": {"room": "s2c09_deposito", "spawn": "porta"}}]),
   hide("arm1", "locker", 28, 3, 1, 2, "Armário"), hide("arm2", "locker", 5, 14, 1, 2, "Armário"), kit("kit1", 30, 11), batt("pilha1", 10, 15, 40)],
  blocks=[[9, 6, 2, 8], [22, 6, 2, 9], [26, 11, 8, 1]],
  lights=[light(16, 4, 90, 0.6, "#80ffa0", True), light(6, 10, 90, 0.4), light(30, 8, 90, 0.4, "#ff8060")],
  enemies=[{"id": "onda1", "type": "caretaker", "tile": [31, 6], "style": "vigia", "start_chase": True, "chase_speed": 80, "active_if": {"flags": ["s2c09_onda1"]}},
           {"id": "onda2", "type": "caretaker", "tile": [31, 9], "style": "rastreador", "start_chase": True, "chase_speed": 85, "active_if": {"flags": ["s2c09_onda2"]}},
           {"id": "onda3", "type": "caretaker", "tile": [4, 15], "style": "figura", "start_chase": True, "chase_speed": 88, "active_if": {"flags": ["s2c09_onda3"]}}],
  recovery=[[3, 9], [34, 9], [18, 10]], clutter=0.05)
DEP = room("Depósito", [22, 12], "concreto", 0.14, "amb_lab", {"porta": [3, 8]},
  [O("volta", "labdoor", 2, 11, name="Estação", prompt="Abrir", effects=[{"sfx": "door_open"}, {"goto": {"room": "s2c09_estacao", "spawn": "deposito"}}]),
   O("valvula_item", "box", 10, 3, px=[12, 12], name="Caixa de peças", prompt="Revirar", important=True, effects=[{"text": "Entre cabos e fusíveis, uma válvula de rádio intacta."}, {"give": "valvula"}]),
   O("bateria_item", "crate", 17, 7, px=[12, 12], name="Bateria pesada", prompt="Pegar", important=True, effects=[{"give": "bateria_rad"}, {"text": "Pesa uma tonelada. Ainda tem carga."}]),
   O("prateleira", "shelf", 6, 2, 2, 2, name="Prateleira", prompt="Examinar", effects=[{"text": "Etiquetas: ANTENA — VÁLVULA — BATERIA. As duas últimas estão aqui; a antena ficou na estação."}])],
  lights=[light(11, 6, 80, 0.5, "#e8f0ff", True)], recovery=[[3, 8]], clutter=0.05)
CH[209] = {"title": "O Sinal de Emergência", "subtitle": "Pedir ajuda também atrai quem escuta.", "start_room": "s2c09_estacao", "start_spawn": "tunel",
  "objective": "Reunir antena, válvula e bateria, instalar o transmissor e pedir ajuda.", "intro_lines": ["Um transmissor desmontado e três encaixes vazios.", "Cada peça instalada faz barulho. E há quem escute."], "end_lines": ["A resposta veio de uma cidade.", "Alguém ainda está lá."], "rooms": {"s2c09_estacao": EST, "s2c09_deposito": DEP}}

# ===================== 210 ONDE TUDO COMEÇA NOVAMENTE =====================
DOCS["s2_placa_alerta"] = {"title": "Placa de alerta municipal", "chapter": 210, "body": "PREFEITURA — AVISO\n\nToque de recolher PERMANENTE a partir das 18h.\nNão atenda à porta de pessoas que você não viu entrar.\nEm caso de desaparecimento, NÃO procure. Comunique.\n\n(a tinta é recente, o aviso parece ter sido atualizado várias vezes)"}
DOCS["s2_mapa_cidade"] = {"title": "Mapa turístico rasgado", "chapter": 210, "body": "CIDADE — pontos de interesse: Hospital Municipal, Mercado Central, Estação Velha, Praça dos Ausentes (!), Biblioteca.\n\nA 'Praça dos Ausentes' foi circulada várias vezes, com um ponto de interrogação."}
MIR = room("Mirante da Serra", [36, 16], "exterior", 0.32, "amb_house", {"estacao": [3, 8]},
  [O("binoculos", "radio", 28, 3, px=[16, 16], name="Binóculos do mirante", prompt="Olhar", important=True, once=False,
     effects=[{"text": "As lentes mostram uma cidade ao longe. Poucas luzes acesas. Nenhuma pessoa."}, {"peek": {"tile": [34, 13], "seconds": 3.0, "text": "No acesso à cidade, um portão aberto e uma sombra parada logo depois."}}, {"flag": "s2c10_viu_cidade"}]),
   doc("placa", "poster", 12, 1, "Placa de alerta", "s2_placa_alerta", important=True), doc("mapa", "note", 20, 12, "Mapa rasgado", "s2_mapa_cidade"),
   O("portao", "labdoor", 35, 9, name="Estrada para a cidade", prompt="Seguir", requires={"flags": ["s2c10_viu_cidade"]}, locked_text="Quero olhar a cidade pelos binóculos antes de descer.", effects=[{"goto": {"room": "s2c10_entrada", "spawn": "serra"}}]),
   hide("moita", "bush", 18, 6, 2, 1, "Moita"), O("arvore", "tree", 8, 3, 2, 2, solid=True, px=[32, 32]), O("arvore2", "tree", 30, 11, 2, 2, solid=True, px=[32, 32]),
   kit("kit1", 6, 13), batt("pilha1", 31, 13, 40)],
  blocks=[[14, 8, 2, 6], [22, 3, 2, 5]],
  lights=[light(30, 5, 100, 0.4, "#a0b0d0"), light(5, 9, 90, 0.4, "#ffd080")],
  enemies=[guard("vigia", 20, 13, [[17, 12], [25, 12], [25, 6], [17, 4]], style="rastreador")],
  recovery=[[3, 8]], clutter=0.05)
ENTR = room("Portão da Cidade", [24, 12], "estrada", 0.28, "amb_house", {"serra": [3, 6]},
  [O("placa_cidade", "poster", 12, 1, 3, 1, name="Letreiro da cidade", prompt="Ler", important=True,
     effects=[{"text": ["BEM-VINDO — A CIDADE QUE NÃO DORME.", "As luzes funcionam. As ruas estão vazias. Em algum lugar, uma sirene toca sem parar."]}]),
   O("carro", "car", 8, 6, 3, 2, variant="red", px=[48, 32], name="Carro estacionado", prompt="Examinar", effects=[{"text": "Ainda quente. Alguém acabou de sair dele."}]),
   O("entrada", "labdoor", 22, 6, name="Entrada da cidade", prompt="Entrar", important=True,
     effects=[{"text": ["Elias atravessa o portão.", "Atrás dele, o campo. À frente, as ruas — e algo que o espera."]}, {"session_end": 2}])],
  lights=[light(13, 3, 100, 0.6, "#ffd080", True), light(21, 6, 80, 0.6, "#ff8060")], recovery=[[3, 6]], clutter=0.04)
CH[210] = {"title": "Onde Tudo Começa Novamente", "subtitle": "Do campo à cidade.", "start_room": "s2c10_mirante", "start_spawn": "estacao",
  "objective": "Observar a cidade do mirante e entrar por seu portão.", "intro_lines": ["O vento muda de cheiro: concreto e fumaça de longe.", "De cima da serra, uma cidade inteira parece dormir de olhos abertos."], "end_lines": [], "rooms": {"s2c10_mirante": MIR, "s2c10_entrada": ENTR}}

# ===================== cutscenes de transição =====================
for k, (t, lines) in {"liberdade": ("A PARTE I TERMINA", ["Elias abre o túnel de fuga e sai correndo — mas o chão do Nível B treme antes de ele alcançar a luz.", "O laboratório desaba atrás dele. Ele cai. Depois, só escuridão."]),
                       "silencio": ("A PARTE I TERMINA", ["O reator ruge. Elias não tem tempo de sair.", "O laboratório vira poeira e fogo. Ele cai. Depois, só escuridão."]),
                       "herdeiro": ("A PARTE I TERMINA", ["O sistema reconhece Elias. As vozes o chamam. E então o Nível B inteiro se rompe.", "Ele cai. Depois, só escuridão."]),
                       "coisas_perdidas": ("A PARTE I TERMINA", ["Clara pega sua mão. As vozes dos mortos se acalmam — e a casa desaba mesmo assim.", "Elias cai. Depois, só escuridão."])}.items():
    CUT["arc1_" + k] = {"title": t, "scene": "fire" if k == "silencio" else "title_5", "sound": "chapter", "lines": lines + ["Mas o que ele decidiu continua pesando."]}
CUT["session_end_2"] = {"title": "FIM DA SESSÃO 2 — CINZAS DE UM PASSADO", "subtitle": "A Sessão 3 (A Cidade que Não Dorme) ainda está em desenvolvimento.", "scene": "title_2", "sound": "chapter",
  "lines": ["Elias chegou à cidade.", "O que ele encontrar lá ainda não foi escrito neste jogo."]}
