extends NinePatchRect

@onready var input_field = $SearchInput
@onready var enter_button = $EnterButton
@onready var os_main = get_parent()

func _ready() -> void:
	if input_field and not input_field.text_submitted.is_connected(_on_search_submitted):
		input_field.text_submitted.connect(_on_search_submitted)
	if enter_button and not enter_button.pressed.is_connected(_on_enter_pressed):
		enter_button.pressed.connect(_on_enter_pressed)

func _on_enter_pressed() -> void:
	if input_field:
		_on_search_submitted(input_field.text)

func _on_search_submitted(query: String) -> void:
	query = query.strip_edges()
	if query == "": return

	input_field.text = ""
	
	var error_messages = [
		"ERROR: SEARCH INDEX CORRUPTED",
		"ACCESS DENIED // OVERRIDDEN BY WORM",
		"SYSTEM MODULE UNSTABLE",
		"ERROR: QUERY REJECTED BY HOST"
	]
	
	input_field.placeholder_text = error_messages[randi() % error_messages.size()]
	print("SYS_SECURITY: Search query intercepted and blocked -> ", query)
