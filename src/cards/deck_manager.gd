class_name DeckManager
extends Node

## Deck Manager - Manages deck, hand, discard, and exhaust piles

var draw_pile = []
var hand = []
var discard_pile = []
var exhaust_pile = []

var max_hand_size: int = 10
var cards_drawn_per_turn: int = 5

signal card_drawn(card: CardInstance)
signal card_played(card: CardInstance)
signal card_discarded(card: CardInstance)
signal card_exhausted(card: CardInstance)
signal hand_updated(hand: Array)
signal piles_updated(draw: int, discard: int, exhaust: int)
signal shuffle_occurred()
signal hand_full()


func initialize_deck(card_data_array: Array):
	clear_all_piles()
	
	for data in card_data_array:
		var instance = CardFactory.create_instance(data)
		if instance:
			draw_pile.append(instance)
	
	shuffle_draw_pile()
	emit_piles_updated()


func initialize_deck_from_instances(instances: Array):
	print("DeckManager: initialize_deck_from_instances called with %d instances" % instances.size())
	clear_all_piles()
	
	for instance in instances:
		if instance:
			draw_pile.append(instance)
	
	shuffle_draw_pile()
	emit_piles_updated()
	print("DeckManager: Deck initialized with %d cards in draw pile" % draw_pile.size())


func clear_all_piles():
	print("DeckManager: clear_all_piles called")
	draw_pile.clear()
	hand.clear()
	discard_pile.clear()
	exhaust_pile.clear()


func shuffle_draw_pile():
	draw_pile.shuffle()


func draw_cards(count: int) -> Array:
	print("DeckManager: draw_cards called, count = %d, hand size = %d, draw pile = %d" % [count, hand.size(), draw_pile.size()])
	var drawn = []
	
	for i in range(count):
		if hand.size() >= max_hand_size:
			hand_full.emit()
			break
		
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			_reshuffle_discard()
		
		if not draw_pile.is_empty():
			var card = draw_pile.pop_front()
			card.change_state(CardInstance.State.IN_HAND)
			hand.append(card)
			drawn.append(card)
			card_drawn.emit(card)
	
	hand_updated.emit(hand)
	emit_piles_updated()
	print("DeckManager: Drew %d cards, hand now has %d cards" % [drawn.size(), hand.size()])
	return drawn


func _reshuffle_discard():
	if discard_pile.is_empty():
		return
	
	draw_pile.append_array(discard_pile)
	discard_pile.clear()
	
	shuffle_draw_pile()
	shuffle_occurred.emit()


func draw_initial_hand():
	draw_cards(cards_drawn_per_turn)


func play_card(card: CardInstance) -> bool:
	if not hand.has(card):
		push_warning("DeckManager: Card not in hand: %s" % card.get_name())
		return false
	
	hand.erase(card)
	
	if card.will_exhaust():
		card.change_state(CardInstance.State.EXHAUSTED)
		exhaust_pile.append(card)
		card_exhausted.emit(card)
	else:
		card.change_state(CardInstance.State.DISCARDED)
		discard_pile.append(card)
		card_discarded.emit(card)
	
	card_played.emit(card)
	hand_updated.emit(hand)
	emit_piles_updated()
	return true


func discard_from_hand(card: CardInstance) -> bool:
	if not hand.has(card):
		return false
	
	hand.erase(card)
	card.change_state(CardInstance.State.DISCARDED)
	discard_pile.append(card)
	card_discarded.emit(card)
	hand_updated.emit(hand)
	emit_piles_updated()
	return true


func discard_hand():
	while not hand.is_empty():
		var card = hand.pop_front()
		card.change_state(CardInstance.State.DISCARDED)
		discard_pile.append(card)
		card_discarded.emit(card)
	
	hand_updated.emit(hand)
	emit_piles_updated()


func exhaust_card(card: CardInstance) -> bool:
	var found = false
	
	if hand.has(card):
		hand.erase(card)
		found = true
	elif discard_pile.has(card):
		discard_pile.erase(card)
		found = true
	
	if not found:
		return false
	
	card.change_state(CardInstance.State.EXHAUSTED)
	exhaust_pile.append(card)
	card_exhausted.emit(card)
	hand_updated.emit(hand)
	emit_piles_updated()
	return true


func add_to_draw_pile(card: CardInstance, shuffle: bool = true):
	card.change_state(CardInstance.State.IN_DECK)
	draw_pile.append(card)
	if shuffle:
		shuffle_draw_pile()
	emit_piles_updated()


func add_to_hand(card: CardInstance) -> bool:
	if hand.size() >= max_hand_size:
		hand_full.emit()
		return false
	
	card.change_state(CardInstance.State.IN_HAND)
	hand.append(card)
	card_drawn.emit(card)
	hand_updated.emit(hand)
	emit_piles_updated()
	return true


func remove_card(card: CardInstance) -> bool:
	if draw_pile.has(card):
		draw_pile.erase(card)
		emit_piles_updated()
		return true
	elif discard_pile.has(card):
		discard_pile.erase(card)
		emit_piles_updated()
		return true
	
	return false


func get_draw_count() -> int:
	return draw_pile.size()

func get_hand_count() -> int:
	return hand.size()

func get_discard_count() -> int:
	return discard_pile.size()

func get_exhaust_count() -> int:
	return exhaust_pile.size()


func get_hand() -> Array:
	return hand.duplicate()


func can_play_card(card: CardInstance) -> bool:
	return hand.has(card)


func emit_piles_updated():
	piles_updated.emit(draw_pile.size(), discard_pile.size(), exhaust_pile.size())


func debug_print_state():
	print("Deck State:")
	print("  Draw: %d | Hand: %d | Discard: %d | Exhaust: %d" % [
		get_draw_count(), get_hand_count(), get_discard_count(), get_exhaust_count()
	])
	print("  Hand: ", hand.map(func(c): return c.get_name()))


func start_turn() -> void:
	# Reset any per-turn card modifications
	for card in hand:
		card.reset_modifications()

func end_turn() -> void:
	# Discard remaining hand
	while hand.size() > 0:
		var card = hand[0]
		hand.erase(card)
		if card.will_exhaust():
			card.change_state(CardInstance.State.EXHAUSTED)
			exhaust_pile.append(card)
		else:
			card.change_state(CardInstance.State.DISCARDED)
			discard_pile.append(card)
	
	hand_updated.emit(hand)
	emit_piles_updated()

func cleanup() -> void:
	print("DeckManager: cleanup called")
	clear_all_piles()
