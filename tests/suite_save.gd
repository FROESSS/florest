extends Node
## Salvamento: ida e volta, validação, backup, arquivo corrompido, versão futura, local no user://.
var t

func run() -> void:
	GameManager.new_game()
	GameManager.deaths = 9
	GameManager.session_ended = 4
	GameManager.enemy_speed_mult = 0.55
	GameManager.docs_opened = 3
	GameManager.test_choices["residual"] = 1
	GameManager.test_puzzle_answers["residual"] = true
	GameManager.new_game()
	t.check(GameManager.deaths == 0, "novo jogo reinicia contador de mortes")
	t.check(GameManager.session_ended == 0 and is_equal_approx(GameManager.enemy_speed_mult, 1.0), "novo jogo limpa estado residual de sessão e velocidade da IA")
	t.check(GameManager.docs_opened == 0 and GameManager.test_choices.is_empty() and GameManager.test_puzzle_answers.is_empty(), "novo jogo limpa dados auxiliares residuais")
	GameManager.current_room = "c3_refeitorio"
	GameManager.chapter = 3
	GameManager.last_spawn = "oeste"
	GameManager.last_safe_pos = Vector2(100, 120)
	GameManager.battery = 42.5
	GameManager.play_time = 123.0
	GameManager.flashlight_on = true
	InventoryManager.add_item("lanterna")
	InventoryManager.add_item("chave_servico")
	NarrativeManager.set_flag("tissue_burned")
	NarrativeManager.add_counter("clara_trust", 2)
	NarrativeManager.add_memory("ursinho")
	NarrativeManager.add_document("diario_marta")
	NarrativeManager.set_objective("Teste")
	t.check(SaveManager.SAVE_DIR.begins_with("user://"), "saves ficam em user:// (não na pasta do jogo)")
	t.check(SaveManager.save_to("slot3"), "salva em slot3")
	var st := SaveManager.build_state()
	t.check(st["flashlight_on"] == false, "estado transitório (lanterna ligada) não é salvo")
	# muda tudo e recarrega
	GameManager.new_game()
	t.check(InventoryManager.items.is_empty() and not NarrativeManager.has_flag("tissue_burned"), "novo jogo zera o estado")
	t.check(SaveManager.load_slot("slot3"), "carrega slot3")
	t.check(GameManager.current_room == "c3_refeitorio" and GameManager.chapter == 3, "sala e capítulo restaurados")
	t.check(is_equal_approx(GameManager.battery, 42.5), "bateria restaurada")
	t.check(InventoryManager.has_item("lanterna") and InventoryManager.has_item("chave_servico"), "inventário restaurado")
	t.check(NarrativeManager.has_flag("tissue_burned") and NarrativeManager.counter("clara_trust") == 2, "flags e contadores restaurados (int, não float)")
	t.check(typeof(NarrativeManager.get_flag("clara_trust")) == TYPE_INT, "contador volta como inteiro")
	t.check(NarrativeManager.memories_found == ["ursinho"] and NarrativeManager.docs_found == ["diario_marta"], "memórias/documentos restaurados")
	t.check(NarrativeManager.objective == "Teste", "objetivo restaurado")
	t.check(GameManager.has_pending_pos and GameManager.pending_pos == Vector2(100, 120), "posição segura restaurada")
	# segundo save cria backup
	t.check(SaveManager.save_to("slot3"), "sobrescreve slot3")
	t.check(FileAccess.file_exists(SaveManager.path_for("slot3") + ".bak"), "backup criado antes de sobrescrever")
	# recuperação pelo backup quando o arquivo principal está corrompido
	var primary := FileAccess.open(SaveManager.path_for("slot3"), FileAccess.WRITE)
	primary.store_string("{save principal corrompido")
	primary.close()
	t.check(not SaveManager.read_slot("slot3").is_empty(), "backup válido recupera slot com arquivo principal corrompido")
	t.check(SaveManager.load_slot("slot3"), "slot recuperado pelo backup pode ser carregado")
	# Salvar sobre um principal corrompido não pode destruir o backup recuperável.
	t.check(SaveManager.save_to("slot3"), "salva normalmente após recuperar dados do backup")
	t.check(SaveManager._is_valid_save_file(SaveManager.path_for("slot3") + ".bak"), "backup anterior válido é preservado ao substituir principal corrompido")
	# arquivo corrompido
	var f := FileAccess.open(SaveManager.path_for("slot2"), FileAccess.WRITE)
	f.store_string("{isto não é json")
	f.close()
	t.check(SaveManager.read_slot("slot2").is_empty(), "save corrompido é rejeitado")
	t.check(not SaveManager.load_slot("slot2"), "load de save corrompido falha sem alterar estado")
	# versão futura
	var future := SaveManager.build_state()
	future["version"] = 999
	var f2 := FileAccess.open(SaveManager.path_for("slot2"), FileAccess.WRITE)
	f2.store_string(JSON.stringify(future))
	f2.close()
	t.check(SaveManager.read_slot("slot2").is_empty(), "save de versão futura é rejeitado")
	# migração nunca deve assumir que dados aninhados são confiáveis
	var malformed := SaveManager.build_state()
	malformed["version"] = 1
	malformed["narrative"] = "estrutura inválida"
	var f3 := FileAccess.open(SaveManager.path_for("slot2"), FileAccess.WRITE)
	f3.store_string(JSON.stringify(malformed))
	f3.close()
	t.check(SaveManager.read_slot("slot2").is_empty(), "migração rejeita narrativa corrompida sem interromper o jogo")
	malformed["version"] = "versão inválida"
	var f4 := FileAccess.open(SaveManager.path_for("slot2"), FileAccess.WRITE)
	f4.store_string(JSON.stringify(malformed))
	f4.close()
	t.check(SaveManager.read_slot("slot2").is_empty(), "rejeita versão com tipo inválido")
	# sala inválida / bateria inválida
	var bad := SaveManager.build_state()
	bad["room"] = "sala_que_nao_existe"
	t.check(SaveManager.validate(bad) != "", "valida sala inexistente")
	bad = SaveManager.build_state()
	bad["battery"] = 500
	t.check(SaveManager.validate(bad) != "", "valida bateria fora do intervalo")
	bad = SaveManager.build_state()
	bad["inventory"] = "x"
	t.check(SaveManager.validate(bad) != "", "valida inventário inválido")
	bad = SaveManager.build_state()
	bad["inventory"] = ["lanterna", 42]
	t.check(SaveManager.validate(bad) != "", "valida tipos internos do inventário")
	bad = SaveManager.build_state()
	bad["pos"] = [100, "coordenada inválida"]
	t.check(SaveManager.validate(bad) != "", "valida tipos internos da posição")
	bad = SaveManager.build_state()
	bad["play_time"] = -1
	t.check(SaveManager.validate(bad) != "", "rejeita tempo de jogo negativo")
	bad = SaveManager.build_state()
	bad["narrative"]["flags"] = "flags inválidas"
	t.check(SaveManager.validate(bad) != "", "valida estrutura interna das flags narrativas")
	bad = SaveManager.build_state()
	bad["narrative"]["attempts"] = ["tentativa inválida"]
	t.check(SaveManager.validate(bad) != "", "valida estrutura interna das tentativas de puzzle")
	bad = SaveManager.build_state()
	bad["player"] = {"stamina": 101.0}
	t.check(SaveManager.validate(bad) != "", "rejeita estamina fora do intervalo")
	bad = SaveManager.build_state()
	bad["player"] = {"wound": 4}
	t.check(SaveManager.validate(bad) != "", "rejeita nível de ferimento inválido")
	bad = SaveManager.build_state()
	bad["player"] = {"evo_selected": "evolucao_inexistente"}
	t.check(SaveManager.validate(bad) != "", "rejeita evolução selecionada inexistente")
	bad = SaveManager.build_state()
	bad["world"] = {"holes": {"sala_inexistente": [{"tile": [3, 3]}]}}
	t.check(SaveManager.validate(bad) != "", "rejeita buracos associados a sala inexistente")
	bad = SaveManager.build_state()
	bad["world"] = {"holes": {"c3_refeitorio": [{"tile": [999, 999]}]}}
	t.check(SaveManager.validate(bad) != "", "rejeita buracos fora dos limites da sala")
	var hole_test_room: Dictionary = NarrativeManager.rooms_db["c3_refeitorio"]
	var hole_test_spawn: Array = hole_test_room["spawns"].values()[0]
	t.check(not SaveManager._is_hole_tile_allowed(hole_test_room, int(hole_test_spawn[0]), int(hole_test_spawn[1])), "rejeita buraco sobre spawn reservado")
	t.check(not SaveManager.save_to("../slot-invalido"), "recusa nomes de slot fora da lista permitida")
	# Estado aninhado do mundo: posições empurradas, fugas do Morador e mortes.
	bad = SaveManager.build_state()
	bad["world"] = {"pushed": {"s2c01_escombros:caixote": [18.5, 14]}}
	t.check(SaveManager.validate(bad) != "", "rejeita coordenada fracionária de objeto empurrado")
	bad = SaveManager.build_state()
	bad["world"] = {"pushed": {"s2c01_escombros:objeto_fantasma": [18, 14]}}
	t.check(SaveManager.validate(bad) != "", "rejeita objeto empurrado inexistente")
	bad = SaveManager.build_state()
	bad["world"] = {"resident": {"c3_tunel": {"retreats": -1}}}
	t.check(SaveManager.validate(bad) != "", "rejeita contador negativo de fugas do Morador")
	bad = SaveManager.build_state()
	bad["world"] = {"resident": {"c3_tunel": {"retreats": 1, "cooldown_remaining": 18.1}}}
	t.check(SaveManager.validate(bad) != "", "rejeita proteção de retorno acima do limite")
	bad = SaveManager.build_state()
	bad["world"] = {"resident": {"c3_tunel": {"retreats": 1, "cooldown_remaining": INF}}}
	t.check(SaveManager.validate(bad) != "", "rejeita proteção de retorno não finita")
	bad = SaveManager.build_state()
	bad["world"] = {"resident": "estado inválido"}
	t.check(SaveManager.validate(bad) != "", "rejeita registro do Morador com tipo inválido")
	bad = SaveManager.build_state()
	bad["world"] = {"deaths": -1}
	t.check(SaveManager.validate(bad) != "", "rejeita contador negativo de mortes")
	bad = SaveManager.build_state()
	bad["world"] = {"pushed": {"s2c01_escombros:caixote": [18, 14]}}
	t.check(SaveManager.validate(bad) == "", "aceita posição válida de objeto empurrável existente")
	# itens desconhecidos descartados
	var d := SaveManager.build_state()
	d["inventory"] = ["lanterna", "item_fantasma"]
	GameManager.new_game()
	d["world"] = {"deaths": 7}
	GameManager.deaths = 0
	SaveManager.apply_state(d)
	t.check(InventoryManager.items == ["lanterna"], "itens desconhecidos são descartados no load")
	t.check(GameManager.deaths == 7, "contador de mortes é restaurado do estado persistente")
	# latest_slot / info
	t.check(SaveManager.latest_slot() != "", "latest_slot encontra o save mais recente")
	t.check(SaveManager.slot_info("slot3").exists, "slot_info")
	for s in SaveManager.SLOTS:
		SaveManager.delete_slot(s)
	t.check(not SaveManager.has_any(), "delete_slot remove saves")
	# configurações persistem
	SettingsManager.volume_music = 0.33
	SettingsManager.reduce_shake = true
	SettingsManager.save_settings()
	SettingsManager.volume_music = 0.8
	SettingsManager.reduce_shake = false
	SettingsManager.load_settings()
	t.check(is_equal_approx(SettingsManager.volume_music, 0.33) and SettingsManager.reduce_shake, "configurações persistem")
	SettingsManager.volume_music = 0.8
	SettingsManager.reduce_shake = false
	SettingsManager.save_settings()
	GameManager.new_game()
