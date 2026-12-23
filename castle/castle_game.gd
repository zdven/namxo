extends Node3D

const DRESS = preload("res://castle/dressing.gd")
const HERO = preload("res://castle/hero.gd")
const ENEMY_MOTION = preload("res://castle/enemy_motion.gd")
const CONTACT_SHADOW = preload("res://castle/contact_shadow.gdshader")
const Bank = preload("res://castle/mesh_bank.gd")
const Progress = preload("res://castle/progression.gd")
const Controls = preload("res://castle/controls.gd")
const HUD = preload("res://castle/castle_ui.gd")
const STICK = preload("res://moonwood/hud.gd")
const OLD_MAP = preload("res://moonwood/moonwood.tscn")
const MUSIC = preload("res://moonwood/audio/moonwood.ogg")
const FOOT = preload("res://moonwood/audio/step.ogg")
const CHIME = preload("res://moonwood/audio/shrine.ogg")

var bank: RefCounted
var progress: RefCounted
var controls: Node
var ui: CanvasLayer
var stage: Node3D
var scene_name := ""
var world: WorldEnvironment
var castle_env: Environment
var castle_moon: DirectionalLight3D
var player: CharacterBody3D
var avatar
var companions: Array[Node3D] = []
var foes: Array[Dictionary] = []
var gate: StaticBody3D
var egg_visual: Node3D
var camera: Camera3D
var rig: Node3D
var tilt_node: Node3D
var spring: SpringArm3D
var forest: Node3D
var yaw := 0.20
var tilt := -0.20
var step_timer := 0.0
var time_in_stage := 0.0
var attack_cooldown := 0.0
var dash_cooldown := 0.0
var dash_time := 0.0
var invulnerable := 0.0
var spell_cooldown := 0.0
var breath_time := 0.0
var fire_target := Vector3.ZERO
var active_fx: Array[Dictionary] = []
var boss_hp := 1000
var kills := 0
var menu := ""
var graphic := 2
var vfx_amount := 100
var free_vfx := false
var volume := 78.0
var sensitivity := 55.0
var music: AudioStreamPlayer
var steps: AudioStreamPlayer
var reward: AudioStreamPlayer
var combat: AudioStreamPlayer
var fx_wav: AudioStreamWAV
var rng := RandomNumberGenerator.new()
var frame_option := 60
var banner_time := 0.0
var settings_file := ConfigFile.new()
var lobby_rot := 0.36
var pending_bind := ""
var pending_pad := false

func _ready() -> void:
	rng.seed = 95419
	bank = Bank.new()
	progress = Progress.new()
	progress.load_progress()
	controls = Controls.new()
	add_child(controls)
	controls.load_bindings()
	_make_environment()
	_audio()
	ui = HUD.new()
	ui.game = self
	add_child(ui)
	_load_settings()
	_enter("lobby")

func _make_environment() -> void:
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://castle/castle_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = shader
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8c9bfd")
	env.ambient_light_energy = 0.36
	env.fog_enabled = true
	env.fog_density = 0.031
	env.fog_light_color = Color("#323367")
	env.fog_sky_affect = 0.12
	world = WorldEnvironment.new()
	world.environment = env
	castle_env = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38,-33,0)
	moon.light_color = Color("#bfcaff")
	moon.light_energy = 1.02
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 34.0
	add_child(moon)
	castle_moon = moon

func _audio_player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.stream = stream
	a.volume_db = db
	add_child(a)
	return a

func _sound_sweep() -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = 24000
	var data := PackedByteArray()
	data.resize(9600)
	for i in 4800:
		var t := float(i) / 24000.0
		var e := minf(1.0,t*230.0) * exp(-t*24.0)
		var s := int((0.50*sin(TAU*(108.0*t - 126.0*t*t)) + 0.3*rng.randf_range(-1.0,1.0))*e*30000)
		data.encode_s16(i*2,s)
	sample.data = data
	return sample

func _audio() -> void:
	fx_wav = _sound_sweep()
	music = _audio_player(MUSIC,-16)
	steps = _audio_player(FOOT,-15)
	reward = _audio_player(CHIME,-9)
	combat = _audio_player(fx_wav,-9)
	music.play()

func _save_settings() -> void:
	settings_file.set_value("visual","graphic",graphic)
	settings_file.set_value("visual","vfx",vfx_amount)
	settings_file.set_value("visual","free_vfx",free_vfx)
	settings_file.set_value("visual","fps",frame_option)
	settings_file.set_value("audio","volume",volume)
	settings_file.set_value("camera","sensitivity",sensitivity)
	settings_file.set_value("input","mode",controls.mode)
	settings_file.save("user://castle_settings.cfg")

func _load_settings() -> void:
	settings_file.load("user://castle_settings.cfg")
	graphic = clampi(int(settings_file.get_value("visual","graphic",2)),0,3)
	vfx_amount = clampi(int(settings_file.get_value("visual","vfx",100)),30,150)
	free_vfx = bool(settings_file.get_value("visual","free_vfx",false))
	frame_option = int(settings_file.get_value("visual","fps",60))
	if frame_option not in [0,30,60,120]:
		frame_option = 60
	volume = clampf(float(settings_file.get_value("audio","volume",78)),0,100)
	sensitivity = clampf(float(settings_file.get_value("camera","sensitivity",55)),10,100)
	var input: String = str(settings_file.get_value("input","mode","Auto"))
	controls.mode = input if input in ["Auto","Touch","Keyboard","Gamepad"] else "Auto"
	_apply_settings()

func _apply_settings() -> void:
	get_viewport().scaling_3d_scale = [0.61,0.78,0.91,1.0][graphic]
	Engine.max_fps = frame_option
	castle_moon.shadow_enabled = graphic >= 2
	var db := linear_to_db(maxf(0.001,volume/100.0))
	music.volume_db = -15.0+db
	steps.volume_db = -15.0+db
	combat.volume_db = -10.0+db
	reward.volume_db = -9.0+db

func setting(key: String,value: Variant) -> void:
	match key:
		"graphic": graphic = clampi(int(value),0,3)
		"vfx": vfx_amount = clampi(int(value),30,150)
		"free_vfx": free_vfx = bool(value)
		"fps": frame_option = int(value)
		"volume": volume = float(value)
		"camera": sensitivity = float(value)
		"mode": controls.mode = str(value)
	_apply_settings()
	_save_settings()

func _stage_clear() -> void:
	if is_instance_valid(stage):
		stage.free()
	stage = Node3D.new()
	add_child(stage)
	player = null
	avatar = null
	camera = null
	forest = null
	gate = null
	egg_visual = null
	companions.clear()
	foes.clear()
	active_fx.clear()
	time_in_stage = 0.0
	breath_time = 0.0
	attack_cooldown = 0.0
	dash_cooldown = 0.0
	dash_time = 0.0
	spell_cooldown = 0.0
	invulnerable = 0.0
	menu = ""

func _ground(center: Vector3, dims: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var sh := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = dims
	sh.shape = box
	b.position = center
	b.add_child(sh)
	stage.add_child(b)
	return b

func _boundary(x: float, near: float, far: float) -> void:
	for side in [-1.0,1.0]:
		_ground(Vector3(x*side,2.6,(near+far)/2),Vector3(.5,5.2,near-far))
	for z in [near,far]:
		_ground(Vector3(0,2.6,z),Vector3(x*2.0,5.2,.5))

func _torch(at: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color("#ffae65")
	light.light_energy = 1.65
	light.omni_range = 5.8
	light.position = at
	stage.add_child(light)

func _enter(name: String) -> void:
	_stage_clear()
	scene_name = name
	controls.enabled_controls = name != "forest"
	if name == "forest":
		world.environment = null
		castle_moon.hide()
		music.stream_paused = true
		forest = OLD_MAP.instantiate()
		stage.add_child(forest)
		ui.render_stage("forest")
		return
	world.environment = castle_env
	castle_moon.show()
	music.stream_paused = false
	bank.place(stage,name)
	DRESS.populate(stage,name)
	match name:
		"lobby":
			_setup_lobby()
		"castle":
			_ground(Vector3(0,-.50,-6),Vector3(38,1,46))
			_boundary(11.65,10.5,-8.85)
			for k in [-1.0,1.0]:
				_ground(Vector3(k*6.55,3,-7.70),Vector3(7.7,6,4))
				for z in [3.0,-1.9,-6.8]:
					_torch(Vector3(3.8*k,1.62,z))
			gate = _ground(Vector3(0,1.45,-7.62),Vector3(4,2.9,.32))
			_move_actor(Vector3(0,.065,6.6),Vector3(.03,2.45,2.4))
			_enemy("castle","goblin",Vector3(-1.8,0,1.45),Vector3(-1.8,0,1.45),90)
			_enemy("castle","goblin2",Vector3(2.45,0,-1.6),Vector3(2.45,0,-1.6),100)
			kills = 0
			_toast("Misi: hadapi dua goblin, lalu buka Gerbang Bara.")
		"nursery":
			_ground(Vector3(0,-.5,0),Vector3(17,1,20))
			_boundary(6.8,9.5,-4.83)
			_ground(Vector3(1.0,.29,-.30),Vector3(2.25,.58,2.3))
			for k in [-1.0,1.0]:
				for z in [-2.0,2.0]:
					_torch(Vector3(3.7*k,1.62,z))
			if not progress.egg_found:
				egg_visual = Node3D.new()
				stage.add_child(egg_visual)
				bank.place(egg_visual,"nursery","egg")
			_move_actor(Vector3(0,.05,4),Vector3(.60,1.50,.55))
			_toast("Dekati telur di altar dan tekan Interaksi.")
		"summit":
			_ground(Vector3(0,-.5,-3),Vector3(22,1,26))
			_boundary(10.45,7,-14.75)
			_torch(Vector3(-4.8,1.45,0))
			_torch(Vector3(4.8,1.45,0))
			_move_actor(Vector3(0,.05,4.9),Vector3(.0,2.70,1.5))
			boss_hp = 1000
			_enemy("summit","dragon",Vector3(0,0,-5.2),Vector3(0,0,-5.2),1000,true)
			_toast("Naga Api: hindari garis semburan, lalu serang saat ia berhenti.")
	ui.render_stage(name)

func _setup_lobby() -> void:
	_torch(Vector3(-3.8,1.70,1.4))
	_torch(Vector3(3.8,1.70,1.4))
	avatar = HERO.new()
	avatar.position = Vector3(1.15,.25,-.9)
	stage.add_child(avatar)
	avatar.rotation.y = -0.12
	_equipment_glow(avatar)
	_make_pets(Vector3(2.20,.28,-.40))
	camera = Camera3D.new()
	camera.fov = 53
	stage.add_child(camera)
	camera.make_current()
	_lobby_camera()

func _lobby_camera() -> void:
	var focus := Vector3(.25,1.20,-.84)
	if menu in ["Loadout","Settings"]:
		focus.x -= .70
	camera.position = focus + Vector3(sin(lobby_rot)*5.8,1.23,cos(lobby_rot)*5.8)
	camera.look_at(focus)

func _equipment_glow(parent: Node3D) -> void:
	if progress.weapon_index == 0:
		return
	var m := MeshInstance3D.new()
	var blade := BoxMesh.new()
	blade.size = Vector3(.095,.70,.032)
	m.mesh = blade
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color("#4bc6a5") if progress.weapon_index == 1 else Color("#ffb166")
	tint.emission_enabled = true
	tint.emission = tint.albedo_color
	tint.emission_energy_multiplier = .60
	m.material_override = tint
	m.position = Vector3(.72,1.48,.45)
	m.rotation = Vector3(.48,-.30,-.55)
	parent.add_child(m)

func _make_pets(at: Vector3) -> void:
	for prior in companions:
		if is_instance_valid(prior): prior.queue_free()
	companions.clear()
	for id: String in progress.active_pets:
		var model := Node3D.new()
		model.position = at + Vector3(companions.size()*-.81,0,companions.size()*.34)
		stage.add_child(model)
		if id == "dragon":
			bank.place(model,"lobby","lpet",Vector3(2.23,.29,-.35))
		elif id == "fox":
			_make_fox(model)
		else:
			bank.place(model,"lobby","lmonkey",Vector3(.17,.24,-1.45))
		companions.append(model)

func _make_fox(model: Node3D) -> void:
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color("#e4a257")
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("#dddcca")
	for piece in [Vector4(0,.23,0,.50),Vector4(0,.34,.34,.34),Vector4(-.14,.49,.31,.12),Vector4(.14,.49,.31,.12),Vector4(0,.16,-.38,.30)]:
		var shape := SphereMesh.new()
		shape.radial_segments = 6
		shape.rings = 3
		shape.radius = piece.w*.5
		shape.height = piece.w*.66
		var n := MeshInstance3D.new()
		n.mesh = shape
		n.position = Vector3(piece.x,piece.y,piece.z)
		n.material_override = pale if piece.z < 0 else tint
		model.add_child(n)

func _move_actor(at: Vector3, focus: Vector3) -> void:
	player = CharacterBody3D.new()
	player.position = at
	player.collision_layer = 2
	player.collision_mask = 1
	player.floor_snap_length = .21
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.height = 1.73
	c.radius = .32
	cs.position.y = .86
	cs.shape = c
	player.add_child(cs)
	stage.add_child(player)
	avatar = HERO.new()
	avatar.rotation.y = PI
	player.add_child(avatar)
	_contact_shadow(player,Vector2(1.42,1.08))
	_equipment_glow(avatar)
	_make_pets(at+Vector3(1.12,0,-.35))
	yaw = .13
	tilt = -.20
	rig = Node3D.new()
	rig.rotation.y = yaw
	rig.position = focus + Vector3(0,-.60,1.25)
	stage.add_child(rig)
	tilt_node = Node3D.new()
	tilt_node.rotation.x = tilt
	rig.add_child(tilt_node)
	spring = SpringArm3D.new()
	spring.spring_length = 5.5
	spring.margin = .11
	spring.collision_mask = 1
	var shape := SphereShape3D.new()
	shape.radius = .14
	spring.shape = shape
	tilt_node.add_child(spring)
	spring.add_excluded_object(player.get_rid())
	camera = Camera3D.new()
	camera.fov = 58
	camera.near = .07
	camera.far = 145
	spring.add_child(camera)
	camera.make_current()

func _contact_shadow(parent: Node3D, extent: Vector2) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = extent
	var mat := ShaderMaterial.new()
	mat.shader = CONTACT_SHADOW
	var contact := MeshInstance3D.new()
	contact.mesh = mesh
	contact.material_override = mat
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact.position.y = .016
	parent.add_child(contact)

func _enemy(stage_id: String, id: String, pos: Vector3, origin: Vector3, hp: int, boss := false) -> void:
	var model := ENEMY_MOTION.new()
	model.position = pos
	stage.add_child(model)
	model.build(bank,stage_id,id,origin,boss)
	_contact_shadow(model,Vector2(7.2,4.3) if boss else Vector2(1.3,.95))
	foes.append({"node":model,"hp":hp,"boss":boss,"cooldown":2.6 if boss else .45,"flash":0.0,"start":pos})

func _toast(message: String) -> void:
	banner_time = 3.7
	if is_instance_valid(ui):
		ui.toast(message)

func action(name: String) -> void:
	controls.trigger(name)

func choose_map(name: String) -> void:
	if name == "castle":
		progress.reset_run()
	_enter(name)

func open_menu(value: String) -> void:
	menu = "" if menu == value else value
	controls.enabled_controls = menu.is_empty() and scene_name != "forest"
	if scene_name == "lobby":
		_lobby_camera()
	ui.render_stage(scene_name)

func refresh_lobby_menu(value: String) -> void:
	_enter("lobby")
	open_menu(value)

func remap(id: String,is_pad: bool) -> void:
	pending_bind = id
	pending_pad = is_pad
	_toast("Tekan tombol gamepad baru." if is_pad else "Tekan tombol keyboard baru.")

func _input(event: InputEvent) -> void:
	if pending_bind.is_empty() or not is_instance_valid(controls):
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		pending_bind = ""
		_toast("Remap dibatalkan.")
		get_viewport().set_input_as_handled()
	elif not pending_pad and event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		controls.set_binding(pending_bind,key)
		controls.save_bindings()
		pending_bind = ""
		ui.render_stage(scene_name)
		_toast("Tombol keyboard disimpan.")
		get_viewport().set_input_as_handled()
	elif pending_pad and event is InputEventJoypadButton and event.pressed:
		controls.set_joy_binding(pending_bind,event.button_index)
		controls.save_bindings()
		pending_bind = ""
		ui.render_stage(scene_name)
		_toast("Tombol gamepad disimpan.")
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not is_instance_valid(ui):
		return
	if banner_time > 0:
		banner_time -= delta
		if banner_time <= 0:
			ui.toast("")
	ui.tick()
	if scene_name == "forest":
		if is_instance_valid(forest) and forest.sigils >= 3 and not progress.pet_ids.has("cloud"):
			progress.acquire_cloud()
			if progress.level >= 10:
				progress.acquire_fox()
			reward.play()
			_toast("Kera Awan bergabung. Dia tersedia di lobi.")
	elif scene_name == "lobby" and is_instance_valid(camera):
		avatar.animate(0,delta)
		var look: Vector2 = controls.consume_look()
		lobby_rot = clampf(lobby_rot - look.x * 0.005,-.60,.90)
		_lobby_camera()
	time_in_stage += delta

func _physics_process(delta: float) -> void:
	if not is_instance_valid(controls):
		return
	if controls.consume_action("pause"):
		open_menu("Settings")
	if not is_instance_valid(player) or not menu.is_empty():
		return
	attack_cooldown = maxf(0.0,attack_cooldown-delta)
	dash_cooldown = maxf(0.0,dash_cooldown-delta)
	dash_time = maxf(0.0,dash_time-delta)
	spell_cooldown = maxf(0.0,spell_cooldown-delta)
	invulnerable = maxf(0.0,invulnerable-delta)
	var look: Vector2 = controls.consume_look()
	var factor := .003 + sensitivity * .000084
	yaw = wrapf(yaw-look.x*factor,-PI,PI)
	tilt = clampf(tilt-look.y*factor*.76,-.73,.27)
	rig.rotation.y = yaw
	tilt_node.rotation.x = tilt
	var mv: Vector2 = controls.movement()
	var d := Vector3(mv.x,0,mv.y).rotated(Vector3.UP,yaw)
	if controls.consume_action("dash") and dash_cooldown <= 0:
		avatar.dash_pose()
		dash_time = .25
		dash_cooldown = 1.35
		invulnerable = .37
		_fx(player.position+.45*Vector3.UP,d.normalized(),false,.75)
	if dash_time > 0 and d.length_squared() < .01:
		d = Vector3(0,0,1).rotated(Vector3.UP,avatar.rotation.y)
	var speed := 13.7 if dash_time > 0 else 5.8
	player.velocity.x = move_toward(player.velocity.x,d.x*speed,delta*40)
	player.velocity.z = move_toward(player.velocity.z,d.z*speed,delta*40)
	player.velocity.y = minf(-.5, player.velocity.y-delta*17.0) if not player.is_on_floor() else -.5
	player.move_and_slide()
	var actual := Vector2(player.get_real_velocity().x,player.get_real_velocity().z).length()
	if d.length_squared() > .02:
		avatar.rotation.y = lerp_angle(avatar.rotation.y,atan2(d.x,d.z),1.0-exp(-delta*17.0))
	avatar.animate(actual,delta)
	if actual > 1.15:
		step_timer += delta
		if step_timer >= .36:
			step_timer = 0.0
			steps.pitch_scale = rng.randf_range(.85,1.12)
			steps.play()
	else:
		step_timer = .18
	rig.position = rig.position.lerp(player.position+Vector3.UP*1.54,1.0-exp(-delta*14.5))
	for i in companions.size():
		var pet := companions[i]
		var target := player.position+Vector3(1.05+i*.53,.06,.89+i*.25).rotated(Vector3.UP,avatar.rotation.y)
		pet.position = pet.position.lerp(target,1.0-exp(-delta*3.15))
		pet.rotation.y = lerp_angle(pet.rotation.y,avatar.rotation.y,delta*4)
	if controls.consume_action("attack"):
		_attack(false)
	if controls.consume_action("skill"):
		_attack(true)
	if controls.consume_action("potion"):
		if progress.heal():
			reward.play()
			_fx(player.position+Vector3.UP*.4,Vector3.UP,false,.52)
			_toast("Potion dipakai. HP pulih.")
		else:
			_toast("HP penuh atau potion habis.")
	if controls.consume_action("interact"):
		_interact()
		return
	_update_enemies(delta)
	_update_fx(delta)

func _damage(amount: int) -> void:
	if invulnerable > 0.0:
		return
	invulnerable = .89
	progress.hp = maxi(0,progress.hp-amount)
	combat.play()
	if progress.hp <= 0:
		progress.reset_run()
		_enter("lobby")
		_toast("Kembali ke lobi. Pet dan skill tetap tersimpan.")

func _attack(skill: bool) -> void:
	if skill:
		if spell_cooldown > 0:
			return
		if not progress.fire_unlocked and not progress.goblin_skill_unlocked:
			_toast("Skill belum terbuka. Kumpulkan esensi atau kalahkan bos.")
			return
		spell_cooldown = 4.0
	else:
		if attack_cooldown > 0:
			return
		attack_cooldown = .42
	var forward := Vector3(0,0,1).rotated(Vector3.UP,avatar.rotation.y)
	avatar.attack_pose()
	var force := 1.05 if skill else .63
	_fx(player.position + Vector3.UP*1.05 + forward*.45,forward,skill and progress.fire_unlocked,force)
	combat.pitch_scale = .78 if skill else 1.07
	combat.play()
	for e: Dictionary in foes:
		if int(e["hp"]) <= 0:
			continue
		var enemy: Node3D = e["node"]
		var diff := enemy.position - player.position
		var length := Vector2(diff.x,diff.z).length()
		if length > (6.5 if skill else (4.0 if e["boss"] else 2.5)):
			continue
		if length > .85 and forward.dot(Vector3(diff.x,0,diff.z).normalized()) < .18:
			continue
		var dmg: int = ((135 + progress.fire_rank*25) if skill and progress.fire_unlocked else 95) if skill else (118 + progress.weapon_index*19 if e["boss"] else (48+progress.weapon_index*8))
		if progress.active_pets.has("dragon"):
			dmg += 9 + progress.pet_level("dragon")*4
		e["hp"] = maxi(0,int(e["hp"])-dmg)
		e["flash"] = .20
		if e["boss"]:
			boss_hp = e["hp"]
		if int(e["hp"]) == 0:
			enemy.hide()
			reward.play()
			if e["boss"]:
				progress.defeat_boss()
				if progress.level >= 10:
					progress.acquire_fox()
				_toast("Naga Api tumbang. Warisan Api terbuka! Interaksi untuk pulang.")
			else:
				kills += 1
				progress.defeat_goblin()
				_toast("Goblin kalah. +10%% esensi; %d / 2 penjaga tumbang." % kills)

func _update_enemies(delta: float) -> void:
	for e: Dictionary in foes:
		if int(e["hp"]) <= 0 or not is_instance_valid(player):
			continue
		var actor: Node3D = e["node"]
		var diff := player.position - actor.position
		diff.y = 0
		var length := diff.length()
		var heading := diff.normalized()
		if length > .01:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(heading.x,heading.z),delta*8)
		e["cooldown"] = float(e["cooldown"])-delta
		var flash := float(e["flash"])
		e["flash"] = maxf(0.0,flash-delta)
		var closing: bool = not e["boss"] and length < 8.2 and length > 1.23 and flash <= .0
		actor.position.y = (.014*absf(sin(time_in_stage*11.0)) if closing else 0.0) + (flash*.16)
		actor.animate(delta,closing,flash,breath_time)
		if not e["boss"]:
			if length < 8.2 and length > 1.23:
				actor.position += heading * delta * (1.56 if flash <= .0 else .4)
			if length < 1.45 and float(e["cooldown"]) <= 0:
				e["cooldown"] = 1.32
				actor.strike()
				_damage(11)
		elif float(e["cooldown"]) <= 0:
			e["cooldown"] = 4.35
			breath_time = 1.65
			fire_target = heading
			_toast("Naga menghirup udara... lari ke samping!")
	if breath_time > 0 and is_instance_valid(player):
		var old := breath_time
		breath_time = maxf(0.0,breath_time-delta)
		if old > .91 and breath_time <= .91:
			_fx(Vector3(0,3.45,-1.9),fire_target,true,1.8)
			combat.pitch_scale = .47
			combat.play()
			var q := player.position-Vector3(0,0,-5.2)
			if q.length() < 13.0 and q.normalized().dot(fire_target) > .89:
				_damage(30)

func _interact() -> void:
	match scene_name:
		"castle":
			if player.position.z > -4.6:
				_toast("Dekatkan diri ke Gerbang Bara.")
			elif kills < 2:
				_toast("Gerbang masih terkunci. Hadapi kedua goblin.")
			else:
				_enter("nursery")
		"nursery":
			var near_egg := Vector2(player.position.x-1.0,player.position.z+.3).length()<2.65
			if near_egg and not progress.egg_found:
				progress.claim_egg()
				if is_instance_valid(egg_visual): egg_visual.hide()
				reward.play()
				_toast("Telur ditemukan. Interaksi sekali lagi untuk menetas.")
			elif near_egg and not progress.hatched:
				progress.hatch_egg()
				reward.play()
				_make_pets(player.position+Vector3(1.1,.03,.25))
				_toast("Anak Naga menetas! Jalan ke pintu belakang untuk naik.")
			elif player.position.z < -2.03 and progress.hatched:
				_enter("summit")
			else:
				_toast("Telur ada di altar. Pintu menara ada di belakang ruangan.")
		"summit":
			if boss_hp <= 0:
				_enter("lobby")
			else:
				_toast("Pintu pulang terbuka setelah Naga Api kalah.")

func _fx(at: Vector3,direction: Vector3,fire: bool,power: float) -> void:
	if active_fx.size() > (22 if free_vfx else 12) or not is_instance_valid(stage):
		return
	var n := Node3D.new()
	n.position = at
	stage.add_child(n)
	var particle := GPUParticles3D.new()
	var amount := int((66 if fire else 23) * (2.0 if free_vfx else vfx_amount/100.0) * minf(power,1.55))
	particle.amount = clampi(amount,7,210)
	particle.lifetime = 1.31 if fire else .62
	particle.one_shot = true
	particle.explosiveness = .30 if power > 1.4 else .76
	particle.visibility_aabb = AABB(Vector3(-16,-8,-16),Vector3(32,23,32))
	var proc := ParticleProcessMaterial.new()
	proc.direction = direction if direction.length_squared()>.01 else Vector3.UP
	proc.spread = 21.0 if fire else 55.0
	proc.initial_velocity_min = 3.0 if fire else 1.4
	proc.initial_velocity_max = 13.4 if power > 1.4 else (7.4 if fire else 4.0)
	proc.gravity = Vector3(1.15,-2.6,0) if fire else Vector3(0,-3.1,0)
	proc.scale_min = .38
	proc.scale_max = 2.15 if fire else 1.3
	var ramp := Gradient.new()
	ramp.set_color(0, Color("#ffe899") if fire else Color("#a7eff2"))
	ramp.set_color(1, Color(1,.19,.035,0.0) if fire else Color(.31,.52,.75,.05))
	var curve := GradientTexture1D.new()
	curve.gradient = ramp
	proc.color_ramp = curve
	particle.process_material = proc
	var prism := SphereMesh.new()
	prism.radius = .075 if fire else .034
	prism.height = prism.radius*2
	prism.radial_segments = 5
	prism.rings = 2
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	prism.material = m
	particle.draw_pass_1 = prism
	n.add_child(particle)
	particle.emitting = true
	if fire:
		var glow := OmniLight3D.new()
		glow.light_color = Color("#ff8448")
		glow.light_energy = power
		glow.omni_range = 6.5
		n.add_child(glow)
	active_fx.append({"node":n,"life":1.8 if fire else .95})

func _update_fx(delta: float) -> void:
	for i in range(active_fx.size()-1,-1,-1):
		var e: Dictionary = active_fx[i]
		e["life"] = float(e["life"])-delta
		if e["life"] <= 0:
			e["node"].queue_free()
			active_fx.remove_at(i)
