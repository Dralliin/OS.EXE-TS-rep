# CoreCorp OS // SYS_ARCH_V9.25 (Timed Rounds & Virus Escalation Mode)
extends Node2D

class_name CoreCorpSystemMap

static var current_round: int = 1
static var virus_spread_multiplier: float = 0.85

@export var move_speed: float = 900.0
@export var zoom_speed: float = 0.15
@export var min_zoom: float = 0.3
@export var max_zoom: float = 2.5
var target_zoom: Vector2 = Vector2(1.8, 1.8)

var is_dragging: bool = false
var drag_start_pos: Vector2 = Vector2.ZERO

var system_integrity: float = 100.0
var corruption_level: float = 0.0
var elapsed_time: float = 0.0

var round_duration: float = 180.0
var time_left: float = 180.0

var purge_energy: float = 100.0
var max_purge_energy: float = 100.0

var purge_effect_pos: Vector2 = Vector2.ZERO
var purge_effect_radius: float = 0.0
var purge_effect_max_radius: float = 400.0
var purge_effect_alpha: float = 0.0

var game_state: int = 0
var intro_step: int = 0
var intro_timer: float = 0.0
var intro_step_duration: float = 0.5
var reveal_connections: bool = false

var tutorial_active: bool = true
var tutorial_center_container: CenterContainer
var tutorial_panel: PanelContainer

var is_vision_glitched: bool = false
var glitch_accumulation: float = 0.0
var is_calibrating: bool = false
var calibration_progress: float = 0.0
var calibration_duration: float = 2.5

var calibration_panel: PanelContainer
var calibration_toggle_btn: Button
var calibration_progress_bar: ProgressBar
var glitch_overlay_node: Control
var vhs_color_rect: ColorRect
var vhs_material: ShaderMaterial

var random_event_timer: float = 0.0
var random_event_interval: float = 14.0

var system_nodes: Array[Dictionary] = []
var connections: Array[Vector2i] = []
var selected_node_index: int = -1

var minigame_active: bool = false
var minigame_type: int = 0
var minigame_target_sequence: Array[String] = []
var minigame_current_step: int = 0
var minigame_target_checksum: String = ""
var minigame_timing_progress: float = 0.0
var minigame_timing_success_zone: float = 0.35

var minigame_options: Array[Button] = []
var available_codes: Array[String] = ["0x9F", "404", "NULL", "SYS", "1011", "LOCK", "ERR", "FF00", "0xEE", "DATA"]

var digital_rain_columns: Array[Dictionary] = []
var node_labels: Array[Label] = []

var camera: Camera2D
var canvas_layer: CanvasLayer
var log_label: Label
var round_timer_label: Label
var territory_bar: ProgressBar
var energy_bar: ProgressBar
var action_panel: PanelContainer
var action_title_label: Label
var action_desc_label: Label
var purge_button: Button
var override_button: Button
var deep_terminal_toggle_btn: Button

var deep_terminal_panel: Control
var deep_terminal_active: bool = false

var minigame_panel: PanelContainer
var minigame_title_label: Label
var minigame_instruction_label: Label
var minigame_buttons_container: HBoxContainer

var end_game_panel: PanelContainer
var end_game_title_label: Label
var end_game_desc_label: Label
var end_game_btn: Button

var global_custom_font = load("res://fonts/JetBrainsMono-Bold.ttf")

var virus_can_spread: bool = true

var header_title_label: Label
var header_panel: PanelContainer
var stat_panel_node: PanelContainer
var log_panel_node: PanelContainer
var global_alarm_active: bool = false

var low_territory_warning_played: bool = false

var ui_sound_player: AudioStreamPlayer
var round_sound_player: AudioStreamPlayer

const SOUND_TERMINAL_OPEN = preload("res://sounds/windows-foreground.mp3")
const SOUND_MINIGAME_OPEN = preload("res://sounds/map.mp3")
const SOUND_ROUND_START = preload("res://sounds/16. Ghost Found.mp3")      
const SOUND_TERRITORY_WARNING = preload("res://sounds/tmpbcreux4l (1).mp3")                

class GlitchOverlayNode extends Control:
	var parent_map: Node2D
	
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		
	func _draw() -> void:
		if parent_map and parent_map.glitch_accumulation > 0.0 and parent_map.game_state == 1:
			var vp_rect = Rect2(Vector2.ZERO, size)
			var intensity = parent_map.glitch_accumulation / 100.0
			
			draw_rect(vp_rect, Color(0.0, 0.03, 0.01, 0.2 + (intensity * 0.6)))
			
			var lines_count = int(10 + (intensity * 40))
			for i in range(lines_count):
				var rx = randf_range(0, vp_rect.size.x)
				var ry = randf_range(0, vp_rect.size.y)
				var l_width = randf_range(50, 300 * intensity)
				draw_line(Vector2(rx, ry), Vector2(rx + l_width, ry), Color(0.1, 1.0, 0.4, 0.3 + (intensity * 0.4)), 1.5 + intensity * 2.0)
				
			if parent_map.glitch_accumulation >= 100.0:
				mouse_filter = Control.MOUSE_FILTER_STOP
				draw_rect(vp_rect, Color(0.0, 0.0, 0.0, 0.97))
				draw_string(ThemeDB.fallback_font, size * 0.5 - Vector2(170, 0), "CRITICAL: OPTICAL INTERFACE DEAD", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(1, 0, 0, 1))
			else:
				mouse_filter = Control.MOUSE_FILTER_IGNORE
				
	func _process(_delta: float) -> void:
		queue_redraw()

func _ready() -> void:
	ui_sound_player = AudioStreamPlayer.new()
	add_child(ui_sound_player)
	
	round_sound_player = AudioStreamPlayer.new()
	add_child(round_sound_player)
	
	time_left = round_duration
	setup_large_node_graph()
	
	camera = Camera2D.new()
	camera.position = system_nodes[1]["pos"]
	camera.enabled = true
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	
	setup_digital_rain()
	build_ui_canvas()
	
	canvas_layer.visible = true
	reveal_connections = true
	add_system_log("CORECORP Kernel v9.25 // ROUND %d START (VELOCITY: %.2fX)" % [current_round, virus_spread_multiplier])

	if current_round >= 4:
		var gm = get_node_or_null("/root/GlobalMusic")
		if gm:
			if "volume_db" in gm:
				gm.volume_db = -6.0
			if gm.has_method("_force_restart_boss_music"):
				gm._force_restart_boss_music()
			elif gm.has_method("_start_boss_sequence"):
				gm._start_boss_sequence()

func setup_large_node_graph() -> void:
	system_nodes = [
		{ "name": "CORE_KERNEL [0x00]", "type": "CORE", "pos": Vector2(0, 0), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Central OS core. Protect at all costs!" },
		{ "name": "BUS_NORTH", "type": "BUS", "pos": Vector2(0, -220), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Northern data bus." },
		{ "name": "BUS_SOUTH", "type": "BUS", "pos": Vector2(0, 220), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Southern data bus." },
		{ "name": "MEM_ALPHA", "type": "MEMORY", "pos": Vector2(-250, -110), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "RAM-01 high-speed memory cluster." },
		{ "name": "MEM_BETA", "type": "MEMORY", "pos": Vector2(250, -110), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "RAM-02 high-speed memory cluster." },
		{ "name": "FIREWALL_A", "type": "SECURITY", "pos": Vector2(-450, -280), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Sector A external security screen." },
		{ "name": "FIREWALL_B", "type": "SECURITY", "pos": Vector2(450, -280), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Sector B external security screen." },
		{ "name": "NET_ROUTER_1", "type": "NETWORK", "pos": Vector2(-500, 120), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "External connection network gateway." },
		{ "name": "NET_ROUTER_2", "type": "NETWORK", "pos": Vector2(500, 120), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Corporate network gateway." },
		{ "name": "ARCHIVE_STORAGE", "type": "STORAGE", "pos": Vector2(-750, -160), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Encrypted logs storage vault." },
		{ "name": "SEC_TERMINAL_09", "type": "PROCESS", "pos": Vector2(-650, 320), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Lower-level security terminal." },
		{ "name": "AI_SUBSYSTEM_V2", "type": "PROCESS", "pos": Vector2(650, 320), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Auxiliary AI processing module." },
		{ "name": "ENCRYPTION_VAULT", "type": "SECURITY", "pos": Vector2(750, -160), "status": "STABLE", "corruption": 0.0, "locked": false, "desc": "Cryptographic key storage bank." },
		{ "name": "DEEP_ABYSS_NODE", "type": "CORRUPTED", "pos": Vector2(0, 650), "status": "CRITICAL", "corruption": 40.0, "locked": false, "desc": "Digital dimension breach point." },
		{ "name": "ANOMALOUS_CLUSTER", "type": "CORRUPTED", "pos": Vector2(-350, 820), "status": "CRITICAL", "corruption": 60.0, "locked": false, "desc": "Epicenter of alien infection." },
		{ "name": "CORRUPT_GATEWAY", "type": "CORRUPTED", "pos": Vector2(350, 820), "status": "CRITICAL", "corruption": 50.0, "locked": false, "desc": "Compromised relay node." }
	]
	
	connections = [
		Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4),
		Vector2i(1, 5), Vector2i(1, 6),
		Vector2i(3, 5), Vector2i(4, 6),
		Vector2i(3, 7), Vector2i(4, 8),
		Vector2i(5, 9), Vector2i(7, 10),
		Vector2i(8, 11), Vector2i(6, 12),
		Vector2i(2, 13), Vector2i(10, 13), Vector2i(11, 13),
		Vector2i(13, 14), Vector2i(13, 15), Vector2i(14, 15),
		Vector2i(7, 9), Vector2i(8, 12)
	]

func setup_digital_rain() -> void:
	digital_rain_columns.clear()
	for i in range(120):
		digital_rain_columns.append({
			"x": randf_range(-2500, 2500),
			"y": randf_range(-1500, 1500),
			"speed": randf_range(80.0, 180.0),
			"chars": ["0x9F", "ERR", "CORE", "404", "NULL", "SYS", "1011", "LOCK", "WARN", "FF00"]
		})

func build_ui_canvas() -> void:
	canvas_layer = CanvasLayer.new()
	add_child(canvas_layer)
	
	var ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	var global_theme = Theme.new()
	var custom_font = load("res://fonts/JetBrainsMono-Bold.ttf")
	if custom_font:
		global_theme.set_default_font(custom_font)
		ui_root.theme = global_theme
		
	canvas_layer.add_child(ui_root)
	
	get_viewport().size_changed.connect(_on_window_resized)
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.01, 0.04, 0.02, 0.92)
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(0.0, 1.0, 0.4, 0.8)
	panel_style.corner_radius_top_left = 6
	panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_right = 6
	panel_style.corner_radius_bottom_left = 6
	panel_style.content_margin_left = 15
	panel_style.content_margin_top = 15
	panel_style.content_margin_right = 15
	panel_style.content_margin_bottom = 15
	
	var header = PanelContainer.new()
	header.position = Vector2(25, 25)
	header.size = Vector2(380, 195)
	header.add_theme_stylebox_override("panel", panel_style)
	ui_root.add_child(header)
	
	header_panel = header
	
	var hb = VBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	header.add_child(hb)
	
	var title = Label.new()
	title.text = "CORECORP OS // ROUND %d" % current_round
	title.add_theme_color_override("font_color", Color(0.0, 1.0, 0.5))
	title.add_theme_font_size_override("font_size", 18)
	hb.add_child(title)
	
	header_title_label = title
	
	deep_terminal_toggle_btn = Button.new()
	deep_terminal_toggle_btn.text = "OPEN VIRUS DEEP TERMINAL"
	deep_terminal_toggle_btn.custom_minimum_size = Vector2(0, 32)
	deep_terminal_toggle_btn.add_theme_font_size_override("font_size", 12)
	deep_terminal_toggle_btn.pressed.connect(_on_toggle_deep_terminal)
	hb.add_child(deep_terminal_toggle_btn)
	
	calibration_toggle_btn = Button.new()
	calibration_toggle_btn.text = "⚠ OPTICAL BUFFER OVERFLOW! CALIBRATE"
	calibration_toggle_btn.custom_minimum_size = Vector2(0, 32)
	calibration_toggle_btn.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	calibration_toggle_btn.add_theme_font_size_override("font_size", 11)
	calibration_toggle_btn.visible = false
	calibration_toggle_btn.pressed.connect(_on_toggle_calibration)
	hb.add_child(calibration_toggle_btn)
	
	var stat_panel = PanelContainer.new()
	stat_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	stat_panel.offset_left = -225.0
	stat_panel.offset_right = 225.0
	stat_panel.offset_top = 25.0
	stat_panel.offset_bottom = 140.0
	stat_panel.add_theme_stylebox_override("panel", panel_style)
	ui_root.add_child(stat_panel)
	
	stat_panel_node = stat_panel
	
	var stat_vb = VBoxContainer.new()
	stat_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_vb.add_theme_constant_override("separation", 6)
	stat_panel.add_child(stat_vb)
	
	var timer_vbox = VBoxContainer.new()
	timer_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_vb.add_child(timer_vbox)
	
	var tl = Label.new()
	tl.text = "ROUND TIME LEFT"
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_color_override("font_color", Color(0.2, 0.8, 1.0))
	tl.add_theme_font_size_override("font_size", 10)
	timer_vbox.add_child(tl)
	
	round_timer_label = Label.new()
	round_timer_label.text = "03:00"
	round_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_timer_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	round_timer_label.add_theme_font_size_override("font_size", 16)
	timer_vbox.add_child(round_timer_label)
	
	var terr_box = VBoxContainer.new()
	stat_vb.add_child(terr_box)
	
	var terr_title = Label.new()
	terr_title.text = "[■] PLAYER (BLUE) vs [■] VIRUS (RED)"
	terr_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	terr_title.add_theme_color_override("font_color", Color(0.7, 0.8, 0.7))
	terr_title.add_theme_font_size_override("font_size", 10)
	
	if custom_font:
		terr_title.add_theme_font_override("font", custom_font)
		
	terr_box.add_child(terr_title)
	
	territory_bar = ProgressBar.new()
	territory_bar.custom_minimum_size = Vector2(415, 18)
	territory_bar.max_value = 100.0
	territory_bar.value = 100.0
	
	var bar_bg = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.4, 0.05, 0.05, 0.9)
	bar_bg.corner_radius_top_left = 4
	bar_bg.corner_radius_top_right = 4
	bar_bg.corner_radius_bottom_right = 4
	bar_bg.corner_radius_bottom_left = 4
	territory_bar.add_theme_stylebox_override("background", bar_bg)
	
	var bar_fill = StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.1, 0.7, 1.0, 0.95)
	bar_fill.corner_radius_top_left = 4
	bar_fill.corner_radius_top_right = 4
	bar_fill.corner_radius_bottom_right = 4
	bar_fill.corner_radius_bottom_left = 4
	territory_bar.add_theme_stylebox_override("fill", bar_fill)
	
	terr_box.add_child(territory_bar)
	
	var log_panel = PanelContainer.new()
	log_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	log_panel.position = Vector2(25, -210)
	log_panel.size = Vector2(420, 185)
	log_panel.add_theme_stylebox_override("panel", panel_style)
	ui_root.add_child(log_panel)
	
	log_panel_node = log_panel
	
	var lv = VBoxContainer.new()
	log_panel.add_child(lv)
	log_label = Label.new()
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	log_label.add_theme_color_override("font_color", Color(0.0, 0.85, 0.45))
	log_label.add_theme_font_size_override("font_size", 13)
	lv.add_child(log_label)
	
	action_panel = PanelContainer.new()
	action_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action_panel.position = Vector2(-440, -280)
	action_panel.size = Vector2(415, 255)
	action_panel.add_theme_stylebox_override("panel", panel_style)
	action_panel.visible = false
	ui_root.add_child(action_panel)
	
	var av = VBoxContainer.new()
	action_panel.add_child(av)
	action_title_label = Label.new()
	action_title_label.add_theme_color_override("font_color", Color(0.0, 1.0, 0.6))
	action_title_label.add_theme_font_size_override("font_size", 16)
	av.add_child(action_title_label)
	
	action_desc_label = Label.new()
	action_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	action_desc_label.add_theme_color_override("font_color", Color(0.0, 0.75, 0.45))
	action_desc_label.add_theme_font_size_override("font_size", 13)
	av.add_child(action_desc_label)
	
	purge_button = Button.new()
	purge_button.text = "EXECUTE PURGE PROTOCOL (COST: 35%)"
	purge_button.add_theme_font_size_override("font_size", 13)
	purge_button.pressed.connect(_on_action_purge)
	av.add_child(purge_button)
	
	override_button = Button.new()
	override_button.text = "INITIATE LOCKDOWN OVERRIDE (HACK)"
	override_button.add_theme_font_size_override("font_size", 13)
	override_button.pressed.connect(_on_action_override)
	av.add_child(override_button)

	deep_terminal_panel = PanelContainer.new()
	deep_terminal_panel.visible = false
	deep_terminal_panel.set_script(load("res://scripts/VirusDeepTerminal.gd"))
	ui_root.add_child(deep_terminal_panel)
	
	deep_terminal_panel.virus_sabotaged.connect(_on_external_virus_sabotaged)
	deep_terminal_panel.terminal_closed.connect(_on_external_terminal_closed)
	deep_terminal_panel.interference_triggered.connect(_on_trigger_interference)

	calibration_panel = PanelContainer.new()
	calibration_panel.custom_minimum_size = Vector2(420, 240)
	calibration_panel.size = Vector2(420, 240)
	calibration_panel.set_anchors_preset(Control.PRESET_CENTER)
	var vp_sz = ui_root.get_viewport_rect().size
	calibration_panel.position = (vp_sz - calibration_panel.size) * 0.5
	
	var cal_style = panel_style.duplicate()
	cal_style.border_color = Color(1.0, 0.4, 0.2, 0.95)
	calibration_panel.add_theme_stylebox_override("panel", cal_style)
	calibration_panel.visible = false
	ui_root.add_child(calibration_panel)
	
	var cal_vbox = VBoxContainer.new()
	cal_vbox.add_theme_constant_override("separation", 12)
	calibration_panel.add_child(cal_vbox)
	
	var cal_title = Label.new()
	cal_title.text = "SYS_OPTICAL // BUFFER CALIBRATION"
	cal_title.add_theme_color_override("font_color", Color(1.0, 0.5, 0.2))
	cal_title.add_theme_font_size_override("font_size", 14)
	cal_vbox.add_child(cal_title)
	
	var cal_desc = Label.new()
	cal_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	cal_desc.text = "CRITICAL FEEDBACK LOOP: Optical buffers corrupted.\n\nHold calibration button to flush buffers and restore visibility."
	cal_desc.add_theme_color_override("font_color", Color(0.9, 0.8, 0.7))
	cal_desc.add_theme_font_size_override("font_size", 11)
	cal_vbox.add_child(cal_desc)
	
	calibration_progress_bar = ProgressBar.new()
	calibration_progress_bar.custom_minimum_size = Vector2(0, 20)
	calibration_progress_bar.max_value = 100.0
	calibration_progress_bar.value = 0.0
	cal_vbox.add_child(calibration_progress_bar)
	
	var cal_btn = Button.new()
	cal_btn.text = "HOLD TO CALIBRATE (FLUSH)"
	cal_btn.custom_minimum_size = Vector2(0, 38)
	cal_btn.add_theme_font_size_override("font_size", 12)
	cal_btn.button_down.connect(_on_calibration_down)
	cal_btn.button_up.connect(_on_calibration_up)
	cal_vbox.add_child(cal_btn)

	minigame_panel = PanelContainer.new()
	minigame_panel.set_anchors_preset(Control.PRESET_CENTER)
	minigame_panel.position = Vector2(-210, -120)
	minigame_panel.size = Vector2(420, 240)
	var mg_style = panel_style.duplicate()
	mg_style.border_color = Color(1.0, 0.5, 0.0, 0.9)
	minigame_panel.add_theme_stylebox_override("panel", mg_style)
	minigame_panel.visible = false
	ui_root.add_child(minigame_panel)
	
	var mg_vbox = VBoxContainer.new()
	minigame_panel.add_child(mg_vbox)
	
	minigame_title_label = Label.new()
	minigame_title_label.text = "SYS_LOCK // OVERRIDE PROTOCOL"
	minigame_title_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.1))
	minigame_title_label.add_theme_font_size_override("font_size", 15)
	mg_vbox.add_child(minigame_title_label)
	
	minigame_instruction_label = Label.new()
	minigame_instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	minigame_instruction_label.add_theme_color_override("font_color", Color(0.9, 0.8, 0.5))
	mg_vbox.add_child(minigame_instruction_label)
	
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 15)
	mg_vbox.add_child(spacer)
	
	minigame_buttons_container = HBoxContainer.new()
	minigame_buttons_container.alignment = BoxContainer.ALIGNMENT_CENTER
	mg_vbox.add_child(minigame_buttons_container)

	glitch_overlay_node = GlitchOverlayNode.new()
	glitch_overlay_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	glitch_overlay_node.parent_map = self
	ui_root.add_child(glitch_overlay_node)

	for i in range(system_nodes.size()):
		var lbl = Label.new()
		lbl.text = system_nodes[i]["name"]
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.visible = false
		lbl.add_theme_color_override("font_color", Color(0.0, 1.0, 0.6))
		lbl.add_theme_font_size_override("font_size", 13)
		ui_root.add_child(lbl)
		node_labels.append(lbl)

	end_game_panel = PanelContainer.new()
	end_game_panel.custom_minimum_size = Vector2(540, 300)
	end_game_panel.size = Vector2(540, 300)
	end_game_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_game_panel.position = (vp_sz - end_game_panel.size) * 0.5
	
	var end_style = panel_style.duplicate()
	end_style.bg_color = Color(0.03, 0.0, 0.0, 0.98)
	end_style.border_width_left = 3
	end_style.border_width_top = 3
	end_style.border_width_right = 3
	end_style.border_width_bottom = 3
	end_style.border_color = Color(1.0, 0.1, 0.1, 1.0)
	end_game_panel.add_theme_stylebox_override("panel", end_style)
	end_game_panel.visible = false
	ui_root.add_child(end_game_panel)
	
	var eg_vbox = VBoxContainer.new()
	eg_vbox.add_theme_constant_override("separation", 15)
	end_game_panel.add_child(eg_vbox)
	
	end_game_title_label = Label.new()
	end_game_title_label.add_theme_color_override("font_color", Color(1.0, 0.15, 0.15))
	end_game_title_label.add_theme_font_size_override("font_size", 16)
	eg_vbox.add_child(end_game_title_label)
	
	end_game_desc_label = Label.new()
	end_game_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	end_game_desc_label.add_theme_color_override("font_color", Color(0.9, 0.5, 0.5))
	end_game_desc_label.add_theme_font_size_override("font_size", 12)
	eg_vbox.add_child(end_game_desc_label)
	
	var eg_spacer = Control.new()
	eg_spacer.custom_minimum_size = Vector2(0, 10)
	eg_vbox.add_child(eg_spacer)
	
	end_game_btn = Button.new()
	end_game_btn.custom_minimum_size = Vector2(0, 45)
	end_game_btn.add_theme_font_size_override("font_size", 13)
	end_game_btn.pressed.connect(_on_end_game_button_pressed)
	eg_vbox.add_child(end_game_btn)

	tutorial_center_container = CenterContainer.new()
	tutorial_center_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(tutorial_center_container)

	tutorial_panel = PanelContainer.new()
	tutorial_panel.custom_minimum_size = Vector2(580, 360)
	tutorial_panel.size = Vector2(580, 360)
	
	var tut_style = panel_style.duplicate()
	tut_style.border_color = Color(0.0, 1.0, 0.8, 0.95)
	tutorial_panel.add_theme_stylebox_override("panel", tut_style)
	tutorial_center_container.add_child(tutorial_panel)
	
	var tut_vbox = VBoxContainer.new()
	tut_vbox.add_theme_constant_override("separation", 12)
	tutorial_panel.add_child(tut_vbox)
	
	var tut_title = Label.new()
	if current_round >= 4:
		tut_title.text = "CRITICAL ALERT // FINAL PROTOCOL [DO OR DIE]"
		tut_title.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
	else:
		tut_title.text = "SYS_SEC // TIMED ROUNDS BRIEFING"
		tut_title.add_theme_color_override("font_color", Color(0.0, 1.0, 0.8))
	tut_title.add_theme_font_size_override("font_size", 15)
	tut_vbox.add_child(tut_title)
	
	var tut_desc = Label.new()
	tut_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	
	if current_round >= 4:
		tut_desc.text = "WARNING: FINAL STAGE REACHED. NO RETREAT.\n\n" + \
						"1. PROTOCOL: The virus is locked for a 15-second calibration window.\n" + \
						"2. THREAT: Once released, matrix velocity is maximized.\n" + \
						"3. ATMOSPHERE: Optical systems compromised. Prepare for total lockdown.\n\n" + \
						"Acknowledge to engage Final Protocol!"
		tut_desc.add_theme_color_override("font_color", Color(0.9, 0.6, 0.6))
	else:
		tut_desc.text = "WARNING: Match timer is ticking down.\n\n" + \
						"1. TERRITORY: Keep blue space larger than red virus corruption until time runs out.\n" + \
						"2. ESCALATION: Winning a round starts the next one with increased virus speed!\n" + \
						"3. CALIBRATION: Hold button in calibration terminal to restore vision.\n\n" + \
						"Review schema and acknowledge when ready to engage!"
		tut_desc.add_theme_color_override("font_color", Color(0.8, 0.9, 0.8))
		
	tut_desc.add_theme_font_size_override("font_size", 12)
	tut_vbox.add_child(tut_desc)
	
	var tut_btn = Button.new()
	tut_btn.text = "ACKNOWLEDGE & INITIALIZE DEFENSE"
	tut_btn.custom_minimum_size = Vector2(0, 40)
	tut_btn.add_theme_font_size_override("font_size", 12)
	tut_btn.pressed.connect(_on_close_tutorial)
	tut_vbox.add_child(tut_btn)

	tutorial_panel.pivot_offset = tutorial_panel.size * 0.5
	tutorial_panel.scale = Vector2(0.8, 0.8)
	tutorial_panel.modulate.a = 0.0
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(tutorial_panel, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(tutorial_panel, "modulate:a", 1.0, 0.25)

	vhs_color_rect = ColorRect.new()
	vhs_color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vhs_color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vhs_color_rect.color = Color(0, 0, 0, 1)
	
	var shader_path = "res://scripts/vhs_crt_shader.gdshader"
	var shader = load(shader_path)
	if shader:
		vhs_material = ShaderMaterial.new()
		vhs_material.shader = shader
		vhs_material.set_shader_parameter("intensity", 0.0)
		vhs_color_rect.material = vhs_material
		
	ui_root.add_child(vhs_color_rect)
	vhs_color_rect.move_to_front()

func _on_close_tutorial() -> void:
	tutorial_active = false
	if tutorial_center_container:
		tutorial_center_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
	if tutorial_panel and tutorial_center_container:
		var tween = create_tween().set_parallel(true)
		tween.tween_property(tutorial_panel, "scale", Vector2(0.85, 0.85), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(tutorial_panel, "modulate:a", 0.0, 0.2)
		tween.chain().tween_callback(tutorial_center_container.queue_free)

	if current_round >= 4:
		virus_can_spread = false
		apply_round_visual_styling()
		
		var gm = get_node_or_null("/root/GlobalMusic")
		if gm:
			if "volume_db" in gm:
				gm.volume_db = -6.0
			if gm.has_method("_start_boss_sequence"):
				gm._start_boss_sequence()
			elif Engine.has_singleton("GlobalMusic") or ClassDB.class_exists("GlobalMusic"):
				GlobalMusic._start_boss_sequence()
			
		add_system_log("WARNING: CALIBRATING... PROTOCOL ENGAGED IN 15 SECONDS.")
		
		await get_tree().create_timer(15.0).timeout
		
		virus_can_spread = true
		add_system_log("CRITICAL: DROP ENGAGED. TIMER RUNNING & VIRUS ACTIVE!")
	else:
		virus_can_spread = true
		add_system_log("TUTORIAL ACKNOWLEDGED. ROUND %d DEFENSE ENGAGED." % current_round)

func _on_window_resized() -> void:
	var vp_sz = get_viewport_rect().size
	if calibration_panel and calibration_panel.is_inside_tree():
		calibration_panel.position = (vp_sz - calibration_panel.size) * 0.5
	if end_game_panel and end_game_panel.is_inside_tree():
		end_game_panel.position = (vp_sz - end_game_panel.size) * 0.5

func _on_trigger_interference() -> void:
	if game_state != 1: return
	glitch_accumulation = clamp(glitch_accumulation + 17.5, 0.0, 100.0)
	is_vision_glitched = true
	calibration_toggle_btn.visible = true
	if glitch_accumulation >= 100.0:
		add_system_log("FATAL: Optical buffer fully fried! Total system blindness.")
	else:
		add_system_log("ALERT: Optical feed compromised! Glitch level: %.0f%%" % glitch_accumulation)
	calibration_toggle_btn.text = "⚠ OPTICAL OVERFLOW (%.0f%%)! CALIBRATE" % glitch_accumulation

func _on_toggle_calibration() -> void:
	calibration_panel.visible = not calibration_panel.visible
	if calibration_panel.visible:
		var vp_sz = get_viewport_rect().size
		calibration_panel.position = (vp_sz - calibration_panel.size) * 0.5
		add_system_log("OPTICAL CALIBRATION TERMINAL OPENED.")

func _on_calibration_down() -> void:
	is_calibrating = true

func _on_calibration_up() -> void:
	is_calibrating = false

func _input(event: InputEvent) -> void:
	if tutorial_active or minigame_active or deep_terminal_active or game_state != 1 or glitch_accumulation >= 100.0: return
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			target_zoom = clamp(target_zoom + Vector2.ONE * zoom_speed, Vector2.ONE * min_zoom, Vector2.ONE * max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			target_zoom = clamp(target_zoom - Vector2.ONE * zoom_speed, Vector2.ONE * min_zoom, Vector2.ONE * max_zoom)
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			is_dragging = event.pressed
			drag_start_pos = event.position
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var mpos_screen = event.position
			var vp_size = get_viewport_rect().size
			if not (mpos_screen.x < 460 and mpos_screen.y > vp_size.y - 250) and not (mpos_screen.x > vp_size.x - 460 and mpos_screen.y > vp_size.y - 290) and not (mpos_screen.y < 160):
				check_node_click(get_global_mouse_position())

	elif event is InputEventMouseMotion and is_dragging:
		var delta = (drag_start_pos - event.position) * (1.0 / camera.zoom.x)
		camera.position += delta
		drag_start_pos = event.position

func _process(delta: float) -> void:
	elapsed_time += delta
	
	for col in digital_rain_columns:
		col["y"] += col["speed"] * delta
		if col["y"] > 1200:
			col["y"] = -1200
			col["x"] = randf_range(-2500, 2500)

	if tutorial_active: 
		queue_redraw()
		return
		
	if is_calibrating and calibration_panel.visible:
		calibration_progress += (delta / calibration_duration) * 100.0
		if calibration_progress_bar: calibration_progress_bar.value = calibration_progress
		if calibration_progress >= 100.0:
			glitch_accumulation = 0.0
			is_vision_glitched = false
			calibration_panel.visible = false
			calibration_toggle_btn.visible = false
			calibration_progress = 0.0
			if calibration_progress_bar: calibration_progress_bar.value = 0.0
			is_calibrating = false
			add_system_log("SUCCESS: Optical buffers flushed. Vision restored.")
	else:
		if calibration_progress > 0.0 and not is_calibrating:
			calibration_progress = max(0.0, calibration_progress - (delta * 60.0))
			if calibration_progress_bar: calibration_progress_bar.value = calibration_progress

	if game_state == 0:
		intro_timer += delta
		camera.zoom = camera.zoom.lerp(Vector2(2.2, 2.2), delta * 8.0)
		
		if intro_timer >= intro_step_duration:
			intro_timer = 0.0
			intro_step += 1
			
			if intro_step == 1:
				camera.position = system_nodes[3]["pos"]
				add_system_log("SCANNING NODE: MEM_ALPHA")
			elif intro_step == 2:
				camera.position = system_nodes[4]["pos"]
				add_system_log("SCANNING NODE: MEM_BETA")
			elif intro_step == 3:
				camera.position = system_nodes[12]["pos"]
				add_system_log("SCANNING NODE: ENCRYPTION_VAULT")
			elif intro_step == 4:
				camera.position = system_nodes[0]["pos"]
				add_system_log("SCANNING NODE: CORE_KERNEL [0x00]")
			elif intro_step >= 5:
				camera.position = Vector2.ZERO
				game_state = 1
				canvas_layer.visible = true
				for lbl in node_labels:
					lbl.visible = true
				add_system_log("DIAGNOSTIC COMPLETE. KERNEL ONLINE.")
				
				if current_round < 4:
					_play_round_sound(SOUND_ROUND_START)
					
		queue_redraw()
		return

	if game_state != 1: return
	if not tutorial_active and virus_can_spread:
		time_left = max(0.0, time_left - delta)
		
	var mins = int(time_left / 60)
	var secs = int(fmod(time_left, 60))
	if round_timer_label:
		round_timer_label.text = "%02d:%02d" % [mins, secs]
		
	if time_left <= 0.0:
		check_round_timer_expiration()
		return

	camera.zoom = camera.zoom.lerp(target_zoom, delta * 6.0)
	
	if not minigame_active and not deep_terminal_active:
		random_event_timer += delta
		if random_event_timer >= random_event_interval:
			random_event_timer = 0.0
			if randf() <= 0.65:
				trigger_random_threat()
	
	if minigame_active and minigame_type == 2:
		minigame_timing_progress = fmod(elapsed_time * 1.8, 1.0)
		minigame_instruction_label.text = "TIMING TRACE BYPASS:\n\nSYNCHRONIZATION: %s\nPress [INTERCEPT] when marker is centered!" % get_timing_bar_string(minigame_timing_progress)
	
	purge_energy = clamp(purge_energy + delta * 3.5, 0.0, max_purge_energy)
	if energy_bar: energy_bar.value = purge_energy
	
	if purge_effect_alpha > 0.0:
		purge_effect_radius += delta * 600.0
		purge_effect_alpha -= delta * 1.5
		if purge_effect_radius > purge_effect_max_radius:
			purge_effect_alpha = 0.0
	
	if not minigame_active and not deep_terminal_active and not (glitch_accumulation >= 100.0):
		var move_vec = Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move_vec.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move_vec.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move_vec.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move_vec.x += 1.0
		
		if move_vec != Vector2.ZERO:
			camera.position += move_vec.normalized() * move_speed * (1.0 / camera.zoom.x) * delta
			
	var vp_center = get_viewport_rect().size * 0.5
	var should_show_labels = (game_state == 1 and not deep_terminal_active and not minigame_active and not tutorial_active)
	
	for i in range(system_nodes.size()):
		var world_pos = system_nodes[i]["pos"]
		var screen_pos = (world_pos - camera.position) * camera.zoom.x + vp_center
		node_labels[i].position = screen_pos + Vector2(-50, 18)
		node_labels[i].visible = should_show_labels
		
	simulate_system_spread(delta)
	queue_redraw()
	
	if vhs_material:
		var target_intensity = 0.55 if current_round >= 4 else 0.0
		if glitch_accumulation > 0.0:
			target_intensity = max(target_intensity, glitch_accumulation / 100.0)
		vhs_material.set_shader_parameter("intensity", target_intensity)

func trigger_random_threat() -> void:
	if minigame_active or deep_terminal_active: return
	
	var target_idx = randi() % system_nodes.size()
	selected_node_index = target_idx
	
	var node_name = system_nodes[target_idx]["name"]
	add_system_log("WARNING: ANOMALOUS OVERRIDE DETECTED ON " + node_name + "!")
	
	system_nodes[target_idx]["locked"] = true
	action_panel.visible = true
	update_action_panel(target_idx)
	
	start_minigame(target_idx)

func _on_toggle_deep_terminal() -> void:
	if minigame_active or game_state != 1: return
	deep_terminal_active = not deep_terminal_active
	
	if deep_terminal_panel and deep_terminal_panel.has_method("set_alarm_mode"):
		deep_terminal_panel.set_alarm_mode(current_round >= 4)
		
	deep_terminal_panel.visible = deep_terminal_active
	
	for lbl in node_labels:
		lbl.visible = not deep_terminal_active
		
	if deep_terminal_active:
		_play_ui_sound(SOUND_TERMINAL_OPEN)
		action_panel.visible = false
		deep_terminal_panel.update_status(virus_spread_multiplier, system_nodes, corruption_level)
		add_system_log("DEEP TERMINAL ACCESSED: Analyzing virus payload.")
	else:
		add_system_log("DEEP TERMINAL CLOSED.")

func _on_external_virus_sabotaged(amount: float, module_name: String) -> void:
	for n in system_nodes:
		n["corruption"] = clamp(n["corruption"] - amount, 0.0, 100.0)
	add_system_log("DEEP TERMINAL [%s]: Executed! Corruption reduced by %.0f%%." % [module_name, amount])
	deep_terminal_panel.update_status(virus_spread_multiplier, system_nodes, corruption_level)

func _on_external_terminal_closed() -> void:
	deep_terminal_active = false
	for lbl in node_labels:
		lbl.visible = true
	add_system_log("DEEP TERMINAL CLOSED.")

func get_timing_bar_string(val: float) -> String:
	var pos = int(val * 15)
	var s = ""
	for i in range(15):
		if i == 7: s += "|"
		elif i == pos: s += "O"
		else: s += "-"
	return "[" + s + "]"

func simulate_system_spread(_delta: float) -> void:
	if game_state != 1 or not virus_can_spread: return
	
	if int(elapsed_time * 10) % int(35 / virus_spread_multiplier) == 0:
		system_nodes[13]["corruption"] = clamp(system_nodes[13]["corruption"] + (0.5 * virus_spread_multiplier), 0.0, 100.0)
		system_nodes[14]["corruption"] = clamp(system_nodes[14]["corruption"] + (0.5 * virus_spread_multiplier), 0.0, 100.0)
		
		for conn in connections:
			var n1 = system_nodes[conn.x]
			var n2 = system_nodes[conn.y]
			
			if n1["corruption"] > 40.0 and n2["corruption"] < 100.0 and not n2["locked"]:
				n2["corruption"] = clamp(n2["corruption"] + (0.3 * virus_spread_multiplier), 0.0, 100.0)
			elif n2["corruption"] > 40.0 and n1["corruption"] < 100.0 and not n1["locked"]:
				n1["corruption"] = clamp(n1["corruption"] + (0.3 * virus_spread_multiplier), 0.0, 100.0)
		
		var total = 0.0
		for n in system_nodes: total += n["corruption"]
		corruption_level = total / system_nodes.size()
		system_integrity = 100.0 - corruption_level
		
		if territory_bar:
			territory_bar.value = 100.0 - corruption_level
			
			if current_round >= 4:
				var player_territory = territory_bar.value
				if player_territory <= 60.0 and not low_territory_warning_played:
					low_territory_warning_played = true
					_play_ui_sound(SOUND_TERRITORY_WARNING, 8.0)
					add_system_log("CRITICAL WARNING: TERRITORY AT 60%! DEFENSES FAILING!")
				elif player_territory > 75.0:
					low_territory_warning_played = false
		
		if selected_node_index != -1 and action_panel.visible:
			update_action_panel(selected_node_index)
			
		if deep_terminal_active:
			deep_terminal_panel.update_status(virus_spread_multiplier, system_nodes, corruption_level)

func check_round_timer_expiration() -> void:
	var total_corr = 0.0
	for n in system_nodes: total_corr += n["corruption"]
	var virus_percent = total_corr / system_nodes.size()
	var player_percent = 100.0 - virus_percent
	
	if player_percent >= virus_percent:
		game_state = 2
		add_system_log("ROUND %d TIMEOUT: PLAYER WINS (%.1f%% vs %.1f%%)" % [current_round, player_percent, virus_percent])
		_trigger_end_game_screen(true)
	else:
		game_state = 3
		add_system_log("ROUND %d TIMEOUT: VIRUS WINS (%.1f%% vs %.1f%%)" % [current_round, virus_percent, player_percent])
		_trigger_end_game_screen(false)

func _trigger_end_game_screen(is_victory: bool) -> void:
	for lbl in node_labels:
		lbl.visible = false
	if action_panel: action_panel.visible = false
	if deep_terminal_panel: deep_terminal_panel.visible = false
	if calibration_panel: calibration_panel.visible = false
	if minigame_panel: minigame_panel.visible = false
	
	glitch_accumulation = 0.0
	
	if end_game_panel:
		var p_style = end_game_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if p_style:
			p_style.bg_color = Color(0.0, 0.02, 0.02, 0.98) if is_victory else Color(0.03, 0.0, 0.0, 0.98)
			p_style.border_color = Color(0.0, 1.0, 0.8, 1.0) if is_victory else Color(1.0, 0.1, 0.1, 1.0)
			
		var total_corr = 0.0
		for n in system_nodes: total_corr += n["corruption"]
		var v_pct = total_corr / system_nodes.size()
		var p_pct = 100.0 - v_pct
		
		if is_victory:
			if current_round >= 4:
				end_game_title_label.text = "SYSTEM RESTORED // FINAL VICTORY"
				end_game_desc_label.text = "Time expired. Player territory: %.1f%% | Virus territory: %.1f%%\n\nABYSS_WORM ELIMINATED! CoreCorp OS has been fully secured." % [p_pct, v_pct]
				end_game_btn.text = "REBOOT SYSTEM TO ROUND 1"
			else:
				end_game_title_label.text = "ROUND %d SECURED: TERRITORY HELD" % current_round
				end_game_desc_label.text = "Time expired. Player territory: %.1f%% | Virus territory: %.1f%%\n\nSystem stabilized. Preparing next escalation phase!" % [p_pct, v_pct]
				end_game_btn.text = "START ROUND %d (HIGHER VELOCITY)" % (current_round + 1)
		else:
			end_game_title_label.text = "ROUND %d FAILED: VIRUS DOMINANCE" % current_round
			end_game_desc_label.text = "Time expired. Virus territory: %.1f%% | Player territory: %.1f%%\n\nNetwork overrun by ABYSS_WORM." % [v_pct, p_pct]
			end_game_btn.text = "REBOOT SYSTEM CORE"
		
		var vp_sz = get_viewport_rect().size
		end_game_panel.position = (vp_sz - end_game_panel.size) * 0.5
		
		end_game_panel.visible = true
		end_game_panel.move_to_front()

func _on_end_game_button_pressed() -> void:
	if current_round >= 4:
		var is_victory = (game_state == 2)
		
		if is_victory:
			current_round = 1
			virus_spread_multiplier = 0.85
			get_tree().change_scene_to_file("res://scenes/EndGameScene.tscn")
		else:
			current_round = 4
			game_state = 0
			get_tree().reload_current_scene()
	else:
		if territory_bar.value >= 50.0:
			current_round += 1
			if current_round == 4:
				virus_spread_multiplier += 0.25 
			else:
				virus_spread_multiplier += 0.25
			get_tree().reload_current_scene()
		else:
			current_round = 1
			virus_spread_multiplier = 0.85
			get_tree().reload_current_scene()

func _draw() -> void:
	var vp_size = (get_viewport_rect().size / camera.zoom.x) * 3.0
	var vp_rect = Rect2(camera.position - vp_size, vp_size * 2.0)
	
	var bg_color = Color(0.01, 0.002, 0.002, 1.0) if global_alarm_active else Color(0.002, 0.008, 0.005, 1.0)
	draw_rect(vp_rect, bg_color)

	var font = ThemeDB.fallback_font
	for col in digital_rain_columns:
		var pos = Vector2(col["x"], col["y"])
		var text = col["chars"][int(abs(col["y"])) % col["chars"].size()]
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.0, 0.4, 0.2, 0.3))

	var grid_size = 140.0
	var grid_color = Color(0.25, 0.0, 0.05, 0.25) if global_alarm_active else Color(0.0, 0.25, 0.1, 0.25)
	var sx = floor((camera.position.x - vp_size.x) / grid_size) * grid_size
	var ex = ceil((camera.position.x + vp_size.x) / grid_size) * grid_size
	var sy = floor((camera.position.y - vp_size.y) / grid_size) * grid_size
	var ey = ceil((camera.position.y + vp_size.y) / grid_size) * grid_size
	
	for x in range(int(sx), int(ex), int(grid_size)):
		draw_line(Vector2(x, sy), Vector2(x, ey), grid_color, 1.0)
	for y in range(int(sy), int(ey), int(grid_size)):
		draw_line(Vector2(sx, y), Vector2(ex, y), grid_color, 1.0)

	if reveal_connections:
		for conn in connections:
			var n1 = system_nodes[conn.x]
			var n2 = system_nodes[conn.y]
			var col = Color(0.0, 0.8, 0.4, 0.5)
			if n1["corruption"] > 40.0 or n2["corruption"] > 40.0:
				col = Color(1.0, 0.2, 0.3, 0.7)
				
			draw_line(n1["pos"], n2["pos"], col, 2.0, true)
			var t = fmod(elapsed_time * 0.7 + (conn.x * 0.2), 1.0)
			draw_circle(n1["pos"].lerp(n2["pos"], t), 3.5, col)

	if purge_effect_alpha > 0.0:
		draw_arc(purge_effect_pos, purge_effect_radius, 0, TAU, 48, Color(0.0, 1.0, 0.6, purge_effect_alpha), 4.0, true)
		draw_circle(purge_effect_pos, purge_effect_radius * 0.4, Color(0.0, 1.0, 0.5, purge_effect_alpha * 0.35))

	if game_state != 3:
		for i in range(system_nodes.size()):
			var n = system_nodes[i]
			var pos = n["pos"]
			var sel = (i == selected_node_index)
			
			var ncol = Color(0.0, 1.0, 0.5)
			if n["locked"]: ncol = Color(1.0, 0.5, 0.0)
			elif n["corruption"] > 60.0: ncol = Color(1.0, 0.1, 0.2)
			elif n["corruption"] > 25.0: ncol = Color(0.9, 0.7, 0.0)
				
			var size = 10.0 if not sel else 14.0
			var points = PackedVector2Array([
				pos + Vector2(0, -size),
				pos + Vector2(size, 0),
				pos + Vector2(0, size),
				pos + Vector2(-size, 0)
			])
			draw_colored_polygon(points, Color(0.01, 0.05, 0.02, 0.95))
			draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), ncol, 2.0, true)
			
			if sel:
				var outer_size = size + 6.0
				var outer_pts = PackedVector2Array([
					pos + Vector2(0, -outer_size),
					pos + Vector2(outer_size, 0),
					pos + Vector2(0, outer_size),
					pos + Vector2(-outer_size, 0)
				])
				draw_polyline(PackedVector2Array([outer_pts[0], outer_pts[1], outer_pts[2], outer_pts[3], outer_pts[0]]), Color(1.0, 1.0, 1.0, 0.8), 1.5, true)

func check_node_click(mpos: Vector2) -> void:
	var idx = -1
	for i in range(system_nodes.size()):
		if mpos.distance_to(system_nodes[i]["pos"]) <= 30.0:
			idx = i
			break
	if idx != -1:
		selected_node_index = idx
		action_panel.visible = true
		update_action_panel(idx)
		add_system_log("Node accessed: " + system_nodes[idx]["name"])
	else:
		selected_node_index = -1
		action_panel.visible = false

func update_action_panel(idx: int) -> void:
	var n = system_nodes[idx]
	action_title_label.text = n["name"]
	var lock_status = "LOCKED [SECURITY LOCKDOWN]" if n["locked"] else "ONLINE [UNLOCKED]"
	action_desc_label.text = "%s\n\nSTATUS: %s\nCORRUPTION: %.1f%%" % [n["desc"], lock_status, n["corruption"]]
	
	purge_button.visible = not n["locked"]
	override_button.visible = n["locked"]

func _on_action_purge() -> void:
	if selected_node_index != -1:
		var n = system_nodes[selected_node_index]
		if n["locked"]:
			add_system_log("ERROR: Terminal is locked! Initiate Override first.")
			return
			
		if purge_energy >= 35.0:
			purge_energy -= 35.0
			purge_effect_pos = n["pos"]
			purge_effect_radius = 10.0
			purge_effect_alpha = 1.0
			
			n["corruption"] = clamp(n["corruption"] - 35.0, 0.0, 100.0)
			add_system_log("PURGE EXECUTED: " + n["name"])
			update_action_panel(selected_node_index)
		else:
			add_system_log("ERROR: Insufficient Purge Energy!")

func _on_action_override() -> void:
	if selected_node_index != -1:
		start_minigame(selected_node_index)

func start_minigame(_node_idx: int) -> void:
	_play_ui_sound(SOUND_MINIGAME_OPEN)
	minigame_active = true
	minigame_current_step = 0
	minigame_type = randi() % 3
	
	var bypass_btn = minigame_panel.get_node_or_null("BypassButton")
	if bypass_btn: bypass_btn.visible = false
	
	if minigame_type == 0:
		minigame_target_sequence.clear()
		var temp_pool = available_codes.duplicate()
		temp_pool.shuffle()
		for i in range(3):
			minigame_target_sequence.append(temp_pool[i])
		add_system_log("INITIATED OVERRIDE [TYPE-0: SEQUENCE].")
	elif minigame_type == 1:
		var checksums = ["0x88F", "0xFF1", "0x40C", "0x99A", "0x33B"]
		checksums.shuffle()
		minigame_target_checksum = checksums[0]
		add_system_log("INITIATED OVERRIDE [TYPE-1: CHECKSUM].")
	else:
		minigame_timing_progress = 0.0
		add_system_log("INITIATED OVERRIDE [TYPE-2: TIMING BYPASS].")
		
	update_minigame_ui()
	minigame_panel.visible = true
	
	for lbl in node_labels: lbl.visible = false

func update_minigame_ui() -> void:
	for child in minigame_buttons_container.get_children():
		child.queue_free()
	minigame_options.clear()

	for child in minigame_panel.get_child(0).get_children():
		if child.name == "BypassButton":
			child.queue_free()

	if minigame_type == 0:
		minigame_buttons_container.visible = true
		var target_str = " -> ".join(minigame_target_sequence)
		minigame_instruction_label.text = "TARGET SEQUENCE:\n[%s]\n\nStep %d of 3: Select matching code block." % [target_str, minigame_current_step + 1]
		
		var correct_code = minigame_target_sequence[minigame_current_step]
		var decoy_pool = available_codes.duplicate()
		decoy_pool.erase(correct_code)
		decoy_pool.shuffle()
		
		var current_options = [correct_code, decoy_pool[0], decoy_pool[1]]
		current_options.shuffle()
		
		for i in range(3):
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(100, 45)
			btn.text = current_options[i]
			btn.pressed.connect(_on_minigame_option_pressed.bind(current_options[i]))
			minigame_buttons_container.add_child(btn)
			minigame_options.append(btn)
			
	elif minigame_type == 1:
		minigame_buttons_container.visible = true
		minigame_instruction_label.text = "TARGET CHECKSUM:\n[%s]\n\nSelect the matching cryptographic sector." % [minigame_target_checksum]
		
		var decoys = ["0x11A", "0x77C", "0x55E", "0x22D"]
		decoys.shuffle()
		var current_options = [minigame_target_checksum, decoys[0], decoys[1]]
		current_options.shuffle()
		
		for i in range(3):
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(100, 45)
			btn.text = current_options[i]
			btn.pressed.connect(_on_minigame_option_pressed.bind(current_options[i]))
			minigame_buttons_container.add_child(btn)
			minigame_options.append(btn)
			
	else:
		minigame_buttons_container.visible = false
		minigame_instruction_label.text = "TIMING TRACE BYPASS:\n\nSYNCHRONIZATION: %s\nPress [INTERCEPT] when marker is centered!" % get_timing_bar_string(minigame_timing_progress)
		
		var existing_btn = minigame_panel.get_child(0).get_node_or_null("BypassButton")
		if existing_btn:
			existing_btn.queue_free()
		
		var b_btn = Button.new()
		b_btn.name = "BypassButton"
		b_btn.text = "EXECUTE INTERCEPT"
		b_btn.custom_minimum_size = Vector2(250, 40)
		b_btn.pressed.connect(_on_timing_intercept_pressed)
		minigame_panel.get_child(0).add_child(b_btn)

func _on_timing_intercept_pressed() -> void:
	var distance_from_center = abs(minigame_timing_progress - 0.5)
	if distance_from_center <= (minigame_timing_success_zone * 0.5):
		finish_minigame_success()
	else:
		finish_minigame_failure()

func _on_minigame_option_pressed(code: String) -> void:
	if minigame_type == 0:
		var correct_code = minigame_target_sequence[minigame_current_step]
		if code == correct_code:
			minigame_current_step += 1
			if minigame_current_step >= 3:
				finish_minigame_success()
			else:
				update_minigame_ui()
		else:
			finish_minigame_failure()
	else:
		if code == minigame_target_checksum:
			finish_minigame_success()
		else:
			finish_minigame_failure()

func finish_minigame_success() -> void:
	minigame_active = false
	minigame_panel.visible = false
	var bypass_btn = minigame_panel.get_node_or_null("BypassButton")
	if bypass_btn: bypass_btn.visible = false
	var n = system_nodes[selected_node_index]
	n["locked"] = false
	n["status"] = "STABLE"
	add_system_log("OVERRIDE SUCCESSFUL: " + n["name"] + " unlocked.")
	update_action_panel(selected_node_index)
	
	for lbl in node_labels: lbl.visible = true
	
	var existing_btn = minigame_panel.get_child(0).get_node_or_null("BypassButton")
	if existing_btn:
		existing_btn.queue_free()

func finish_minigame_failure() -> void:
	add_system_log("OVERRIDE FAILED: Security lock enforced.")
	minigame_active = false
	minigame_panel.visible = false
	var bypass_btn = minigame_panel.get_node_or_null("BypassButton")
	if bypass_btn: bypass_btn.visible = false
	
	for lbl in node_labels: lbl.visible = true
	
	var existing_btn = minigame_panel.get_child(0).get_node_or_null("BypassButton")
	if existing_btn:
		existing_btn.queue_free()

func add_system_log(msg: String) -> void:
	if not log_label:
		return
		
	var time_str = "[%02d:%02d] " % [int(elapsed_time / 60), int(fmod(elapsed_time, 60))]
	var current_full_text = log_label.text.strip_edges()
	var lines = current_full_text.split("\n") if current_full_text != "" else PackedStringArray()
	
	lines.append(time_str + msg)
	
	if lines.size() > 5:
		lines = lines.slice(lines.size() - 5, lines.size())
		
	log_label.text = "\n".join(lines)
	
	if global_alarm_active:
		log_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3, 1.0))
	else:
		log_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.4, 1.0))

func apply_round_visual_styling() -> void:
	if current_round >= 4:
		global_alarm_active = true
		
		if header_title_label:
			header_title_label.text = "CORECORP OS // FINAL PROTOCOL [DO OR DIE]"
			header_title_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
			
		if header_panel:
			var alarm_style = header_panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			if alarm_style:
				alarm_style.border_color = Color(1.0, 0.15, 0.15, 1.0)
				alarm_style.bg_color = Color(0.05, 0.01, 0.01, 0.95)
				header_panel.add_theme_stylebox_override("panel", alarm_style)

		if stat_panel_node:
			var stat_style = stat_panel_node.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			if stat_style:
				stat_style.border_color = Color(1.0, 0.15, 0.15, 1.0)
				stat_style.bg_color = Color(0.05, 0.01, 0.01, 0.95)
				stat_panel_node.add_theme_stylebox_override("panel", stat_style)

		if log_panel_node:
			var log_style = log_panel_node.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			if log_style:
				log_style.border_color = Color(1.0, 0.15, 0.15, 1.0)
				log_style.bg_color = Color(0.05, 0.01, 0.01, 0.95)
				log_panel_node.add_theme_stylebox_override("panel", log_style)
				
		add_system_log("CRITICAL ALERT: FINAL PROTOCOL ENGAGED. NO RETREAT.")
	else:
		global_alarm_active = false
		add_system_log("SYSTEM STABLE. NORMAL PARAMETERS ENGAGED.")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.shift_pressed and not event.alt_pressed and event.keycode == KEY_I:
			for n in system_nodes:
				n["corruption"] = 0.0
			corruption_level = 0.0
			if territory_bar:
				territory_bar.value = 100.0
			
			game_state = 2
			add_system_log("DEBUG: Quick-pass engaged via Ctrl + Shift + I.")
			_trigger_end_game_screen(true)
			return

	if tutorial_active or minigame_active or deep_terminal_active or game_state != 1:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			target_zoom = clamp(target_zoom + Vector2.ONE * zoom_speed, Vector2.ONE * min_zoom, Vector2.ONE * max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			target_zoom = clamp(target_zoom - Vector2.ONE * zoom_speed, Vector2.ONE * min_zoom, Vector2.ONE * max_zoom)
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			is_dragging = event.pressed
			drag_start_pos = event.position
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var mpos_screen = event.position
			var vp_size = get_viewport_rect().size
			if not (mpos_screen.x < 460 and mpos_screen.y > vp_size.y - 250) and not (mpos_screen.x > vp_size.x - 460 and mpos_screen.y > vp_size.y - 290) and not (mpos_screen.y < 160):
				check_node_click(get_global_mouse_position())

func _on_open_deep_terminal_pressed() -> void:
	var terminal_instance = VirusDeepTerminal.new()
	if terminal_instance.has_method("set_alarm_mode"):
		terminal_instance.set_alarm_mode(current_round >= 4)
	get_tree().root.add_child(terminal_instance)

func _play_ui_sound(stream: AudioStream, custom_volume_db: float = 0.0) -> void:
	if ui_sound_player:
		ui_sound_player.stream = stream
		ui_sound_player.volume_db = custom_volume_db
		ui_sound_player.play()

func _play_round_sound(stream: AudioStream, custom_volume_db: float = 0.0) -> void:
	if round_sound_player:
		round_sound_player.stream = stream
		round_sound_player.volume_db = custom_volume_db
		round_sound_player.play()
