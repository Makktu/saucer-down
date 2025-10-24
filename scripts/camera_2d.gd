extends Camera2D

@onready var target: CharacterBody2D = get_tree().get_first_node_in_group("saucer")

func _process(delta: float) -> void:
	if target:
		global_position = target.global_position
