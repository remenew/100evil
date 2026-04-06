class_name ElementComboManager
extends Node

## Element Combo Manager - Tracks and evaluates element combo chains
## Implements the Five Elements generating cycle for damage bonuses

enum ComboState { NONE, ACTIVE, BROKEN }

var combo_chain = []
var current_multiplier: float = 1.0
var bonus_per_combo: float = 0.5
var max_chain_length: int = 5

signal combo_started(first_element: Element.Type)
signal combo_extended(element: Element.Type, new_multiplier: float)
signal combo_broken(reason: String)
signal combo_reset()
signal multiplier_changed(new_multiplier: float)

func _ready():
	reset_combo()

func reset_combo():
	combo_chain.clear()
	current_multiplier = 1.0
	combo_reset.emit()
	multiplier_changed.emit(current_multiplier)

func add_element(element: Element.Type) -> Dictionary:
	var result = {
		"success": false,
		"is_combo": false,
		"multiplier": current_multiplier,
		"message": ""
	}
	
	if combo_chain.size() == 0:
		# First element in chain
		combo_chain.append(element)
		result.success = true
		result.message = "Combo started with " + Element.get_element_name(element)
		combo_started.emit(element)
	else:
		var last_element = combo_chain[combo_chain.size() - 1]
		var relationship = Element.get_relationship(last_element, element)
		
		match relationship:
			Element.Relationship.GENERATING:
				# Successful combo!
				combo_chain.append(element)
				current_multiplier += bonus_per_combo
				result.success = true
				result.is_combo = true
				result.multiplier = current_multiplier
				result.message = "Generating combo! +" + str(int(bonus_per_combo * 100)) + "% damage"
				combo_extended.emit(element, current_multiplier)
				multiplier_changed.emit(current_multiplier)
			
			Element.Relationship.GENERATED_BY:
				# Successful combo!
				combo_chain.append(element)
				current_multiplier += bonus_per_combo
				result.success = true
				result.is_combo = true
				result.multiplier = current_multiplier
				result.message = "Generating combo! +" + str(int(bonus_per_combo * 100)) + "% damage"
				combo_extended.emit(element, current_multiplier)
				multiplier_changed.emit(current_multiplier)
			
			_:
				if last_element == element:
					# Same element - break combo
					result.success = true
					result.message = "Same element - combo reset"
					combo_broken.emit("same_element")
					reset_combo()
					combo_chain.append(element)
					combo_started.emit(element)
				else:
					# Different element but not generating - continue chain
					combo_chain.append(element)
					result.success = true
					result.message = "Chain continued (no bonus)"
	
	# Limit chain length
	if combo_chain.size() > max_chain_length:
		combo_chain.pop_front()
	
	return result

func get_chain_description() -> String:
	if combo_chain.size() == 0:
		return "No combo"
	
	var desc = ""
	for i in range(combo_chain.size()):
		if i > 0:
			desc += " -> "
		desc += Element.get_element_name(combo_chain[i])
	
	return desc

func get_chain_length() -> int:
	return combo_chain.size()

func is_combo_active() -> bool:
	return combo_chain.size() > 1 and current_multiplier > 1.0

func calculate_damage(base_damage: int) -> int:
	return int(base_damage * current_multiplier)

func start_turn():
	reset_combo()

func end_turn():
	reset_combo()
