extends SceneTree

var failed := 0


func _init() -> void:
	_test_age_floor()
	_test_rejects_underage_character()
	_test_height_floor()
	_test_female_fields()
	_test_world_generation()
	_test_sex_filter()
	_test_world_roundtrip()
	_test_forbidden_language()
	_test_starter_world()
	_test_rejects_underage_world()
	if failed == 0:
		print("ALL TESTS PASSED")
		quit(0)
	else:
		print("FAILED: ", failed)
		quit(1)


func _ok(cond: bool, name: String) -> void:
	if cond:
		print("PASS ", name)
	else:
		failed += 1
		print("FAIL ", name)


func _test_age_floor() -> void:
	_ok(AgeRules.MIN_AGE == 18, "min age is 18")
	_ok(AgeRules.clamp_age(12) == 18, "clamp age up to 18")
	_ok(not AgeRules.is_adult_age(17), "17 is not adult")
	_ok(AgeRules.is_adult_age(18), "18 is adult")


func _test_rejects_underage_character() -> void:
	var c := CharacterData.create_default()
	c.age = 16
	c.sanitize()
	_ok(c.age == 18, "sanitize raises age to 18")
	_ok(c.is_valid_adult(), "sanitized character is adult")


func _test_height_floor() -> void:
	_ok(AgeRules.clamp_height(120.0) == 150.0, "height floor 150")
	var c := CharacterData.create_default()
	c.body["height_cm"] = 130.0
	c.sanitize()
	_ok(float(c.body["height_cm"]) >= 150.0, "character height adult")


func _test_female_fields() -> void:
	var f := CharacterData.create_default("female")
	_ok(float(f.body.get("breast_size", 0.0)) > 0.0, "female has breast size")
	_ok(str(f.genitals.get("kind", "")) == "vulva", "female genitals")
	var m := CharacterData.create_default("male")
	_ok(float(m.body.get("breast_size", 1.0)) == 0.0, "male breast size unused")
	_ok(str(m.genitals.get("kind", "")) == "penis", "male genitals")


func _test_world_generation() -> void:
	var player := CharacterData.create_default("female", "Mira")
	var settings := {
		"count": 6,
		"sex_mode": "mixed",
		"height_min": 155.0,
		"height_max": 188.0,
		"build_min": 0.2,
		"build_max": 0.8,
		"breast_min": 0.3,
		"breast_max": 0.7
	}
	var world := WorldGenerator.generate(player, settings, 42)
	var errors := WorldIO.validate(world)
	_ok(errors.is_empty(), "generated world validates: %s" % ", ".join(errors))
	_ok(int(world.get("minAge", 0)) == 18, "world minAge 18")
	_ok(world.get("npcs", []).size() == 6, "npc count")
	for npc_data in world.get("npcs", []):
		var npc := CharacterData.from_dict(npc_data)
		_ok(npc.age >= 18, "npc age %d" % npc.age)
		_ok(float(npc.body.get("height_cm", 0.0)) >= 150.0, "npc adult height")
		if npc.sex == "female":
			var b := float(npc.body.get("breast_size", 0.0))
			_ok(b >= 0.3 and b <= 0.7, "female npc breast in range")


func _test_sex_filter() -> void:
	var player := CharacterData.create_default("male", "Rowan")
	var world := WorldGenerator.generate(player, {"count": 5, "sex_mode": "female", "height_min": 160.0, "height_max": 180.0}, 7)
	for npc_data in world.get("npcs", []):
		_ok(str(npc_data.get("sex", "")) == "female", "sex filter female")


func _test_world_roundtrip() -> void:
	var player := CharacterData.create_default()
	var world := WorldGenerator.generate(player, {"count": 3, "sex_mode": "mixed"}, 99)
	var path := "user://test_roundtrip.iscworld.json"
	_ok(WorldIO.save_world(path, world) == OK, "save world")
	var loaded := WorldIO.load_world(path)
	_ok(not loaded.is_empty(), "load world")
	_ok(loaded.get("npcs", []).size() == 3, "roundtrip npc count")
	_ok(str(loaded.get("format", "")) == "iscworld", "native format")


func _test_starter_world() -> void:
	var world := WorldIO.load_world("res://worlds/starter.iscworld.json")
	_ok(not world.is_empty(), "starter world loads")
	_ok(int(world.get("minAge", 0)) >= 18, "starter minAge 18")
	_ok(int(world.get("player", {}).get("age", 0)) >= 18, "starter player adult")


func _test_rejects_underage_world() -> void:
	var player := CharacterData.create_default()
	var world := WorldGenerator.generate(player, {"count": 2, "sex_mode": "mixed"}, 3)
	world["player"]["age"] = 16
	var errors := WorldIO.validate(world)
	_ok(not errors.is_empty(), "underage world rejected")
	world["player"]["age"] = 24
	world["npcs"][0]["age"] = 15
	errors = WorldIO.validate(world)
	_ok(not errors.is_empty(), "underage npc rejected")
	world["npcs"][0]["age"] = 22
	world["npcs"][0]["body"]["height_cm"] = 120.0
	errors = WorldIO.validate(world)
	_ok(not errors.is_empty(), "child-height npc rejected")


func _test_forbidden_language() -> void:
	_ok(AgeRules.contains_forbidden_text("teen hero"), "blocks teen token")
	_ok(not AgeRules.contains_forbidden_text("adult sandbox"), "allows adult text")
	var c := CharacterData.create_default()
	c.display_name = "Teen"
	c.sanitize()
	_ok(c.display_name == "Adult", "forbidden name replaced")
