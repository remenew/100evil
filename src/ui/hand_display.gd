class_name HandDisplay
extends Control

## Hand Display - Shows the player's hand of cards

var combat_manager
var _signals_connected: bool = false

var card_uis = []
var selected_card: Control = null

signal card_selected(card_ui: Control)
signal card_played(card_ui: Control)

func _ready():
	print("HandDisplay: _ready() called - version 2")
	setup_ui()
	# Don't connect signals here - combat_manager.player doesn't exist yet
	# connect_signals() will be called after combat starts

func _exit_tree():
	print("HandDisplay: _exit_tree called, disconnecting signals")
	_disconnect_signals()

func _disconnect_signals():
	if not combat_manager:
		return
	
	if combat_manager.player_turn_started.is_connected(update_hand):
		combat_manager.player_turn_started.disconnect(update_hand)
	
	if combat_manager.player and combat_manager.player.qi_changed.is_connected(_on_qi_changed):
		combat_manager.player.qi_changed.disconnect(_on_qi_changed)
	
	_signals_connected = false

func setup_ui():
	# Set a subtle but visible background
	var panel = Panel.new()
	panel.name = "Background"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.08, 0.1, 0.14, 0.5)  # Semi-transparent
	bg_style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", bg_style)
	add_child(panel)
	
	# Title label
	var label = Label.new()
	label.name = "HandLabel"
	label.text = "手牌"
	label.position = Vector2(20, 8)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	add_child(label)

func connect_signals():
	# Safety check - only connect once and only when player exists
	if _signals_connected:
		return
	
	if not combat_manager:
		print("HandDisplay: Cannot connect signals - combat_manager is null")
		return
	
	if not combat_manager.player:
		print("HandDisplay: Cannot connect signals - player is null")
		return
	
	# Connect to turn started signal
	if combat_manager.player_turn_started.is_connected(update_hand):
		combat_manager.player_turn_started.disconnect(update_hand)
	combat_manager.player_turn_started.connect(update_hand)
	
	# Connect to player qi_changed
	if combat_manager.player.qi_changed.is_connected(_on_qi_changed):
		combat_manager.player.qi_changed.disconnect(_on_qi_changed)
	combat_manager.player.qi_changed.connect(_on_qi_changed)
	
	_signals_connected = true
	print("HandDisplay: Signals connected successfully")

func reset_signals():
	_signals_connected = false

func update_hand():
	print("HandDisplay: update_hand called")
	
	# Clear existing cards
	for card_ui in card_uis:
		card_ui.queue_free()
	card_uis.clear()
	
	selected_card = null
	
	if not combat_manager:
		print("HandDisplay: No combat manager")
		return
	
	if not combat_manager.deck_manager:
		print("HandDisplay: No deck manager")
		return
	
	# Create card UIs for hand
	var hand = combat_manager.deck_manager.hand
	print("HandDisplay: Hand has %d cards" % hand.size())
	
	if hand.size() == 0:
		print("HandDisplay: Hand is empty")
		return
	var start_x = 100
	var spacing = 160
	
	print("HandDisplay: Creating %d card UIs" % hand.size())
	
	for i in range(hand.size()):
		var card_ui = CardUI.new()
		card_ui.position = Vector2(start_x + i * spacing, 40)
		
		# Add to tree first (so _ready() is called), then set card
		add_child(card_ui)
		card_ui.set_card(hand[i])
		
		# Check if playable
		var qi_cost = hand[i].get_effective_qi_cost()
		var has_enough_qi = combat_manager.player.has_enough_qi(qi_cost)
		card_ui.set_playable(has_enough_qi)
		
		card_ui.card_clicked.connect(_on_card_clicked)
		card_ui.card_hovered.connect(_on_card_hovered)
		card_ui.card_exited.connect(_on_card_exited)
		
		card_uis.append(card_ui)
		print("HandDisplay: Created card UI %d: %s" % [i, hand[i].get_name()])
	
	print("HandDisplay: Created %d card UIs" % card_uis.size())

func _on_card_clicked(card_ui: Control):
	# Deselect previous
	if selected_card and selected_card != card_ui:
		selected_card.deselect()
	
	if selected_card == card_ui:
		# Play the card
		_selected_card_played(card_ui)
	else:
		# Select the card
		selected_card = card_ui
		card_ui.select()
		card_selected.emit(card_ui)

func _selected_card_played(card_ui: Control):
	if not combat_manager:
		return
	
	var target = _get_target()
	var success = combat_manager.play_card(card_ui.card_instance, target)
	
	if success:
		card_played.emit(card_ui)
		selected_card = null
		update_hand()
		
		# Update combo display if available (check if method exists)
		var combo_display = get_node_or_null("../ComboDisplay")
		if combo_display and combo_display.has_method("update_display"):
			combo_display.update_display()

func _get_target() -> CombatEntity:
	# Get first alive enemy
	if combat_manager:
		for enemy in combat_manager.enemies:
			if enemy.is_alive:
				return enemy
	return null

func _on_card_hovered(card_ui: Control):
	# Bring to front
	card_ui.z_index = 10

func _on_card_exited(card_ui: Control):
	card_ui.z_index = 0

func _on_qi_changed(_current: int, _maximum: int):
	# Update playability of all cards
	if not combat_manager or not combat_manager.player:
		return
	
	for card_ui in card_uis:
		if card_ui.card_instance:
			var qi_cost = card_ui.card_instance.get_effective_qi_cost()
			var has_enough = combat_manager.player.has_enough_qi(qi_cost)
			card_ui.set_playable(has_enough)

func get_card_count() -> int:
	return card_uis.size()
