class_name PortraitView
extends Control

var character: CharacterData = CharacterData.create_default()


func set_character(value: CharacterData) -> void:
	character = value
	character.sanitize()
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color("1a1722"), true)
	if character == null:
		return
	character.sanitize()
	var cx := size.x * 0.5
	var cy := size.y * 0.52
	var face_w := size.x * lerpf(0.28, 0.38, float(character.face.get("face_width", 0.5)))
	var face_h := size.y * 0.34
	var skin := Color(str(character.face.get("skin", "#e0b394")))
	var hair := Color(str(character.face.get("hair_color", "#2c1a12")))
	var eye := Color(str(character.face.get("eye_color", "#3f6b4a")))
	var jaw := float(character.face.get("jaw", 0.55))
	var style := str(character.face.get("hair_style", "long"))

	_draw_hair_back(cx, cy, face_w, face_h, hair, style)
	draw_circle(Vector2(cx, cy + face_h * 0.08), face_w * 0.98, skin)
	draw_colored_polygon(_jaw_poly(cx, cy, face_w, face_h, jaw), skin)
	_draw_hair_front(cx, cy, face_w, face_h, hair, style)
	_draw_brows(cx, cy, face_w, hair)
	_draw_eyes(cx, cy, face_w, eye, str(character.face.get("eye_shape", "almond")))
	_draw_nose(cx, cy, face_w, skin)
	_draw_mouth(cx, cy, face_w, str(character.face.get("mouth", "smile")))
	draw_string(ThemeDB.fallback_font, Vector2(12, 22), "18+ adult portrait", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("d9c7a2"))


func _jaw_poly(cx: float, cy: float, face_w: float, face_h: float, jaw: float) -> PackedVector2Array:
	var chin_y := cy + face_h * lerpf(0.92, 1.12, jaw)
	var chin_w := face_w * lerpf(0.42, 0.62, jaw)
	return PackedVector2Array([
		Vector2(cx - face_w * 0.82, cy + face_h * 0.18),
		Vector2(cx + face_w * 0.82, cy + face_h * 0.18),
		Vector2(cx + chin_w, chin_y),
		Vector2(cx - chin_w, chin_y)
	])


func _draw_hair_back(cx: float, cy: float, face_w: float, face_h: float, hair: Color, style: String) -> void:
	match style:
		"long", "wavy":
			draw_rect(Rect2(cx - face_w * 1.15, cy - face_h * 0.2, face_w * 2.3, face_h * 1.7), hair, true)
		"bob", "tied":
			draw_circle(Vector2(cx, cy - face_h * 0.05), face_w * 1.2, hair)
		_:
			draw_circle(Vector2(cx, cy - face_h * 0.18), face_w * 1.05, hair)


func _draw_hair_front(cx: float, cy: float, face_w: float, face_h: float, hair: Color, style: String) -> void:
	draw_circle(Vector2(cx, cy - face_h * 0.48), face_w * 1.02, hair)
	if style == "undercut":
		draw_rect(Rect2(cx - face_w * 1.05, cy - face_h * 0.55, face_w * 0.28, face_h * 0.7), hair.darkened(0.15), true)
	if style == "tied":
		draw_circle(Vector2(cx + face_w * 0.95, cy + face_h * 0.15), face_w * 0.28, hair)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - face_w * 0.95, cy - face_h * 0.08),
		Vector2(cx - face_w * 0.55, cy - face_h * 0.42),
		Vector2(cx, cy - face_h * 0.22),
		Vector2(cx + face_w * 0.55, cy - face_h * 0.42),
		Vector2(cx + face_w * 0.95, cy - face_h * 0.08),
		Vector2(cx + face_w * 0.7, cy - face_h * 0.02),
		Vector2(cx - face_w * 0.7, cy - face_h * 0.02)
	]), hair)


func _draw_brows(cx: float, cy: float, face_w: float, hair: Color) -> void:
	var y := cy - face_w * 0.18
	draw_line(Vector2(cx - face_w * 0.48, y), Vector2(cx - face_w * 0.16, y - 3.0), hair.darkened(0.1), 3.0)
	draw_line(Vector2(cx + face_w * 0.16, y - 3.0), Vector2(cx + face_w * 0.48, y), hair.darkened(0.1), 3.0)


func _draw_eyes(cx: float, cy: float, face_w: float, eye: Color, shape: String) -> void:
	var ew := face_w * (0.16 if shape == "narrow" else 0.2)
	var eh := face_w * (0.07 if shape == "narrow" else 0.11)
	for side in [-1.0, 1.0]:
		var p := Vector2(cx + side * face_w * 0.32, cy - face_w * 0.02)
		draw_colored_polygon(_ellipse(p, ew, eh), Color.WHITE)
		draw_circle(p, eh * 0.95, eye)
		draw_circle(p, eh * 0.42, Color.BLACK)
		draw_circle(p + Vector2(eh * 0.2, -eh * 0.2), eh * 0.16, Color.WHITE)


func _draw_nose(cx: float, cy: float, face_w: float, skin: Color) -> void:
	draw_line(Vector2(cx, cy + face_w * 0.02), Vector2(cx, cy + face_w * 0.22), skin.darkened(0.18), 2.0)
	draw_circle(Vector2(cx, cy + face_w * 0.24), 2.2, skin.darkened(0.2))


func _draw_mouth(cx: float, cy: float, face_w: float, mouth: String) -> void:
	var y := cy + face_w * 0.42
	var color := Color("9a4b55")
	if mouth == "smile":
		draw_arc(Vector2(cx, y - 4.0), face_w * 0.18, 0.2, PI - 0.2, 12, color, 2.5)
	else:
		draw_line(Vector2(cx - face_w * 0.14, y), Vector2(cx + face_w * 0.14, y), color, 2.5)


func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * float(i) / 16.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
