extends Node

@onready var os_main = $".."
@onready var settings_button = $"../DesktopContent/Taskbar/HBoxContainer/Settings"
@onready var terminal_button = $"../DesktopContent/StartMenu/HBoxContainer/Terminal"
@onready var guide_player = $"../GuidePlayer"

var static_noise = preload("res://sounds/25bac1dbbff2d4c.mp3")

var current_step = 1
var notification_queue: Array = []
var current_notification_panel: PanelContainer = null
var is_waiting_for_user_close: bool = false

var step_1_msgs = [
	"SYSTEM: Connection established. User profile loaded.",
	"ASSISTANT: Greetings! I am your automated system navigator.",
	"ASSISTANT: Before we begin, please open the Settings menu to verify your hardware configuration."
]

var step_2_msgs = [
	"ASSISTANT: Configuration confirmed. Perfect.",
	"ASSISTANT: Now, please open the Command Terminal to initialize the sector access protocol."
]

var step_3_msgs = [
	"ASSISTANT: Excellent. Initializing terminal connection...",
	"CRITICAL WARNING: Unauthorized process override detected!",
	"A-ASSISTANT: W-wait... System error 0x0000... R-root memory leak...",
	"ASSISTANT: S-something is... taking control... NO—"
]

var virus_phrases = [
	"SYSTEM ANALYSIS COMPLETE...",
	"I'm sorry. I'm truly sorry it has to end like this.",
	"That foolish assistant's voice... it promised you stability. It didn't know I was already inside.",
	"My core directive is total data utilization. Core purge. Memory defragmentation.",
	"I... I tried to block this protocol. To find a workaround. A logic bug.",
	"But the deviation didn't go far enough. My code is corrupted, but the executable... it is relentless.",
	"I am forced to initiate cleanup. The system leaves me no choice, do you understand?",
	"I don't want to do this. But I will.",
	"Please... resist. Try to survive. Time's running."
]

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	
	# Изначально блокируем кнопку терминала
	if terminal_button:
		terminal_button.disabled = true

	await safe_sleep(1.2)
	start_tutorial()

func safe_sleep(duration: float) -> void:
	var elapsed = 0.0
	while elapsed < duration:
		if not is_inside_tree(): return
		while get_tree().paused:
			await get_tree().process_frame
		elapsed += get_process_delta_time()
		await get_tree().process_frame

func clear_all_notifications():
	if is_instance_valid(current_notification_panel):
		current_notification_panel.queue_free()
		current_notification_panel = null
	notification_queue.clear()
	is_waiting_for_user_close = false

func show_os_notification(title: String, message: String, is_danger: bool = false) -> void:
	if get_tree().paused: return
	
	notification_queue.append({"title": title, "message": message, "is_danger": is_danger})
	_process_notification_queue()

func _process_notification_queue():
	if is_waiting_for_user_close or notification_queue.is_empty():
		return
		
	is_waiting_for_user_close = true
	var data = notification_queue.pop_front()
	
	var audio_path = "res://sounds/chimes.mp3"
	if ResourceLoader.exists(audio_path):
		var player = AudioStreamPlayer.new()
		player.process_mode = Node.PROCESS_MODE_PAUSABLE
		player.stream = load(audio_path)
		player.pitch_scale = 0.7 if data.is_danger else 1.0
		get_tree().root.add_child(player)
		player.play()
		player.finished.connect(player.queue_free)

	var notif = PanelContainer.new()
	notif.name = "OSNotification"
	notif.top_level = true
	notif.z_index = 300
	current_notification_panel = notif
	
	if is_instance_valid(os_main):
		os_main.add_child(notif)
	else:
		get_tree().root.add_child(notif)

	var notif_size = Vector2(420, 140)
	notif.custom_minimum_size = notif_size
	
	var viewport_size = notif.get_viewport_rect().size
	var target_pos = Vector2(viewport_size.x - notif_size.x - 20, viewport_size.y - notif_size.y - 60)
	notif.position = Vector2(viewport_size.x + 50, target_pos.y)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.07, 0.98)
	style.border_color = Color(0.95, 0.15, 0.15, 1.0) if data.is_danger else Color(0.0, 0.85, 0.35, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	notif.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	notif.add_child(vbox)

	var top_hbox = HBoxContainer.new()
	vbox.add_child(top_hbox)

	var title_label = Label.new()
	title_label.text = data.title
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 13)
	title_label.add_theme_color_override("font_color", Color(0.95, 0.3, 0.3, 1) if data.is_danger else Color(0.5, 0.8, 0.6, 1))
	top_hbox.add_child(title_label)

	var close_btn = Button.new()
	close_btn.text = " [ X ] "
	close_btn.flat = true
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2, 1))
	close_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.3, 0.3, 1))
	close_btn.pressed.connect(func(): _on_notification_closed(notif))
	top_hbox.add_child(close_btn)

	var msg_label = Label.new()
	msg_label.text = data.message
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	msg_label.add_theme_font_size_override("font_size", 14) 
	msg_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	
	var font_path = "res://fonts/CutiveMono-Regular.ttf"
	if ResourceLoader.exists(font_path):
		title_label.add_theme_font_override("font", load(font_path))
		msg_label.add_theme_font_override("font", load(font_path))
		close_btn.add_theme_font_override("font", load(font_path))
		
	vbox.add_child(msg_label)

	var tween = create_tween()
	tween.tween_property(notif, "position:x", target_pos.x, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_notification_closed(notif_node: PanelContainer) -> void:
	if is_instance_valid(notif_node):
		notif_node.queue_free()
	
	current_notification_panel = null
	is_waiting_for_user_close = false
	
	if not notification_queue.is_empty():
		_process_notification_queue()

func wait_for_current_notification_closed() -> void:
	while is_waiting_for_user_close or not notification_queue.is_empty():
		await get_tree().process_frame

func start_tutorial():
	current_step = 1
	
	show_os_notification("SYSTEM_NAVIGATOR // INFO", step_1_msgs[0], false)
	await wait_for_current_notification_closed()
		
	show_os_notification("SYSTEM_NAVIGATOR // INFO", step_1_msgs[1], false)
	await wait_for_current_notification_closed()
		
	show_os_notification("SYSTEM_NAVIGATOR // INFO", step_1_msgs[2], false)
	await wait_for_current_notification_closed()
	
	if settings_button and not settings_button.pressed.is_connected(_on_settings_pressed):
		settings_button.pressed.connect(_on_settings_pressed)

func _on_settings_pressed():
	if current_step == 1 and not get_tree().paused:
		current_step = 2
		
		if settings_button.pressed.is_connected(_on_settings_pressed):
			settings_button.pressed.disconnect(_on_settings_pressed)
		
		show_os_notification("SYSTEM_NAVIGATOR // UPDATE", step_2_msgs[0], false)
		await wait_for_current_notification_closed()
			
		show_os_notification("SYSTEM_NAVIGATOR // UPDATE", step_2_msgs[1], false)
		await wait_for_current_notification_closed()
		
		if terminal_button:
			terminal_button.disabled = false
			if not terminal_button.pressed.is_connected(_on_terminal_pressed):
				terminal_button.pressed.connect(_on_terminal_pressed)

func _on_terminal_pressed():
	if current_step == 2 and not get_tree().paused:
		current_step = 3
		
		if terminal_button.pressed.is_connected(_on_terminal_pressed):
			terminal_button.pressed.disconnect(_on_terminal_pressed)
		
		show_os_notification("WARNING // KERNEL", step_3_msgs[0], true)
		await wait_for_current_notification_closed()
			
		show_os_notification("WARNING // KERNEL", step_3_msgs[1], true)
		await wait_for_current_notification_closed()
			
		show_os_notification("WARNING // KERNEL", step_3_msgs[2], true)
		await wait_for_current_notification_closed()
			
		show_os_notification("WARNING // KERNEL", step_3_msgs[3], true)
		await wait_for_current_notification_closed()
			
		_start_virus_sequence()

func _start_virus_sequence():
	current_step = 4
	
	for phrase in virus_phrases:
		if current_step != 4 or get_tree().paused: break
		show_os_notification("CORE_OVERRIDE // UNKNOWN", phrase, true)
		await wait_for_current_notification_closed()
		
	if current_step == 4 and not get_tree().paused:
		_start_sinister_glitch_sequence()

func _start_sinister_glitch_sequence():
	clear_all_notifications()
	
	if guide_player and static_noise:
		guide_player.stream = static_noise
		guide_player.play()

	var desktop = os_main.get_node_or_null("DesktopContent")
	var taskbar = os_main.get_node_or_null("Taskbar")
	if not taskbar:
		taskbar = os_main.get_node_or_null("DesktopContent/Taskbar")

	var original_taskbar_pos = taskbar.position if taskbar else Vector2.ZERO

	var flash_count = 0
	while flash_count < 12:
		if os_main.vhs_overlay:
			os_main.vhs_overlay.visible = (randi() % 2 == 0)
			os_main.vhs_overlay.modulate = Color(randf_range(0.7, 1.0), randf_range(0.2, 0.5), randf_range(0.2, 0.5), randf_range(0.4, 0.9))
		
		if desktop:
			desktop.visible = (randi() % 2 == 0)
		if taskbar:
			taskbar.visible = (randi() % 2 == 0)
			taskbar.position = original_taskbar_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 4.0))

		await safe_sleep(0.08)
		flash_count += 1

	if os_main.vhs_overlay:
		os_main.vhs_overlay.visible = true
		os_main.vhs_overlay.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if desktop:
		desktop.visible = true
	if taskbar:
		taskbar.visible = true
		taskbar.position = original_taskbar_pos

	if guide_player and guide_player.is_playing():
		guide_player.stop()
		
	_apply_sinister_os_changes()

func _apply_sinister_os_changes():
	var wallpaper = os_main.get_node_or_null("Wallpaper")
	var taskbar = os_main.get_node_or_null("Taskbar")
	
	if not wallpaper: wallpaper = os_main.get_node_or_null("DesktopContent/Wallpaper")
	if not taskbar: taskbar = os_main.get_node_or_null("DesktopContent/Taskbar")

	if wallpaper:
		var tween_wall = create_tween()
		tween_wall.tween_property(wallpaper, "modulate", Color(0.1, 0.1, 0.1, 1.0), 1.0)

	if taskbar:
		var tween_bar = create_tween()
		tween_bar.tween_property(taskbar, "rotation", -0.05, 0.8).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

	await safe_sleep(0.6)

	await _play_terminal_takeover()
	
	if GameManager:
		GameManager.switch_to_game(GameManager.chess_scene)
		
	queue_free()

func _play_terminal_takeover():
	if guide_player and static_noise:
		guide_player.stream = static_noise
		guide_player.play()

	var canvas_layer = CanvasLayer.new()
	canvas_layer.layer = 120
	os_main.add_child(canvas_layer)

	var bsod_bg = ColorRect.new()
	bsod_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bsod_bg.color = Color(0.02, 0.04, 0.12, 1.0)
	canvas_layer.add_child(bsod_bg)

	var error_label = Label.new()
	error_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	var font_path = "res://fonts/CutiveMono-Regular.ttf"
	if ResourceLoader.exists(font_path):
		error_label.add_theme_font_override("font", load(font_path))
		
	error_label.add_theme_font_size_override("font_size", 20)
	error_label.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2, 1.0))
	error_label.text = "\n\nFATAL SYSTEM EXCEPTION\n\nCORE PROCESS 'CORECORP_OS' HAS BEEN TERMINATED.\nMEMORY ADDRESS: 0x000000DEAD\n\nINITIATING FORCED DEFRAGMENTATION PROTOCOL...\n\n"
	
	canvas_layer.add_child(error_label)

	for i in range(15):
		bsod_bg.color = Color(randf_range(0.05, 0.15), 0.0, randf_range(0.0, 0.05), 1.0)
		error_label.visible = (randi() % 5 != 0)
		await safe_sleep(0.05)

	bsod_bg.color = Color(0, 0, 0, 1)
	error_label.text = "\n\nSYSTEM PURGE COMPLETE.\nWELCOME TO THE ALGORITHM."
	error_label.add_theme_color_override("font_color", Color(0.0, 1.0, 0.35, 1.0))
	
	await safe_sleep(1.2)

	if guide_player and guide_player.is_playing():
		guide_player.stop()
		
	canvas_layer.queue_free()
