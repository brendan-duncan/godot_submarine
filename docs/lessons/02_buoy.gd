extends Node3D

const Buoy = preload("res://addons/abyss/assets/ocean_buoy.gltf")
var sub := Node3D.new()

func _ready() -> void:
	add_child(sub)
	var camera := Camera3D.new()
	sub.add_child(camera)
	camera.current = true

	var marker := Buoy.instantiate()
	add_child(marker)
	marker.position = Vector3(0, -0.5, -5)

	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-35, 20, 0)
