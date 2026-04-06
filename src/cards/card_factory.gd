class_name CardFactory
extends RefCounted

## Card Factory - Creates CardInstance objects from CardData

static var _instance_counter: int = 0


static func create_instance(card_data: CardData) -> CardInstance:
	if card_data == null:
		push_error("CardFactory: Cannot create instance from null CardData")
		return null
	
	_instance_counter += 1
	return CardInstance.new(card_data, _instance_counter)


static func create_instance_by_id(card_id: String) -> CardInstance:
	var data = CardDatabase.instance.get_card(card_id)
	if data == null:
		push_error("CardFactory: Card not found: %s" % card_id)
		return null
	return create_instance(data)


static func create_instances(card_data_array: Array) -> Array:
	var instances = []
	for data in card_data_array:
		var instance = create_instance(data)
		if instance:
			instances.append(instance)
	return instances


static func create_starting_deck() -> Array:
	var deck_data = CardDatabase.instance.get_starting_deck()
	return create_instances(deck_data)


static func create_random_deck(size: int) -> Array:
	var all_cards = CardDatabase.instance.get_all_cards()
	var deck = []
	
	for i in range(size):
		if all_cards.is_empty():
			break
		var random_card = all_cards[randi() % all_cards.size()]
		var instance = create_instance(random_card)
		if instance:
			deck.append(instance)
	
	return deck


static func create_balanced_deck(extra_cards: int = 6) -> Array:
	var deck = []
	
	for elem in [Element.Type.METAL, Element.Type.WATER, Element.Type.WOOD, Element.Type.FIRE, Element.Type.EARTH]:
		var cards = CardDatabase.instance.get_cards_by_element(elem)
		if not cards.is_empty():
			var random_card = cards[randi() % cards.size()]
			var instance = create_instance(random_card)
			if instance:
				deck.append(instance)
	
	for i in range(extra_cards):
		var all_cards = CardDatabase.instance.get_all_cards()
		if not all_cards.is_empty():
			var random_card = all_cards[randi() % all_cards.size()]
			var instance = create_instance(random_card)
			if instance:
				deck.append(instance)
	
	return deck


static func reset_counter():
	_instance_counter = 0
