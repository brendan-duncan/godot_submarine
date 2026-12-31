extends MeshInstance3D

const FFT = preload("res://addons/tessarakkt.oceanfft/components/Ocean3D.gd")
const SKY := preload("assets/kloofendal_48d_partly_cloudy_puresky_2k.hdr")
var waves := FFT.new()
var clock := 0.0
var mat := ShaderMaterial.new()

func _ready() -> void:
	mesh = _rings()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.shader = preload("shaders/water.gdshader")
	mat.set_shader_parameter("panorama", SKY)
	material_override = mat
	waves.material = mat
	waves.wind_speed = 8.0
	waves.wind_direction_degrees = 38.0
	waves.choppiness = 1.45
	waves.heightmap_sync_frameskip = -1
	visible = false
	if RenderingServer.get_rendering_device():
		waves.initialize_simulation()

# Sample the long swells for vessel motion. Small FFT chop only moves the skin.
func level(p: Vector3) -> float:
	return 0.18*sin(p.x*0.32 + p.z*0.21 - clock*1.95) + 0.085*sin(p.z*0.72 - p.x*0.35 + clock*2.8)

func advance(delta: float, eye: Vector3, wet: float) -> void:
	clock += delta
	position = Vector3(eye.x,0,eye.z)
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("wet",wet)
	if waves.initialized:
		visible = eye.y > -75
		if visible:
			waves.simulate(delta)

func float_material() -> ShaderMaterial:
	var floating := ShaderMaterial.new()
	floating.shader = preload("shaders/floating.gdshader")
	for param in ["cascade_displacements","cascade_uv_scales","uv_scale"]:
		floating.set_shader_parameter(param,mat.get_shader_parameter(param))
	return floating

func _exit_tree() -> void:
	if waves.initialized:
		RenderingServer.call_on_render_thread(waves.release)

# The radial mesh concentrates vertices near the viewport. Displacement is
# anchored to world coordinates, so moving the mesh never drags the waves.
func _rings() -> ArrayMesh:
	const SECTORS := 480
	const RINGS := 320
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in RINGS+1:
		var radius := 0.02 + 1.6 * (exp(i*0.024)-1.)
		for j in SECTORS:
			var a := TAU*j/SECTORS
			vertices.append(Vector3(cos(a)*radius,0,sin(a)*radius))
			if i < RINGS:
				var k := i*SECTORS+j
				var l := i*SECTORS+(j+1)%SECTORS
				indices.append_array(PackedInt32Array([k,k+SECTORS,l,l,k+SECTORS,l+SECTORS]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result
