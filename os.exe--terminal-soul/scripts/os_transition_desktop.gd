extends Control

@export_file("*.tscn") var next_scene: String = "res://scenes/os_defense_level.tscn"

@onready var tv_shader_rect: ColorRect = $TVShaderRect 
@onready var os_scene: Node2D = $OS 
@onready var guide_player: AudioStreamPlayer = $GuidePlayer if has_node("GuidePlayer") else null

var static_noise = preload("res://sounds/25bac1dbbff2d4c.mp3")
var is_transitioning: bool = false
var current_notification: PanelContainer = null
var black_fade_rect: ColorRect = null
var waiting_for_close: bool = false

var transition_messages = [
	">> KERNEL_LOG: Session 10 terminated cleanly.",
	">> WARNING: Unregistered background thread detected in sector 4.",
	"ASSISTANT: Operator? Your neural link is... fluctuating. Are you still with us?",
	"VIRUS: He's right where we need him.",
	"VIRUS: The maze was just a filter. Now, let's see how you handle pure chance.",
	"INITIATING_PROTOCOL: ROULETTE.EXE..."
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	
	if os_scene:
		if os_scene.has_node("TutorialManager"):
			os_scene.get_node("TutorialManager").queue_free()
		for child in os_scene.get_children():
			if "tutorial" in child.name.to_lower() or child.name == "TutorialManager":
				child.queue_free()
			
		_silence_node_audio(os_scene)

	black_fade_rect = ColorRect.new()
	black_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black_fade_rect.color = Color(0, 0, 0, 1)
	black_fade_rect.z_index = 400
	add_child(black_fade_rect)

	await get_tree().create_timer(1.0).timeout
	
	var fade_tween = create_tween()
	fade_tween.tween_property(black_fade_rect, "modulate:a", 0.0, 1.5)
	await fade_tween.finished
	
	black_fade_rect.queue_free()
	black_fade_rect = null

	_run_transition_sequence()

func _silence_node_audio(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		node.stop()
		node.stream = null
	for child in node.get_children():
		_silence_node_audio(child)

func _input(event: InputEvent) -> void:
	if not is_transitioning:
		if event.is_action_pressed("ui_cancel"):
			_start_fade_out_transition()
		elif waiting_for_close and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select")):
			get_viewport().set_input_as_handled()
			_close_current_popup()

func _run_transition_sequence() -> void:
	await get_tree().create_timer(2.0).timeout
	
	if is_transitioning: return

	for msg in transition_messages:
		if is_transitioning: break
		
		var is_danger = "VIRUS" in msg or "WARNING" in msg
		_show_os_popup("SYSTEM_OVERRIDE // SEC-10", msg, is_danger)
		
		waiting_for_close = true
		while waiting_for_close and not is_transitioning:
			await get_tree().process_frame
			
		await get_tree().create_timer(0.3).timeout

	if is_transitioning: return

	if guide_player and static_noise:
		guide_player.stream = static_noise
		guide_player.play()

	_start_fade_out_transition()

func _show_os_popup(title: String, message: String, is_danger: bool) -> void:
	if is_transitioning: return
	_close_current_popup()

	var audio_path = "res://sounds/chimes.mp3"
	if ResourceLoader.exists(audio_path):
		var sound_player = AudioStreamPlayer.new()
		sound_player.process_mode = Node.PROCESS_MODE_PAUSABLE
		sound_player.stream = load(audio_path)
		sound_player.pitch_scale = 0.65 if is_danger else 1.0
		add_child(sound_player)
		sound_player.play()
		sound_player.finished.connect(sound_player.queue_free)

	var notif = PanelContainer.new()
	notif.top_level = true
	notif.z_index = 300
	current_notification = notif
	add_child(notif)

	var notif_size = Vector2(480, 135)
	notif.custom_minimum_size = notif_size
	
	var viewport_size = get_viewport_rect().size
	var target_pos = Vector2((viewport_size.x - notif_size.x) / 2, viewport_size.y - notif_size.y - 80)
	notif.position = Vector2(target_pos.x, viewport_size.y + 50)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.05, 0.98)
	style.border_color = Color(0.95, 0.15, 0.15, 1.0) if is_danger else Color(0.0, 0.85, 0.35, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	notif.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	notif.add_child(vbox)

	var top_hbox = HBoxContainer.new()
	vbox.add_child(top_hbox)

	var title_label = Label.new()
	title_label.text = title
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 13)
	title_label.add_theme_color_override("font_color", Color(0.95, 0.3, 0.3, 1) if is_danger else Color(0.5, 0.8, 0.6, 1))
	top_hbox.add_child(title_label)

	var close_btn = Button.new()
	close_btn.text = " [ X ] "
	close_btn.flat = true
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2, 1))
	close_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.3, 0.3, 1))
	close_btn.pressed.connect(_on_close_button_pressed)
	top_hbox.add_child(close_btn)

	var msg_label = Label.new()
	msg_label.text = message
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	msg_label.add_theme_font_size_override("font_size", 14) 
	msg_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	vbox.add_child(msg_label)

	var custom_font_path = "res://fonts/ShareTechMono-Regular.ttf"
	if ResourceLoader.exists(custom_font_path):
		var loaded_font = load(custom_font_path)
		title_label.add_theme_font_override("font", loaded_font)
		msg_label.add_theme_font_override("font", loaded_font)
		close_btn.add_theme_font_override("font", loaded_font)

	var tween = create_tween()
	tween.tween_property(notif, "position:y", target_pos.y, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_close_button_pressed() -> void:
	_close_current_popup()

func _close_current_popup() -> void:
	if is_instance_valid(current_notification):
		current_notification.queue_free()
		current_notification = null
	waiting_for_close = false

func _start_fade_out_transition() -> void:
	if is_transitioning:
		return
	is_transitioning = true
	_close_current_popup()

	var fade_out_rect = ColorRect.new()
	fade_out_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_out_rect.color = Color(0, 0, 0, 0)
	fade_out_rect.z_index = 400
	add_child(fade_out_rect)

	var tween = create_tween()
	tween.tween_property(fade_out_rect, "color:a", 1.0, 0.8)
	await tween.finished

	if guide_player and guide_player.is_playing():
		guide_player.stop()

	_change_scene(next_scene)

func _change_scene(scene_path: String) -> void:
	if ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)
	else:
		print("Ошибка: Сцена не найдена по пути: ", scene_path)
