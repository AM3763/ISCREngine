class_name WorldIO
extends RefCounted

const FORMAT := "iscworld"
const SCHEMA_VERSION := 1
const EXTENSION := ".iscworld.json"


static func validate(world: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	if str(world.get("format", "")) != FORMAT:
		errors.append("World format must be iscworld.")
	if int(world.get("schemaVersion", 0)) != SCHEMA_VERSION:
		errors.append("Unsupported schemaVersion.")
	if str(world.get("rating", "")) != AgeRules.RATING:
		errors.append("World rating must be 18+.")
	if int(world.get("minAge", 0)) < AgeRules.MIN_AGE:
		errors.append("World minAge must be at least 18.")
	if AgeRules.contains_forbidden_text(str(world.get("title", ""))):
		errors.append("World title contains forbidden under-18 language.")
	errors.append_array(_validate_character_dict(world.get("player", {}), "Player"))
	var npcs: Array = world.get("npcs", [])
	if npcs.is_empty():
		errors.append("World must include adult NPCs.")
	for i in npcs.size():
		errors.append_array(_validate_character_dict(npcs[i], "NPC %d" % i))
	return errors


static func _validate_character_dict(data: Dictionary, label: String) -> PackedStringArray:
	var errors: PackedStringArray = []
	if int(data.get("age", 0)) < AgeRules.MIN_AGE:
		errors.append("%s age is below 18." % label)
	if AgeRules.contains_forbidden_text(str(data.get("name", ""))):
		errors.append("%s name is not allowed." % label)
	var body: Dictionary = data.get("body", {})
	if float(body.get("height_cm", 0.0)) < AgeRules.MIN_HEIGHT_CM:
		errors.append("%s height is below the adult range." % label)
	var character := CharacterData.from_dict(data)
	if not character.is_valid_adult():
		errors.append("%s is not a valid 18+ adult." % label)
	return errors


static func save_world(path: String, world: Dictionary) -> Error:
	var errors := validate(world)
	if not errors.is_empty():
		push_error("Refusing to save invalid world: %s" % ", ".join(errors))
		return ERR_INVALID_DATA
	if not path.ends_with(EXTENSION):
		path += EXTENSION
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(world, "\t"))
	return OK


static func load_world(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var world: Dictionary = parsed
	if not validate(world).is_empty():
		return {}
	return world
