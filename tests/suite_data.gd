extends Node
## Integridade dos dados: JSON válido e todas as referências cruzadas existem.
var t

func run() -> void:
	_test_malformed_conditions()
	_test_choice_definitions()
	# Catálogos malformados devem gerar diagnóstico, não interromper o carregamento.
	var malformed_result := NarrativeManager._as_dictionary(["not", "an", "object"], "teste:root")
	t.check(malformed_result.is_empty(), "catálogo com raiz inválida é rejeitado")
	var isolated_catalog: Dictionary = {}
	NarrativeManager._merge_catalog(isolated_catalog, {
		"valid": {"id": "valid"},
		"invalid": "registro sem objeto"
	}, "teste:records")
	t.check(isolated_catalog.has("valid"), "registro válido permanece disponível")
	t.check(not isolated_catalog.has("invalid"), "registro malformado é ignorado")
	t.check(not NarrativeManager.load_errors.is_empty(), "estrutura malformada gera diagnóstico")
	NarrativeManager.load_errors.clear()
	# Recarregar deve reconstruir os catálogos, sem manter entradas obsoletas.
	NarrativeManager.chapters_db[999999] = {"id": 999999}
	NarrativeManager.items_db["_stale_test_item"] = {}
	NarrativeManager.load_all()
	t.check(not NarrativeManager.chapters_db.has(999999), "load_all remove capítulos obsoletos")
	t.check(not NarrativeManager.items_db.has("_stale_test_item"), "load_all remove itens obsoletos")
	t.check(NarrativeManager.load_errors.is_empty(), "JSON carrega sem erros: %s" % str(NarrativeManager.load_errors))
	t.check(NarrativeManager.chapters_db.size() >= 5, "capítulos carregados (%d)" % NarrativeManager.chapters_db.size())
	for n in range(1, 6):
		var ch: Dictionary = NarrativeManager.chapters_db.get(n, {})
		t.check(NarrativeManager.rooms_db.has(str(ch.get("start_room", ""))), "Capítulo %d tem sala inicial válida" % n)
	for cutscene_id in NarrativeManager.cutscenes_db:
		var cutscene: Dictionary = NarrativeManager.cutscenes_db[cutscene_id]
		if cutscene.has("sound"):
			t.check(typeof(cutscene["sound"]) == TYPE_STRING and str(cutscene["sound"]) in AudioManager.SOUND_NAMES, "cutscene %s: som existe no catálogo" % cutscene_id)
	for rid in NarrativeManager.rooms_db:
		var spec: Dictionary = NarrativeManager.rooms_db[rid]
		if spec.has("ambient_sound"):
			t.check(typeof(spec["ambient_sound"]) == TYPE_STRING and str(spec["ambient_sound"]) in AudioManager.SOUND_NAMES, "%s: som ambiente existe no catálogo" % rid)
		var room_size = spec.get("size", [20, 14])
		var valid_room_size := room_size is Array and room_size.size() == 2 and typeof(room_size[0]) == TYPE_INT and typeof(room_size[1]) == TYPE_INT and room_size[0] >= 3 and room_size[1] >= 3
		t.check(valid_room_size, "%s: dimensões da sala são válidas" % rid)
		var spawns: Dictionary = spec.get("spawns", {})
		t.check(not spawns.is_empty(), "%s tem spawns" % rid)
		for spawn_id in spawns:
			var spawn = spawns[spawn_id]
			var valid_spawn := spawn is Array and spawn.size() == 2 and typeof(spawn[0]) == TYPE_INT and typeof(spawn[1]) == TYPE_INT
			t.check(valid_spawn, "%s: spawn '%s' tem duas coordenadas inteiras" % [rid, spawn_id])
			if valid_spawn and valid_room_size:
				t.check(spawn[0] >= 0 and spawn[1] >= 0 and spawn[0] < room_size[0] and spawn[1] < room_size[1], "%s: spawn '%s' fica dentro da sala" % [rid, spawn_id])
		for block in spec.get("blocks", []):
			t.check(block is Array and block.size() == 4 and block.all(func(v): return typeof(v) == TYPE_INT), "%s: bloco tem retângulo de inteiros" % rid)
		var barriers = spec.get("barriers", [])
		t.check(barriers is Array, "%s: barreiras são uma lista" % rid)
		if barriers is Array:
			for barrier in barriers:
				t.check(barrier is Dictionary, "%s: barreira é um objeto" % rid)
				if not barrier is Dictionary:
					continue
				var rect = barrier.get("rect", null)
				var valid_barrier_rect := rect is Array and rect.size() == 4 and rect.all(func(v): return typeof(v) == TYPE_INT) and valid_room_size and rect[0] >= 0 and rect[1] >= 0 and rect[2] > 0 and rect[3] > 0 and rect[0] + rect[2] <= room_size[0] and rect[1] + rect[3] <= room_size[1]
				t.check(valid_barrier_rect, "%s: barreira tem retângulo positivo de inteiros" % rid)
				for condition_key in ["removed_if", "visible_if"]:
					if barrier.has(condition_key):
						t.check(barrier[condition_key] is Dictionary, "%s: barreira %s é objeto" % [rid, condition_key])
						if barrier[condition_key] is Dictionary:
							_check_cond(rid + "/barrier", barrier[condition_key])
		for light in spec.get("lights", []):
			t.check(light is Dictionary and (light.has("tile") or light.has("px")), "%s: luz tem posição" % rid)
			if light is Dictionary and light.has("tile"):
				var tile = light["tile"]
				t.check(tile is Array and tile.size() == 2 and typeof(tile[0]) == TYPE_INT and typeof(tile[1]) == TYPE_INT, "%s: posição de luz em tiles é válida" % rid)
			if light is Dictionary and light.has("px"):
				var px = light["px"]
				t.check(px is Array and px.size() == 2 and typeof(px[0]) in [TYPE_INT, TYPE_FLOAT] and typeof(px[1]) in [TYPE_INT, TYPE_FLOAT], "%s: posição de luz em pixels é válida" % rid)
			if light is Dictionary and light.has("radius"):
				t.check(typeof(light["radius"]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(light["radius"])) and float(light["radius"]) > 0.0, "%s: raio de luz é positivo e finito" % rid)
			if light is Dictionary and light.has("energy"):
				t.check(typeof(light["energy"]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(light["energy"])) and float(light["energy"]) >= 0.0, "%s: energia de luz é finita e não negativa" % rid)
		var zones = spec.get("zones_fx", [])
		t.check(zones is Array, "%s: zonas de efeito são uma lista" % rid)
		if zones is Array:
			for zone in zones:
				t.check(zone is Dictionary, "%s: zona de efeito é um objeto" % rid)
				if not zone is Dictionary:
					continue
				var zone_rect = zone.get("rect", null)
				t.check(zone_rect is Array and zone_rect.size() == 4 and zone_rect.all(func(v): return typeof(v) == TYPE_INT) and valid_room_size and zone_rect[0] >= 0 and zone_rect[1] >= 0 and zone_rect[2] > 0 and zone_rect[3] > 0 and zone_rect[0] + zone_rect[2] <= room_size[0] and zone_rect[1] + zone_rect[3] <= room_size[1], "%s: zona de efeito tem retângulo positivo" % rid)
				if zone.has("clears_if"):
					t.check(zone["clears_if"] is Dictionary, "%s: clears_if da zona é objeto" % rid)
					if zone["clears_if"] is Dictionary:
						_check_cond(rid + "/zone", zone["clears_if"])
		var ids := {}
		for o in spec.get("objects", []):
			var oid := str(o.get("id", ""))
			t.check(oid != "" and not ids.has(oid), "%s: id de objeto único '%s'" % [rid, oid])
			ids[oid] = true
			if o.has("push"):
				t.check(typeof(o["push"]) == TYPE_BOOL, "%s/%s: push é booleano" % [rid, oid])
				if o["push"] == true:
					var push_target = o.get("push_target", null)
					var target_tile = push_target.get("tile", null) if push_target is Dictionary else null
					var valid_target := push_target is Dictionary and target_tile is Array and target_tile.size() == 2 and typeof(target_tile[0]) == TYPE_INT and typeof(target_tile[1]) == TYPE_INT and typeof(push_target.get("flag", null)) == TYPE_STRING and not str(push_target.get("flag", "")).is_empty()
					t.check(valid_target, "%s/%s: objeto empurrável tem destino e flag válidos" % [rid, oid])
					if valid_target and valid_room_size:
						t.check(target_tile[0] >= 1 and target_tile[1] >= 2 and target_tile[0] < room_size[0] - 1 and target_tile[1] < room_size[1] - 1, "%s/%s: destino de empurrão dentro da sala" % [rid, oid])
			if o.has("push_target") and not bool(o.get("push", false)):
				t.check(false, "%s/%s: push_target exige push=true" % [rid, oid])
			var raw_object_effects = o.get("effects", [])
			t.check(raw_object_effects is Array, "%s/%s: effects é uma lista" % [rid, oid])
			if raw_object_effects is Array:
				_check_effects(rid, raw_object_effects)
			var raw_object_requires = o.get("requires", {})
			t.check(raw_object_requires is Dictionary, "%s/%s: requires é um objeto" % [rid, oid])
			if raw_object_requires is Dictionary:
				_check_cond(rid, raw_object_requires)
			if o.has("door"):
				var d = o["door"]
				var valid_door := d is Dictionary and typeof(d.get("to", null)) == TYPE_STRING and not str(d.get("to", "")).is_empty()
				t.check(valid_door, "%s/%s: definição de porta tem destino textual" % [rid, oid])
				if valid_door:
					var dest: Dictionary = NarrativeManager.rooms_db.get(d["to"], {})
					t.check(not dest.is_empty(), "%s/%s: destino da porta existe (%s)" % [rid, oid, d["to"]])
					if not dest.is_empty() and d.has("spawn") and str(d["spawn"]) != "":
						var dest_spawns = dest.get("spawns", {})
						t.check(dest_spawns is Dictionary and dest_spawns.has(d["spawn"]), "%s/%s: spawn '%s' existe em %s" % [rid, oid, d["spawn"], d["to"]])
		var triggers = spec.get("triggers", [])
		t.check(triggers is Array, "%s: gatilhos são uma lista" % rid)
		if triggers is Array:
			var trigger_ids := {}
			for tr in triggers:
				t.check(tr is Dictionary, "%s: gatilho é um objeto" % rid)
				if not tr is Dictionary:
					continue
				var trigger_id := str(tr.get("id", ""))
				t.check(not trigger_id.is_empty() and not trigger_ids.has(trigger_id), "%s: ID de gatilho único" % rid)
				trigger_ids[trigger_id] = true
				var trigger_rect = tr.get("rect", null)
				t.check(trigger_rect is Array and trigger_rect.size() == 4 and trigger_rect.all(func(v): return typeof(v) == TYPE_INT) and valid_room_size and trigger_rect[0] >= 0 and trigger_rect[1] >= 0 and trigger_rect[2] > 0 and trigger_rect[3] > 0 and trigger_rect[0] + trigger_rect[2] <= room_size[0] and trigger_rect[1] + trigger_rect[3] <= room_size[1], "%s/%s: retângulo de gatilho válido" % [rid, trigger_id])
				if tr.has("once"):
					t.check(typeof(tr["once"]) == TYPE_BOOL, "%s/%s: once é booleano" % [rid, trigger_id])
				var trigger_conditions = tr.get("conditions", {})
				t.check(trigger_conditions is Dictionary, "%s/%s: conditions é objeto" % [rid, trigger_id])
				if trigger_conditions is Dictionary:
					_check_cond(rid + "/trigger " + trigger_id, trigger_conditions)
				var trigger_effects = tr.get("effects", [])
				t.check(trigger_effects is Array, "%s/%s: effects é lista" % [rid, trigger_id])
				if trigger_effects is Array:
					_check_effects(rid + "/trigger " + trigger_id, trigger_effects)
		var enemies = spec.get("enemies", [])
		t.check(enemies is Array, "%s: inimigos são uma lista" % rid)
		if enemies is Array:
			var enemy_ids := {}
			for enemy in enemies:
				t.check(enemy is Dictionary, "%s: definição de inimigo é objeto" % rid)
				if not enemy is Dictionary:
					continue
				var enemy_id := str(enemy.get("id", ""))
				t.check(not enemy_id.is_empty() and not enemy_ids.has(enemy_id), "%s: ID de inimigo único" % rid)
				enemy_ids[enemy_id] = true
				var enemy_type := str(enemy.get("type", "caretaker"))
				t.check(enemy_type in ["caretaker", "resident"], "%s/%s: tipo de inimigo conhecido" % [rid, enemy_id])
				var enemy_mode := str(enemy.get("mode", "hunter"))
				if enemy_type == "resident":
					t.check(enemy_mode in ["hunter", "blocker"], "%s/%s: modo do Morador conhecido" % [rid, enemy_id])
				if enemy_type == "caretaker" or enemy_mode == "blocker":
					var enemy_tile = enemy.get("tile", null)
					t.check(enemy_tile is Array and enemy_tile.size() == 2 and typeof(enemy_tile[0]) == TYPE_INT and typeof(enemy_tile[1]) == TYPE_INT and valid_room_size and enemy_tile[0] >= 0 and enemy_tile[1] >= 0 and enemy_tile[0] < room_size[0] and enemy_tile[1] < room_size[1], "%s/%s: posição inicial válida" % [rid, enemy_id])
				if enemy_type == "resident" and enemy_mode == "hunter":
					var enemy_zone = enemy.get("zone", null)
					t.check(enemy_zone is Array and enemy_zone.size() == 4 and enemy_zone.all(func(v): return typeof(v) == TYPE_INT) and valid_room_size and enemy_zone[0] >= 0 and enemy_zone[1] >= 0 and enemy_zone[2] > 0 and enemy_zone[3] > 0 and enemy_zone[0] + enemy_zone[2] <= room_size[0] and enemy_zone[1] + enemy_zone[3] <= room_size[1], "%s/%s: zona de caça válida" % [rid, enemy_id])
				for condition_key in ["active_if", "inactive_if"]:
					if enemy.has(condition_key):
						t.check(enemy[condition_key] is Dictionary, "%s/%s: %s é objeto" % [rid, enemy_id, condition_key])
						if enemy[condition_key] is Dictionary:
							_check_cond(rid + "/enemy " + enemy_id, enemy[condition_key])
				for point_key in ["patrol", "vents"]:
					if enemy.has(point_key):
						t.check(enemy[point_key] is Array, "%s/%s: %s é lista" % [rid, enemy_id, point_key])
						if enemy[point_key] is Array:
							for point in enemy[point_key]:
								t.check(point is Array and point.size() == 2 and typeof(point[0]) == TYPE_INT and typeof(point[1]) == TYPE_INT and valid_room_size and point[0] >= 0 and point[1] >= 0 and point[0] < room_size[0] and point[1] < room_size[1], "%s/%s: ponto de %s dentro da sala" % [rid, enemy_id, point_key])
		for e in spec.get("clara_talk", []):
			_check_effects(rid, e.get("effects", []))
	for cid in NarrativeManager.choices_db:
		for o in NarrativeManager.choices_db[cid]["options"]:
			_check_cond("choice " + cid, o.get("requires", {}))
			_check_effects("choice " + cid, o.get("effects", []))
	for k in NarrativeManager.cutscenes_db:
		t.check(NarrativeManager.cutscenes_db[k].has("lines"), "cutscene %s tem linhas" % k)
	for n in range(1, 6):
		t.check(NarrativeManager.cutscenes_db.has("chapter_%d" % n), "cutscene chapter_%d" % n)
	for e in ["liberdade", "silencio", "herdeiro", "coisas_perdidas"]:
		t.check(NarrativeManager.cutscenes_db.has("ending_" + e), "cutscene do final " + e)

func _test_choice_definitions() -> void:
	for cid in NarrativeManager.choices_db:
		var definition: Dictionary = NarrativeManager.choices_db[cid]
		t.check(NarrativeManager.is_valid_choice_definition(definition), "escolha %s tem estrutura válida" % cid)
	t.check(not NarrativeManager.is_valid_choice_definition({"options": []}), "escolha sem opções é rejeitada")
	t.check(not NarrativeManager.is_valid_choice_definition({"options": ["inválida"]}), "escolha com opção não-objeto é rejeitada")
	t.check(not NarrativeManager.is_valid_choice_definition({"options": [{"text": "", "effects": []}]}), "escolha sem texto é rejeitada")
	t.check(not NarrativeManager.is_valid_choice_definition({"options": [{"text": "Opção", "requires": [], "effects": []}]}), "requisito de escolha deve ser objeto")
	t.check(not NarrativeManager.is_valid_choice_definition({"options": [{"text": "Opção", "requires": {}, "effects": {}}]}), "efeitos de escolha devem ser lista")
	t.check(not NarrativeManager.is_valid_choice_definition({"repeatable": "sim", "options": [{"text": "Opção"}]}), "repeatable deve ser booleano")

func _test_malformed_conditions() -> void:
	t.check(not NarrativeManager.check({"flags": "flag_invalida"}), "condição rejeita flags que não são lista")
	t.check(not NarrativeManager.check({"any_flags": [true]}), "condição rejeita identificador de flag inválido")
	t.check(not NarrativeManager.check({"items": ["lanterna", 42]}), "condição rejeita item com tipo inválido")
	t.check(not NarrativeManager.check({"counter": []}), "condição rejeita contador que não é objeto")
	t.check(not NarrativeManager.check({"counter": {"chaves": INF}}), "condição rejeita limite de contador não finito")
	t.check(not NarrativeManager.check({"memories_min": -1}), "condição rejeita mínimo negativo de memórias")
	t.check(not NarrativeManager.check({"chapter_min": "1"}), "condição rejeita capítulo com tipo inválido")
	t.check(not NarrativeManager.check({"unknown_condition": true}), "condição rejeita campos desconhecidos")
	NarrativeManager.flags["__counter_fraction_test__"] = 1
	t.check(not NarrativeManager.check({"counter": {"__counter_fraction_test__": 1.5}}), "condição não trunca limite fracionário de contador")
	NarrativeManager.flags.erase("__counter_fraction_test__")
	NarrativeManager.memories_found.append("__memory_fraction_test__")
	t.check(not NarrativeManager.check({"memories_min": 1.5}), "condição não trunca mínimo fracionário de memórias")
	NarrativeManager.memories_found.pop_back()

func _check_cond(where: String, c: Dictionary) -> void:
	for key in ["flags", "not_flags", "any_flags"]:
		if not c.has(key):
			continue
		var values = c[key]
		t.check(values is Array, "%s: condição '%s' é uma lista" % [where, key])
		if values is Array:
			for value in values:
				t.check(typeof(value) == TYPE_STRING and not str(value).is_empty(), "%s: condição '%s' contém identificador válido" % [where, key])
	for key in ["items", "not_items"]:
		if not c.has(key):
			continue
		var items = c[key]
		t.check(items is Array, "%s: condição '%s' é uma lista" % [where, key])
		if items is Array:
			for item in items:
				t.check(NarrativeManager.items_db.has(str(item)), "%s: item '%s' existe na condição '%s'" % [where, item, key])
	if c.has("counter"):
		var counters = c["counter"]
		t.check(counters is Dictionary, "%s: condição counter é um objeto" % where)
		if counters is Dictionary:
			for counter_id in counters:
				var minimum = counters[counter_id]
				t.check(typeof(minimum) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(minimum)) and float(minimum) >= 0.0, "%s: contador '%s' tem limite válido" % [where, counter_id])
	if c.has("memories_min"):
		var memory_min = c["memories_min"]
		t.check(typeof(memory_min) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(memory_min)) and float(memory_min) >= 0.0 and float(memory_min) <= NarrativeManager.memories_db.size(), "%s: memories_min está dentro do catálogo" % where)
	if c.has("chapter_min"):
		var chapter_min = c["chapter_min"]
		t.check(typeof(chapter_min) == TYPE_INT and NarrativeManager.chapters_db.has(int(chapter_min)), "%s: chapter_min referencia capítulo existente" % where)

func _check_effects(where: String, effects: Array) -> void:
	for index in effects.size():
		var e = effects[index]
		if not e is Dictionary:
			t.check(false, "%s: efeito %d é um objeto" % [where, index])
			continue
		if e.has("sfx"):
			t.check(typeof(e["sfx"]) == TYPE_STRING and str(e["sfx"]) in AudioManager.SOUND_NAMES, "%s: efeito sonoro existe no catálogo" % where)
		if e.has("give"):
			t.check(typeof(e["give"]) == TYPE_STRING and NarrativeManager.items_db.has(str(e["give"])), "%s: give '%s' existe" % [where, e["give"]])
		if e.has("take"):
			t.check(typeof(e["take"]) == TYPE_STRING and NarrativeManager.items_db.has(str(e["take"])), "%s: take '%s' existe" % [where, e["take"]])
		if e.has("memory"):
			t.check(typeof(e["memory"]) == TYPE_STRING and NarrativeManager.memories_db.has(str(e["memory"])), "%s: memória '%s' existe" % [where, e["memory"]])
		if e.has("doc"):
			t.check(typeof(e["doc"]) == TYPE_STRING and NarrativeManager.docs_db.has(str(e["doc"])), "%s: documento '%s' existe" % [where, e["doc"]])
		if e.has("puzzle"):
			t.check(typeof(e["puzzle"]) == TYPE_STRING and NarrativeManager.puzzles_db.has(str(e["puzzle"])), "%s: puzzle '%s' existe" % [where, e["puzzle"]])
		for nested_key in ["on_solved", "on_fail", "repeat"]:
			if e.has(nested_key):
				t.check(e[nested_key] is Array, "%s: %s deve ser uma lista" % [where, nested_key])
				if e[nested_key] is Array:
					_check_effects(where + "/" + nested_key, e[nested_key])
		if e.has("choice"):
			t.check(typeof(e["choice"]) == TYPE_STRING and NarrativeManager.choices_db.has(str(e["choice"])), "%s: escolha '%s' existe" % [where, e["choice"]])
		if e.has("cutscene"):
			t.check(typeof(e["cutscene"]) == TYPE_STRING and NarrativeManager.cutscenes_db.has(str(e["cutscene"])), "%s: cutscene '%s' existe" % [where, e["cutscene"]])
		if e.has("goto"):
			var destination = e["goto"]
			t.check(destination is Dictionary and typeof(destination.get("room", null)) == TYPE_STRING, "%s: goto tem sala textual" % where)
			if destination is Dictionary and typeof(destination.get("room", null)) == TYPE_STRING:
				var room_id: String = destination["room"]
				var dest: Dictionary = NarrativeManager.rooms_db.get(room_id, {})
				t.check(not dest.is_empty(), "%s: goto sala '%s' existe" % [where, room_id])
				if not dest.is_empty() and destination.has("spawn"):
					t.check(typeof(destination["spawn"]) == TYPE_STRING and dest.get("spawns", {}).has(destination["spawn"]), "%s: goto spawn existe em %s" % [where, room_id])
		if e.has("chapter"):
			t.check(typeof(e["chapter"]) == TYPE_INT and NarrativeManager.chapters_db.has(e["chapter"]), "%s: capítulo %s existe" % [where, e["chapter"]])
		if e.has("if"):
			t.check(e["if"] is Dictionary, "%s: if é um objeto" % where)
			if e["if"] is Dictionary:
				_check_cond(where, e["if"])
			for branch_key in ["then", "else"]:
				if e.has(branch_key):
					t.check(e[branch_key] is Array, "%s: %s é uma lista" % [where, branch_key])
					if e[branch_key] is Array:
						_check_effects(where + "/" + branch_key, e[branch_key])
		if e.has("say"):
			var say_data = e["say"]
			t.check(say_data is Dictionary and typeof(say_data.get("text", null)) == TYPE_STRING, "%s: say contém texto" % where)
		if e.has("inspect"):
			var inspect_data = e["inspect"]
			t.check(inspect_data is Dictionary, "%s: inspect é um objeto" % where)
		if e.has("noise"):
			var noise_data = e["noise"]
			t.check(noise_data is Dictionary, "%s: noise é um objeto" % where)
			if noise_data is Dictionary and noise_data.has("tile"):
				var noise_tile = noise_data["tile"]
				t.check(noise_tile is Array and noise_tile.size() == 2 and typeof(noise_tile[0]) == TYPE_INT and typeof(noise_tile[1]) == TYPE_INT, "%s: noise.tile tem duas coordenadas inteiras" % where)
		if e.has("peek"):
			var peek_data = e["peek"]
			t.check(peek_data is Dictionary, "%s: peek é um objeto" % where)
			if peek_data is Dictionary:
				var peek_tile = peek_data.get("tile", null)
				t.check(peek_tile is Array and peek_tile.size() == 2 and typeof(peek_tile[0]) == TYPE_INT and typeof(peek_tile[1]) == TYPE_INT, "%s: peek.tile tem duas coordenadas inteiras" % where)
		if e.has("battery"):
			t.check(typeof(e["battery"]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(e["battery"])), "%s: bateria tem valor finito" % where)
		if e.has("wait"):
			t.check(typeof(e["wait"]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(e["wait"])) and float(e["wait"]) >= 0.0, "%s: espera tem duração válida" % where)
		if e.has("shake"):
			t.check(typeof(e["shake"]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(e["shake"])) and float(e["shake"]) >= 0.0, "%s: tremor tem intensidade válida" % where)
