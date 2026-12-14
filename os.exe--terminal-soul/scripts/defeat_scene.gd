extends Control

@onready var bg_art = $BackgroundArt
@onready var dark_overlay = $DarkOverlay
@onready var ui_container = $UIContainer
@onready var title_label = $UIContainer/TitleLabel
@onready var reason_label = $UIContainer/ReasonLabel
@onready var restart_button = $UIContainer/RestartButton
@onready var music_player = $MusicPlayer

var vhs_rect: ColorRect
var custom_font = preload("res://fonts/ShareTechMono-Regular.ttf")
var default_music = preload("res://sounds/Among Us sounds on guitar 2 (tasks).mp3")

func _ready():
	set_anchors_preset(PRESET_FULL_RECT)
	
	if bg_art:
		bg_art.queue_free()
	var solid_bg = ColorRect.new()
	solid_bg.set_anchors_preset(PRESET_FULL_RECT)
	solid_bg.color = Color(0.01, 0.01, 0.02, 1.0)
	add_child(solid_bg)
	move_child(solid_bg, 0)

	if ui_container:
		ui_container.set_anchors_preset(PRESET_CENTER)
		ui_container.grow_horizontal = Control.GROW_DIRECTION_BOTH
		ui_container.grow_vertical = Control.GROW_DIRECTION_BOTH
		ui_container.alignment = BoxContainer.ALIGNMENT_CENTER
		ui_container.add_theme_constant_override("separation", 25)

	if title_label:
		title_label.text = "FATAL SYSTEM EXCEPTION"
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.add_theme_color_override("font_color", Color(1.0, 0.1, 0.1))
		if custom_font: title_label.add_theme_font_override("font", custom_font)
		title_label.add_theme_font_size_override("font_size", 36)

	if reason_label:
		reason_label.text = "> CORE OVERRIDE DETECTED.\n> ACCESS CHESS PROTOCOL FAILED.\n> SYSTEM MEMORY PURGED."
		reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reason_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		if custom_font: reason_label.add_theme_font_override("font", custom_font)
		reason_label.add_theme_font_size_override("font_size", 16)

	if restart_button:
		restart_button.text = "> REBOOT_SYSTEM.exe"
		restart_button.custom_minimum_size = Vector2(280, 50)
		restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if custom_font: restart_button.add_theme_font_override("font", custom_font)
		restart_button.add_theme_font_size_override("font_size", 16)
		
		var btn_style = StyleBoxFlat.new()
		btn_style.bg_color = Color(0.05, 0.02, 0.05, 0.95)
		btn_style.border_color = Color(0.9, 0.1, 0.1)
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(4)
		
		var btn_hover = btn_style.duplicate() as StyleBoxFlat
		btn_hover.bg_color = Color(0.2, 0.03, 0.03, 0.95)
		btn_hover.border_color = Color(1.0, 0.3, 0.3)
		
		restart_button.add_theme_stylebox_override("normal", btn_style)
		restart_button.add_theme_stylebox_override("hover", btn_hover)
		restart_button.add_theme_stylebox_override("pressed", btn_style)
		restart_button.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
		
		if not restart_button.pressed.is_connected(_on_restart_pressed):
			restart_button.pressed.connect(_on_restart_pressed)

	_setup_vhs_effect()

	if dark_overlay:
		dark_overlay.color = Color(0, 0, 0, 1.0)
		dark_overlay.z_index = 50

	if music_player:
		if not music_player.stream:
			music_player.stream = default_music
		music_player.play()

	_play_defeat_sequence()

func _setup_vhs_effect():
	vhs_rect = ColorRect.new()
	vhs_rect.set_anchors_preset(PRESET_FULL_RECT)
	vhs_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vhs_rect.z_index = 100
	
	var shader_code = """
	shader_type canvas_item;
	uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

	float random(vec2 uv) {
		return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453123);
	}

	void fragment() {
		vec2 uv = SCREEN_UV;
		float tape_jitter = sin(TIME * 40.0) * 0.0015;
		uv.y += tape_jitter;

		float shift = 0.004 * (1.0 + sin(TIME * 6.0) * 0.5);
		float r = texture(screen_texture, vec2(uv.x + shift, uv.y)).r;
		float g = texture(screen_texture, uv).g;
		float b = texture(screen_texture, vec2(uv.x - shift, uv.y)).b;

		float noise = (random(uv + vec2(TIME * 0.2)) - 0.5) * 0.07;
		COLOR = vec4(r + noise, g + noise, b + noise, 1.0);
	}
	"""
	
	var shader = Shader.new()
	shader.code = shader_code
	
	var mat = ShaderMaterial.new()
	mat.shader = shader
	vhs_rect.material = mat
	add_child(vhs_rect)

func _play_defeat_sequence():
	if ui_container:
		ui_container.modulate.a = 0.0

	if dark_overlay:
		dark_overlay.modulate.a = 1.0
		var fade_tween = create_tween()
		fade_tween.tween_property(dark_overlay, "modulate:a", 0.2, 1.5)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await fade_tween.finished

	if ui_container:
		var ui_tween = create_tween()
		ui_tween.tween_property(ui_container, "modulate:a", 1.0, 0.5)

func _on_restart_pressed():
	get_tree().change_scene_to_file("res://scenes/chess_game_scene.tscn")
