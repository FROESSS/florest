extends Node
## Campanha: fichas dos 100 capÃ­tulos, controle de progresso, modo campanha, SessÃ£o 2 completa (jogada de ponta a ponta),
## objetos empurrÃ¡veis, fumaÃ§a, inimigos humanos e ausÃªncia de evoluÃ§Ãµes na SessÃ£o 2.
var t
var game: Game

func _settle() -> void:
	for i in 4:
		await get_tree().process_frame
	var g := 0
	while (game.runner.busy or game.changing_room) and g < 900:
		await get_tree().process_frame
		g += 1

func _quiet() -> void:
	if game.room != null:
		for e in game.room.enemies:
			if is_instance_valid(e):
				e.enabled = false

func _use(id: String) -> void:
	var o := game.room.find_object(id)
	t.check(o != null, "objeto '%s' existe em %s" % [id, game.room.id])
	if o != null:
		await game.runner.interact(o)
		await _settle()
		_quiet()

func _room(id: String) -> void:
	t.check(game.room.id == id, "sala esperada %s (atual %s)" % [id, game.room.id])

func _push(id: String, from_tile: Vector2i, times: int) -> void:
	for i in times:
		var o := game.room.find_object(id)
		game.player.position = game.room.nav.center_of(from_tile + Vector2i(i, 0))
		var ok := game.push_object(o)
		t.check(ok, "empurrar %s (%d/%d)" % [id, i + 1, times])

func run() -> void:
	_test_catalog()
	await _test_arc1_to_campaign()
	await _test_session2()
	await _test_mechanics()
	await _test_sessions_3_to_11()
	_test_progress_honesty()

func _test_catalog() -> void:
	var meta: Dictionary = NarrativeManager.campaign_meta
	var chs: Array = meta.get("chapters", [])
	t.check(chs.size() == 100, "100 capÃ­tulos catalogados (%d)" % chs.size())
	var ids := {}
	var per_session := {}
	for c in chs:
		t.check(not ids.has(c["id"]), "id Ãºnico %s" % c["id"])
		ids[c["id"]] = true
		per_session[int(c["session"])] = int(per_session.get(int(c["session"]), 0)) + 1
		for k in ["name", "location", "gameplay", "objective", "puzzle", "threat", "next", "status"]:
			t.check(str(c.get(k, "")) != "", "%s tem '%s'" % [c["id"], k])
		t.check(c["next"] == "fim" or ids.has(c["next"]) or str(c["next"]).begins_with("s"), "%s: conexÃ£o com o seguinte" % c["id"])
	for s in range(2, 12):
		t.check(int(per_session.get(s, 0)) == 10, "sessÃ£o %d tem 10 capÃ­tulos" % s)
		t.check(FileAccess.file_exists("res://docs/campanha/sessao_%02d.md" % s), "ficha da sessÃ£o %d" % s)
	# evoluÃ§Ãµes: nenhuma na SessÃ£o 2; a primeira (IMPULSO) sÃ³ no cap. 6 da SessÃ£o 3
	for c in chs:
		if int(c["session"]) == 2:
			t.check(not str(c["evolution"]).contains("desbloqueia"), "%s (SessÃ£o 2) nÃ£o desbloqueia evoluÃ§Ã£o" % c["id"])
	var s3c06: Dictionary = {}
	for c in chs:
		if c["id"] == "s3c06":
			s3c06 = c
	t.check(str(s3c06.get("evolution", "")).contains("IMPULSO"), "IMPULSO Ã© desbloqueado em s3c06")

func _test_arc1_to_campaign() -> void:
	# o final da Parte I, no modo campanha, leva ao capÃ­tulo 201 (e nÃ£o encerra o jogo)
	GameManager.new_game(true)
	GameManager.test_mode = true
	GameManager.current_room = "c5_controle"
	GameManager.chapter = 5
	GameManager.last_spawn = "porta"
	NarrativeManager.set_flag("escape_tunnel_open")
	NarrativeManager.set_flag("mem_elias")
	NarrativeManager.set_flag("intro_shown")
	GameManager.test_choices = {"final": "liberdade"}
	game = load("res://scenes/main/Game.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await _settle()
	await _use("principal")
	t.check(GameManager.ended == "", "campanha: a decisÃ£o da Parte I nÃ£o encerra o jogo")
	t.check(NarrativeManager.has_flag("arc1_liberdade") and NarrativeManager.has_flag("arc1_done"), "decisÃ£o da Parte I registrada (arc1_*)")
	_room("s2c01_escombros")
	t.check(GameManager.chapter == 201 and GameManager.campaign_mode, "capÃ­tulo 201 iniciado no modo campanha")
	var label_201 := NarrativeManager.chapter_label(201)
	t.check(label_201.begins_with("Sess") and label_201.ends_with("1"), "rÃ³tulo do capítulo: %s" % label_201)
	game.queue_free()
	await get_tree().process_frame
	# save/load com capÃ­tulo 201 e modo campanha
	SaveManager.save_to("slot3")
	GameManager.new_game(false)
	t.check(SaveManager.load_slot("slot3") and GameManager.chapter == 201 and GameManager.campaign_mode, "save/load preserva capÃ­tulo >5 e modo campanha")
	SaveManager.delete_slot("slot3")
	# modo histÃ³ria original continua intacto
	GameManager.new_game(false)
	t.check(not GameManager.campaign_mode, "histÃ³ria original nÃ£o Ã© modo campanha")
	GameManager.test_choices = {}

func _start_at(room: String, chapter: int, spawn: String) -> void:
	GameManager.new_game(true)
	GameManager.test_mode = true
	GameManager.current_room = room
	GameManager.chapter = chapter
	GameManager.last_spawn = spawn
	NarrativeManager.set_flag("intro_shown")
	game = load("res://scenes/main/Game.tscn").instantiate()
	add_child(game)

func _test_session2() -> void:
	_start_at("s2c01_escombros", 201, "inicio")
	await get_tree().process_frame
	await _settle()
	_quiet()
	# 201
	await _use("boletim")
	await _use("cracha")
	var crate := game.room.find_object("caixote")
	t.check(crate != null and crate.spec.get("push", false), "caixote Ã© empurrÃ¡vel")
	var barrier_on: bool = game.room.barriers[0]["node"].visible
	_push("caixote", Vector2i(16, 14), 2)
	t.check(NarrativeManager.has_flag("s2c01_placa") and barrier_on and not game.room.barriers[0]["node"].visible, "empurrar o caixote sobre a placa remove a viga bloqueadora")
	await _use("alavanca")
	t.check(NarrativeManager.has_flag("s2c01_ventilacao"), "ventilaÃ§Ã£o religada (fumaÃ§a some)")
	await _use("saida"); _room("s2c02_trilha")
	# 202
	await _use("rastro1"); await _use("mochila"); await _use("pilha1")
	t.check(NarrativeManager.docs_found.has("s2_diario_fugitivo"), "diÃ¡rio do fugitivo encontrado")
	await _use("trilha"); _room("s2c03_comunicacao")
	# 203
	await _use("manual")
	for r in ["radio_a", "radio_b", "radio_c"]:
		await _use(r)
	t.check(NarrativeManager.has_flag("s2c03_ouviu_a") and NarrativeManager.has_flag("s2c03_ouviu_b") and NarrativeManager.has_flag("s2c03_ouviu_c"), "trÃªs transmissÃµes ouvidas")
	await _use("saida"); _room("s2c03_comunicacao")        # trancada
	await _use("painel")
	await _use("saida"); _room("s2c04_estrada")
	# 204
	await _use("grade"); _room("s2c04_estrada")            # sem ferramenta
	await _use("placa")
	await _use("carro_ferr")
	t.check(InventoryManager.has_item("pe_de_cabra") and NarrativeManager.has_flag("s2c04_alarme"), "pÃ© de cabra obtido (e alarme disparado)")
	_push("carro_c", Vector2i(21, 4), 2)
	t.check(NarrativeManager.has_flag("s2c04_rampa"), "carro empurrado atÃ© a cerca abre o posto")
	await _use("kit1")
	await _use("grade"); _room("s2c05_posto")
	# 205
	await _use("monitor"); _room("s2c05_posto")             # sem energia
	t.check(not NarrativeManager.has_flag("s2c05_viu"), "monitor sem energia nÃ£o revela nada")
	await _use("painel_en")
	await _use("monitor")
	t.check(NarrativeManager.has_flag("s2c05_viu"), "cÃ¢meras revelam a passagem oculta")
	await _use("d_vig"); _room("s2c05_vigilancia")
	await _use("diagrama"); await _use("registro_fug")
	await _use("volta"); _room("s2c05_posto")
	await _use("d_secreto"); _room("s2c05_secreto")
	await _use("arq1")
	await _use("arq2"); _room("s2c06_vila")
	t.check(NarrativeManager.docs_found.has("s2_registro_elias"), "registro de Elias encontrado")
	# 206
	for w in ["janela1", "janela2", "janela3", "diario"]:
		await _use(w)
	await _use("portao"); _room("s2c07_cabana")
	t.check(NarrativeManager.has_flag("s2c06_seguiu") or NarrativeManager.has_flag("s2c06_segura"), "escolha de seguir/evitar a figura registrada")
	# 207
	for f in ["foto1", "foto2", "foto3", "foto4"]:
		await _use(f)
	await _use("saida"); _room("s2c07_cabana")              # ainda sem a carta
	await _use("escada"); _room("s2c07_cabana")             # sÃ³tÃ£o trancado
	await _use("mural")
	await _use("escada"); _room("s2c07_sotao")
	await _use("carta"); await _use("gravador")
	await _use("descer"); _room("s2c07_cabana")
	await _use("saida"); _room("s2c08_casa")
	# 208
	for o in ["calendario", "relogio", "placa_vaga", "receita", "recortes"]:
		await _use(o)
	await _use("porta_porao"); _room("s2c08_casa")          # sem chave
	await _use("cofrinho")
	t.check(InventoryManager.has_item("chave_porao"), "cofrinho entrega a chave do porÃ£o")
	await _use("porta_porao"); _room("s2c08_porao")
	await _use("camas")
	await _use("passagem"); _room("s2c09_estacao")
	# 209
	await _use("slot_antena"); _room("s2c09_estacao")       # sem peÃ§a
	await _use("antena_item")
	await _use("slot_antena")
	t.check(NarrativeManager.has_flag("s2c09_onda1"), "instalar a antena dispara a 1Âª onda de ameaÃ§a")
	await _use("porta_dep"); _room("s2c09_deposito")
	await _use("valvula_item"); await _use("bateria_item")
	await _use("volta"); _room("s2c09_estacao")
	await _use("transmissor"); _room("s2c09_estacao")       # peÃ§as faltando
	await _use("slot_valvula"); await _use("slot_bateria")
	t.check(NarrativeManager.has_flag("s2c09_onda3"), "trÃªs ondas de ameaÃ§a durante o reparo")
	await _use("transmissor")
	t.check(NarrativeManager.has_flag("s2c09_transmitiu") and NarrativeManager.docs_found.has("s2_coordenadas"), "mensagem transmitida e coordenadas recebidas")
	await _use("saida"); _room("s2c10_mirante")
	# 210
	await _use("portao"); _room("s2c10_mirante")             # sem olhar a cidade
	await _use("binoculos"); await _use("placa"); await _use("mapa")
	await _use("portao"); _room("s2c10_entrada")
	await _use("entrada")
	t.check(NarrativeManager.has_flag("session_2_done") and GameManager.session_ended == 2, "fim da SessÃ£o 2 registrado")
	var auto := SaveManager.read_slot("auto")
	t.check(not auto.is_empty(), "progresso salvo ao fim da sessÃ£o")
	t.check(EvolutionManager.unlocked_list().is_empty(), "nenhuma evoluÃ§Ã£o desbloqueada na SessÃ£o 2")
	game.queue_free()
	await get_tree().process_frame
	SaveManager.delete_slot("auto")
	# nenhum efeito de desbloqueio na sessÃ£o 2 e bloqueio no motor
	var raw := FileAccess.get_file_as_string("res://data/campaign/s02.json")
	t.check(not raw.contains("\"evolution\":"), "dados da SessÃ£o 2 nÃ£o tÃªm efeito de evoluÃ§Ã£o")
	GameManager.chapter = 205
	t.check(not EvolutionManager.unlock("impulso"), "motor recusa desbloquear evoluÃ§Ã£o na SessÃ£o 2")
	GameManager.new_game(false)

func _test_mechanics() -> void:
	# empurrar: bloqueado por parede e persistÃªncia da posiÃ§Ã£o
	_start_at("s2c01_escombros", 201, "inicio")
	await get_tree().process_frame
	await _settle()
	_quiet()
	var c := game.room.find_object("caixote")
	game.player.position = game.room.nav.center_of(Vector2i(18, 14))      # do lado direito: empurra para a esquerda
	t.check(game.push_object(c), "empurra para a esquerda")
	var pos_after := c.rect.position
	t.check(GameManager.world_state["pushed"].has(c.uid), "posiÃ§Ã£o empurrada registrada no estado do mundo")
	# empurrar para fora da sala / contra parede falha
	c.rect.position = Vector2(16, 14 * 16)
	c.position = c.rect.position + Vector2(8, 16)
	game.room.refresh_dynamic()
	game.player.position = game.room.nav.center_of(Vector2i(3, 14))
	t.check(not game.push_object(c), "nÃ£o empurra contra a parede")
	# restaura e persiste ao recarregar a sala
	GameManager.world_state["pushed"][c.uid] = [int(pos_after.x / 16), int(pos_after.y / 16)]
	await game.load_room("s2c01_escombros", "inicio", false, false)
	await _settle()
	t.check(game.room.find_object("caixote").rect.position == pos_after, "caixote volta Ã  posiÃ§Ã£o empurrada ao recarregar a sala")
	# fumaÃ§a drena estamina; some com a ventilaÃ§Ã£o
	game.player.stamina = 100.0
	game.player.position = game.room.nav.center_of(Vector2i(16, 4))
	game._check_fx_zones()
	t.check(game.player.in_smoke, "fumaÃ§a detectada")
	game.player._update_stamina(1.0, false)
	t.check(game.player.stamina < 95.0, "fumaÃ§a consome estamina (%.1f)" % game.player.stamina)
	NarrativeManager.set_flag("s2c01_ventilacao")
	game._check_fx_zones()
	t.check(not game.player.in_smoke, "ventilaÃ§Ã£o religada limpa a fumaÃ§a")
	# inimigos humanos tÃªm estilo prÃ³prio
	game.queue_free()
	await get_tree().process_frame
	_start_at("s2c02_trilha", 202, "inicio")
	await get_tree().process_frame
	await _settle()
	var guard_node: Caretaker = null
	for e in game.room.enemies:
		if e is Caretaker:
			guard_node = e
	t.check(guard_node != null and guard_node.style == "vigia", "patrulheiro humano usa o estilo 'vigia'")
	t.check(guard_node.sprite.sprite_frames == PixelArt.character_frames("vigia"), "sprite do vigia")
	t.check(PixelArt.character_image("vigia", "down", "idle", 0).get_data() != PixelArt.character_image("elias", "down", "idle", 0).get_data(), "vigia visualmente distinto de Elias")
	game.queue_free()
	await get_tree().process_frame
	GameManager.new_game(false)

func _test_progress_honesty() -> void:
	var impl := {}
	for k in NarrativeManager.chapters_db:
		impl[int(k)] = true
	t.check(impl.size() == 105, "105 capítulos carregados: história original + campanha de 100 capítulos (%d)" % impl.size())
	for c in NarrativeManager.campaign_meta["chapters"]:
		var chapter_id := int(c["chapter_id"])
		var chapter: Dictionary = NarrativeManager.chapters_db.get(chapter_id, {})
		t.check(not chapter.is_empty(), "%s está realmente carregado no jogo" % c["id"])
		t.check(NarrativeManager.rooms_db.has(str(chapter.get("start_room", ""))), "%s tem uma sala inicial válida" % c["id"])
		t.check(str(c["status"]) in ["implementado", "testado", "concluido"], "%s não permanece marcado como planejado" % c["id"])
	for session in range(2, 12):
		for number in range(1, 11):
			var id := session * 100 + number
			t.check(NarrativeManager.chapters_db.has(id), "capítulo da sessão %d, número %d está disponível" % [session, number])

func _test_sessions_3_to_11() -> void:
	GameManager.new_game(true)
	GameManager.test_mode = true
	GameManager.chapter = 301
	GameManager.current_room = "s3c01_area"
	GameManager.last_spawn = "entrada"
	NarrativeManager.set_flag("intro_shown")
	GameManager.test_choices = {"final": "liberdade"}
	game = load("res://scenes/main/Game.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await _settle()
	_quiet()
	for session in range(3, 12):
		for number in range(1, 11):
			var chapter_id := session * 100 + number
			t.check(GameManager.chapter == chapter_id, "campanha: capítulo %d foi alcançado" % chapter_id)
			var start_room: String = str(NarrativeManager.chapters_db[chapter_id].get("start_room", ""))
			t.check(game.room != null and game.room.id == start_room, "campanha: sala inicial %s carregada" % start_room)
			var panel := game.room.find_object("painel")
			if panel != null:
				await _use("painel")
			else:
				await _use("sinal_1")
				await _use("sinal_2")
				await _use("sinal_3")
			match chapter_id:
				306: t.check(EvolutionManager.is_unlocked("impulso"), "IMPULSO desbloqueado no marco da sessão 3")
				407: t.check(EvolutionManager.is_unlocked("ressonancia"), "RESSONÂNCIA desbloqueada no marco da sessão 4")
				504: t.check(EvolutionManager.is_unlocked("reflexo"), "REFLEXO desbloqueado no marco da sessão 5")
				508: t.check(EvolutionManager.is_unlocked("instinto"), "INSTINTO desbloqueado no marco da sessão 5")
				607: t.check(EvolutionManager.is_unlocked("descarga"), "DESCARGA desbloqueada no marco da sessão 6")
				910: t.check(EvolutionManager.is_unlocked("ruptura"), "RUPTURA desbloqueada no marco da sessão 9")
			if session == 11 and number == 10:
				await _use("saida")
				t.check(GameManager.ended == "liberdade", "campanha completa chega a um dos quatro finais")
				t.check(NarrativeManager.secret_available(), "campanha entrega os requisitos de memória para o final secreto")
			else:
				await _use("saida")
				var next_id := chapter_id + 1 if number < 10 else (session + 1) * 100 + 1
				t.check(GameManager.chapter == next_id, "transição do capítulo %d para %d" % [chapter_id, next_id])
				if number == 10:
					t.check(NarrativeManager.has_flag("session_%d_done" % session), "sessão %d registrada como concluída" % session)
	game.queue_free()
	await get_tree().process_frame
	SaveManager.delete_slot("auto")
	GameManager.test_mode = false
	GameManager.test_choices.clear()
	GameManager.new_game(false)