extends Node2D

@onready var terminal_window = $DesktopContent/TerminalWindow
@onready var search_panel = $DesktopContent/SearchPanel
@onready var settings_window = $DesktopContent/SettingsWindow

@onready var search_button = $DesktopContent/Taskbar/HBoxContainer/Search
@onready var terminal_task_button = $DesktopContent/Taskbar/HBoxContainer/TerminalTaskButton
@onready var settings_button = $DesktopContent/Taskbar/HBoxContainer/Settings

@onready var vhs_overlay = $Retro_OS_Display

var dialogue_panel: PanelContainer = null
var dialogue_label: Label = null
var next_button: Button = null

var current_text: String = ""
var text_speed: float = 0.025
var is_typing: bool = false
var dialogue_queue: Array = []
var current_tween: Tween = null

signal dialogue_finished

var assistant_diag = [
	"SYSTEM: Connection established. User profile loaded.",
	"ASSISTANT: Greetings! Running routine system diagnostics...",
	"ASSISTANT: Scanning core partitions... Checking file integrity...",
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

	if terminal_window: terminal_window.visible = false
	if search_panel: 
		search_panel.visible = false
		search_panel.z_index = 10
	
	if terminal_task_button: terminal_task_button.visible = false
	
	if search_button:
		search_button.pressed.connect(_on_search_pressed)
	
	if terminal_task_button:
		terminal_task_button.pressed.connect(_on_terminal_task_pressed)
		
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)

	if vhs_overlay and vhs_overlay.material:
		vhs_overlay.material.set_shader_parameter("switch_on_pct", 0.0)
		
		await get_tree().create_timer(0.15).timeout
		
		var tween = create_tween()
		tween.tween_property(vhs_overlay.material, "shader_parameter/switch_on_pct", 1.0, 0.35)\
			.from(0.0)\
			.set_trans(Tween.TRANS_BACK)\
			.set_ease(Tween.EASE_OUT)

	_build_dialogue_ui()
	get_tree().create_timer(0.8).timeout.connect(start_intro_sequence)

func _build_dialogue_ui() -> void:
	var parent_node = $DesktopContent if has_node("DesktopContent") else self

	dialogue_panel = PanelContainer.new()
	dialogue_panel.name = "DynamicDialoguePanel"
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	parent_node.add_child(dialogue_panel)

	dialogue_panel.anchor_left = 0.5
	dialogue_panel.anchor_top = 1.0
	dialogue_panel.anchor_right = 0.5
	dialogue_panel.anchor_bottom = 1.0
	dialogue_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue_panel.position = Vector2(-370, -160)
	dialogue_panel.custom_minimum_size = Vector2(740, 130)
	dialogue_panel.z_index = 100

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.05, 0.04, 0.98)
	style.border_color = Color(0.15, 0.85, 0.35, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 22
	style.content_margin_top = 16
	style.content_margin_right = 22
	style.content_margin_bottom = 16
	dialogue_panel.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	dialogue_panel.add_child(vbox)

	dialogue_label = Label.new()
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_label.add_theme_font_size_override("font_size", 15)
	dialogue_label.add_theme_color_override("font_color", Color(0.2, 0.95, 0.4, 1))
	vbox.add_child(dialogue_label)

	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(hbox)

	next_button = Button.new()
	next_button.text = "[ NEXT >> ]"
	next_button.flat = true
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.add_theme_font_size_override("font_size", 13)
	next_button.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 1))
	next_button.add_theme_color_override("font_hover_color", Color(0.2, 1.0, 0.4, 1))
	next_button.pressed.connect(_on_next_pressed)
	hbox.add_child(next_button)

	dialogue_panel.visible = false

func start_intro_sequence() -> void:
	start_dialogue(assistant_diag)
	await self.dialogue_finished
	
	GameManager.current_ai_state = GameManager.AIState.GLITCHING
	await get_tree().create_timer(1.2).timeout
	
	GameManager.current_ai_state = GameManager.AIState.KILL_PROTOCOL
	start_dialogue(virus_phrases)

func start_dialogue(lines: Array) -> void:
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	is_typing = false
	
	dialogue_queue = lines.duplicate()
	if dialogue_panel:
		dialogue_panel.visible = true
	_show_next_line()

func _show_next_line() -> void:
	if dialogue_queue.size() > 0:
		current_text = dialogue_queue.pop_front()
		_type_text(current_text)
	else:
		hide_dialogue()
		dialogue_finished.emit()

func _type_text(target_text: String) -> void:
	if current_tween and current_tween.is_valid():
		current_tween.kill()
		
	is_typing = true
	if next_button:
		next_button.text = "[ SKIP ]"
	
	if dialogue_label:
		dialogue_label.text = target_text
		dialogue_label.visible_characters = 0
		
		current_tween = create_tween()
		var duration = target_text.length() * text_speed
		current_tween.tween_property(dialogue_label, "visible_characters", target_text.length(), duration)
		current_tween.finished.connect(func():
			is_typing = false
			if next_button:
				next_button.text = "[ NEXT >> ]"
		)

func _on_next_pressed() -> void:
	if is_typing:
		if current_tween and current_tween.is_valid():
			current_tween.kill()
		if dialogue_label:
			dialogue_label.visible_characters = current_text.length()
		is_typing = false
		if next_button:
			next_button.text = "[ NEXT >> ]"
	else:
		_show_next_line()

func _input(event: InputEvent) -> void:
	if dialogue_panel and dialogue_panel.visible and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select")):
		get_viewport().set_input_as_handled()
		_on_next_pressed()

func hide_dialogue() -> void:
	if dialogue_panel:
		dialogue_panel.visible = false
	is_typing = false

func _on_search_pressed():
	if search_panel:
		search_panel.visible = !search_panel.visible
		if search_panel.visible:
			var input = search_panel.get_node_or_null("HBoxContainer/SearchInput")
			if input:
				input.grab_focus()
				input.text = ""

func _on_terminal_task_pressed():
	if terminal_window:
		terminal_window.toggle_terminal()

func _on_settings_pressed():
	if settings_window:
		settings_window.toggle_settings()

func open_app(app_name: String):
	match app_name:
		"terminal":
			if terminal_window: terminal_window.open_terminal()
		"settings":
			if settings_window: settings_window.open_settings()
