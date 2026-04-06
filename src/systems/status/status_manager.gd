class_name StatusManager
extends RefCounted

## Status Manager - Manages all status effects on an entity

var _statuses = []
var _owner: CombatEntity = null

signal status_added(status: StatusEffect)
signal status_removed(status: StatusEffect)
signal status_updated(status: StatusEffect)
signal status_expired(status: StatusEffect)

func _init(owner: CombatEntity):
	_owner = owner

# ========== Status Management ==========

## Apply a status effect to the entity
func apply_status(status: StatusEffect, source: CombatEntity = null) -> void:
	if status == null or _owner == null:
		return
	
	status.source_entity = source
	
	# Check if this status type already exists (and is stackable)
	var existing = _find_status_by_type(status.status_type)
	if existing != null and existing.stackable:
		# Add stacks instead of new instance
		existing.add_stacks(status.stacks)
		existing.duration = max(existing.duration, status.duration)
		status_updated.emit(existing)
	else:
		# Add new status
		_statuses.append(status)
		status.on_apply(_owner)
		status_added.emit(status)

## Apply a status by type (convenience method)
func apply_status_by_type(type: StatusEffect.StatusType, duration: int = 1, value: int = 0, source: CombatEntity = null) -> void:
	var status = StatusEffect.new(type, duration, value)
	apply_status(status, source)

## Remove a specific status
func remove_status(status: StatusEffect) -> void:
	if status == null or _owner == null:
		return
	
	if _statuses.has(status):
		status.on_remove(_owner)
		_statuses.erase(status)
		status_removed.emit(status)

## Remove all statuses of a specific type
func remove_status_by_type(type: StatusEffect.StatusType) -> void:
	var to_remove = _find_all_statuses_by_type(type)
	for status in to_remove:
		remove_status(status)

## Remove all expired statuses
func remove_expired() -> void:
	var expired = _statuses.filter(func(s): return s.is_expired())
	for status in expired:
		status_expired.emit(status)
		remove_status(status)

## Clear all statuses (e.g., on death)
func clear_all() -> void:
	for status in _statuses.duplicate():
		remove_status(status)

# ========== Turn Processing ==========

## Process status effects at turn start
func process_turn_start() -> void:
	if _owner == null:
		return
	
	for status in _statuses:
		status.on_turn_start(_owner)
	
	# Remove any statuses that expired during turn start
	remove_expired()

## Process status effects at turn end
func process_turn_end() -> void:
	if _owner == null:
		return
	
	for status in _statuses:
		status.on_turn_end(_owner)
	
	# Remove expired statuses
	remove_expired()

# ========== Damage Modification ==========

## Modify incoming damage based on statuses
func modify_incoming_damage(damage: int, source: CombatEntity) -> int:
	var final_damage = damage
	
	for status in _statuses:
		final_damage = status.on_take_damage(_owner, final_damage, source)
	
	return final_damage

## Modify outgoing damage based on statuses
func modify_outgoing_damage(damage: int) -> int:
	var final_damage = damage
	
	for status in _statuses:
		final_damage = status.on_deal_damage(_owner, final_damage)
	
	return final_damage

# ========== Queries ==========

## Get all active statuses
func get_all_statuses() -> Array:
	return _statuses.duplicate()

## Get all active status types
func get_active_status_types() -> Array:
	var types = []
	for status in _statuses:
		types.append(status.status_type)
	return types

## Check if entity has a specific status
func has_status(type: StatusEffect.StatusType) -> bool:
	return _find_status_by_type(type) != null

## Get a specific status
func get_status(type: StatusEffect.StatusType) -> StatusEffect:
	return _find_status_by_type(type)

## Get status stack count
func get_status_stacks(type: StatusEffect.StatusType) -> int:
	var status = _find_status_by_type(type)
	if status != null:
		return status.stacks
	return 0

## Check if entity is stunned
func is_stunned() -> bool:
	return has_status(StatusEffect.StatusType.STUN) or has_status(StatusEffect.StatusType.FREEZE)

## Check if entity has any defensive shields
func has_shield() -> bool:
	return has_status(StatusEffect.StatusType.SHIELD)

## Get total shield amount
func get_total_shield() -> int:
	var total = 0
	for status in _statuses:
		if status.status_type == StatusEffect.StatusType.SHIELD:
			total += status.value * status.stacks
	return total

## Get status count
func get_status_count() -> int:
	return _statuses.size()

## Check if has any statuses
func has_any_status() -> bool:
	return _statuses.size() > 0

# ========== Private Helpers ==========

func _find_status_by_type(type: StatusEffect.StatusType) -> StatusEffect:
	for status in _statuses:
		if status.status_type == type:
			return status
	return null

func _find_all_statuses_by_type(type: StatusEffect.StatusType) -> Array:
	return _statuses.filter(func(s): return s.status_type == type)

# ========== Serialization ==========

func to_dict() -> Dictionary:
	var data = {
		"statuses": []
	}
	
	for status in _statuses:
		data.statuses.append({
			"type": status.status_type,
			"duration": status.duration,
			"value": status.value,
			"stacks": status.stacks
		})
	
	return data

func from_dict(data: Dictionary) -> void:
	clear_all()
	
	if data.has("statuses"):
		for status_data in data.statuses:
			var status = StatusEffect.new(
				status_data.type,
				status_data.duration,
				status_data.value
			)
			status.stacks = status_data.stacks
			apply_status(status)
