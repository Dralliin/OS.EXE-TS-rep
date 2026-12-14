extends PanelContainer

class_name VirusDeepTerminal

signal virus_sabotaged(amount: float, module_name: String)
signal terminal_closed
signal interference_triggered

var vbox: VBoxContainer
var status_label: Label
var logs_label: Label
var title_label: Label # Вынесем заголовок в переменную, чтобы легко менять цвет
var action_buttons: Array[Button] = []

var terminal_mode: int = 0 
var operation_logs: Array[String] = []

var sabotage_cooldown: float = 0.0
var cooldown_max: float = 2.0

# Флаг аларм-режима 4-го раунда
var is_alarm_mode: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(720, 480)
	size = Vector2(720, 480)
	
	set_anchors_preset(Control.PRESET_CENTER)
	var vp_size = get_viewport_rect().size
	position = (vp_size - size) * 0.5
	
	apply_terminal_styling()

	if get_child_count() == 0:
		vbox = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 12)
		add_child(vbox)
		
		title_label = Label.new()
		title_label.text = "SYS_ARCHIVE // DEEP_TERMINAL_V4.2 (TACTICAL HACKING)"
		title_label.add_theme_font_size_override("font_size", 16)
		vbox.add_child(title_label)
		
		status_label = Label.new()
		status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		status_label.add_theme_font_size_override("font_size", 12)
		vbox.add_child(status_label)
		
		var sep = Control.new()
		sep.custom_minimum_size = Vector2(0, 10)
		vbox.add_child(sep)
		
		var grid = HBoxContainer.new()
		grid.alignment = BoxContainer.ALIGNMENT_CENTER
		grid.add_theme_constant_override("separation", 15)
		vbox.add_child(grid)
		
		action_buttons.clear()
		for i in range(3):
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(210, 45)
			btn.add_theme_font_size_override("font_size", 11)
			grid.add_child(btn)
			action_buttons.append(btn)
			
		var sep2 = Control.new()
		sep2.custom_minimum_size = Vector2(0, 10)
		vbox.add_child(sep2)
		
		logs_label = Label.new()
		logs_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		logs_label.add_theme_font_size_override("font_size", 11)
		vbox.add_child(logs_label)

	# Применяем цвета текста в зависимости от текущего режима аларма
	update_colors_styling()
	update_terminal_view()

# Метод, который вызывает главная карта при открытии терминала
func set_alarm_mode(alarm_active: bool) -> void:
	is_alarm_mode = alarm_active
	apply_terminal_styling()
	update_colors_styling()

# Динамическое применение стилей окна (зеленый или красный)
func apply_terminal_styling() -> void:
	var style = StyleBoxFlat.new()
	if is_alarm_mode:
		# Багрово-красный аларм-стиль для 4 раунда
		style.bg_color = Color(0.05, 0.01, 0.01, 0.97)
		style.border_color = Color(1.0, 0.15, 0.15, 0.9)
	else:
		# Классический зеленый стиль для 1-3 раундов
		style.bg_color = Color(0.01, 0.03, 0.02, 0.97)
		style.border_color = Color(0.0, 1.0, 0.5, 0.9)
		
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.content_margin_left = 20
	style.content_margin_top = 20
	style.content_margin_right = 20
	style.content_margin_bottom = 20
	add_theme_stylebox_override("panel", style)

# Обновление цветов текста внутри терминала
func update_colors_styling() -> void:
	if not title_label or not status_label or not logs_label:
		return
		
	if is_alarm_mode:
		title_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
		status_label.add_theme_color_override("font_color", Color(0.9, 0.8, 0.8))
		logs_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	else:
		title_label.add_theme_color_override("font_color", Color(0.0, 1.0, 0.6))
		status_label.add_theme_color_override("font_color", Color(0.8, 0.9, 0.8))
		logs_label.add_theme_color_override("font_color", Color(0.0, 0.75, 0.4))

func _process(delta: float) -> void:
	if sabotage_cooldown > 0.0:
		sabotage_cooldown -= delta
		if terminal_mode != 0 and action_buttons.size() > 0:
			action_buttons[0].text = "COOLDOWN: %.1fS" % sabotage_cooldown
			action_buttons[0].disabled = true

func update_status(spread_multiplier: float, nodes: Array, corruption_level: float) -> void:
	if not status_label: return
	var infected_count = 0
	for n in nodes:
		if n["corruption"] > 40.0: infected_count += 1
		
	status_label.text = "WORM SIGNATURE: ABYSS_WORM.v4 | VELOCITY: %.1fX\nINFECTED SECTORS: %d / %d | GLOBAL CORRUPTION: %.1f%%\nCURRENT ACTIVE MODULE: %s" % [
		spread_multiplier, infected_count, nodes.size(), corruption_level, get_mode_name()
	]

func get_mode_name() -> String:
	match terminal_mode:
		0: return "[MAIN_MENU // ROOT_ACCESS]"
		1: return "[FIREWALL_INTERCEPT // NODE_JAMMING]"
		2: return "[MEMORY_FLUSH // CACHE_PURGE]"
		3: return "[BACKDOOR_TRACE // PACKET_SNIFFING]"
	return "UNKNOWN"

func update_terminal_view() -> void:
	for b in action_buttons:
		b.disabled = false
		for conn in b.pressed.get_connections():
			b.pressed.disconnect(conn["callable"])

	if terminal_mode == 0:
		action_buttons[0].text = "1. FIREWALL INTERCEPT"
		action_buttons[1].text = "2. MEMORY FLUSH"
		action_buttons[2].text = "3. BACKDOOR TRACE"
		
		action_buttons[0].pressed.connect(_switch_mode.bind(1))
		action_buttons[1].pressed.connect(_switch_mode.bind(2))
		action_buttons[2].pressed.connect(_switch_mode.bind(3))
		
		set_logs("Root menu loaded. Select diagnostic module.")
		
	elif terminal_mode == 1:
		action_buttons[0].text = "EXECUTE: JAM_NODES (-12%)"
		action_buttons[1].text = "BACK TO ROOT"
		action_buttons[2].text = "CLOSE TERMINAL"
		
		if sabotage_cooldown <= 0.0:
			action_buttons[0].pressed.connect(_do_action_sabotage)
		else:
			action_buttons[0].disabled = true
			
		action_buttons[1].pressed.connect(_switch_mode.bind(0))
		action_buttons[2].pressed.connect(_on_close_clicked)
		set_logs("Module [FIREWALL_INTERCEPT] ready.")
		
	elif terminal_mode == 2:
		action_buttons[0].text = "EXECUTE: PURGE_CACHE (-15%)"
		action_buttons[1].text = "BACK TO ROOT"
		action_buttons[2].text = "CLOSE TERMINAL"
		
		if sabotage_cooldown <= 0.0:
			action_buttons[0].pressed.connect(_do_action_purge_cache)
		else:
			action_buttons[0].disabled = true
			
		action_buttons[1].pressed.connect(_switch_mode.bind(0))
		action_buttons[2].pressed.connect(_on_close_clicked)
		set_logs("Module [MEMORY_FLUSH] ready.")
		
	elif terminal_mode == 3:
		action_buttons[0].text = "EXECUTE: SEVER_LINK (-20%)"
		action_buttons[1].text = "BACK TO ROOT"
		action_buttons[2].text = "CLOSE TERMINAL"
		
		if sabotage_cooldown <= 0.0:
			action_buttons[0].pressed.connect(_do_action_sever_link)
		else:
			action_buttons[0].disabled = true
			
		action_buttons[1].pressed.connect(_switch_mode.bind(0))
		action_buttons[2].pressed.connect(_on_close_clicked)
		set_logs("Module [BACKDOOR_TRACE] ready.")

func _switch_mode(m: int) -> void:
	terminal_mode = m
	update_terminal_view()

func set_logs(text: String) -> void:
	operation_logs.append("> " + text)
	if operation_logs.size() > 4:
		operation_logs.pop_front()
	logs_label.text = "\n".join(operation_logs)

func _do_action_sabotage() -> void:
	if sabotage_cooldown > 0.0: return
	sabotage_cooldown = cooldown_max
	emit_signal("virus_sabotaged", 12.0, "FIREWALL_INTERCEPT")
	emit_signal("interference_triggered")
	set_logs("SUCCESS: Communication jammed! Optical glitch triggered.")
	update_terminal_view()

func _do_action_purge_cache() -> void:
	if sabotage_cooldown > 0.0: return
	sabotage_cooldown = cooldown_max
	emit_signal("virus_sabotaged", 15.0, "MEMORY_FLUSH")
	emit_signal("interference_triggered")
	set_logs("SUCCESS: RAM buffers scrubbed. Optical glitch triggered.")
	update_terminal_view()

func _do_action_sever_link() -> void:
	if sabotage_cooldown > 0.0: return
	sabotage_cooldown = cooldown_max
	emit_signal("virus_sabotaged", 20.0, "BACKDOOR_TRACE")
	emit_signal("interference_triggered")
	set_logs("SUCCESS: Backdoor severed. Optical glitch triggered.")
	update_terminal_view()

func _on_close_clicked() -> void:
	terminal_mode = 0
	emit_signal("terminal_closed")
	visible = false
