extends Node

## Combat Integration Test
## Tests the full combat flow with card system

var combat_manager
var test_results
var tests_passed: int = 0
var tests_failed: int = 0

func _ready():
	test_results = []
	print("Starting combat integration tests...")
	run_tests()

func run_tests():
	test_combat_initialization()
	test_card_play_flow()
	test_combo_system()
	test_enemy_turn()
	test_victory_condition()
	
	print_results()

func test_combat_initialization():
	print("\n--- Test: Combat Initialization ---")
	
	combat_manager = CombatManager.new()
	add_child(combat_manager)
	
	var starting_deck = CardFactory.create_starting_deck()
	combat_manager.start_combat(starting_deck, {"type": "normal", "count": 1})
	
	assert_true(combat_manager.current_state == 1, "Combat should start in player turn")
	assert_true(combat_manager.player != null, "Player should exist")
	assert_true(combat_manager.enemies.size() > 0, "Enemies should exist")
	assert_true(combat_manager.deck_manager.hand.size() > 0, "Player should have cards in hand")

func test_card_play_flow():
	print("\n--- Test: Card Play Flow ---")
	
	if combat_manager.deck_manager.hand.size() == 0:
		assert_true(false, "No cards in hand to test")
		return
	
	var card = combat_manager.deck_manager.hand[0]
	var initial_qi = combat_manager.player.current_qi
	var enemy = combat_manager.enemies[0]
	var enemy_initial_health = enemy.current_health
	
	var success = combat_manager.play_card(card, enemy)
	
	assert_true(success, "Should be able to play card with enough Qi")
	assert_true(combat_manager.player.current_qi < initial_qi, "Qi should be spent")
	assert_true(enemy.current_health < enemy_initial_health, "Enemy should take damage")

func test_combo_system():
	print("\n--- Test: Combo System ---")
	
	combat_manager.combo_manager.reset_combo()
	
	# Test generating combo
	var result1 = combat_manager.combo_manager.add_element(Element.Type.METAL)
	assert_true(result1.success, "Should be able to add first element")
	
	var result2 = combat_manager.combo_manager.add_element(Element.Type.WATER)
	assert_true(result2.is_combo, "Metal->Water should be a generating combo")
	assert_true(result2.multiplier > 1.0, "Combo should increase multiplier")
	
	# Test same element reset
	var result3 = combat_manager.combo_manager.add_element(Element.Type.WATER)
	assert_true(result3.success, "Should process same element")

func test_enemy_turn():
	print("\n--- Test: Enemy Turn ---")
	
	var player_initial_health = combat_manager.player.current_health
	
	combat_manager.end_player_turn()
	
	# Wait a bit for async enemy turn
	await get_tree().create_timer(1.0).timeout
	
	assert_true(combat_manager.current_state == 1, "Should return to player turn")

func test_victory_condition():
	print("\n--- Test: Victory Condition ---")
	
	# Damage enemy to death
	for enemy in combat_manager.enemies:
		enemy.take_damage(999)
	
	assert_true(combat_manager.current_state == 4, "Should achieve victory when all enemies die")

func assert_true(condition: bool, message: String):
	if condition:
		test_results.append("PASS: " + message)
		tests_passed += 1
		print("  PASS: " + message)
	else:
		test_results.append("FAIL: " + message)
		tests_failed += 1
		print("  FAIL: " + message)

func print_results():
	print("\n" + "=".repeat(50))
	print("INTEGRATION TEST RESULTS")
	print("=".repeat(50))
	print("Passed: " + str(tests_passed))
	print("Failed: " + str(tests_failed))
	print("Total: " + str(tests_passed + tests_failed))
	
	if tests_failed == 0:
		print("\nAll tests passed!")
	else:
		print("\nSome tests failed. See details above.")
