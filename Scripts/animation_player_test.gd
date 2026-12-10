extends Node3D

var run_val = 0
@onready var anim_tree := $AnimationTree 
var start_ragdoll := false


func custom_init(ragdoll : bool):
	Events.connect("send_direction", update_run_val)
	start_ragdoll = ragdoll
	check_for_ragdoll()


func check_for_ragdoll():
	if start_ragdoll:
		$root/Skeleton3D/PhysicalBoneSimulator3D.active = true
		await get_tree().create_timer(0.05,false).timeout
		$root/Skeleton3D/PhysicalBoneSimulator3D.physical_bones_start_simulation()
	else: 
		anim_tree.active = true
	

func update_run_val(dir : Vector3):
	if start_ragdoll == false:
		run_val = dir.length()

func _process(delta: float) -> void:
	if start_ragdoll == false:
		update_tree()

func update_tree():
	anim_tree["parameters/Run/blend_amount"] = run_val
