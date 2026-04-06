class_name CombatEntity
extends Node

## Base class for combat entities (Player and Enemies)
## Handles health, status effects, and combat stats

@export var entity_name: String = "Entity"
@export var max_health: int = 50
@export var current_health: int = 50
@export var base_attack: int = 5
@export var base_defense: int = 0

var is_alive: bool = true
var status_manager: StatusManager = null

signal health_changed(current: int, maximum: int)
signal damage_taken(amount: int)
signal healed(amount: int)
signal died()
signal status_effect_applied(effect: String, duration: int)
signal status_effect_removed(effect: String)
signal shield_changed(amount: int)

func _ready():
	current_health = max_health
	is_alive = true
	status_manager = StatusManager.new(self)
	status_manager.status_added.connect(_on_status_added)
	status_manager.status_removed.connect(_on_status_removed)

## Take damage (with status modifications)
func take_damage(amount: int, source: CombatEntity = null) -> int:
	if not is_alive:
		return 0
	
	# Apply status modifications to incoming damage
	var actual_damage = amount
	if status_manager:
		actual_damage = status_manager.modify_incoming_damage(amount, source)
	
	actual_damage = max(actual_damage, 0)
	current_health -= actual_damage
	
	if actual_damage > 0:
		damage_taken.emit(actual_damage)
		health_changed.emit(current_health, max_health)
	
	if current_health <= 0:
		current_health = 0
		die()
	
	return actual_damage

## Heal entity
func heal(amount: int) -> int:
	if not is_alive:
		return 0
	
	var previous_health = current_health
	current_health = min(current_health + amount, max_health)
	var healed_amount = current_health - previous_health
	
	if healed_amount > 0:
		healed.emit(healed_amount)
		health_changed.emit(current_health, max_health)
	
	return healed_amount

## Add shield
func add_shield(amount: int) -> void:
	if status_manager:
		status_manager.apply_status_by_type(StatusEffect.StatusType.SHIELD, -1, amount)
		shield_changed.emit(get_shield())

## Get current shield amount
func get_shield() -> int:
	if status_manager:
		return status_manager.get_total_shield()
	return 0

## Get current health
func get_health() -> int:
	return current_health

## Get max health
func get_max_health() -> int:
	return max_health

func die():
	is_alive = false
	if status_manager:
		status_manager.clear_all()
	died.emit()
	print(entity_name + " has died")

func get_health_ratio() -> float:
	if max_health <= 0:
		return 0.0
	return float(current_health) / float(max_health)

# ========== Status Effect Methods (Legacy Interface) ==========

func apply_status_effect(effect_name: String, duration: int, potency: int = 0):
	if not status_manager:
		return
	
	var status_type = _string_to_status_type(effect_name)
	status_manager.apply_status_by_type(status_type, duration, potency, self)

func remove_status_effect(effect_name: String):
	if not status_manager:
		return
	
	var status_type = _string_to_status_type(effect_name)
	status_manager.remove_status_by_type(status_type)

func has_status_effect(effect_name: String) -> bool:
	if not status_manager:
		return false
	
	var status_type = _string_to_status_type(effect_name)
	return status_manager.has_status(status_type)

func apply_status(status_type: StatusEffect.StatusType, duration: int = 1, value: int = 0) -> void:
	if status_manager:
		status_manager.apply_status_by_type(status_type, duration, value, self)

func remove_status(status_type: StatusEffect.StatusType) -> void:
	if status_manager:
		status_manager.remove_status_by_type(status_type)

func has_status(status_type: StatusEffect.StatusType) -> bool:
	if status_manager:
		return status_manager.has_status(status_type)
	return false

func get_status_manager() -> StatusManager:
	return status_manager

# ========== Turn Management ==========

func start_turn():
	if status_manager:
		status_manager.process_turn_start()

func end_turn():
	if status_manager:
		status_manager.process_turn_end()

## Check if entity can act (not stunned/frozen)
func can_act() -> bool:
	if not is_alive:
		return false
	if status_manager:
		return not status_manager.is_stunned()
	return true

func is_stunned() -> bool:
	if status_manager:
		return status_manager.is_stunned()
	return false

# ========== Damage Calculation ==========

func get_attack_damage() -> int:
	var damage = base_attack
	if status_manager:
		damage = status_manager.modify_outgoing_damage(damage)
	return damage

func get_defense() -> int:
	return base_defense

# ========== Private Methods ==========

func _on_status_added(status: StatusEffect) -> void:
	status_effect_applied.emit(status.name, status.duration)

func _on_status_removed(status: StatusEffect) -> void:
	status_effect_removed.emit(status.name)

func _string_to_status_type(effect_name: String) -> StatusEffect.StatusType:
	match effect_name.to_lower():
		"poison", "中毒": return StatusEffect.StatusType.POISON
		"burn", "燃烧": return StatusEffect.StatusType.BURN
		"strength", "力量": return StatusEffect.StatusType.STRENGTH
		"weak", "虚弱": return StatusEffect.StatusType.WEAK
		"shield", "护盾": return StatusEffect.StatusType.SHIELD
		"vulnerable", "易伤": return StatusEffect.StatusType.VULNERABLE
		"defense_up", "防御提升": return StatusEffect.StatusType.DEFENSE_UP
		"stun", "眩晕": return StatusEffect.StatusType.STUN
		"freeze", "冰冻": return StatusEffect.StatusType.FREEZE
		"regen", "regeneration", "再生": return StatusEffect.StatusType.REGENERATION
		"invulnerable", "无敌": return StatusEffect.StatusType.INVULNERABLE
		_: return StatusEffect.StatusType.POISON
