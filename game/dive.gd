extends Node3D

const Expedition = preload("res://addons/abyss/expedition.gd")

func _ready() -> void:
	var dive := Expedition.new()
	dive.terrain_data = preload("res://game/molokini.tres")
	dive.land_color = preload("res://game/molokini_color.tres")
	dive.skyline_data = preload("res://game/islands.tres")
	dive.start = Vector3(64, 1.1, 41)
	dive.heading = 303.0
	dive.stations = [Vector2(48, 31), Vector2(125, -18), Vector2(153, -183)]
	add_child(dive)
