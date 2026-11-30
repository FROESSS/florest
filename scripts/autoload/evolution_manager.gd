extends Node
## Evoluções de Elias: IMPULSO, RESSONÂNCIA, REFLEXO, DESCARGA, INSTINTO, RUPTURA.
## Energia limitada, recarga, efeitos colaterais; nenhuma evolução pode ser desbloqueada na Sessão 2.

signal unlocked(id: String)
signal used(id: String)

const ENERGY_MAX := 100.0
const ENERGY_REGEN := 3.5
const ORDER := ["impulso", "ressonancia", "reflexo", "descarga", "instinto", "ruptura"]

var defs: Dictionary = {}
var cooldowns: Dictionary = {}
var active: Dictionary = {}          # id -> tempo restante
var selected: String:
	get:
		return str(GameManager.player_state.get("evo_selected", ""))
	set(v):
		GameManager.player_state["evo_selected"] = v
var _pending_after: Dictionary = {}  # efeitos colaterais ao terminar

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var f := FileAccess.open("res://data/evolutions.json", FileAccess.READ)
	if f != null:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			defs = d

func reset() -> void:
	cooldowns.clear()
	active.clear()
	_pending_after.clear()

func energy() -> float:
	return float(GameManager.player_state.get("energy", ENERGY_MAX))

func set_energy(v: float) -> void:
	GameManager.player_state["energy"] = clampf(v, 0.0, ENERGY_MAX)

func is_unlocked(id: String) -> bool:
	return NarrativeManager.has_flag("evo_" + id)

func unlocked_list() -> Array:
	var out: Array = []
	for id in ORDER:
		if is_unlocked(id):
			out.append(id)
	return out

func can_unlock(id: String) -> bool:
	if not defs.has(id):
		return false
	return NarrativeManager.session_of(GameManager.chapter) >= int(defs[id].get("min_session", 3))

func unlock(id: String) -> bool:
	if not can_unlock(id):
		return false          # p.ex. qualquer tentativa na Sessão 2
	if is_unlocked(id):
		return true
	NarrativeManager.set_flag("evo_" + id, true)
	if selected == "":
		selected = id
	GameManager.toast.emit("Nova evolução: %s" % defs[id]["name"])
	unlocked.emit(id)
	return true

func cycle() -> void:
	var l := unlocked_list()
	if l.is_empty():
		return
	var i := l.find(selected)
	selected = l[(i + 1) % l.size()]
	AudioManager.play_sfx("ui_move", -8.0)
	GameManager.toast.emit("Evolução: %s" % defs[selected]["name"])

func is_active(id: String) -> bool:
	return active.get(id, 0.0) > 0.0

func ready_in(id: String) -> float:
	return maxf(0.0, float(cooldowns.get(id, 0.0)))

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	for id in cooldowns.keys():
		cooldowns[id] = maxf(0.0, cooldowns[id] - delta)
	for id in active.keys():
		active[id] -= delta
		if active[id] <= 0.0:
			active.erase(id)
			_finish(id)
	if GameManager.player != null and is_instance_valid(GameManager.player) and not GameManager.is_chased() and not unlocked_list().is_empty():
		set_energy(energy() + ENERGY_REGEN * delta)
	GameManager.enemy_speed_mult = 0.55 if is_active("reflexo") else 1.0

func _finish(id: String) -> void:
	var p = GameManager.player
	if p == null or not is_instance_valid(p):
		return
	if id == "reflexo":
		p.stamina = maxf(0.0, p.stamina - 45.0)
		p.exhausted = p.stamina <= 0.0

func use_selected() -> Dictionary:
	return use(selected)

## Retorna {"ok": bool, "reason": String}.
func use(id: String) -> Dictionary:
	var p = GameManager.player
	if id == "" or not defs.has(id) or not is_unlocked(id):
		return {"ok": false, "reason": "sem evolução"}
	if p == null or not is_instance_valid(p) or p.captured or p.hiding or p.heal_t > 0.0 or p.stun_t > 0.0:
		return {"ok": false, "reason": "indisponível"}
	var d: Dictionary = defs[id]
	if ready_in(id) > 0.0:
		return {"ok": false, "reason": "recarregando"}
	if energy() < float(d["cost"]):
		AudioManager.play_sfx("error", -8.0, "[Sem energia]")
		return {"ok": false, "reason": "energia"}
	set_energy(energy() - float(d["cost"]))
	cooldowns[id] = float(d["cooldown"])
	var room: Room = _room_of(p)
	match id:
		"impulso": _impulso(p, room)
		"ressonancia": _ressonancia(p, room)
		"reflexo": active["reflexo"] = float(d["duration"])
		"descarga": _descarga(p, room)
		"instinto":
			active["instinto"] = float(d["duration"])
			p.headache_t = 8.0
		"ruptura": _ruptura(p, room)
	AudioManager.play_sfx("thud", -10.0)
	used.emit(id)
	return {"ok": true, "reason": ""}

func _room_of(p) -> Room:
	if GameManager.world != null and GameManager.world.room != null:
		return GameManager.world.room
	var n = p.get_parent()
	while n != null and not (n is Room):
		n = n.get_parent()
	return n as Room

func _enemies(room: Room) -> Array:
	var out: Array = []
	if room == null:
		return out
	for e in room.enemies:
		if is_instance_valid(e) and e.visible:
			out.append(e)
	return out

func _impulso(p, room: Room) -> void:
	for e in _enemies(room):
		var to: Vector2 = e.position - p.position
		if to.length() <= 72.0:
			e.push(to.normalized(), 28.0)
			e.stun(1.2)
	p.stamina = maxf(0.0, p.stamina - 35.0)
	p.stun_t = 0.5
	if GameManager.world != null:
		GameManager.world.shake(2.0, 0.25)

func _ressonancia(p, room: Room) -> void:
	for e in _enemies(room):
		if e.position.distance_to(p.position) <= 150.0:
			e.disorient(4.0)
	GameManager.emit_noise(p.global_position, 200.0, "resonance")   # efeito colateral: atrai quem está longe
	AudioManager.play_sfx("whisper", -4.0, "[Pulso de ressonância]")

func _descarga(p, room: Room) -> void:
	for e in _enemies(room):
		var to: Vector2 = e.position - p.position
		if to.length() <= 90.0 and absf(rad_to_deg(p.facing.angle_to(to))) <= 40.0:
			e.stun(2.5)
	if room != null:
		for o in room.objects:
			if o.visible and o.spec.has("on_discharge") and o.center().distance_to(p.position) <= 60.0:
				if GameManager.world != null:
					GameManager.world.runner.run_trigger({"effects": o.spec["on_discharge"]}, "dis_" + o.uid + "_" + str(Time.get_ticks_msec()))
	GameManager.set_flashlight(false)
	GameManager.set_battery(GameManager.battery - 10.0)
	AudioManager.play_sfx("alarm", -10.0, "[Descarga elétrica]")

func _ruptura(p, room: Room) -> void:
	var broke := false
	if room != null:
		for b in room.barriers:
			var sp: Dictionary = b["spec"]
			if not sp.get("breakable", false) or not b["node"].visible:
				continue
			var r: Array = sp["rect"]
			var rect := Rect2(int(r[0]) * 16, int(r[1]) * 16, int(r[2]) * 16, int(r[3]) * 16)
			var probe: Vector2 = p.position + p.facing * 20.0
			if rect.grow(20.0).has_point(probe):
				NarrativeManager.set_flag(str(sp["break_flag"]), true)
				broke = true
	AudioManager.play_sfx("drop", 0.0, "[Algo se quebra]")
	if p.wound == 0:
		p.hurt(1, "ruptura")
	else:
		p.stamina = maxf(0.0, p.stamina - 40.0)
	if broke:
		GameManager.toast.emit("O obstáculo se rompe.")
