extends Area2D

signal hit

@onready var health: Health = $health

@export var speed: float = 400 # How fast the player will move (pixels/sec).

@export_group("Dash")
@export var dashSpeed: float = 800
@export var dashDuration: float = 0.15
@export var dashRechargeTime: float = 0.5

@export var iframeDuration: float = 0.08 # part of dash where the player takes no damage

@export var maxDashCharges: int = 2

# Dash aiming and bullet time
@export var aimActivationDelay: float = 0.15  # how long you hold "dash" before slow-mo kicks in
@export var aimSlowDuration: float = 0.5      # how long the slow-mo window itself lasts once triggered
@export var aimSlowTimeScale: float = 0.2     # how slow the world gets during that window
@export var debugDash: bool = false           # prints the chosen dash direction to help diagnose issues

var isDashing: bool = false
var dashTimer: float = 0
var dashDirection: Vector2 = Vector2.RIGHT

var isAiming: bool = false
var aimHoldTimer: float = 0.0
var aimVisualsActive: bool = false   # true from "activation delay passed" until release
var slowMoActive: bool = false       # true only during the timed slow-mo window
var slowMoTimer: float = 0.0

var lastAimDirection: Vector2 = Vector2.RIGHT # safe fallback, never zero

var currentDashCharges: int = 1
var rechargeTimer: float = 0

#Dash visuals
@export_group("Dash Visuals")
@export var ghostSpawnInterval: float = 0.03
@export var ghostLifeTime: float = 0.25
@export var ghostColor: Color = Color(1, 1, 1, 0.5)

var ghostTimer: float = 0

var isInvincible: bool = false

@export var arrowOrbitRadius: float = 40.0
@export var arrowPixelScale: float = 3.0
@export var arrowColor: Color = Color(1, 1, 1, 0.9)
var dashArrowSprite: Sprite2D


@export_group("Parry")
@export var parryWindow: float = 0.2        # how long the parry is active after pressing
@export var parryCooldown: float = 0.5      # time from press until you can parry again
@export var parryRadius: float = 70.0       # how close a projectile must be
@export var parryRefundsDash: bool = true   # successful parry gives back a dash charge
@export var parryFlashColor: Color = Color(1, 1, 0.5, 0.6)

var parryTimer: float = 0.0
var parryCooldownTimer: float = 0.0


@export_group("Hit")
@export var hitIframeDuration: float = 1.0   # real-time seconds of invincibility after being hit
@export var hitFlashInterval: float = 0.08   # how fast the sprite blinks
@export var hitFlashAlpha: float = 0.3       # alpha during the "off" part of the blink

var hitIframeTimer: float = 0.0

var screen_size

func _ready():
	screen_size = get_viewport_rect().size
	hide()
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)
	_create_dash_arrow()
	$AnimatedSprite2D.animation = "Walk"
	


func _process(delta):
	regen_dash_charges(delta)
	update_hit_iframes(delta)

	var velocity: Vector2 = Vector2.ZERO
	if Input.is_action_pressed("move_right"):
		velocity.x += 1
	if Input.is_action_pressed("move_left"):
		velocity.x -= 1
	if Input.is_action_pressed("move_down"):
		velocity.y += 1
	if Input.is_action_pressed("move_up"):
		velocity.y -= 1

	if velocity.length() > 0:
		velocity = velocity.normalized() * speed
		$AnimatedSprite2D.play()
	#else:
		#$AnimatedSprite2D.stop()

	handle_dash_input(delta)
	handle_parry(delta)
	update_dash_movement(delta)

	if not isDashing:
		position += velocity * delta
	position = position.clamp(Vector2.ZERO, screen_size)

	if velocity.x != 0:
		$AnimatedSprite2D.animation = "Walk"
		$AnimatedSprite2D.flip_v = false
		$AnimatedSprite2D.flip_h = velocity.x < 0
	else: 
		$AnimatedSprite2D.animation = "Walk"
	#elif velocity.y != 0:
		#$AnimatedSprite2D.animation = "Up"
		#$AnimatedSprite2D.flip_v = velocity.y > 0

func handle_parry(delta: float) -> void:
	if not visible:
		return

	parryCooldownTimer = max(parryCooldownTimer - delta, 0.0)

	if Input.is_action_just_pressed("parry") and parryCooldownTimer <= 0.0 and not isDashing:
		$ParrySound.play()
		parryTimer = parryWindow
		parryCooldownTimer = parryCooldown
		_spawn_parry_flash()

	if parryTimer > 0.0:
		parryTimer -= delta
		_try_parry_projectiles()


func _try_parry_projectiles() -> void:
	var aimDir: Vector2 = get_aim_direction()
	for p in get_tree().get_nodes_in_group("parryable_projectile"):
		if p is Projectile and global_position.distance_to(p.global_position) <= parryRadius:
			if p.try_parry(self, aimDir) and parryRefundsDash:
				add_dash_charge()


func _spawn_parry_flash() -> void:
	var ring := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 32:
		var a: float = TAU * i / 32.0
		points.append(Vector2(cos(a), sin(a)) * parryRadius)
	ring.polygon = points
	ring.color = parryFlashColor
	ring.z_index = 9
	ring.scale = Vector2.ONE * 0.3
	add_child(ring)

	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE, parryWindow)
	tween.tween_property(ring, "modulate:a", 0.0, parryWindow)
	tween.chain().tween_callback(ring.queue_free)

func regen_dash_charges(delta: float) -> void:
	if currentDashCharges < maxDashCharges:
		rechargeTimer += delta
		if rechargeTimer >= dashRechargeTime:
			rechargeTimer = 0.0
			currentDashCharges += 1
		else:
			rechargeTimer = 0


func _on_damaged(amount: int) -> void:
	$HitSound.play()
	hitIframeTimer = hitIframeDuration


func _on_died() -> void:
	hide()
	hit.emit()
	$CollisionShape2D.set_deferred("disabled", true)
	hitIframeTimer = 0.0
	$AnimatedSprite2D.modulate.a = 1.0
	_end_aim(false)


func update_hit_iframes(delta: float) -> void:
	if hitIframeTimer <= 0.0:
		return

	# Use real time so i-frames don't stretch out during bullet time
	var realDelta: float = delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
	hitIframeTimer -= realDelta

	if hitIframeTimer <= 0.0:
		hitIframeTimer = 0.0
		$AnimatedSprite2D.modulate.a = 1.0
	else:
		var flashOn: bool = int(Time.get_ticks_msec() / (hitFlashInterval * 1000.0)) % 2 == 0
		$AnimatedSprite2D.modulate.a = 1.0 if flashOn else hitFlashAlpha

# --- Hold to aim dash logic ---

func get_aim_direction() -> Vector2:
	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	if to_mouse.length() < 4.0:
		# Cursor is basically on top of the player — reuse the last real
		# direction instead of falling back to a zero vector.
		return lastAimDirection
	lastAimDirection = to_mouse.normalized()
	return lastAimDirection


func handle_dash_input(delta: float) -> void:
	if Input.is_action_just_pressed("dash") and not isDashing and currentDashCharges > 0:
		isAiming = true
		aimHoldTimer = 0.0
		slowMoTimer = 0.0

	if isAiming:
		aimHoldTimer += delta
		var aimDir := get_aim_direction()

		# Activation delay passed: show the arrow and start the slow-mo window
		if not aimVisualsActive and aimHoldTimer >= aimActivationDelay:
			aimVisualsActive = true
			slowMoActive = true
			Engine.time_scale = aimSlowTimeScale
			$BulletTimeStartSound.play()
			_set_dash_arrow_visible(true)

		if aimVisualsActive:
			_update_dash_arrow(aimDir)

		# Slow-mo only lasts aimSlowDuration of REAL (unscaled) time.
		# delta here is already scaled by time_scale, so divide it back out —
		# otherwise "half a second" would take 2.5 real seconds at a 0.2 scale.
		if slowMoActive:
			var realDelta: float = delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
			slowMoTimer += realDelta
			if slowMoTimer >= aimSlowDuration:
				slowMoActive = false
				Engine.time_scale = 1.0
				$BulletTimeEndSound.play()
				# aimVisualsActive stays true — you keep the arrow and can
				# still pick a direction at normal speed until you release.

		if Input.is_action_just_released("dash"):
			if debugDash:
				print("Dash fired. aimDir=", aimDir, " global_position=", global_position, " mouse=", get_global_mouse_position())
			start_dash(aimDir)
			_end_aim(true)


func _end_aim(clearedByDash: bool) -> void:
	isAiming = false
	aimVisualsActive = false
	slowMoActive = false
	aimHoldTimer = 0.0
	slowMoTimer = 0.0
	Engine.time_scale = 1.0
	$BulletTimeEndSound.play()
	_set_dash_arrow_visible(false)


func start_dash(direction: Vector2) -> void:
	if isDashing or currentDashCharges <= 0:
		return

	$DashSound.play()
	isDashing = true
	dashTimer = dashDuration
	currentDashCharges -= 1
	dashDirection = direction

	isInvincible = true
	$CollisionShape2D.set_deferred("disabled", true)

	ghostTimer = 0.0
	spawn_ghost()


func update_dash_movement(delta: float) -> void:
	if not isDashing:
		return

	dashTimer -= delta
	position += dashDirection * dashSpeed * delta

	ghostTimer -= delta
	if ghostTimer <= 0.0:
		spawn_ghost()
		ghostTimer = ghostSpawnInterval

	if isInvincible and (dashDuration - dashTimer) >= iframeDuration:
		isInvincible = false
		$CollisionShape2D.set_deferred("disabled", false)

	if dashTimer <= 0.0:
		isDashing = false


# --- Dash aim arrow visual (pixel art, fixed-radius direction indicator) ---

func _create_dash_arrow() -> void:
	var pixels := [
		"..###...",
		"...###..",
		"....###.",
		"......##",
		"....###.",
		"...###..",
		"..###...",
	]

	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(pixels.size()):
		var row: String = pixels[y]
		for x in range(row.length()):
			if row[x] == "#":
				img.set_pixel(x, y, Color(1, 1, 1, 1))

	var tex := ImageTexture.create_from_image(img)

	dashArrowSprite = Sprite2D.new()
	dashArrowSprite.texture = tex
	dashArrowSprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dashArrowSprite.scale = Vector2.ONE * arrowPixelScale
	dashArrowSprite.modulate = arrowColor
	dashArrowSprite.z_index = 10
	add_child(dashArrowSprite)

	_set_dash_arrow_visible(false)


func _update_dash_arrow(direction: Vector2) -> void:
	dashArrowSprite.position = direction * arrowOrbitRadius
	dashArrowSprite.rotation = direction.angle()


func _set_dash_arrow_visible(v: bool) -> void:
	dashArrowSprite.visible = v


func spawn_ghost() -> void:
	var ghost: AnimatedSprite2D = $AnimatedSprite2D.duplicate()
	ghost.stop()
	ghost.global_position = $AnimatedSprite2D.global_position
	ghost.global_rotation = $AnimatedSprite2D.global_rotation
	ghost.z_index = z_index - 1
	ghost.modulate = ghostColor

	get_parent().add_child(ghost)

	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, ghostLifeTime)
	tween.tween_callback(ghost.queue_free)


func add_dash_charge() -> void:
	currentDashCharges = min(currentDashCharges + 1, maxDashCharges)


func _can_take_damage() -> bool:
	return not isInvincible and hitIframeTimer <= 0.0

func take_hit(amount: int) -> bool: 
	if isInvincible:
		return false
	health.take_damage(amount)
	return true


func _on_body_entered(body):
	if isInvincible:
		return
	health.take_damage(1)


func start(pos: Vector2) -> void:
	position = pos
	show()
	$CollisionShape2D.disabled = false
	hitIframeTimer = 0.0
	$AnimatedSprite2D.modulate.a = 1.0

	
	health.revive()
	currentDashCharges = maxDashCharges
	rechargeTimer = 0.0
	isDashing = false
	isInvincible = false
	parryTimer = 0.0
	parryCooldownTimer = 0.0
	_end_aim(false)
