extends Node3D

var run_val = 0
@onready var anim_tree := $AnimationTree 

func _ready():
	Events.connect("send_direction", update_run_val)
	anim_tree.active = true

func update_run_val(dir : Vector3):
	run_val = dir.length()

func _process(delta: float) -> void:
	update_tree()

func update_tree():
	anim_tree["parameters/Run/blend_amount"] = run_val
