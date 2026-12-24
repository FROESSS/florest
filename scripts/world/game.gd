class_name Game
extends Node2D
## Cena de jogo: carrega salas, jogador, câmera, inimigos, UI, triggers, capturas e finais.

signal room_loaded(room_id: String)

var room: Room = null
var player: Player = null
var camera: Camera2D = null
var hud: HUD
var dialogue: DialogueUI
var puzzle: PuzzleUI
var book: BookUI
var memory: MemoryUI
var pause: PauseUI
var runner: EffectRunner
var ambient_director: AmbientDirector
var target: Interactable = null
var changing_room: bool = false
var spawned_enemies: Dictionary = {}
var _shake_t: float = 0.0
var _shake_amt: float = 0.0
var _capturing: bool = false
var _rng := RandomNumberGenerator.new()

const CLARA_LINES := [
	"Por aqui. Fique perto de mim.",
	"Ela não me procura. Só você.",
	"Nem tudo o que você lembra aconteceu.",
	"Eu conheço esta casa melhor do que ela.",
	"Escute o chão. Ele sempre avisa.",
]

func _ready() -> void:
	_rng.randomize()
	GameManager.world = self
	hud = HUD.new()
	dialogue = DialogueUI.new()
	puzzle = PuzzleUI.new()
	book = BookUI.new()
	memory = MemoryUI.new()
	pause = PauseUI.new()
	for n in [hud, dialogue, puzzle, book, memory, pause]:
		add_child(n)
	runner = EffectRunner.new()
	runner.game = self
	add_child(runner)
	NarrativeManager.flag_changed.connect(_on_flag_changed)
	book.use_item.connect(func(id: String) -> void:
		book._close()
		if player != null:
			player.start_heal(id))
	GameManager.player_captured.connect(_on_captured)
	var spawn := GameManager.last_spawn
	var use_pending := GameManager.has_pending_pos
	await load_room(GameManager.current_room, spawn, use_pending, false)
	if not GameManager.test_mode:
		await SceneManager.fade_in(0.6)
	if not NarrativeManager.has_flag("intro_shown") and GameManager.chapter == 1:
		NarrativeManager.set_flag("intro_shown", true)
		hud.show_hint(SettingsManager.controls_hint(), 12.0)

func _exit_tree() -> void:
	if GameManager.world == self:
		GameManager.world = null
		GameManager.player = null

func current_room_node() -> Node:
	return room

# ---------- Salas ----------

func load_room(room_id: String, spawn: String = "", use_pending: bool = false, fade: bool = true) -> void:
	if not NarrativeManager.rooms_db.has(room_id):
		push_error("Sala inexistente: " + room_id)
		return
	while changing_room:
		await get_tree().process_frame
	changing_room = true
	if fade and room != null:
		await SceneManager.fade_out(0.3)
	if ambient_director != null and is_instance_valid(ambient_director):
		ambient_director.queue_free()
		ambient_director = null
	if room != null:
		# queue_free() só remove a árvore no fim do frame; sincronize jogador e IA
		# antes de remover a sala para que o autosave preserve seus estados persistentes.
		if player != null and is_instance_valid(player):
			player._store()
		for enemy in room.enemies:
			if enemy is Resident and is_instance_valid(enemy):
				enemy.store_persistent_state()
		room.queue_free()
		room = null
		player = null
		camera = null
		target = null
	spawned_enemies.clear()
	GameManager.chasers.clear()
	room = Room.new()
	add_child(room)
	room.build(room_id)
	GameManager.current_room = room_id
	GameManager.last_spawn = spawn
	var spec_chapter := int(room.spec.get("chapter", GameManager.chapter))
	if spec_chapter != GameManager.chapter:
		GameManager.set_chapter(spec_chapter)
	player = Player.new()
	room.y_layer.add_child(player)
	GameManager.player = player
	var pos := room.spawn_position(spawn)
	if use_pending or GameManager.has_pending_pos:
		var p := GameManager.pending_pos
		if room.nav.is_free_point(p):
			pos = p
		GameManager.has_pending_pos = false
	player.position = pos
	GameManager.last_safe_pos = pos
	camera = Camera2D.new()
	player.add_child(camera)
	camera.position = Vector2(0, -10)
	_apply_camera_limits()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.make_current()
	camera.reset_smoothing()
	_spawn_enemies()
	spawn_clara()
	ambient_director = AmbientDirector.new()
	ambient_director.name = "AmbientDirector"
	add_child(ambient_director)
	ambient_director.setup(room, player)
	AudioManager.set_ambient(str(room.spec.get("ambient_sound", "amb_house")))
	hud.set_hidden(false)
	room_loaded.emit(room_id)
	if fade and not GameManager.test_mode:
		await SceneManager.fade_in(0.3)
	if not GameManager.is_chased():
		SaveManager.save_to("auto")
	# Mantém o bloqueio durante fade-in e autosave para impedir cargas sobrepostas.
	changing_room = false

func _apply_camera_limits() -> void:
	var ps := room.pixel_size()
	var vw := 640.0
	var vh := 360.0
	var l := 0.0
	var r := ps.x
	if ps.x < vw:
		l = -(vw - ps.x) / 2.0
		r = ps.x + (vw - ps.x) / 2.0
	var t := 0.0
	var b := ps.y
	if ps.y < vh:
		t = -(vh - ps.y) / 2.0
		b = ps.y + (vh - ps.y) / 2.0
	camera.limit_left = int(l)
	camera.limit_right = int(r)
	camera.limit_top = int(t)
	camera.limit_bottom = int(b)

func goto_chapter(n: int) -> void:
	var ch: Dictionary = NarrativeManager.chapters_db.get(n, {})
	if ch.is_empty():
		return
	await SceneManager.fade_out(0.9)
	AudioManager.set_ambient("")
	var prev := NarrativeManager.previous_chapter(n)
	if prev > 0 and not NarrativeManager.get_cutscene("chapter_end_%d" % prev).is_empty():
		NarrativeManager.set_flag("chapter_%d_done" % prev, true)
		await memory.play_cutscene("chapter_end_%d" % prev)
	GameManager.set_chapter(n)
	NarrativeManager.set_flag("chapter_%d_started" % n, true)
	await memory.play_cutscene("chapter_%d" % n)
	NarrativeManager.set_objective(str(ch.get("objective", "")))
	await load_room(str(ch["start_room"]), str(ch.get("start_spawn", "")), false, false)
	await SceneManager.fade_in(0.9)
	if str(ch.get("objective", "")) != "":
		hud.show_objective()
	GameManager.toast.emit(NarrativeManager.chapter_label(n) + " — " + str(ch.get("title", "")))
	if not GameManager.is_chased():
		SaveManager.save_to("auto")   # progresso salvo na virada de capítulo

# ---------- Entidades ----------

func _on_flag_changed(_id: String, _v: Variant) -> void:
	if room == null or changing_room:
		return
	room.refresh_dynamic()
	_spawn_enemies()

func _spawn_enemies() -> void:
	if room == null or player == null:
		return
	for e in room.spec.get("enemies", []):
		var eid := str(e.get("id", e.get("type", "e")))
		if spawned_enemies.has(eid):
			continue
		if not NarrativeManager.check(e.get("active_if", {})):
			continue
		if e.has("inactive_if") and NarrativeManager.check(e["inactive_if"]):
			continue
		spawned_enemies[eid] = true
		match str(e.get("type", "caretaker")):
			"caretaker":
				var c := Caretaker.new()
				room.y_layer.add_child(c)
				c.setup(room, player, e)
				room.enemies.append(c)
				if e.get("start_chase", false):
					c.last_known = player.position
					c._enter(Caretaker.S.CHASE)
			"resident":
				var r := Resident.new()
				room.y_layer.add_child(r)
				r.setup(room, player, e)
				room.enemies.append(r)

func force_chase() -> void:
	for en in room.enemies:
		if en is Caretaker and is_instance_valid(en):
			en.last_known = player.position
			en.awareness = 1.0
			en._enter(Caretaker.S.CHASE)

func spawn_clara() -> void:
	if room == null or player == null:
		return
	if not NarrativeManager.has_flag("clara_follows") or bool(room.spec.get("no_clara", false)):
		return
	if room.find_object("clara_follow") != null:
		return
	var tile := room.nav.cell_of(player.position + Vector2(-16, 0))
	tile = room.nav.nearest_free_cell(tile)
	var it := Interactable.new()
	room.y_layer.add_child(it)
	it.setup(room.id, {
		"id": "clara_follow", "kind": "npc", "style": "clara", "follow": true, "ghost": false,
		"tile": [tile.x, tile.y], "name": "Clara", "prompt": "Falar com",
		"effects": [{"clara_talk": true}],
	})
	room.objects.append(it)

func clara_talk() -> void:
	for entry in room.spec.get("clara_talk", []):
		var fid := "clara_said:%s:%s" % [room.id, str(entry.get("id", ""))]
		if NarrativeManager.has_flag(fid):
			continue
		if not NarrativeManager.check(entry.get("conditions", {})):
			continue
		NarrativeManager.set_flag(fid, true)
		await runner.run(entry.get("effects", []))
		return
	await dialogue.run([{"who": "Clara", "text": CLARA_LINES[_rng.randi() % CLARA_LINES.size()]}])

# ---------- Loop ----------

func _is_interactive(o: Interactable) -> bool:
	var s := o.spec
	return s.has("effects") or s.has("door") or s.get("hide", false) or s.get("push", false)

func _update_target() -> void:
	target = null
	if player.hiding:
		hud.set_prompt("Sair do esconderijo")
		return
	var probe := player.interaction_probe()
	var feet := player.position + Vector2(0, -4)
	var best_d := INF
	for o in room.objects:
		if not o.visible or not _is_interactive(o):
			continue
		var gr := o.rect.grow(8.0)
		if gr.has_point(probe) or gr.has_point(feet):
			var d := probe.distance_to(o.center())
			if d < best_d:
				best_d = d
				target = o
	hud.set_prompt(target.prompt() if target != null else "")

func _physics_process(delta: float) -> void:
	if room == null or player == null or changing_room or _capturing or runner.busy:
		return
	_update_target()
	_check_fx_zones()
	_check_triggers()
	if _shake_t > 0.0 and camera != null:
		_shake_t -= delta
		camera.offset = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).round() * _shake_amt
		if _shake_t <= 0.0:
			camera.offset = Vector2.ZERO

func _check_triggers() -> void:
	var cell := room.nav.cell_of(player.position)
	for o in room.objects:
		if o.visible and o.spec.has("hazard") and not player.hiding:
			var hid := "sprung_" + o.uid
			if NarrativeManager.has_flag(hid) or room.nav.cell_of(o.rect.get_center()) != cell:
				continue
			var hz: Dictionary = o.spec["hazard"]
			runner.run_trigger({"effects": [{"sfx": str(hz.get("sfx", "drop")), "db": 0}, {"hurt": int(hz.get("hurt", 1)), "source": "armadilha"}, {"text": str(hz.get("text", "Algo cede sob os meus pés!"))}]}, hid)
			return
	for t in room.spec.get("triggers", []):
		var tid := "trg:%s:%s" % [room.id, str(t.get("id", ""))]
		var once: bool = bool(t.get("once", true))
		if once and NarrativeManager.has_flag(tid):
			continue
		var r: Array = t["rect"]
		if cell.x < r[0] or cell.x >= r[0] + r[2] or cell.y < r[1] or cell.y >= r[1] + r[3]:
			continue
		if not NarrativeManager.check(t.get("conditions", {})):
			continue
		runner.run_trigger(t, tid)
		return

func shake(amount: float, dur: float) -> void:
	if SettingsManager.reduce_shake:
		return
	_shake_amt = amount
	_shake_t = dur

func _unhandled_input(event: InputEvent) -> void:
	if room == null or player == null or changing_room or _capturing or runner.busy:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_open_pause()
	elif event.is_action_pressed("inventory") and not player.hiding:
		get_viewport().set_input_as_handled()
		_open_book(false)
	elif event.is_action_pressed("ability_use") and not player.hiding:
		get_viewport().set_input_as_handled()
		var rr := EvolutionManager.use_selected()
		if not rr["ok"] and rr["reason"] == "recarregando":
			hud.show_toast("Recarregando (%.0f s)" % EvolutionManager.ready_in(EvolutionManager.selected))
	elif event.is_action_pressed("ability_cycle"):
		get_viewport().set_input_as_handled()
		EvolutionManager.cycle()
	elif event.is_action_pressed("heal") and not player.hiding:
		get_viewport().set_input_as_handled()
		var kit := player.best_kit()
		if kit == "":
			hud.show_toast(LocalizationManager.t("hud.no_kit"))
		else:
			player.start_heal(kit)
	elif event.is_action_pressed("journal") and not player.hiding:
		get_viewport().set_input_as_handled()
		_open_book(true)
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if player.hiding:
			player.exit_hide()
			hud.set_hidden(false)
		elif target != null:
			runner.interact(target)

func _open_pause() -> void:
	get_tree().paused = true
	pause.open()
	await pause.closed
	get_tree().paused = false

func _open_book(journal: bool) -> void:
	get_tree().paused = true
	if journal:
		book.open_journal(0)
	else:
		book.open_inventory()
	await book.closed
	get_tree().paused = false

# ---------- Captura e finais ----------

func _on_captured(by: String) -> void:
	if _capturing or GameManager.ended != "":
		return
	_capturing = true
	player.play_captured()
	AudioManager.play_sfx("thud")
	AudioManager.play_sfx("screech", -6.0)
	shake(3.0, 0.6)
	if not GameManager.test_mode:
		await get_tree().create_timer(1.0).timeout
	await SceneManager.fade_out(0.5)
	GameManager.set_flashlight(false)
	# Morte NÃO desfaz progresso (itens, documentos, puzzles, flags): só reposiciona Elias
	# no ponto de recuperação válido mais próximo, longe de inimigos, e reinicia os inimigos.
	var extra: Array = []
	for en in room.enemies:
		if is_instance_valid(en):
			extra.append(en.position)
	var rp := Recovery.choose(room, player.position, extra)
	GameManager.pending_pos = rp["pos"]
	GameManager.has_pending_pos = true
	GameManager.deaths += 1
	GameManager.world_state["deaths"] = GameManager.deaths
	# Persiste a recuperação antes de criar o novo Player; queue_free() do antigo
	# é adiado até o fim do frame e seu _exit_tree() não pode sobrescrever o save.
	player.recover_after_death()
	await load_room(GameManager.current_room, GameManager.last_spawn, true, false)
	_capturing = false
	await SceneManager.fade_in(0.5)
	GameManager.toast.emit(LocalizationManager.t("game.captured"))

func run_ending(ending_id: String) -> void:
	if GameManager.campaign_mode and GameManager.chapter <= 5 and NarrativeManager.chapters_db.has(201) and NarrativeManager.cutscenes_db.has("arc1_" + ending_id):
		await _arc1_transition(ending_id)
		return
	GameManager.ended = ending_id
	NarrativeManager.set_flag("ending_" + ending_id, true)
	_record_ending(ending_id)
	await SceneManager.fade_out(0.8)
	await memory.play_cutscene("ending_" + ending_id)
	await memory.play_cutscene("ending_credits")
	if not GameManager.test_mode:
		SceneManager.goto_menu()

## Campanha: a decisão do capítulo 5 vira a decisão da Parte I e leva ao capítulo 201 (os finais ficam na Sessão 11).
func _arc1_transition(ending_id: String) -> void:
	NarrativeManager.set_flag("arc1_" + ending_id, true)
	NarrativeManager.set_flag("arc1_done", true)
	await SceneManager.fade_out(0.8)
	await memory.play_cutscene("arc1_" + ending_id)
	await goto_chapter(201)

## Fim de sessão: exibe o cartão, salva o progresso e avança automaticamente para a próxima sessão disponível.
func run_session_end(n: int) -> void:
	NarrativeManager.set_flag("session_%d_done" % n, true)
	GameManager.session_ended = n
	await SceneManager.fade_out(0.8)
	await memory.play_cutscene("session_end_%d" % n)
	SaveManager.save_to("auto")
	var next_chapter := (n + 1) * 100 + 1
	if NarrativeManager.chapters_db.has(next_chapter):
		await goto_chapter(next_chapter)
	elif not GameManager.test_mode:
		SceneManager.goto_menu()

# ---------- Objetos empurráveis, zonas de efeito e câmera ----------

func push_object(o: Interactable) -> bool:
	var to := o.center() - player.position
	var d := Vector2i(1 if to.x > 0 else -1, 0) if absf(to.x) > absf(to.y) else Vector2i(0, 1 if to.y > 0 else -1)
	var delta := Vector2(d.x * 16, d.y * 16)
	var new_rect := Rect2(o.rect.position + delta, o.rect.size)
	var old_cells := {}
	var c0 := room.nav.cell_of(o.rect.position + Vector2(1, 1))
	var c1 := room.nav.cell_of(o.rect.end - Vector2(1, 1))
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			old_cells[Vector2i(x, y)] = true
	var n0 := room.nav.cell_of(new_rect.position + Vector2(1, 1))
	var n1 := room.nav.cell_of(new_rect.end - Vector2(1, 1))
	var ok := true
	for y in range(n0.y, n1.y + 1):
		for x in range(n0.x, n1.x + 1):
			var c := Vector2i(x, y)
			if room.nav.is_solid_cell(c) and not old_cells.has(c):
				ok = false
			if c.x < 1 or c.y < 2 or c.x > room.size_tiles.x - 2 or c.y > room.size_tiles.y - 2:
				ok = false
	for o2 in room.objects:
		if o2 != o and o2.visible and (o2.spec.has("door") or o2.spec.get("hide", false)) and o2.rect.grow(2.0).intersects(new_rect.grow(-1.0)):
			ok = false
	if new_rect.grow(2.0).has_point(player.position):
		ok = false
	if not ok:
		AudioManager.play_sfx("error", -8.0)
		hud.show_toast("Não se move.")
		return false
	o.position += delta
	o.rect.position += delta
	var pushed: Dictionary = GameManager.world_state.get("pushed", {})
	pushed[o.uid] = [int(o.rect.position.x / 16), int(o.rect.position.y / 16)]
	GameManager.world_state["pushed"] = pushed
	AudioManager.play_at("drag", o.center(), -4.0, "[Algo pesado é arrastado]")
	GameManager.emit_noise(o.center(), 90.0, "object")
	room.refresh_dynamic()
	var pt: Dictionary = o.spec.get("push_target", {})
	if not pt.is_empty():
		var tt: Array = pt["tile"]
		if int(o.rect.position.x / 16) == int(tt[0]) and int(o.rect.position.y / 16) == int(tt[1]):
			NarrativeManager.set_flag(str(pt["flag"]), true)
			hud.show_toast(str(pt.get("toast", "Algo encaixa no lugar.")))
	return true

## Câmera olha para outro ponto por alguns segundos (câmeras de vigilância, mirantes).
func peek(tile: Array, seconds: float) -> void:
	if GameManager.test_mode or camera == null:
		return
	var target := room.nav.center_of(Vector2i(int(tile[0]), int(tile[1])))
	var rel := target - player.position
	var tw := runner.create_tween()
	tw.tween_property(camera, "position", rel, 0.7)
	await tw.finished
	await get_tree().create_timer(seconds, true).timeout
	var tw2 := runner.create_tween()
	tw2.tween_property(camera, "position", Vector2(0, -10), 0.7)
	await tw2.finished

func _check_fx_zones() -> void:
	var smoke := false
	for z in room.spec.get("zones_fx", []):
		if str(z.get("kind", "")) != "smoke":
			continue
		if z.has("clears_if") and NarrativeManager.check(z["clears_if"]):
			continue
		var r: Array = z["rect"]
		if Rect2(r[0] * 16, r[1] * 16, r[2] * 16, r[3] * 16).has_point(player.position):
			smoke = true
	player.in_smoke = smoke

func _record_ending(ending_id: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://meta.cfg")
	cfg.set_value("endings", ending_id, true)
	cfg.save("user://meta.cfg")