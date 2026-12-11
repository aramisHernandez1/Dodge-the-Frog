extends Node2D

@export var mob_scene: PackedScene


@export var dash_resource_scene: PackedScene
@export var resource_spawn_margin: float = 80.0 # distance to keep pickups from screen edges
@export var frogBoss: PackedScene

@export var bossSpawnPosition: Vector2 = Vector2(576, 200)
var boss: FrogBoss
@export var bossKillBonus : int = 100

var gameRunning: bool = false
var score: int

# Called when the node enters the scene tree for the first time.
func _ready():
	#new_game()
	$HUD.bind_player($Player)
	
	pass

func _process(delta):
	if Engine.time_scale < 1:
		$Music.pitch_scale = 0.2
	else: 
		$Music.pitch_scale = 1


func game_over():
	if not gameRunning:
		return # already ended (died right after beating the boss)
	gameRunning = false

	$ScoreTimer.stop()
	$MobTimer.stop()
	$StartTimer.stop()
	_clear_boss()
	get_tree().call_group("projectiles", "queue_free")
	$HUD.hide_gameplay_ui()

	var finalScore := score   # save it BEFORE resetting
	score = 0
	$HUD.update_score(score)

	$HUD.show_game_over(finalScore)
	$Music.stop()
	$DeathSound.play()


func new_game() -> void:
	gameRunning = true
	score = 0
	$Player.start($StartPosition.position)
	$StartTimer.start()
	
	$HUD.update_score(score)
	$HUD.show_message("Get Ready")
	$HUD.show_gameplay_ui()
	get_tree().call_group("mobs", "queue_free")
	$Music.play()
	


func _on_mob_timer_timeout():
	# Create a new instance of the Mob Scene
	var mob: Mob = mob_scene.instantiate()
	
	# Choose a random location on Path2D.
	var mob_spawn_location: PathFollow2D = $MobPath/MobSpawnLocation
	mob_spawn_location.progress_ratio = randf()
	
	# Set the mob's position to the random location.
	mob.position = mob_spawn_location.position
	
	# Set the mob's direction perpendicular to the path direction
	var direction: float = mob_spawn_location.rotation + PI / 2
	
	# Add some randomness to the direction
	direction += randf_range(-PI / 4, PI / 4)
	mob.rotation = direction
	
	# Choose the velocity for the mob.
	var velocity: Vector2 = Vector2(randf_range(150.0, 250.0), 0.0)
	mob.linear_velocity = velocity.rotated(direction)
	
	# Spawn the mob by adding it to the Main scene.
	add_child(mob)


func _on_score_timer_timeout():
	score += 1
	$HUD.update_score(score)


func _on_start_timer_timeout():
	$ScoreTimer.start()
	spawn_boss()
	
func spawn_boss() -> void:
	if not frogBoss:
		push_warning("main: no frogBoss scene assigned")
		return

	_clear_boss()

	boss = frogBoss.instantiate()
	boss.arenaMin = Vector2.ZERO
	boss.arenaMax = get_viewport_rect().size # matches the player's screen clamp
	boss.position = bossSpawnPosition
	boss.bossDefeated.connect(_on_boss_defeated)
	add_child(boss)
	$HUD.bind_boss(boss)


func _clear_boss() -> void:
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	$HUD.bind_boss(null)


func _on_boss_defeated() -> void:
	if not gameRunning:
		return
	gameRunning = false

	score += bossKillBonus # boss bonus

	# Stop the run, but leave the frog in place so his death animation and sound can play
	$ScoreTimer.stop()
	$MobTimer.stop()
	$StartTimer.stop()
	get_tree().call_group("mobs", "queue_free")
	get_tree().call_group("projectiles", "queue_free")
	$HUD.update_score(score)

	await get_tree().create_timer(2.0).timeout # let the death play out

	_clear_boss()
	$HUD.hide_gameplay_ui()

	var finalScore := score
	score = 0
	$HUD.update_score(score)

	$HUD.show_victory(finalScore)
	$Music.stop()

func _on_resource_timer_timeout():
	var resource = dash_resource_scene.instantiate()

	var screen_size = get_viewport_rect().size
	var x := randf_range(resource_spawn_margin, screen_size.x - resource_spawn_margin)
	var y := randf_range(resource_spawn_margin, screen_size.y - resource_spawn_margin)

	resource.position = Vector2(x, y)
	add_child(resource)
