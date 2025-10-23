extends CharacterBody2D

@onready var spin_button : Button = get_tree().get_first_node_in_group("spin_button")
@onready var thrust_button : Button = get_tree().get_first_node_in_group("thrust_button")

var gravity : float = 50.0
var thrust_force: float = 2000.0

var is_spin_pressed: bool = false
var is_thrust_pressed: bool = false

var spin_speed: float = 0.0
var max_spin_speed: float = 100.0
var spin_acceleration: float = 40.0
var friction: float = 0.25

var track_spin : int = 0 # debug
var track_thrust : int = 0 # debug

func _ready() -> void:
	# Connect button signals
	spin_button.button_down.connect(_on_spin_pressed)
	spin_button.button_up.connect(_on_spin_released)
	
	thrust_button.button_down.connect(_on_thrust_pressed)
	thrust_button.button_up.connect(_on_thrust_released)

func _physics_process(delta: float) -> void:
	# Apply gravity
	velocity.y += gravity * delta
	
	# Apply thrust when button is pressed
	if is_thrust_pressed:
		velocity.y -= thrust_force * delta
	
	move_and_slide()
	
func _process(delta: float) -> void:
	if is_spin_pressed:
		spin_speed += spin_acceleration * delta
		spin_speed = min(spin_speed, max_spin_speed)
	else:
		spin_speed = move_toward(spin_speed, 0.0, friction * delta)
	
	rotation += spin_speed * delta

func _on_spin_pressed() -> void:
	is_spin_pressed = true
	track_spin += 1
	print("Spin pressed ", track_spin)

func _on_spin_released() -> void:
	is_spin_pressed = false

func _on_thrust_pressed() -> void:
	is_thrust_pressed = true
	track_thrust += 1
	print("Thrust pressed ", track_thrust)

func _on_thrust_released() -> void:
	is_thrust_pressed = false
