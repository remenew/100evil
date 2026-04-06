class_name CombatUI
extends Control

## Combat UI - Main container for all combat UI elements

var combat_manager

# Sub-UI references
var status_panel: Control
var hand_display: Control
var combo_display: Control
var enemy_displays = []

# End turn button
var end_turn_button: Button
var message_label: Label

func _ready():
	setup_ui()
	connect_combat_signals()

func setup_ui():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Status panel (top-left)
	status_panel = StatusPanel.new()
	status_panel.name = "StatusPanel"
	add_child(status_panel)
	
	# Combo display (top-right)
	combo_display = ComboDisplay.new()
	combo_display.name = "ComboDisplay"
	add_child(combo_display)
	
	# Hand display (bottom)
	hand_display = HandDisplay.new()
	hand_display.name = "HandDisplay"
	add_child(hand_display)
	
	# End turn button
	end_turn_button = Button.new()
	end_turn_button.name = "EndTurnButton"
	end_turn_button.text = "End Turn"
	end_turn_button.position = Vector2(1100, 500)
	end_turn_button.size = Vector2(120, 50)
	end_turn_button.add_theme_font_size_override("font_size", 18)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	add_child(end_turn_button)
	
	# Message label
	message_label = Label.new()
	message_label.name = "MessageLabel"
	message_label.position = Vector2(540, 350)
	message_label.size = Vector2(200, 30)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 18)
	add_child(message_label)
	
	# Link references
	hand_display.combat_manager = combat_manager
	combo_display.combo_manager = combat_manager.combo_manager if combat_manager else null
	message_label.name = "MessageLabel"
	message_label.position = Vector2(540, 350)
	message_label.size = Vector2(200, 30)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 18)
	add_child(message_label)
	
	# Link references
	hand_display.combat_manager = combat_manager
	combo_display.combo_manager = combat_manager.combo_manager if combat_manager else null

func connect_combat_signals():
	if not combat_manager:
		return
	
	combat_manager.combat_started.connect(_on_combat_started)
	combat_manager.player_turn_started.connect(_on_player_turn_started)
	combat_manager.player_turn_ended.connect(_on_player_turn_ended)
	combat_manager.victory_achieved.connect(_on_victory)
	combat_manager.defeat_occurred.connect(_on_defeat)
	
	# Connect player to status panel
	status_panel.set_player(combat_manager.player)

func _on_combat_started():
	show_message("Combat started!")
	
	# Create enemy displays
	create_enemy_displays()
	
	# Update all displays
	update_all_displays()

func create_enemy_displays():
	# Clear old displays
	for display in enemy_displays:
		display.queue_free()
	enemy_displays.clear()
	
	if not combat_manager:
		return
	
	# Create display for each enemy
	var start_x = 900
	var start_y = 150
	var spacing = 190
	
	for i in range(combat_manager.enemies.size()):
		var enemy_display = EnemyDisplay.new()
		enemy_display.name = "EnemyDisplay_" + str(i)
		enemy_display.position = Vector2(start_x + (i % 2) * spacing, start_y + (i / 2) * 160)
		enemy_display.set_enemy(combat_manager.enemies[i])
		add_child(enemy_display)
		enemy_displays.append(enemy_display)

func _on_player_turn_started():
	show_message("Your turn!")
	end_turn_button.disabled = false
	update_all_displays()

func _on_player_turn_ended():
	end_turn_button.disabled = true
	show_message("Enemy turn...")

func _on_end_turn_pressed():
	combat_manager.end_player_turn()

func update_all_displays():
	if hand_display:
		hand_display.update_hand()
	if combo_display:
		combo_display.update_display()
	for display in enemy_displays:
		display.update_display()

func show_message(text: String, duration: float = 2.0):
	message_label.text = text
	print(text)
	
	# Clear after delay
	await get_tree().create_timer(duration).timeout
	if message_label.text == text:
		message_label.text = ""

func _on_victory():
	show_message("Victory!", 5.0)
	end_turn_button.disabled = true

func _on_defeat():
	show_message("Defeat...", 5.0)
	end_turn_button.disabled = true
