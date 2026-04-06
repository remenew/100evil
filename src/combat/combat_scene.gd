extends Node2D

## Combat Scene - Visual representation of the combat

@onready var combat_manager = $"/root/Main/CombatManager"

# UI References
var player_panel: StatusPanel
var enemy_displays = []
var enemy_intent_displays = []
var hand_display: HandDisplay
var combo_display: Control
var turn_display: Label
var message_label: Label
var end_turn_button: Button

# Colors - Improved contrast
const BG_COLOR = Color(0.06, 0.06, 0.1)  # Darker background
const PANEL_COLOR = Color(0.15, 0.17, 0.22, 0.95)
const CARD_AREA_COLOR = Color(0.12, 0.14, 0.18, 0.9)  # Slightly lighter than bg
const BUTTON_COLOR = Color(0.25, 0.45, 0.75)  # Brighter blue
const BUTTON_HOVER_COLOR = Color(0.35, 0.55, 0.85)

func _ready():
	# Setup UI first (synchronous)
	setup_ui()
	connect_signals()
	
	# Then wait for frame to ensure combat_manager is accessible
	await get_tree().process_frame

func _exit_tree():
	print("CombatScene: _exit_tree called")
	# Clear references to help garbage collection
	hand_display = null
	player_panel = null
	enemy_displays.clear()
	enemy_intent_displays.clear()

func setup_ui():
	# Background
	var bg = ColorRect.new()
	bg.color = BG_COLOR
	bg.size = Vector2(1280, 720)
	add_child(bg)
	
	# Player panel (top-left)
	player_panel = StatusPanel.new()
	player_panel.name = "PlayerPanel"
	player_panel.position = Vector2(20, 20)
	add_child(player_panel)
	
	# Turn info (top-center)
	var turn_panel = Panel.new()
	turn_panel.position = Vector2(540, 20)
	turn_panel.size = Vector2(200, 80)
	add_child(turn_panel)
	
	var turn_title = Label.new()
	turn_title.text = "回合"
	turn_title.position = Vector2(600, 25)
	turn_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(turn_title)
	
	turn_display = Label.new()
	turn_display.name = "TurnDisplay"
	turn_display.text = "第 1 回合"
	turn_display.position = Vector2(550, 45)
	turn_display.size = Vector2(180, 30)
	turn_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_display.add_theme_font_size_override("font_size", 20)
	add_child(turn_display)
	
	# Combo display (top-right)
	combo_display = create_combo_display()
	combo_display.position = Vector2(900, 20)
	add_child(combo_display)
	
	# Enemy area (center-top)
	var enemy_area = Control.new()
	enemy_area.name = "EnemyArea"
	enemy_area.position = Vector2(400, 150)
	enemy_area.size = Vector2(800, 250)
	add_child(enemy_area)
	
	# Card area (bottom) - with visible border
	var card_area_bg = Panel.new()
	card_area_bg.name = "CardAreaBg"
	card_area_bg.position = Vector2(50, 420)
	card_area_bg.size = Vector2(1180, 280)
	card_area_bg.z_index = 40  # Lower than hand display
	var card_area_style = StyleBoxFlat.new()
	card_area_style.bg_color = CARD_AREA_COLOR
	card_area_style.border_width_left = 2
	card_area_style.border_width_right = 2
	card_area_style.border_width_top = 2
	card_area_style.border_width_bottom = 2
	card_area_style.border_color = Color(0.3, 0.35, 0.45)
	card_area_style.set_corner_radius_all(8)
	card_area_bg.add_theme_stylebox_override("panel", card_area_style)
	add_child(card_area_bg)
	
	# Hand display (polished card UI)
	hand_display = HandDisplay.new()
	hand_display.name = "HandDisplay"
	hand_display.combat_manager = combat_manager
	hand_display.position = Vector2(60, 430)
	hand_display.size = Vector2(1160, 260)
	hand_display.z_index = 50  # Lower than button
	hand_display.card_selected.connect(_on_card_selected)
	hand_display.card_played.connect(_on_card_played)
	add_child(hand_display)
	print("CombatScene: Hand display created")
	
	# End turn button - positioned at bottom right, clearly visible
	_create_end_turn_button()
	
	# Message label (center)
	message_label = Label.new()
	message_label.name = "MessageLabel"
	message_label.position = Vector2(440, 380)
	message_label.size = Vector2(400, 30)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 18)
	message_label.add_theme_color_override("font_color", Color(1, 0.9, 0.7))
	add_child(message_label)

func _create_end_turn_button():
	# Create a container for the button - positioned in lower right, next to hand area
	var button_container = Control.new()
	button_container.name = "EndTurnContainer"
	button_container.position = Vector2(1050, 550)  # Bottom right area
	button_container.size = Vector2(180, 90)
	button_container.z_index = 300  # Very high z-index
	add_child(button_container)
	
	# Button background panel (dark semi-transparent)
	var button_bg = Panel.new()
	button_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.08, 0.1, 0.14, 0.6)
	bg_style.set_corner_radius_all(15)
	button_bg.add_theme_stylebox_override("panel", bg_style)
	button_container.add_child(button_bg)
	
	# The actual button - larger and more visible
	end_turn_button = Button.new()
	end_turn_button.name = "EndTurnButton"
	end_turn_button.text = "结束回合"
	end_turn_button.position = Vector2(10, 15)
	end_turn_button.size = Vector2(160, 60)
	end_turn_button.add_theme_font_size_override("font_size", 22)
	end_turn_button.add_theme_color_override("font_color", Color.WHITE)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	
	# Normal state - bright blue
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.2, 0.5, 0.85)
	normal_style.set_border_width_all(3)
	normal_style.border_color = Color(1, 1, 1)
	normal_style.set_corner_radius_all(12)
	end_turn_button.add_theme_stylebox_override("normal", normal_style)
	
	# Hover state - lighter blue
	var hover_style = StyleBoxFlat.new()
	hover_style.bg_color = Color(0.3, 0.6, 0.95)
	hover_style.set_border_width_all(3)
	hover_style.border_color = Color(1, 1, 0.8)
	hover_style.set_corner_radius_all(12)
	end_turn_button.add_theme_stylebox_override("hover", hover_style)
	
	# Disabled state - visible gray with border
	var disabled_style = StyleBoxFlat.new()
	disabled_style.bg_color = Color(0.35, 0.38, 0.42)
	disabled_style.set_border_width_all(2)
	disabled_style.border_color = Color(0.6, 0.6, 0.65)
	disabled_style.set_corner_radius_all(12)
	end_turn_button.add_theme_stylebox_override("disabled", disabled_style)
	
	button_container.add_child(end_turn_button)

func create_combo_display() -> Control:
	var container = Control.new()
	container.name = "ComboDisplay"
	container.size = Vector2(300, 80)
	
	var bg = Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.add_child(bg)
	
	var title = Label.new()
	title.text = "五行连携"
	title.position = Vector2(10, 5)
	container.add_child(title)
	
	var chain_label = Label.new()
	chain_label.name = "ChainLabel"
	chain_label.text = "无连携"
	chain_label.position = Vector2(10, 25)
	chain_label.size = Vector2(280, 25)
	chain_label.add_theme_font_size_override("font_size", 14)
	container.add_child(chain_label)
	
	var multiplier_label = Label.new()
	multiplier_label.name = "MultiplierLabel"
	multiplier_label.text = "x1.0"
	multiplier_label.position = Vector2(10, 50)
	multiplier_label.size = Vector2(280, 25)
	multiplier_label.add_theme_font_size_override("font_size", 16)
	multiplier_label.add_theme_color_override("font_color", Color(0.9, 0.7, 0.3))
	container.add_child(multiplier_label)
	
	return container

func connect_signals():
	if combat_manager:
		combat_manager.combat_started.connect(_on_combat_started)
		combat_manager.combat_state_changed.connect(_on_combat_state_changed)
		combat_manager.player_turn_started.connect(_on_player_turn_started)
		combat_manager.enemy_turn_started.connect(_on_enemy_turn_started)
		combat_manager.victory_achieved.connect(_on_victory)
		combat_manager.defeat_occurred.connect(_on_defeat)
		combat_manager.message_shown.connect(_on_message_shown)
		combat_manager.enemy_intent_updated.connect(_on_enemy_intent_updated)
		combat_manager.action_started.connect(_on_action_started)
		combat_manager.action_completed.connect(_on_action_completed)
		
		# Connect to combo manager
		if combat_manager.combo_manager:
			combat_manager.combo_manager.combo_started.connect(_on_combo_changed)
			combat_manager.combo_manager.combo_extended.connect(_on_combo_changed)
			combat_manager.combo_manager.combo_broken.connect(_on_combo_changed)
			combat_manager.combo_manager.combo_reset.connect(_on_combo_changed)

func _on_combat_started():
	show_message("战斗开始！")
	create_enemy_displays()
	update_player_display()
	
	# Wait for combat manager to fully initialize
	await get_tree().create_timer(0.2).timeout
	
	if hand_display and combat_manager and combat_manager.player:
		hand_display.combat_manager = combat_manager
		hand_display.reset_signals()
		hand_display.connect_signals()
		# Force hand update
		hand_display.update_hand()
		print("CombatScene: Hand display initialized with %d cards" % combat_manager.deck_manager.hand.size())
	else:
		push_warning("CombatScene: Could not initialize hand display - combat_manager: %s, player: %s" % [combat_manager != null, combat_manager.player != null if combat_manager else false])

func _on_combat_state_changed(new_state):
	# Use integer values instead of enum constants to avoid parse errors
	match new_state:
		2:  # PLAYER_TURN (CombatManager.CombatState.PLAYER_TURN)
			end_turn_button.disabled = false
			end_turn_button.text = "结束回合"
		3:  # ENEMY_TURN (CombatManager.CombatState.ENEMY_TURN)
			end_turn_button.disabled = true
			end_turn_button.text = "敌人回合..."
		5:  # RESOLVING (CombatManager.CombatState.RESOLVING)
			end_turn_button.disabled = true
			end_turn_button.text = "结算中..."

func _on_player_turn_started():
	turn_display.text = "第 %d 回合" % combat_manager.get_turn_count()
	update_card_display()
	update_enemy_displays()
	show_message("你的回合！")

func _on_enemy_turn_started():
	show_message("敌人回合")

func _on_enemy_intent_updated(intents: Array):
	for i in range(min(intents.size(), enemy_intent_displays.size())):
		var intent_data = intents[i]
		enemy_intent_displays[i].update_intent(intent_data.intent)

func _on_combo_changed(_arg1 = null, _arg2 = null):
	update_combo_display()

func _on_action_started(action_name: String):
	# Visual feedback for action start
	pass

func _on_action_completed(action_name: String, success: bool):
	update_card_display()
	update_enemy_displays()
	update_player_display()

func _on_card_selected(card_ui: Control):
	# Card was selected (hovered/clicked once)
	# Could show targeting indicator here
	pass

func _on_card_played(card_ui: Control):
	# Card was played (double-clicked or confirmed)
	update_card_display()
	update_enemy_displays()
	update_combo_display()

func _on_message_shown(text: String):
	show_message(text)

func _on_victory():
	show_message("胜利！")
	end_turn_button.disabled = true
	end_turn_button.text = "胜利！"

func _on_defeat():
	show_message("失败...")
	end_turn_button.disabled = true
	end_turn_button.text = "失败"

func update_player_display():
	if combat_manager and combat_manager.player:
		player_panel.set_player(combat_manager.player)

func create_enemy_displays():
	# Clear old displays
	for display in enemy_displays:
		display.queue_free()
	for intent in enemy_intent_displays:
		intent.queue_free()
	
	enemy_displays.clear()
	enemy_intent_displays.clear()
	
	if not combat_manager:
		push_warning("CombatScene: No combat manager in create_enemy_displays")
		return
	
	print("CombatScene: Creating enemy displays for %d enemies" % combat_manager.enemies.size())
	
	var enemy_area = get_node_or_null("EnemyArea")
	if not enemy_area:
		push_warning("CombatScene: EnemyArea not found")
		return
	
	var spacing = 200
	var start_x = 50
	var count = combat_manager.enemies.size()
	var total_width = (count - 1) * spacing
	start_x = (enemy_area.size.x - total_width) / 2
	
	for i in range(count):
		var enemy = combat_manager.enemies[i]
		
		# Enemy display
		var display = EnemyDisplay.new()
		display.name = "EnemyDisplay_" + str(i)
		display.position = Vector2(start_x + i * spacing, 0)
		enemy_area.add_child(display)  # Add to tree first
		display.setup(enemy)  # Then setup
		enemy_displays.append(display)
		
		# Intent display (above enemy)
		var intent_display = EnemyIntentDisplay.new()
		intent_display.name = "EnemyIntent_" + str(i)
		intent_display.position = Vector2(start_x + i * spacing + 20, -70)
		enemy_area.add_child(intent_display)  # Add to tree first
		intent_display.bind_to_enemy(enemy)  # Then bind
		enemy_intent_displays.append(intent_display)

func update_enemy_displays():
	for display in enemy_displays:
		display.update_display()

func update_card_display():
	# Use the polished hand display
	if hand_display:
		hand_display.update_hand()

func _on_end_turn_pressed():
	combat_manager.end_player_turn()

func update_combo_display():
	if not combat_manager or not combat_manager.combo_manager:
		return
	
	var chain_label = combo_display.get_node_or_null("ChainLabel")
	var multiplier_label = combo_display.get_node_or_null("MultiplierLabel")
	
	if chain_label:
		var chain = combat_manager.combo_manager.combo_chain
		if chain.size() == 0:
			chain_label.text = "无连携"
		else:
			var names = chain.map(func(e): return Element.get_element_name(e))
			chain_label.text = " -> ".join(names)
	
	if multiplier_label:
		var mult = combat_manager.combo_manager.current_multiplier
		multiplier_label.text = "x%.1f" % mult

func show_message(text: String):
	message_label.text = text
	
	# Clear after 3 seconds
	await get_tree().create_timer(3.0).timeout
	if message_label.text == text:
		message_label.text = ""
