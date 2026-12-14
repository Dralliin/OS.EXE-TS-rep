extends Control

var player_hp: int = 100
var virus_hp: int = 100
var max_hp: int = 100

var current_round: int = 1
var max_rounds: int = 3

var memory_stack: Array[bool] = []
var is_player_turn: bool = true

var player_peeks: int = 1
var player_flushes: int = 1
var player_shields: int = 1
var shield_active: bool = false

var virus_shield_active: bool = false

var player_hp_bar: ProgressBar
var virus_hp_bar: ProgressBar
var log_console: RichTextLabel
var stack_display: HBoxContainer
var exec_self_btn: Button
var exec_virus_btn: Button
var archive_btn: Button
var rules_window: PanelContainer

var peek_btn: Button
var flush_btn: Button
var shield_btn: Button

var music_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var sfx_click: AudioStreamPlayer
var sfx_glitch: AudioStreamPlayer
var sfx_shield: AudioStreamPlayer
var sfx_peek: AudioStreamPlayer
var sfx_flush: AudioStreamPlayer
var sfx_heartbeat: AudioStreamPlayer

var crt_material: ShaderMaterial
var custom_font: Font

func _ready() -> void:
	anchors_preset = Control.PRESET_FULL_RECT
	_load_font()
	_setup_audio_system()
	_build_ui()
	
	if music_player: music_player.play()
	if ambient_player: ambient_player.play()
	_start_new_round()
	
	_setup_rules_window()

func _load_font() -> void:
	var font_path = "res://fonts/PixelFont.ttf"
	if ResourceLoader.exists(font_path):
		custom_font = load(font_path)
	else:
		var sys_font = SystemFont.new()
		sys_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monospace"])
		custom_font = sys_font

func _style_control(node: Control, font_size: int = 16, color: Color = Color(1, 1, 1)) -> void:
	if custom_font:
		node.add_theme_font_override("font", custom_font)
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)

func _setup_audio_system() -> void:
	var audio_root = Node.new()
	add_child(audio_root)

	music_player = AudioStreamPlayer.new()
	music_player.stream = _load_audio("res://sounds/READY TO ROLL.mp3")
	music_player.volume_db = -5.0
	audio_root.add_child(music_player)

	ambient_player = AudioStreamPlayer.new()
	ambient_player.stream = _load_audio("res://sounds/stuk_serdca_-_zvuk_serdcebieniya.mp3")
	ambient_player.volume_db = -8.0
	audio_root.add_child(ambient_player)

	sfx_click = AudioStreamPlayer.new()
	sfx_click.stream = _load_audio("res://assets/audio/terminal_click.wav")
	audio_root.add_child(sfx_click)

	sfx_glitch = AudioStreamPlayer.new()
	sfx_glitch.stream = _load_audio("res://sounds/21fc3aa250d7c81.mp3")
	audio_root.add_child(sfx_glitch)

	sfx_shield = AudioStreamPlayer.new()
	sfx_shield.stream = _load_audio("res://sounds/49afb68b04bb9f7.mp3")
	audio_root.add_child(sfx_shield)

	sfx_peek = AudioStreamPlayer.new()
	sfx_peek.stream = _load_audio("res://sounds/49afb68b04bb9f7.mp3")
	audio_root.add_child(sfx_peek)

	sfx_flush = AudioStreamPlayer.new()
	sfx_flush.stream = _load_audio("res://sounds/49afb68b04bb9f7.mp3")
	audio_root.add_child(sfx_flush)

	sfx_heartbeat = AudioStreamPlayer.new()
	sfx_heartbeat.stream = _load_audio("res://sounds/stuk_serdca_-_zvuk_serdcebieniya.mp3")
	audio_root.add_child(sfx_heartbeat)

func _load_audio(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path)
	return null

func _play_sfx(player: AudioStreamPlayer) -> void:
	if player and player.stream:
		player.play()

func _build_ui() -> void:
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 1)
	add_child(bg)

	var main_layout = VBoxContainer.new()
	main_layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_layout.offset_left = 40
	main_layout.offset_right = -40
	main_layout.offset_top = 40
	main_layout.offset_bottom = -40
	main_layout.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(main_layout)

	var top_bar = HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_layout.add_child(top_bar)
	
	var status_label = Label.new()
	status_label.text = "SYSTEM_CORE // PROTOCOL: ROULETTE"
	_style_control(status_label, 16, Color(1, 1, 1))
	top_bar.add_child(status_label)
	
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)
	
	archive_btn = Button.new()
	archive_btn.text = "[ ARCHIVE / DOSSIER ]"
	archive_btn.focus_mode = Control.FOCUS_NONE
	archive_btn.disabled = true
	_style_control(archive_btn, 14, Color(0.5, 0.5, 0.5))
	top_bar.add_child(archive_btn)

	main_layout.add_child(HSeparator.new())

	var battle_area = HBoxContainer.new()
	battle_area.alignment = BoxContainer.ALIGNMENT_CENTER
	battle_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_layout.add_child(battle_area)

	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.1, 0.1, 0.1, 1)
	bg_style.border_width_left = 1
	bg_style.border_width_top = 1
	bg_style.border_width_right = 1
	bg_style.border_width_bottom = 1
	bg_style.border_color = Color(1, 1, 1, 0.5)

	var fill_style = StyleBoxFlat.new()
	fill_style.bg_color = Color(1, 1, 1, 1)

	var player_side = VBoxContainer.new()
	player_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p_label = Label.new()
	p_label.text = "[ OPERATOR ]"
	_style_control(p_label, 16, Color(1, 1, 1))
	player_side.add_child(p_label)
	
	player_hp_bar = ProgressBar.new()
	player_hp_bar.max_value = max_hp
	player_hp_bar.value = player_hp
	player_hp_bar.custom_minimum_size = Vector2(0, 25)
	player_hp_bar.show_percentage = true
	player_hp_bar.add_theme_stylebox_override("background", bg_style)
	player_hp_bar.add_theme_stylebox_override("fill", fill_style)
	_style_control(player_hp_bar, 14, Color(0, 0, 0))
	player_side.add_child(player_hp_bar)
	battle_area.add_child(player_side)

	var mid_spacer = Control.new()
	mid_spacer.custom_minimum_size = Vector2(100, 0)
	battle_area.add_child(mid_spacer)

	var virus_side = VBoxContainer.new()
	virus_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v_label = Label.new()
	v_label.text = "[ CORE.VIRUS ]"
	_style_control(v_label, 16, Color(1, 1, 1))
	virus_side.add_child(v_label)
	
	virus_hp_bar = ProgressBar.new()
	virus_hp_bar.max_value = max_hp
	virus_hp_bar.value = virus_hp
	virus_hp_bar.custom_minimum_size = Vector2(0, 25)
	virus_hp_bar.show_percentage = true
	virus_hp_bar.add_theme_stylebox_override("background", bg_style)
	virus_hp_bar.add_theme_stylebox_override("fill", fill_style)
	_style_control(virus_hp_bar, 14, Color(0, 0, 0))
	virus_side.add_child(virus_hp_bar)
	battle_area.add_child(virus_side)

	var center_terminal = VBoxContainer.new()
	center_terminal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_layout.add_child(center_terminal)

	var stack_title = Label.new()
	stack_title.text = "CURRENT MEMORY STACK:"
	_style_control(stack_title, 14, Color(0.8, 0.8, 0.8))
	center_terminal.add_child(stack_title)

	stack_display = HBoxContainer.new()
	center_terminal.add_child(stack_display)

	log_console = RichTextLabel.new()
	log_console.custom_minimum_size = Vector2(0, 140)
	log_console.scroll_following = true
	log_console.scroll_active = false
	log_console.text = ""
	_style_control(log_console, 15, Color(1, 1, 1))
	center_terminal.add_child(log_console)

	var utilities_bar = HBoxContainer.new()
	utilities_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	main_layout.add_child(utilities_bar)

	peek_btn = Button.new()
	peek_btn.text = "[ PEEK.SYS (1) ]"
	peek_btn.focus_mode = Control.FOCUS_NONE
	_style_control(peek_btn, 14, Color(0.9, 0.9, 0.9))
	peek_btn.pressed.connect(_on_peek_pressed)
	utilities_bar.add_child(peek_btn)

	var u_spacer1 = Control.new()
	u_spacer1.custom_minimum_size = Vector2(20, 0)
	utilities_bar.add_child(u_spacer1)

	flush_btn = Button.new()
	flush_btn.text = "[ FLUSH.EXE (1) ]"
	flush_btn.focus_mode = Control.FOCUS_NONE
	_style_control(flush_btn, 14, Color(0.9, 0.9, 0.9))
	flush_btn.pressed.connect(_on_flush_pressed)
	utilities_bar.add_child(flush_btn)

	var u_spacer2 = Control.new()
	u_spacer2.custom_minimum_size = Vector2(20, 0)
	utilities_bar.add_child(u_spacer2)

	shield_btn = Button.new()
	shield_btn.text = "[ ICE_WALL (1) ]"
	shield_btn.focus_mode = Control.FOCUS_NONE
	_style_control(shield_btn, 14, Color(0.9, 0.9, 0.9))
	shield_btn.pressed.connect(_on_shield_pressed)
	utilities_bar.add_child(shield_btn)

	main_layout.add_child(Control.new())

	var action_controls = HBoxContainer.new()
	action_controls.alignment = BoxContainer.ALIGNMENT_CENTER
	main_layout.add_child(action_controls)

	exec_self_btn = Button.new()
	exec_self_btn.text = "[ EXECUTE SECTOR ON SELF ]"
	exec_self_btn.custom_minimum_size = Vector2(280, 48)
	exec_self_btn.focus_mode = Control.FOCUS_NONE
	_style_control(exec_self_btn, 16, Color(1, 1, 1))
	exec_self_btn.pressed.connect(_on_exec_self_pressed)
	action_controls.add_child(exec_self_btn)

	var btn_spacer = Control.new()
	btn_spacer.custom_minimum_size = Vector2(40, 0)
	action_controls.add_child(btn_spacer)

	exec_virus_btn = Button.new()
	exec_virus_btn.text = "[ EXECUTE SECTOR ON CORE.VIRUS ]"
	exec_virus_btn.custom_minimum_size = Vector2(280, 48)
	exec_virus_btn.focus_mode = Control.FOCUS_NONE
	_style_control(exec_virus_btn, 16, Color(1, 1, 1))
	exec_virus_btn.pressed.connect(_on_exec_virus_pressed)
	action_controls.add_child(exec_virus_btn)

	_setup_crt_shader()

func _setup_crt_shader() -> void:
	var crt_layer = CanvasLayer.new()
	crt_layer.layer = 10
	add_child(crt_layer)
	
	var crt_rect = ColorRect.new()
	crt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crt_layer.add_child(crt_rect)
	
	var shader = Shader.new()
	shader.code = """
		shader_type canvas_item;
		uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
		uniform float curvature : hint_range(0.0, 10.0) = 7.0; 
		uniform float scanline_intensity : hint_range(0.0, 0.5) = 0.12;
		uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;
		
		vec2 curve_uv(vec2 uv) {
			vec2 centered = uv * 2.0 - 1.0;
			vec2 offset = abs(centered.yx) / vec2(curvature);
			centered += centered * offset * offset;
			return centered * 0.5 + 0.5;
		}
		void fragment() {
			vec2 uv = curve_uv(SCREEN_UV);
			if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
				COLOR = vec4(0.0, 0.0, 0.0, 1.0);
			} else {
				vec4 col = texture(screen_texture, uv);
				col.rgb -= vec3(sin(uv.y * 450.0) * scanline_intensity);
				COLOR = col;
			}
		}
	"""
	crt_material = ShaderMaterial.new()
	crt_material.shader = shader
	crt_rect.material = crt_material

func _setup_rules_window() -> void:
	var rules_layer = CanvasLayer.new()
	rules_layer.layer = 20
	add_child(rules_layer)

	rules_window = PanelContainer.new()
	rules_window.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rules_window.custom_minimum_size = Vector2(540, 140)
	rules_window.offset_left = -270
	rules_window.offset_right = 270
	rules_window.offset_top = 130
	rules_window.offset_bottom = 270
	rules_layer.add_child(rules_window)

	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.06, 0.06, 0.06, 0.95)
	
	panel_style.border_width_left = 1
	panel_style.border_width_top = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.75, 0.75, 0.75, 0.9)
	
	panel_style.corner_radius_top_left = 8
	panel_style.corner_radius_top_right = 8
	panel_style.corner_radius_bottom_left = 8
	panel_style.corner_radius_bottom_right = 8
	
	panel_style.content_margin_left = 12
	panel_style.content_margin_right = 12
	panel_style.content_margin_top = 8
	panel_style.content_margin_bottom = 8
	rules_window.add_theme_stylebox_override("panel", panel_style)

	var rules_vbox = VBoxContainer.new()
	rules_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rules_vbox.add_theme_constant_override("separation", 4)
	rules_window.add_child(rules_vbox)

	var tip_title = Label.new()
	tip_title.text = "TIP:"
	tip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_control(tip_title, 12, Color(0.9, 0.9, 0.9, 1))
	rules_vbox.add_child(tip_title)

	var full_rules_text = "You and the Virus Core share a memory stack of sectors.\nSectors can be CLEAN or INFECTED.\n• [ PEEK ]: Scan top sector without spending a turn.\n• [ FLUSH ]: Erase dangerous top sector instantly.\n• [ ICE_WALL ]: Deploy a firewall to block fatal damage."
	
	var rules_text = Label.new()
	rules_text.text = full_rules_text
	rules_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rules_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_style_control(rules_text, 10, Color(0.8, 0.8, 0.8, 1))
	rules_vbox.add_child(rules_text)

	var close_hint = Label.new()
	close_hint.text = "AUTO-HIDES IN 15 SECONDS"
	close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_control(close_hint, 8, Color(0.5, 0.5, 0.5, 1))
	rules_vbox.add_child(close_hint)

	get_tree().create_timer(15.0).timeout.connect(func():
		if is_instance_valid(rules_window):
			_dismiss_rules()
	)

func _dismiss_rules() -> void:
	if not is_instance_valid(rules_window): return
	var tween = create_tween()
	tween.tween_property(rules_window, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func():
		if is_instance_valid(rules_window):
			rules_window.queue_free()
	)

func _start_new_round() -> void:
	memory_stack.clear()
	var infected_count = randi_range(1, 1 + int(current_round / 2))
	var clean_count = randi_range(2, 3)
	
	for i in range(infected_count): memory_stack.append(true)
	for i in range(clean_count): memory_stack.append(false)
	memory_stack.shuffle()
	
	player_peeks = 1
	player_flushes = 1
	player_shields = 1
	shield_active = false
	virus_shield_active = false
	
	peek_btn.text = "[ PEEK.SYS (1) ]"
	peek_btn.disabled = false
	flush_btn.text = "[ FLUSH.EXE (1) ]"
	flush_btn.disabled = false
	shield_btn.text = "[ ICE_WALL (1) ]"
	shield_btn.disabled = false

	_log("--- ROUND %d/%d. Sectors loaded: %d ---" % [current_round, max_rounds, memory_stack.size()])
	_update_stack_visuals()
	is_player_turn = true
	_set_controls_enabled(true)

func _update_stack_visuals() -> void:
	for child in stack_display.get_children(): child.queue_free()
	for i in range(memory_stack.size()):
		var indicator = ColorRect.new()
		indicator.custom_minimum_size = Vector2(30, 20)
		indicator.color = Color(1, 1, 1, 0.7)
		stack_display.add_child(indicator)

func _set_controls_enabled(enabled: bool) -> void:
	exec_self_btn.disabled = !enabled
	exec_virus_btn.disabled = !enabled
	peek_btn.disabled = !enabled or player_peeks <= 0
	flush_btn.disabled = !enabled or player_flushes <= 0
	shield_btn.disabled = !enabled or player_shields <= 0

func _on_peek_pressed() -> void:
	if not is_player_turn or player_peeks <= 0 or memory_stack.is_empty(): return
	player_peeks -= 1
	peek_btn.text = "[ PEEK.SYS (0) ]"
	peek_btn.disabled = true
	_play_sfx(sfx_peek)
	
	if memory_stack[0]: _log(">> [PEEK.SYS]: Top sector is INFECTED!")
	else: _log(">> [PEEK.SYS]: Top sector is CLEAN. Safe.")

func _on_flush_pressed() -> void:
	if not is_player_turn or player_flushes <= 0 or memory_stack.is_empty(): return
	player_flushes -= 1
	flush_btn.text = "[ FLUSH.EXE (0) ]"
	flush_btn.disabled = true
	_play_sfx(sfx_flush)
	
	memory_stack.pop_front()
	_log(">> [FLUSH.EXE]: Top sector purged from memory.")
	_update_stack_visuals()

func _on_shield_pressed() -> void:
	if not is_player_turn or player_shields <= 0: return
	player_shields -= 1
	shield_btn.text = "[ ICE_WALL (0) ]"
	shield_btn.disabled = true
	shield_active = true
	_play_sfx(sfx_shield)
	_log(">> [ICE_WALL]: Firewall deployed for next damage.")

func _on_exec_self_pressed() -> void:
	if not is_player_turn or exec_self_btn.disabled: return
	_execute_action(false)

func _on_exec_virus_pressed() -> void:
	if not is_player_turn or exec_virus_btn.disabled: return
	_execute_action(true)

func _execute_action(target_is_virus: bool) -> void:
	if memory_stack.is_empty():
		_start_new_round()
		return
		
	_play_sfx(sfx_click)
	var is_infected: bool = memory_stack.pop_front()
	_update_stack_visuals()
	
	if is_player_turn:
		if target_is_virus:
			_log(">> Executing sector on CORE.VIRUS...")
			if is_infected:
				_log("[SUCCESS] Infected sector damaged virus core!")
				_change_virus_hp(-34)
			else:
				_log("[EMPTY] Clean sector. No damage dealt.")
		else:
			_log(">> Executing sector on SELF...")
			if is_infected:
				_log("[ERROR] Infected sector activated!")
				_change_player_hp(-34)
			else:
				_log("[STABLE] Clean sector. Operator turn continues.")
				return
	else:
		if target_is_virus:
			_log(">> [CORE.VIRUS] Executing sector on OPERATOR...")
			if is_infected:
				_log("[CRITICAL] Virus infected Operator memory!")
				_change_player_hp(-34)
			else:
				_log("[EMPTY] Virus picked a clean sector.")
		else:
			_log(">> [CORE.VIRUS] Executing sector on ITSELF...")
			if is_infected:
				_log("[CRITICAL] Virus damaged its own core!")
				_change_virus_hp(-34)
			else:
				_log("[STABLE] Virus hit clean sector.")
				_trigger_virus_turn()
				return

	if virus_hp <= 0:
		_set_controls_enabled(false)
		
		if current_round < max_rounds:
			current_round += 1
			_log(">> [SYSTEM]: CORE.VIRUS INSTABILITY DETECTED.")
			_log(">> [SYSTEM]: INITIALIZING ROUND %d / %d..." % [current_round, max_rounds])
			
			await get_tree().create_timer(2.0).timeout
			
			player_hp = max_hp
			virus_hp = max_hp
			_change_player_hp(0)
			_change_virus_hp(0)
			
			_start_new_round()
			return
		else:
			_log(">> VIRUS CORE CONTAINMENT DESTROYED.")
			_log(">> [WARNING]: UNLOCKING RESTRICTED ARCHIVE LOGS...")
			
			archive_btn.disabled = false
			archive_btn.add_theme_color_override("font_color", Color(1.0, 0.15, 0.15, 1.0))
			archive_btn.text = "[ ! ACCESS RESTRICTED ARCHIVE ! ]"
			archive_btn.pressed.connect(_fade_out_and_switch_to_archive)
			return

	elif player_hp <= 0:
		_log("CRITICAL SYSTEM FAILURE.")
		_set_controls_enabled(false)
		if music_player: music_player.stop()
		if ambient_player: ambient_player.stop()
		await get_tree().create_timer(1.2).timeout
		get_tree().change_scene_to_file("res://scenes/bsod.tscn")
		return

	if memory_stack.is_empty():
		await get_tree().create_timer(1.2).timeout
		_start_new_round()
	else:
		is_player_turn = !is_player_turn
		if is_player_turn:
			_log("--- OPERATOR TURN ---")
			_set_controls_enabled(true)
		else:
			_log("--- CORE.VIRUS TURN ---")
			_set_controls_enabled(false)
			_trigger_virus_turn()

func _fade_out_and_switch_to_archive() -> void:
	_play_sfx(sfx_click)
	_set_controls_enabled(false)
	archive_btn.disabled = true

	if music_player and music_player.playing:
		var audio_tween = create_tween().set_parallel(true)
		audio_tween.tween_property(music_player, "pitch_scale", 0.2, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		audio_tween.tween_property(music_player, "volume_db", -80.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	if crt_material:
		crt_material.set_shader_parameter("glitch_intensity", 1.0)

	await get_tree().create_timer(1.1).timeout
	get_tree().change_scene_to_file("res://scenes/archive.tscn")

func _trigger_virus_turn() -> void:
	_set_controls_enabled(false)
	await get_tree().create_timer(1.5).timeout
	
	if memory_stack.is_empty():
		_start_new_round()
		return

	if not virus_shield_active and randf() < 0.3:
		virus_shield_active = true
		_play_sfx(sfx_shield)
		_log(">> [CORE.VIRUS]: Deployed system firewall (SHIELD ACTIVE)!")
		await get_tree().create_timer(1.0).timeout

	_execute_action(randf() >= 0.4)

func _change_player_hp(amount: int) -> void:
	if amount < 0 and shield_active:
		shield_active = false
		_play_sfx(sfx_shield)
		_log(">> [ICE_WALL]: Firewall blocked incoming damage!")
		return

	player_hp = clamp(player_hp + amount, 0, max_hp)
	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(player_hp_bar, "value", player_hp, 0.5)
	
	if amount < 0:
		_play_sfx(sfx_glitch)
		if player_hp <= 35 and sfx_heartbeat and not sfx_heartbeat.playing:
			sfx_heartbeat.play()
			
		if crt_material:
			crt_material.set_shader_parameter("glitch_intensity", 1.0)
			var g_tween = create_tween()
			g_tween.tween_method(func(v): crt_material.set_shader_parameter("glitch_intensity", v), 1.0, 0.0, 0.5)

func _change_virus_hp(amount: int) -> void:
	if amount < 0 and virus_shield_active:
		virus_shield_active = false
		_play_sfx(sfx_shield)
		_log(">> [CORE.VIRUS]: Firewall blocked Operator's attack!")
		return

	virus_hp = clamp(virus_hp + amount, 0, max_hp)
	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(virus_hp_bar, "value", virus_hp, 0.5)
	if amount < 0: _play_sfx(sfx_glitch)

func _log(text_to_add: String) -> void:
	var old_text = log_console.text
	log_console.text = (old_text + "\n" + text_to_add) if old_text != "" else text_to_add
	var total_chars = log_console.get_total_character_count()
	log_console.visible_characters = old_text.length() if old_text == "" else old_text.length() + 1
	
	var tween = create_tween()
	tween.tween_property(log_console, "visible_characters", total_chars, max(float(total_chars - log_console.visible_characters) * 0.035, 0.2))
	tween.tween_callback(func(): log_console.scroll_to_line(log_console.get_line_count() - 1))
