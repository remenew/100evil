extends Node2D

## Main entry point for the game
## Initializes core systems and manages scene transitions

# Core system references
var card_database
var deck_manager
var combat_manager
var qi_manager
var combo_manager
var map_manager
var save_manager

# UI references
var main_menu: MainMenu
var map_ui: MapUI
var shop_ui: ShopUI
var reward_ui: RewardUI
var current_combat_scene: Node = null

# Current game state
enum GameState { MAIN_MENU, MAP, COMBAT, SHOP, DECK_BUILDER, GAME_OVER }
var current_state: GameState = GameState.MAIN_MENU

# Run data
var player_deck = []
var current_gold: int = 100

func _ready():
	print("Initializing game...")
	initialize_systems()
	show_main_menu()

func initialize_systems():
	# CardDatabase is already loaded as autoload singleton
	if not CardDatabase.is_loaded():
		await CardDatabase.database_loaded
	
	# Initialize deck manager
	deck_manager = DeckManager.new()
	deck_manager.name = "DeckManager"
	add_child(deck_manager)
	
	# Initialize combat manager
	combat_manager = CombatManager.new()
	combat_manager.name = "CombatManager"
	add_child(combat_manager)
	
	# Connect combat signals
	combat_manager.victory_achieved.connect(_on_combat_victory)
	combat_manager.defeat_occurred.connect(_on_combat_defeat)
	
	# Initialize Qi manager
	qi_manager = QiManager.new()
	qi_manager.name = "QiManager"
	add_child(qi_manager)
	
	# Initialize combo manager
	combo_manager = ElementComboManager.new()
	combo_manager.name = "ElementComboManager"
	add_child(combo_manager)
	
	# Initialize map manager
	map_manager = MapManager.new()
	map_manager.name = "MapManager"
	add_child(map_manager)
	
	# Connect map signals
	map_manager.combat_node_selected.connect(_on_map_combat_node)
	map_manager.shop_node_selected.connect(_on_map_shop_node)
	map_manager.rest_node_selected.connect(_on_map_rest_node)
	map_manager.map_completed.connect(_on_map_completed)
	
	# Initialize save manager
	save_manager = SaveManager.new()
	save_manager.name = "SaveManager"
	add_child(save_manager)
	
	print("All systems initialized")

func start_new_run():
	print("Starting new run...")
	
	# Initialize player deck - clear and copy elements
	player_deck.clear()
	var new_deck = CardDatabase.get_starting_deck()
	for card in new_deck:
		player_deck.append(card)
	current_gold = 100
	
	# Generate map
	map_manager.generate_mvp_map()
	
	# Show map
	show_map()

func show_map():
	current_state = GameState.MAP
	
	# Clean up other scenes
	_cleanup_scenes()
	
	# Create and show map UI
	if not map_ui:
		map_ui = MapUI.new()
		map_ui.name = "MapUI"
		map_ui.set_map_manager(map_manager)
		map_ui.node_clicked.connect(_on_map_node_clicked)
		add_child(map_ui)
	
	map_ui.visible = true
	map_ui.show_map()
	
	print("Showing map")

func start_combat(enemy_data: Dictionary = {}):
	print("Main: start_combat called")
	current_state = GameState.COMBAT
	
	# Hide map UI
	if map_ui:
		map_ui.hide_map()
	
	# Create combat scene
	if current_combat_scene:
		current_combat_scene.queue_free()
	
	current_combat_scene = preload("res://src/combat/combat_scene.tscn").instantiate()
	add_child(current_combat_scene)
	print("Main: Combat scene created and added to tree")
	
	# Wait one frame to ensure combat_scene _ready() is fully executed
	await get_tree().process_frame
	print("Main: Combat scene ready")
	
	# Create card instances from deck
	var card_instances = []
	for card_data in player_deck:
		var instance = CardFactory.create_instance(card_data)
		card_instances.append(instance)
	
	print("Main: Starting combat with %d cards" % card_instances.size())
	print("Main: Combat manager state before start: %d" % combat_manager.current_state)
	
	# Start combat
	combat_manager.start_combat(card_instances, enemy_data)
	
	print("Main: Combat started, state after: %d" % combat_manager.current_state)

func show_shop():
	current_state = GameState.SHOP
	print("Showing shop")
	
	# Hide map
	if map_ui:
		map_ui.visible = false
	
	# Create shop UI if not exists
	if not shop_ui:
		shop_ui = ShopUI.new()
		shop_ui.name = "ShopUI"
		shop_ui.card_purchased.connect(_on_card_purchased)
		shop_ui.shop_left.connect(_on_shop_left)
		add_child(shop_ui)
	
	# Initialize shop
	shop_ui.init_shop(current_gold, player_deck)
	shop_ui.show_shop()

func _on_card_purchased(card: CardData) -> void:
	print("Purchased card: " + card.card_name)

func _on_shop_left() -> void:
	print("Left shop")
	if shop_ui:
		shop_ui.hide_shop()
	map_manager.complete_current_node()
	show_map()

func show_rest():
	current_state = GameState.SHOP  # Use same state for now
	print("Showing rest")
	# TODO: Implement rest UI
	# For now, heal player and return to map
	if combat_manager.player:
		combat_manager.player.heal(20)
	await get_tree().create_timer(1.0).timeout
	map_manager.complete_current_node()
	show_map()

func show_main_menu():
	current_state = GameState.MAIN_MENU
	
	_cleanup_scenes()
	
	# Clean up victory screen if exists
	_cleanup_victory_screen()
	
	# Create and show main menu
	main_menu = preload("res://src/ui/main_menu.tscn").instantiate()
	add_child(main_menu)
	
	# Connect menu signals
	main_menu.start_game_pressed.connect(_on_start_game)
	main_menu.deck_builder_pressed.connect(_on_deck_builder)
	main_menu.quit_pressed.connect(_on_quit_game)
	
	print("Showing main menu")

func _cleanup_victory_screen():
	var bg = get_node_or_null("VictoryBackground")
	if bg:
		bg.queue_free()
	var vl = get_node_or_null("VictoryLabel")
	if vl:
		vl.queue_free()
	var sl = get_node_or_null("VictoryStatsLabel")
	if sl:
		sl.queue_free()
	print("Main: Victory screen cleaned up")

func _cleanup_scenes():
	# Remove main menu
	if main_menu:
		main_menu.queue_free()
		main_menu = null
	
	# Remove combat scene
	if current_combat_scene:
		current_combat_scene.queue_free()
		current_combat_scene = null
	
	# Hide map
	if map_ui:
		map_ui.visible = false
	
	# Hide shop
	if shop_ui:
		shop_ui.visible = false

# ========== Event Handlers ==========

func _on_start_game():
	print("Starting new game...")
	start_new_run()

func _on_deck_builder():
	print("Opening deck builder...")
	show_deck_builder()

func _on_quit_game():
	print("Quitting game...")
	get_tree().quit()

func _on_map_node_clicked(node: MapNode) -> void:
	print("Selected node: " + node.get_type_name())

func _on_map_combat_node(enemy_data: Dictionary) -> void:
	print("Combat node selected")
	start_combat(enemy_data)

func _on_map_shop_node() -> void:
	print("Shop node selected")
	show_shop()

func _on_map_rest_node() -> void:
	print("Rest node selected")
	show_rest()

func _on_combat_victory() -> void:
	print("Combat won!")
	
	# Generate reward cards (3 random cards)
	var reward_cards = _generate_reward_cards(3)
	
	if reward_cards.size() > 0:
		# Show reward selection UI
		_show_reward_selection(reward_cards)
	else:
		# No rewards available, just complete the node
		_complete_victory()

## Generate reward cards
func _generate_reward_cards(count: int) -> Array:
	var all_cards = CardDatabase.get_all_cards()
	var available = []
	
	print("Main: Total cards in database: %d" % all_cards.size())
	print("Main: Player deck size: %d" % player_deck.size())
	
	# Debug: Check if draw cards exist in database
	var has_jiaohun = CardDatabase.has_card("zhuyou_water_2")
	var has_qingshen = CardDatabase.has_card("zhuyou_metal_2")
	print("Main: Database has 叫魂: %s, 请神: %s" % [has_jiaohun, has_qingshen])
	
	# Filter cards (exclude BASIC rarity to make rewards more interesting)
	for card in all_cards:
		if card.rarity in [CardData.Rarity.COMMON, CardData.Rarity.UNCOMMON, CardData.Rarity.RARE]:
			if not _is_card_in_deck(card):
				available.append(card)
				if card.card_id == "zhuyou_water_2" or card.card_id == "zhuyou_metal_2":
					print("Main: Found draw card in available: %s" % card.card_name)
			else:
				if card.card_id == "zhuyou_water_2" or card.card_id == "zhuyou_metal_2":
					print("Main: Draw card filtered (in deck): %s" % card.card_name)
	
	print("Main: Available reward cards: %d" % available.size())
	
	if available.size() == 0:
		return []
	
	# Shuffle and pick
	available.shuffle()
	var result = []
	for i in range(min(count, available.size())):
		result.append(available[i])
		print("Main: Selected reward %d: %s" % [i, available[i].card_name])
	
	return result

## Check if card is already in deck
func _is_card_in_deck(card: CardData) -> bool:
	for deck_card in player_deck:
		if deck_card.card_id == card.card_id:
			if card.card_id == "zhuyou_water_2" or card.card_id == "zhuyou_metal_2":
				print("Main: Draw card %s already in deck" % card.card_name)
			return true
	return false

## Show reward selection UI
func _show_reward_selection(cards: Array) -> void:
	print("Main: Showing reward selection with %d cards" % cards.size())
	
	# Clean up combat scene
	if current_combat_scene:
		current_combat_scene.queue_free()
		current_combat_scene = null
	
	# Create reward UI using preload to ensure class is available
	if reward_ui:
		reward_ui.queue_free()
	
	var RewardUIClass = preload("res://src/ui/reward_ui.gd")
	reward_ui = RewardUIClass.new()
	reward_ui.name = "RewardUI"
	reward_ui.card_selected.connect(_on_reward_card_selected)
	reward_ui.reward_skipped.connect(_on_reward_skipped)
	add_child(reward_ui)
	
	# Set cards and show
	reward_ui.set_reward_cards(cards)
	reward_ui.show_reward()

## Handle reward card selection
func _on_reward_card_selected(card: CardData) -> void:
	print("Main: Reward card selected: " + card.card_name)
	player_deck.append(card)
	print("Main: Added card to deck. Deck now has %d cards" % player_deck.size())
	
	# Clean up reward UI
	if reward_ui:
		reward_ui.queue_free()
		reward_ui = null
	
	# Complete the victory
	_complete_victory()

## Handle reward skip
func _on_reward_skipped() -> void:
	print("Main: Reward skipped")
	
	# Clean up reward UI
	if reward_ui:
		reward_ui.queue_free()
		reward_ui = null
	
	# Complete the victory
	_complete_victory()

## Complete victory after reward selection
func _complete_victory() -> void:
	print("Main: Completing victory...")
	
	# Complete the combat node
	print("Main: Completing current node: %s" % (map_manager.current_node.node_id if map_manager.current_node else "null"))
	map_manager.complete_current_node()
	
	# Check if this was the boss node BEFORE the delay
	var was_boss = false
	if map_manager.current_node and map_manager.boss_node:
		was_boss = (map_manager.current_node == map_manager.boss_node)
		print("Main: Current node is boss node: %s" % was_boss)
	else:
		print("Main: Cannot check boss node - current: %s, boss: %s" % [map_manager.current_node != null, map_manager.boss_node != null])
	
	# Return to map after delay
	await get_tree().create_timer(2.0).timeout
	
	print("Main: Cleaning up after victory")
	
	# Clean up combat manager state
	if combat_manager:
		combat_manager.cleanup_combat()
	
	# Clean up reward UI if still exists
	if reward_ui:
		reward_ui.queue_free()
		reward_ui = null
	
	# Check if map is completed
	if was_boss:
		print("Main: Boss was defeated! Showing victory screen")
		_on_map_completed()
	else:
		print("Main: Regular combat won, returning to map")
		show_map()

func _on_combat_defeat() -> void:
	print("Combat lost...")
	
	# Record defeat
	if save_manager:
		save_manager.record_defeat()
	
	# Show defeat screen
	_show_defeat_screen()
	
	# Return to main menu after delay
	await get_tree().create_timer(5.0).timeout
	
	# Clean up defeat screen
	_cleanup_defeat_screen()
	
	# Clean up combat manager state
	if combat_manager:
		print("Main: Combat manager state before cleanup (defeat): %d" % combat_manager.current_state)
		combat_manager.cleanup_combat()
		print("Main: Combat manager cleaned up (defeat), state after: %d" % combat_manager.current_state)
	
	# Clean up combat scene
	if current_combat_scene:
		print("Main: Freeing combat scene (defeat)")
		current_combat_scene.queue_free()
		current_combat_scene = null
	
	show_main_menu()

func _show_defeat_screen():
	var defeat_label = Label.new()
	defeat_label.name = "DefeatLabel"
	defeat_label.text = "游戏结束\n\n你被敌人击败了..."
	defeat_label.position = Vector2(540, 300)
	defeat_label.add_theme_font_size_override("font_size", 32)
	defeat_label.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
	defeat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(defeat_label)
	
	# Show stats if available
	if save_manager:
		var stats = save_manager.get_stats()
		var stats_label = Label.new()
		stats_label.name = "DefeatStatsLabel"
		stats_label.text = "总胜率: %.0f%% (胜利: %d / 失败: %d)" % [stats.win_rate * 100, stats.victories, stats.defeats]
		stats_label.position = Vector2(540, 420)
		stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(stats_label)

func _cleanup_defeat_screen():
	var defeat_label = get_node_or_null("DefeatLabel")
	if defeat_label:
		defeat_label.queue_free()
	
	var stats_label = get_node_or_null("DefeatStatsLabel")
	if stats_label:
		stats_label.queue_free()

func _on_map_completed() -> void:
	print("Map completed! Victory! Calling show_victory_screen...")
	show_victory_screen()

func show_victory_screen():
	print("Main: show_victory_screen called!")
	current_state = GameState.GAME_OVER
	
	# Hide map UI if visible
	if map_ui:
		map_ui.visible = false
		print("Main: Map UI hidden")
	
	print("Main: Creating victory screen UI...")
	
	# Create a background panel
	var bg_panel = ColorRect.new()
	bg_panel.name = "VictoryBackground"
	bg_panel.color = Color(0.1, 0.15, 0.2, 0.95)
	bg_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_panel.z_index = 100  # Ensure it's on top
	add_child(bg_panel)
	print("Main: Victory background added")
	
	# Record victory and unlock cards
	if save_manager:
		save_manager.record_victory()
		# Unlock all cards in player deck
		for card in player_deck:
			save_manager.unlock_card(card.card_id)
		save_manager.save_game()
	
	# Show victory UI
	var victory_label = Label.new()
	victory_label.name = "VictoryLabel"
	victory_label.text = "恭喜通关！\n\n你成功击败了所有敌人！"
	victory_label.position = Vector2(540, 300)
	victory_label.add_theme_font_size_override("font_size", 32)
	victory_label.add_theme_color_override("font_color", Color(1, 0.9, 0.3))  # Gold color
	victory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_label.z_index = 101  # Above background
	add_child(victory_label)
	print("Main: Victory label added")
	
	# Show stats
	if save_manager:
		var stats = save_manager.get_stats()
		var stats_label = Label.new()
		stats_label.name = "VictoryStatsLabel"
		stats_label.text = "胜率: %.0f%% (胜利: %d / 失败: %d)" % [stats.win_rate * 100, stats.victories, stats.defeats]
		stats_label.position = Vector2(540, 420)
		stats_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
		stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats_label.z_index = 101  # Above background
		add_child(stats_label)
		print("Main: Victory stats label added")
	
	# Return to main menu after delay
	await get_tree().create_timer(5.0).timeout
	
	# Clean up
	var bg = get_node_or_null("VictoryBackground")
	if bg:
		bg.queue_free()
	var vl = get_node_or_null("VictoryLabel")
	if vl:
		vl.queue_free()
	var sl = get_node_or_null("VictoryStatsLabel")
	if sl:
		sl.queue_free()
	
	show_main_menu()

func show_deck_builder():
	current_state = GameState.DECK_BUILDER
	# TODO: Implement deck builder UI
	print("Showing deck builder")
