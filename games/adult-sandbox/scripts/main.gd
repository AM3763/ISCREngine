extends Node

enum Screen { MENU, CREATOR, NPC, WORLD }

var screen: Screen = Screen.MENU
var ui: CanvasLayer
var world_node: SandboxWorld
var creator_preview_portrait: PortraitView
var creator_preview_body: BodyPreview
var nude_preview: bool = false


func _ready() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	_show_menu()
	var args := OS.get_cmdline_user_args()
	if "--capture-flow" in args:
		call_deferred("_run_capture_flow")


func _clear() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for child in ui.get_children():
		child.queue_free()
	if world_node:
		world_node.queue_free()
		world_node = null


func _root_panel() -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color("121018")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(bg)
	return bg


func _title(parent: Control, text: String, y: float) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(40, y)
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color("f3e6c8"))
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, pos: Vector2, size: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _show_menu() -> void:
	_clear()
	screen = Screen.MENU
	var bg := _root_panel()
	_title(bg, "ISCR Adult Sandbox", 80)
	var sub := Label.new()
	sub.text = "18+ only. Every character is an adult. Native .iscworld.json worlds."
	sub.position = Vector2(42, 130)
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color("cbb892"))
	bg.add_child(sub)

	var confirm := CheckBox.new()
	confirm.text = "I confirm I am 18 or older"
	confirm.position = Vector2(42, 190)
	confirm.button_pressed = GameState.confirmed_adult
	confirm.toggled.connect(func(v): GameState.confirmed_adult = v)
	bg.add_child(confirm)

	var play := _button(bg, "Play", Vector2(42, 250), Vector2(220, 52), _on_play)
	play.disabled = not GameState.confirmed_adult
	confirm.toggled.connect(func(v): play.disabled = not v)

	var load_last := _button(bg, "Load last world", Vector2(42, 316), Vector2(220, 44), _on_load_last)
	load_last.disabled = not GameState.confirmed_adult or WorldIO.load_world(GameState.last_world_path).is_empty()
	var load_starter := _button(bg, "Load starter world", Vector2(42, 370), Vector2(220, 44), _on_load_starter)
	load_starter.disabled = not GameState.confirmed_adult
	confirm.toggled.connect(func(v):
		load_last.disabled = not v or WorldIO.load_world(GameState.last_world_path).is_empty()
		load_starter.disabled = not v
	)

	_button(bg, "Quit", Vector2(42, 424), Vector2(220, 44), func(): get_tree().quit())

	var note := Label.new()
	note.text = "Play opens the adult character creator, then NPC generation, then a generated sandbox.\nWorlds save as native .iscworld.json. This repo has no ISCREngine runtime API yet, so the player loads that format directly."
	note.position = Vector2(42, 490)
	note.add_theme_color_override("font_color", Color("9d927c"))
	bg.add_child(note)


func _on_play() -> void:
	if not GameState.confirmed_adult:
		return
	_show_creator()


func _on_load_last() -> void:
	if not GameState.confirmed_adult:
		return
	var world := WorldIO.load_world(GameState.last_world_path)
	if world.is_empty():
		return
	GameState.current_world = world
	_show_world()


func _on_load_starter() -> void:
	if not GameState.confirmed_adult:
		return
	var world := WorldIO.load_world("res://worlds/starter.iscworld.json")
	if world.is_empty():
		push_error("Starter world failed 18+ validation.")
		return
	GameState.current_world = world
	_show_world()


func _show_creator() -> void:
	_clear()
	screen = Screen.CREATOR
	var bg := _root_panel()
	_title(bg, "Adult character creator", 24)
	var p := GameState.player
	p.sanitize()

	var form := ScrollContainer.new()
	form.position = Vector2(24, 80)
	form.size = Vector2(520, 610)
	bg.add_child(form)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(500, 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(box)

	_add_line(box, "Name", p.display_name, func(t):
		p.display_name = t
		p.sanitize()
		_refresh_creator_preview()
	)
	_add_option(box, "Sex", ["female", "male"], p.sex, func(v):
		p.sex = v
		p.body = CharacterData.default_body(v)
		p.genitals = CharacterData.default_genitals(v)
		p.sanitize()
		_show_creator()
	)
	_add_slider(box, "Age (18+)", 18, 80, p.age, 1, func(v):
		p.age = int(v)
		p.sanitize()
	)
	if p.sex == "female":
		_add_slider(box, "Breast size", 0, 1, float(p.body.get("breast_size", 0.5)), 0.01, func(v):
			p.body["breast_size"] = v
			_refresh_creator_preview()
		)
		_add_slider(box, "Genitals size", 0, 1, float(p.genitals.get("size", 0.45)), 0.01, func(v):
			p.genitals["size"] = v
			_refresh_creator_preview()
		)
	else:
		_add_slider(box, "Penis length", 0, 1, float(p.genitals.get("length", 0.5)), 0.01, func(v):
			p.genitals["length"] = v
			_refresh_creator_preview()
		)
		_add_slider(box, "Penis girth", 0, 1, float(p.genitals.get("girth", 0.45)), 0.01, func(v):
			p.genitals["girth"] = v
			_refresh_creator_preview()
		)
	var nude := CheckBox.new()
	nude.text = "Show adult anatomy in preview"
	nude.button_pressed = nude_preview
	nude.toggled.connect(func(v):
		nude_preview = v
		_refresh_creator_preview()
	)
	box.add_child(nude)
	_add_mapped_option(box, "Skin", {
		"fair": "#f0c7ad", "light": "#e0b394", "tan": "#c6865a",
		"brown": "#a56a45", "deep": "#7a4a32", "dark": "#5a3424"
	}, str(p.face.get("skin", "#e0b394")), func(v):
		p.face["skin"] = v
		_refresh_creator_preview()
	)
	_add_mapped_option(box, "Hair color", {
		"black": "#1b120e", "dark brown": "#2c1a12", "brown": "#3a2418", "auburn": "#6a3b1f",
		"blonde": "#b0894f", "silver": "#c9c2b2", "wine": "#4a2030"
	}, str(p.face.get("hair_color", "#2c1a12")), func(v):
		p.face["hair_color"] = v
		_refresh_creator_preview()
	)
	_add_mapped_option(box, "Eye color", {
		"green": "#3f6b4a", "blue": "#3d5c86", "brown": "#6b4a2d",
		"gray": "#4d4d55", "amber": "#7a5a2a"
	}, str(p.face.get("eye_color", "#3f6b4a")), func(v):
		p.face["eye_color"] = v
		_refresh_creator_preview()
	)
	_add_option(box, "Hair style", ["long", "wavy", "bob", "short", "tied", "undercut"], str(p.face.get("hair_style", "long")), func(v):
		p.face["hair_style"] = v
		_refresh_creator_preview()
	)
	_add_option(box, "Eyes", ["almond", "narrow"], str(p.face.get("eye_shape", "almond")), func(v):
		p.face["eye_shape"] = v
		_refresh_creator_preview()
	)
	_add_option(box, "Mouth", ["smile", "calm"], str(p.face.get("mouth", "smile")), func(v):
		p.face["mouth"] = v
		_refresh_creator_preview()
	)
	_add_slider(box, "Face width", 0.2, 0.85, float(p.face.get("face_width", 0.5)), 0.01, func(v):
		p.face["face_width"] = v
		_refresh_creator_preview()
	)
	_add_slider(box, "Jaw (adult)", 0.35, 0.9, float(p.face.get("jaw", 0.55)), 0.01, func(v):
		p.face["jaw"] = v
		_refresh_creator_preview()
	)
	_add_slider(box, "Height cm", 150, 205, float(p.body.get("height_cm", 170)), 1, func(v):
		p.body["height_cm"] = v
		p.sanitize()
		_refresh_creator_preview()
	)
	_add_slider(box, "Build", 0, 1, float(p.body.get("build", 0.5)), 0.01, func(v):
		p.body["build"] = v
		_refresh_creator_preview()
	)
	_add_slider(box, "Shoulders", 0, 1, float(p.body.get("shoulders", 0.5)), 0.01, func(v):
		p.body["shoulders"] = v
		_refresh_creator_preview()
	)
	_add_slider(box, "Waist", 0, 1, float(p.body.get("waist", 0.5)), 0.01, func(v):
		p.body["waist"] = v
		_refresh_creator_preview()
	)
	_add_slider(box, "Hips", 0, 1, float(p.body.get("hips", 0.5)), 0.01, func(v):
		p.body["hips"] = v
		_refresh_creator_preview()
	)
	_add_slider(box, "Muscle", 0, 1, float(p.body.get("muscle", 0.35)), 0.01, func(v):
		p.body["muscle"] = v
		_refresh_creator_preview()
	)

	creator_preview_portrait = PortraitView.new()
	creator_preview_portrait.position = Vector2(580, 90)
	creator_preview_portrait.size = Vector2(280, 280)
	bg.add_child(creator_preview_portrait)

	creator_preview_body = BodyPreview.new()
	creator_preview_body.position = Vector2(880, 90)
	creator_preview_body.size = Vector2(360, 500)
	bg.add_child(creator_preview_body)

	_refresh_creator_preview()
	_button(bg, "Back", Vector2(580, 640), Vector2(140, 44), _show_menu)
	_button(bg, "Continue", Vector2(740, 640), Vector2(180, 44), _on_creator_continue)


func _refresh_creator_preview() -> void:
	GameState.player.sanitize()
	if creator_preview_portrait:
		creator_preview_portrait.set_character(GameState.player)
	if creator_preview_body:
		creator_preview_body.set_character(GameState.player, nude_preview)


func _on_creator_continue() -> void:
	GameState.player.sanitize()
	if not GameState.player.is_valid_adult():
		return
	_show_npc_settings()


func _show_npc_settings() -> void:
	_clear()
	screen = Screen.NPC
	var bg := _root_panel()
	_title(bg, "NPC generation", 28)
	var s := GameState.npc_settings
	var box := VBoxContainer.new()
	box.position = Vector2(40, 100)
	box.size = Vector2(560, 500)
	bg.add_child(box)

	_add_slider(box, "NPC count", 1, 24, int(s.get("count", 8)), 1, func(v): s["count"] = int(v))
	_add_option(box, "Sex", ["mixed", "female", "male"], str(s.get("sex_mode", "mixed")), func(v): s["sex_mode"] = v)
	_add_slider(box, "Height min cm", 150, 205, float(s.get("height_min", 155)), 1, func(v): s["height_min"] = v)
	_add_slider(box, "Height max cm", 150, 205, float(s.get("height_max", 190)), 1, func(v): s["height_max"] = v)
	_add_slider(box, "Build min", 0, 1, float(s.get("build_min", 0.25)), 0.01, func(v): s["build_min"] = v)
	_add_slider(box, "Build max", 0, 1, float(s.get("build_max", 0.8)), 0.01, func(v): s["build_max"] = v)
	_add_slider(box, "Breast size min", 0, 1, float(s.get("breast_min", 0.25)), 0.01, func(v): s["breast_min"] = v)
	_add_slider(box, "Breast size max", 0, 1, float(s.get("breast_max", 0.85)), 0.01, func(v): s["breast_max"] = v)

	var help := Label.new()
	help.text = "Generated NPCs are always 18+. Height stays in the adult range 150–205 cm."
	help.position = Vector2(40, 620)
	help.add_theme_color_override("font_color", Color("cbb892"))
	bg.add_child(help)

	_button(bg, "Back", Vector2(40, 650), Vector2(140, 44), _show_creator)
	_button(bg, "Generate world", Vector2(200, 650), Vector2(220, 44), _on_generate)


func _on_generate() -> void:
	var world := WorldGenerator.generate(GameState.player, GameState.npc_settings)
	var errors := WorldIO.validate(world)
	if not errors.is_empty():
		push_error("World generation failed: %s" % ", ".join(errors))
		return
	GameState.current_world = world
	WorldIO.save_world(GameState.last_world_path, world)
	_show_world()


func _show_world() -> void:
	_clear()
	screen = Screen.WORLD
	world_node = SandboxWorld.new()
	add_child(world_node)
	world_node.exit_requested.connect(_show_menu)
	world_node.load_world(GameState.current_world)


func _add_line(box: VBoxContainer, label: String, value: String, cb: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(140, 28)
	row.add_child(l)
	var edit := LineEdit.new()
	edit.text = value
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.text_changed.connect(cb)
	row.add_child(edit)
	box.add_child(row)


func _add_slider(box: Container, label: String, min_v: float, max_v: float, value: float, step: float, cb: Callable) -> void:
	var wrap := VBoxContainer.new()
	var l := Label.new()
	l.text = "%s: %s" % [label, str(int(value)) if step >= 1.0 else str(snapped(value, step))]
	wrap.add_child(l)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = value
	slider.custom_minimum_size = Vector2(360, 20)
	slider.scrollable = false
	slider.value_changed.connect(func(v):
		l.text = "%s: %s" % [label, str(int(v)) if step >= 1.0 else str(snapped(v, step))]
		cb.call(v)
	)
	wrap.add_child(slider)
	box.add_child(wrap)


func _add_mapped_option(box: Container, label: String, mapping: Dictionary, current_value: String, cb: Callable) -> void:
	var labels: Array = mapping.keys()
	var current_label := str(labels[0])
	for key in labels:
		if str(mapping[key]) == current_value:
			current_label = str(key)
	_add_option(box, label, labels, current_label, func(chosen): cb.call(str(mapping[chosen])))


func _add_option(box: Container, label: String, options: Array, current: String, cb: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(140, 28)
	row.add_child(l)
	var opt := OptionButton.new()
	var selected := 0
	for i in options.size():
		opt.add_item(str(options[i]), i)
		if str(options[i]) == current:
			selected = i
	opt.select(selected)
	opt.item_selected.connect(func(i): cb.call(str(options[i])))
	row.add_child(opt)
	box.add_child(row)


func _run_capture_flow() -> void:
	var out_dir := "/tmp/iscr-sandbox-shots"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot-dir="):
			out_dir = arg.substr("--shot-dir=".length())
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	await get_tree().process_frame
	_save_shot(out_dir.path_join("01_menu.png"))

	GameState.confirmed_adult = true
	_show_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	_save_shot(out_dir.path_join("02_menu_confirmed.png"))

	_show_creator()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	_save_shot(out_dir.path_join("03_creator.png"))

	nude_preview = true
	_refresh_creator_preview()
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_save_shot(out_dir.path_join("04_creator_anatomy.png"))

	_show_npc_settings()
	await get_tree().process_frame
	await get_tree().process_frame
	_save_shot(out_dir.path_join("05_npc_settings.png"))

	_on_generate()
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	_save_shot(out_dir.path_join("06_world.png"))
	get_tree().quit()


func _save_shot(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)
		print("saved ", path)
