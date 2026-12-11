extends State

@export var idleDuration: float = 1.0

var timer: float = 0.0

func enter() -> void:
	timer = idleDuration
	boss.animatedSprite.play("idle")
	boss.face_player()
	sfx(&"IdleSound")

func update(delta) -> void:
	timer -= delta
	if timer <= 0.0:
		transitioned.emit(boss.choose_next_attack())
