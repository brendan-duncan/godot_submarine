extends Node3D

const Templates = preload("organisms.gd")
const CELL := 18.
const PALETTE := [Color(0.77,0.25,0.07),Color(0.75,0.13,0.085),Color(0.6,0.45,0.18),Color(0.45,0.18,0.45),Color(0.21,0.42,0.23)]
var bed
var rock: Mesh
var corals: Array[Mesh]
var cells := {}
var rng := RandomNumberGenerator.new()
var last := Vector2i(999,999)
var fish: Array[MeshInstance3D]
var jellies: Array[MeshInstance3D]
var schools: Array[Vector3]
var litter: Array[MeshInstance3D]
var snow: MultiMeshInstance3D

func populate(terrain, start: Vector3, stations: Array[Vector3]) -> void:
	bed = terrain
	rng.seed = 111
	var shapes := Templates.new()
	var model := preload("assets/rock_09.gltf").instantiate()
	rock = model.find_children("*","MeshInstance3D",true,false)[0].mesh
	model.free()
	corals = [shapes.coral(31),shapes.coral(12)]
	for p in stations:
		var outcrop := preload("assets/coast_rocks_03.gltf").instantiate()
		add_child(outcrop)
		outcrop.position = p + Vector3(-6,0,-4)
		outcrop.position.y = bed.elevation(outcrop.position.x,outcrop.position.z)-0.14
		outcrop.scale = Vector3.ONE*0.5
		outcrop.get_child(0).visibility_range_end = 56
	var swimmer := shapes.fish()
	var jelly := shapes.jelly()
	for i in 8:
		var center := start+Vector3(rng.randf_range(-25,25),0,rng.randf_range(-25,25))
		if i==0: center = start+Vector3(-8,0,-4)
		if i==1: center = start+Vector3(-10,0,-8)
		center.y = bed.elevation(center.x,center.z)+rng.randf_range(3.3,5.3)
		schools.append(center)
		for j in 12:
			var f := _animal(swimmer,rng.randf_range(0.29,0.58) if i%3 else rng.randf_range(0.37,0.65))
			f.set_instance_shader_parameter("species",float(i%3)*0.46)
			fish.append(f)
	for i in 21:
		var animal := _animal(jelly,rng.randf_range(0.67,1.3))
		animal.position = start+Vector3(rng.randf_range(-27,27),rng.randf_range(-14,-3),rng.randf_range(-27,27))
		if i==0: animal.position = start+Vector3(-8,-10.45,-0.8)
		jellies.append(animal)
	var wood := CylinderMesh.new()
	wood.radial_segments = 9
	wood.top_radius = 0.049
	wood.bottom_radius = 0.099
	wood.height = 1.56
	wood.material = StandardMaterial3D.new()
	for i in 26:
		var stick := _animal(wood,rng.randf_range(0.28,1.4))
		stick.position = start+Vector3(rng.randf_range(-52,52),0,rng.randf_range(-52,52))
		stick.rotation = Vector3(PI/2,rng.randf()*TAU,0)
		litter.append(stick)
	var grain := SphereMesh.new()
	grain.radial_segments = 5
	grain.rings = 2
	grain.radius = 0.008
	grain.height = 0.016
	var dust := StandardMaterial3D.new()
	dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.albedo_color = Color(0.56,0.91,1.,0.4)
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grain.material = dust
	snow = _batch(self,grain,2800)
	for i in 2800:
		var p := Vector3(rng.randf(),rng.randf(),rng.randf())*24.-Vector3.ONE*12.
		snow.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*rng.randf_range(0.34,1.2)),p))

func _animal(shape: Mesh, size: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	add_child(node)
	node.scale = Vector3.ONE*size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _batch(parent: Node3D, shape: Mesh, amount: int) -> MultiMeshInstance3D:
	var b := MultiMeshInstance3D.new()
	parent.add_child(b)
	b.multimesh = MultiMesh.new()
	b.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	b.multimesh.use_colors = true
	b.multimesh.mesh = shape
	b.multimesh.instance_count = amount
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b

func _tile(key: Vector2i) -> void:
	var patch := Node3D.new()
	add_child(patch)
	cells[key] = patch
	rng.seed = hash(key)
	var stones := _batch(patch,rock,26)
	var garden := _batch(patch,corals[rng.randi()%2],25)
	var living := 0
	var count := 0
	for i in 26:
		var p := (Vector2(key)+Vector2(rng.randf(),rng.randf()))*CELL
		var y: float = bed.elevation(p.x,p.y)
		if y> -1.7 or y< -98: continue
		var angle := TAU*rng.randf()
		var rot := Basis(Vector3.UP,angle)
		var size := rng.randf_range(1.2,4.9) if i>6 else rng.randf_range(7.,15.)
		var base := Vector3(p.x,y-0.005*size,p.y)
		stones.multimesh.set_instance_transform(count,Transform3D(rot.scaled(Vector3(size,size*1.32,size)),base))
		stones.multimesh.set_instance_color(count,Color.WHITE)
		count += 1
		if y < -42 or i>6: continue
		for j in 3:
			var off := Vector3(rng.randf_range(-0.43,0.43),0,rng.randf_range(-0.4,0.4))
			var spot := base + off
			spot.y = bed.elevation(spot.x,spot.z)-0.055
			var scale_factor := rng.randf_range(0.8,2.04)
			garden.multimesh.set_instance_transform(living,Transform3D(rot.rotated(Vector3.UP,j*1.94).scaled(Vector3.ONE*scale_factor),spot))
			garden.multimesh.set_instance_color(living,PALETTE[rng.randi()%PALETTE.size()])
			living += 1
	stones.multimesh.visible_instance_count = count
	garden.multimesh.visible_instance_count = living

func _wrap(pos: Vector3, eye: Vector3, limit: float) -> Vector3:
	var d := pos-eye
	for i in 3:
		d[i] = wrapf(d[i],-limit,limit)
	return eye+d

func advance(dt: float, eye: Vector3, sea) -> void:
	var time: float = sea.clock
	var cell := Vector2i((Vector2(eye.x,eye.z)/CELL).floor())
	if last!=cell:
		last = cell
		for key in cells.keys():
			if abs(key.x-cell.x)>2 or abs(key.y-cell.y)>2:
				cells[key].queue_free()
				cells.erase(key)
		for x in range(-2,3):
			for z in range(-2,3):
				var key := cell+Vector2i(x,z)
				if not cells.has(key): _tile(key)
	snow.visible = eye.y<0
	snow.position += Vector3(0.075,-0.052,0.035)*dt
	if snow.position.distance_to(eye)>5: snow.position = eye
	for i in schools.size():
		var dir := Vector3(cos(time*0.17+i*1.9-0.98),0,sin(time*0.17+i*1.9-0.98))
		var p := _wrap(schools[i]+dir*dt*0.56,eye,31)
		p.y = minf(-1.7,maxf(p.y,bed.elevation(p.x,p.z)+2.4))
		schools[i] = p
		for j in 12:
			var f := fish[12*i+j]
			var offset := Vector3(2.5*sin(j*11.+i),sin(j*3.47+i)*0.9,1.84*cos(j*2.1+i))
			f.position = p + offset + Vector3(0.14*cos(time+j),0.17*sin(time*1.2+j),0.26*cos(time*0.51+j))
			f.rotation.y = atan2(-dir.z,dir.x)+0.18*sin(time+j)
			f.visible = f.position.y>bed.elevation(f.position.x,f.position.z)+0.86
	for i in jellies.size():
		var jelly := jellies[i]
		jelly.position = _wrap(jelly.position+Vector3(0.091,0.078*sin(time*2.6+i)+0.014,0.035)*dt,eye,29)
		jelly.position.y = minf(jelly.position.y,-1.35)
		jelly.visible = jelly.position.y > bed.elevation(jelly.position.x,jelly.position.z)+1.4
	for branch in litter:
		var p := _wrap(branch.position+Vector3(0.071,0,0.045)*dt,eye,56)
		p.y = sea.level(p)
		branch.position = p
		branch.rotation.x = PI/2+0.12*sin(time*2.+p.z)
		branch.visible = bed.elevation(p.x,p.z)<-0.1
