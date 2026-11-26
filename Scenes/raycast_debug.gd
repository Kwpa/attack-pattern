extends RayCast3D

func _process(delta: float) -> void:
	print("HI" + str(self.is_colliding()))
