extends Node
## Etapa 7: remapeamento de teclas (InputMap), conflitos, restauração, persistência e UI.
var t

func _press(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.pressed = down
	Input.parse_input_event(ev)

func _has_key(action: String, k: int) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == k:
			return true
	return false

func run() -> void:
	SettingsManager.reset_bindings(true)
	_test_defaults()
	_test_settings_normalization()
	await _test_rebind_and_inputmap()
	_test_conflicts()
	_test_reserved_and_alternates()
	_test_invalid_binding_values()
	_test_persistence()
	_test_gamepad_rebind_and_persistence()
	await _test_ui()
	await _test_gameplay_with_remap()
	SettingsManager.reset_bindings(true)
	SettingsManager.save_settings()

func _test_settings_normalization() -> void:
	var previous := {
		"volume_master": SettingsManager.volume_master,
		"walk_speed": SettingsManager.walk_speed,
		"run_speed": SettingsManager.run_speed,
	}
	SettingsManager.volume_master = INF
	SettingsManager.walk_speed = INF
	SettingsManager.run_speed = 30.0
	SettingsManager._normalize_settings()
	t.check(is_finite(SettingsManager.volume_master) and SettingsManager.volume_master == 0.9, "volume inválido retorna ao padrão")
	t.check(SettingsManager.walk_speed == 70.0 and SettingsManager.run_speed >= SettingsManager.walk_speed, "velocidades inválidas normalizadas e corrida não fica mais lenta")
	SettingsManager.volume_master = previous["volume_master"]
	SettingsManager.walk_speed = previous["walk_speed"]
	SettingsManager.run_speed = previous["run_speed"]
	SettingsManager._normalize_settings()

func _test_defaults() -> void:
	var used := {}
	var dup := false
	for a in SettingsManager.ACTION_ORDER:
		t.check(InputMap.has_action(a), "ação '%s' registrada no InputMap" % a)
		t.check(SettingsManager.bindings[a][0] != KEY_NONE, "ação '%s' tem tecla principal" % a)
		for k in SettingsManager.bindings[a]:
			if k != KEY_NONE:
				if used.has(k):
					dup = true
				used[k] = true
	t.check(not dup, "controles padrão sem conflitos")
	t.check(_has_key("interact", KEY_E) and _has_key("move_left", KEY_A) and _has_key("move_left", KEY_LEFT), "padrão: E interage, A/← esquerda")
	t.check(_has_key("heal", KEY_H) and _has_key("run", KEY_SHIFT) and _has_key("flashlight", KEY_F), "padrão: H kit, Shift corre, F lanterna")

func _test_rebind_and_inputmap() -> void:
	var r := SettingsManager.rebind("interact", 0, KEY_U)
	t.check(r["ok"], "interagir → U")
	t.check(_has_key("interact", KEY_U) and not _has_key("interact", KEY_E), "InputMap atualizado (U sim, E não)")
	_press(KEY_U, true)
	await get_tree().process_frame
	await get_tree().process_frame
	t.check(Input.is_action_pressed("interact"), "U passa a acionar 'interagir'")
	_press(KEY_U, false)
	await get_tree().process_frame
	_press(KEY_E, true)
	await get_tree().process_frame
	await get_tree().process_frame
	t.check(not Input.is_action_pressed("interact"), "E não aciona mais 'interagir'")
	_press(KEY_E, false)
	await get_tree().process_frame
	t.check(SettingsManager.key_name("interact") == "U", "nome da tecla exibido: %s" % SettingsManager.key_name("interact"))
	for pair in [["move_up", KEY_I], ["move_down", KEY_K], ["run", KEY_Z], ["flashlight", KEY_G], ["inventory", KEY_B], ["journal", KEY_N], ["heal", KEY_V]]:
		t.check(SettingsManager.rebind(pair[0], 0, pair[1])["ok"], "%s → %s" % [pair[0], pair[1]])
		t.check(_has_key(pair[0], pair[1]), "InputMap tem a nova tecla de %s" % pair[0])
	SettingsManager.reset_bindings(true)

func _test_conflicts() -> void:
	SettingsManager.rebind("interact", 0, KEY_U)
	var r := SettingsManager.rebind("flashlight", 0, KEY_U)
	t.check(not r["ok"] and r["conflict"] == "interact", "conflito detectado: U já está em 'interact'")
	t.check(SettingsManager.bindings["flashlight"][0] == KEY_F and SettingsManager.bindings["interact"][0] == KEY_U, "conflito sem 'trocar' não altera nada")
	t.check(SettingsManager.find_conflict(KEY_U, "flashlight") == "interact", "find_conflict informa a ação")
	var s := SettingsManager.rebind("flashlight", 0, KEY_U, true)
	t.check(s["ok"] and SettingsManager.bindings["flashlight"][0] == KEY_U and SettingsManager.bindings["interact"][0] == KEY_F, "trocar: as duas ações permutam as teclas")
	t.check(_has_key("flashlight", KEY_U) and _has_key("interact", KEY_F) and not _has_key("flashlight", KEY_F), "InputMap reflete a troca")
	# nunca deixa uma ação sem tecla
	SettingsManager.reset_bindings(true)
	var bad := SettingsManager.rebind("heal", 1, KEY_J, true)   # J é a única tecla de 'journal'; heal[1] está vazio
	t.check(not bad["ok"], "troca que deixaria outra ação sem tecla é recusada")
	for a in SettingsManager.ACTION_ORDER:
		t.check(SettingsManager.bindings[a][0] != KEY_NONE, "'%s' mantém tecla principal" % a)
	SettingsManager.reset_bindings(true)

func _test_reserved_and_alternates() -> void:
	t.check(not SettingsManager.rebind("interact", 0, KEY_ESCAPE)["ok"], "Esc é reservada (não pode ir para outras ações)")
	t.check(SettingsManager.rebind("interact", 1, KEY_SPACE)["ok"] and _has_key("interact", KEY_SPACE) and _has_key("interact", KEY_E), "segunda tecla (alternativa) para interagir")
	t.check(not SettingsManager.rebind("interact", 0, KEY_SPACE)["ok"], "mesma tecla nos dois espaços da mesma ação é recusada")
	SettingsManager.clear_alternate("interact")
	t.check(not _has_key("interact", KEY_SPACE), "limpar alternativa")
	t.check(SettingsManager.rebind("pause", 0, KEY_ESCAPE)["ok"], "pausa pode manter Esc")
	SettingsManager.reset_bindings(true)

func _test_invalid_binding_values() -> void:
	t.check(not SettingsManager.rebind("interact", 0, -2)["ok"], "teclado rejeita código negativo")
	t.check(not SettingsManager.rebind("interact", 0, KEY_NONE)["ok"], "teclado rejeita tecla vazia como principal")
	var cfg := ConfigFile.new()
	cfg.load(SettingsManager.SETTINGS_PATH)
	cfg.set_value("controls", "run", [KEY_SHIFT + 0.5, KEY_NONE])
	cfg.save(SettingsManager.SETTINGS_PATH)
	SettingsManager.load_settings()
	t.check(SettingsManager.bindings["run"][0] == KEY_SHIFT, "teclado rejeita código fracionário salvo e restaura padrões")
	cfg.load(SettingsManager.SETTINGS_PATH)
	cfg.set_value("gamepad", "run", [JOY_BUTTON_LEFT_SHOULDER + 0.5, JOY_BUTTON_INVALID])
	cfg.save(SettingsManager.SETTINGS_PATH)
	SettingsManager.load_settings()
	t.check(SettingsManager.pad_bindings["run"][0] == JOY_BUTTON_LEFT_SHOULDER, "gamepad rejeita botão fracionário salvo e restaura padrões")
	SettingsManager.reset_bindings(true)
	SettingsManager.save_settings()

func _test_persistence() -> void:
	SettingsManager.rebind("interact", 0, KEY_U)
	SettingsManager.rebind("move_right", 0, KEY_L)
	SettingsManager.rebind("heal", 1, KEY_Y)
	SettingsManager.save_settings()
	SettingsManager.reset_bindings(true)
	t.check(SettingsManager.bindings["interact"][0] == KEY_E, "estado em memória foi restaurado ao padrão")
	SettingsManager.load_settings()   # equivale a fechar e abrir o jogo
	t.check(SettingsManager.bindings["interact"][0] == KEY_U and SettingsManager.bindings["move_right"][0] == KEY_L and SettingsManager.bindings["heal"][1] == KEY_Y, "controles persistem após recarregar")
	t.check(_has_key("interact", KEY_U) and not _has_key("interact", KEY_E) and _has_key("move_right", KEY_L), "InputMap reconstruído ao carregar")
	# configuração corrompida/inconsistente volta ao padrão
	var cfg := ConfigFile.new()
	cfg.load(SettingsManager.SETTINGS_PATH)
	cfg.set_value("controls", "run", [KEY_U, KEY_NONE])   # Q já usado por 'interact'
	cfg.save(SettingsManager.SETTINGS_PATH)
	SettingsManager.load_settings()
	t.check(SettingsManager.bindings["run"][0] == KEY_SHIFT and SettingsManager.bindings["interact"][0] == KEY_E, "configuração com tecla duplicada → padrão seguro")
	cfg.set_value("controls", "run", "lixo")
	cfg.save(SettingsManager.SETTINGS_PATH)
	SettingsManager.load_settings()
	t.check(SettingsManager.bindings["run"][0] == KEY_SHIFT, "configuração com tipo inválido → padrão seguro")
	SettingsManager.reset_bindings(true)
	SettingsManager.save_settings()

func _test_ui() -> void:
	var ui := ControlsUI.new()
	add_child(ui)
	await get_tree().process_frame
	t.check(ui.rows.size() == SettingsManager.ACTION_ORDER.size(), "UI lista todas as ações (%d)" % ui.rows.size())
	t.check((ui.rows["interact"][0] as Button).text == "E", "UI mostra a tecla atual")
	ui.begin_listen("run", 0)
	ui.on_key(KEY_Z)
	t.check(SettingsManager.bindings["run"][0] == KEY_Z and (ui.rows["run"][0] as Button).text == "Z", "UI: remapear correr → Z")
	ui.begin_listen("flashlight", 0)
	ui.on_key(KEY_Z)
	t.check(not ui.pending.is_empty() and ui.swap_btn.visible and ui.msg.text.contains("já está"), "UI: informa que a tecla já está atribuída")
	t.check(SettingsManager.bindings["flashlight"][0] == KEY_F, "UI: nada muda enquanto o conflito não é resolvido")
	ui._cancel_pending()
	t.check(SettingsManager.bindings["flashlight"][0] == KEY_F and ui.pending.is_empty(), "UI: cancelar mantém as teclas")
	ui.begin_listen("flashlight", 0)
	ui.on_key(KEY_Z)
	ui._confirm_swap()
	t.check(SettingsManager.bindings["flashlight"][0] == KEY_Z and SettingsManager.bindings["run"][0] == KEY_F, "UI: trocar permuta as teclas")
	ui.begin_listen("interact", 0)
	ui.on_key(KEY_ESCAPE)
	t.check(SettingsManager.bindings["interact"][0] == KEY_E and ui.listening_action == "", "UI: Esc cancela a escuta")
	t.check(SettingsManager.controls_hint().contains("Z") and SettingsManager.controls_hint().contains("F"), "dica de controles reflete as teclas")
	ui.reset_defaults()
	t.check(SettingsManager.bindings["run"][0] == KEY_SHIFT and (ui.rows["run"][0] as Button).text.length() > 0, "UI: restaurar padrões")
	t.check(SettingsManager.bindings["flashlight"][0] == KEY_F, "padrões restaurados (lanterna = F)")
	t.check(ui.pad_rows.size() == SettingsManager.ACTION_ORDER.size(), "UI lista ações do controle")
	ui.begin_pad_listen("interact", 0)
	ui.on_pad_button(JOY_BUTTON_GUIDE)
	t.check(SettingsManager.pad_bindings["interact"][0] == JOY_BUTTON_GUIDE and (ui.pad_rows["interact"][0] as Button).text == "Guide", "UI: remapear botão de controle")
	ui.reset_defaults()
	ui.queue_free()
	await get_tree().process_frame

func _test_gameplay_with_remap() -> void:
	GameManager.new_game()
	GameManager.test_mode = true
	SettingsManager.rebind("move_right", 0, KEY_L)
	SettingsManager.rebind("move_right", 1, KEY_NONE) if false else null
	var a := await TestHelpers.make_arena(self, "c1_corredor", Vector2i(2, 8))
	var p: Player = a["player"]
	var x0 := p.position.x
	_press(KEY_D, true)
	await get_tree().create_timer(0.3).timeout
	_press(KEY_D, false)
	t.check(absf(p.position.x - x0) < 1.0, "tecla antiga (D) não move mais")
	_press(KEY_L, true)
	await get_tree().create_timer(0.3).timeout
	_press(KEY_L, false)
	t.check(p.position.x - x0 > 5.0, "nova tecla (L) move para a direita")
	a["room"].queue_free()
	p.queue_free()
	await get_tree().process_frame
	SettingsManager.reset_bindings(true)

func _test_gamepad_rebind_and_persistence() -> void:
	SettingsManager.reset_bindings(true)
	t.check(SettingsManager.pad_bindings["interact"][0] == JOY_BUTTON_A, "gamepad padrão: A interage")
	t.check(SettingsManager.pad_bindings["move_left"][0] == JOY_BUTTON_DPAD_LEFT, "gamepad padrão: D-pad movimenta")
	var conflict := SettingsManager.rebind_pad("interact", 0, JOY_BUTTON_X)
	t.check(not conflict["ok"] and conflict["conflict"] == "inventory", "gamepad: conflito de botão é detectado")
	var swapped := SettingsManager.rebind_pad("interact", 0, JOY_BUTTON_X, true)
	t.check(swapped["ok"] and SettingsManager.pad_bindings["interact"][0] == JOY_BUTTON_X and SettingsManager.pad_bindings["inventory"][0] == JOY_BUTTON_A, "gamepad: troca de atribuições funciona")
	var has_pad_event := false
	for event in InputMap.action_get_events("interact"):
		if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X:
			has_pad_event = true
	t.check(has_pad_event, "gamepad: InputMap recebe o novo botão")
	var has_axis := false
	for event in InputMap.action_get_events("move_right"):
		if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X and event.axis_value > 0.0:
			has_axis = true
	t.check(has_axis, "gamepad: analógico esquerdo continua movimentando")
	SettingsManager.save_settings()
	SettingsManager.reset_bindings(true)
	t.check(SettingsManager.pad_bindings["interact"][0] == JOY_BUTTON_A, "reset restaura botões padrão")
	SettingsManager.load_settings()
	t.check(SettingsManager.pad_bindings["interact"][0] == JOY_BUTTON_X and SettingsManager.pad_bindings["inventory"][0] == JOY_BUTTON_A, "gamepad: botões persistem após recarregar")
	var cfg := ConfigFile.new()
	cfg.load(SettingsManager.SETTINGS_PATH)
	cfg.set_value("gamepad", "heal", [JOY_BUTTON_X, JOY_BUTTON_INVALID])
	cfg.save(SettingsManager.SETTINGS_PATH)
	SettingsManager.load_settings()
	t.check(SettingsManager.pad_bindings["interact"][0] == JOY_BUTTON_A and SettingsManager.pad_bindings["heal"][0] == JOY_BUTTON_B, "gamepad: configuração com duplicata volta ao padrão")
	SettingsManager.reset_bindings(true)
	SettingsManager.save_settings()
