class_name SandboxWorld
extends Node3D

signal inspect_requested(character: CharacterData)
signal exit_requested

var world_data: Dictionary = {}
var player_body: CharacterBody3D
var camera: Camera3D
var yaw: float = 0.0
var inspect_label: Label
var inspect_panel: ColorRect
var inspect_details: Label
var hud: CanvasLayer
var characters_by_node: Dictionary = {}
var jump_queued: bool = false


func load_world(data: Dictionary) -> void:
	world_data = data
	_build_environment()
	_build_ground()
	_spawn_props()
	_spawn_player()
	_spawn_npcs()
	_build_hud()


func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("87a0b8")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c9d4de")
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)


func _build_ground() -> void:
	var size := float(world_data.get("world", {}).get("size", 48))
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	ground.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("5f8a4e")
	mat.roughness = 0.95
	ground.material_override = mat
	add_child(ground)

	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size, 0.2, size)
	shape.shape = box
	shape.position = Vector3(0, -0.1, 0)
	body.add_child(shape)
	add_child(body)


func _spawn_props() -> void:
	for prop in world_data.get("world", {}).get("props", []):
		var node := Node3D.new()
		node.position = Vector3(float(prop.get("x", 0.0)), 0.0, float(prop.get("z", 0.0)))
		var s := float(prop.get("scale", 1.0))
		if str(prop.get("type", "tree")) == "tree":
			var trunk := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.12 * s
			tm.bottom_radius = 0.16 * s
			tm.height = 1.4 * s
			trunk.mesh = tm
			trunk.position.y = 0.7 * s
			trunk.material_override = BodyBuilder._mat(Color("6a4630"))
			node.add_child(trunk)
			var crown := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.7 * s
			sm.height = 1.2 * s
			crown.mesh = sm
			crown.position.y = 1.6 * s
			crown.material_override = BodyBuilder._mat(Color("2f6a38"))
			node.add_child(crown)
			node.add_child(_static_cylinder(0.22 * s, 1.4 * s, 0.7 * s))
		else:
			var rock := MeshInstance3D.new()
			var rm := SphereMesh.new()
			rm.radius = 0.35 * s
			rm.height = 0.5 * s
			rock.mesh = rm
			rock.position.y = 0.18 * s
			rock.material_override = BodyBuilder._mat(Color("7a7d82"))
			node.add_child(rock)
			node.add_child(_static_cylinder(0.32 * s, 0.45 * s, 0.2 * s))
		add_child(node)


func _spawn_player() -> void:
	var player := CharacterData.from_dict(world_data.get("player", {}))
	player_body = CharacterBody3D.new()
	player_body.name = "Player"
	player_body.floor_snap_length = 0.2
	var spawn: Dictionary = world_data.get("world", {}).get("spawn", {})
	player_body.position = Vector3(float(spawn.get("x", 0.0)), 0.05, float(spawn.get("z", 0.0)))
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	shape.shape = cap
	shape.position.y = 0.85
	player_body.add_child(shape)
	var visual := BodyBuilder.build_character(player, true)
	player_body.add_child(visual)
	player_body.add_child(_nameplate("%s  %d" % [player.display_name, player.age], 2.15))
	add_child(player_body)
	characters_by_node[player_body] = player

	camera = Camera3D.new()
	camera.current = true
	add_child(camera)


func _spawn_npcs() -> void:
	var npcs: Array = world_data.get("npcs", [])
	var spawns: Array = world_data.get("world", {}).get("npcSpawns", [])
	for i in npcs.size():
		var data := CharacterData.from_dict(npcs[i])
		var npc := CharacterBody3D.new()
		npc.name = data.id
		var spawn: Dictionary = spawns[i] if i < spawns.size() else {"x": 4.0 + i, "z": 3.0}
		npc.position = Vector3(float(spawn.get("x", 3.0)), 0.05, float(spawn.get("z", 3.0)))
		var shape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.28
		cap.height = 1.7
		shape.shape = cap
		shape.position.y = 0.85
		npc.add_child(shape)
		npc.add_child(BodyBuilder.build_character(data, true))
		npc.add_child(_nameplate("%s  %d" % [data.display_name, data.age], 1.92))
		npc.set_script(load("res://scripts/npc_wander.gd"))
		npc.set_meta("character", data)
		add_child(npc)
		characters_by_node[npc] = data


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var panel := ColorRect.new()
	panel.color = Color(0.08, 0.07, 0.1, 0.72)
	panel.size = Vector2(1280, 64)
	hud.add_child(panel)
	var info := Label.new()
	var player := CharacterData.from_dict(world_data.get("player", {}))
	info.text = "18+ sandbox   |   %s   |   WASD move, mouse look, Space jump, E / click inspect, Esc menu" % player.summary_line()
	info.position = Vector2(16, 18)
	info.add_theme_font_size_override("font_size", 16)
	hud.add_child(info)
	inspect_label = Label.new()
	inspect_label.position = Vector2(16, 680)
	inspect_label.add_theme_font_size_override("font_size", 16)
	inspect_label.text = "Adult NPCs: %d" % world_data.get("npcs", []).size()
	hud.add_child(inspect_label)

	inspect_panel = ColorRect.new()
	inspect_panel.color = Color(0.08, 0.07, 0.1, 0.82)
	inspect_panel.position = Vector2(900, 80)
	inspect_panel.size = Vector2(360, 220)
	inspect_panel.visible = false
	hud.add_child(inspect_panel)
	inspect_details = Label.new()
	inspect_details.position = Vector2(16, 16)
	inspect_details.size = Vector2(328, 188)
	inspect_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspect_details.add_theme_font_size_override("font_size", 16)
	inspect_panel.add_child(inspect_details)


func _physics_process(delta: float) -> void:
	if player_body == null:
		return
	var input_dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.z -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.z += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1
	input_dir = input_dir.normalized()
	var basis_yaw := Basis(Vector3.UP, yaw)
	var direction := basis_yaw * input_dir
	player_body.velocity.x = direction.x * 5.0
	player_body.velocity.z = direction.z * 5.0
	if not player_body.is_on_floor():
		player_body.velocity.y -= 18.0 * delta
	elif jump_queued:
		player_body.velocity.y = 6.2
		jump_queued = false
	else:
		player_body.velocity.y = 0.0
	player_body.move_and_slide()
	if direction.length() > 0.1:
		player_body.rotation.y = atan2(direction.x, direction.z)
	var limit := float(world_data.get("world", {}).get("size", 48)) * 0.46
	player_body.position.x = clampf(player_body.position.x, -limit, limit)
	player_body.position.z = clampf(player_body.position.z, -limit, limit)
	var cam_offset := basis_yaw * Vector3(0, 2.4, 4.6)
	camera.global_position = player_body.global_position + cam_offset
	camera.look_at_from_position(camera.global_position, player_body.global_position + Vector3(0, 1.4, 0), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		yaw -= event.relative.x * 0.005
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_inspect()
	if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		jump_queued = true
	if event is InputEventKey and event.pressed and event.keycode == KEY_E:
		_inspect_nearest()
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		exit_requested.emit()


func _static_cylinder(radius: float, height: float, y: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	shape.position.y = y
	body.add_child(shape)
	return body


func _nameplate(text: String, height: float = 1.95) -> Label3D:
	var plate := Label3D.new()
	plate.text = text
	plate.position = Vector3(0, height, 0)
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.font_size = 42
	plate.modulate = Color("f4ead2")
	plate.outline_size = 8
	return plate


func _try_inspect() -> void:
	var from := camera.project_ray_origin(get_viewport().get_mouse_position())
	var to := from + camera.project_ray_normal(get_viewport().get_mouse_position()) * 40.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider = hit.get("collider")
	if collider and collider.has_meta("character"):
		_show_inspect(collider.get_meta("character"))


func _inspect_nearest() -> void:
	if player_body == null:
		return
	var best: CharacterData = null
	var best_dist := 4.0
	for node in characters_by_node.keys():
		if node == player_body or not is_instance_valid(node):
			continue
		var dist: float = player_body.global_position.distance_to(node.global_position)
		if dist < best_dist:
			best_dist = dist
			best = characters_by_node[node]
	if best:
		_show_inspect(best)


func _show_inspect(character: CharacterData) -> void:
	character.sanitize()
	var anatomy := str(character.genitals.get("label", "adult"))
	if character.sex == "female":
		anatomy += "  size %.2f  breasts %.2f" % [float(character.genitals.get("size", 0.0)), float(character.body.get("breast_size", 0.0))]
	else:
		anatomy += "  length %.2f  girth %.2f" % [float(character.genitals.get("length", 0.0)), float(character.genitals.get("girth", 0.0))]
	inspect_label.text = "Inspect: %s" % character.summary_line()
	inspect_details.text = "%s\nAge %d (18+)\nSex %s\nHeight %.0f cm\nBuild %.2f\n%s" % [
		character.display_name,
		character.age,
		character.sex,
		float(character.body.get("height_cm", 170.0)),
		float(character.body.get("build", 0.5)),
		anatomy
	]
	inspect_panel.visible = true
	inspect_requested.emit(character)
