extends Control

var infinite_hp: bool = false
var infinite_ammo: bool = false
var speed_hack: bool = false
var rapid_fire: bool = false

func _ready() -> void:
	hide()

func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	
	if "--profile=player2" not in OS.get_cmdline_user_args():
		return
	
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_F1:
				visible = not visible
				get_viewport().set_input_as_handled()
		
# 공격요청 전송		
func _send_cheat(message: Dictionary) -> void:
	if not OS.is_debug_build():
		return
		
	if "--profile=player2" not in OS.get_cmdline_user_args():
		return
	
	var network = get_tree().current_scene.get_node_or_null("NetworkManager")
	
	if network == null:
		print("[CHEAT] NetworkManager not found")
		return
	
	if not network.is_connected_to_server():
		print("[CHEAT] Server not connected")
		return
		
	var result = network.send_message(message)
	print("[CHEAT] Send result: ", result)
	print("[CHEAT] Request: ", message)

func _on_infinite_hp_toggled(toggled_on: bool) -> void:
	infinite_hp = toggled_on
	if infinite_hp:
		_send_cheat({
			"type": "state",
			"hp": 9999
		})


func _on_infinite_ammo_toggled(toggled_on: bool) -> void:
	infinite_ammo = toggled_on
	if infinite_ammo:
		_send_cheat({
			"type": "state",
			"ammo": 9999
		})

func _on_speed_hack_toggled(toggled_on: bool) -> void:
	if not OS.is_debug_build():
		return
	
	if "--profile=player2" not in OS.get_cmdline_user_args():
		return
	
	var network = get_tree().current_scene.get_node_or_null("NetworkManager")
	if network == null:
		return
	speed_hack = toggled_on
	network.speed_hack = toggled_on
	print("[CHEAT]: Speed Test:", speed_hack)
		
	
func _on_rapid_fire_toggled(toggled_on: bool) -> void:
	if not OS.is_debug_build(): 
		return
	if "--profile=player2" not in OS.get_cmdline_user_args():
		return
	
	var network = get_tree().current_scene.get_node_or_null("NetworkManager")
	if network == null:
		return
		
	rapid_fire = toggled_on
	network.rapid_fire = toggled_on
	print("[CHEAT]: Rapid Fire Test:", rapid_fire)

func _on_currency_hack_pressed() -> void:
	_send_cheat({
		"type": "state",
		"silver": 9999,
		"diamond": 9999
	})


func _on_reset_button_pressed() -> void:
	infinite_hp = false
	infinite_ammo = false
	$PanelContainer/MarginContainer/VBoxContainer/InfiniteHP.set_pressed_no_signal(false)
	$PanelContainer/MarginContainer/VBoxContainer/InfiniteAmmo.set_pressed_no_signal(false)


func _on_teleport_pressed() -> void:
	var network = get_tree().current_scene.get_node_or_null("NetworkManager")
	if network == null:
		return
	
	var player = network.get_local_player()
	if player == null:
		return
	
	_send_cheat({
		"type": "position",
		"x": 2200,
		"y": 300,
		"rotation": player.global_rotation
	})
