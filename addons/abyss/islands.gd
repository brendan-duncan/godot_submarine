extends MeshInstance3D

# Prepared by tools/islands.py. Heights already use the dive site's metre scale.
func build(data: Resource) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data.get_meta("points").to_vector3_array()
	arrays[Mesh.ARRAY_COLOR] = data.get_meta("colors").to_color_array()
	arrays[Mesh.ARRAY_INDEX] = data.get_meta("indices").to_int32_array()
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = surface
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("shaders/islands.gdshader")
	material_override = material
