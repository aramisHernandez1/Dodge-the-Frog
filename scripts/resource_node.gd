extends Area2D
class_name ResourceNode

# Base class for all pickups (dash charges, shields, speed boosts, etc.)
# Subclasses should override _on_collected() to define what happens.

signal collected(player: Area2D)

## Seconds before despawn when flashing begins
@export var flash_time: float = 3.0
## How fast the flash is at the start and end of the warning period (flashes/sec)
@export var flash_speed_start: float = 4.0
@export var flash_speed_end: float = 14.0

var lifespan: Timer
var _despawning := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	lifespan = $lifespan
	sprite.play("default")


func _process(_delta: float) -> void:
	if _despawning or lifespan.is_stopped():
		return

	var time_left := lifespan.time_left
	if time_left <= flash_time:
		# 0.0 at start of warning -> 1.0 right before despawn
		var t := 1.0 - (time_left / flash_time)
		var speed := lerpf(flash_speed_start, flash_speed_end, t)
		# Square-ish wave: on/off flicker that speeds up as time runs out
		var visible_now := sin(Time.get_ticks_msec() / 1000.0 * speed * TAU) > 0.0
		sprite.modulate.a = 1.0 if visible_now else 0.25


func _on_lifespan_timeout() -> void:
	_despawn()


func _on_area_entered(area) -> void:
	if _despawning:
		return
	if area.is_in_group("player"):
		_despawning = true  # stops the flash and prevents the despawn effect
		_on_collected(area)
		collected.emit(area)
		queue_free()


func _despawn() -> void:
	if _despawning:
		return
	_despawning = true

	# Stop the node from being collected while it fades out
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)


	# Fade out, to make it known it is despawning
	sprite.modulate.a = 1.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.25)
	tween.chain().tween_callback(queue_free)


# To be overridden for specific pickup effect
func _on_collected(player: Area2D) -> void:
	pass
