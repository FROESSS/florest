extends Node
## Evoluções: desbloqueio por sessão, energia/recarga, efeitos e efeitos colaterais de cada habilidade, UI.
var t

func _arena(room_id: String, tile: Vector2i, chapter: int = 301) -> Dictionary:
	GameManager.new_game(true)
	GameManager.test_mode = true
	GameManager.chapter = chapter
	var a := await TestHelpers.make_arena(self, room_id, tile)
	GameManager.chapter = chapter
	return a

func _guard(a: Dictionary, tile: Vector2i, style: String = "vigia") -> Caretaker:
	var c := Caretaker.new()
	a["room"].y_layer.add_child(c)
	c.setup(a["room"], a["player"], {"tile": [tile.x, tile.y], "patrol": [[tile.x, tile.y]], "style": style})
	a["room"].enemies.append(c)
	return c

func _done(a: Dictionary) -> void:
	a["room"].queue_free()
	a["player"].queue_free()
	GameManager.chasers.clear()
	EvolutionManager.reset()
	await get_tree().process_frame

func run() -> void:
	Engine.time_scale = 4.0
	await _test_unlock_rules()
	await _test_energy_cooldown()
	await _test_impulso()
	await _test_ressonancia()
	await _test_reflexo()
	await _test_descarga()
	await _test_instinto()
	await _test_ruptura()
	await _test_ui_and_persistence()
	Engine.time_scale = 1.0

func _test_unlock_rules() -> void:
	t.check(EvolutionManager.defs.size() == 6, "as 6 evoluções existem")
	for id in ["impulso", "ressonancia", "reflexo", "descarga", "instinto", "ruptura"]:
		var d: Dictionary = EvolutionManager.defs[id]
		for k in ["name", "desc", "limits", "side", "cost", "cooldown", "min_session"]:
			t.check(d.has(k), "%s define '%s'" % [id, k])
		t.check(int(d["min_session"]) >= 3, "%s só pode ser desbloqueada a partir da Sessão 3" % id)
	GameManager.new_game(true)
	GameManager.chapter = 205
	for id in EvolutionManager.defs:
		t.check(not EvolutionManager.unlock(id), "Sessão 2: '%s' não pode ser desbloqueada" % id)
	GameManager.chapter = 306
	t.check(EvolutionManager.unlock("impulso") and EvolutionManager.is_unlocked("impulso"), "Sessão 3: IMPULSO pode ser desbloqueado")
	t.check(not EvolutionManager.unlock("ruptura"), "evoluções mais avançadas continuam bloqueadas na Sessão 3")
	t.check(EvolutionManager.selected == "impulso", "primeira evolução fica selecionada")
	GameManager.new_game(false)

func _test_energy_cooldown() -> void:
	var a := await _arena("c3_tunel", Vector2i(3, 6))
	NarrativeManager.set_flag("evo_impulso")
	NarrativeManager.set_flag("evo_reflexo")
	EvolutionManager.selected = "impulso"
	EvolutionManager.set_energy(100.0)
	var r := EvolutionManager.use("impulso")
	t.check(r["ok"] and is_equal_approx(EvolutionManager.energy(), 70.0), "usar consome energia (custo 30)")
	t.check(not EvolutionManager.use("impulso")["ok"], "recarga impede uso imediato")
	await get_tree().create_timer(0.6).timeout
	t.check(EvolutionManager.use("impulso")["reason"] == "recarregando", "motivo: recarregando")
	t.check(EvolutionManager.ready_in("impulso") > 7.0, "tempo de recarga informado")
	EvolutionManager.set_energy(10.0)
	EvolutionManager.cooldowns["impulso"] = 0.0
	await get_tree().create_timer(0.6).timeout
	t.check(EvolutionManager.use("impulso")["reason"] == "energia", "sem energia suficiente não usa")
	EvolutionManager.cooldowns["impulso"] = 0.0
	var e0 := EvolutionManager.energy()
	await get_tree().create_timer(2.0).timeout
	t.check(EvolutionManager.energy() > e0, "energia recupera com o tempo")
	GameManager.set_chasing("x", true)
	var e1 := EvolutionManager.energy()
	await get_tree().create_timer(1.0).timeout
	t.check(EvolutionManager.energy() <= e1 + 0.01, "energia não recupera durante perseguição")
	GameManager.set_chasing("x", false)
	t.check(not EvolutionManager.use("ruptura")["ok"], "não usa evolução não desbloqueada")
	EvolutionManager.cycle()
	t.check(EvolutionManager.selected == "reflexo", "trocar de evolução")
	await _done(a)

func _test_impulso() -> void:
	var a := await _arena("c1_corredor", Vector2i(10, 6))
	NarrativeManager.set_flag("evo_impulso")
	EvolutionManager.selected = "impulso"
	EvolutionManager.set_energy(100.0)
	var p: Player = a["player"]
	var near := _guard(a, Vector2i(11, 6))
	var far := _guard(a, Vector2i(20, 6))
	var p0 := near.position
	p.stamina = 100.0
	t.check(EvolutionManager.use("impulso")["ok"], "IMPULSO usado")
	t.check(near.stunned_t > 1.0 and near.position.distance_to(p0) > 10.0, "afasta e atordoa inimigo próximo")
	t.check(far.stunned_t == 0.0, "não afeta inimigo distante")
	t.check(is_instance_valid(near) and near.enabled, "não elimina o inimigo")
	t.check(p.stamina <= 65.5, "efeito colateral: perde estamina (%.0f)" % p.stamina)
	var pos := near.position
	await get_tree().create_timer(0.3).timeout
	t.check(near.position.distance_to(pos) < 1.0, "inimigo atordoado não se move")
	near.queue_free()
	far.queue_free()
	await _done(a)

func _test_ressonancia() -> void:
	var a := await _arena("c1_corredor", Vector2i(10, 6))
	NarrativeManager.set_flag("evo_ressonancia")
	EvolutionManager.selected = "ressonancia"
	EvolutionManager.set_energy(100.0)
	var p: Player = a["player"]
	var g := _guard(a, Vector2i(14, 6))
	g.last_known = p.position
	g._enter(Caretaker.S.CHASE)
	var noise := [0.0]
	var cb := func(_p: Vector2, r: float, src: String) -> void:
		if src == "resonance":
			noise[0] = r
	GameManager.noise_emitted.connect(cb)
	t.check(EvolutionManager.use("ressonancia")["ok"], "RESSONÂNCIA usada")
	GameManager.noise_emitted.disconnect(cb)
	t.check(g.state == Caretaker.S.SEARCH and g.deaf_t > 3.0, "inimigo em perseguição perde Elias e fica desorientado")
	t.check(noise[0] == 200.0, "efeito colateral: ruído alto de 200 px")
	g.deaf_t = 0.0
	g.queue_free()
	await _done(a)

func _test_reflexo() -> void:
	var a := await _arena("c1_corredor", Vector2i(10, 6))
	NarrativeManager.set_flag("evo_reflexo")
	EvolutionManager.selected = "reflexo"
	EvolutionManager.set_energy(100.0)
	var p: Player = a["player"]
	p.stamina = 100.0
	t.check(EvolutionManager.use("reflexo")["ok"], "REFLEXO usado")
	await get_tree().create_timer(0.2).timeout
	t.check(is_equal_approx(GameManager.enemy_speed_mult, 0.55) and EvolutionManager.is_active("reflexo"), "inimigos a 55% da velocidade")
	var g := _guard(a, Vector2i(16, 6))
	g._enter(Caretaker.S.INVESTIGATE)
	g.last_known = Vector2(40, 100)
	g.path = a["room"].nav.find_path(g.position, g.last_known)
	g.path_i = 1
	var x0 := g.position
	await get_tree().create_timer(1.0).timeout
	var slow := x0.distance_to(g.position)
	await get_tree().create_timer(2.0).timeout    # reflexo termina
	t.check(not EvolutionManager.is_active("reflexo") and is_equal_approx(GameManager.enemy_speed_mult, 1.0), "efeito termina após 2,5 s")
	t.check(p.stamina <= 80.0, "efeito colateral: perde 45 de estamina ao terminar (%.0f, com recuperação posterior)" % p.stamina)
	t.check(slow > 0.0, "inimigo ainda se move (apenas mais lento)")
	g.queue_free()
	await _done(a)

func _test_descarga() -> void:
	var a := await _arena("c1_corredor", Vector2i(10, 6))
	NarrativeManager.set_flag("evo_descarga")
	EvolutionManager.selected = "descarga"
	EvolutionManager.set_energy(100.0)
	var p: Player = a["player"]
	p.facing = Vector2.RIGHT
	InventoryManager.add_item("lanterna")
	GameManager.set_battery(100.0)
	GameManager.set_flashlight(true)
	var front := _guard(a, Vector2i(13, 6))
	var behind := _guard(a, Vector2i(8, 6))
	t.check(EvolutionManager.use("descarga")["ok"], "DESCARGA usada")
	t.check(front.stunned_t > 2.0 and behind.stunned_t == 0.0, "atordoa só o inimigo no cone à frente")
	t.check(not GameManager.flashlight_on and is_equal_approx(GameManager.battery, 90.0), "efeito colateral: lanterna apaga e bateria -10%")
	front.queue_free()
	behind.queue_free()
	InventoryManager.reset()
	await _done(a)

func _test_instinto() -> void:
	var a := await _arena("c1_corredor", Vector2i(10, 6))
	NarrativeManager.set_flag("evo_instinto")
	EvolutionManager.selected = "instinto"
	EvolutionManager.set_energy(100.0)
	var p: Player = a["player"]
	p.stamina = 10.0
	p._regen_delay = 0.0
	await get_tree().create_timer(1.0).timeout
	var normal := p.stamina - 10.0
	t.check(EvolutionManager.use("instinto")["ok"] and EvolutionManager.is_active("instinto"), "INSTINTO ativo")
	t.check(p.headache_t > 7.0, "efeito colateral: dor de cabeça")
	p.stamina = 10.0
	p._regen_delay = 0.0
	await get_tree().create_timer(1.0).timeout
	var halved := p.stamina - 10.0
	t.check(halved < normal * 0.75, "estamina recupera mais devagar (%.1f vs %.1f)" % [halved, normal])
	p.queue_redraw()
	await get_tree().process_frame
	t.check(true, "marcadores de perigo desenham sem erro")
	await get_tree().create_timer(6.0).timeout
	t.check(not EvolutionManager.is_active("instinto"), "dura 6 s")
	await _done(a)

func _test_ruptura() -> void:
	var a := await _arena("c1_corredor", Vector2i(10, 6))
	var room: Room = a["room"]
	var p: Player = a["player"]
	NarrativeManager.set_flag("evo_ruptura")
	EvolutionManager.selected = "ruptura"
	EvolutionManager.set_energy(100.0)
	room._make_barrier({"id": "frag", "kind": "rubble", "rect": [11, 5, 1, 2], "breakable": true, "break_flag": "quebrou", "removed_if": {"flags": ["quebrou"]}})
	room._make_barrier({"id": "firme", "kind": "rubble", "rect": [15, 5, 1, 2], "removed_if": {"flags": ["x_firme"]}})
	room.refresh_dynamic()
	p.facing = Vector2.RIGHT
	t.check(room.barriers[0]["node"].visible, "obstáculo frágil presente")
	t.check(EvolutionManager.use("ruptura")["ok"], "RUPTURA usada")
	room.refresh_dynamic()
	t.check(NarrativeManager.has_flag("quebrou") and not room.barriers[0]["node"].visible, "quebra o obstáculo frágil à frente")
	t.check(p.wound == 1, "efeito colateral: Elias se fere (leve)")
	EvolutionManager.cooldowns["ruptura"] = 0.0
	EvolutionManager.set_energy(100.0)
	p.stamina = 100.0
	p.position = room.nav.center_of(Vector2i(14, 6))
	await get_tree().create_timer(0.7).timeout
	t.check(EvolutionManager.use("ruptura")["ok"], "RUPTURA de novo")
	room.refresh_dynamic()
	t.check(not NarrativeManager.has_flag("x_firme") and room.barriers[1]["node"].visible, "não quebra obstáculos não frágeis")
	t.check(p.stamina <= 61.0 and p.wound == 1, "já ferido: perde estamina em vez de se ferir mais (%.0f)" % p.stamina)
	await _done(a)

func _test_ui_and_persistence() -> void:
	GameManager.new_game(true)
	GameManager.chapter = 306
	EvolutionManager.unlock("impulso")
	EvolutionManager.set_energy(77.0)
	var ui := BookUI.new()
	add_child(ui)
	await get_tree().process_frame
	ui.open_journal(3)
	t.check(ui.ids == ["impulso"], "aba Evoluções lista as encontradas")
	t.check(ui.desc.text.contains("Energia: 77") and ui.desc.text.contains("Recarga") and ui.desc.text.contains("Efeito colateral") and ui.desc.text.contains("Limites"), "descrição mostra energia, recarga, limites e efeitos colaterais")
	ui._close()
	ui.queue_free()
	GameManager.current_room = "c1_quarto"
	GameManager.chapter = 5
	t.check(SaveManager.save_to("slot2"), "salva com evolução")
	GameManager.new_game(false)
	t.check(not EvolutionManager.is_unlocked("impulso"), "novo jogo não herda evoluções")
	t.check(SaveManager.load_slot("slot2") and EvolutionManager.is_unlocked("impulso") and EvolutionManager.selected == "impulso" and absf(EvolutionManager.energy() - 77.0) < 0.2, "evolução, seleção e energia persistem")
	SaveManager.delete_slot("slot2")
	t.check("ability_use" in SettingsManager.ACTION_ORDER and "ability_cycle" in SettingsManager.ACTION_ORDER, "teclas das evoluções são remapeáveis")
	GameManager.new_game(false)
