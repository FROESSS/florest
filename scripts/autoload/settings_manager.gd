extends Node
## Configurações persistentes (user://settings.cfg), mapa de entradas e barramentos de áudio.

signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"
const BASE_W := 640
const BASE_H := 360

var volume_master: float = 0.9
var volume_music: float = 0.8
var volume_sfx: float = 0.9
var volume_ambient: float = 0.8
var fullscreen: bool = false
var window_scale: int = 2          # 1..4 (múltiplos inteiros de 640x360)
var subtitles: bool = true
var reduce_flashes: bool = false
var reduce_shake: bool = false
var reduce_distortion: bool = false
var language: String = "pt-BR"
var walk_speed: float = 70.0       # px/s (configurável em settings.cfg)
var run_speed: float = 125.0

const ACTION_ORDER := ["move_up", "move_down", "move_left", "move_right", "interact", "run", "flashlight", "inventory", "journal", "heal", "ability_use", "ability_cycle", "pause"]
const ACTION_LABELS := {
	"move_up": "Mover para cima", "move_down": "Mover para baixo", "move_left": "Mover para a esquerda",
	"move_right": "Mover para a direita", "interact": "Interagir / confirmar", "run": "Correr",
	"flashlight": "Lanterna", "inventory": "Inventário", "journal": "Diário", "heal": "Usar kit médico", "ability_use": "Usar evolução", "ability_cycle": "Trocar evolução", "pause": "Pausa / voltar",
}
const DEFAULT_BINDINGS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_E, KEY_NONE], "run": [KEY_SHIFT, KEY_NONE], "flashlight": [KEY_F, KEY_NONE],
	"inventory": [KEY_TAB, KEY_NONE], "journal": [KEY_J, KEY_NONE], "heal": [KEY_H, KEY_NONE], "ability_use": [KEY_Q, KEY_NONE], "ability_cycle": [KEY_R, KEY_NONE],
	"pause": [KEY_ESCAPE, KEY_NONE],
}
const RESERVED_KEYS := [KEY_ESCAPE]    # Esc fica sempre para "pausa/voltar"
const GAMEPAD_BUTTONS := {
	"interact": JOY_BUTTON_A, "heal": JOY_BUTTON_B, "inventory": JOY_BUTTON_X, "flashlight": JOY_BUTTON_Y,
	"journal": JOY_BUTTON_BACK, "run": JOY_BUTTON_LEFT_SHOULDER, "ability_use": JOY_BUTTON_RIGHT_SHOULDER,
	"ability_cycle": JOY_BUTTON_LEFT_STICK, "pause": JOY_BUTTON_START,
	"move_up": JOY_BUTTON_DPAD_UP, "move_down": JOY_BUTTON_DPAD_DOWN,
	"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
}
const GAMEPAD_HINTS := {
	"interact": "A", "heal": "B", "inventory": "X", "flashlight": "Y", "journal": "Back",
	"run": "LB", "ability_use": "RB", "ability_cycle": "L3", "pause": "Start",
	"move_up": "D-pad ↑", "move_down": "D-pad ↓", "move_left": "D-pad ←", "move_right": "D-pad →",
}
const PAD_BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad ↑", JOY_BUTTON_DPAD_DOWN: "D-pad ↓",
	JOY_BUTTON_DPAD_LEFT: "D-pad ←", JOY_BUTTON_DPAD_RIGHT: "D-pad →",
	JOY_BUTTON_MISC1: "Share", JOY_BUTTON_PADDLE1: "Paddle 1", JOY_BUTTON_PADDLE2: "Paddle 2",
	JOY_BUTTON_PADDLE3: "Paddle 3", JOY_BUTTON_PADDLE4: "Paddle 4", JOY_BUTTON_TOUCHPAD: "Touchpad",
}
const PAD_AXIS_NAMES := {
	JOY_AXIS_LEFT_X: "L. stick X", JOY_AXIS_LEFT_Y: "L. stick Y",
	JOY_AXIS_RIGHT_X: "R. stick X", JOY_AXIS_RIGHT_Y: "R. stick Y",
	JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT",
}

var bindings: Dictionary = {}
var pad_bindings: Dictionary = {}          # ação -> [tecla principal, tecla alternativa] (physical keycodes)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset_bindings(false)
	_register_inputs()
	_ensure_buses()
	load_settings()
	apply_bindings()
	apply()

func _register_inputs() -> void:
	for action in ACTION_ORDER:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	# W/S/A/D também navegam nos menus (independente do remapeamento do jogo)
	for pair in [["ui_up", KEY_W], ["ui_down", KEY_S], ["ui_left", KEY_A], ["ui_right", KEY_D]]:
		var ev2 := InputEventKey.new()
		ev2.physical_keycode = pair[1]
		InputMap.action_add_event(pair[0], ev2)

func reset_bindings(apply_now: bool = true) -> void:
	bindings.clear()
	pad_bindings.clear()
	for a in ACTION_ORDER:
		bindings[a] = (DEFAULT_BINDINGS[a] as Array).duplicate()
		pad_bindings[a] = [int(GAMEPAD_BUTTONS[a]), JOY_BUTTON_INVALID]
	if apply_now:
		apply_bindings()

## Reconstrói o InputMap a partir de `bindings`.
func apply_bindings() -> void:
	for action in ACTION_ORDER:
		InputMap.action_erase_events(action)
		for k in bindings[action]:
			if int(k) != KEY_NONE:
				var ev := InputEventKey.new()
				ev.physical_keycode = int(k)
				InputMap.action_add_event(action, ev)
	_apply_gamepad_bindings()

## Mapeamento padrão de gamepad independente do remapeamento do teclado.
## Analógico esquerdo e D-pad funcionam simultaneamente.
func _apply_gamepad_bindings() -> void:
	for action in ACTION_ORDER:
		for old_event in InputMap.action_get_events(action):
			if old_event is InputEventJoypadButton or old_event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, old_event)
	for ui_action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_cancel"]:
		for old_event in InputMap.action_get_events(ui_action):
			if old_event is InputEventJoypadButton or old_event is InputEventJoypadMotion:
				InputMap.action_erase_event(ui_action, old_event)
	for pair in [["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0], ["move_up", JOY_AXIS_LEFT_Y, -1.0], ["move_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var motion := InputEventJoypadMotion.new()
		motion.device = -1
		motion.axis = pair[1]
		motion.axis_value = pair[2]
		InputMap.action_add_event(str(pair[0]), motion)
	for action in ACTION_ORDER:
		for binding_value in pad_bindings.get(action, [JOY_BUTTON_INVALID, JOY_BUTTON_INVALID]):
			var binding_index := int(binding_value)
			if binding_index == JOY_BUTTON_INVALID:
				continue
			if binding_index <= -2:
				var encoded_axis := -2 - binding_index
				var motion := InputEventJoypadMotion.new()
				motion.device = -1
				motion.axis = encoded_axis / 2
				motion.axis_value = -1.0 if encoded_axis % 2 == 0 else 1.0
				InputMap.action_add_event(str(action), motion)
			else:
				var button := InputEventJoypadButton.new()
				button.device = -1
				button.button_index = binding_index
				InputMap.action_add_event(str(action), button)
	# Navegação nativa de menus, inventário e diálogos.
	for pair in [["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN], ["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT], ["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var event := InputEventJoypadButton.new()
		event.device = -1
		event.button_index = pair[1]
		InputMap.action_add_event(str(pair[0]), event)
	for pair in [["ui_left", JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_AXIS_LEFT_X, 1.0], ["ui_up", JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var motion := InputEventJoypadMotion.new()
		motion.device = -1
		motion.axis = pair[1]
		motion.axis_value = pair[2]
		InputMap.action_add_event(str(pair[0]), motion)

func pad_button_name(button_index: int) -> String:
	if button_index == JOY_BUTTON_INVALID:
		return "—"
	if button_index <= -2:
		var encoded_axis := -2 - button_index
		var axis_index := encoded_axis / 2
		var direction := "−" if encoded_axis % 2 == 0 else "+"
		return "%s %s" % [PAD_AXIS_NAMES.get(axis_index, "Eixo %d" % axis_index), direction]
	return str(PAD_BUTTON_NAMES.get(button_index, "Botão %d" % button_index))

func action_hint(action: String) -> String:
	var key := key_name(action)
	if Input.get_connected_joypads().is_empty():
		return key
	var pad := pad_button_name(int(pad_bindings.get(action, [JOY_BUTTON_INVALID])[0]))
	return key + " / " + pad if key != "—" else pad

func find_pad_conflict(button_index: int, except_action: String) -> String:
	for action in ACTION_ORDER:
		if action == except_action:
			continue
		if button_index in pad_bindings.get(action, []):
			return action
	return ""

func rebind_pad(action: String, slot: int, button_index: int, swap: bool = false) -> Dictionary:
	if not pad_bindings.has(action) or slot < 0 or slot > 1:
		return {"ok": false, "conflict": "", "reason": "ação inválida"}
	if button_index <= -2:
		var encoded_axis := -2 - button_index
		if encoded_axis < 0 or encoded_axis >= JOY_AXIS_MAX * 2:
			return {"ok": false, "conflict": "", "reason": "eixo inválido"}
	elif button_index < 0 or button_index >= JOY_BUTTON_MAX:
		return {"ok": false, "conflict": "", "reason": "botão inválido"}
	var arr: Array = pad_bindings[action]
	if arr[slot] == button_index:
		return {"ok": true, "conflict": "", "reason": "igual"}
	if arr[1 - slot] == button_index:
		return {"ok": false, "conflict": action, "reason": "mesma ação"}
	var other := find_pad_conflict(button_index, action)
	if other != "" and not swap:
		return {"ok": false, "conflict": other, "reason": "conflito"}
	var old: int = int(arr[slot])
	if other != "":
		var other_arr: Array = pad_bindings[other]
		var other_slot := other_arr.find(button_index)
		if old == JOY_BUTTON_INVALID and other_arr[1 - other_slot] == JOY_BUTTON_INVALID:
			return {"ok": false, "conflict": other, "reason": "deixaria outra ação sem botão"}
		other_arr[other_slot] = old
	arr[slot] = button_index
	for a in ACTION_ORDER:
		var current: Array = pad_bindings[a]
		if current[0] == JOY_BUTTON_INVALID and current[1] != JOY_BUTTON_INVALID:
			current[0] = current[1]
			current[1] = JOY_BUTTON_INVALID
	apply_bindings()
	return {"ok": true, "conflict": other, "reason": ""}

func key_name(action: String, slot: int = -1) -> String:
	var arr: Array = bindings.get(action, [])
	var keys: Array = []
	if slot >= 0:
		keys = [arr[slot]] if slot < arr.size() else []
	else:
		for k in arr:
			if int(k) != KEY_NONE:
				keys.append(k)
	if keys.is_empty() or int(keys[0]) == KEY_NONE:
		return "—"
	return _keycode_text(int(keys[0]))

static func _keycode_text(k: int) -> String:
	var s := ""
	if DisplayServer.get_name() != "headless":
		s = OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k as Key))
	if s == "":
		s = OS.get_keycode_string(k as Key)
	return s if s != "" else str(k)

## Ação que já usa esta tecla (diferente de `except_action`), ou "".
func find_conflict(keycode: int, except_action: String) -> String:
	for a in ACTION_ORDER:
		if a == except_action:
			continue
		if keycode in bindings[a]:
			return a
	return ""

## Tenta atribuir. Retorna {"ok": bool, "conflict": String, "reason": String}.
## Se houver conflito e swap=false, nada muda (a UI informa e pergunta). Com swap=true, as ações trocam de tecla.
func rebind(action: String, slot: int, keycode: int, swap: bool = false) -> Dictionary:
	if not bindings.has(action) or slot < 0 or slot > 1:
		return {"ok": false, "conflict": "", "reason": "ação inválida"}
	if keycode in RESERVED_KEYS and action != "pause":
		return {"ok": false, "conflict": "", "reason": "reservada"}
	if keycode <= KEY_NONE:
		return {"ok": false, "conflict": "", "reason": "tecla inválida"}
	var arr: Array = bindings[action]
	if arr[slot] == keycode:
		return {"ok": true, "conflict": "", "reason": "igual"}
	if arr[1 - slot] == keycode:
		return {"ok": false, "conflict": action, "reason": "mesma ação"}
	var other := find_conflict(keycode, action)
	if other != "" and not swap:
		return {"ok": false, "conflict": other, "reason": "conflito"}
	var old: int = arr[slot]
	if other != "":
		var oarr: Array = bindings[other]
		var oslot: int = oarr.find(keycode)
		# a outra ação recebe a tecla antiga; se estiver vazia, ela ficaria sem tecla principal: impedimos
		if old == KEY_NONE and (oarr[1 - oslot] == KEY_NONE):
			return {"ok": false, "conflict": other, "reason": "deixaria '%s' sem tecla" % other}
		oarr[oslot] = old
	arr[slot] = keycode
	# toda ação precisa ter ao menos uma tecla: se a principal ficou vazia, move a alternativa
	for a in ACTION_ORDER:
		var ar: Array = bindings[a]
		if ar[0] == KEY_NONE and ar[1] != KEY_NONE:
			ar[0] = ar[1]
			ar[1] = KEY_NONE
	apply_bindings()
	return {"ok": true, "conflict": other, "reason": ""}

func clear_alternate(action: String) -> void:
	var arr: Array = bindings[action]
	arr[1] = KEY_NONE
	apply_bindings()

func controls_hint() -> String:
	return "%s/%s: mover · %s: correr · %s: interagir · %s: lanterna · %s: inventário · %s: diário · %s: kit · %s: pausa" % [
		key_name("move_up", 0) + key_name("move_left", 0) + key_name("move_down", 0) + key_name("move_right", 0), "Setas" if bindings["move_up"][1] == KEY_UP else "alt.",
		key_name("run"), key_name("interact"), key_name("flashlight"), key_name("inventory"), key_name("journal"), key_name("heal"), key_name("pause")]

func _ensure_buses() -> void:
	for bus_name in ["Music", "SFX", "Ambient"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

func _db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)

func apply() -> void:
	var map := {"Master": volume_master, "Music": volume_music, "SFX": volume_sfx, "Ambient": volume_ambient}
	for b in map:
		var i := AudioServer.get_bus_index(b)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, _db(map[b]))
	if DisplayServer.get_name() != "headless":
		if fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var s := clampi(window_scale, 1, 4)
			DisplayServer.window_set_size(Vector2i(BASE_W * s, BASE_H * s))
			var scr := DisplayServer.screen_get_size()
			DisplayServer.window_set_position((scr - Vector2i(BASE_W * s, BASE_H * s)) / 2)
	settings_changed.emit()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in ["volume_master", "volume_music", "volume_sfx", "volume_ambient", "fullscreen", "window_scale",
			"subtitles", "reduce_flashes", "reduce_shake", "reduce_distortion", "language", "walk_speed", "run_speed"]:
		cfg.set_value("settings", k, get(k))
	for a in ACTION_ORDER:
		cfg.set_value("controls", a, (bindings[a] as Array).duplicate())
		cfg.set_value("gamepad", a, (pad_bindings[a] as Array).duplicate())
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for k in ["volume_master", "volume_music", "volume_sfx", "volume_ambient", "fullscreen", "window_scale",
			"subtitles", "reduce_flashes", "reduce_shake", "reduce_distortion", "language", "walk_speed", "run_speed"]:
		if cfg.has_section_key("settings", k):
			var v = cfg.get_value("settings", k)
			var cur = get(k)
			if typeof(v) == typeof(cur) or (typeof(cur) == TYPE_FLOAT and typeof(v) == TYPE_INT):
				set(k, v)
	_load_bindings(cfg)
	_load_pad_bindings(cfg)
	apply_bindings()
	_normalize_settings()

## Lê os controles salvos; qualquer inconsistência (tipo, duplicata, ação sem tecla) volta ao padrão.
func _normalize_settings() -> void:
	volume_master = clampf(volume_master if is_finite(volume_master) else 0.9, 0.0, 1.0)
	volume_music = clampf(volume_music if is_finite(volume_music) else 0.8, 0.0, 1.0)
	volume_sfx = clampf(volume_sfx if is_finite(volume_sfx) else 0.9, 0.0, 1.0)
	volume_ambient = clampf(volume_ambient if is_finite(volume_ambient) else 0.8, 0.0, 1.0)
	window_scale = clampi(window_scale, 1, 4)
	walk_speed = clampf(walk_speed if is_finite(walk_speed) else 70.0, 30.0, 140.0)
	run_speed = maxf(walk_speed, clampf(run_speed if is_finite(run_speed) else 125.0, 60.0, 220.0))

func _load_bindings(cfg: ConfigFile) -> void:
	if not cfg.has_section("controls"):
		return
	var loaded := {}
	var used := {}
	for a in ACTION_ORDER:
		var v = cfg.get_value("controls", a, null)
		if not (v is Array) or (v as Array).size() != 2:
			return reset_bindings(false)
		var pair: Array = []
		for k in v:
			if typeof(k) != TYPE_INT:
				return reset_bindings(false)
			if int(k) < KEY_NONE:
				return reset_bindings(false)
			pair.append(int(k))
		if pair[0] == KEY_NONE:
			return reset_bindings(false)
		for k in pair:
			if k != KEY_NONE:
				if used.has(k) or (k in RESERVED_KEYS and a != "pause"):
					return reset_bindings(false)
				used[k] = true
		loaded[a] = pair
	bindings = loaded
	apply_bindings()

## Lê os botões salvos. Configurações antigas recebem o mapeamento padrão.
func _load_pad_bindings(cfg: ConfigFile) -> void:
	if not cfg.has_section("gamepad"):
		return
	var loaded := {}
	var used := {}
	for action in ACTION_ORDER:
		var value = cfg.get_value("gamepad", action, null)
		if not (value is Array) or (value as Array).size() != 2:
			_reset_pad_bindings()
			return
		var pair: Array = []
		for button in value:
			if typeof(button) != TYPE_INT:
				_reset_pad_bindings()
				return
			var index := int(button)
			if index <= -2:
				var encoded_axis := -2 - index
				if encoded_axis < 0 or encoded_axis >= JOY_AXIS_MAX * 2:
					_reset_pad_bindings()
					return
			elif index != JOY_BUTTON_INVALID and (index < 0 or index >= JOY_BUTTON_MAX):
				_reset_pad_bindings()
				return
			if index != JOY_BUTTON_INVALID:
				if used.has(index):
					_reset_pad_bindings()
					return
				used[index] = true
			pair.append(index)
		if pair[0] == JOY_BUTTON_INVALID:
			_reset_pad_bindings()
			return
		loaded[action] = pair
	pad_bindings = loaded

func _reset_pad_bindings() -> void:
	pad_bindings.clear()
	for action in ACTION_ORDER:
		pad_bindings[action] = [int(GAMEPAD_BUTTONS[action]), JOY_BUTTON_INVALID]
