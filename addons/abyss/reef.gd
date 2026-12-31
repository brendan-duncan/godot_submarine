extends Node3D

var habitat := preload("habitat.gd").new()
var registered := false
var bed
var buoy: Node3D
var sensors: Array[Node3D]

func build(terrain,targets: Array[Vector3],start: Vector3) -> void:
	bed = terrain
	add_child(habitat)
	habitat.populate(bed,start,targets)
	buoy = preload("assets/ocean_buoy.gltf").instantiate()
	add_child(buoy)
	buoy.position = start + Vector3(-13.5,0,-2.3)
	for p in targets:
		var sensor := Node3D.new()
		sensor.position = p
		add_child(sensor)
		sensors.append(sensor)
		var body := CylinderMesh.new()
		body.top_radius = 0.19
		body.bottom_radius = 0.28
		body.height = 0.96
		_piece(sensor,body,Vector3.ZERO,"fdab27")
		var wire := CylinderMesh.new()
		wire.top_radius = 0.016
		wire.bottom_radius = 0.016
		wire.height = 2.55
		_piece(sensor,wire,Vector3.DOWN*1.62,"283038")
		for y in [-0.37,0.37,0.55]:
			var ring := CylinderMesh.new()
			ring.top_radius = 0.29 if y<0.5 else 0.1
			ring.bottom_radius = ring.top_radius
			ring.height = 0.11
			_piece(sensor,ring,Vector3.UP*y,"283038" if y<0.5 else "5affdd",y>0.5)

func _piece(parent: Node3D, shape: Mesh, p: Vector3, color: String, lit := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	parent.add_child(node)
	node.mesh = shape
	node.position = p
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.emission_enabled = lit
	m.emission = Color(color)
	m.emission_energy_multiplier = 3
	node.material_override = m
	return node

func advance(dt: float, eye: Vector3, sea, active: int) -> void:
	if sea.waves.initialized and not registered:
		var paint: ShaderMaterial = sea.float_material()
		paint.set_shader_parameter("paint",preload("assets/ocean_buoy_diff_1k.jpg"))
		paint.set_shader_parameter("relief",preload("assets/ocean_buoy_nor_gl_1k.jpg"))
		buoy.get_child(0).material_override = paint
		var wood: ShaderMaterial = sea.float_material()
		wood.set_shader_parameter("tint",Color("72462c"))
		for branch in habitat.litter: branch.material_override = wood
		registered = true
	habitat.advance(dt,eye,sea)
	buoy.position.y = sea.level(buoy.position)
	buoy.rotation.z = 0.13*sin(sea.clock*1.92)
	for i in sensors.size():
		sensors[i].get_child(4).visible = i==active and sin(sea.clock*5)>-0.4
