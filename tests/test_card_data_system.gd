# Card Data System Test
# Standalone test without GUT dependency

extends Node

var card_database: CardDatabase
var tests_passed: int = 0
var tests_failed: int = 0

func _ready():
	print("Starting card data system tests...")
	run_tests()

func run_tests():
	before_all()
	
	test_element_generating_cycle()
	test_element_overcoming_cycle()
	test_element_relationships()
	test_card_database_loaded()
	test_card_retrieval()
	test_card_factory()
	test_card_instance_state_changes()
	test_starting_deck()
	test_element_names()
	test_card_modifications()
	
	print_results()

func before_all():
	card_database = CardDatabase.new()
	add_child(card_database)
	await card_database.database_loaded

func test_element_generating_cycle():
	print("\nTest: Element Generating Cycle")
	assert_eq(Element.get_generating(Element.Type.METAL), Element.Type.WATER, "Metal generates Water")
	assert_eq(Element.get_generating(Element.Type.WATER), Element.Type.WOOD, "Water generates Wood")
	assert_eq(Element.get_generating(Element.Type.WOOD), Element.Type.FIRE, "Wood generates Fire")
	assert_eq(Element.get_generating(Element.Type.FIRE), Element.Type.EARTH, "Fire generates Earth")
	assert_eq(Element.get_generating(Element.Type.EARTH), Element.Type.METAL, "Earth generates Metal")

func test_element_overcoming_cycle():
	print("\nTest: Element Overcoming Cycle")
	assert_eq(Element.get_overcoming(Element.Type.METAL), Element.Type.WOOD, "Metal overcomes Wood")
	assert_eq(Element.get_overcoming(Element.Type.WOOD), Element.Type.EARTH, "Wood overcomes Earth")
	assert_eq(Element.get_overcoming(Element.Type.EARTH), Element.Type.WATER, "Earth overcomes Water")
	assert_eq(Element.get_overcoming(Element.Type.WATER), Element.Type.FIRE, "Water overcomes Fire")
	assert_eq(Element.get_overcoming(Element.Type.FIRE), Element.Type.METAL, "Fire overcomes Metal")

func test_element_relationships():
	print("\nTest: Element Relationships")
	assert_eq(Element.get_relationship(Element.Type.METAL, Element.Type.WATER), Element.Relationship.GENERATING)
	assert_eq(Element.get_relationship(Element.Type.WATER, Element.Type.METAL), Element.Relationship.GENERATED_BY)
	assert_eq(Element.get_relationship(Element.Type.METAL, Element.Type.WOOD), Element.Relationship.OVERCOMING)
	assert_eq(Element.get_relationship(Element.Type.WOOD, Element.Type.METAL), Element.Relationship.OVERCOME_BY)
	assert_eq(Element.get_relationship(Element.Type.METAL, Element.Type.METAL), Element.Relationship.NONE)

func test_card_database_loaded():
	print("\nTest: Card Database Loaded")
	assert_gt(card_database.get_card_count(), 0, "Database should have cards")

func test_card_retrieval():
	print("\nTest: Card Retrieval")
	var card = card_database.get_card("acu_metal_1")
	assert_not_null(card, "Should retrieve card by ID")
	assert_eq(card.card_name, "Metal Needle - Hegu", "Card should have correct name")
	assert_eq(card.element, Element.Type.METAL, "Card should have correct element")
	assert_eq(card.qi_cost, 1, "Card should have correct cost")

func test_card_factory():
	print("\nTest: Card Factory")
	var card_data = card_database.get_card("acu_metal_1")
	var instance = CardFactory.create_instance(card_data)
	assert_not_null(instance, "Should create instance")
	assert_eq(instance.data, card_data, "Instance should reference data")
	assert_eq(instance.current_state, CardInstance.State.IN_DECK, "New instance should be in deck")

func test_card_instance_state_changes():
	print("\nTest: Card Instance State Changes")
	var card_data = card_database.get_card("acu_metal_1")
	var instance = CardFactory.create_instance(card_data)
	
	instance.change_state(CardInstance.State.IN_HAND)
	assert_eq(instance.current_state, CardInstance.State.IN_HAND, "Should change to hand")
	
	instance.change_state(CardInstance.State.DISCARDED)
	assert_eq(instance.current_state, CardInstance.State.DISCARDED, "Should change to discard")

func test_starting_deck():
	print("\nTest: Starting Deck")
	var deck = CardFactory.create_starting_deck()
	assert_gt(deck.size(), 0, "Starting deck should have cards")
	
	for card in deck:
		assert_eq(card.current_state, CardInstance.State.IN_DECK, "All cards should be in deck")

func test_element_names():
	print("\nTest: Element Names")
	assert_eq(Element.get_element_name(Element.Type.METAL), "Metal")
	assert_eq(Element.get_element_name(Element.Type.WOOD), "Wood")
	assert_eq(Element.get_element_name(Element.Type.WATER), "Water")
	assert_eq(Element.get_element_name(Element.Type.FIRE), "Fire")
	assert_eq(Element.get_element_name(Element.Type.EARTH), "Earth")

func test_card_modifications():
	print("\nTest: Card Modifications")
	var card_data = card_database.get_card("acu_metal_1")
	var instance = CardFactory.create_instance(card_data)
	
	var base_cost = instance.get_effective_qi_cost()
	instance.modify_qi_cost(-1)
	assert_eq(instance.get_effective_qi_cost(), base_cost - 1, "Should reduce cost")
	
	instance.reset_modifications()
	assert_eq(instance.get_effective_qi_cost(), base_cost, "Should reset cost")

func assert_eq(actual, expected, message: String = ""):
	if actual == expected:
		pass_test(message)
	else:
		fail_test("Expected " + str(expected) + " but got " + str(actual) + ". " + message)

func assert_gt(actual, expected, message: String = ""):
	if actual > expected:
		pass_test(message)
	else:
		fail_test("Expected " + str(actual) + " > " + str(expected) + ". " + message)

func assert_not_null(value, message: String = ""):
	if value != null:
		pass_test(message)
	else:
		fail_test("Expected non-null value. " + message)

func pass_test(message: String):
	tests_passed += 1
	if message != "":
		print("  PASS: " + message)

func fail_test(message: String):
	tests_failed += 1
	print("  FAIL: " + message)

func print_results():
	print("\n" + "=".repeat(50))
	print("TEST RESULTS")
	print("=".repeat(50))
	print("Passed: " + str(tests_passed))
	print("Failed: " + str(tests_failed))
	print("Total: " + str(tests_passed + tests_failed))
	
	if tests_failed == 0:
		print("\nAll tests passed!")
	else:
		print("\nSome tests failed.")
