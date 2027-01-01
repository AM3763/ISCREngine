class_name WorldGenerator
extends RefCounted

const FIRST_NAMES_F := ["Mira", "Sable", "Rhea", "Liora", "Vera", "Nadia", "Elena", "Tamsin", "Ivy", "Kara", "Noemi", "Daria"]
const FIRST_NAMES_M := ["Rowan", "Cassian", "Mateo", "Leif", "Adrian", "Nikolai", "Jonas", "Harun", "Felix", "Dorian", "Emil", "Soren"]
const HAIR_STYLES := ["long", "wavy", "bob", "short", "tied", "undercut"]
const HAIR_COLORS := ["#1b120e", "#3a2418", "#6a3b1f", "#b0894f", "#c9c2b2", "#4a2030", "#2a3348"]
const EYE_COLORS := ["#3f6b4a", "#3d5c86", "#6b4a2d", "#4d4d55", "#7a5a2a"]
const SKINS := ["#f0c7ad", "#e0b394", "#c6865a", "#a56a45", "#7a4a32", "#5a3424"]
const TOPS := ["#3c4d72", "#6b3d4e", "#2f5d50", "#5a4634", "#3a3a48", "#704050"]
const BOTTOMS := ["#2b2d36", "#3a2f2a", "#243044", "#3d3330"]


static func generate(player: CharacterData, settings: Dictionary, seed_value: int = 0) -> Dictionary:
	player.sanitize()
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
		seed_value = int(rng.seed)
	else:
		rng.seed = seed_value

	var count := clampi(int(settings.get("count", 8)), 1, 24)
	var sex_mode := str(settings.get("sex_mode", "mixed"))
	var npcs: Array = []
	for i in count:
		npcs.append(_make_npc(i, sex_mode, settings, rng).to_dict())

	var size := 48
	var props: Array = []
	for i in 36:
		props.append({
			"type": "tree" if rng.randf() > 0.28 else "rock",
			"x": rng.randf_range(-size * 0.45, size * 0.45),
			"z": rng.randf_range(-size * 0.45, size * 0.45),
			"scale": rng.randf_range(0.8, 1.4)
		})

	var npc_spawns: Array = []
	for i in count:
		var angle := -PI * 0.5 + (float(i) - float(count - 1) * 0.5) * 0.38 + rng.randf_range(-0.08, 0.08)
		var radius := rng.randf_range(4.0, 7.0)
		npc_spawns.append({
			"id": "npc_%d" % i,
			"x": cos(angle) * radius,
			"z": sin(angle) * radius
		})

	return {
		"format": WorldIO.FORMAT,
		"schemaVersion": WorldIO.SCHEMA_VERSION,
		"title": "Adult Sandbox Yard",
		"rating": AgeRules.RATING,
		"minAge": AgeRules.MIN_AGE,
		"seed": seed_value,
		"world": {
			"size": size,
			"ground": "meadow",
			"props": props,
			"spawn": {"x": 0.0, "y": 0.0, "z": 0.0},
			"npcSpawns": npc_spawns
		},
		"player": player.to_dict(),
		"npcs": npcs,
		"npcSettings": settings.duplicate(true)
	}


static func _make_npc(index: int, sex_mode: String, settings: Dictionary, rng: RandomNumberGenerator) -> CharacterData:
	var sex := "female"
	match sex_mode:
		"female":
			sex = "female"
		"male":
			sex = "male"
		_:
			sex = "female" if rng.randf() > 0.5 else "male"

	var npc := CharacterData.create_default(sex, _pick_name(sex, rng))
	npc.id = "npc_%d" % index
	npc.age = rng.randi_range(AgeRules.MIN_AGE, 68)
	npc.face["skin"] = SKINS[rng.randi_range(0, SKINS.size() - 1)]
	npc.face["eye_color"] = EYE_COLORS[rng.randi_range(0, EYE_COLORS.size() - 1)]
	npc.face["hair_color"] = HAIR_COLORS[rng.randi_range(0, HAIR_COLORS.size() - 1)]
	npc.face["hair_style"] = HAIR_STYLES[rng.randi_range(0, HAIR_STYLES.size() - 1)]
	npc.face["eye_shape"] = "almond" if rng.randf() > 0.4 else "narrow"
	npc.face["mouth"] = "smile" if rng.randf() > 0.35 else "calm"
	npc.face["face_width"] = rng.randf_range(0.35, 0.7)
	npc.face["jaw"] = rng.randf_range(0.45, 0.8)

	var hmin := AgeRules.clamp_height(float(settings.get("height_min", 155.0)))
	var hmax := AgeRules.clamp_height(float(settings.get("height_max", 190.0)))
	if hmax < hmin:
		var tmp := hmin
		hmin = hmax
		hmax = tmp
	npc.body["height_cm"] = rng.randf_range(hmin, hmax)

	var bmin := clampf(float(settings.get("build_min", 0.25)), 0.0, 1.0)
	var bmax := clampf(float(settings.get("build_max", 0.8)), 0.0, 1.0)
	if bmax < bmin:
		var tb := bmin
		bmin = bmax
		bmax = tb
	npc.body["build"] = rng.randf_range(bmin, bmax)
	npc.body["shoulders"] = clampf(npc.body["build"] + rng.randf_range(-0.15, 0.2), 0.15, 1.0)
	npc.body["waist"] = clampf(0.55 - npc.body["build"] * 0.2 + rng.randf_range(-0.1, 0.1), 0.15, 1.0)
	npc.body["hips"] = clampf(0.4 + rng.randf_range(0.0, 0.4), 0.15, 1.0)
	npc.body["muscle"] = clampf(npc.body["build"] * 0.7 + rng.randf_range(0.0, 0.3), 0.0, 1.0)

	if sex == "female":
		var smin := clampf(float(settings.get("breast_min", 0.2)), 0.0, 1.0)
		var smax := clampf(float(settings.get("breast_max", 0.85)), 0.0, 1.0)
		if smax < smin:
			var ts := smin
			smin = smax
			smax = ts
		npc.body["breast_size"] = rng.randf_range(smin, smax)
		npc.body["hips"] = clampf(float(npc.body["hips"]) + 0.08, 0.15, 1.0)
		npc.genitals["size"] = rng.randf_range(0.2, 0.85)
	else:
		npc.body["breast_size"] = 0.0
		npc.genitals["length"] = rng.randf_range(0.2, 0.9)
		npc.genitals["girth"] = rng.randf_range(0.2, 0.85)

	npc.outfit["top"] = TOPS[rng.randi_range(0, TOPS.size() - 1)]
	npc.outfit["bottom"] = BOTTOMS[rng.randi_range(0, BOTTOMS.size() - 1)]
	npc.sanitize()
	return npc


static func _pick_name(sex: String, rng: RandomNumberGenerator) -> String:
	var pool: Array = FIRST_NAMES_F if sex == "female" else FIRST_NAMES_M
	return str(pool[rng.randi_range(0, pool.size() - 1)])
