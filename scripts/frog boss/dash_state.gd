extends State

@export var telegraphTime: float = 0.5
@export var dashSpeed: float = 600.0
@export var dashDuration: float = 0.4
@export var dashDamage: int = 2

var dashDir: Vector2 = Vector2.ZERO
var dashTimer: float = 0.0
var isDashing: bool = false
var hasHitPlayer: bool = false

func enter() -> void:
	var player = boss.get_tree().get_first_node_in_group("player")
	# Direction is locked once, here, at windup start - NOT re-tracked during
	# the dash. That's what gives the player a fair window to juke out of it.
	dashDir = boss.global_position.direction_to(player.global_position) if player else Vector2.RIGHT
	hasHitPlayer = false
	isDashing = false

	boss.animatedSprite.play("dash_windup")
	sfx(&"WindupSound")
	await boss.get_tree().create_timer(telegraphTime).timeout

	boss.animatedSprite.play("dash")
	sfx(&"DashSound")
	boss.slamHitbox.set_deferred("monitoring", true) # reused as a contact-damage box
	dashTimer = dashDuration
	isDashing = true

func exit() -> void:
	boss.slamHitbox.set_deferred("monitoring", false)
	isDashing = false

func physics_update(delta: float) -> void:
	if not isDashing:
		return

	dashTimer -= delta
	boss.global_position += dashDir * dashSpeed * delta
	boss.clamp_to_arena()
	if not hasHitPlayer and boss.damage_targets_in(boss.slamHitbox, dashDamage):
		hasHitPlayer = true # one hit per dash

	if dashTimer <= 0.0:
		boss.slamHitbox.set_deferred("monitoring", false)
		isDashing = false
		transitioned.emit("recoveryState")
