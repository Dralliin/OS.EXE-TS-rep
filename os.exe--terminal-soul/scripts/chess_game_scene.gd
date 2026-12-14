extends Control

@onready var chess_grid = $ChessGrid
@onready var health_bar = $HealthBar
@onready var turn_timer = $TurnTimer
@onready var player_timer_label = $PlayerTimerLabel
@onready var virus_timer_label = $VirusTimerLabel
@onready var glitch_overlay = $GlitchColorRect
@onready var win_popup = $WinPopupContainer
@onready var win_title_label = $WinPopupContainer/VBox/TitleLabel
@onready var win_sub_label = $WinPopupContainer/VBox/SubLabel
@onready var win_continue_button = $WinPopupContainer/VBox/ContinueButton

@onready var death_flash_rect = $DeathFlashColorRect

var player_time_left = 300
var virus_time_left = 300

var board_state = []
var board_buttons = []

var check_warning_panel: PanelContainer
var check_warning_label: Label
var check_alert_sound = preload("res://sounds/hero.mp3")
var check_audio_player: AudioStreamPlayer
var check_warning_tween: Tween = null

var white_king_moved: bool = false
var white_rook_left_moved: bool = false
var white_rook_right_moved: bool = false

var black_king_moved: bool = false
var black_rook_left_moved: bool = false
var black_rook_right_moved: bool = false

var custom_font = preload("res://fonts/ShareTechMono-Regular.ttf")

var piece_values = {
	1: 10,   
	2: 30,   
	3: 30,   
	4: 50,   
	5: 90,   
	6: 900,  
	
	-1: 10,  -2: 30, -3: 30, -4: 50, -5: 90, -6: 900
}

var piece_textures = {
	0: null,
	1: preload("res://icons/chess/w_pawn.png"),
	2: preload("res://icons/chess/w_knight.png"),
	3: preload("res://icons/chess/w_bishop.png"),
	4: preload("res://icons/chess/w_rook.png"),
	5: preload("res://icons/chess/w_queen.png"),
	6: preload("res://icons/chess/w_king.png"),
	
	-1: preload("res://icons/chess/b_pawn.png"),
	-2: preload("res://icons/chess/b_knight.png"),
	-3: preload("res://icons/chess/b_bishop.png"),
	-4: preload("res://icons/chess/b_rook.png"),
	-5: preload("res://icons/chess/b_queen.png"),
	-6: preload("res://icons/chess/b_king.png")
}

var backup_symbols = {
	0: "",
	1: "♙", 2: "♘", 3: "♗", 4: "♖", 5: "♕", 6: "♔",
	-1: "♟", -2: "♞", -3: "♝", -4: "♜", -5: "♛", -6: "♚"
}

var is_player_turn: bool = true
var is_piece_selected: bool = false
var selected_row: int = -1
var selected_col: int = -1

var last_virus_from: Vector2i = Vector2i(-1, -1)
var last_virus_to: Vector2i = Vector2i(-1, -1)

var move_sound = preload("res://sounds/chess-com-check-sound.mp3")
var audio_player: AudioStreamPlayer

var glitch_sound = preload("res://sounds/b1432bcef1b0835.mp3")
var glitch_audio_player: AudioStreamPlayer

var current_base_glitch: float = 0.0
var is_game_over: bool = false

func _ready():
	randomize()
	
	if win_popup:
		win_popup.visible = false
		
	if death_flash_rect:
		death_flash_rect.visible = false
		
	if win_continue_button:
		win_continue_button.pressed.connect(_on_win_continue_pressed)

	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	if move_sound:
		audio_player.stream = move_sound
		
	glitch_audio_player = AudioStreamPlayer.new()
	add_child(glitch_audio_player)
	if glitch_sound:
		glitch_audio_player.stream = glitch_sound

	check_audio_player = AudioStreamPlayer.new()
	add_child(check_audio_player)
	if check_alert_sound:
		check_audio_player.stream = check_alert_sound

	_init_board_state()
	_create_ui_grid()
	_style_chess_ui()
	_style_win_popup()
	_setup_check_warning_hud()
	_update_timer_labels()
	
	if turn_timer:
		turn_timer.wait_time = 1.0
		turn_timer.autostart = true
		if not turn_timer.timeout.is_connected(_on_turn_timer_timeout):
			turn_timer.timeout.connect(_on_turn_timer_timeout)
		turn_timer.start()

	print("ПАРТИЯ НАЧАТА: Система против Вируса.")

func _style_chess_ui():
	if health_bar:
		health_bar.custom_minimum_size = Vector2(220, 24)
		
		var bg_sb = StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.05, 0.05, 0.08, 0.9)
		bg_sb.border_color = Color(0.2, 0.8, 0.3, 0.6)
		bg_sb.set_border_width_all(1)
		bg_sb.set_corner_radius_all(3)
		health_bar.add_theme_stylebox_override("background", bg_sb)
		
		var fill_sb = StyleBoxFlat.new()
		fill_sb.bg_color = Color(0.0, 0.9, 0.35, 0.9)
		fill_sb.set_corner_radius_all(2)
		health_bar.add_theme_stylebox_override("fill", fill_sb)

	if player_timer_label:
		if custom_font:
			player_timer_label.add_theme_font_override("font", custom_font)
		player_timer_label.add_theme_font_size_override("font_size", 18)
		player_timer_label.add_theme_color_override("font_color", Color(0.0, 1.0, 0.4))

	if virus_timer_label:
		if custom_font:
			virus_timer_label.add_theme_font_override("font", custom_font)
		virus_timer_label.add_theme_font_size_override("font_size", 18)
		virus_timer_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))

func _style_win_popup():
	if not win_popup: return
	
	win_popup.set_anchors_preset(Control.PRESET_CENTER)
	win_popup.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win_popup.grow_vertical = Control.GROW_DIRECTION_BOTH
	win_popup.custom_minimum_size = Vector2(460, 220)
	
	var panel_sb = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.04, 0.08, 0.05, 0.95)
	panel_sb.border_color = Color(0.0, 0.9, 0.35, 1.0)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(4)
	panel_sb.content_margin_left = 24
	panel_sb.content_margin_right = 24
	panel_sb.content_margin_top = 20
	panel_sb.content_margin_bottom = 20
	
	if win_popup is PanelContainer:
		win_popup.add_theme_stylebox_override("panel", panel_sb)
	
	if win_title_label:
		if custom_font:
			win_title_label.add_theme_font_override("font", custom_font)
		win_title_label.add_theme_font_size_override("font_size", 20)
		win_title_label.add_theme_color_override("font_color", Color(0.0, 1.0, 0.4, 1.0))
		win_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		
	if win_sub_label:
		if custom_font:
			win_sub_label.add_theme_font_override("font", custom_font)
		win_sub_label.add_theme_font_size_override("font_size", 14)
		win_sub_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 1.0))
		win_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _setup_check_warning_hud():
	check_warning_panel = PanelContainer.new()
	
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.04, 0.04, 0.95)
	sb.border_color = Color(1.0, 0.2, 0.2, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	check_warning_panel.add_theme_stylebox_override("panel", sb)
	
	check_warning_label = Label.new()
	check_warning_label.text = ">> SYSTEM ALERT: KING UNDER ATTACK [CHECK] <<"
	check_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	if custom_font:
		check_warning_label.add_theme_font_override("font", custom_font)
	check_warning_label.add_theme_font_size_override("font_size", 14)
	check_warning_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2, 1.0))
	
	check_warning_panel.add_child(check_warning_label)
	
	add_child(check_warning_panel)
	check_warning_panel.visible = false
	check_warning_panel.z_index = 300

func _show_check_warning(is_shown: bool):
	if not check_warning_panel: return
	check_warning_panel.visible = is_shown
	
	if check_warning_tween and check_warning_tween.is_valid():
		check_warning_tween.kill()
	
	if is_shown:
		_play_check_sound()
		
		if chess_grid:
			var grid_pos = chess_grid.global_position
			var grid_size = chess_grid.size
			check_warning_panel.global_position = Vector2(
				grid_pos.x + (grid_size.x - check_warning_panel.size.x) / 2,
				grid_pos.y - 45
			)
		
		check_warning_tween = create_tween().set_loops()
		check_warning_tween.tween_property(check_warning_panel, "modulate:a", 0.3, 0.25)
		check_warning_tween.tween_property(check_warning_panel, "modulate:a", 1.0, 0.25)
	else:
		check_warning_panel.modulate.a = 1.0

func _trigger_player_victory(reason: String = "Уровень девиации 1 повержен!"):
	if is_game_over: return
	is_game_over = true
	_show_check_warning(false)
	
	if turn_timer:
		turn_timer.stop()
		
	if win_popup:
		win_title_label.text = ">> SYSTEM: VICTORY <<"
		win_sub_label.text = reason + "\n\nInitializing transition protocol..."
		
		win_popup.visible = true
		win_popup.modulate.a = 0.0
		win_popup.scale = Vector2(0.85, 0.85)
		win_popup.pivot_offset = win_popup.size / 2
		
		var tween = create_tween().set_parallel(true)
		tween.tween_property(win_popup, "modulate:a", 1.0, 0.4).set_ease(Tween.EASE_OUT)
		tween.tween_property(win_popup, "scale", Vector2(1.0, 1.0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await safe_sleep(2.5)
	get_tree().change_scene_to_file("res://scenes/level_transition.tscn")

func _on_win_continue_pressed():
	if win_popup:
		win_popup.visible = false
	_start_post_chess_dialogue()

func _start_post_chess_dialogue():
	get_tree().change_scene_to_file("res://scenes/level_transition.tscn")

func _trigger_player_defeat(reason: String = "Вирус перехватил контроль!"):
	if is_game_over: return
	is_game_over = true
	_show_check_warning(false)
	
	print("ПОРАЖЕНИЕ: " + reason)
	
	if turn_timer:
		turn_timer.stop()
		
	if death_flash_rect and death_flash_rect.material:
		death_flash_rect.visible = true
		var mat = death_flash_rect.material as ShaderMaterial
		
		var tween = create_tween()
		tween.tween_property(mat, "shader_parameter/flash_progress", 1.0, 0.45)\
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			
		await tween.finished
		
	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file("res://scenes/defeat_scene.tscn")

func _init_board_state():
	board_state = [
		[-4, -2, -3, -5, -6, -3, -2, -4],
		[-1, -1, -1, -1, -1, -1, -1, -1],
		[ 0,  0,  0,  0,  0,  0,  0,  0],
		[ 0,  0,  0,  0,  0,  0,  0,  0],
		[ 0,  0,  0,  0,  0,  0,  0,  0],
		[ 0,  0,  0,  0,  0,  0,  0,  0],
		[ 1,  1,  1,  1,  1,  1,  1,  1],
		[ 4,  2,  3,  5,  6,  3,  2,  4]
	]

func _create_ui_grid():
	if chess_grid is GridContainer:
		chess_grid.columns = 8
		
	for child in chess_grid.get_children():
		child.queue_free()
		
	board_buttons.clear()
	
	for r in range(8):
		var row_buttons = []
		for c in range(8):
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(64, 64)
			btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			
			btn.focus_mode = Control.FOCUS_NONE
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			
			_apply_cell_style(btn, r, c, false)
			
			var piece = board_state[r][c]
			_update_cell_ui_init(btn, piece)
			
			btn.pressed.connect(func(): _on_cell_pressed(r, c))
			chess_grid.add_child(btn)
			row_buttons.append(btn)
		board_buttons.append(row_buttons)

func _update_cell_ui_init(btn: Button, piece: int):
	if piece_textures.get(piece) != null:
		btn.icon = piece_textures[piece]
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.text = ""
	else:
		btn.icon = null
		btn.text = backup_symbols[piece]
		if piece > 0:
			btn.add_theme_color_override("font_color", Color(0.0, 1.0, 0.3))
		elif piece < 0:
			btn.add_theme_color_override("font_color", Color(1.0, 0.1, 0.1))

func _update_cell_ui(r: int, c: int, piece: int):
	_update_cell_ui_init(board_buttons[r][c], piece)

func _apply_cell_style(btn: Button, r: int, c: int, is_highlighted: bool):
	var sb = StyleBoxFlat.new()
	if is_highlighted:
		sb.bg_color = Color(0.0, 0.4, 0.15, 0.8)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.0, 1.0, 0.3)
	elif Vector2i(r, c) == last_virus_from or Vector2i(r, c) == last_virus_to:
		sb.bg_color = Color(0.4, 0.0, 0.0, 0.6)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(1.0, 0.2, 0.2)
	else:
		if (r + c) % 2 == 0:
			sb.bg_color = Color(0.05, 0.05, 0.05)
		else:
			sb.bg_color = Color(0.12, 0.12, 0.12)
			
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)

func _on_cell_pressed(r: int, c: int):
	if is_game_over or not is_player_turn:
		return
		
	var piece = board_state[r][c]
	
	if not is_piece_selected:
		if piece > 0:
			is_piece_selected = true
			selected_row = r
			selected_col = c
			_highlight_legal_moves(r, c)
	else:
		if r == selected_row and c == selected_col:
			is_piece_selected = false
			_clear_board_highlights()
			return
			
		if is_move_valid(selected_row, selected_col, r, c):
			var moving_piece = board_state[selected_row][selected_col]
			var victim_piece = board_state[r][c]
			
			_clear_board_highlights()
			
			if moving_piece == 6 and selected_row == 7 and selected_col == 4:
				if c == 6 and not white_king_moved and not white_rook_right_moved:
					if board_state[7][5] == 0 and board_state[7][6] == 0:
						board_state[7][7] = 0
						board_state[7][5] = 4
						board_buttons[7][7].icon = null
						board_buttons[7][7].text = ""
						_update_cell_ui(7, 5, 4)
				elif c == 2 and not white_king_moved and not white_rook_left_moved:
					if board_state[7][1] == 0 and board_state[7][2] == 0 and board_state[7][3] == 0:
						board_state[7][0] = 0
						board_state[7][3] = 4
						board_buttons[7][0].icon = null
						board_buttons[7][0].text = ""
						_update_cell_ui(7, 3, 4)

			if moving_piece == 6: white_king_moved = true
			if moving_piece == 4:
				if selected_row == 7 and selected_col == 0: white_rook_left_moved = true
				if selected_row == 7 and selected_col == 7: white_rook_right_moved = true

			board_state[selected_row][selected_col] = 0
			board_state[r][c] = moving_piece
			
			if moving_piece == 1 and r == 0:
				board_state[r][c] = 5
				moving_piece = 5
				
			is_piece_selected = false
			
			if not is_king_in_check(true):
				_show_check_warning(false)
			
			_animate_piece_move(selected_row, selected_col, r, c, moving_piece, func():
				_play_move_sound()
				
				if victim_piece == -6:
					_trigger_player_victory("Король Вируса уничтожен!")
					return
					
				if not _has_legal_moves(false):
					if is_king_in_check(false):
						_trigger_player_victory("THE VIRUS HAS BEEN DEFEATED!")
					else:
						_trigger_player_victory("Stalemate!")
					return
					
				_end_player_turn()
			)
		else:
			if piece > 0:
				_clear_board_highlights()
				selected_row = r
				selected_col = c
				_highlight_legal_moves(r, c)

func _highlight_legal_moves(fr: int, fc: int):
	for r in range(8):
		for c in range(8):
			if is_move_valid(fr, fc, r, c):
				_apply_cell_style(board_buttons[r][c], r, c, true)

func _clear_board_highlights():
	for r in range(8):
		for c in range(8):
			_apply_cell_style(board_buttons[r][c], r, c, false)

func _animate_piece_move(from_r: int, from_c: int, to_r: int, to_c: int, piece: int, on_complete: Callable = Callable()):
	var start_btn = board_buttons[from_r][from_c]
	var target_btn = board_buttons[to_r][to_c]
	
	_update_cell_ui(to_r, to_c, 0)
	
	var moving_sprite = Control.new()
	moving_sprite.custom_minimum_size = start_btn.size
	moving_sprite.size = start_btn.size
	moving_sprite.z_index = 200
	
	if piece_textures.get(piece) != null:
		var tex_rect = TextureRect.new()
		tex_rect.texture = piece_textures[piece]
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		moving_sprite.add_child(tex_rect)
	else:
		var lbl = Label.new()
		lbl.text = backup_symbols[piece]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if piece > 0:
			lbl.add_theme_color_override("font_color", Color(0.0, 1.0, 0.3))
		else:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.1, 0.1))
		moving_sprite.add_child(lbl)
		
	add_child(moving_sprite)
	
	moving_sprite.global_position = start_btn.global_position
	var target_pos = target_btn.global_position
	
	start_btn.icon = null
	start_btn.text = ""

	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(moving_sprite, "global_position", target_pos, 0.3)
	
	await tween.finished
	
	moving_sprite.queue_free()
	_update_cell_ui(to_r, to_c, piece)
	
	if on_complete.is_valid():
		on_complete.call()

func _end_player_turn():
	is_player_turn = false
	if virus_timer_label:
		virus_timer_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
		
	var think_time = randf_range(2.0, 4.5)
	await safe_sleep(think_time)
	
	if virus_timer_label:
		virus_timer_label.remove_theme_color_override("font_color")
		
	_make_virus_ai_move()

func safe_sleep(duration: float) -> void:
	var elapsed = 0.0
	while elapsed < duration:
		if not is_inside_tree(): return
		while get_tree().paused:
			await get_tree().process_frame
		elapsed += get_process_delta_time()
		await get_tree().process_frame

func _make_virus_ai_move():
	if is_game_over: return
	
	var valid_moves = []
	for fr in range(8):
		for fc in range(8):
			if board_state[fr][fc] < 0:
				for target_r in range(8):
					for target_c in range(8):
						if is_move_valid(fr, fc, target_r, target_c):
							var score = _evaluate_move(fr, fc, target_r, target_c)
							valid_moves.append({
								"from_r": fr, "from_c": fc,
								"to_r": target_r, "to_c": target_c,
								"score": score
							})

	if valid_moves.size() == 0:
		_trigger_player_victory("У Вируса нет легальных ходов.")
		return

	var max_score = -99999
	for move in valid_moves:
		if move["score"] > max_score:
			max_score = move["score"]

	var best_moves = []
	for move in valid_moves:
		if move["score"] == max_score:
			best_moves.append(move)

	var chosen_move = best_moves[randi() % best_moves.size()]
	var fr = chosen_move["from_r"]
	var fc = chosen_move["from_c"]
	var target_r = chosen_move["to_r"]
	var target_c = chosen_move["to_c"]
	
	var virus_piece = board_state[fr][fc]
	var victim_piece = board_state[target_r][target_c]
	
	if virus_piece == -1 and abs(target_c - fc) == 1 and victim_piece == 0:
		if board_state[fr][target_c] == 1:
			board_state[fr][target_c] = 0
			board_buttons[fr][target_c].icon = null
			board_buttons[fr][target_c].text = ""
	
	if virus_piece == -1 and target_r == 7:
		virus_piece = -5

	board_state[fr][fc] = 0
	board_state[target_r][target_c] = virus_piece
	
	_animate_piece_move(fr, fc, target_r, target_c, virus_piece, func():
		if victim_piece > 0:
			take_damage(5)
			_play_glitch_sound()
			if victim_piece == 6:
				_trigger_player_defeat("Ваш Король уничтожен!")
				return
		else:
			_play_move_sound()
				
		if not _has_legal_moves(true):
			_trigger_player_defeat("Вам поставлен МАТ!")
			return

		if is_king_in_check(true):
			_show_check_warning(true)
		else:
			_show_check_warning(false)

		last_virus_from = Vector2i(fr, fc)
		last_virus_to = Vector2i(target_r, target_c)
		_clear_board_highlights()

		is_player_turn = true
	)

func _evaluate_move(from_r: int, from_c: int, to_r: int, to_c: int) -> float:
	var score: float = 0.0
	var moving_piece = board_state[from_r][from_c]
	var target_piece = board_state[to_r][to_c]
	
	if target_piece > 0:
		var victim_val = piece_values.get(target_piece, 0)
		var attacker_val = piece_values.get(moving_piece, 0)
		score += (victim_val * 10) - attacker_val
		
	var temp_board = []
	for r in range(8):
		temp_board.append(board_state[r].duplicate())
	temp_board[from_r][from_c] = 0
	temp_board[to_r][to_c] = moving_piece

	if is_king_in_check(true, temp_board):
		score += 50.0

	if _is_square_attacked(to_r, to_c, true):
		score -= piece_values.get(moving_piece, 0) * 8

	if to_r >= 3 and to_r <= 4 and to_c >= 3 and to_c <= 4:
		score += 4.0
		
	if moving_piece == -1:
		score += to_r * 2.0

	score += randf_range(-0.2, 0.2)

	return score

func _on_turn_timer_timeout():
	if is_game_over: return
	
	if is_player_turn:
		player_time_left -= 1
		if player_time_left <= 0:
			player_time_left = 30
			take_damage(10)
			is_piece_selected = false
			_clear_board_highlights()
			_end_player_turn()
	else:
		virus_time_left -= 1
		if virus_time_left <= 0:
			virus_time_left = 0
			
	_update_timer_labels()

func _update_timer_labels():
	if player_timer_label:
		player_timer_label.text = "[USER]: " + _format_time(player_time_left)
	if virus_timer_label:
		virus_timer_label.text = "[VIRUS_CORE]: " + _format_time(virus_time_left)

func take_damage(amount: int):
	if health_bar:
		health_bar.value -= amount
		var hp = health_bar.value
		
		var fill_sb = health_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if fill_sb:
			if hp <= 25:
				fill_sb.bg_color = Color(1.0, 0.15, 0.15)
			elif hp <= 55:
				fill_sb.bg_color = Color(1.0, 0.7, 0.1)
			else:
				fill_sb.bg_color = Color(0.0, 0.9, 0.35)
		
		if hp <= 20: current_base_glitch = 0.8
		elif hp <= 40: current_base_glitch = 0.55
		elif hp <= 60: current_base_glitch = 0.35
		elif hp <= 80: current_base_glitch = 0.15
		else: current_base_glitch = 0.0
			
		_trigger_glitch_burst()

		if hp <= 0:
			_trigger_player_defeat("Здоровье системы исчерпано!")

func _trigger_glitch_burst():
	if not glitch_overlay: return
	var mat = glitch_overlay.material as ShaderMaterial
	if not mat: return
	
	var tween = create_tween()
	var burst_intensity = min(1.0, current_base_glitch + 0.4)
	mat.set_shader_parameter("glitch_intensity", burst_intensity)
	mat.set_shader_parameter("color_split", 0.01)
	
	tween.tween_property(mat, "shader_parameter/glitch_intensity", current_base_glitch, 0.3)
	tween.parallel().tween_property(mat, "shader_parameter/color_split", current_base_glitch * 0.005, 0.3)

func _has_legal_moves(for_player: bool) -> bool:
	for r in range(8):
		for c in range(8):
			var piece = board_state[r][c]
			if (for_player and piece > 0) or (not for_player and piece < 0):
				for target_r in range(8):
					for target_c in range(8):
						if is_move_valid(r, c, target_r, target_c):
							return true
	return false

func _format_time(seconds: int) -> String:
	var mins = floori(seconds / 60.0)
	var secs = seconds % 60
	return "%02d:%02d" % [mins, secs]

func is_king_in_check(for_player: bool, custom_board: Array = []) -> bool:
	var b = custom_board if custom_board.size() > 0 else board_state
	var king_val = 6 if for_player else -6
	var king_r = -1
	var king_c = -1

	for r in range(8):
		for c in range(8):
			if b[r][c] == king_val:
				king_r = r
				king_c = c
				break
		if king_r != -1: break

	if king_r == -1: return true

	for r in range(8):
		for c in range(8):
			var p = b[r][c]
			if (for_player and p < 0) or (not for_player and p > 0):
				if _can_piece_attack_target(r, c, king_r, king_c, b):
					return true
	return false

func _can_piece_attack_target(from_r: int, from_c: int, to_r: int, to_c: int, b: Array) -> bool:
	if from_r == to_r and from_c == to_c: return false
	
	var piece = b[from_r][from_c]
	var target = b[to_r][to_c]
	
	if piece > 0 and target > 0: return false
	if piece < 0 and target < 0: return false

	var abs_p = abs(piece)
	var dr = to_r - from_r
	var dc = to_c - from_c
	var abs_r = abs(dr)
	var abs_c = abs(dc)

	match abs_p:
		1:
			if piece > 0 and dr == -1 and abs_c == 1 and target < 0: return true
			if piece < 0 and dr == 1 and abs_c == 1 and target > 0: return true
			return false
		4: if dr == 0 or dc == 0: return _is_path_clear_on_board(from_r, from_c, to_r, to_c, b)
		3: if abs_r == abs_c: return _is_path_clear_on_board(from_r, from_c, to_r, to_c, b)
		5: if dr == 0 or dc == 0 or abs_r == abs_c: return _is_path_clear_on_board(from_r, from_c, to_r, to_c, b)
		2: if (abs_r == 2 and abs_c == 1) or (abs_r == 1 and abs_c == 2): return true
		6: if abs_r <= 1 and abs_c <= 1: return true
	return false

func _is_path_clear_on_board(from_r: int, from_c: int, to_r: int, to_c: int, b: Array) -> bool:
	var step_r = sign(to_r - from_r)
	var step_c = sign(to_c - from_c)
	var curr_r = from_r + step_r
	var curr_c = from_c + step_c
	
	while curr_r != to_r or curr_c != to_c:
		if b[curr_r][curr_c] != 0:
			return false
		curr_r += step_r
		curr_c += step_c
	return true

func _is_square_attacked(r: int, c: int, by_player: bool) -> bool:
	for row in range(8):
		for col in range(8):
			var p = board_state[row][col]
			if (by_player and p > 0) or (not by_player and p < 0):
				if _can_piece_attack_target(row, col, r, c, board_state):
					return true
	return false

func is_move_valid(from_r: int, from_c: int, to_r: int, to_c: int) -> bool:
	if to_r < 0 or to_r > 7 or to_c < 0 or to_c > 7: return false
	if from_r == to_r and from_c == to_c: return false

	var piece = board_state[from_r][from_c]
	if piece == 0: return false
	
	if piece == 6 and from_r == 7 and from_c == 4 and to_r == 7 and abs(to_c - from_c) == 2:
		if not white_king_moved and not is_king_in_check(true):
			if to_c == 6 and not white_rook_right_moved and board_state[7][5] == 0 and board_state[7][6] == 0:
				if not _is_square_attacked(7, 5, false) and not _is_square_attacked(7, 6, false):
					return true
			if to_c == 2 and not white_rook_left_moved and board_state[7][1] == 0 and board_state[7][2] == 0 and board_state[7][3] == 0:
				if not _is_square_attacked(7, 3, false) and not _is_square_attacked(7, 2, false):
					return true

	var can_attack = _can_piece_attack_target(from_r, from_c, to_r, to_c, board_state)
	
	if not can_attack:
		if abs(piece) == 1 and to_c == from_c:
			var dr = to_r - from_r
			if piece > 0:
				if dr == -1 and board_state[to_r][to_c] == 0: pass
				elif dr == -2 and from_r == 6 and board_state[to_r][to_c] == 0 and board_state[5][from_c] == 0: pass
				else: return false
			else:
				if dr == 1 and board_state[to_r][to_c] == 0: pass
				elif dr == 2 and from_r == 1 and board_state[to_r][to_c] == 0 and board_state[2][from_c] == 0: pass
				else: return false
		else:
			return false

	var temp_board = []
	for r in range(8):
		temp_board.append(board_state[r].duplicate())

	temp_board[from_r][from_c] = 0
	temp_board[to_r][to_c] = piece

	var is_player = piece > 0
	if is_king_in_check(is_player, temp_board):
		return false

	return true

func _play_move_sound():
	if audio_player and audio_player.stream:
		audio_player.play()

func _play_glitch_sound():
	if glitch_audio_player and glitch_audio_player.stream:
		glitch_audio_player.play()

func _play_check_sound():
	if check_audio_player and check_audio_player.stream:
		check_audio_player.play()
