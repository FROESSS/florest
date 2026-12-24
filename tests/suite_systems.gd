extends Node
## Sistemas: inventário, flags, condições, puzzles (UI real), jogador (movimento/colisão/lanterna/esconderijo), interação.
var t

func _test_graphics_refinement() -> void:
	var wall := PackedByteArray()
	wall.resize(4)
	wall[0] = 1
	var base := Color("55524c")
	var room_img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	room_img.fill(base)
	GraphicsRefinement.finish_room(room_img, wall, 2, 2, "ruina", 1742, 1.5)
	var changed := false
	for y in range(32):
		for x in range(32):
			if room_img.get_pixel(x, y) != base:
				changed = true
	t.check(changed, "graphics pass adds surface details")
	var character := PixelArt.character_image("elias", "down", "idle", 0)
	t.check(character.get_width() == 32 and character.get_height() == 32, "character size remains unchanged")
	var prop := TileArt.prop("desk", 24, 16, "test")
	t.check(prop.get_width() == 24 and prop.get_height() == 16, "prop size remains unchanged")
func run() -> void:
	_test_graphics_refinement()
	_test_audio_invalid_names()
	_test_evolution_validation()
	_test_final_choice_index_validation()
	await _test_effect_input_guards()
	await _test_scene_transition_guards()
	await _test_controls_remapping()
	await _test_ambient_director()

func _test_audio_invalid_names() -> void:
	var previous_ambient := AudioManager._current_ambient
	t.check(AudioManager.get_stream("__unknown_audio_test__") == null, "catálogo de áudio rejeita sons desconhecidos")
	var host := Node.new()
	add_child(host)
	var positional := AudioManager.play_at("__unknown_audio_test__", Vector2.ZERO, 0.0, "", host)
	t.check(positional == null and host.get_child_count() == 0, "som posicional inválido não cria player sem stream")
	AudioManager.set_ambient("__unknown_audio_test__")
	t.check(AudioManager._current_ambient == previous_ambient, "som ambiente inválido não substitui o ambiente atual")
	host.queue_free()
	await get_tree().process_frame

func _test_final_choice_index_validation() -> void:
	var runner := EffectRunner.new()
	var options: Array = [{"id": "liberdade"}]
	t.check(runner._is_valid_option_index(0, options), "escolha final aceita índice válido")
	t.check(not runner._is_valid_option_index(-1, options), "escolha final rejeita índice negativo")
	t.check(not runner._is_valid_option_index(1, options), "escolha final rejeita índice fora dos limites")
	t.check(not runner._is_valid_option_index(0, []), "escolha final rejeita lista vazia")
	runner.free()

func _test_effect_input_guards() -> void:
	var runner := EffectRunner.new()
	t.check(runner._effects_of({"door": "inválida", "effects": "inválidos"}).is_empty(), "interação rejeita porta e efeitos malformados")
	var trigger_flag := "__trigger_invalid_effects_test__"
	await runner.run_trigger({"effects": "inválidos"}, trigger_flag)
	t.check(not NarrativeManager.has_flag(trigger_flag), "gatilho inválido não altera flags")
	runner.interact(null)
	runner.free()

func _test_evolution_validation() -> void:
	for id in EvolutionManager.ORDER:
		t.check(EvolutionManager._is_valid_definition(id, EvolutionManager.defs.get(id, {})), "%s: definição de evolução válida" % id)
	var valid: Dictionary = EvolutionManager.defs["impulso"].duplicate(true)
	t.check(not EvolutionManager._is_valid_definition("impulso", {}), "evolução rejeita definição vazia")
	var invalid := valid.duplicate(true)
	invalid["cost"] = INF
	t.check(not EvolutionManager._is_valid_definition("impulso", invalid), "evolução rejeita custo não finito")
	invalid = valid.duplicate(true)
	invalid["min_session"] = 0
	t.check(not EvolutionManager._is_valid_definition("impulso", invalid), "evolução rejeita sessão mínima inválida")
	invalid = valid.duplicate(true)
	invalid["name"] = 12
	t.check(not EvolutionManager._is_valid_definition("impulso", invalid), "evolução rejeita nome com tipo incorreto")
	var old_energy = GameManager.player_state.get("energy", null)
	EvolutionManager.set_energy(INF)
	t.check(EvolutionManager.energy() == EvolutionManager.ENERGY_MAX, "energia não finita é normalizada")
	GameManager.player_state["energy"] = "inválida"
	t.check(EvolutionManager.energy() == EvolutionManager.ENERGY_MAX, "energia persistida com tipo inválido usa valor seguro")
	if old_energy == null:
		GameManager.player_state.erase("energy")
	else:
		GameManager.player_state["energy"] = old_energy

func _test_scene_transition_guards() -> void:
	var previous_room := GameManager.current_room
	SceneManager.busy = true
	var changed: bool = await SceneManager.change_scene(SceneManager.GAME_SCENE)
	t.check(not changed, "transição concorrente é recusada sem trocar a cena")
	var continued: bool = await SceneManager.continue_game("slot1")
	t.check(not continued, "continuar jogo não carrega save durante outra transição")
	t.check(GameManager.current_room == previous_room, "transição recusada preserva o estado atual")
	SceneManager.busy = false

func _test_controls_remapping() -> void:
	var ui := ControlsUI.new()
	add_child(ui)
	await get_tree().process_frame
	ui.begin_listen("interact", 0)
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_G
	Input.parse_input_event(key)
	await get_tree().process_frame
	t.check(SettingsManager.bindings["interact"][0] == KEY_G, "remapeamento de teclado pela interface")
	ui.begin_pad_listen("interact", 0)
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_RIGHT_X
	motion.axis_value = 0.9
	Input.parse_input_event(motion)
	await get_tree().process_frame
	var encoded := -2 - (JOY_AXIS_RIGHT_X * 2 + 1)
	t.check(SettingsManager.pad_bindings["interact"][0] == encoded, "remapeamento de eixo analógico pela interface")
	t.check(SettingsManager.pad_button_name(encoded) == "R. stick X +", "rótulo legível para eixo analógico")
	var found_motion := false
	for event in InputMap.action_get_events("interact"):
		if event is InputEventJoypadMotion and event.axis == JOY_AXIS_RIGHT_X and event.axis_value > 0.0:
			found_motion = true
	t.check(found_motion, "eixo remapeado aplicado ao InputMap")
	SettingsManager.save_settings()
	var cfg := ConfigFile.new()
	var loaded := cfg.load(SettingsManager.SETTINGS_PATH) == OK
	t.check(loaded and int(cfg.get_value("gamepad", "interact", [JOY_BUTTON_INVALID])[0]) == encoded, "remapeamento analógico persistido")
	SettingsManager.reset_bindings(true)
	SettingsManager.save_settings()
	ui.queue_free()
	await get_tree().process_frame

	_test_inventory_flags()
	_test_puzzle_definitions()
	await _test_puzzle_ui()
	await _test_player_and_interaction()

func _test_inventory_flags() -> void:
	InventoryManager.reset()
	NarrativeManager.reset()
	t.check(InventoryManager.add_item("lanterna"), "adiciona item")
	t.check(not InventoryManager.add_item("item_inexistente"), "recusa item ausente do catálogo")
	t.check(not InventoryManager.add_item(""), "recusa identificador vazio")
	t.check(not InventoryManager.add_item("lanterna"), "item não duplica")
	t.check(InventoryManager.has_item("lanterna"), "has_item")
	t.check(InventoryManager.remove_item("lanterna") and not InventoryManager.has_item("lanterna"), "remove item")
	NarrativeManager.set_flag("a")
	NarrativeManager.add_counter("c", 2)
	t.check(NarrativeManager.check({"flags": ["a"]}), "cond flags")
	t.check(not NarrativeManager.check({"flags": ["a", "b"]}), "cond flags faltando")
	t.check(NarrativeManager.check({"not_flags": ["b"]}), "cond not_flags")
	t.check(NarrativeManager.check({"any_flags": ["b", "a"]}), "cond any_flags")
	t.check(NarrativeManager.check({"counter": {"c": 2}}), "cond counter")
	t.check(not NarrativeManager.check({"counter": {"c": 3}}), "cond counter insuficiente")
	t.check(NarrativeManager.add_memory("ursinho") and not NarrativeManager.add_memory("ursinho"), "memória registrada uma vez")
	t.check(NarrativeManager.has_flag("mem_ursinho"), "flag da memória")
	t.check(NarrativeManager.add_document("carta_inauguracao") and not NarrativeManager.add_document("carta_inauguracao"), "documento registrado uma vez")
	InventoryManager.reset()
	NarrativeManager.reset()

func _test_puzzle_definitions() -> void:
	var puzzle_validator := PuzzleUI.new()
	t.check(not puzzle_validator._is_valid_definition({"type": "code", "digits": 0, "solution": ""}), "puzzle rejeita código sem dígitos")
	t.check(not puzzle_validator._is_valid_definition({"type": "code", "digits": "3", "solution": "123"}), "puzzle rejeita quantidade de dígitos textual")
	t.check(not puzzle_validator._is_valid_definition({"type": "code", "digits": 3, "solution": 123}), "puzzle rejeita solução numérica não textual")
	t.check(not puzzle_validator._is_valid_definition({"type": "code", "digits": 3, "solution": "1a2"}), "puzzle rejeita código com caracteres não numéricos")
	t.check(not puzzle_validator._is_valid_definition({"type": "order", "items": [{"id": 1, "label": "A"}, {"id": "b", "label": "B"}], "solution": ["1", "b"]}), "puzzle rejeita ID de ordenação não textual")
	t.check(not puzzle_validator._is_valid_definition({"type": "order", "items": [{"id": "a", "label": 2}, {"id": "b", "label": "B"}], "solution": ["a", "b"]}), "puzzle rejeita rótulo de ordenação não textual")
	t.check(not puzzle_validator._is_valid_definition({"type": "toggles", "labels": [1], "solution": [1]}), "puzzle rejeita rótulo de interruptor não textual")
	t.check(not puzzle_validator._is_valid_definition({"type": "code", "digits": 3, "solution": "-12"}), "puzzle rejeita código numérico negativo")
	t.check(not puzzle_validator._is_valid_definition({"type": "order", "items": [{"id": "a", "label": "A"}, {"id": "a", "label": "B"}], "solution": ["a", "a"]}), "puzzle rejeita IDs de ordenação duplicados")
	t.check(not puzzle_validator._is_valid_definition({"type": "toggles", "labels": [], "solution": []}), "puzzle rejeita interruptores vazios")
	t.check(not puzzle_validator._is_valid_definition({"type": "toggles", "labels": ["A"], "solution": ["1"]}), "puzzle rejeita solução de interruptor com tipo inválido")
	puzzle_validator.free()
	for pid in NarrativeManager.puzzles_db:
		var d: Dictionary = NarrativeManager.puzzles_db[pid]
		match str(d["type"]):
			"code":
				t.check(str(d["solution"]).length() == int(d["digits"]) and str(d["solution"]).is_valid_int(), "%s: solução numérica coerente" % pid)
			"order":
				var ids := (d["items"] as Array).map(func(i): return str(i["id"]))
				var sol := (d["solution"] as Array).map(func(i): return str(i))
				var a := ids.duplicate(); a.sort()
				var b := sol.duplicate(); b.sort()
				t.check(a == b, "%s: solução é permutação dos itens" % pid)
				t.check(ids != sol, "%s: ordem exibida não é a solução (sem solução trivial)" % pid)
			"toggles":
				t.check((d["solution"] as Array).size() == (d["labels"] as Array).size(), "%s: solução do mesmo tamanho dos interruptores" % pid)
		t.check(str(d.get("prompt", "")) != "", "%s: tem pista/enunciado" % pid)

func _test_puzzle_ui() -> void:
	GameManager.test_mode = false
	for pid in NarrativeManager.puzzles_db:
		var ui := PuzzleUI.new()
		add_child(ui)
		var res := [null]
		ui._closed.connect(func(ok: bool) -> void: res[0] = ok)
		ui.open(pid)
		await get_tree().process_frame
		var d: Dictionary = NarrativeManager.puzzles_db[pid]
		match str(d["type"]):
			"code":
				# tentativa errada
				ui.values[0] = (ui.values[0] + 1) % 10
				ui._check_code()
				await get_tree().create_timer(0.2).timeout
				t.check(res[0] == null, "%s: código errado não resolve" % pid)
				var sol := str(d["solution"])
				for i in sol.length():
					ui.values[i] = int(sol[i])
				ui._check_code()
			"order":
				var wrong := (d["solution"] as Array).duplicate()
				wrong.reverse()
				for id in wrong:
					ui._pick(str(id))
				await get_tree().create_timer(0.2).timeout
				t.check(res[0] == null, "%s: ordem errada não resolve" % pid)
				for id in d["solution"]:
					ui._pick(str(id))
			"toggles":
				ui._check_toggles()
				await get_tree().create_timer(0.2).timeout
				t.check(res[0] == null, "%s: combinação errada não resolve" % pid)
				var s: Array = d["solution"]
				for i in s.size():
					ui.toggles[i].button_pressed = int(s[i]) == 1
				ui._check_toggles()
		await get_tree().create_timer(0.9).timeout
		t.check(res[0] == true, "%s: solução correta resolve" % pid)
		ui.queue_free()
	GameManager.test_mode = true

func _test_player_and_interaction() -> void:
	GameManager.new_game()
	GameManager.test_mode = true
	var arena := await TestHelpers.make_arena(self, "c1_quarto", Vector2i(5, 5))
	var room: Room = arena["room"]
	var player: Player = arena["player"]
	# movimento e normalização diagonal
	Input.action_press("move_right")
	Input.action_press("move_down")
	var start := player.position
	await get_tree().create_timer(0.3).timeout
	Input.action_release("move_right")
	Input.action_release("move_down")
	var delta := player.position - start
	t.check(delta.x > 5.0 and delta.y > 5.0, "jogador se move na diagonal")
	t.check(absf(delta.x - delta.y) < delta.length() * 0.15, "diagonal normalizada (dx≈dy)")
	# corrida mais rápida que caminhada
	player.position = room.nav.center_of(Vector2i(4, 10))
	await get_tree().physics_frame
	Input.action_press("move_right")
	var p0 := player.position
	await get_tree().create_timer(0.25).timeout
	var walk := player.position.x - p0.x
	Input.action_release("move_right")
	player.position = room.nav.center_of(Vector2i(4, 10))
	await get_tree().physics_frame
	Input.action_press("move_right")
	Input.action_press("run")
	p0 = player.position
	await get_tree().create_timer(0.25).timeout
	var run_d := player.position.x - p0.x
	Input.action_release("move_right")
	Input.action_release("run")
	t.check(run_d > walk * 1.3, "correr é mais rápido que andar (%.1f vs %.1f)" % [run_d, walk])
	# colisão com paredes: empurrar para a esquerda por 3s não atravessa
	player.position = room.nav.center_of(Vector2i(5, 8))
	await get_tree().physics_frame
	Input.action_press("move_left")
	await get_tree().create_timer(1.5).timeout
	Input.action_release("move_left")
	t.check(player.position.x >= 16.0, "colisão com parede oeste (x=%.1f)" % player.position.x)
	Input.action_press("move_up")
	await get_tree().create_timer(1.5).timeout
	Input.action_release("move_up")
	t.check(player.position.y >= 32.0, "colisão com parede norte (y=%.1f)" % player.position.y)
	# ruído de passos
	var noise := [0.0]
	var cb := func(_p: Vector2, r: float, _s: String) -> void: noise[0] = maxf(noise[0], r)
	GameManager.noise_emitted.connect(cb)
	player.running = false
	player._do_step()
	t.check(noise[0] == Player.NOISE_WALK, "andar emite ruído baixo")
	player.running = true
	player._do_step()
	t.check(noise[0] == Player.NOISE_RUN and Player.NOISE_RUN > Player.NOISE_WALK, "correr emite ruído alto")
	GameManager.noise_emitted.disconnect(cb)
	# lanterna
	t.check(not GameManager.has_flashlight(), "sem lanterna no início")
	GameManager.set_flashlight(true)
	t.check(not GameManager.flashlight_on, "não liga sem item")
	InventoryManager.add_item("lanterna")
	GameManager.set_flashlight(true)
	t.check(GameManager.flashlight_on and player.flash.enabled, "lanterna liga com item")
	var b0 := GameManager.battery
	GameManager.battery = 50.0
	GameManager.set_flashlight(false)
	t.check(not player.flash.enabled, "lanterna desliga")
	GameManager.set_battery(0.0)
	GameManager.set_flashlight(true)
	t.check(not GameManager.flashlight_on, "sem bateria não liga")
	GameManager.set_battery(b0)
	# dano inválido não pode reduzir o estado de ferimento
	player.wound = 1
	t.check(not player.hurt(-2, "teste") and player.wound == 1, "dano negativo é ignorado")
	player.wound = 0
	# esconderijo
	var wardrobe := room.find_object("armario")
	player.enter_hide(wardrobe)
	t.check(player.hiding and not player.sprite.visible, "entra no esconderijo (invisível)")
	player.exit_hide()
	t.check(not player.hiding and player.sprite.visible and room.nav.is_free_point(player.position), "sai do esconderijo em posição livre")
	# interações com dados reais via Game
	room.queue_free()
	player.queue_free()
	await get_tree().process_frame

	var game: Game = load("res://scenes/main/Game.tscn").instantiate()
	GameManager.new_game()
	add_child(game)
	await TestHelpers.sim(get_tree(), 0.3)
	t.check(game.room != null and game.room.id == "c1_quarto" and game.player != null, "Game inicia no quarto de Elias")
	var invalid_pid := "__puzzle_ausente_teste__"
	await game.runner._run_puzzle({"puzzle": invalid_pid})
	t.check(not NarrativeManager.puzzle_states.has(invalid_pid) and not NarrativeManager.puzzle_attempts.has(invalid_pid), "puzzle inválido não altera estado nem tentativas")
	var invalid_choice := "__escolha_requisito_teste__"
	NarrativeManager.choices_db[invalid_choice] = {
		"prompt": "Teste",
		"options": [{"text": "Opção bloqueada", "requires": {"flags": ["__flag_ausente__"]}, "effects": [{"flag": "__efeito_nao_executado__"}]}]
	}
	GameManager.test_choices[invalid_choice] = 0
	await game.runner._run_choice(invalid_choice)
	t.check(not NarrativeManager.flags.has("choice_" + invalid_choice) and not NarrativeManager.has_flag("__efeito_nao_executado__"), "escolha bloqueada não executa efeitos nem grava seleção")
	NarrativeManager.choices_db.erase(invalid_choice)
	GameManager.test_choices.erase(invalid_choice)
	var unavailable_choice := "__escolha_sem_opcoes_teste__"
	NarrativeManager.choices_db[unavailable_choice] = {
		"prompt": "Teste",
		"options": [
			{"text": "Bloqueada A", "requires": {"flags": ["__flag_a__"]}, "effects": [{"flag": "__efeito_a__"}]},
			{"text": "Bloqueada B", "requires": {"flags": ["__flag_b__"]}, "effects": [{"flag": "__efeito_b__"}]}
		]
	}
	GameManager.test_choices[unavailable_choice] = 0
	await game.runner._run_choice(unavailable_choice)
	t.check(not NarrativeManager.flags.has("choice_" + unavailable_choice) and not NarrativeManager.has_flag("__efeito_a__") and not NarrativeManager.has_flag("__efeito_b__"), "escolha sem opções disponíveis não altera progresso")
	NarrativeManager.choices_db.erase(unavailable_choice)
	GameManager.test_choices.erase(unavailable_choice)
	var malformed_choice := "__escolha_malformada_teste__"
	NarrativeManager.choices_db[malformed_choice] = {"options": ["inválida"]}
	await game.runner._run_choice(malformed_choice)
	t.check(not NarrativeManager.flags.has("choice_" + malformed_choice), "escolha malformada não altera progresso")
	NarrativeManager.choices_db.erase(malformed_choice)
	var o := game.room.find_object("gaveta")
	await game.runner.interact(o)
	t.check(InventoryManager.has_item("lanterna"), "interação: gaveta entrega lanterna")
	await game.runner.interact(o)
	t.check(InventoryManager.items.count("lanterna") == 1, "item não duplica ao interagir de novo")
	var door := game.room.find_object("porta")
	NarrativeManager.set_flag("x")
	InventoryManager.remove_item("lanterna")
	await game.runner.interact(door)
	t.check(game.room.id == "c1_quarto", "porta trancada sem lanterna")
	InventoryManager.add_item("lanterna")
	await game.runner.interact(door)
	t.check(game.room.id == "c1_corredor", "porta abre com lanterna e muda de sala")
	game.queue_free()
	await get_tree().process_frame

func _test_ambient_director() -> void:
	var arena := await TestHelpers.make_arena(self, "c1_quarto", Vector2i(5, 5))
	var room: Room = arena["room"]
	var player: Player = arena["player"]
	var solid_before := room.nav.solid.duplicate()
	var director := AmbientDirector.new()
	add_child(director)
	director.setup(room, player)
	t.check(director.particles != null and director.particles.amount >= 10, "atmosfera: partículas ambientais são criadas")
	SettingsManager.reduce_distortion = true
	director._on_settings_changed()
	t.check(not director.particles.emitting, "atmosfera: partículas respeitam redução de distorção")
	SettingsManager.reduce_distortion = false
	director._on_settings_changed()
	t.check(director.particles.emitting, "atmosfera: partículas voltam quando opção é desativada")
	t.check(room.nav.solid == solid_before, "atmosfera não altera colisões/navegação")
	director.queue_free()
	room.queue_free()
	player.queue_free()
	await get_tree().process_frame
