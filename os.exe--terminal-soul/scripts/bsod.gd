extends Control

var crt_material: ShaderMaterial
var custom_font: Font

func _ready() -> void:
	anchors_preset = Control.PRESET_FULL_RECT
	_load_font()
	_build_bsod_ui()

func _load_font() -> void:
	var font_path = "res://fonts/PixelFont.ttf"
	if ResourceLoader.exists(font_path):
		custom_font = load(font_path)
	else:
		var sys_font = SystemFont.new()
		sys_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monospace"])
		custom_font = sys_font

func _build_bsod_ui() -> void:
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.66)
	add_child(bg)

	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 50)
	margin.add_theme_constant_override("margin_top", 50)
	margin.add_theme_constant_override("margin_right", 50)
	margin.add_theme_constant_override("margin_bottom", 50)
	add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var title = Label.new()
	title.text = "A problem has been detected and CoreCorp OS has been shut down to prevent damage to your hardware."
	title.autowrap_mode = TextServer.AUTOWRAP_WORD
	_apply_text_style(title, 18)
	vbox.add_child(title)

	var error_code = Label.new()
	error_code.text = """CORE_MEMORY_CORRUPTION_OVERRIDE

If this is the first time you've seen this Stop error screen, restart your system. If this screen appears again, follow these steps:

Check to make sure any new hardware or software is properly installed.
If this is a new installation, ask your hardware or software manufacturer for any CoreCorp updates you might need."""
	error_code.autowrap_mode = TextServer.AUTOWRAP_WORD
	_apply_text_style(error_code, 16)
	vbox.add_child(error_code)

	var technical_info = Label.new()
	technical_info.text = """Technical Information:

*** STOP: 0x0000007B (0x00000001, 0xCORE_VIRUS, 0x00000000)
*** OPERATOR_DATA.SYS - Address 0xF7412890 base at 0xF7410000

Beginning dump of physical memory...
Physical memory dump complete: 99%
FATAL: Memory purge interrupted by external process."""
	technical_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_apply_text_style(technical_info, 16)
	vbox.add_child(technical_info)

	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var btn_hbox = HBoxContainer.new()
	btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hbox.add_theme_constant_override("separation", 40)
	vbox.add_child(btn_hbox)

	var restart_btn = _create_bsod_button("[ PRESS HERE TO REBOOT SYSTEM ]")
	restart_btn.pressed.connect(_on_restart_pressed)
	btn_hbox.add_child(restart_btn)

	var exit_btn = _create_bsod_button("[ SHUT DOWN ]")
	exit_btn.pressed.connect(_on_exit_pressed)
	btn_hbox.add_child(exit_btn)

	_add_crt_overlay()

func _apply_text_style(label: Label, font_size: int) -> void:
	if custom_font:
		label.add_theme_font_override("font", custom_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))

func _create_bsod_button(text_str: String) -> Button:
	var btn = Button.new()
	btn.text = text_str
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	
	if custom_font:
		btn.add_theme_font_override("font", custom_font)
	btn.add_theme_font_size_override("font_size", 18)
	
	btn.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8, 0.9))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.3, 1.0))
	
	var empty_style = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_style)
	btn.add_theme_stylebox_override("hover", empty_style)
	btn.add_theme_stylebox_override("pressed", empty_style)
	btn.add_theme_stylebox_override("focus", empty_style)

	btn.mouse_entered.connect(func(): btn.text = "> " + text_str + " <")
	btn.mouse_exited.connect(func(): btn.text = text_str)
	
	return btn

func _add_crt_overlay() -> void:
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
		
		void fragment() {
			vec2 uv = SCREEN_UV;
			vec4 col = texture(screen_texture, uv);
			float scanline = sin(uv.y * 500.0 + TIME * 2.0) * 0.06;
			col.rgb -= vec3(scanline);
			COLOR = col;
		}
	"""
	crt_material = ShaderMaterial.new()
	crt_material.shader = shader
	crt_rect.material = crt_material

func _on_restart_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/os_defense_level.tscn")

func _on_exit_pressed() -> void:
	get_tree().quit()
