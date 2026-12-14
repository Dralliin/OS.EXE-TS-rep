extends PanelContainer

signal dialogue_finished

# Ссылки на узлы под твою структуру дерева
@onready var label = $VBoxContainer/MarginContainer/DialogText
@onready var next_button = $VBoxContainer/MarginContainer2/NextButton

var current_text: String = ""
var text_speed: float = 0.025
var is_typing: bool = false
var dialogue_queue: Array = []
var current_tween: Tween = null

func _ready() -> void:
	# Управляем паузой игры
	process_mode = Node.PROCESS_MODE_PAUSABLE 
	
	if next_button and not next_button.pressed.is_connected(_on_next_pressed):
		next_button.pressed.connect(_on_next_pressed)
		
	hide_dialogue()

func start_dialogue(lines: Array) -> void:
	if current_tween and current_tween.is_valid():
		current_tween.kill()
	is_typing = false
	
	dialogue_queue = lines.duplicate()
	visible = true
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
	
	if label:
		label.text = target_text
		label.visible_characters = 0
		
		current_tween = create_tween()
		var duration = target_text.length() * text_speed
		current_tween.tween_property(label, "visible_characters", target_text.length(), duration)
		current_tween.finished.connect(func():
			is_typing = false
			if next_button:
				next_button.text = "[ NEXT >> ]"
		)

func _on_next_pressed() -> void:
	if is_typing:
		if current_tween and current_tween.is_valid():
			current_tween.kill()
		if label:
			label.visible_characters = current_text.length()
		is_typing = false
		if next_button:
			next_button.text = "[ NEXT >> ]"
	else:
		_show_next_line()

func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_select")):
		get_viewport().set_input_as_handled()
		_on_next_pressed()

func hide_dialogue() -> void:
	visible = false
	is_typing = false

func is_dialogue_active() -> bool:
	return visible
