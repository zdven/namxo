extends RefCounted

const Asset = preload("res://castle/preview_asset.gd")
var geos: Dictionary = {}
var materials: Dictionary = {}
var records: Dictionary = {}
var rock_map: Texture2D
var floor_map: Texture2D
var pine_mesh: Mesh
var foliage_keys: Dictionary = {}

func _init() -> void:
	var src := Asset.read()
	if src.is_empty():
		push_error("Could not load NAMXO trailer model data.")
		return
	records = src["objects"]
	rock_map = _texture(false)
	floor_map = _texture(true)
	pine_mesh = _fir_layer()
	for key in src["geos"]:
		var spec: Dictionary = src["geos"][key]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vectors3(spec["v"])
		arrays[Mesh.ARRAY_NORMAL] = _vectors3(spec["n"])
		if spec["uv"] is Array and not spec["uv"].is_empty():
			arrays[Mesh.ARRAY_TEX_UV] = _vectors2(spec["uv"])
		if spec["i"] is Array and not spec["i"].is_empty():
			var ids := PackedInt32Array(spec["i"])
			for j in range(0, ids.size(), 3):
				var second := ids[j + 1]
				ids[j + 1] = ids[j + 2]
				ids[j + 2] = second
			arrays[Mesh.ARRAY_INDEX] = ids
		else:
			var ids := PackedInt32Array()
			for j in range(0, arrays[Mesh.ARRAY_VERTEX].size(), 3):
				ids.append_array(PackedInt32Array([j,j+2,j+1]))
			arrays[Mesh.ARRAY_INDEX] = ids
		var geo := ArrayMesh.new()
		geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		geos[key] = geo
	for key in src["mats"]:
		var spec: Dictionary = src["mats"][key]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = _color(spec["color"]).linear_to_srgb()
		mat.roughness = 0.90
		var foliage_dark := mat.albedo_color.to_html(false) == "193f3b"
		var foliage_light := mat.albedo_color.to_html(false) == "2d5050"
		if foliage_dark or foliage_light:
			foliage_keys[key] = true
			mat.albedo_color = Color("#172137") if foliage_dark else Color("#26334d")
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if spec["double"]:
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if spec["rock"]:
			mat.albedo_texture = rock_map
		if spec["floor"]:
			mat.albedo_texture = floor_map
			mat.uv1_scale = Vector3(11,11,1)
		var emitting := _color(spec["em"])
		if emitting.r + emitting.g + emitting.b > 0.01:
			mat.emission_enabled = true
			mat.emission = emitting.linear_to_srgb()
			mat.emission_energy_multiplier = 0.53
		materials[key] = mat

func _fir_layer() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 16
	var shoulder := PackedVector3Array()
	var rim := PackedVector3Array()
	for i in N:
		var angle := TAU * i/N
		var radial := Vector3(cos(angle),0,sin(angle))
		var point := i%2 == 0
		var spread := .53 + .07*sin(angle*3.0+.7) if point else .34 + .035*cos(angle*4.0)
		shoulder.append(radial*(spread*.51)+Vector3.UP*(.015+.06*cos(angle*3.0)))
		rim.append(radial*spread+Vector3.UP*(-.40-.08*sin(angle*5.0) if point else -.23))
	for i in N:
		var j := (i+1)%N
		for vertex: Vector3 in [Vector3(0,.53,0),shoulder[i],shoulder[j],shoulder[i],rim[i],shoulder[j],shoulder[j],rim[i],rim[j]]:
			tool.set_normal(Vector3(vertex.x,.27,vertex.z).normalized())
			tool.add_vertex(vertex)
		for vertex: Vector3 in [rim[j],rim[i],Vector3(0,-.38,0)]:
			tool.set_normal(Vector3.DOWN)
			tool.add_vertex(vertex)
	return tool.commit()

func _texture(tile: bool) -> Texture2D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 32 + int(tile)
	var noise := FastNoiseLite.new()
	noise.seed = 27180 + int(tile)*83
	noise.frequency = .085
	noise.fractal_octaves = 3
	var image := Image.create_empty(128,128,false,Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var value := noise.get_noise_2d(x,y)
			var detail := noise.get_noise_2d(x*3.9,y*4.6)
			var crack := smoothstep(.024,.006,absf(noise.get_noise_2d(x*.8+88,y*.79+87)))
			var edge := tile and (y % 32 < 2 or (x + int(y / 32.0) % 2 * 19) % 43 < 2)
			var g := clampf((.48 if edge else .77)+value*.40+detail*.19-rng.randf_range(0,.065)-crack*.17,.18,.97)
			var green := smoothstep(.33,.62,noise.get_noise_2d(x*.39-127,y*.53+88))
			image.set_pixel(x,y,Color(g*(1-green*.18),g*(1-green*.03),g*(1-green*.16)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _color(v: Array) -> Color:
	return Color(v[0],v[1],v[2],1)

func _vectors3(v: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	result.resize(int(v.size() / 3.0))
	for i in result.size():
		result[i] = Vector3(v[3*i],v[3*i+1],v[3*i+2])
	return result

func _vectors2(v: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	result.resize(int(v.size() / 2.0))
	for i in result.size():
		result[i] = Vector2(v[2*i],v[2*i+1])
	return result

func _xform(v: Array) -> Transform3D:
	return Transform3D(Vector3(v[0],v[1],v[2]),Vector3(v[4],v[5],v[6]),Vector3(v[8],v[9],v[10]),Vector3(v[12],v[13],v[14]))

func place(parent: Node3D, stage: String, tag: String = "", origin := Vector3.ZERO) -> void:
	var batches: Dictionary = {}
	for rec: Dictionary in records.get(stage,[]):
		if rec["tag"] != tag:
			continue
		var key: String = rec["g"] + ":" + rec["m"]
		if not batches.has(key):
			batches[key] = {"g":rec["g"],"m":rec["m"],"t":[]}
		var transform := _xform(rec["t"])
		transform.origin -= origin
		batches[key]["t"].append(transform)
	for b: Dictionary in batches.values():
		var geom: Mesh = pine_mesh if foliage_keys.has(b["m"]) else geos[b["g"]]
		if b["t"].size() == 1:
			var model := MeshInstance3D.new()
			model.mesh = geom
			model.material_override = materials[b["m"]]
			model.transform = b["t"][0]
			parent.add_child(model)
		else:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = geom
			batch.instance_count = b["t"].size()
			for j in batch.instance_count:
				batch.set_instance_transform(j,b["t"][j])
			var model := MultiMeshInstance3D.new()
			model.multimesh = batch
			model.material_override = materials[b["m"]]
			parent.add_child(model)
