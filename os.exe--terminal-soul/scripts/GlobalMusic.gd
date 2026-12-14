extends Node

var player_a: AudioStreamPlayer
var player_b: AudioStreamPlayer
var active_player: AudioStreamPlayer

var normal_track: AudioStream
var boss_track: AudioStream

var music_fade_offset: float = 4.0
var is_fading: bool = false
var boss_track_played: bool = false

const GAMEPLAY_SCENE_NAME = "CoreCorpSystemMap"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	normal_track = load("res://sounds/cyberpunk_2077_25 - Marcin Przybylowicz - Consumer Cathedral.mp3")
	boss_track = load("res://sounds/Buckshot Roulette - Before Every Load (Hard Techno Remix).mp3")
	
	if boss_track is AudioStreamMP3 or boss_track is AudioStreamOggVorbis:
		boss_track.loop = false
	
	player_a = AudioStreamPlayer.new()
	player_b = AudioStreamPlayer.new()
	
	player_a.process_mode = Node.PROCESS_MODE_PAUSABLE
	player_b.process_mode = Node.PROCESS_MODE_PAUSABLE
	
	add_child(player_a)
	add_child(player_b)
	
	_check_scene_and_update_music()

func _process(_delta: float) -> void:
	if get_tree().paused:
		return

	var current_scene = get_tree().current_scene
	var is_gameplay = current_scene and (current_scene.name == GAMEPLAY_SCENE_NAME or current_scene.scene_file_path.contains("CoreCorpSystemMap"))
	
	if not is_gameplay:
		if current_scene and (current_scene.name == "MainMenu" or current_scene.scene_file_path.contains("main_menu")):
			_stop_gameplay_music()
		return

	if CoreCorpSystemMap.current_round < 4:
		if not (player_a.playing and player_a.stream == normal_track) and not (player_b.playing and player_b.stream == normal_track):
			_start_normal_track_once()
		else:
			if player_a.playing and player_a.stream == normal_track:
				active_player = player_a
			elif player_b.playing and player_b.stream == normal_track:
				active_player = player_b
	else:
		if _is_tutorial_active():
			if active_player and active_player.playing and active_player.stream == boss_track:
				active_player.stop()
			return
			
		if not boss_track_played:
			_start_boss_sequence()

	if not active_player or not active_player.playing or not active_player.stream:
		return
	
	var track_length = active_player.stream.get_length()
	var current_pos = active_player.get_playback_position()
	
	if not is_fading and track_length > music_fade_offset and current_pos >= (track_length - music_fade_offset):
		if active_player.stream != boss_track:
			_start_crossfade(active_player.stream)

func _is_in_gameplay_scene() -> bool:
	var current_scene = get_tree().current_scene
	if not current_scene:
		return false
	return current_scene.name == GAMEPLAY_SCENE_NAME or current_scene.scene_file_path.contains("CoreCorpSystemMap")

func _check_scene_and_update_music() -> void:
	if _is_in_gameplay_scene():
		if CoreCorpSystemMap.current_round == 1:
			boss_track_played = false
		
		if CoreCorpSystemMap.current_round < 4:
			if not (player_a.playing and player_a.stream == normal_track) and not (player_b.playing and player_b.stream == normal_track):
				_start_normal_track_once()
		else:
			if not _is_tutorial_active():
				_start_boss_sequence()
	else:
		_stop_gameplay_music()

func _stop_gameplay_music() -> void:
	if player_a and player_a.playing: player_a.stop()
	if player_b and player_b.playing: player_b.stop()
	is_fading = false

func _start_normal_track_once() -> void:
	if player_a.playing and player_a.stream == normal_track:
		active_player = player_a
		return
	if player_b.playing and player_b.stream == normal_track:
		active_player = player_b
		return
		
	active_player = player_a
	active_player.stream = normal_track
	active_player.volume_db = 0.0
	active_player.play()

func _start_crossfade(new_stream: AudioStream) -> void:
	is_fading = true
	var next_player = player_b if active_player == player_a else player_a
	
	next_player.stream = new_stream
	next_player.volume_db = -80.0
	next_player.play(0.0)
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(active_player, "volume_db", -80.0, music_fade_offset)
	tween.tween_property(next_player, "volume_db", 0.0, music_fade_offset)
	
	await tween.finished
	active_player.stop()
	active_player = next_player
	is_fading = false

func _start_boss_sequence() -> void:
	if not boss_track or boss_track_played:
		return
		
	if _is_tutorial_active():
		return
		
	boss_track_played = true
	
	if player_a: player_a.stop()
	if player_b: player_b.stop()
	
	active_player = player_b
	active_player.stream = boss_track
	active_player.volume_db = -40.05
	active_player.play(0.0)
	
	var tween = create_tween()
	tween.tween_property(active_player, "volume_db", 0.0, 15.0)

func _force_restart_boss_music() -> void:
	boss_track_played = false
	_start_boss_sequence()

func _is_tutorial_active() -> bool:
	var current_scene = get_tree().current_scene
	if current_scene and "tutorial_active" in current_scene:
		return current_scene.tutorial_active
	return false
