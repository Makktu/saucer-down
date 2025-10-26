extends CharacterBody2D

@onready var spin_button : Button = get_tree().get_first_node_in_group("spin_button")
@onready var thrust_button : Button = get_tree().get_first_node_in_group("thrust_button")
@onready var game_timer: Timer = $game_timer

# general physics variables
@export var gravity : float = 100.0
@export var friction: float = 10.0

# all thrust variables
var is_thrust_pressed: bool = false
var base_thrust_force: float = 100.0
var thrust_burst: float = 50.0  # Extra thrust per tap
var last_thrust_press_time: float = 0.0
var thrust_multiplier: float = 1.0
var player_speed : float = 0.0
var max_player_speed : float = 50.0
var track_thrust : int = 0 # NOTE debug

# all spin variables
var is_spin_pressed: bool = false
var spin_speed: float = 0.0
var max_spin_speed: float = 14.0
var spin_acceleration: float = 40.0
var base_acceleration: float = 2.0
var spin_burst: float = 1.5  # Extra spin per tap
var last_spin_press_time: float = 0.0
var spin_multiplier: float = 1.0
var track_spin : int = 0 # NOTE debug

# Spin-to-lift conversion
@export var lift_per_spin_speed: float = 50.0  # How much upward force per unit of spin

# Hover zone settings
@export var hover_spin_threshold: float = 10.0  # Spin needed to enter hover zone
@export var hover_stabilization_force: float = 800.0  # How strongly it tries to hover
@export var hover_velocity_tolerance: float = 50.0  # How much drift is allowed

# debug variables
var starting_position : Vector2

func _ready() -> void:
	game_timer.start()
	starting_position = Vector2(position.x, position.y)
	# Connect button signals
	spin_button.button_down.connect(_on_spin_pressed)
	spin_button.button_up.connect(_on_spin_released)
	
	thrust_button.button_down.connect(_on_thrust_pressed)
	thrust_button.button_up.connect(_on_thrust_released)

func _physics_process(delta: float) -> void:
	# Decay thrust multiplier over time
	thrust_multiplier = move_toward(thrust_multiplier, 1.0, 0.5 * delta)
	
	# Apply gravity
	velocity.y += gravity * delta
	
	# Get lift from spin - faster spin = more lift
	var spin_lift: float = spin_speed * lift_per_spin_speed
	velocity.y -= spin_lift * delta
	
	# Check if in hover zone (high spin + light thrust)
	var is_in_hover_zone: bool = spin_speed >= hover_spin_threshold and is_thrust_pressed
	
	if is_in_hover_zone:
		# Apply stabilization force to keep velocity near zero
		if abs(velocity.y) > hover_velocity_tolerance:
			var stabilization: float = -velocity.y * hover_stabilization_force * delta
			velocity.y += stabilization
	else:
		# Normal thrust
		if is_thrust_pressed:
			velocity.y -= (base_thrust_force * thrust_multiplier) * delta
	
	# Cap speed AFTER all forces are applied
	var current_speed: float = velocity.length()
	if current_speed > max_player_speed:
		velocity = velocity.normalized() * max_player_speed
	
	move_and_slide()
	
func _process(delta: float) -> void:
	
	if velocity.length() >= max_player_speed - max_player_speed / 10:
		print("Currently moving at ", velocity.length())
	# Decay multiplier over time
	spin_multiplier = move_toward(spin_multiplier, 1.0, 0.5 * delta)

	
	if Input.is_action_just_released("debug_1"):
		position = starting_position
		velocity.y = 0
	if Input.is_action_just_pressed("debug_var_check"):
		print("CURRENT SPEED: ", velocity.length(), " // CURRENT MAX_SPEED: ", max_player_speed)
		
	if is_spin_pressed:
		spin_speed += (base_acceleration * spin_multiplier) * delta
		spin_speed = min(spin_speed, max_spin_speed)
	else:
		spin_speed = move_toward(spin_speed, 0.0, friction * delta)
	
	rotation += spin_speed * delta
	
	if spin_speed >= 10.0 and is_thrust_pressed:
		modulate = Color(0.5, 1.0, 1.0)  # Cyan tint when hovering
	else:
		modulate = Color(1.0, 1.0, 1.0)  # Normal color

func _on_spin_pressed() -> void:
	is_spin_pressed = true
	track_spin += 1
	if spin_speed >= max_spin_speed:
		return
	print("Spin pressed ", track_spin)
	
	# Reward rapid pressing
	var time_since_last_press : float = Time.get_ticks_msec() / 1000.0 - last_spin_press_time	
	if time_since_last_press < 0.3:  # If pressed within 0.3 seconds
		spin_multiplier = min(spin_multiplier + 0.4, 3.0)  # Build up multiplier
	else:
		spin_multiplier = 1.0  # Reset if too slow	
	# Instant spin burst on each tap
	spin_speed += spin_burst * spin_multiplier	
	last_spin_press_time = Time.get_ticks_msec() / 1000.0
	
	# Each tap gives an instant burst (thrust_burst / spin_burst)
	# If you tap again within 0.3 seconds, the multiplier increases
	# The multiplier affects both the burst and continuous effect while held
	# The multiplier decays back to 1.0 if you slow down
	# Cap at 2.5x-3.0x to prevent it getting too extreme
	#
	# Tune these values:
	#
	# time_since_last_press < 0.3: How fast you need to tap (lower = harder)
	# thrust_multiplier + 0.3: How much each rapid tap increases the multiplier
	# min(..., 2.5): Maximum multiplier cap
	# move_toward(..., 0.5 * delta): How fast the multiplier decays

func _on_spin_released() -> void:
	is_spin_pressed = false

func _on_thrust_pressed() -> void:
	is_thrust_pressed = true
	
	# Reward rapid pressing
	var time_since_last_press : float = Time.get_ticks_msec() / 1000.0 - last_thrust_press_time
	
	if time_since_last_press < 0.3:  # If pressed within 0.3 seconds
		thrust_multiplier = min(thrust_multiplier + 0.3, 2.5)  # Build up multiplier
	else:
		thrust_multiplier = 1.0  # Reset if too slow
	
	# Instant thrust burst on each tap
	velocity.y -= thrust_burst * thrust_multiplier
	
	last_thrust_press_time = Time.get_ticks_msec() / 1000.0
	track_thrust += 1
	print("Thrust pressed ", track_thrust)

func _on_thrust_released() -> void:
	is_thrust_pressed = false


func _on_game_timer_timeout() -> void:
	max_player_speed += 50
	if max_player_speed == 200:
		max_player_speed += 150
	game_timer.start()
