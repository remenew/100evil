class_name CombatManager
extends Node

## Combat Manager - Full turn-based combat system

enum CombatState {
	NOT_STARTED,
	SETUP,
	PLAYER_TURN,
	ENEMY_TURN,
	RESOLVING,
	VICTORY,
	DEFEAT
}

var player = null
var enemies = []
var current_target = null

var current_state = CombatState.NOT_STARTED
var current_turn = 0
var current_enemy_index = 0
var is_resolving = false

var deck_manager
var combo_manager
var qi_manager

const CARDS_DRAWN_PER_TURN = 5
const ENEMY_ACTION_DELAY = 0.8

signal combat_started
signal combat_ended(victory)
signal combat_state_changed(new_state)
signal turn_started(turn_number)
signal player_turn_started
signal player_turn_ended
signal enemy_turn_started
signal enemy_turn_ended
signal action_started(action_name)
signal action_completed(action_name, success)
signal victory_achieved
signal defeat_occurred
signal enemy_intent_updated(intents)
signal message_shown(text)

func _ready():
	_initialize_systems()

func _initialize_systems():
	deck_manager = DeckManager.new()
	deck_manager.name = "DeckManager"
	add_child(deck_manager)
	
	combo_manager = ElementComboManager.new()
	combo_manager.name = "ElementComboManager"
	add_child(combo_manager)
	
	qi_manager = QiManager.new()
	qi_manager.name = "QiManager"
	add_child(qi_manager)

func start_combat(starting_deck, enemy_data = {}):
	print("CombatManager: start_combat called, current_state = %d" % current_state)
	
	# Force cleanup if combat is already in progress or ended
	if current_state != CombatState.NOT_STARTED:
		print("CombatManager: Forcing cleanup before starting new combat")
		cleanup_combat()
	
	_change_state(CombatState.SETUP)
	current_turn = 0
	
	_create_player()
	_create_enemies(enemy_data)
	_initialize_deck(starting_deck)
	
	print("CombatManager: Combat started, emitting combat_started signal")
	combat_started.emit()
	show_message("Combat started!")
	
	start_player_turn()

func _create_player():
	if player:
		player.queue_free()
	
	player = Player.new()
	player.name = "Player"
	player.died.connect(_on_player_died)
	add_child(player)
	qi_manager.set_player(player)

func _create_enemies(enemy_data):
	print("CombatManager: _create_enemies called")
	
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	
	if enemy_data.is_empty():
		enemy_data = {"type": "normal", "count": 1}
	
	var count = enemy_data.get("count", 1)
	var type = enemy_data.get("type", "normal")
	
	print("CombatManager: Creating %d enemies of type %s" % [count, type])
	
	for i in range(count):
		var enemy = _create_enemy(type, i)
		enemies.append(enemy)
		add_child(enemy)
		print("CombatManager: Created enemy %d: %s (HP: %d/%d)" % [i, enemy.name, enemy.current_health, enemy.max_health])
	
	if enemies.size() > 0 and enemies[0].is_alive:
		current_target = enemies[0]
	
	print("CombatManager: Total enemies created: %d" % enemies.size())

func _create_enemy(type, index):
	var enemy = Enemy.new()
	enemy.name = "Enemy_" + str(index)
	
	match type:
		"elite":
			enemy.enemy_type = 1
			enemy.max_health = 80
			enemy.current_health = 80
		"boss":
			enemy.enemy_type = 2
			enemy.max_health = 150
			enemy.current_health = 150
		_:
			enemy.enemy_type = 0
			enemy.max_health = 40
			enemy.current_health = 40
	
	enemy.died.connect(_on_enemy_died)
	return enemy

func _initialize_deck(card_array):
	var card_instances = []
	for item in card_array:
		if item is CardInstance:
			# Already an instance, use directly
			card_instances.append(item)
		elif item is CardData:
			# Need to create instance
			var instance = CardFactory.create_instance(item)
			card_instances.append(instance)
	
	deck_manager.initialize_deck_from_instances(card_instances)
	deck_manager.shuffle_draw_pile()

func end_combat(victory):
	if victory:
		_change_state(CombatState.VICTORY)
		victory_achieved.emit()
	else:
		_change_state(CombatState.DEFEAT)
		defeat_occurred.emit()
	
	combat_ended.emit(victory)
	show_message("Combat ended - " + ("Victory!" if victory else "Defeat..."))

func start_player_turn():
	print("CombatManager: start_player_turn called")
	_change_state(CombatState.PLAYER_TURN)
	current_turn += 1
	is_resolving = false
	
	turn_started.emit(current_turn)
	_process_turn_start(player)
	qi_manager.restore_qi_for_turn()
	deck_manager.start_turn()
	deck_manager.draw_cards(CARDS_DRAWN_PER_TURN)
	_update_enemy_intents()
	combo_manager.start_turn()
	
	player_turn_started.emit()
	show_message("Player Turn " + str(current_turn))

func end_player_turn():
	print("CombatManager: end_player_turn called, current_state: %d" % current_state)
	if current_state != CombatState.PLAYER_TURN:
		print("CombatManager: Cannot end player turn, not in player turn state")
		return
	
	player_turn_ended.emit()
	_process_turn_end(player)
	deck_manager.end_turn()
	
	if not player.is_alive:
		end_combat(false)
		return
	
	start_enemy_turn()

func start_enemy_turn():
	print("CombatManager: start_enemy_turn called, enemies count: %d" % enemies.size())
	_change_state(CombatState.ENEMY_TURN)
	current_enemy_index = 0
	is_resolving = false
	
	enemy_turn_started.emit()
	show_message("Enemy Turn")
	
	await _process_enemy_turns()
	
	if current_state == CombatState.ENEMY_TURN:
		_check_combat_end()
	
	if current_state == CombatState.ENEMY_TURN:
		enemy_turn_ended.emit()
		start_player_turn()

func _process_enemy_turns():
	print("CombatManager: _process_enemy_turns called, processing %d enemies" % enemies.size())
	for i in range(enemies.size()):
		var enemy = enemies[i]
		current_enemy_index = i
		
		print("CombatManager: Processing enemy %d: %s (alive: %s)" % [i, enemy.name, enemy.is_alive])
		
		if not enemy.is_alive:
			print("CombatManager: Enemy %d is dead, skipping" % i)
			continue
		
		if not player.is_alive:
			print("CombatManager: Player is dead, stopping enemy turns")
			return
		
		await _process_single_enemy_turn(enemy)

func _process_single_enemy_turn(enemy):
	print("CombatManager: _process_single_enemy_turn for %s" % enemy.name)
	is_resolving = true
	_process_turn_start(enemy)
	
	if not enemy.can_act():
		show_message(enemy.entity_name + " is stunned")
		await _wait(0.5)
		_process_turn_end(enemy)
		is_resolving = false
		return
	
	action_started.emit(enemy.entity_name + "_action")
	
	var move = enemy.decide_move(player)
	var move_name = move.get("name", move.get("description", "Unknown"))
	show_message(enemy.entity_name + " uses " + move_name)
	print("CombatManager: Enemy %s uses move: %s" % [enemy.name, move_name])
	_execute_enemy_move(enemy, move)
	
	await _wait(ENEMY_ACTION_DELAY)
	
	action_completed.emit(enemy.entity_name + "_action", true)
	_process_turn_end(enemy)
	
	is_resolving = false

func _execute_enemy_move(enemy, move):
	if move.has("damage"):
		var damage = move.get("damage", 0)
		if damage > 0:
			if enemy.status_manager:
				damage = enemy.status_manager.modify_outgoing_damage(damage)
			player.take_damage(damage, enemy)
	
	if move.has("effects"):
		for effect in move.get("effects", []):
			_execute_enemy_effect(enemy, effect)

func _execute_enemy_effect(enemy, effect):
	match effect.get("type", ""):
		"status":
			var status_type = effect.get("status", "")
			var duration = effect.get("duration", 1)
			player.apply_status_effect(status_type, duration, 0)
		"shield":
			var amount = effect.get("amount", 0)
			enemy.add_shield(amount)
		"heal":
			var amount = effect.get("amount", 0)
			enemy.heal(amount)

func _process_turn_start(entity):
	if entity:
		entity.start_turn()

func _process_turn_end(entity):
	if entity:
		entity.end_turn()

func play_card(card_instance, target = null):
	if current_state != CombatState.PLAYER_TURN:
		show_message("Not player turn!")
		return false
	
	if is_resolving:
		show_message("Resolving...")
		return false
	
	if not card_instance or not card_instance.data:
		return false
	
	var qi_cost = card_instance.data.qi_cost
	if not qi_manager.can_spend_qi(qi_cost):
		show_message("Not enough Qi! Need " + str(qi_cost))
		return false
	
	var actual_target = target
	if actual_target == null and card_instance.data.targets_enemy:
		actual_target = current_target
	
	if card_instance.data.targets_enemy and (actual_target == null or not actual_target.is_alive):
		show_message("No valid target!")
		return false
	
	is_resolving = true
	action_started.emit(card_instance.data.card_name)
	
	if not qi_manager.spend_qi(qi_cost):
		is_resolving = false
		return false
	
	var element = card_instance.data.element
	var combo_result = combo_manager.add_element(element)
	if combo_result.get("is_combo", false):
		show_message(combo_result.message)
	
	var battle_context = BattleContext.new(player, actual_target, enemies, deck_manager)
	var combo_multiplier = combo_result.get("multiplier", 1.0) if combo_result.get("is_combo", false) else 1.0
	
	var effect_results = EffectExecutor.execute_card(card_instance.data, battle_context, combo_multiplier)
	
	deck_manager.play_card(card_instance)
	_check_combat_end()
	
	action_completed.emit(card_instance.data.card_name, effect_results.success)
	is_resolving = false
	
	return effect_results.success

func _update_enemy_intents():
	var intents = []
	for enemy in enemies:
		if enemy.is_alive:
			var intent = enemy.get_next_move_preview()
			intents.append({"enemy": enemy, "intent": intent})
	enemy_intent_updated.emit(intents)

func _check_combat_end():
	var any_enemy_alive = false
	for enemy in enemies:
		if enemy.is_alive:
			any_enemy_alive = true
			break
	
	if not any_enemy_alive:
		end_combat(true)
		return
	
	if not player.is_alive:
		end_combat(false)
		return

func _on_enemy_died():
	_check_combat_end()

func _on_player_died():
	end_combat(false)

func set_target(target):
	if target and target.is_alive:
		current_target = target
		return true
	return false

func get_target():
	if current_target and current_target.is_alive:
		return current_target
	
	for enemy in enemies:
		if enemy.is_alive:
			current_target = enemy
			return enemy
	
	return null

func cycle_target():
	var alive_enemies = get_alive_enemies()
	if alive_enemies.size() == 0:
		return null
	
	if current_target == null:
		current_target = alive_enemies[0]
		return current_target
	
	var current_index = alive_enemies.find(current_target)
	var next_index = (current_index + 1) % alive_enemies.size()
	current_target = alive_enemies[next_index]
	
	return current_target

func _change_state(new_state):
	if current_state != new_state:
		current_state = new_state
		combat_state_changed.emit(new_state)

func _wait(seconds):
	return get_tree().create_timer(seconds).timeout

func show_message(text):
	message_shown.emit(text)
	print("[Combat] " + text)

func get_alive_enemies():
	return enemies.filter(func(e): return e.is_alive)

func is_player_turn():
	return current_state == CombatState.PLAYER_TURN

func can_play_card():
	return current_state == CombatState.PLAYER_TURN and not is_resolving

func is_combat_active():
	return current_state == CombatState.PLAYER_TURN or current_state == CombatState.ENEMY_TURN

func get_turn_count():
	return current_turn

func cleanup_combat():
	print("CombatManager: cleanup_combat called")
	
	if player:
		player.queue_free()
		player = null
	
	for enemy in enemies:
		enemy.queue_free()
	enemies.clear()
	
	current_state = CombatState.NOT_STARTED
	current_turn = 0
	current_target = null
	is_resolving = false
	
	deck_manager.cleanup()
	combo_manager.reset_combo()
	
	print("CombatManager: cleanup_combat completed, state = %d" % current_state)
