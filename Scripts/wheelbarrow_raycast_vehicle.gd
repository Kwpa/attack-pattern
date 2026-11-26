extends RigidBody3D

@export var suspension_rest_dist := 0.5
@export var spring_strength := 10.0
@export var spring_damper := 1.0
@export var wheel_radius := 0.33
@export var engine_power := 0
@export var steering_angle : float = 30.0
@export var wheel_grip : float = 2.0

@export var debug := false

var accel_input := 0
var steering_input := 0

@onready var wheel := $wheels/wheel_raycast5

func _ready():
	#var dist_wheel_legs : Vector3 = $wheels/wheel_raycast5.position - ($leg_col_L.position + $leg_col_R.position)/2
	#center_of_mass = $wheels/wheel_raycast5.position - dist_wheel_legs/2
	print(center_of_mass)

func _process(delta):
	#accel_input = Input.get_axis("move_forward","move_backward")
	if Input.is_action_pressed("press_accelerate"):
		accel_input = -1
	elif Input.is_action_pressed("press_brake"):
		accel_input = 1
	else:
		accel_input = 0
	
	
	steering_input = Input.get_axis("move_right","move_left")
	var steering_rotation = steering_angle * steering_input
	if steering_rotation != 0:
		var angle = clamp(wheel.rotation.y + steering_rotation, -steering_angle, steering_angle) 
		var new_rotation = angle * delta
		
		wheel.rotation.y = lerp(wheel.rotation.y, new_rotation, 0.5)
	else:
		wheel.rotation.y = lerp(wheel.rotation.y, 0.0, 0.1)
		
