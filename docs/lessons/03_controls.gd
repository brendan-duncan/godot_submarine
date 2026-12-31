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

func axis(positive: Key, negative: Key) -> float:
	var value := 0.0
	if Input.is_physical_key_pressed(positive):
		value += 1.0
	if Input.is_physical_key_pressed(negative):
		value -= 1.0
	return value

func _physics_process(dt: float) -> void:
	var drive := axis(KEY_W, KEY_S)
	var turn := axis(KEY_D, KEY_A)
	var lift := axis(KEY_E, KEY_Q)
	sub.rotate_y(-turn * dt)
	var forward := -sub.basis.z
	sub.position += forward * drive * 2.0 * dt
	sub.position.y += lift * 1.5 * dt
