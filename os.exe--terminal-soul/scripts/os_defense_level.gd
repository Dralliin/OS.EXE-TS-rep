extends Node3D

var board_size = 40.0
var blocks: Array = []
var lines: Array = []
var camera_node: Camera3D

var move_speed: float = 16.0
var camera_pos: Vector3 = Vector3(0, 16, 12)

func _ready() -> void:
	# 1. Настройка черного кибернетического окружения
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0) # Абсолютно черный фон
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.05, 0.05, 0.05)
	
	var world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# 2. Неоновый свет (зеленое свечение)
	var light = DirectionalLight3D.new()
	light.position = Vector3(0, 20, 10)
	light.rotation_degrees = Vector3(-50, 0, 0)
	light.light_energy = 1.0
	light.light_color = Color(0.2, 1.0, 0.4)
	add_child(light)

	# 3. Камера под углом 45 градусов
	camera_node = Camera3D.new()
	camera_node.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera_node.fov = 60.0
	camera_node.position = camera_pos
	camera_node.rotation_degrees = Vector3(-45, 0, 0)
	add_child(camera_node)

	# 4. Создаем черную текстолитовую плату
	_spawn_motherboard_floor()

	# 5. Генерируем блоки памяти и соединительные линии (шинные дорожки)
	_spawn_cyber_network(22)

func _spawn_motherboard_floor() -> void:
	var floor_mesh = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(board_size, board_size)
	floor_mesh.mesh = plane
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.01, 0.01, 0.01) # Почти угольно-черный текстолит платы
	mat.roughness = 0.9
	floor_mesh.material_override = mat
	add_child(floor_mesh)

func _spawn_cyber_network(count: int) -> void:
	var previous_pos = Vector3.ZERO
	
	for i in range(count):
		# Рандомная позиция чипа на плате
		var rx = randf_range(-board_size / 2.5, board_size / 2.5)
		var rz = randf_range(-board_size / 2.5, board_size / 2.5)
		var current_pos = Vector3(rx, 0.2, rz)
		
		# Создаем блок памяти
		var block_node = MeshInstance3D.new()
		var box = BoxMesh.new()
		box.size = Vector3(1.6, 0.35, 1.6)
		block_node.mesh = box
		block_node.position = current_pos
		
		# Неоновый зеленый материал с внутренним свечением (эмиссией)
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.0, 0.8, 0.3)
		mat.emission_enabled = true
		mat.emission = Color(0.0, 1.0, 0.4)
		mat.emission_energy_multiplier = 0.5
		block_node.material_override = mat
		add_child(block_node)
		
		# Коллайдер для кликов мыши
		var static_body = StaticBody3D.new()
		var collision = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = box.size
		collision.shape = shape
		static_body.add_child(collision)
		block_node.add_child(static_body)
		
		blocks.append({
			"node": block_node,
			"material": mat,
			"health": 100.0,
			"is_infected": false
		})
		
		# Создаем соединительную зеленую линию-дорожку к предыдущему чипу
		if i > 0:
			_create_connection_line(previous_pos, current_pos)
			
		previous_pos = current_pos

# Процедурное создание зеленой соединительной шины между блоками
func _create_connection_line(from: Vector3, to: Vector3) -> void:
	var line_mesh = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.top_radius = 0.05
	cylinder.bottom_radius = 0.05
	
	var distance = from.distance_to(to)
	cylinder.height = distance
	line_mesh.mesh = cylinder
	
	# Позиционируем линию посередине между двумя точками
	line_mesh.position = (from + to) / 2.0
	line_mesh.position.y = 0.05 # Чуть выше платы
	line_mesh.look_at(to, Vector3.UP)
	line_mesh.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	
	var line_mat = StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.0, 0.6, 0.2)
	line_mat.emission_enabled = true
	line_mat.emission = Color(0.0, 0.8, 0.3)
	line_mat.emission_energy_multiplier = 0.3
	line_mesh.material_override = line_mat
	
	add_child(line_mesh)

# Управление камерой на WASD
func _process(delta: float) -> void:
	var input_dir = Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0
		
	input_dir = input_dir.normalized()
	camera_pos += input_dir * move_speed * delta
	
	var limit = board_size / 2.2
	camera_pos.x = clamp(camera_pos.x, -limit, limit)
	camera_pos.z = clamp(camera_pos.z, -limit, limit)
	
	if camera_node:
		camera_node.position = camera_pos

	_handle_virus_spread(delta)

# Логика вируса: заражение и покраснение блоков
func _handle_virus_spread(delta: float) -> void:
	if blocks.is_empty():
		return
		
	if randf() < 0.015:
		var healthy_blocks = blocks.filter(func(b): return not b["is_infected"] and b["health"] > 0)
		if not healthy_blocks.is_empty():
			var target = healthy_blocks[randi() % healthy_blocks.size()]
			target["is_infected"] = true

	for b in blocks:
		if b["is_infected"] and b["health"] > 0:
			b["health"] -= delta * 15.0
			var corruption = 1.0 - (b["health"] / 100.0)
			
			# Переход от зеленого к агрессивному красному вирусу
			var green_col = Color(0.0, 0.8, 0.3)
			var red_col = Color(1.0, 0.1, 0.3) # #FF3366
			b["material"].albedo_color = green_col.lerp(red_col, corruption)
			b["material"].emission = green_col.lerp(red_col, corruption)
			
			if b["health"] <= 0.0:
				b["node"].queue_free()
				blocks.erase(b)
				break

# Очистка кликом мыши
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_pos = get_viewport().get_mouse_position()
		var ray_origin = camera_node.project_ray_origin(mouse_pos)
		var ray_end = ray_origin + camera_node.project_ray_normal(mouse_pos) * 1000.0
		
		var space_state = get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
		var result = space_state.intersect_ray(query)
		
		if result:
			var hit_mesh = result.collider.get_parent()
			for b in blocks:
				if b["node"] == hit_mesh:
					b["health"] = 100.0
					b["is_infected"] = false
					b["material"].albedo_color = Color(0.0, 0.8, 0.3)
					b["material"].emission = Color(0.0, 1.0, 0.4)
					break
