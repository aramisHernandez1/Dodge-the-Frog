extends State

@export var bubble: PackedScene
@export var bubbleCount: int = 5
@export var spreadAngle: float = 60.0 # total spread, in degrees
@export var bubbleSpeed: float = 150.0
@export var telegraphTime: float = 0.4
@export var texture: Texture

@export_range(0.0, 1.0) var parryableChance : float = 0.3


func enter():
	boss.animatedSprite.play("bubble_windup")
	sfx(&"WindupSound")
	await boss.get_tree().create_timer(telegraphTime).timeout

	_fire_spread()
	boss.animatedSprite.play("bubble_shoot")
	sfx(&"ShootSound")
	await boss.get_tree().create_timer(0.3).timeout

	transitioned.emit("recoveryState")

func _fire_spread() -> void:
	var player = boss.get_tree().get_first_node_in_group("player")
	if not player or not bubble:
		return

	var baseDir: Vector2 = boss.global_position.direction_to(player.global_position)
	var startAngle: float = -deg_to_rad(spreadAngle) / 2.0
	var angleStep: float = deg_to_rad(spreadAngle) / max(bubbleCount - 1, 1)

	for i in bubbleCount:
		var curBubble: Bubble = bubble.instantiate()
		boss.get_tree().current_scene.add_child(curBubble)
		curBubble.global_position = boss.projectileSpawnPoint.global_position
		curBubble.direction = baseDir.rotated(startAngle + angleStep * i)
		curBubble.speed = bubbleSpeed
		
		curBubble.set_parryable(randf() < parryableChance)
		
