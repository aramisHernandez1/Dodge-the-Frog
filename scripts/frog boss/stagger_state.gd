extends State

@export var staggerDuration: float = 1.5

var timer: float = 0.0

func enter() -> void:
	timer = staggerDuration
	boss.animatedSprite.play("stagger")
	sfx(&"StaggerSound")

func update(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		transitioned.emit("recoveryState")
