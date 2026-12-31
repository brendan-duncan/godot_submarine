extends RefCounted

# Shared geometry templates. The local UV and vertex colours drive swimming,
# polyp coloration and the pulse of the bell in the respective shaders.
var s := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var vertex_count := 0

func begin() -> void:
	s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	vertex_count = 0

func finish(shader: Shader) -> ArrayMesh:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	s.set_material(mat)
	return s.commit()

func ring(center: Vector3, u: Vector3, v: Vector3, count: int, tint: Color, height: float, flutes := 0.) -> void:
	for i in count:
		var a := TAU*i/count
		var normal := u.normalized()*cos(a)+v.normalized()*sin(a)
		s.set_normal(normal.normalized())
		s.set_uv(Vector2(float(i)/count,height))
		s.set_color(tint)
		s.add_vertex(center+(u*cos(a)+v*sin(a))*(1.+flutes*sin(8*a)))
	vertex_count += count

func join(n: int) -> void:
	for j in n:
		var a := vertex_count-2*n+j
		var b := vertex_count-2*n+(j+1)%n
		for k in [a,b,a+n,b,b+n,a+n]: s.add_index(k)

func fish() -> ArrayMesh:
	begin()
	for i in 25:
		var t := i/24.
		var r := 0.004+0.176*pow(sin(t*PI),0.69)*(0.55+t)
		r = maxf(r,0.029 if t<0.4 else 0.002)
		r += 0.026*exp(-42*pow(t-0.64,2))
		ring(Vector3(-0.32+0.76*t,0.011*sin(PI*t),0),Vector3.UP*r,Vector3.BACK*r*0.43,18,Color.WHITE,t)
		if i>0: join(18)
	# Forked caudal fin, dorsal and anal fins, and paired pectoral fins.
	fin(Vector3(-0.26,0,0),Vector3(-0.55,0.183,0),Vector3(-0.466,0,0))
	fin(Vector3(-0.26,0,0),Vector3(-0.55,-0.183,0),Vector3(-0.466,0,0))
	fin(Vector3(0.23,0.15,0),Vector3(-0.19,0.248,0),Vector3(-0.29,0.043,0))
	fin(Vector3(0.06,-0.125,0),Vector3(-0.23,-0.189,0),Vector3(-0.29,-0.014,0))
	for side in [-1.,1.]:
		fin(Vector3(0.17,0,0.083*side),Vector3(0.,-0.09,0.16*side),Vector3(0.056,0.015,0.11*side))
	return finish(preload("shaders/fish.gdshader"))

func fin(a: Vector3,b: Vector3,c: Vector3) -> void:
	for p in [a,b,c]:
		s.set_normal(Vector3.BACK)
		s.set_color(Color.BLACK)
		s.set_uv(Vector2.ZERO)
		s.add_vertex(p)
		s.add_index(vertex_count)
		vertex_count += 1

func coral(seed_value: int) -> ArrayMesh:
	begin()
	rng.seed = seed_value
	for n in 7:
		var a := TAU*n/7
		var dir := Vector3(cos(a),rng.randf_range(0.44,1.9),sin(a)).normalized()
		_branch(Vector3.ZERO,dir,0.22,0.039,4)
	return finish(preload("shaders/coral.gdshader"))

func _branch(root: Vector3, dir: Vector3, length: float, width: float, level: int) -> void:
	var u := dir.cross(Vector3.BACK).normalized()
	var v := dir.cross(u)
	var tip := root+dir*length
	ring(root-dir*width,u*width,v*width,6,Color.WHITE,0.)
	ring(tip,u*width*0.75,v*width*0.75,6,Color.WHITE,0.7 if level==0 else 0.)
	join(6)
	ring(tip+dir*width*0.65,u*width*0.07,v*width*0.07,6,Color.WHITE,1. if level==0 else 0.)
	join(6)
	if level==0: return
	var angle := rng.randf()*TAU
	for i in 2:
		var off := u*cos(angle)+v*sin(angle)
		var next := (dir+off*rng.randf_range(0.27,0.81)+Vector3.UP*0.36).normalized()
		_branch(tip-dir*width*0.7,next,length*rng.randf_range(0.66,0.98),width*0.78,level-1)
		angle += rng.randf_range(2.35,3.95)

func jelly() -> ArrayMesh:
	begin()
	for i in 16:
		var a := (i+0.02)*PI*0.036
		var r := sin(a)*0.3
		ring(Vector3.UP*cos(a)*0.24,Vector3.RIGHT*r,Vector3.BACK*r,48,Color.WHITE,i/15.,0.048)
		if i>0: join(48)
	for i in 20:
		var a := TAU*i/20.
		var side := Vector3(cos(a),0,sin(a))
		var width := 0.033 if i%5==0 else 0.004
		for j in 15:
			var t := j/14.
			var r := width*(1.-0.97*t)
			var p := side*(0.096 if i%5==0 else 0.263)+Vector3.DOWN*(0.014+t*(0.95+0.29*sin(i*19.)))
			ring(p,Vector3.RIGHT*r,Vector3.BACK*r,5,Color.BLACK,t)
			if j>0: join(5)
	return finish(preload("shaders/jelly.gdshader"))
