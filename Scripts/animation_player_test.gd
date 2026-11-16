extends Node3D

func _ready():
	$AnimationPlayer.play("root|idle_1")
	print("play")
