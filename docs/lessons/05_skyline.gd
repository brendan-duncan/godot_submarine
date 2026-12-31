extends Node3D

const Bed = preload("res://addons/abyss/seabed.gd")
const Sea = preload("res://addons/abyss/ocean.gd")
const Islands = preload("res://addons/abyss/islands.gd")
var bed := Bed.new()
var sea := Sea.new()
var sub := Node3D.new()

func _ready() -> void:
	add_child(bed)
	bed.build(preload("res://game/molokini.tres"), preload("res://game/molokini_color.tres"))
	var islands := Islands.new()
	add_child(islands)
	islands.build(preload("res://game/islands.tres"))
	add_child(sea)
	add_child(sub)
	sub.position = Vector3(0, 1.1, -340)
	sub.rotation_degrees.y = -60
	var camera := Camera3D.new()
	sub.add_child(camera)
	camera.current = true
	camera.far = 60000

	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama = Sea.SKY
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	camera.environment = environment

	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-50, 10, 0)

func _process(dt: float) -> void:
	var wet := 0.0
	if sub.position.y < sea.level(sub.position):
		wet = 1.0
	sea.advance(dt, sub.position, wet)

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
	var bottom := bed.elevation(sub.position.x, sub.position.z)
	sub.position.y = clampf(sub.position.y, bottom + 2.25, 1.1)
