extends ResourceNode
class_name DashChargeResource


func _on_collected(player: Area2D) -> void:
	#Small safety net to make sure it is a player
	if player.has_method('add_dash_charge'):
		player.add_dash_charge()
		
