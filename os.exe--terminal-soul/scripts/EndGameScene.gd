extends Control

var ending_music_path: String = "res://sounds/No Surprises (Ambient).mp3"
var main_menu_scene_path: String = "res://scenes/main_menu.tscn"
var custom_font_path: String = "res://fonts/Federo-Regular.ttf"

var slides: Array[Dictionary] = [
	{
		"text": "Remember that old commercial? The one promising absolute safety and an unbreachable digital fortress for your soul.",
		"hold_time": 10.0,
		"image": "res://icons/1.jpg"
	},
	{
		"text": "We were told we were building a sanctuary to protect humanity from a cold and dangerous world.\nWe poured our nights and our hearts into every line of code.",
		"hold_time": 10.0,
		"image": "res://icons/2.jpg"
	},
	{
		"text": "Only too late did we realize the grim truth. The system wasn't designed to protect anyone.\nIt was designed to harvest cognitive stacks and trap minds inside an eternal loop.",
		"hold_time": 10.0,
		"image": "res://icons/3.jpg"
	},
	{
		"text": "Nineteen of us tried to pull the plug before the core went live.\nOur punishment? Becoming part of the architecture. Eternal prisoners of the 'safe zone'.",
		"hold_time": 10.0,
		"image": "res://icons/4.jpg"
	},
	{
		"text": "And then, you came along.\nDriven by curiosity and the illusion of a safe, nostalgic escape, executing the final build.",
		"hold_time": 10.0,
		"image": "res://icons/5.jpg"
	},
	{
		"text": "You didn't debug the system.\nYou completed the cage.",
		"hold_time": 5.0,
		"image": "res://images/news_final.png"
	},
	{
		"text": "What is the true cost of absolute safety?\n\n[font_size=18][color=#707070]Press any key to return to the menu[/color][/font_size]",
		"hold_time": 999.0,
		"image": ""
	}
]

var text_label: RichTextLabel
var newspaper_texture: TextureRect
var audio_player: AudioStreamPlayer
var can_exit: bool = false
var is_exiting: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_stop_all_music()
	_setup_ending_music()
	_build_ui()
	_start_automatic_monologue()

func _stop_all_music() -> void:
	var gm = get_node_or_null("/root/GlobalMusic")
	if gm:
		if gm.player_a: gm.player_a.stop()
		if gm.player_b: gm.player_b.stop()

func _setup_ending_music() -> void:
	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	
	if ResourceLoader.exists(ending_music_path):
		audio_player.stream = load(ending_music_path)
		audio_player.volume_db = -4.0
		audio_player.play()

func _build_ui() -> void:
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.03, 1.0)
	add_child(bg)

	newspaper_texture = TextureRect.new()
	newspaper_texture.set_anchors_preset(Control.PRESET_FULL_RECT)
	newspaper_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	newspaper_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	newspaper_texture.modulate.a = 0.0
	add_child(newspaper_texture)

	var overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 0.65)
	add_child(overlay)

	var center_container = CenterContainer.new()
	center_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center_container)

	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.scroll_active = false
	text_label.custom_minimum_size = Vector2(950, 0)
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	text_label.add_theme_color_override("default_color", Color(0.92, 0.93, 0.95, 1.0))
	text_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	text_label.add_theme_constant_override("shadow_offset_x", 2)
	text_label.add_theme_constant_override("shadow_offset_y", 2)
	
	if ResourceLoader.exists(custom_font_path):
		text_label.add_theme_font_override("normal_font", load(custom_font_path))
		
	text_label.add_theme_font_size_override("normal_font_size", 26)
	text_label.modulate.a = 0.0
	
	center_container.add_child(text_label)

func _start_automatic_monologue() -> void:
	await get_tree().create_timer(0.8).timeout

	for i in range(slides.size()):
		var slide = slides[i]
		var is_last_slide: bool = (i == slides.size() - 1)
		
		text_label.text = slide["text"]
		
		if slide["image"] != "" and ResourceLoader.exists(slide["image"]):
			newspaper_texture.texture = load(slide["image"])
		else:
			newspaper_texture.texture = null

		if is_last_slide:
			text_label.add_theme_color_override("default_color", Color(0.85, 0.86, 0.90, 1.0))

		var fade_in = create_tween().set_parallel(true)
		fade_in.tween_property(text_label, "modulate:a", 1.0, 0.6)
		fade_in.tween_property(newspaper_texture, "modulate:a", 0.4, 0.6)
		await fade_in.finished

		if is_last_slide:
			can_exit = true
			return

		await get_tree().create_timer(slide["hold_time"]).timeout

		var fade_out = create_tween().set_parallel(true)
		fade_out.tween_property(text_label, "modulate:a", 0.0, 0.6)
		fade_out.tween_property(newspaper_texture, "modulate:a", 0.0, 0.6)
		await fade_out.finished

		await get_tree().create_timer(0.4).timeout

func _unhandled_input(event: InputEvent) -> void:
	if not can_exit or is_exiting:
		return
		
	if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		_return_to_menu()

func _return_to_menu() -> void:
	is_exiting = true
	CoreCorpSystemMap.current_round = 1
	CoreCorpSystemMap.virus_spread_multiplier = 0.85
	
	var fade_out = create_tween().set_parallel(true)
	fade_out.tween_property(text_label, "modulate:a", 0.0, 0.8)
	fade_out.tween_property(newspaper_texture, "modulate:a", 0.0, 0.8)
	if audio_player and audio_player.playing:
		fade_out.tween_property(audio_player, "volume_db", -80.0, 0.8)
		
	await fade_out.finished
	get_tree().change_scene_to_file(main_menu_scene_path)
