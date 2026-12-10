extends Node3D

@export var pin : Node3D

func _physics_process(delta: float) -> void:
	
	self.global_transform = pin.global_transform
