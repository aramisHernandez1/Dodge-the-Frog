extends CanvasLayer

signal start_game

@export var dashFullColor: Color = Color(0.4, 0.8, 1.0)
@export var dashEmptyColor: Color = Color(0.2, 0.2, 0.25, 0.8)

@onready var playerHealthBar: ProgressBar = %PlayerHealthBar
@onready var bossHealthBar: ProgressBar = %BossHealthBar
@onready var dashRow: HBoxContainer = %DashPips
@onready var playerPanel: Control = %PlayerPanel

var dashPips: Array[ColorRect] = []
var _player: Node
var _boss: Node


func _ready() -> void:
	for child in dashRow.get_children():
		if child is ColorRect:
			dashPips.append(child)
	bossHealthBar.visible = false


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("start_game"):
		_on_start_button_pressed()

	_update_bars()



func bind_player(player: Node) -> void:
	_player = player
	for i in dashPips.size():
		dashPips[i].visible = i < player.maxDashCharges


func bind_boss(boss: Node) -> void:
	_boss = boss


func _update_bars() -> void:
	if is_instance_valid(_player):
		playerHealthBar.value = _player.health.get_percent() * 100.0
		for i in dashPips.size():
			dashPips[i].color = dashFullColor if i < _player.currentDashCharges else dashEmptyColor

	var bossAlive := is_instance_valid(_boss)
	bossHealthBar.visible = bossAlive
	if bossAlive:
		bossHealthBar.value = _boss.health.get_percent() * 100.0


func show_message(text: String) -> void:
	$Message.text = text
	$Message.show()
	$MessageTimer.start()
	

func show_game_over(finalScore: int = 0) -> void:
	_show_end_screen("Game Over", finalScore)


func show_victory(finalScore: int = 0) -> void:
	_show_end_screen("You Win!", finalScore)


func _show_end_screen(title: String, finalScore: int) -> void:
	show_message("%s\nScore: %d" % [title, finalScore])
	await $MessageTimer.timeout

	$Message.text = "Dodge the Creeps"
	$Message.show()

	await get_tree().create_timer(1.0).timeout
	$StartButton.show()

func update_score(score: int) -> void:
	$ScoreLabel.text = str(score)


func _on_start_button_pressed():
	$StartButton.hide()
	start_game.emit()


func _on_message_timer_timeout():
	$Message.hide()


func show_gameplay_ui() -> void:
	playerPanel.show()


func hide_gameplay_ui() -> void:
	playerPanel.hide()
	bind_boss(null) # also hides the boss bar
