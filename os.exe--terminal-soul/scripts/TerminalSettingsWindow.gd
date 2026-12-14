extends Control

class_name TerminalSettingsWindow

signal closed

# --- ПЕРЕМЕННЫЕ СОСТОЯНИЯ ---
var music_level: float = 70.0      # Громкость музыки (0 - 100)
var sfx_level: float = 80.0        # Громкость эффектов (0 - 100)
var is_fps_enabled: bool = false   # Счетчик FPS
var is_vsync_enabled: bool = true  # Вертикальная синхронизация
var glitch_intensity_index: int = 1 # Интенсивность глитчей (0: LOW, 1: NORMAL, 2: INTENSE)

# Ссылки на элементы управления
var music_slider: HSlider
var sfx_slider: HSlider
var fps_btn: Button
var vsync_btn: Button
var glitch_btn: Button
var fullscreen_btn: Button
var back_btn: Button

var music_val_lbl: Label
var sfx_val_lbl: Label

func _init() -> void:
	# Растягиваем на весь экран поверх остальных элементов
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	# Создаем центрирующий контейнер через код
	var center_container = CenterContainer.new()
	center_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center_container)
	
	# Вертикальный контейнер для пунктов меню
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	center_container.add_child(vbox)
	
	# --- ГРОМКОСТЬ МУЗЫКИ ---
	var music_box = HBoxContainer.new()
	music_box.add_theme_constant_override("separation", 15)
	vbox.add_child(music_box)
	
	var music_lbl = Label.new()
	music_lbl.text = "  MUSIC:"
	music_lbl.custom_minimum_size = Vector2(170, 0)
	_style_label(music_lbl)
	music_box.add_child(music_lbl)
	
	music_slider = HSlider.new()
	music_slider.custom_minimum_size = Vector2(180, 20)
	music_slider.min_value = 0.0
	music_slider.max_value = 100.0
	music_slider.value = music_level
	_style_retro_slider(music_slider)
	music_box.add_child(music_slider)
	
	music_val_lbl = Label.new()
	music_val_lbl.custom_minimum_size = Vector2(50, 0)
	music_val_lbl.text = "70%"
	_style_label(music_val_lbl, Color("ff3333"))
	music_box.add_child(music_val_lbl)
	
	# --- ГРОМКОСТЬ ЗВУКОВ (SFX) ---
	var sfx_box = HBoxContainer.new()
	sfx_box.add_theme_constant_override("separation", 15)
	vbox.add_child(sfx_box)
	
	var sfx_lbl = Label.new()
	sfx_lbl.text = "  SFX:"
	sfx_lbl.custom_minimum_size = Vector2(170, 0)
	_style_label(sfx_lbl)
	sfx_box.add_child(sfx_lbl)
	
	sfx_slider = HSlider.new()
	sfx_slider.custom_minimum_size = Vector2(180, 20)
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 100.0
	sfx_slider.value = sfx_level
	_style_retro_slider(sfx_slider)
	sfx_box.add_child(sfx_slider)
	
	sfx_val_lbl = Label.new()
	sfx_val_lbl.custom_minimum_size = Vector2(50, 0)
	sfx_val_lbl.text = "80%"
	_style_label(sfx_val_lbl, Color("ff3333"))
	sfx_box.add_child(sfx_val_lbl)
	
	# --- КНОПКИ ПАРАМЕТРОВ ---
	fps_btn = Button.new()
	_style_option_button(fps_btn)
	vbox.add_child(fps_btn)
	update_fps_text()
	
	vsync_btn = Button.new()
	_style_option_button(vsync_btn)
	vbox.add_child(vsync_btn)
	update_vsync_text()
	
	glitch_btn = Button.new()
	_style_option_button(glitch_btn)
	vbox.add_child(glitch_btn)
	update_glitch_text()
	
	fullscreen_btn = Button.new()
	_style_option_button(fullscreen_btn)
	vbox.add_child(fullscreen_btn)
	update_fullscreen_text()
	
	# Отступ перед кнопкой выхода
	var spacer = Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	vbox.add_child(spacer)
	
	# КНОПКА ВОЗВРАТА
	back_btn = Button.new()
	back_btn.text = "  [ BACK TO MAIN ]"
	back_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_option_button(back_btn)
	vbox.add_child(back_btn)
	
	# Подключение сигналов через код
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fps_btn.pressed.connect(_on_click_fps)
	vsync_btn.pressed.connect(_on_click_vsync)
	glitch_btn.pressed.connect(_on_click_glitch)
	fullscreen_btn.pressed.connect(_on_click_fullscreen)
	back_btn.pressed.connect(func(): closed.emit())
	
	is_fullscreen_active = (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	update_fullscreen_text()

# --- СТИЛИЗАЦИЯ ЭЛЕМЕНТОВ ЧЕРЕЗ КОД ---

func _style_label(lbl: Label, color: Color = Color("b0b0b0")) -> void:
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", 20)

func _style_retro_slider(slider: HSlider) -> void:
	slider.focus_mode = Control.FOCUS_NONE
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.1, 0.1, 0.1, 1.0)
	bg_style.border_width_left = 1
	bg_style.border_width_top = 1
	bg_style.border_width_right = 1
	bg_style.border_width_bottom = 1
	bg_style.border_color = Color(0.4, 0.4, 0.4, 1.0)
	
	var grabber_style = StyleBoxFlat.new()
	grabber_style.bg_color = Color(1.0, 0.2, 0.2, 1.0) # Красный маркер
	
	slider.add_theme_stylebox_override("slider", bg_style)
	slider.add_theme_stylebox_override("grabber_area", grabber_style)
	slider.add_theme_stylebox_override("grabber_area_highlight", grabber_style)

func _style_option_button(btn: Button) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	var empty_style = StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(state, empty_style)
	
	btn.add_theme_color_override("font_color", Color("b0b0b0"))
	btn.add_theme_color_override("font_hover_color", Color("ff3333"))
	btn.add_theme_font_size_override("font_size", 20)
	
	btn.mouse_entered.connect(func(): 
		if not btn.text.begins_with(">"): btn.text = "> " + btn.text.strip_edges()
	)
	btn.mouse_exited.connect(func(): 
		_refresh_clean_text(btn)
	)

func _refresh_clean_text(btn: Button) -> void:
	if btn == fps_btn: update_fps_text()
	elif btn == vsync_btn: update_vsync_text()
	elif btn == glitch_btn: update_glitch_text()
	elif btn == fullscreen_btn: update_fullscreen_text()
	elif btn == back_btn: back_btn.text = "  [ BACK TO MAIN ]"

# --- ОБНОВЛЕНИЕ ТЕКСТОВ ---
func update_fps_text() -> void:
	var status = "ON" if is_fps_enabled else "OFF"
	fps_btn.text = "  FPS COUNTER: [%s]" % status

func update_vsync_text() -> void:
	var status = "ON" if is_vsync_enabled else "OFF"
	vsync_btn.text = "  VERTICAL SYNC: [%s]" % status

func update_glitch_text() -> void:
	var modes = ["LOW", "NORMAL", "INTENSE"]
	glitch_btn.text = "  ANOMALY INTENSITY: [%s]" % modes[glitch_intensity_index]

var is_fullscreen_active: bool = false
func update_fullscreen_text() -> void:
	var status = "ON" if is_fullscreen_active else "OFF"
	fullscreen_btn.text = "  FULLSCREEN: [%s]" % status

# --- ЛОГИКА ДЕЙСТВИЙ ---

func _on_music_changed(val: float) -> void:
	music_level = val
	music_val_lbl.text = "%d%%" % int(val)
	var current_scene = get_tree().current_scene
	if current_scene and current_scene.has_node("MenuMusic"):
		var p = current_scene.get_node("MenuMusic") as AudioStreamPlayer
		if p: p.volume_db = linear_to_db(val / 100.0) if val > 0 else -80.0

func _on_sfx_changed(val: float) -> void:
	sfx_level = val
	sfx_val_lbl.text = "%d%%" % int(val)
	var current_scene = get_tree().current_scene
	if current_scene and current_scene.has_node("ShutdownSound"):
		var p = current_scene.get_node("ShutdownSound") as AudioStreamPlayer
		if p: p.volume_db = linear_to_db(val / 100.0) if val > 0 else -80.0

func _on_click_fps() -> void:
	is_fps_enabled = not is_fps_enabled
	update_fps_text()
	fps_btn.text = "> " + fps_btn.text.strip_edges()
	
	# Динамическое создание и удаление счетчика FPS поверх всего интерфейса
	var fps_label = get_node_or_null("/root/FPS_Display_Label")
	if is_fps_enabled:
		if not fps_label:
			fps_label = Label.new()
			fps_label.name = "FPS_Display_Label"
			fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			fps_label.offset_left = -120
			fps_label.offset_top = 20
			fps_label.add_theme_color_override("font_color", Color(0.0, 1.0, 0.5, 0.9))
			fps_label.add_theme_font_size_override("font_size", 16)
			get_tree().root.add_child(fps_label)
			_start_fps_ticker(fps_label)
	else:
		if fps_label:
			fps_label.queue_free()

func _start_fps_ticker(lbl: Label) -> void:
	while is_instance_valid(lbl) and is_fps_enabled:
		lbl.text = "FPS: %d" % Engine.get_frames_per_second()
		await get_tree().create_timer(0.2).timeout

func _on_click_vsync() -> void:
	is_vsync_enabled = not is_vsync_enabled
	update_vsync_text()
	vsync_btn.text = "> " + vsync_btn.text.strip_edges()
	
	# Применяем VSync через правильный метод Godot 4
	if is_vsync_enabled:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

func _on_click_glitch() -> void:
	glitch_intensity_index = (glitch_intensity_index + 1) % 3
	update_glitch_text()
	glitch_btn.text = "> " + glitch_btn.text.strip_edges()

func _on_click_fullscreen() -> void:
	is_fullscreen_active = not is_fullscreen_active
	update_fullscreen_text()
	fullscreen_btn.text = "> " + fullscreen_btn.text.strip_edges()
	
	if is_fullscreen_active:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
