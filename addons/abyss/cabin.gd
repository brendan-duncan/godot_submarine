extends Node3D

const Readout = preload("panel.gd")
var black := finish("0a1015",0.35)
var steel := finish("68757b",0.81)
var enamel := finish("28333c",0.57)
var rubber := finish("13191d",0.08)
var yellow := finish("cc831e",0.34)
var mint := finish("6ffbdb",0.,true)
var lamps: Array[SpotLight3D]
var panels: Array[Control]
var timer := 0.

static func finish(tint: String, metal: float, lit := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint)
	m.roughness = 0.44 if metal>0.25 else 0.72
	m.metallic = metal
	if lit:
		m.emission_enabled = true
		m.emission = Color(tint)
		m.emission_energy_multiplier = 1.8
	return m

func part(shape: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position = pos
	piece.material_override = mat
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece

func box(p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return part(shape,p,mat)

func dial(p: Vector3, radius: float, depth: float, mat: Material, sides := 24) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = sides
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = depth
	var knob := part(shape,p,mat)
	knob.rotation.x = PI/2
	return knob

func seal(rad: float, thickness: float, z: float, mat: Material) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = rad-thickness
	torus.outer_radius = rad+thickness
	torus.rings = 160
	torus.ring_segments = 16
	var frame := part(torus,Vector3(0,-0.04,z),mat)
	frame.rotation.x = PI/2
	frame.scale.z = 0.61

func build(sim: Node3D) -> void:
	# Laminated acrylic viewport, gasket, retaining ring and pressure hull.
	seal(1.16,0.12,-0.97,enamel)
	seal(0.965,0.017,-0.945,yellow)
	seal(0.991,0.025,-0.937,rubber)
	seal(1.007,0.012,-0.928,steel)
	seal(1.058,0.056,-0.924,enamel)
	seal(1.32,0.15,-0.845,rubber)
	seal(1.76,0.36,-0.75,enamel)
	for i in 48:
		var a := TAU*i/48
		var p := Vector3(1.057*cos(a),0.645*sin(a)-0.04,-0.862)
		dial(p,0.019,0.007,rubber)
		dial(p+Vector3.BACK*0.006,0.013,0.009,steel,6)
		dial(p+Vector3.BACK*0.011,0.006,0.002,black,6)
	for side in [-1.,1.]:
		var light := SpotLight3D.new()
		add_child(light)
		light.position = Vector3(0.64*side,-0.22,-1.17)
		light.rotation = Vector3(-0.17,-0.07*side,0)
		light.spot_range = 37
		light.spot_angle = 31
		light.spot_angle_attenuation = 1.5
		light.light_color = Color("ffefcd")
		light.light_energy = 7.0
		light.spot_attenuation = 0.82
		light.shadow_enabled = true
		lamps.append(light)
		# Outside the dome, two yellow equipment skids and protective rails.
		box(Vector3(side*1.05,-0.72,-1.4),Vector3(0.32,0.23,1.22),yellow)
		box(Vector3(side*1.05,-0.60,-1.6),Vector3(0.33,0.032,0.12),rubber)
		dial(Vector3(side*1.03,-0.49,-1.52),0.024,1.06,steel)
		for end in [-1.99,-1.11]:
			var post := dial(Vector3(side*1.03,-0.55,end),0.024,0.14,steel)
			post.rotation.x = 0.
		var rail := box(Vector3(side*0.77,-0.107,-0.68),Vector3(0.094,0.44,0.09),black)
		rail.rotation.z = side*-0.25
		for i in 8:
			box(Vector3(side*(0.719+0.005*i),-0.24+0.022*i,-0.63),Vector3(0.058,0.008,0.011),steel)
	var fill := OmniLight3D.new()
	add_child(fill)
	fill.position = Vector3(0,0.15,-0.22)
	fill.omni_range = 1.37
	fill.light_energy = 0.33
	fill.light_color = Color("b4dcf6")
	box(Vector3(0,-0.52,-0.77),Vector3(1.72,0.42,0.18),black)
	box(Vector3(0,-0.33,-0.779),Vector3(1.48,0.022,0.17),enamel)
	box(Vector3(0,-0.316,-0.7),Vector3(1.46,0.0035,0.008),steel)
	for i in 3:
		var x := (i-1)*0.392
		box(Vector3(x,-0.355,-0.72),Vector3(0.387,0.198,0.077),enamel)
		box(Vector3(x,-0.355,-0.678),Vector3(0.366,0.182,0.016),rubber)
		for side in [-1,1]:
			dial(Vector3(x+side*0.183,-0.268,-0.67),0.005,0.004,steel,6)
		_display(sim,i,x)
	for side in [-1,1]:
		for i in 2:
			var p := Vector3(0.636*side,-0.33-0.073*i,-0.601)
			dial(p,0.034,0.03,steel)
			dial(p+Vector3.BACK*0.017,0.031,0.033,black,16)
			box(p+Vector3(0,0.022,0.035),Vector3(0.004,0.014,0.004),yellow)
		for i in 5:
			box(Vector3(side*(0.49+i*0.016),-0.267,-0.678),Vector3(0.009,0.003,0.006),mint if i<4 else black)

func _display(sim: Node3D, index: int, x: float) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(704,300)
	viewport.disable_3d = true
	add_child(viewport)
	var panel := Readout.new()
	panel.sim = sim
	panel.index = index
	viewport.add_child(panel)
	panels.append(panel)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = viewport.get_texture()
	mat.disable_fog = true
	var screen := QuadMesh.new()
	screen.size = Vector2(0.347,0.148)
	part(screen,Vector3(x,-0.348,-0.668),mat)

func refresh(dt: float, enabled: bool) -> void:
	for light in lamps:
		light.visible = enabled
		light.light_energy = 7.0*smoothstep(-0.6,1.2,-get_parent().position.y)
	timer -= dt
	if timer<=0:
		for panel in panels:
			panel.queue_redraw()
		timer = 0.05
