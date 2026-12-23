extends Node3D

var joints: Dictionary = {}
var cycle := 0.0
var hit := 0.0
var boss := false

func _joint(id: String,at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	joints[id] = n
	return n

func build(bank: RefCounted, stage: String, id: String, origin: Vector3, large: bool) -> void:
	boss = large
	if large:
		_joint("head",Vector3(0,3.5,2.12))
		_joint("wing_l",Vector3(-1.03,2.39,-.26))
		_joint("wing_r",Vector3(1.03,2.39,-.26))
		_joint("tail",Vector3(0,1.25,-3.05))
	else:
		_joint("head",Vector3(0,.99,0))
		_joint("arm_l",Vector3(-.252,.97,0))
		_joint("arm_r",Vector3(.252,.97,0))
		_joint("leg_l",Vector3(-.12,.585,0))
		_joint("leg_r",Vector3(.12,.585,0))
	for rec: Dictionary in bank.records.get(stage,[]):
		if rec["tag"] != id:
			continue
		var xf: Transform3D = bank._xform(rec["t"])
		xf.origin -= origin
		var p := xf.origin
		var dest: Node3D = self
		if large:
			if p.y > 3.48 and p.z > 1.96: dest = joints["head"]
			elif p.y >= 3.15 and absf(p.x) > 1.7: dest = joints["wing_l" if p.x < 0 else "wing_r"]
			elif p.y < 1.5 and p.z < -3.2: dest = joints["tail"]
		else:
			if absf(p.x) > .25 and p.y < 1.08: dest = joints["arm_l" if p.x < 0 else "arm_r"]
			elif absf(p.x) > .06 and p.y < .61: dest = joints["leg_l" if p.x < 0 else "leg_r"]
			elif p.y > 1.03: dest = joints["head"]
		var model := MeshInstance3D.new()
		model.mesh = bank.geos[rec["g"]]
		model.material_override = bank.materials[rec["m"]]
		xf.origin -= dest.position if dest != self else Vector3.ZERO
		model.transform = xf
		dest.add_child(model)

func strike() -> void:
	hit = .38

func animate(dt: float, walking: bool, injured: float, breath: float) -> void:
	cycle += dt
	if boss:
		var tense := clampf(breath/.8,0,1)
		joints["head"].rotation.x = -.20*tense + .065*sin(cycle*2.7) + injured*.32
		joints["wing_l"].rotation.z = .055 + .12*sin(cycle*1.9) - tense*.14
		joints["wing_r"].rotation.z = -joints["wing_l"].rotation.z
		joints["tail"].rotation.y = .09*sin(cycle*2.2)
		return
	hit = maxf(0.0,hit-dt)
	var step := sin(cycle*11.5)*(.49 if walking else 0.0)
	joints["leg_l"].rotation.x = step
	joints["leg_r"].rotation.x = -step
	joints["head"].rotation.x = -.28*injured+.065*sin(cycle*3)
	joints["arm_l"].rotation.x = -step*.58
	joints["arm_r"].rotation.x = step*.45-1.56*sin(hit/.38*PI)
	joints["arm_r"].rotation.z = .14+.38*sin(hit/.38*PI)
