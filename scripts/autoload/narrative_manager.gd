extends Node
## Dados narrativos (JSON), flags persistentes, documentos, memórias, objetivos e finais.

signal flag_changed(id: String, value: Variant)
signal document_added(id: String)
signal memory_added(id: String)
signal objective_changed(text: String)

const DATA_ITEMS := "res://data/items/items.json"
const DATA_DOCS := "res://data/documents/documents.json"
const DATA_DIALOGUE := "res://data/dialogue/dialogue.json"
const DATA_PUZZLES := "res://data/puzzles/puzzles.json"
const CAMPAIGN_META := "res://data/campaign/campaign.json"
const CAMPAIGN_FILES := [
	"res://data/campaign/s02.json", "res://data/campaign/s03.json",
	"res://data/campaign/s04.json", "res://data/campaign/s05.json",
	"res://data/campaign/s06.json", "res://data/campaign/s07.json",
	"res://data/campaign/s08.json", "res://data/campaign/s09.json",
	"res://data/campaign/s10.json", "res://data/campaign/s11.json",
]
const CHAPTER_FILES := [
	"res://data/chapters/chapter_1.json", "res://data/chapters/chapter_2.json",
	"res://data/chapters/chapter_3.json", "res://data/chapters/chapter_4.json",
	"res://data/chapters/chapter_5.json",
]

var items_db: Dictionary = {}
var docs_db: Dictionary = {}
var memories_db: Dictionary = {}
var cutscenes_db: Dictionary = {}
var choices_db: Dictionary = {}
var puzzles_db: Dictionary = {}
var chapters_db: Dictionary = {}   # int -> {title, start_room, start_spawn, ...}
var rooms_db: Dictionary = {}      # room_id -> spec (com "chapter")
var load_errors: Array[String] = []
var campaign_meta: Dictionary = {}     # sessões e fichas dos 100 capítulos

var flags: Dictionary = {}
var docs_found: Array[String] = []
var memories_found: Array[String] = []
var objective: String = ""
var puzzle_states: Dictionary = {}     # id -> not_started | in_progress | solved | blocked
var puzzle_attempts: Dictionary = {}

const PUZZLE_STATES := ["not_started", "in_progress", "solved", "blocked"]

func _ready() -> void:
	load_all()

# ---------- Carregamento ----------

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		load_errors.append("Arquivo ausente: " + path)
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		load_errors.append("Não foi possível abrir: " + path)
		return null
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed == null:
		load_errors.append("JSON inválido: " + path)
	return parsed

func _as_dictionary(value: Variant, source: String) -> Dictionary:
	if value is Dictionary:
		return value
	load_errors.append("Estrutura inválida (esperado objeto): " + source)
	return {}

func _merge_catalog(target: Dictionary, value: Variant, source: String) -> void:
	var catalog := _as_dictionary(value, source)
	for key in catalog:
		if catalog[key] is Dictionary:
			target[str(key)] = catalog[key]
		else:
			load_errors.append("Registro inválido em %s: %s" % [source, str(key)])

func load_all() -> void:
	load_errors.clear()
	items_db.clear()
	docs_db.clear()
	memories_db.clear()
	cutscenes_db.clear()
	choices_db.clear()
	puzzles_db.clear()
	chapters_db.clear()
	rooms_db.clear()
	campaign_meta.clear()

	_merge_catalog(items_db, _read_json(DATA_ITEMS), DATA_ITEMS)
	_merge_catalog(docs_db, _read_json(DATA_DOCS), DATA_DOCS)
	_merge_catalog(puzzles_db, _read_json(DATA_PUZZLES), DATA_PUZZLES)

	var dialogue := _as_dictionary(_read_json(DATA_DIALOGUE), DATA_DIALOGUE)
	_merge_catalog(memories_db, dialogue.get("memories", {}), DATA_DIALOGUE + ":memories")
	_merge_catalog(cutscenes_db, dialogue.get("cutscenes", {}), DATA_DIALOGUE + ":cutscenes")
	_merge_catalog(choices_db, dialogue.get("choices", {}), DATA_DIALOGUE + ":choices")

	for path in CHAPTER_FILES:
		var chapter_data := _as_dictionary(_read_json(path), path)
		if chapter_data.is_empty():
			continue
		var chapter_id := int(chapter_data.get("id", 0))
		if chapter_id <= 0:
			load_errors.append("ID de capítulo inválido: " + path)
			continue
		chapters_db[chapter_id] = chapter_data
		var rooms := _as_dictionary(chapter_data.get("rooms", {}), path + ":rooms")
		for room_id in rooms:
			var room_spec = rooms[room_id]
			if not room_spec is Dictionary:
				load_errors.append("Sala inválida em %s: %s" % [path, str(room_id)])
				continue
			room_spec["chapter"] = chapter_id
			room_spec["id"] = str(room_id)
			rooms_db[str(room_id)] = room_spec

	var campaign_catalog := _read_json(CAMPAIGN_META)
	if campaign_catalog is Dictionary:
		campaign_meta = campaign_catalog
	else:
		load_errors.append("Catálogo de campanha inválido: " + CAMPAIGN_META)

	for path in CAMPAIGN_FILES:
		var campaign_data := _as_dictionary(_read_json(path), path)
		if campaign_data.is_empty():
			continue
		var campaign_chapters := _as_dictionary(campaign_data.get("chapters", {}), path + ":chapters")
		for key in campaign_chapters:
			var chapter_value = campaign_chapters[key]
			if not chapter_value is Dictionary:
				load_errors.append("Capítulo inválido em %s: %s" % [path, str(key)])
				continue
			var chapter_id := int(key)
			if chapter_id <= 0:
				load_errors.append("ID de capítulo inválido em %s: %s" % [path, str(key)])
				continue
			chapter_value["id"] = chapter_id
			chapters_db[chapter_id] = chapter_value
			var campaign_rooms := _as_dictionary(chapter_value.get("rooms", {}), path + ":chapters/" + str(key) + "/rooms")
			for room_id in campaign_rooms:
				var room_spec = campaign_rooms[room_id]
				if not room_spec is Dictionary:
					load_errors.append("Sala inválida em %s: %s" % [path, str(room_id)])
					continue
				room_spec["chapter"] = chapter_id
				room_spec["id"] = str(room_id)
				rooms_db[str(room_id)] = room_spec

		_merge_catalog(puzzles_db, campaign_data.get("puzzles", {}), path + ":puzzles")
		_merge_catalog(docs_db, campaign_data.get("docs", {}), path + ":docs")
		_merge_catalog(items_db, campaign_data.get("items", {}), path + ":items")
		_merge_catalog(memories_db, campaign_data.get("memories", {}), path + ":memories")
		_merge_catalog(choices_db, campaign_data.get("choices", {}), path + ":choices")
		_merge_catalog(cutscenes_db, campaign_data.get("cutscenes", {}), path + ":cutscenes")

# ---------- Campanha ----------

func chapter_label(id: int) -> String:
	if id < 100:
		return "Capítulo %d" % id
	return "Sessão %d — Capítulo %d" % [floori(id / 100.0), posmod(id, 100)]

func session_of(id: int) -> int:
	return 1 if id < 100 else floori(id / 100.0)

func previous_chapter(id: int) -> int:
	if id < 100:
		return id - 1
	return id - 1 if id % 100 > 1 else 0

## Cutscene explícita ou gerada a partir dos dados do capítulo (chapter_<id> / chapter_end_<id>).
func get_cutscene(key: String) -> Dictionary:
	if cutscenes_db.has(key):
		return cutscenes_db[key]
	var is_end := key.begins_with("chapter_end_")
	var num := int(key.substr(12 if is_end else 8))
	var ch: Dictionary = chapters_db.get(num, {})
	if ch.is_empty():
		return {}
	if is_end:
		if ch.get("end_lines", []).is_empty():
			return {}
		return {"title": "FIM — " + str(ch.get("title", "")).to_upper(), "scene": "title_%d" % clampi(session_of(num) % 5 + 1, 1, 5), "sound": "chapter", "lines": ch["end_lines"]}
	return {"title": chapter_label(num).to_upper() + ": " + str(ch.get("title", "")).to_upper(), "subtitle": str(ch.get("subtitle", "")), "sound": "chapter",
		"scene": str(ch.get("scene", "title_%d" % clampi(session_of(num) % 5 + 1, 1, 5))), "lines": ch.get("intro_lines", [])}

# ---------- Estado ----------

func reset() -> void:
	flags.clear()
	docs_found.clear()
	memories_found.clear()
	objective = ""
	puzzle_states.clear()
	puzzle_attempts.clear()

func puzzle_state(pid: String) -> String:
	if has_flag("solved_" + pid):
		return "solved"
	return str(puzzle_states.get(pid, "not_started"))

func set_puzzle_state(pid: String, state: String) -> void:
	if state not in PUZZLE_STATES:
		return
	if puzzle_state(pid) == "solved" and state != "solved":
		return    # resolvido nunca regride
	puzzle_states[pid] = state
	if state == "solved":
		set_flag("solved_" + pid, true)

func add_attempt(pid: String) -> int:
	puzzle_attempts[pid] = int(puzzle_attempts.get(pid, 0)) + 1
	return int(puzzle_attempts[pid])

func set_flag(id: String, value: Variant = true) -> void:
	flags[id] = value
	flag_changed.emit(id, value)

func get_flag(id: String, default: Variant = false) -> Variant:
	return flags.get(id, default)

func has_flag(id: String) -> bool:
	return bool(flags.get(id, false))

func add_counter(id: String, n: int = 1) -> int:
	var v := int(flags.get(id, 0)) + n
	set_flag(id, v)
	return v

func counter(id: String) -> int:
	return int(flags.get(id, 0))

func add_document(id: String) -> bool:
	if id in docs_found or not docs_db.has(id):
		return false
	docs_found.append(id)
	set_flag("doc_" + id, true)
	document_added.emit(id)
	return true

func add_memory(id: String) -> bool:
	if id in memories_found or not memories_db.has(id):
		return false
	memories_found.append(id)
	set_flag("mem_" + id, true)
	memory_added.emit(id)
	return true

func memory_count() -> int:
	return memories_found.size()

func set_objective(text: String) -> void:
	objective = text
	objective_changed.emit(text)

# ---------- Condições ----------

func _is_string_list(value: Variant) -> bool:
	if not value is Array:
		return false
	for entry in value:
		if typeof(entry) != TYPE_STRING or str(entry).is_empty():
			return false
	return true

func is_valid_choice_definition(definition: Dictionary) -> bool:
	if typeof(definition.get("prompt", "")) != TYPE_STRING:
		return false
	if typeof(definition.get("repeatable", false)) != TYPE_BOOL:
		return false
	var options = definition.get("options", null)
	if not options is Array or options.is_empty() or options.size() > 16:
		return false
	for option in options:
		if not option is Dictionary:
			return false
		if typeof(option.get("text", null)) != TYPE_STRING or str(option.get("text", "")).strip_edges().is_empty():
			return false
		if not option.get("requires", {}) is Dictionary:
			return false
		if not option.get("effects", []) is Array:
			return false
	return true

func check(cond: Dictionary) -> bool:
	if cond.is_empty():
		return true
	var allowed_keys := ["flags", "not_flags", "any_flags", "items", "not_items", "counter", "memories_min", "chapter_min"]
	for key in cond:
		if str(key) not in allowed_keys:
			return false
	for key in ["flags", "not_flags", "any_flags", "items", "not_items"]:
		if cond.has(key) and not _is_string_list(cond[key]):
			return false
	for f in cond.get("flags", []):
		if not has_flag(f):
			return false
	for f in cond.get("not_flags", []):
		if has_flag(f):
			return false
	var any_list: Array = cond.get("any_flags", [])
	if not any_list.is_empty():
		var ok := false
		for f in any_list:
			if has_flag(f):
				ok = true
		if not ok:
			return false
	for i in cond.get("items", []):
		if not InventoryManager.has_item(i):
			return false
	for i in cond.get("not_items", []):
		if InventoryManager.has_item(i):
			return false
	if cond.has("counter"):
		if not cond["counter"] is Dictionary:
			return false
		for c in cond["counter"]:
			var minimum = cond["counter"][c]
			if typeof(minimum) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(minimum)) or float(minimum) < 0.0:
				return false
			if counter(str(c)) < float(minimum):
				return false
	if cond.has("memories_min"):
		var memories_min = cond["memories_min"]
		if typeof(memories_min) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(memories_min)) or float(memories_min) < 0.0:
			return false
		if memory_count() < float(memories_min):
			return false
	if cond.has("chapter_min"):
		var chapter_min = cond["chapter_min"]
		if typeof(chapter_min) != TYPE_INT or chapter_min < 1:
			return false
		if GameManager.chapter < chapter_min:
			return false
	return true

# ---------- Finais ----------
# Tabela (documentada em docs/ENDINGS.md):
#  liberdade        -> opção disponível se flag escape_tunnel_open
#  silencio         -> opção disponível se reactor_primed OU equipment_destroyed
#  herdeiro         -> opção disponível se control_card
#  coisas_perdidas  -> secreto: >=10 de 13 memórias, mem_pre_inauguracao, clara_trust>=2,
#                      doc_registro_elias guardado (flag keep_elias_record) e equipamento NÃO destruído

func secret_available() -> bool:
	return memory_count() >= 10 \
		and has_flag("mem_pre_inauguracao") \
		and counter("clara_trust") >= 2 \
		and has_flag("keep_elias_record") \
		and not has_flag("equipment_destroyed")

func final_options() -> Array:
	var opts: Array = []
	if has_flag("escape_tunnel_open"):
		opts.append({"id": "liberdade", "text": "Fugir pelo túnel de serviço."})
	if has_flag("reactor_primed") or has_flag("equipment_destroyed"):
		opts.append({"id": "silencio", "text": "Destruir o laboratório."})
	if has_flag("control_card"):
		opts.append({"id": "herdeiro", "text": "Assumir o sistema."})
	if secret_available():
		opts.append({"id": "coisas_perdidas", "text": "Ouvir Clara até o fim."})
	return opts

func ending_cutscene(ending_id: String) -> String:
	return "ending_" + ending_id

# ---------- Serialização ----------

func serialize() -> Dictionary:
	return {
		"flags": flags.duplicate(true),
		"docs": docs_found.duplicate(),
		"memories": memories_found.duplicate(),
		"objective": objective,
		"puzzles": puzzle_states.duplicate(),
		"attempts": puzzle_attempts.duplicate(),
	}

func deserialize(d: Dictionary) -> void:
	reset()
	var f: Dictionary = d.get("flags", {})
	for k in f:
		var v = f[k]
		if typeof(v) == TYPE_FLOAT and floorf(v) == v:
			v = int(v)  # JSON devolve números como float
		flags[str(k)] = v
	for v in d.get("docs", []):
		if docs_db.has(str(v)):
			docs_found.append(str(v))
	for v in d.get("memories", []):
		if memories_db.has(str(v)):
			memories_found.append(str(v))
	objective = str(d.get("objective", ""))
	var pz: Dictionary = d.get("puzzles", {})
	for k in pz:
		if str(pz[k]) in PUZZLE_STATES and puzzles_db.has(str(k)):
			puzzle_states[str(k)] = str(pz[k])
	for k in flags:
		if str(k).begins_with("solved_") and puzzles_db.has(str(k).substr(7)):
			puzzle_states[str(k).substr(7)] = "solved"
	var at: Dictionary = d.get("attempts", {})
	for k in at:
		puzzle_attempts[str(k)] = int(at[k])