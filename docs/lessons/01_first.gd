extends Node3D

func _ready() -> void:
	var depth := 4.0
	print("Depth in metres = ", depth)
	depth = depth + 2.0
	print("New depth = ", depth)
