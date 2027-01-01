class_name BodyPreview
extends SubViewportContainer

var viewport: SubViewport
var pivot: Node3D
var character: CharacterData = CharacterData.create_default()
var nude: bool = false
var _spin: float = 0.0


func _ready() -> void:
	stretch = true
	viewport = SubViewport.new()
	viewport.size = Vector2i(420, 520)
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.own_world_3d = true
	add_child(viewport)

	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("1b1824")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.8
	env.environment = environment
	viewport.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 30, 0)
	viewport.add_child(light)

	pivot = Node3D.new()
	viewport.add_child(pivot)

	var cam := Camera3D.new()
	viewport.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.15, 2.35), Vector3(0, 1.05, 0), Vector3.UP)
	refresh()


func set_character(value: CharacterData, nude_preview: bool) -> void:
	character = value
	nude = nude_preview
	refresh()


func refresh() -> void:
	if pivot == null:
		return
	for child in pivot.get_children():
		child.queue_free()
	if character:
		pivot.add_child(BodyBuilder.build_character(character, not nude))


func _process(delta: float) -> void:
	if pivot:
		_spin += delta * 0.35
		pivot.rotation.y = sin(_spin) * 0.55
