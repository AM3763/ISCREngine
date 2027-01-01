class_name CharacterData
extends RefCounted

var id: String = ""
var display_name: String = "Adult"
var age: int = 24
var sex: String = "female"
var face: Dictionary = {}
var body: Dictionary = {}
var genitals: Dictionary = {}
var outfit: Dictionary = {}


static func default_face() -> Dictionary:
	return {
		"skin": "#e0b394",
		"eye_shape": "almond",
		"eye_color": "#3f6b4a",
		"brow": "soft",
		"mouth": "smile",
		"hair_style": "long",
		"hair_color": "#2c1a12",
		"face_width": 0.5,
		"jaw": 0.55
	}


static func default_body(sex_value: String) -> Dictionary:
	var data := {
		"height_cm": 170.0,
		"build": 0.5,
		"shoulders": 0.5,
		"waist": 0.48,
		"hips": 0.52,
		"muscle": 0.35,
		"breast_size": 0.0
	}
	if sex_value == "female":
		data["height_cm"] = 166.0
		data["shoulders"] = 0.42
		data["waist"] = 0.4
		data["hips"] = 0.58
		data["breast_size"] = 0.55
	else:
		data["height_cm"] = 178.0
		data["shoulders"] = 0.62
		data["waist"] = 0.5
		data["hips"] = 0.46
		data["muscle"] = 0.5
	return data


static func default_genitals(sex_value: String) -> Dictionary:
	if sex_value == "female":
		return {"kind": "vulva", "size": 0.45, "label": "adult vulva"}
	return {"kind": "penis", "length": 0.5, "girth": 0.45, "label": "adult penis"}


static func default_outfit() -> Dictionary:
	return {"top": "#3c4d72", "bottom": "#2b2d36", "nude_preview": false}


static func create_default(sex_value: String = "female", name_value: String = "Avery") -> CharacterData:
	var c := CharacterData.new()
	c.id = "player"
	c.display_name = name_value
	c.age = 24
	c.sex = sex_value if sex_value in ["female", "male"] else "female"
	c.face = default_face()
	c.body = default_body(c.sex)
	c.genitals = default_genitals(c.sex)
	c.outfit = default_outfit()
	c.sanitize()
	return c


func sanitize() -> void:
	age = AgeRules.clamp_age(age)
	if sex != "female" and sex != "male":
		sex = "female"
	display_name = display_name.strip_edges()
	if display_name.is_empty() or AgeRules.contains_forbidden_text(display_name):
		display_name = "Adult"
	if face.is_empty():
		face = default_face()
	if body.is_empty():
		body = default_body(sex)
	body["height_cm"] = AgeRules.clamp_height(float(body.get("height_cm", 170.0)))
	for key in ["build", "shoulders", "waist", "hips", "muscle", "breast_size"]:
		body[key] = clampf(float(body.get(key, 0.5)), 0.0, 1.0)
	if sex != "female":
		body["breast_size"] = 0.0
	if genitals.is_empty():
		genitals = default_genitals(sex)
	if sex == "female":
		genitals["kind"] = "vulva"
		genitals["size"] = clampf(float(genitals.get("size", 0.45)), 0.0, 1.0)
		genitals["label"] = "adult vulva"
	else:
		genitals["kind"] = "penis"
		genitals["length"] = clampf(float(genitals.get("length", 0.5)), 0.0, 1.0)
		genitals["girth"] = clampf(float(genitals.get("girth", 0.45)), 0.0, 1.0)
		genitals["label"] = "adult penis"
	if outfit.is_empty():
		outfit = default_outfit()
	face["face_width"] = clampf(float(face.get("face_width", 0.5)), 0.2, 0.85)
	face["jaw"] = clampf(float(face.get("jaw", 0.55)), 0.35, 0.9)


func is_valid_adult() -> bool:
	sanitize()
	if not AgeRules.is_adult_age(age):
		return false
	if AgeRules.contains_forbidden_text(display_name):
		return false
	if not AgeRules.is_adult_height(float(body.get("height_cm", 0.0))):
		return false
	var head_scale := 1.0
	var body_scale := float(body.get("height_cm", 170.0)) / 24.0
	return AgeRules.adult_body_ok(float(body.get("height_cm", 170.0)), head_scale, body_scale)


func to_dict() -> Dictionary:
	sanitize()
	return {
		"id": id,
		"name": display_name,
		"age": age,
		"adult": true,
		"sex": sex,
		"face": face.duplicate(true),
		"body": body.duplicate(true),
		"genitals": genitals.duplicate(true),
		"outfit": outfit.duplicate(true)
	}


static func from_dict(data: Dictionary) -> CharacterData:
	var c := CharacterData.new()
	c.id = str(data.get("id", "npc"))
	c.display_name = str(data.get("name", "Adult"))
	c.age = int(data.get("age", 18))
	c.sex = str(data.get("sex", "female"))
	c.face = data.get("face", default_face()).duplicate(true)
	c.body = data.get("body", default_body(c.sex)).duplicate(true)
	c.genitals = data.get("genitals", default_genitals(c.sex)).duplicate(true)
	c.outfit = data.get("outfit", default_outfit()).duplicate(true)
	c.sanitize()
	return c


func summary_line() -> String:
	sanitize()
	var extra := ""
	if sex == "female":
		extra = "  breasts %.2f" % float(body.get("breast_size", 0.0))
	return "%s  ·  %s  ·  %d  ·  %.0f cm%s" % [display_name, sex, age, float(body.get("height_cm", 170.0)), extra]
