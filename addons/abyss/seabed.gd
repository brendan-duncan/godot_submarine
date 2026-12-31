extends MeshInstance3D

const N := 513
const STEP := Vector2(3.216, 3.417)
const HALF := STEP * 256
var samples: PackedFloat32Array

func build(data: Resource, land_color: Resource = null) -> void:
	samples = data.get_meta("elevation").to_float32_array()
	assert(samples.size() == N*N)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	vertices.resize(N*N)
	normals.resize(N*N)
	indices.resize((N-1)*(N-1)*6)
	var j := 0
	for z in N:
		for x in N:
			var i := z*N + x
			vertices[i] = Vector3(x*STEP.x-HALF.x, samples[i], z*STEP.y-HALF.y)
			var dx := samples[maxi(i-1,z*N)] - samples[mini(i+1,z*N+N-1)]
			var dz := samples[maxi(0,z-1)*N+x] - samples[mini(N-1,z+1)*N+x]
			normals[i] = Vector3(dx/(2*STEP.x),1,dz/(2*STEP.y)).normalized()
			if x == N-1 or z == N-1:
				continue
			indices[j] = i
			indices[j+1] = i+1
			indices[j+2] = i+N
			indices[j+3] = i+N
			indices[j+4] = i+1
			indices[j+5] = i+N+1
			j += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = surface
	var mat := ShaderMaterial.new()
	mat.shader = preload("shaders/seabed.gdshader")
	mat.set_shader_parameter("sand", preload("assets/coast_sand_02_diff_1k.jpg"))
	mat.set_shader_parameter("sand_n", preload("assets/coast_sand_02_nor_gl_1k.jpg"))
	mat.set_shader_parameter("reef", preload("assets/coral_gravel_diff_1k.jpg"))
	mat.set_shader_parameter("reef_n", preload("assets/coral_gravel_nor_gl_1k.jpg"))
	if land_color:
		var image := Image.create_from_data(N, N, false, Image.FORMAT_RGB8, land_color.get_meta("rgb"))
		image.generate_mipmaps()
		mat.set_shader_parameter("satellite", ImageTexture.create_from_image(image))
		mat.set_shader_parameter("extent", HALF)
		mat.set_shader_parameter("use_satellite", true)
	material_override = mat

# Match the two triangles of the rendered cell, including on steep walls.
func elevation(x: float, z: float) -> float:
	var p := ((Vector2(x,z)+HALF)/STEP).clamp(Vector2.ZERO, Vector2.ONE*(N-1.001))
	var cell := Vector2i(p)
	var i := cell.y*N + cell.x
	var f := p - Vector2(cell)
	if f.x+f.y < 1:
		return samples[i]*(1-f.x-f.y) + samples[i+1]*f.x + samples[i+N]*f.y
	return samples[i+N+1]*(f.x+f.y-1) + samples[i+1]*(1-f.y) + samples[i+N]*(1-f.x)
