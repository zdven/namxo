extends RefCounted

static func _surface(color: Color, emit := 0.0) -> StandardMaterial3D:
	var tint := StandardMaterial3D.new()
	tint.albedo_color = color
	tint.roughness = .92
	if emit > .0:
		tint.emission_enabled = true
		tint.emission = color
		tint.emission_energy_multiplier = emit
	return tint

static func _batch(parent: Node3D, geom: Mesh, tint: Material, poses: Array) -> void:
	if poses.is_empty(): return
	var inst := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = geom
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
	inst.multimesh = batch
	inst.material_override = tint
	parent.add_child(inst)

static func _pose(pos: Vector3, dims: Vector3, angle := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(angle)*Basis.from_scale(dims),pos)

static func _span(a: Vector3,b: Vector3, thickness: float) -> Transform3D:
	var dir := b-a
	var turn := Quaternion(Vector3.UP,dir.normalized())
	return Transform3D(Basis(turn)*Basis.from_scale(Vector3(thickness,dir.length(),thickness)),a+dir*.5)

static func populate(parent: Node3D,name: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 104413
	var rock := SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 3
	rock.radius = .50
	rock.height = 1.0
	var branch_mesh := CylinderMesh.new()
	branch_mesh.height = 1.0
	branch_mesh.top_radius = .26
	branch_mesh.bottom_radius = .5
	branch_mesh.radial_segments = 7
	branch_mesh.rings = 0
	var leaves_mesh := SphereMesh.new()
	leaves_mesh.radial_segments = 6
	leaves_mesh.rings = 2
	leaves_mesh.radius = .5
	leaves_mesh.height = 1.0
	var bark: Array = []
	var lavender: Array = []
	var violet: Array = []
	var leaves: Array = []
	var debris: Array = []
	var moss: Array = []
	var rubble: Array = []
	var grasses: Array = []
	var ground_flora: Array = []
	var tint_petal := _surface(Color("#6c407e"))
	var tint_rose := _surface(Color("#a468ab"),.09)
	var tint_moss := _surface(Color("#294f40"))
	var tint_ivory := _surface(Color("#544966"))
	var tint_bark := _surface(Color("#2d263b"))
	var tint_rubble := _surface(Color("#454b62"))
	var tint_grass := _surface(Color("#356958"))
	var tint_flora := _surface(Color("#6786ba"),.17)
	if name in ["castle","lobby"]:
		var placements := [Vector3(-5.15,0,4.0),Vector3(7.35,0,-3.4),Vector3(-10.25,0,-8.3),Vector3(11.0,0,-13.4)] if name=="castle" else [Vector3(-4.85,0,-2.9),Vector3(5.8,0,-6.8)]
		for at: Vector3 in placements:
			var height := rng.randf_range(3.80,5.65)
			var p := at+Vector3(0,height*.47,0)
			var q := at+Vector3(.52,height*.82,.19)
			bark.append(_span(at-Vector3.UP*.11,p,.55))
			bark.append(_span(p,q,.39))
			for i in 7:
				var ang := i * TAU / 7.0
				var tip := at+Vector3(cos(ang)*rng.randf_range(1.08,2.08),height*rng.randf_range(.73,1.14),sin(ang)*rng.randf_range(.92,1.77))
				bark.append(_span(p,tip,.22 if i%2 else .31))
				for j in 16:
					var off := Vector3(rng.randfn(0,.54),rng.randfn(0,.29),rng.randfn(0,.49))
					var wide := rng.randf_range(.36,.99)
					var xf := _pose(tip+off,Vector3(wide,wide*.49,wide*.86),Vector3(.12,ang,.25))
					(lavender if j%5 else violet).append(xf)
			for i in 28:
				var a := rng.randf_range(0.0,TAU)
				var dist := rng.randf_range(.62,2.55)
				var land := at+Vector3(cos(a)*dist,.03,sin(a)*dist)
				debris.append(_pose(land,Vector3(.11,.021,.075),Vector3(0,a,0)))
		for i in 35:
			var sign_ := -1.0 if i%2 else 1.0
			var pos := Vector3(sign_*rng.randf_range(2.9,9.9),.09,rng.randf_range(-6.6,7.0))
			var k := rng.randf_range(.17,.54)
			rubble.append(_pose(pos,Vector3(k,k*.54,k*.78),Vector3(.2,rng.randf_range(0,TAU),.17)))
			moss.append(_pose(pos+Vector3(.08,.067,0),Vector3(k*.81,.058,k*.63)))
		for i in 76:
			var side := -1.0 if i%2 else 1.0
			var z := rng.randf_range(-6.4,7.0)
			var x := side*(2.4+pow(rng.randf(),.37)*7.5)
			if name == "lobby" and (absf(x)>5.9 or z>2.8): continue
			var at := Vector3(x,.008,z)
			for blade in rng.randi_range(3,7):
				var off := Vector3(rng.randf_range(-.19,.19),0,rng.randf_range(-.18,.18))
				var tip := at+off*2.15+Vector3.UP*rng.randf_range(.11,.30)
				grasses.append(_span(at+off,tip,rng.randf_range(.023,.048)))
			if i%5 == 0:
				for fl in 4:
					var pos := at+Vector3(.11*fl,.115+.021*fl,.14*sin(float(fl)))
					ground_flora.append(_pose(pos,Vector3(.075,.061,.094)))
	if name in ["castle","nursery"]:
		for step in (8 if name=="castle" else 5):
			var x := -8.55+step*2.42 if name=="castle" else -5.65+step*2.49
			var y := rng.randf_range(4.1,6.8)
			var z := -6.74 if name=="castle" else -4.57
			var last := Vector3(x,y,z)
			for n in 9:
				var next := last+Vector3(rng.randf_range(-.23,.23),-rng.randf_range(.19,.35),rng.randf_range(.010,.031))
				bark.append(_span(last,next,.048))
				for side in [-1.0,1.0]:
					var v := next+Vector3(side*rng.randf_range(.075,.23),-.03,.045)
					leaves.append(_pose(v,Vector3(.29,.18,.089),Vector3(.25,0,side*rng.randf_range(.2,.74))))
				last=next
	_batch(parent,branch_mesh,tint_bark,bark)
	_batch(parent,leaves_mesh,tint_petal,lavender)
	_batch(parent,leaves_mesh,tint_rose,violet)
	_batch(parent,leaves_mesh,tint_moss,leaves)
	_batch(parent,leaves_mesh,tint_ivory,debris)
	_batch(parent,leaves_mesh,tint_moss,moss)
	_batch(parent,rock,tint_rubble,rubble)
	_batch(parent,branch_mesh,tint_grass,grasses)
	_batch(parent,leaves_mesh,tint_flora,ground_flora)
