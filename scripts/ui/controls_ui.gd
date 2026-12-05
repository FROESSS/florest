class_name ControlsUI
extends Control
## Remapeamento independente de teclado e gamepad, com conflitos, troca e persistência.

signal closed

var rows: Dictionary = {}
var pad_rows: Dictionary = {}
var msg: Label
var listening_action: String = ""
var listening_slot: int = -1
var listening_mode: String = "keyboard"
var pending: Dictionary = {}
var pad_pending: Dictionary = {}
var swap_btn: Button
var cancel_btn: Button
var back_btn: Button
var keyboard_page: VBoxContainer
var pad_page: VBoxContainer
var keyboard_tab: Button
var pad_tab: Button
var column_header: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 1.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := UIKit.panel(Vector2(60, 2), Vector2(520, 356))
	panel.add_theme_stylebox_override("panel", UIKit.box(Color(0.05, 0.05, 0.07, 1.0)))
	add_child(panel)
	var title := UIKit.label("CONTROLES", 13, Color("e6d27a"), false)
	title.position = Vector2(12, 6)
	panel.add_child(title)

	var tabs := HBoxContainer.new()
	tabs.position = Vector2(12, 22)
	tabs.add_theme_constant_override("separation", 6)
	panel.add_child(tabs)
	keyboard_tab = UIKit.button("TECLADO", 10)
	keyboard_tab.custom_minimum_size = Vector2(92, 18)
	keyboard_tab.pressed.connect(func() -> void: _select_mode("keyboard"))
	tabs.add_child(keyboard_tab)
	pad_tab = UIKit.button("CONTROLE", 10)
	pad_tab.custom_minimum_size = Vector2(92, 18)
	pad_tab.pressed.connect(func() -> void: _select_mode("gamepad"))
	tabs.add_child(pad_tab)

	column_header = UIKit.label("", 10, UIKit.DIM, false)
	column_header.position = Vector2(12, 43)
	column_header.size = Vector2(496, 14)
	panel.add_child(column_header)
	keyboard_page = VBoxContainer.new()
	keyboard_page.position = Vector2(12, 58)
	keyboard_page.size = Vector2(496, 228)
	keyboard_page.add_theme_constant_override("separation", 0)
	panel.add_child(keyboard_page)
	pad_page = VBoxContainer.new()
	pad_page.position = Vector2(12, 58)
	pad_page.size = Vector2(496, 228)
	pad_page.add_theme_constant_override("separation", 0)
	panel.add_child(pad_page)

	for action in SettingsManager.ACTION_ORDER:
		_add_action_row(action, keyboard_page, rows, false)
		_add_action_row(action, pad_page, pad_rows, true)

	msg = UIKit.label("Teclado: selecione uma tecla. Controle: pressione o botão desejado. Esc cancela.", 10, UIKit.DIM)
	msg.position = Vector2(12, 292)
	msg.size = Vector2(496, 28)
	panel.add_child(msg)
	var footer := HBoxContainer.new()
	footer.position = Vector2(12, 326)
	footer.add_theme_constant_override("separation", 5)
	panel.add_child(footer)
	swap_btn = UIKit.button("Trocar", 10)
	swap_btn.visible = false
	swap_btn.pressed.connect(_confirm_swap)
	footer.add_child(swap_btn)
	cancel_btn = UIKit.button("Cancelar troca", 10)
	cancel_btn.visible = false
	cancel_btn.pressed.connect(_cancel_pending)
	footer.add_child(cancel_btn)
	var reset := UIKit.button("Restaurar padrões", 10)
	reset.pressed.connect(reset_defaults)
	footer.add_child(reset)
	back_btn = UIKit.button(LocalizationManager.t("menu.back"), 10)
	back_btn.pressed.connect(_close)
	footer.add_child(back_btn)
	refresh()
	_select_mode("keyboard")
	(rows["move_up"][0] as Button).grab_focus()

func _add_action_row(action: String, parent: VBoxContainer, target: Dictionary, is_pad: bool) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 17)
	var label := UIKit.label(SettingsManager.ACTION_LABELS[action], 10, UIKit.TEXT, false)
	label.custom_minimum_size = Vector2(215, 0)
	row.add_child(label)
	var buttons: Array = []
	for slot in 2:
		var button := UIKit.button("", 10)
		_compact(button)
		button.custom_minimum_size = Vector2(105, 16)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var act := action
		var sl := slot
		if is_pad:
			button.pressed.connect(func() -> void: begin_pad_listen(act, sl))
		else:
			button.pressed.connect(func() -> void: begin_listen(act, sl))
		row.add_child(button)
		buttons.append(button)
	parent.add_child(row)
	target[action] = buttons

func _compact(button: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.set_content_margin_all(1)
		button.add_theme_stylebox_override(state, style)

func _select_mode(mode: String) -> void:
	listening_action = ""
	pending = {}
	pad_pending = {}
	swap_btn.visible = false
	cancel_btn.visible = false
	listening_mode = mode
	keyboard_page.visible = mode == "keyboard"
	pad_page.visible = mode == "gamepad"
	column_header.text = "Ação                         Principal       Alternativa" if mode == "keyboard" else "Ação                         Botão 1            Botão 2"
	keyboard_tab.disabled = mode == "keyboard"
	pad_tab.disabled = mode == "gamepad"
	msg.text = "Selecione uma tecla e pressione a nova. Esc cancela." if mode == "keyboard" else "Selecione um campo e pressione o botão do controle. O analógico esquerdo continua ativo."
	refresh()

func refresh() -> void:
	for action in rows:
		for slot in 2:
			(rows[action][slot] as Button).text = SettingsManager.key_name(action, slot)
	for action in pad_rows:
		for slot in 2:
			(pad_rows[action][slot] as Button).text = SettingsManager.pad_button_name(int(SettingsManager.pad_bindings[action][slot]))

func begin_listen(action: String, slot: int) -> void:
	_select_mode("keyboard")
	listening_action = action
	listening_slot = slot
	pending = {}
	swap_btn.visible = false
	cancel_btn.visible = false
	(rows[action][slot] as Button).text = "..."
	msg.text = "Pressione a nova tecla para '%s' (Esc cancela)." % SettingsManager.ACTION_LABELS[action]

func begin_pad_listen(action: String, slot: int) -> void:
	_select_mode("gamepad")
	listening_action = action
	listening_slot = slot
	pad_pending = {}
	swap_btn.visible = false
	cancel_btn.visible = false
	(pad_rows[action][slot] as Button).text = "..."
	msg.text = "Pressione o botão desejado para '%s' (Esc cancela)." % SettingsManager.ACTION_LABELS[action]

func _input(event: InputEvent) -> void:
	if listening_action == "":
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			if not pending.is_empty() or not pad_pending.is_empty():
				_cancel_pending()
			else:
				_close()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var keycode: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			listening_action = ""
			refresh()
			msg.text = "Alteração cancelada."
			return
		if listening_mode == "keyboard":
			get_viewport().set_input_as_handled()
			on_key(keycode)
	elif listening_mode == "gamepad" and event is InputEventJoypadButton and event.pressed:
		get_viewport().set_input_as_handled()
		on_pad_button(event.button_index)
	elif listening_mode == "gamepad" and event is InputEventJoypadMotion and absf(event.axis_value) >= 0.65:
		get_viewport().set_input_as_handled()
		var direction_index := 1 if event.axis_value > 0.0 else 0
		var encoded_binding: int = -2 - (int(event.axis) * 2 + direction_index)
		on_pad_button(encoded_binding)

func on_key(keycode: int) -> void:
	if listening_action == "" or listening_mode != "keyboard":
		return
	if keycode == KEY_ESCAPE and listening_action != "pause":
		listening_action = ""
		refresh()
		msg.text = "Alteração cancelada."
		return
	var result := SettingsManager.rebind(listening_action, listening_slot, keycode, false)
	if result["ok"]:
		msg.text = "'%s' agora usa %s." % [SettingsManager.ACTION_LABELS[listening_action], SettingsManager._keycode_text(keycode)]
		listening_action = ""
		SettingsManager.save_settings()
		refresh()
		AudioManager.play_sfx("confirm", -8.0)
	elif result["reason"] == "conflito":
		pending = {"action": listening_action, "slot": listening_slot, "key": keycode, "other": result["conflict"]}
		msg.text = "A tecla %s já está em '%s'. Trocar as teclas das duas ações ou cancelar?" % [SettingsManager._keycode_text(keycode), SettingsManager.ACTION_LABELS[result["conflict"]]]
		swap_btn.visible = true
		cancel_btn.visible = true
		listening_action = ""
		swap_btn.grab_focus()
		AudioManager.play_sfx("error", -8.0)
	elif result["reason"] == "reservada":
		msg.text = "A tecla Esc é reservada para pausa/voltar."
		listening_action = ""
		refresh()
	else:
		msg.text = "Não foi possível usar essa tecla (%s)." % result["reason"]
		listening_action = ""
		refresh()

func on_pad_button(button_index: int) -> void:
	if listening_action == "" or listening_mode != "gamepad":
		return
	var result := SettingsManager.rebind_pad(listening_action, listening_slot, button_index, false)
	if result["ok"]:
		msg.text = "'%s' agora usa %s." % [SettingsManager.ACTION_LABELS[listening_action], SettingsManager.pad_button_name(button_index)]
		listening_action = ""
		SettingsManager.save_settings()
		refresh()
		AudioManager.play_sfx("confirm", -8.0)
	elif result["reason"] == "conflito":
		pad_pending = {"action": listening_action, "slot": listening_slot, "button": button_index, "other": result["conflict"]}
		msg.text = "Esse botão já está em '%s'. Trocar as atribuições ou cancelar?" % SettingsManager.ACTION_LABELS[result["conflict"]]
		swap_btn.visible = true
		cancel_btn.visible = true
		listening_action = ""
		swap_btn.grab_focus()
		AudioManager.play_sfx("error", -8.0)
	else:
		msg.text = "Não foi possível atribuir esse botão (%s)." % result["reason"]
		listening_action = ""
		refresh()

func _confirm_swap() -> void:
	if not pad_pending.is_empty():
		var pad_result := SettingsManager.rebind_pad(pad_pending["action"], pad_pending["slot"], pad_pending["button"], true)
		msg.text = "Botões trocados." if pad_result["ok"] else "Troca impossível: %s." % pad_result["reason"]
		pad_pending = {}
	elif not pending.is_empty():
		var key_result := SettingsManager.rebind(pending["action"], pending["slot"], pending["key"], true)
		msg.text = "Teclas trocadas." if key_result["ok"] else "Troca impossível: %s." % key_result["reason"]
		pending = {}
	else:
		return
	swap_btn.visible = false
	cancel_btn.visible = false
	SettingsManager.save_settings()
	refresh()

func _cancel_pending() -> void:
	pending = {}
	pad_pending = {}
	swap_btn.visible = false
	cancel_btn.visible = false
	msg.text = "Alteração cancelada."
	refresh()

func reset_defaults() -> void:
	SettingsManager.reset_bindings(true)
	SettingsManager.save_settings()
	listening_action = ""
	pending = {}
	pad_pending = {}
	swap_btn.visible = false
	cancel_btn.visible = false
	msg.text = "Controles padrão restaurados."
	refresh()

func _close() -> void:
	SettingsManager.save_settings()
	closed.emit()
	queue_free()