class_name CardInstance
extends RefCounted

## Card Instance - Runtime representation of a card

var data: CardData = null

enum State {
	IN_DECK,
	IN_HAND,
	DISCARDED,
	EXHAUSTED,
	PLAYED
}
var current_state: State = State.IN_DECK

var instance_id: int = 0
var temp_qi_cost_modifier: int = 0
var temp_value_modifier: int = 0
var was_modified_this_turn: bool = false


func _init(card_data: CardData, id: int = 0):
	data = card_data
	instance_id = id if id > 0 else randi()
	current_state = State.IN_DECK


func get_effective_qi_cost() -> int:
	return max(0, data.qi_cost + temp_qi_cost_modifier)


func get_effective_value() -> int:
	return max(0, data.base_value + temp_value_modifier)


func modify_qi_cost(amount: int):
	temp_qi_cost_modifier += amount
	was_modified_this_turn = true


func modify_value(amount: int):
	temp_value_modifier += amount
	was_modified_this_turn = true


func reset_modifications():
	temp_qi_cost_modifier = 0
	temp_value_modifier = 0
	was_modified_this_turn = false


func change_state(new_state: State):
	current_state = new_state


func can_play() -> bool:
	return data != null and current_state == State.IN_HAND


func will_exhaust() -> bool:
	return data.is_exhaustible if data else false


func get_element() -> Element.Type:
	return data.element if data else Element.Type.NONE


func get_element_color() -> Color:
	if data:
		return data.get_element_color()
	return Color.GRAY


func get_name() -> String:
	return data.card_name if data else "Unknown"


func get_description() -> String:
	return data.description if data else ""


static func compare_by_qi_cost(a: CardInstance, b: CardInstance) -> int:
	if a.get_effective_qi_cost() < b.get_effective_qi_cost():
		return -1
	elif a.get_effective_qi_cost() > b.get_effective_qi_cost():
		return 1
	return 0


static func compare_by_element(a: CardInstance, b: CardInstance) -> int:
	if a.get_element() < b.get_element():
		return -1
	elif a.get_element() > b.get_element():
		return 1
	return 0


func _to_string() -> String:
	var state_names = ["DECK", "HAND", "DISCARD", "EXHAUST", "PLAYED"]
	return "CardInstance[%d: %s state:%s cost:%d/%d]" % [
		instance_id,
		get_name(),
		state_names[current_state],
		get_effective_qi_cost(),
		data.qi_cost if data else 0
	]
