class_name BodyBuilder
extends RefCounted


static func build_character(character: CharacterData, clothed: bool = true) -> Node3D:
	character.sanitize()
	var root := Node3D.new()
	root.name = character.display_name
	var height_m := float(character.body.get("height_cm", 170.0)) / 100.0
	var scale_h := height_m / 1.70
	var build := float(character.body.get("build", 0.5))
	var shoulders := float(character.body.get("shoulders", 0.5))
	var waist := float(character.body.get("waist", 0.5))
	var hips := float(character.body.get("hips", 0.5))
	var muscle := float(character.body.get("muscle", 0.35))
	var skin := Color(str(character.face.get("skin", "#e0b394")))
	var top := Color(str(character.outfit.get("top", "#3c4d72")))
	var bottom := Color(str(character.outfit.get("bottom", "#2b2d36")))
	var torso_color := top if clothed else skin
	var hip_color := bottom if clothed else skin
	var limb_color := skin if not clothed else top.darkened(0.08)

	var pelvis := _capsule(0.13 + hips * 0.08, 0.22, hip_color)
	pelvis.position = Vector3(0, 0.92 * scale_h, 0)
	root.add_child(pelvis)

	var torso := _capsule(0.12 + shoulders * 0.07 + muscle * 0.02, 0.46 * scale_h, torso_color)
	torso.position = Vector3(0, 1.22 * scale_h, 0)
	torso.scale = Vector3(1.0 + shoulders * 0.25, 1.0, 0.85 + waist * 0.2)
	root.add_child(torso)

	if character.sex == "female":
		var breast := 0.05 + float(character.body.get("breast_size", 0.5)) * 0.11
		for side in [-1.0, 1.0]:
			var b := _sphere(breast, skin if not clothed else top.lightened(0.05))
			b.position = Vector3(side * (0.07 + breast * 0.4), 1.28 * scale_h, 0.10 + breast * 0.35)
			root.add_child(b)

	var neck := _capsule(0.045, 0.08, skin)
	neck.position = Vector3(0, 1.50 * scale_h, 0)
	root.add_child(neck)

	var head := _sphere(0.11, skin)
	head.position = Vector3(0, 1.64 * scale_h, 0)
	root.add_child(head)

	var hair := _sphere(0.118, Color(str(character.face.get("hair_color", "#2c1a12"))))
	hair.position = Vector3(0, 1.68 * scale_h, -0.01)
	hair.scale = Vector3(1.05, 0.85, 1.05)
	root.add_child(hair)

	var face := _make_face_billboard(character)
	face.position = Vector3(0, 1.64 * scale_h, 0.12)
	root.add_child(face)

	for side in [-1.0, 1.0]:
		var arm := _capsule(0.04 + muscle * 0.015, 0.42 * scale_h, limb_color)
		arm.position = Vector3(side * (0.22 + shoulders * 0.06), 1.22 * scale_h, 0)
		arm.rotation_degrees = Vector3(0, 0, side * 8.0)
		root.add_child(arm)
		var leg := _capsule(0.055 + build * 0.02, 0.70 * scale_h, hip_color if clothed else skin)
		leg.position = Vector3(side * (0.08 + hips * 0.04), 0.42 * scale_h, 0)
		root.add_child(leg)

	if not clothed:
		_add_genitals(root, character, scale_h, skin)

	root.scale = Vector3.ONE
	return root


static func _add_genitals(root: Node3D, character: CharacterData, scale_h: float, skin: Color) -> void:
	if character.sex == "female":
		var size := 0.025 + float(character.genitals.get("size", 0.45)) * 0.03
		var vulva := _sphere(size, skin.darkened(0.12))
		vulva.scale = Vector3(0.7, 1.1, 0.55)
		vulva.position = Vector3(0, 0.84 * scale_h, 0.08)
		root.add_child(vulva)
	else:
		var length := 0.06 + float(character.genitals.get("length", 0.5)) * 0.12
		var girth := 0.016 + float(character.genitals.get("girth", 0.45)) * 0.018
		var penis := _capsule(girth, length, skin.darkened(0.08))
		penis.rotation_degrees = Vector3(70, 0, 0)
		penis.position = Vector3(0, 0.84 * scale_h, 0.08 + length * 0.35)
		root.add_child(penis)


static func _make_face_billboard(character: CharacterData) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = 0.0022
	sprite.texture = _face_texture(character)
	return sprite


static func _face_texture(character: CharacterData) -> ImageTexture:
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var skin := Color(str(character.face.get("skin", "#e0b394")))
	var hair := Color(str(character.face.get("hair_color", "#2c1a12")))
	var eye := Color(str(character.face.get("eye_color", "#3f6b4a")))
	_fill_circle(img, Vector2(48, 50), 28, skin)
	_fill_circle(img, Vector2(48, 34), 30, hair)
	_fill_rect(img, Rect2i(20, 34, 56, 12), hair)
	_fill_circle(img, Vector2(36, 50), 5, Color.WHITE)
	_fill_circle(img, Vector2(60, 50), 5, Color.WHITE)
	_fill_circle(img, Vector2(36, 50), 3, eye)
	_fill_circle(img, Vector2(60, 50), 3, eye)
	_fill_rect(img, Rect2i(40, 66, 16, 3), Color("9a4b55"))
	return ImageTexture.create_from_image(img)


static func _fill_circle(img: Image, center: Vector2, radius: float, color: Color) -> void:
	var r2 := radius * radius
	for y in range(int(center.y - radius), int(center.y + radius) + 1):
		for x in range(int(center.x - radius), int(center.x + radius) + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var dx := float(x) - center.x
			var dy := float(y) - center.y
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, color)


static func _fill_rect(img: Image, rect: Rect2i, color: Color) -> void:
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			img.set_pixel(x, y, color)


static func _capsule(radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = max(height, radius * 2.05)
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = _mat(color)
	return inst


static func _sphere(radius: float, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = _mat(color)
	return inst


static func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.72
	return mat
