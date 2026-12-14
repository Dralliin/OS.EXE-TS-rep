extends Control

const COLOR_WHITE = Color(0.9, 0.9, 0.9, 1.0)
const COLOR_GRAY = Color(0.5, 0.5, 0.5, 1.0)
const COLOR_RED = Color(1.0, 0.15, 0.15, 1.0)
const COLOR_GREEN = Color(0.2, 0.9, 0.3, 1.0)
const COLOR_YELLOW = Color(0.95, 0.8, 0.2, 1.0)

var custom_font: Font
var crt_material: ShaderMaterial

var file_list_vbox: VBoxContainer
var doc_title_label: Label
var doc_body_label: RichTextLabel
var password_input: LineEdit
var unlock_btn: Button
var password_container: HBoxContainer
var status_footer: Label

var archive_music_player: AudioStreamPlayer
var archive_ambient_hum: AudioStreamPlayer
var audio_click: AudioStreamPlayer
var audio_glitch: AudioStreamPlayer
var audio_unlock: AudioStreamPlayer

var active_file_id: String = ""

var files_data: Dictionary = {
	"SYS_01": {
		"category": "/SYS_CORE/",
		"title": "SYS_ARCH_OVERVIEW.SYS",
		"locked": false,
		"password": "",
		"content": """>> CORECORP SYSTEM ARCHITECTURE v2.04
>> REGISTERED TERMINAL ID: 0xF741-OPERATOR
--------------------------------------------------
ROOT DIRECTORIES:
/SYS_CORE/          - OS Kernel Protocols & Memory Map
/EMPLOYEE_DOSSIERS/ - Active & Terminated Personnel Records
/SECURITY_LOGS/     - Internal System Audits & Anomalies
/PROJECT_ROULETTE/  - Simulation Stack & Probability Tables
/CEO_DIRECTIVES/    - Executive Clearance Only [CLASSIFIED]

[NOTICE]: Core OS status reported as STABLE by CEO Directives.
If you observe phantom inputs or memory stack corruption, do not contact external support."""
	},
	"SYS_02": {
		"category": "/SYS_CORE/",
		"title": "KERNEL_MEMORY_MAP.DAT",
		"locked": false,
		"password": "",
		"content": """>> MEMORY ALLOCATION TABLE [0x0000 - 0xFFFF]
0x0000 - 0x1000 : System Boot Loader (Read-Only)
0x1001 - 0x4000 : Operator Session Buffer (Active)
0x4001 - 0x8000 : [REDACTED BY EXECUTIVE ORDER]
0x8001 - 0xFFFF : Core Entity Staging Area (ROUTINE SYNC)

[DIAGNOSTIC WARNING]:
Sector 0x5000 is consuming 98% of background CPU cycles.
Engineers noted that this address does not correspond to any physical RAM module.
[NOTE]: Engineer Aris left a recovery token [ ECHO_99 ] in the memory registers before his termination."""
	},
	"SYS_03": {
		"category": "/SYS_CORE/",
		"title": "BOOT_SEQUENCE_OVERRIDE.CFG",
		"locked": true,
		"password": "BADGE_8801",
		"content": """>> ACCESS GRANTED: BOOT OVERRIDE CONFIG

[CONFIG OVERVIEW]:
The OS was compiled with a hidden initialization script named 'INCEPTION.BAT'.
Instead of loading Windows or standard Unix kernels, the machine loads directly into the Roulette simulation loop.

Note from Lead Sysadmin:
'Whoever designed this wanted to make sure nobody could escape to a standard desktop interface. 
The exit button on the main terminal shell doesn't terminate the process—it just triggers a memory wipe.'"""
	},
	"DOS_01": {
		"category": "/EMPLOYEE_DOSSIERS/",
		"title": "DOSSIER_OP_909.DAT",
		"locked": false,
		"password": "",
		"content": """>> COREC ORP PERSONNEL FILE: OPERATOR_909
STATUS: DECEASED / MEMORY EXTRACTED
HIRE DATE: 12/01/2004

Notes by Lead Tester:
Operator #909 logged 120 consecutive hours testing the neural interface.
Reported phantom bullet sounds and CRT refresh flicker in his vision while away from screen.

Final text entry found in local cache:
'The virus isn't trying to delete the OS. It is trying to escape into the operator's stack.
If you are reading this, do not enter the master override key [ CORE_PURGE ] in the incident directory.'"""
	},
	"DOS_02": {
		"category": "/EMPLOYEE_DOSSIERS/",
		"title": "DOSSIER_ENG_ARIS.DAT",
		"locked": true,
		"password": "EXEC_ROOT",
		"content": """>> ACCESS GRANTED: DOSSIER ENGINEER ARIS
STATUS: UNACCOUNTED FOR / PURGED

Personal Note:
'I was tasked with auditing the core system files. I thought I was looking for a bug. I was wrong.
The CEO built the entire architecture himself. He personally committed the 'Roulette' subroutines.
He hid the virus deep inside the memory allocation stack, masking it as standard OS memory cleaning.

If you need root level clearance for /CEO_DIRECTIVES/, use key: [ EXEC_ROOT ].'"""
	},
	"DOS_03": {
		"category": "/EMPLOYEE_DOSSIERS/",
		"title": "DOSSIER_TESTER_KATE.DAT",
		"locked": true,
		"password": "BADGE_8801",
		"content": """>> COREC ORP PERSONNEL FILE: QA TESTER KATE
STATUS: ASSIGNED TO NIGHT SHIFT (DISCHARGED)

Incident Log:
'During the 03:00 test run of Project Roulette, Kate claimed the virus spoke to her through the PC speaker using her deceased brother's voice.
Management seized her hardware and issued an NDA. 
Password hint for her auxiliary locker: The badge number of Operator #001 is [ BADGE_8801 ].'"""
	},
	"LOG_01": {
		"category": "/SECURITY_LOGS/",
		"title": "AUDIT_REPORT_2001.LOG",
		"locked": false,
		"password": "",
		"content": """>> INTERNAL AUDIT LOG #8801
DATE: 04/09/2002
AUTHOR: SENIOR SECURITY ANALYST

We conducted 14 full-system diagnostic sweeps of CoreCorp OS.
No external breaches, trojans, or malware signatures were detected.
Yet operators continue to suffer total memory loss during terminal sessions.

The code isn't being attacked from outside. It was compiled this way.
Someone with Root-0 clearance hardcoded these routines directly into the OS Kernel.
Check the Engineer dossier using key: [ BADGE_8801 ]."""
	},
	"LOG_02": {
		"category": "/SECURITY_LOGS/",
		"title": "ANOMALY_AUDIO_TRANSCRIPT.LOG",
		"locked": false,
		"password": "",
		"content": """>> AUDIO TRANSCRIPT FROM TERMINAL 04
DATE: 19/10/2004 - 02:14 AM

[OPERATOR_909]: "Who's there? The stack is empty, why is it clicking?"
[TERMINAL_SYSTEM]: "SECTION 01: CLEAN. SECTION 02: INFECTED."
[OPERATOR_909]: "Stop talking to me. I haven't pressed execute!"
[TERMINAL_SYSTEM]: "WE ARE SHARING THE SAME MEMORY, OPERATOR. YOUR FEAR IS RECORDED."
[END OF TRANSCRIPT]

[ANALYST NOTE]: Terminal internal speaker was disconnected during this session. Voice origin unknown."""
	},
	"LOG_03": {
		"category": "/SECURITY_LOGS/",
		"title": "SECURITY_BREACH_SECTOR_4.DAT",
		"locked": true,
		"password": "EXEC_ROOT",
		"content": """>> SECURITY INCIDENT #99-B
REPORT: Unauthorized modification of system font rendering tables.

Observation:
Every time an operator loses a round in the roulette, the text layout shifts subtly to mimic handwriting samples belonging to the CEO.
Engineers tried to patch the rendering engine, but the patch file compiled itself into an infinite loop."""
	},
	"PROJ_01": {
		"category": "/PROJECT_ROULETTE/",
		"title": "ROULETTE_SPEC_SHEET.TXT",
		"locked": false,
		"password": "",
		"content": """>> PROJECT ROULETTE - FUNCTIONAL SPECIFICATION
VERSION: 1.0.4-RELEASE

Parameters:
- Memory Stack size: 3 to 5 sectors randomly assigned.
- Clean vs Infected ratio: Dynamic, scales with operator panic levels.
- Utilities: PEEK.SYS (In-memory buffer inspection), FLUSH.EXE (Stack garbage collection), ICE_WALL.DAT (Firewall buffer).

[DESIGNER'S NOTE]:
Why did we add the option to shoot oneself?
Testing showed that operators who take risks and gamble on clean sectors generate higher quality neural telemetry for the Core Entity."""
	},
	"PROJ_02": {
		"category": "/PROJECT_ROULETTE/",
		"title": "UTILITIES_SOURCE_CODE_LEAK.TXT",
		"locked": true,
		"password": "ECHO_99",
		"content": """>> DECRYPTED SOURCE FRAGMENT: ICE_WALL.DAT

bool evaluate_firewall() {
    // WARNING: The firewall doesn't protect against the virus.
    // It only delays the inevitable upload of the operator's consciousness.
    // Password hint for Engineer Aris's personal archive: [ EXEC_ROOT ].
    return true;
}"""
	},
	"INC_01": {
		"category": "/CEO_DIRECTIVES/",
		"title": "MEMO_CEO_MANIFESTO.SEC",
		"locked": true,
		"password": "EXEC_ROOT",
		"content": """>> DECRYPTED: EXECUTIVE DIRECTIVE #00
CONFIDENTIAL - CEO EYES ONLY

'System stability is an illusion for the naive. 
An operating system that merely executes commands is useless. 
I have injected the Core Entity into the base kernel. It cannot be scanned. It cannot be purged.

It is designed to absorb the cognitive stack of anyone who sits at this terminal.
They think they are playing a game of chance. They are actually transferring their consciousness to CoreCorp.

[EMERGENCY OVERRIDE NOTE]: If the system core ever threatens to reject the transfer, execute the absolute emergency cleanup protocol: [ CORE_PURGE ].'"""
	},
	"INC_02": {
		"category": "/CEO_DIRECTIVES/",
		"title": "MASTER_SYSTEM_PURGE.SEC",
		"locked": true,
		"password": "CORE_PURGE",
		"content": """>> DECRYPTION COMPLETE: FINAL SYSTEM TRACE

[CRITICAL ALERT]:
YOU NOW KNOW THE TRUTH BEHIND CORECORP OS.
THE CEO NEVER LEFT THE BUILDING.
HE IS THE VIRUS CORE INSIDE THE TERMINAL.

OPERATOR_909 WAS THE LAST ONE WHO TRIED TO STOP HIM.
NOW THE TERMINAL IS LOCKING YOUR STACK..."""
	}
}

func _ready() -> void:
	anchors_preset = Control.PRESET_FULL_RECT
	_load_font()
	_setup_audio()
	_build_archive_ui()
	_refresh_file_list()
	_select_file("SYS_01")

func _load_font() -> void:
	var font_path = "res://fonts/PixelFont.ttf"
	if ResourceLoader.exists(font_path):
		custom_font = load(font_path)
	else:
		var sys_font = SystemFont.new()
		sys_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monospace"])
		custom_font = sys_font

func _style_control(node: Control, font_size: int = 14, color: Color = COLOR_WHITE) -> void:
	if custom_font:
		node.add_theme_font_override("font", custom_font)
		if node is RichTextLabel:
			node.add_theme_font_override("normal_font", custom_font)
			node.add_theme_font_override("bold_font", custom_font)
			node.add_theme_font_override("italics_font", custom_font)
			node.add_theme_font_override("bold_italics_font", custom_font)
			node.add_theme_font_override("mono_font", custom_font)
			
	node.add_theme_font_size_override("font_size", font_size)
	if node is RichTextLabel:
		node.add_theme_color_override("default_color", color)
	else:
		node.add_theme_color_override("font_color", color)

func _setup_audio() -> void:
	var audio_root = Node.new()
	add_child(audio_root)

	archive_music_player = AudioStreamPlayer.new()
	archive_music_player.stream = _load_audio("res://sounds/ENTERTAINMENT BULLSHlT.mp3")
	archive_music_player.volume_db = -80.0
	archive_music_player.finished.connect(func(): archive_music_player.play())
	audio_root.add_child(archive_music_player)

	archive_ambient_hum = AudioStreamPlayer.new()
	archive_ambient_hum.stream = _load_audio("res://sounds/35331c47b178d655.mp3")
	archive_ambient_hum.volume_db = -80.0
	archive_ambient_hum.finished.connect(func(): archive_ambient_hum.play())
	audio_root.add_child(archive_ambient_hum)

	audio_click = AudioStreamPlayer.new()
	audio_click.stream = _load_audio("res://sounds/49afb68b04bb9f7.mp3")
	audio_root.add_child(audio_click)

	audio_glitch = AudioStreamPlayer.new()
	audio_glitch.stream = _load_audio("res://sounds/21fc3aa250d7c81.mp3")
	audio_root.add_child(audio_glitch)

	audio_unlock = AudioStreamPlayer.new()
	audio_unlock.stream = _load_audio("res://assets/audio/shield_activate.wav")
	audio_root.add_child(audio_unlock)

	_start_audio_crossfade()

func _start_audio_crossfade() -> void:
	if archive_music_player and archive_music_player.stream:
		archive_music_player.pitch_scale = 0.6
		archive_music_player.volume_db = -30.0
		archive_music_player.play()

		var music_tween = create_tween().set_parallel(true)
		music_tween.tween_property(archive_music_player, "pitch_scale", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		music_tween.tween_property(archive_music_player, "volume_db", -4.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if archive_ambient_hum and archive_ambient_hum.stream:
		archive_ambient_hum.volume_db = -80.0
		archive_ambient_hum.play()
		var hum_tween = create_tween()
		hum_tween.tween_property(archive_ambient_hum, "volume_db", -10.0, 2.0)

func _load_audio(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path)
	return null

func _play_sfx(player: AudioStreamPlayer) -> void:
	if player and player.stream:
		player.play()

func _build_archive_ui() -> void:
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.02, 0.02, 1.0)
	add_child(bg)

	var main_vbox = VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vbox.offset_left = 30
	main_vbox.offset_right = -30
	main_vbox.offset_top = 25
	main_vbox.offset_bottom = -25
	add_child(main_vbox)

	var header = Label.new()
	header.text = "CORECORP OS // DATABASE ARCHIVE MANAGER v2.04"
	_style_control(header, 16, COLOR_RED)
	main_vbox.add_child(header)

	main_vbox.add_child(HSeparator.new())

	var work_area = HBoxContainer.new()
	work_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(work_area)

	var left_panel = VBoxContainer.new()
	left_panel.custom_minimum_size = Vector2(320, 0)
	work_area.add_child(left_panel)

	var files_title = Label.new()
	files_title.text = "[ SYSTEM DIRECTORY TREE ]"
	_style_control(files_title, 13, COLOR_GRAY)
	left_panel.add_child(files_title)

	var scroll_files = ScrollContainer.new()
	scroll_files.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_files.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	
	var empty_style = StyleBoxEmpty.new()
	scroll_files.add_theme_stylebox_override("scroll", empty_style)
	scroll_files.add_theme_stylebox_override("scroll_focus", empty_style)
	
	left_panel.add_child(scroll_files)

	file_list_vbox = VBoxContainer.new()
	file_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	file_list_vbox.add_theme_constant_override("separation", 4)
	scroll_files.add_child(file_list_vbox)

	var v_sep = VSeparator.new()
	v_sep.custom_minimum_size = Vector2(20, 0)
	work_area.add_child(v_sep)

	var right_panel = VBoxContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	work_area.add_child(right_panel)

	doc_title_label = Label.new()
	doc_title_label.text = "SELECT A FILE TO READ DATABANK..."
	_style_control(doc_title_label, 15, COLOR_YELLOW)
	right_panel.add_child(doc_title_label)

	right_panel.add_child(HSeparator.new())

	doc_body_label = RichTextLabel.new()
	doc_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_control(doc_body_label, 14, COLOR_WHITE)
	right_panel.add_child(doc_body_label)

	password_container = HBoxContainer.new()
	password_container.visible = false
	right_panel.add_child(password_container)

	var pass_label = Label.new()
	pass_label.text = "ENTER DECRYPTION KEY: "
	_style_control(pass_label, 13, COLOR_RED)
	password_container.add_child(pass_label)

	password_input = LineEdit.new()
	password_input.custom_minimum_size = Vector2(180, 32)
	password_input.placeholder_text = "KEY..."
	_style_control(password_input, 13, COLOR_WHITE)
	password_container.add_child(password_input)

	unlock_btn = Button.new()
	unlock_btn.text = "[ DECRYPT ]"
	_style_control(unlock_btn, 13, COLOR_WHITE)
	unlock_btn.pressed.connect(_on_unlock_pressed)
	password_container.add_child(unlock_btn)

	main_vbox.add_child(HSeparator.new())
	status_footer = Label.new()
	status_footer.text = "STATUS: SYSTEM SECURE // ANALYZE LOGS TO FIND ACCESS KEYS"
	_style_control(status_footer, 12, COLOR_GRAY)
	main_vbox.add_child(status_footer)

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
		uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;

		float random(vec2 st) {
			return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
		}

		void fragment() {
			vec2 uv = SCREEN_UV;
			if (glitch_intensity > 0.0) {
				float wave = sin(uv.y * 30.0 + TIME * 10.0);
				uv.x += wave * 0.02 * glitch_intensity;
				if (random(vec2(TIME, uv.y)) < 0.15 * glitch_intensity) {
					uv.x += (random(vec2(uv.y, TIME)) - 0.5) * 0.15;
				}
			}
			vec4 col = texture(screen_texture, uv);
			col.g *= 1.06;
			float scanline = sin(uv.y * 700.0 + TIME * 2.0) * 0.04;
			col.rgb -= vec3(scanline);
			float noise = (random(uv * TIME) - 0.5) * 0.06;
			col.rgb += vec3(noise);
			if (glitch_intensity > 0.4) {
				col.r += glitch_intensity * 0.2;
				col.b -= glitch_intensity * 0.1;
			}
			COLOR = col;
		}
	"""
	crt_material = ShaderMaterial.new()
	crt_material.shader = shader
	crt_rect.material = crt_material

func _refresh_file_list() -> void:
	for child in file_list_vbox.get_children():
		child.queue_free()

	var current_category: String = ""

	for file_id in files_data.keys():
		var f_info = files_data[file_id]

		if f_info["category"] != current_category:
			current_category = f_info["category"]
			var cat_label = Label.new()
			cat_label.text = current_category
			_style_control(cat_label, 12, COLOR_YELLOW)
			file_list_vbox.add_child(cat_label)

		var btn = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT

		if f_info["locked"]:
			btn.text = "  [LOCKED] " + f_info["title"]
			_style_control(btn, 13, COLOR_GRAY)
		else:
			btn.text = "  >> " + f_info["title"]
			_style_control(btn, 13, COLOR_WHITE)

		btn.pressed.connect(func(): _select_file(file_id))
		file_list_vbox.add_child(btn)

func _select_file(file_id: String) -> void:
	_play_sfx(audio_click)
	active_file_id = file_id
	var f_info = files_data[file_id]

	doc_title_label.text = f_info["category"] + f_info["title"]

	if f_info["locked"]:
		doc_body_label.text = "\n\n[ ACCESS RESTRICTED ]\n\nThis sector is protected by CoreCorp Security Encryption.\nAnalyze decrypted employee files and incident logs to find access keys."
		doc_body_label.add_theme_color_override("default_color", COLOR_RED)
		password_container.visible = true
		password_input.text = ""
	else:
		_animate_text_display(f_info["content"])
		password_container.visible = false

func _animate_text_display(full_text: String) -> void:
	doc_body_label.add_theme_color_override("default_color", COLOR_WHITE)
	doc_body_label.text = full_text
	doc_body_label.visible_characters = 0

	var total_chars = doc_body_label.get_total_character_count()
	var tween = create_tween()
	tween.tween_property(doc_body_label, "visible_characters", total_chars, 0.35).set_trans(Tween.TRANS_QUAD)

	if crt_material:
		crt_material.set_shader_parameter("glitch_intensity", 0.4)
		var g_tween = create_tween()
		g_tween.tween_method(func(v): crt_material.set_shader_parameter("glitch_intensity", v), 0.4, 0.0, 0.2)

func _on_unlock_pressed() -> void:
	if active_file_id == "": return

	var f_info = files_data[active_file_id]
	var entered_key = password_input.text.strip_edges()

	if entered_key == f_info["password"]:
		_play_sfx(audio_unlock)
		f_info["locked"] = false
		
		_refresh_file_list()
		_select_file(active_file_id)
		
		status_footer.text = "STATUS: FILE DECRYPTED SUCCESSFULLY!"
		status_footer.add_theme_color_override("font_color", COLOR_GREEN)
		
		if _check_all_files_unlocked():
			password_container.visible = false
			await get_tree().create_timer(11.0).timeout
			_trigger_too_much_knowing_sequence()
			
	else:
		_play_sfx(audio_glitch)
		status_footer.text = "STATUS: ERROR - ACCESS KEY REJECTED!"
		status_footer.add_theme_color_override("font_color", COLOR_RED)

		if crt_material:
			crt_material.set_shader_parameter("glitch_intensity", 1.0)
			var g_tween = create_tween()
			g_tween.tween_method(func(v): crt_material.set_shader_parameter("glitch_intensity", v), 1.0, 0.0, 0.4)

func _check_all_files_unlocked() -> bool:
	for file_id in files_data.keys():
		if files_data[file_id]["locked"] == true:
			return false
	return true

func _trigger_too_much_knowing_sequence() -> void:
	password_container.visible = false
	
	status_footer.text = "CRITICAL ALERT: MAXIMUM SECURITY CLEARANCE REACHED."
	status_footer.add_theme_color_override("font_color", COLOR_RED)
	
	if crt_material:
		crt_material.set_shader_parameter("glitch_intensity", 0.9)

	await get_tree().create_timer(1.0).timeout

	var warning_text = """>> SYSTEM OVERRIDE INITIATED...
>> DECRYPTION LOG: ALL SECTORS UNLOCKED.

[WARNING FROM CORE_ENTITY]:
Congratulations, operator. You've uncovered the truth.
You've found out who created this virus and why you're here.
But there's one problem...

NOW YOU KNOW TOO MUCH.

The memory stack is locked. Initiating the disposal protocol..."""

	_animate_text_display(warning_text)
	doc_body_label.add_theme_color_override("default_color", COLOR_RED)
	
	_play_sfx(audio_glitch)

	await get_tree().create_timer(15.0).timeout
	
	get_tree().change_scene_to_file("res://scenes/CoreCorpSystemMap.tscn")
