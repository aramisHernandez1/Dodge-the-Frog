extends State

@export var bubble : PackedScene
@export var burstCount: int = 3
@export var burstDelay: float = 0.12
@export var bubbleSpeed: float = 500.0
@export var telegraphTime: float = 0.15 # short tell - this is the reaction-test attack

@export_range(0.0, 1.0) var parryableChance : float = 0.3

func enter() -> void:
	boss.animatedSprite.play("bubble_windup")
	sfx(&"WindupSound")
	await boss.get_tree().create_timer(telegraphTime).timeout

	for i in burstCount:
		_fire_single()
		sfx(&"ShootSound")
		if i < burstCount - 1:
			await boss.get_tree().create_timer(burstDelay).timeout

	transitioned.emit("recoveryState")

func _fire_single() -> void:
	var player = boss.get_tree().get_first_node_in_group("player")
	if not player or not bubble:
		return
		
	var curBubble: Bubble = bubble.instantiate()
	boss.get_tree().current_scene.add_child(curBubble)
	curBubble.global_position = boss.projectileSpawnPoint.global_position
	curBubble.direction = boss.global_position.direction_to(player.global_position)
	curBubble.speed = bubbleSpeed
	curBubble.set_parryable(randf() < parryableChance)
