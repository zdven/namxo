extends Node3D

var body: Node3D
var head: Node3D
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var boots: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var cloak: Array[Node3D] = []
var sword: Node3D
var phase := 0.0
var elapsed := 0.0
var swing := -1.0
var evade := -1.0
var motion := 0.0
var palette: Dictionary

func _ready() -> void:
	_build()

func _mat(rgb: String, metallic := 0.0, rough := .86) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(rgb)
	m.metallic = metallic
	m.roughness = rough
	return m

func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n

func _put(parent: Node3D, mesh: Mesh, used: String, at: Vector3, size: Vector3, rotation_data := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = palette[used]
	n.position = at
	n.rotation = rotation_data
	n.scale = size
	parent.add_child(n)
	return n

func _oval(p: Node3D, used: String, center: Vector3, size: Vector3, r := Vector3.ZERO) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = .5
	m.height = 1.0
	m.radial_segments = 12
	m.rings = 7
	return _put(p,m,used,center,size,r)

func _box(p: Node3D, used: String, at: Vector3, size: Vector3, r := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = Vector3.ONE
	return _put(p,m,used,at,size,r)

func _shard(p: Node3D, used: String, a: Vector3, b: Vector3, width: float, depth: float, bend := Vector3.ZERO) -> void:
	var d := (b-a).normalized()
	var side := d.cross(Vector3.FORWARD).normalized()
	if side.length_squared()<.001: side = Vector3.RIGHT
	var other := d.cross(side).normalized()
	var mid := a.lerp(b,.43)+bend
	var q := [a+side*width*.38,a+other*depth*.37,a-side*width*.38,a-other*depth*.37]
	var r := [mid+side*width*.55,mid+other*depth*.55,mid-side*width*.55,mid-other*depth*.55]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	for i in 4:
		var j := (i+1)%4
		for v in [q[i],r[i],q[j],q[j],r[i],r[j],r[i],b,r[j],q[j],a,q[i]]:s.add_vertex(v)
	s.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = s.commit()
	n.material_override = palette[used]
	p.add_child(n)

func _coat(p: Node3D, at: Vector3, span: Vector2, shift: float) -> Node3D:
	var joint := _pivot(p,at)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts := [Vector3(-span.x*.5,0,0),Vector3(span.x*.5,0,0),Vector3(span.x*.56+shift,-span.y,-.05),Vector3(-span.x*.58+shift,-span.y,-.03)]
	for i: int in [0,1,2,0,2,3]:
		s.add_vertex(verts[i])
	s.generate_normals()
	var mat := MeshInstance3D.new()
	mat.mesh = s.commit()
	mat.material_override = palette["coat"]
	joint.add_child(mat)
	_shard(joint,"coat_trim",Vector3(-span.x*.49,0,.002),Vector3(-span.x*.58+shift,-span.y,-.018),.019,.021)
	_shard(joint,"coat_trim",Vector3(span.x*.49,0,.002),Vector3(span.x*.56+shift,-span.y,-.045),.019,.021)
	return joint

func _build() -> void:
	palette = {
		"skin":_mat("#d7ad9b"),"nose":_mat("#ecbeb0"),"hair":_mat("#10142c"),
		"hair_hi":_mat("#262d51",.04,.78),"hair_dark":_mat("#080e24"),
		"ink":_mat("#111820"),"leather":_mat("#282239"),"jacket":_mat("#151f36"),
		"coat":_mat("#241c42"),"coat_trim":_mat("#535182"),"iron":_mat("#52617c",.45,.48),
		"titan":_mat("#8996ba",.56,.43),"braid":_mat("#bb9770",.45,.55),
		"light":_mat("#ece7f3",.16,.63),"iris":_mat("#5954ae",.14,.55),
		"silver":_mat("#a9a8e6",.45,.36),"blade":_mat("#737bb0",.64,.42)
	}
	palette["coat"].cull_mode = BaseMaterial3D.CULL_DISABLED
	palette["silver"].emission_enabled = true
	palette["silver"].emission = Color("#7354dc")
	palette["silver"].emission_energy_multiplier = .22
	body = _pivot(self,Vector3.ZERO)
	_oval(body,"jacket",Vector3(0,1.10,0),Vector3(.51,.66,.36))
	_oval(body,"leather",Vector3(0,.86,0),Vector3(.49,.31,.33))
	_oval(body,"skin",Vector3(0,1.45,.01),Vector3(.19,.19,.23))
	_oval(body,"coat",Vector3(0,1.38,-.01),Vector3(.54,.22,.42))
	_shard(body,"iron",Vector3(-.23,1.30,.175),Vector3(.19,.98,.172),.115,.09)
	_shard(body,"iron",Vector3(.20,1.30,.175),Vector3(-.19,.98,.171),.081,.08)
	_box(body,"leather",Vector3(0,.96,.18),Vector3(.49,.102,.071))
	_box(body,"braid",Vector3(.05,.956,.227),Vector3(.125,.073,.038))
	_box(body,"jacket",Vector3(.051,.956,.251),Vector3(.071,.041,.013))
	for k in [-1.0,1.0]:
		for i in 3:
			_box(body,"braid",Vector3(k*(.035+.031*i),1.25-.088*i,.20),Vector3(.071,.018,.020),Vector3(0,0,k*.21))
		_oval(body,"iron",Vector3(k*.233,1.28,-.015),Vector3(.255,.21,.35))
		_shard(body,"titan",Vector3(k*.18,1.36,.11),Vector3(k*.39,1.26,.11),.10,.12)
		_oval(body,"leather",Vector3(k*.247,.979,-.05),Vector3(.13,.20,.19))
	head = _pivot(body,Vector3(0,1.67,.018))
	head.scale = Vector3(1.15,1.12,1.10)
	_oval(head,"skin",Vector3(0,.005,0),Vector3(.49,.53,.458))
	_oval(head,"skin",Vector3(0,-.109,.13),Vector3(.37,.28,.205))
	_oval(head,"nose",Vector3(0,-.053,.216),Vector3(.068,.085,.074))
	_oval(head,"leather",Vector3(0,-.159,.209),Vector3(.088,.014,.012))
	_oval(head,"hair",Vector3(0,.10,-.051),Vector3(.551,.42,.508))
	_oval(head,"hair_dark",Vector3(0,.032,-.107),Vector3(.531,.45,.37))
	for k in [-1.0,1.0]:
		_oval(head,"skin",Vector3(k*.237,-.009,.002),Vector3(.085,.132,.11))
		var eye_rot := Vector3(0,k*.14,.09*k)
		_oval(head,"ink",Vector3(k*.107,.004,.216),Vector3(.147,.074,.031),eye_rot)
		_oval(head,"light",Vector3(k*.107,.000,.228),Vector3(.127,.061,.021),eye_rot)
		_oval(head,"iris",Vector3(k*.109,-.001,.239),Vector3(.058,.062,.024),eye_rot)
		_oval(head,"ink",Vector3(k*.109,-.002,.248),Vector3(.025,.038,.017),eye_rot)
		_oval(head,"light",Vector3(k*.109-.013,.011,.255),Vector3(.016,.013,.013))
		_shard(head,"hair_dark",Vector3(k*.038,.046,.239),Vector3(k*.178,.067,.195),.033,.021)
		for i in 4:
			var x: float = k*(.090+.042*i)
			_shard(head,"hair_hi" if i==1 else "hair",Vector3(x,.18-.027*i,-.057),Vector3(k*(.153+.043*i),-.26+.048*i,-.13+.02*i),.126,.105,Vector3(k*.047,.0,-.028))
		_shard(head,"hair_hi",Vector3(k*.14,.176,.03),Vector3(k*.36,.119,-.11),.146,.12)
	_shard(head,"hair",Vector3(-.18,.18,.135),Vector3(-.075,-.067,.275),.171,.092,Vector3(-.008,.006,.048))
	_shard(head,"hair_hi",Vector3(-.12,.23,.095),Vector3(.095,-.053,.275),.154,.084,Vector3(.012,.005,.049))
	_shard(head,"hair",Vector3(.065,.24,.09),Vector3(.195,-.071,.226),.183,.103,Vector3(.026,.008,.05))
	_shard(head,"hair_hi",Vector3(-.028,.23,-.02),Vector3(-.22,.283,-.13),.13,.11)
	_shard(head,"hair",Vector3(.066,.224,-.072),Vector3(.194,.294,-.23),.152,.115)
	_shard(head,"hair_hi",Vector3(-.14,.19,-.09),Vector3(-.32,.31,-.21),.155,.105)
	_shard(head,"hair",Vector3(.04,.22,-.12),Vector3(-.045,.35,-.27),.169,.132)
	_shard(head,"hair_hi",Vector3(.21,.145,-.01),Vector3(.35,.20,-.24),.172,.134)
	var c1 := _coat(body,Vector3(0,1.38,-.188),Vector2(.50,.31),0)
	var c2 := _coat(c1,Vector3(0,-.308,-.04),Vector2(.55,.32),.008)
	var c3 := _coat(c2,Vector3(.004,-.317,-.038),Vector2(.59,.38),.035)
	cloak=[c1,c2,c3]
	for i in 2:
		var k := -1.0 if i==0 else 1.0
		var hip := _pivot(body,Vector3(k*.134,.833,0))
		_oval(hip,"jacket",Vector3(0,-.21,0),Vector3(.205,.47,.215))
		_oval(hip,"iron",Vector3(k*.038,-.19,.034),Vector3(.182,.25,.202))
		var knee := _pivot(hip,Vector3(0,-.395,.0))
		_oval(knee,"titan",Vector3(0,-.02,.038),Vector3(.191,.16,.22))
		_oval(knee,"leather",Vector3(0,-.208,0),Vector3(.166,.37,.181))
		_shard(knee,"iron",Vector3(0,-.032,.082),Vector3(0,-.329,.091),.131,.066)
		var boot := _pivot(knee,Vector3(0,-.356,0))
		_oval(boot,"ink",Vector3(0,-.018,.090),Vector3(.183,.132,.326))
		_box(boot,"leather",Vector3(0,-.071,.09),Vector3(.175,.037,.254))
		_oval(boot,"iron",Vector3(0,-.018,.188),Vector3(.156,.09,.151))
		hips.append(hip)
		knees.append(knee)
		boots.append(boot)
		var shoulder := _pivot(body,Vector3(k*.268,1.30,0))
		_oval(shoulder,"jacket",Vector3(k*.04,-.117,0),Vector3(.179,.28,.190))
		_oval(shoulder,"iron",Vector3(k*.057,-.022,0),Vector3(.231,.226,.272))
		var elbow := _pivot(shoulder,Vector3(k*.075,-.235,0))
		_oval(elbow,"jacket",Vector3(k*.008,-.095,0),Vector3(.137,.252,.15))
		_oval(elbow,"iron",Vector3(k*.023,-.127,.014),Vector3(.158,.191,.171))
		_box(elbow,"braid",Vector3(k*.019,-.187,.081),Vector3(.103,.025,.022))
		_oval(elbow,"leather",Vector3(k*.022,-.220,.012),Vector3(.131,.137,.128))
		shoulders.append(shoulder)
		elbows.append(elbow)
	sword = _pivot(elbows[1],Vector3(.030,-.219,.030))
	_box(sword,"leather",Vector3(0,.029,0),Vector3(.062,.166,.060))
	_oval(sword,"braid",Vector3(0,-.061,0),Vector3(.079,.063,.081))
	_shard(sword,"braid",Vector3(-.17,.101,0),Vector3(.165,.101,0),.063,.082)
	_shard(sword,"blade",Vector3(0,.121,0),Vector3(0,.987,0),.148,.067)
	_shard(sword,"silver",Vector3(.036,.136,.006),Vector3(0,.987,0),.065,.071)

func attack_pose() -> void:
	swing = 0.0

func dash_pose() -> void:
	evade = 0.0

func animate(speed: float,delta: float) -> void:
	if not is_instance_valid(body): return
	elapsed += delta
	motion = move_toward(motion,smoothstep(.12,4.8,speed),delta*6.4)
	# Match the cycle to displacement, so stops and slow turns do not moonwalk.
	phase += delta*speed*1.75 if motion>.035 else delta*.3
	body.position.y = .012*sin(elapsed*2.3) + motion*(.036-.052*absf(sin(phase)))
	body.rotation.x = motion*.145
	body.rotation.y = sin(phase)*motion*.108
	head.rotation.y = -.36*body.rotation.y
	head.rotation.x = motion*.038 + sin(elapsed*1.32)*.022
	for i in 2:
		var q := wrapf(phase+i*PI,0,TAU)
		var fun := sin(q)
		hips[i].rotation.x = fun*.75*motion + .055
		knees[i].rotation.x = .095 + maxf(0,-sin(q-.68))*motion*.99
		boots[i].rotation.x = -.055 - maxf(0.0, sin(q+.47))*motion*.31
		shoulders[i].rotation.x = -fun*.57*motion + (.12 if i==1 else .02)
		shoulders[i].rotation.y = 0.0
		shoulders[i].rotation.z = (-1.0 if i==0 else 1.0)*.12
		elbows[i].rotation.x = -.39 - motion*.18 - maxf(0,sin(q+.35))*.34*motion
	sword.rotation = Vector3(1.30,-.34,-.47)
	for i in cloak.size():
		cloak[i].rotation.x = .105 + motion*(.31+i*.085) + sin(phase*1.1-i*.71)*(.045+.105*motion)
		cloak[i].rotation.z = sin(elapsed*2.7-i*.79)*(.041+.050*motion)
	if evade >= 0:
		evade += delta
		body.rotation.x += .47*sin(clampf(evade/.34,0,1)*PI)
		body.position.y -= .23*sin(clampf(evade/.34,0,1)*PI)
		var tuck := sin(clampf(evade/.34,0,1)*PI)
		for i in 2:
			hips[i].rotation.x -= .34*tuck
			knees[i].rotation.x += .79*tuck
		if evade >= .34: evade = -1.0
	if swing >= 0:
		swing += delta
		var q := clampf(swing/.42,0,1)
		var a := smoothstep(0,.19,q)
		var cut := smoothstep(.18,.61,q)
		var recover := smoothstep(.65,1,q)
		var envelope := a*(1.0-recover)
		shoulders[1].rotation.x = lerpf(shoulders[1].rotation.x,1.13-2.23*cut,envelope)
		shoulders[1].rotation.z = lerpf(.12, .78-1.67*cut,envelope)
		shoulders[1].rotation.y = envelope*(-.80+1.91*cut)
		elbows[1].rotation.x = lerpf(elbows[1].rotation.x,-1.22+.86*cut,envelope)
		body.rotation.y += envelope*(-.54+1.16*cut)
		sword.rotation.x = lerpf(sword.rotation.x,.49+.19*cut,envelope)
		if swing > .42: swing = -1.0
