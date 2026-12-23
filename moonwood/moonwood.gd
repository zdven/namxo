extends Node3D

const MAP_EDGE := 46.0
const WALK_SPEED := 6.0
const MOONWOOD_HUD := preload("res://moonwood/hud.gd")
const MUSIC := preload("res://moonwood/audio/moonwood.ogg")
const FOOTSTEP := preload("res://moonwood/audio/step.ogg")
const SHRINE_SFX := preload("res://moonwood/audio/shrine.ogg")

var rng := RandomNumberGenerator.new()
var materials: Dictionary = {}
var meshes: Dictionary = {}
var scenery: Dictionary = {}
var runes: Array[Dictionary] = []
var player: CharacterBody3D
var figure: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var cape: Node3D
var rig: Node3D
var pitch: Node3D
var camera_arm: SpringArm3D
var camera: Camera3D
var joystick: Control
var task: Label
var hint: Label
var sigils := 0
var yaw := 0.0
var tilt := -0.20
var move_finger := -1
var look_finger := -1
var right_drag := false
var walk_phase := 0.0
var stride_time := 0.0
var elapsed := 0.0
var music: AudioStreamPlayer
var step_sound: AudioStreamPlayer
var rune_sound: AudioStreamPlayer
var muted := false
var sound_button: Button
var gate_lock: StaticBody3D
var exit_arch := Vector3(0.0, 0.0, -31.0)
var finished := false

func _ready() -> void:
	rng.seed = 70239
	_palette()
	_world_light()
	_ground()
	_forest()
	_ruins()
	_flush_scenery()
	_player()
	_audio()
	_interface()

func _material(id: String, tint: Color, light: float = 0.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.94
	if light > 0.0:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = light
	materials[id] = mat

func _palette() -> void:
	_material("stone", Color("#58636c"))
	_material("stone_dark", Color("#3c4a53"))
	_material("stone_pale", Color("#798283"))
	_material("moss", Color("#416956"))
	_material("bark", Color("#343745"))
	_material("bark_light", Color("#504956"))
	_material("spruce", Color("#315850"))
	_material("pine", Color("#254645"))
	_material("tips", Color("#43806a"))
	_material("distant", Color("#263a50"))
	_material("reed", Color("#496449"))
	_material("ember", Color("#ffb764"), 0.78)
	_material("ember_core", Color("#ffe3a1"), 0.85)
	_material("rune", Color("#61d4ce"), 0.50)
	_material("rune_dim", Color("#365a63"))
	_material("leather", Color("#242838"))
	_material("steel", Color("#8795a6"))
	_material("cloak", Color("#563446"))
	_material("gold", Color("#b49a67"))

func _mesh(kind: String) -> Mesh:
	if meshes.has(kind):
		return meshes[kind]
	var model: Mesh
	match kind:
		"box":
			var box := BoxMesh.new()
			box.size = Vector3.ONE
			model = box
		"stone":
			var poly := SphereMesh.new()
			poly.radial_segments = 6
			poly.rings = 2
			poly.radius = 0.5
			poly.height = 1.0
			model = poly
		"cone", "pillar":
			var cylinder := CylinderMesh.new()
			cylinder.radial_segments = 7
			cylinder.rings = 0
			cylinder.height = 1.0
			cylinder.bottom_radius = 0.5
			cylinder.top_radius = 0.025 if kind == "cone" else 0.40
			model = cylinder
		"diamond":
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var rim := [Vector3(0.5,0,0), Vector3(0,0,0.5), Vector3(-0.5,0,0), Vector3(0,0,-0.5)]
			for i in 4:
				var a: Vector3 = rim[i]
				var b: Vector3 = rim[(i + 1) % 4]
				for point in [Vector3(0,0.5,0), a, b, Vector3(0,-0.5,0), b, a]:
					surface.add_vertex(point)
			surface.generate_normals()
			model = surface.commit()
		_:
			model = BoxMesh.new()
	meshes[kind] = model
	return model

func _transform(pos: Vector3, dims: Vector3, spin: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(spin) * Basis.from_scale(dims), pos)

func _shape(kind: String, mat: String, pos: Vector3, dims: Vector3, spin := Vector3.ZERO) -> void:
	var id := kind + ":" + mat
	if not scenery.has(id):
		scenery[id] = []
	scenery[id].append(_transform(pos, dims, spin))

func _flush_scenery() -> void:
	for id in scenery.keys():
		var pair: PackedStringArray = id.split(":")
		var poses: Array = scenery[id]
		var rendered := MultiMeshInstance3D.new()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _mesh(pair[0])
		batch.instance_count = poses.size()
		for i in poses.size():
			batch.set_instance_transform(i, poses[i])
		rendered.multimesh = batch
		rendered.material_override = materials[pair[1]]
		if pair[1] in ["reed", "distant", "rune_dim"]:
			rendered.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rendered)
	scenery.clear()

func _part(parent: Node3D, kind: String, mat: String, pos: Vector3, dims: Vector3, spin := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _mesh(kind)
	part.material_override = materials[mat]
	part.transform = _transform(pos, dims, spin)
	parent.add_child(part)
	return part

func _solid(pos: Vector3, size: Vector3, spin: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = spin
	var block := BoxShape3D.new()
	block.size = size
	var shape := CollisionShape3D.new()
	shape.shape = block
	body.add_child(shape)
	add_child(body)
	return body

func _world_light() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://moonwood/moon.sky.gdshader")
	var night := Sky.new()
	night.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = night
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#93bad5")
	env.ambient_light_energy = 0.66
	env.fog_enabled = true
	env.fog_light_color = Color("#395464")
	env.fog_density = 0.013
	env.fog_sky_affect = 0.15
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42.0, 25.0, 0.0)
	moon.light_color = Color("#c4d9fc")
	moon.light_energy = 0.95
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 58.0
	add_child(moon)

func _ground() -> void:
	var field := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160.0, 160.0)
	field.mesh = plane
	var ground_mat := ShaderMaterial.new()
	ground_mat.shader = preload("res://moonwood/terrain.gdshader")
	field.material_override = ground_mat
	add_child(field)
	_solid(Vector3(0.0, -0.5, 0.0), Vector3(160.0, 1.0, 160.0))
	for side in [-1.0, 1.0]:
		_solid(Vector3(side * MAP_EDGE, 3.0, 0.0), Vector3(2, 6, 94))
		_solid(Vector3(0.0, 3.0, side * MAP_EDGE), Vector3(94, 6, 2))
	for i in 24:
		var a := float(i) / 24.0 * TAU
		var width := rng.randf_range(15.0, 30.0)
		var height := rng.randf_range(8.0, 25.0)
		_shape("cone", "distant", Vector3(cos(a) * 69.0, height * 0.25, sin(a) * 69.0), Vector3(width, height, width), Vector3(0, a, 0))

func _forest() -> void:
	for i in 170:
		var x := rng.randf_range(-45.5, 45.5)
		var z := rng.randf_range(-44.0, 43.0)
		if Vector2(x, z).distance_to(Vector2(0,12)) < 7.0:
			continue
		if absf(x - sin((z + 4.0) * 0.115) * 3.1) < 4.7 or (z < -12.0 and absf(x) < 10.0):
			continue
		if (Vector2(x,z) - Vector2(-14.0,3.0)).length() < 3.8 or (Vector2(x,z) - Vector2(16.0,-8.0)).length() < 3.8:
			continue
		var h := rng.randf_range(4.1, 10.2)
		var w := rng.randf_range(1.9, 3.55)
		var a := rng.randf_range(0.0, TAU)
		var wood := "bark" if i % 3 else "bark_light"
		var leaf := "pine" if i % 3 else "spruce"
		_shape("pillar", wood, Vector3(x, h * 0.29, z), Vector3(w * 0.22, h * 0.60, w * 0.21), Vector3(0, a, 0))
		for j in 3:
			var layer := float(j)
			var span := w * (1.30 - layer * 0.27)
			_shape("cone", leaf if j != 2 else "tips", Vector3(x, h * (0.48 + layer * 0.18), z), Vector3(span, h * 0.51, span), Vector3(0, a + layer * 0.12, 0))
		_solid(Vector3(x, 0.9, z), Vector3(w * 0.23, 1.8, w * 0.23), a)
	for i in 710:
		var x := rng.randf_range(-44.5, 44.5)
		var z := rng.randf_range(-44.5, 44.5)
		var path := absf(x - sin((z + 4.0) * 0.115) * 3.1)
		if path < 2.0 and i % 4 != 0:
			continue
		var a := rng.randf_range(0.0, TAU)
		if i % 8 == 0:
			var w := rng.randf_range(0.36, 1.70) if path > 2.4 else 0.36
			_shape("stone", "stone_dark" if i % 3 else "moss", Vector3(x, w * 0.16, z), Vector3(w, w * 0.52, w * 0.70), Vector3(0, a, 0))
			if w > 1.24 and path > 3.6 and Vector2(x,z).distance_to(Vector2(0,12)) > 7.0:
				_solid(Vector3(x, w * 0.2, z), Vector3(w * 0.78, w * 0.46, w * 0.51), a)
		else:
			var blade := rng.randf_range(0.17, 0.45)
			for j in 3:
				var off := (float(j) - 1.0) * 0.13
				_shape("cone", "reed" if i % 3 else "moss", Vector3(x + off, blade * 0.42, z), Vector3(0.09, blade, 0.075), Vector3(0, a, off * 2.2))

func _ruins() -> void:
	for side in [-1.0, 1.0]:
		for i in 7:
			var x := float(side) * 4.8
			var z := -15.0 - i * 2.2
			var rows := 1 + (i * 5 + int(side + 1.0)) % 3
			for row in rows:
				_shape("box", "stone" if row % 2 else "stone_dark", Vector3(x, 0.38 + row * 0.73, z + row * 0.08), Vector3(1.05, 0.69, 2.14), Vector3(0, rng.randf_range(-0.045, 0.045), 0))
			_solid(Vector3(x, rows * 0.36, z), Vector3(1.03, rows * 0.72, 2.10))
			if i % 2 == 0:
				_shape("stone", "moss", Vector3(x, rows * 0.72 + 0.08, z), Vector3(1.04, 0.24, 1.37))
		_brazier(Vector3(side * 3.10, 0, 7.0))
		_brazier(Vector3(side * 3.38, 0, -12.4))
		_brazier(Vector3(side * 3.18, 0, -28.6))
		for level in 5:
			_shape("box", "stone" if level % 2 else "stone_pale", exit_arch + Vector3(side * 2.02, 0.45 + level * 0.89, 0), Vector3(1.18, 0.86, 1.38), Vector3(0, 0.025 * side * level, 0))
		_solid(exit_arch + Vector3(side * 2.02, 2.2, 0), Vector3(1.18, 4.4, 1.38))
		for j in 2:
			_shape("box", "stone_dark", exit_arch + Vector3(side * (1.61 - j * 0.63), 4.49 + j * 0.42, 0), Vector3(0.92, 0.70, 1.30), Vector3(0,0,-side * (0.38 + j * 0.38)))
	_shape("box", "stone_pale", exit_arch + Vector3(0,5.35,0), Vector3(0.89,0.88,1.44))
	_shape("diamond", "rune_dim", exit_arch + Vector3(0,5.36,0.77), Vector3(0.48,0.55,0.2))
	for i in 18:
		var z := -16.8 - i * 0.64
		var x := rng.randf_range(-1.35, 1.35)
		_shape("box", "stone_dark", Vector3(x,0.035,z), Vector3(rng.randf_range(0.7,1.6),0.07,0.51), Vector3(0,rng.randf_range(-0.24,0.24),0))
	_make_shrine(Vector3(-14,0,3), "Pohon Tua")
	_make_shrine(Vector3(16,0,-8), "Batu Penjaga")
	_make_shrine(Vector3(0,0,-23), "Halaman Reruntuhan")
	gate_lock = _solid(exit_arch + Vector3(0, 1.15, 0), Vector3(2.83,2.3,0.27))
	for i in 8:
		_part(gate_lock, "box", "rune_dim", Vector3(-1.34 + i * 0.38, 0.15, 0), Vector3(0.08,2.6,0.10))
	for y in [-0.85, 0.80]:
		_part(gate_lock, "box", "rune_dim", Vector3(0,y,0), Vector3(2.80,0.08,0.10))
	var signpost := Label3D.new()
	signpost.text = "GERBANG BULAN"
	signpost.font_size = 28
	signpost.pixel_size = 0.009
	signpost.modulate = Color("#b7dbd5")
	signpost.position = exit_arch + Vector3(0,3.69,0.73)
	add_child(signpost)

func _brazier(at: Vector3) -> void:
	_shape("pillar", "stone_dark", at + Vector3.UP * 0.51, Vector3(0.5, 1.02, 0.5))
	_shape("pillar", "stone", at + Vector3.UP * 1.08, Vector3(0.75,0.24,0.75), Vector3(PI,0,0))
	_shape("diamond", "ember", at + Vector3.UP * 1.42, Vector3(0.29,0.64,0.29), Vector3(0,0,0.15))
	_shape("diamond", "ember_core", at + Vector3.UP * 1.29, Vector3(0.13,0.36,0.13))
	_solid(at + Vector3.UP * 0.48, Vector3(0.44,0.95,0.44))
	var glow := OmniLight3D.new()
	glow.position = at + Vector3.UP * 1.65
	glow.light_color = Color("#ffc183")
	glow.light_energy = 1.15
	glow.omni_range = 6.2
	add_child(glow)

func _make_shrine(at: Vector3, shrine_name: String) -> void:
	_shape("pillar", "stone_dark", at + Vector3.UP * 0.17, Vector3(2.05,0.34,2.05))
	_shape("pillar", "stone", at + Vector3.UP * 0.54, Vector3(0.84,0.74,0.84))
	_shape("pillar", "stone_pale", at + Vector3.UP * 0.91, Vector3(1.05,0.17,1.05))
	_solid(at + Vector3.UP * 0.34, Vector3(0.86,0.68,0.86))
	for i in 6:
		var a := float(i) * TAU / 6.0
		_shape("stone", "moss", at + Vector3(cos(a) * 1.63, 0.18, sin(a) * 1.63), Vector3(0.64,0.38,0.49), Vector3(0,a,0))
	var hovering := Node3D.new()
	hovering.position = at + Vector3.UP * 1.74
	add_child(hovering)
	var gem := _part(hovering, "diamond", "rune", Vector3.ZERO, Vector3(0.55,0.94,0.55))
	var glow := OmniLight3D.new()
	glow.light_color = Color("#87f7de")
	glow.light_energy = 1.23
	glow.omni_range = 5.8
	hovering.add_child(glow)
	var mark := Label3D.new()
	mark.text = shrine_name
	mark.font_size = 24
	mark.pixel_size = 0.009
	mark.modulate = Color("#b6e9dd")
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.position.y = 0.70
	hovering.add_child(mark)
	runes.append({"at": at, "hover": hovering, "gem": gem, "light": glow, "label": mark, "name": shrine_name, "taken": false})

func _player() -> void:
	player = CharacterBody3D.new()
	player.name = "Moonwalker"
	player.position = Vector3(0,0.04,12)
	player.collision_layer = 2
	player.collision_mask = 1
	player.floor_snap_length = 0.25
	var hitbox := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.68
	capsule.radius = 0.32
	hitbox.shape = capsule
	hitbox.position.y = 0.84
	player.add_child(hitbox)
	add_child(player)
	figure = Node3D.new()
	player.add_child(figure)
	_part(figure, "box", "leather", Vector3(0,1.08,0), Vector3(0.49,0.61,0.32))
	_part(figure, "box", "steel", Vector3(0,1.20,-0.128), Vector3(0.40,0.40,0.15))
	_part(figure, "box", "gold", Vector3(0,0.94,-0.132), Vector3(0.13,0.08,0.12))
	_part(figure, "stone", "leather", Vector3(0,1.59,0), Vector3(0.46,0.45,0.46))
	_part(figure, "box", "steel", Vector3(0,1.57,-0.17), Vector3(0.34,0.16,0.13))
	_part(figure, "box", "leather", Vector3(0,1.59,-0.235), Vector3(0.29,0.035,0.025))
	_part(figure, "box", "cloak", Vector3(0,1.36,0.06), Vector3(0.5,0.13,0.38))
	cape = Node3D.new()
	cape.position = Vector3(0,1.35,0.21)
	figure.add_child(cape)
	_part(cape, "box", "cloak", Vector3(0,-0.39,0), Vector3(0.55,0.80,0.075))
	_part(cape, "box", "gold", Vector3(0,-0.72,0.045), Vector3(0.46,0.035,0.019))
	_part(cape, "diamond", "gold", Vector3(0,-0.31,0.055), Vector3(0.14,0.20,0.03))
	for side in [-1.0,1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.131,0.80,0.006)
		figure.add_child(leg)
		_part(leg, "box", "leather", Vector3(0,-0.21,0), Vector3(0.17,0.44,0.20))
		_part(leg, "box", "steel", Vector3(0,-0.41,-0.035), Vector3(0.159,0.26,0.18))
		_part(leg, "box", "leather", Vector3(0,-0.65,-0.071), Vector3(0.20,0.21,0.34))
		legs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.312,1.30,0)
		figure.add_child(arm)
		_part(arm, "stone", "steel", Vector3(0,0,0), Vector3(0.25,0.25,0.31))
		_part(arm, "box", "leather", Vector3(0,-0.22,0), Vector3(0.17,0.46,0.18))
		_part(arm, "box", "steel", Vector3(0,-0.36,-0.03), Vector3(0.18,0.18,0.21))
		arms.append(arm)
	rig = Node3D.new()
	rig.position = player.position + Vector3.UP * 1.45
	add_child(rig)
	pitch = Node3D.new()
	pitch.rotation.x = tilt
	rig.add_child(pitch)
	camera_arm = SpringArm3D.new()
	camera_arm.spring_length = 5.7
	camera_arm.margin = 0.16
	camera_arm.collision_mask = 1
	var cam_shape := SphereShape3D.new()
	cam_shape.radius = 0.17
	camera_arm.shape = cam_shape
	pitch.add_child(camera_arm)
	camera_arm.add_excluded_object(player.get_rid())
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 66.0
	camera.near = 0.07
	camera.far = 125.0
	camera_arm.add_child(camera)

func _audio() -> void:
	music = AudioStreamPlayer.new()
	music.stream = MUSIC
	music.volume_db = -15.5
	add_child(music)
	music.play()
	step_sound = AudioStreamPlayer.new()
	step_sound.stream = FOOTSTEP
	step_sound.volume_db = -15.0
	add_child(step_sound)
	rune_sound = AudioStreamPlayer.new()
	rune_sound.stream = SHRINE_SFX
	rune_sound.volume_db = -11.0
	add_child(rune_sound)

func _label(parent: Control, caption: String, px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#0e1724"))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var heading := VBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.position = Vector2(29, 23)
	heading.add_theme_constant_override("separation", -3)
	root.add_child(heading)
	_label(heading, "N A M X O   /   3 D", 29, Color("#e4e8d8"))
	_label(heading, "BY ZAI X REY  ·  RERUNTUHAN HUTAN BULAN", 13, Color("#acd4d0"))
	task = _label(heading, "Pecahan Bulan  0 / 3", 18, Color("#e8d4a7"))
	task.position.y += 10
	var sound := Button.new()
	sound_button = sound
	sound.text = "Suara: ON"
	sound.focus_mode = Control.FOCUS_NONE
	sound.add_theme_font_size_override("font_size", 16)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.04,0.09,0.13,0.84)
	box.border_color = Color(0.58,0.78,0.74,0.56)
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	sound.add_theme_stylebox_override("normal", box)
	sound.add_theme_stylebox_override("hover", box)
	sound.add_theme_stylebox_override("pressed", box)
	root.add_child(sound)
	sound.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	sound.offset_left = -139
	sound.offset_right = -28
	sound.offset_top = 26
	sound.offset_bottom = 65
	sound.pressed.connect(_toggle_sound)
	hint = _label(root, "", 15, Color("#d0e2dc"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -204
	hint.offset_right = 204
	hint.offset_top = -48
	hint.offset_bottom = -23
	_set_hint()
	joystick = MOONWOOD_HUD.new()
	root.add_child(joystick)
	joystick.visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")

func _toggle_sound() -> void:
	muted = not muted
	music.stream_paused = muted
	if muted:
		step_sound.stop()
		rune_sound.stop()
	sound_button.text = "Suara: OFF" if muted else "Suara: ON"

func _set_hint() -> void:
	if finished:
		hint.text = "Gerbang Bulan terbuka · Map selesai"
	elif sigils == runes.size():
		hint.text = "Semua pecahan ditemukan · Lewati Gerbang Bulan"
	elif DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"):
		hint.text = "Kiri: gerak  •  Geser kanan: kamera"
	else:
		hint.text = "WASD / tombol panah  •  Tahan klik kanan untuk memutar kamera"

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(joystick):
		move_finger = -1
		look_finger = -1
		right_drag = false
		joystick.axis = Vector2.ZERO
		joystick.dragging = false
		joystick.queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_instance_valid(joystick):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		right_drag = event.pressed
	elif event is InputEventMouseMotion and right_drag:
		_look(event.relative)
	elif event is InputEventScreenTouch:
		var index: int = event.index
		if event.canceled or not event.pressed:
			if index == move_finger:
				move_finger = -1
				joystick.axis = Vector2.ZERO
				joystick.dragging = false
				joystick.queue_redraw()
			if index == look_finger:
				look_finger = -1
			return
		var screen := get_viewport().get_visible_rect().size
		if event.position.x < screen.x * 0.5 and move_finger == -1:
			move_finger = index
			joystick.origin = event.position
			joystick.dragging = true
			joystick.queue_redraw()
		elif event.position.x >= screen.x * 0.5 and look_finger == -1 and (event.position.y > 84.0 or event.position.x < screen.x - 150.0):
			look_finger = index
	elif event is InputEventScreenDrag:
		if event.index == move_finger:
			joystick.axis = ((event.position - joystick.origin) / 56.0).limit_length()
			joystick.queue_redraw()
		elif event.index == look_finger:
			_look(event.relative)

func _look(delta: Vector2) -> void:
	yaw = wrapf(yaw - delta.x * 0.008, -PI, PI)
	tilt = clampf(tilt - delta.y * 0.006, -0.78, 0.29)
	rig.rotation.y = yaw
	pitch.rotation.x = tilt

func _movement() -> Vector2:
	var input := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y += 1.0
	if move_finger != -1:
		input += joystick.axis
	return input.limit_length()

func _physics_process(delta: float) -> void:
	var input := _movement()
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)
	var speed := WALK_SPEED * (1.27 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	player.velocity.x = move_toward(player.velocity.x, direction.x * speed, delta * 36.0)
	player.velocity.z = move_toward(player.velocity.z, direction.z * speed, delta * 36.0)
	if not player.is_on_floor():
		player.velocity.y = maxf(player.velocity.y - 17.0 * delta, -30.0)
	else:
		player.velocity.y = -0.5
	player.move_and_slide()
	if player.position.y < -4.0:
		player.position = Vector3(0,0.05,12)
		player.velocity = Vector3.ZERO
	rig.position = rig.position.lerp(player.position + Vector3.UP * 1.51, 1.0 - exp(-delta * 16.0))
	if input.length_squared() > 0.015:
		figure.rotation.y = lerp_angle(figure.rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-delta * 19.0))
	var actual := Vector2(player.get_real_velocity().x, player.get_real_velocity().z).length()
	var stride := clampf(actual / WALK_SPEED, 0.0, 1.0)
	elapsed += delta
	walk_phase += delta * (4.0 + actual * 1.46)
	figure.position.y = absf(sin(walk_phase)) * stride * 0.045
	for i in 2:
		var swing := sin(walk_phase + i * PI) * stride
		legs[i].rotation.x = swing * 0.55
		arms[i].rotation.x = -swing * 0.33
	cape.rotation.x = -0.10 - stride * (0.22 + sin(walk_phase) * 0.05)
	if actual > 0.80 and player.is_on_floor():
		stride_time += delta
		if stride_time >= 0.41:
			stride_time = 0.0
			step_sound.pitch_scale = rng.randf_range(0.89,1.12)
			if not muted:
				step_sound.play()
	else:
		stride_time = 0.27
	_update_shrines(delta)

func _update_shrines(delta: float) -> void:
	for rune in runes:
		var at: Vector3 = rune["at"]
		var hover: Node3D = rune["hover"]
		hover.rotation.y += delta * 1.15
		hover.position.y = 1.74 + sin(elapsed * 2.25 + at.x) * 0.16
		if rune["taken"]:
			continue
		var range_to_player := Vector2(player.position.x - at.x, player.position.z - at.z).length()
		if range_to_player < 1.78:
			rune["taken"] = true
			rune["gem"].visible = false
			rune["light"].light_energy = 0.40
			rune["label"].text = "✓ " + rune["name"]
			sigils += 1
			if sigils == runes.size() and is_instance_valid(gate_lock):
				gate_lock.queue_free()
			task.text = "Pecahan Bulan  %d / %d" % [sigils, runes.size()]
			if not muted:
				rune_sound.play()
			_set_hint()
	if not finished and sigils == runes.size() and player.position.z < exit_arch.z - 1.10 and absf(player.position.x) < 1.35 and player.position.z > exit_arch.z - 4.0:
		finished = true
		task.text = "3 / 3  ·  Map selesai"
		if not muted:
			rune_sound.play()
		_set_hint()
