extends Node
## Salvamento versionado e validado em user://, com substituição transacional e recuperação por backup.

const SAVE_DIR := "user://saves/"
const VERSION := 2
const SLOTS := ["auto", "slot1", "slot2", "slot3"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

func path_for(slot: String) -> String:
	return SAVE_DIR + slot + ".json"

func build_state() -> Dictionary:
	# Salvar no meio da sala também captura a proteção restante do Morador.
	if GameManager.world != null and is_instance_valid(GameManager.world) and GameManager.world.room != null:
		for enemy in GameManager.world.room.enemies:
			if enemy is Resident and is_instance_valid(enemy):
				enemy.store_persistent_state()
	var pos := GameManager.last_safe_pos
	return {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"chapter": GameManager.chapter,
		"room": GameManager.current_room,
		"spawn": GameManager.last_spawn,
		"pos": [pos.x, pos.y],
		"battery": GameManager.battery,
		"flashlight_on": false,
		"play_time": GameManager.play_time,
		"inventory": InventoryManager.serialize(),
		"narrative": NarrativeManager.serialize(),
		"campaign": GameManager.campaign_mode,
		"world": GameManager.world_state.duplicate(true),
		"player": GameManager.player_state.duplicate(true),
	}

func _is_finite_number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value))

## Impede que um save adulterado restaure aberturas sobre posições protegidas ou geometria fixa.
func _is_hole_tile_allowed(room_spec: Dictionary, tile_x: int, tile_y: int) -> bool:
	var tile := Vector2i(tile_x, tile_y)
	for spawn in room_spec.get("spawns", {}).values():
		if spawn is Array and spawn.size() == 2 and int(spawn[0]) == tile_x and int(spawn[1]) == tile_y:
			return false
	for recovery in room_spec.get("recovery", []):
		if recovery is Array and recovery.size() == 2 and int(recovery[0]) == tile_x and int(recovery[1]) == tile_y:
			return false
	for enemy in room_spec.get("enemies", []):
		if not enemy is Dictionary:
			continue
		for vent in enemy.get("vents", []):
			if vent is Array and vent.size() == 2 and int(vent[0]) == tile_x and int(vent[1]) == tile_y:
				return false
	for block in room_spec.get("blocks", []):
		if block is Array and block.size() == 4 and tile_x >= int(block[0]) and tile_y >= int(block[1]) and tile_x < int(block[0]) + int(block[2]) and tile_y < int(block[1]) + int(block[3]):
			return false
	for barrier in room_spec.get("barriers", []):
		if not barrier is Dictionary:
			continue
		var rect = barrier.get("rect", [])
		if rect is Array and rect.size() == 4 and tile_x >= int(rect[0]) and tile_y >= int(rect[1]) and tile_x < int(rect[0]) + int(rect[2]) and tile_y < int(rect[1]) + int(rect[3]):
			return false
	for obj in room_spec.get("objects", []):
		if not obj is Dictionary:
			continue
		var origin = obj.get("tile", [])
		var size = obj.get("size", [1, 1])
		if origin is Array and origin.size() == 2 and size is Array and size.size() == 2 and tile_x >= int(origin[0]) and tile_y >= int(origin[1]) and tile_x < int(origin[0]) + int(size[0]) and tile_y < int(origin[1]) + int(size[1]):
			return false
	return true

func validate(d: Dictionary) -> String:
	if not d.has("version") or typeof(d["version"]) != TYPE_INT:
		return "sem versão válida"
	if int(d["version"]) > VERSION:
		return "versão futura"
	if int(d["version"]) < 1:
		return "versão inválida"
	if typeof(d.get("chapter", null)) != TYPE_INT:
		return "capítulo inválido"
	var ch := int(d["chapter"])
	if not NarrativeManager.chapters_db.has(ch):
		return "capítulo inexistente"
	if typeof(d.get("room", null)) != TYPE_STRING or str(d["room"]).is_empty():
		return "sala inválida"
	if not NarrativeManager.rooms_db.has(str(d["room"])):
		return "sala inexistente"
	if typeof(d.get("spawn", "")) != TYPE_STRING:
		return "ponto de entrada inválido"
	if typeof(d.get("inventory", null)) != TYPE_ARRAY:
		return "inventário inválido"
	for item in d["inventory"]:
		if typeof(item) != TYPE_STRING:
			return "item de inventário inválido"
	if typeof(d.get("narrative", null)) != TYPE_DICTIONARY:
		return "narrativa inválida"
	var narrative: Dictionary = d["narrative"]
	for key in ["flags", "puzzles", "attempts"]:
		if narrative.has(key) and typeof(narrative[key]) != TYPE_DICTIONARY:
			return "estrutura narrativa inválida: " + key
	for key in ["docs", "memories"]:
		if narrative.has(key) and typeof(narrative[key]) != TYPE_ARRAY:
			return "estrutura narrativa inválida: " + key
	if narrative.has("objective") and typeof(narrative["objective"]) != TYPE_STRING:
		return "objetivo narrativo inválido"
	for key in ["docs", "memories"]:
		for entry in narrative.get(key, []):
			if typeof(entry) != TYPE_STRING:
				return "referência narrativa inválida: " + key
	for puzzle_id in narrative.get("puzzles", {}):
		if typeof(narrative["puzzles"][puzzle_id]) != TYPE_STRING or str(narrative["puzzles"][puzzle_id]) not in NarrativeManager.PUZZLE_STATES:
			return "estado de puzzle inválido"
	for puzzle_id in narrative.get("attempts", {}):
		if not _is_finite_number(narrative["attempts"][puzzle_id]) or float(narrative["attempts"][puzzle_id]) < 0.0:
			return "contador de tentativas inválido"
	if typeof(d.get("campaign", false)) != TYPE_BOOL:
		return "modo de campanha inválido"
	if not _is_finite_number(d.get("battery", null)) or float(d["battery"]) < 0.0 or float(d["battery"]) > 100.0:
		return "bateria inválida"
	if not _is_finite_number(d.get("play_time", 0.0)) or float(d.get("play_time", 0.0)) < 0.0:
		return "tempo de jogo inválido"
	var pos = d.get("pos", null)
	if typeof(pos) != TYPE_ARRAY or pos.size() != 2:
		return "posição inválida"
	if not _is_finite_number(pos[0]) or not _is_finite_number(pos[1]):
		return "coordenadas inválidas"
	if typeof(d.get("world", {})) != TYPE_DICTIONARY or typeof(d.get("player", {})) != TYPE_DICTIONARY:
		return "estado do mundo/jogador inválido"

	var world_state: Dictionary = d.get("world", {})
	var holes_by_room = world_state.get("holes", {})
	if not (holes_by_room is Dictionary):
		return "registro de buracos inválido"
	var total_holes := 0
	for room_id in holes_by_room:
		if not NarrativeManager.rooms_db.has(str(room_id)):
			return "buracos referenciam sala inexistente"
		var room_holes = holes_by_room[room_id]
		if not (room_holes is Array) or room_holes.size() > 8:
			return "quantidade de buracos inválida"
		var room_spec: Dictionary = NarrativeManager.rooms_db[str(room_id)]
		var room_size: Array = room_spec.get("size", [20, 14])
		var seen_tiles := {}
		for hole in room_holes:
			if not (hole is Dictionary):
				return "registro de buraco inválido"
			var tile = hole.get("tile", null)
			if not (tile is Array) or tile.size() != 2:
				return "coordenada de buraco inválida"
			for coordinate in tile:
				if not _is_finite_number(coordinate) or float(coordinate) != floorf(float(coordinate)):
					return "coordenada de buraco não inteira"
			var tile_x := int(tile[0])
			var tile_y := int(tile[1])
			if tile_x < 1 or tile_y < 2 or tile_x > int(room_size[0]) - 2 or tile_y > int(room_size[1]) - 2:
				return "buraco fora dos limites da sala"
			if not _is_hole_tile_allowed(room_spec, tile_x, tile_y):
				return "buraco sobre posição ou geometria reservada"
			var tile_key := "%d:%d" % [tile_x, tile_y]
			if seen_tiles.has(tile_key):
				return "buraco duplicado"
			seen_tiles[tile_key] = true
			total_holes += 1
			if total_holes > 24:
				return "limite global de buracos excedido"

	# O estado do mundo também é entrada persistida: valide cada subsistema antes
	# que Interactable/Resident usem os dados durante a construção da sala.
	var deaths = world_state.get("deaths", 0)
	if typeof(deaths) != TYPE_INT or int(deaths) < 0:
		return "contador de mortes inválido"

	var pushed = world_state.get("pushed", {})
	if not (pushed is Dictionary):
		return "registro de objetos empurrados inválido"
	for uid in pushed:
		if typeof(uid) != TYPE_STRING:
			return "identificador de objeto empurrado inválido"
		var parts: PackedStringArray = str(uid).split(":")
		if parts.size() != 2 or parts[0] == "" or parts[1] == "":
			return "identificador de objeto empurrado inválido"
		if not NarrativeManager.rooms_db.has(parts[0]):
			return "objeto empurrado referencia sala inexistente"
		var pushed_room: Dictionary = NarrativeManager.rooms_db[parts[0]]
		var pushed_spec: Dictionary = {}
		for object_spec in pushed_room.get("objects", []):
			if object_spec is Dictionary and str(object_spec.get("id", "")) == parts[1]:
				pushed_spec = object_spec
				break
		if pushed_spec.is_empty() or not bool(pushed_spec.get("push", false)):
			return "objeto empurrado inexistente ou não empurrável"
		var pushed_tile = pushed[uid]
		if not (pushed_tile is Array) or pushed_tile.size() != 2:
			return "posição de objeto empurrado inválida"
		if typeof(pushed_tile[0]) != TYPE_INT or typeof(pushed_tile[1]) != TYPE_INT:
			return "coordenadas de objeto empurrado não inteiras"
		var pushed_size: Array = pushed_spec.get("size", [1, 1])
		var pushed_room_size: Array = pushed_room.get("size", [20, 14])
		var px := int(pushed_tile[0])
		var py := int(pushed_tile[1])
		if px < 1 or py < 2 or px + int(pushed_size[0]) > int(pushed_room_size[0]) - 1 or py + int(pushed_size[1]) > int(pushed_room_size[1]) - 1:
			return "objeto empurrado fora dos limites da sala"

	var resident_states = world_state.get("resident", {})
	if not (resident_states is Dictionary):
		return "registro persistente do Morador inválido"
	for resident_room_id in resident_states:
		if typeof(resident_room_id) != TYPE_STRING or not NarrativeManager.rooms_db.has(str(resident_room_id)):
			return "estado do Morador referencia sala inexistente"
		var resident_room: Dictionary = NarrativeManager.rooms_db[str(resident_room_id)]
		var has_hunter := false
		for enemy_spec in resident_room.get("enemies", []):
			if enemy_spec is Dictionary and str(enemy_spec.get("type", "")) == "resident" and str(enemy_spec.get("mode", "hunter")) == "hunter":
				has_hunter = true
				break
		if not has_hunter:
			return "estado do Morador sem inimigo compatível"
		var resident_state = resident_states[resident_room_id]
		if not (resident_state is Dictionary) or typeof(resident_state.get("retreats", null)) != TYPE_INT or int(resident_state["retreats"]) < 0:
			return "contador persistente de fugas inválido"
		var cooldown = resident_state.get("cooldown_remaining", 0.0)
		if not _is_finite_number(cooldown) or float(cooldown) < 0.0 or float(cooldown) > Resident.MIN_COOLDOWN:
			return "proteção de retorno do Morador inválida"

	var player_state: Dictionary = d.get("player", {})
	if player_state.has("stamina") and (not _is_finite_number(player_state["stamina"]) or float(player_state["stamina"]) < 0.0 or float(player_state["stamina"]) > 100.0):
		return "estamina inválida"
	if player_state.has("wound") and (typeof(player_state["wound"]) != TYPE_INT or int(player_state["wound"]) < 0 or int(player_state["wound"]) > 3):
		return "ferimento inválido"
	if player_state.has("exhausted") and typeof(player_state["exhausted"]) != TYPE_BOOL:
		return "estado de exaustão inválido"
	if player_state.has("energy") and (not _is_finite_number(player_state["energy"]) or float(player_state["energy"]) < 0.0 or float(player_state["energy"]) > 100.0):
		return "energia de evolução inválida"
	if player_state.has("evo_selected") and (typeof(player_state["evo_selected"]) != TYPE_STRING or (str(player_state["evo_selected"]) != "" and str(player_state["evo_selected"]) not in EvolutionManager.ORDER)):
		return "evolução selecionada inválida"
	return ""

func _read_json_dictionary(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}

func _is_valid_save_file(file_path: String) -> bool:
	var data := _read_json_dictionary(file_path)
	if data.is_empty():
		return false
	var stored_version = data.get("version", null)
	if typeof(stored_version) != TYPE_INT or int(stored_version) < 1 or int(stored_version) > VERSION:
		return false
	if int(stored_version) < VERSION:
		data = _migrate(data)
	return validate(data) == ""

func _migrate(d: Dictionary) -> Dictionary:
	# v1 -> v2: adiciona estados de puzzle, mundo e jogador.
	if int(d.get("version", 1)) < 2:
		var narrative_value = d.get("narrative", {})
		if not (narrative_value is Dictionary):
			# Não converte uma estrutura corrompida em progresso vazio: validate() deve rejeitá-la.
			d["version"] = VERSION
			return d
		var nar: Dictionary = narrative_value
		var flags_value = nar.get("flags", {})
		var pz := {}
		if flags_value is Dictionary:
			for k in flags_value.keys():
				if str(k).begins_with("solved_"):
					pz[str(k).substr(7)] = "solved"
		nar["puzzles"] = pz
		d["narrative"] = nar
		d["world"] = {}
		d["player"] = {}
	d["version"] = VERSION
	return d

func _remove_if_exists(dir: DirAccess, file_name: String) -> void:
	if dir.file_exists(file_name):
		dir.remove(file_name)

func save_to(slot: String) -> bool:
	if not SLOTS.has(slot) or GameManager.current_room == "":
		return false
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		push_error("Não foi possível abrir o diretório de saves.")
		return false

	var file_name := slot + ".json"
	var temp_name := file_name + ".tmp"
	var backup_name := file_name + ".bak"
	var backup_temp_name := backup_name + ".tmp"
	var old_name := file_name + ".old"
	var temp_path := SAVE_DIR + temp_name
	var state := build_state()
	var validation_error := validate(state)
	if validation_error != "":
		push_error("Save recusado: " + validation_error)
		return false

	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("Não foi possível criar o arquivo temporário do save.")
		return false
	file.store_string(JSON.stringify(state, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		_remove_if_exists(dir, temp_name)
		push_error("Falha ao gravar o save temporário.")
		return false

	var temp_check := _read_json_dictionary(temp_path)
	if temp_check.is_empty() or validate(temp_check) != "":
		_remove_if_exists(dir, temp_name)
		push_error("A verificação do save temporário falhou.")
		return false

	if not dir.file_exists(file_name):
		if dir.rename(temp_name, file_name) != OK:
			push_error("Não foi possível finalizar o primeiro save.")
			return false
		return true

	# Só substitui o backup quando o save principal anterior é válido.
	# Se o principal estiver corrompido, preserva o .bak existente para recuperação.
	if _is_valid_save_file(SAVE_DIR + file_name):
		_remove_if_exists(dir, backup_temp_name)
		if dir.copy(file_name, backup_temp_name) != OK:
			_remove_if_exists(dir, temp_name)
			push_error("Não foi possível criar o backup do save anterior.")
			return false
		if not _is_valid_save_file(SAVE_DIR + backup_temp_name):
			_remove_if_exists(dir, backup_temp_name)
			_remove_if_exists(dir, temp_name)
			push_error("O backup criado não passou na validação.")
			return false
		_remove_if_exists(dir, backup_name)
		if dir.rename(backup_temp_name, backup_name) != OK:
			_remove_if_exists(dir, temp_name)
			push_error("Não foi possível finalizar o backup do save anterior.")
			return false

	_remove_if_exists(dir, old_name)
	if dir.rename(file_name, old_name) != OK:
		_remove_if_exists(dir, temp_name)
		push_error("Não foi possível reservar o save anterior para substituição.")
		return false

	if dir.rename(temp_name, file_name) != OK:
		if dir.rename(old_name, file_name) != OK:
			push_error("Falha crítica: save novo e restauração do save anterior falharam. O backup .bak foi preservado.")
		else:
			push_error("Falha ao substituir o save; o arquivo anterior foi restaurado.")
		return false

	_remove_if_exists(dir, old_name)
	return true

func read_slot(slot: String) -> Dictionary:
	if not SLOTS.has(slot):
		return {}
	var path := path_for(slot)
	for candidate in [path, path + ".bak"]:
		var d := _read_json_dictionary(candidate)
		if d.is_empty():
			continue
		var stored_version = d.get("version", null)
		if typeof(stored_version) != TYPE_INT or int(stored_version) < 1 or int(stored_version) > VERSION:
			continue
		if int(stored_version) < VERSION:
			DirAccess.copy_absolute(candidate, candidate + ".premigration")
			d = _migrate(d)
		if validate(d) == "":
			return d
	return {}

func has_slot(slot: String) -> bool:
	return not read_slot(slot).is_empty()

func apply_state(d: Dictionary) -> bool:
	if validate(d) != "":
		return false
	GameManager.chapter = int(d["chapter"])
	GameManager.campaign_mode = bool(d.get("campaign", false))
	GameManager.current_room = str(d["room"])
	GameManager.last_spawn = str(d.get("spawn", ""))
	GameManager.battery = clampf(float(d["battery"]), 0.0, 100.0)
	GameManager.flashlight_on = false
	GameManager.play_time = float(d.get("play_time", 0.0))
	GameManager.chasers.clear()
	GameManager.ended = ""
	var pos: Array = d["pos"]
	GameManager.pending_pos = Vector2(float(pos[0]), float(pos[1]))
	GameManager.has_pending_pos = true
	GameManager.world_state = (d.get("world", {}) as Dictionary).duplicate(true)
	GameManager.deaths = int(GameManager.world_state.get("deaths", 0))
	GameManager.player_state = (d.get("player", {}) as Dictionary).duplicate(true)
	InventoryManager.deserialize(d["inventory"])
	NarrativeManager.deserialize(d["narrative"])
	return true

func load_slot(slot: String) -> bool:
	var d := read_slot(slot)
	if d.is_empty():
		return false
	return apply_state(d)

func slot_info(slot: String) -> Dictionary:
	var d := read_slot(slot)
	if d.is_empty():
		return {"slot": slot, "exists": false}
	var room: Dictionary = NarrativeManager.rooms_db.get(str(d["room"]), {})
	return {
		"slot": slot, "exists": true, "chapter": int(d["chapter"]), "chapter_label": NarrativeManager.chapter_label(int(d["chapter"])), "room_name": room.get("name", ""),
		"time": float(d.get("play_time", 0.0)), "saved_at": str(d.get("saved_at", "")),
	}

func list_slots() -> Array:
	var out: Array = []
	for s in SLOTS:
		out.append(slot_info(s))
	return out

func latest_slot() -> String:
	var best := ""
	var best_at := ""
	for s in SLOTS:
		var d := read_slot(s)
		if d.is_empty():
			continue
		var at := str(d.get("saved_at", ""))
		if best == "" or at > best_at:
			best = s
			best_at = at
	return best

func has_any() -> bool:
	return latest_slot() != ""

func delete_slot(slot: String) -> void:
	if not SLOTS.has(slot):
		return
	var dir := DirAccess.open(SAVE_DIR)
	if dir:
		for ext in [".json", ".json.bak", ".json.tmp", ".json.bak.tmp", ".json.old", ".json.premigration"]:
			_remove_if_exists(dir, slot + ext)
