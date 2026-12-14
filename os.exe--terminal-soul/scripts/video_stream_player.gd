extends VideoStreamPlayer

@export_file("*.tscn") var next_scene: String = "res://scenes/os_defense_level.tscn"

func _ready() -> void:
	# Подключаем сигнал окончания видео
	finished.connect(_on_video_finished)
	
	# На всякий случай включаем автовопроизведение
	play()

func _input(event: InputEvent) -> void:
	# Опционально: позволяем игроку пропустить ролик по нажатию Escape или Пробела
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		_transition_to_next_scene()

func _on_video_finished() -> void:
	_transition_to_next_scene()

func _transition_to_next_scene() -> void:
	# Останавливаем видео и переходим на следующий уровень
	stop()
	if ResourceLoader.exists(next_scene):
		get_tree().change_scene_to_file(next_scene)
	else:
		print("Ошибка: Сцена третьего уровня не найдена по пути: ", next_scene)
