class_name StatusEffect
extends RefCounted

## Status Effect Base Class
## Represents a status effect that can be applied to entities in combat

enum StatusType {
	# Damage over time
	POISON,         # 中毒 - take damage at end of turn
	BURN,           # 燃烧 - take damage at end of turn, can stack
	
	# Offensive buffs
	STRENGTH,       # 力量 - deal more damage
	WEAK,           # 虚弱 - deal less damage
	
	# Defensive buffs/debuffs
	SHIELD,         # 护盾 - absorb damage
	VULNERABLE,     # 易伤 - take more damage
	DEFENSE_UP,     # 防御提升 - take less damage
	
	# Control
	STUN,           # 眩晕 - skip next turn
	FREEZE,         # 冰冻 - cannot act until hit
	
	# Healing
	REGENERATION,   # 再生 - heal at end of turn
	
	# Special
	INVULNERABLE,   # 无敌 - take no damage
	BERSERK         # 狂暴 - deal more but take more
}

# Core properties
var status_type: StatusType
var name: String
var description: String
var icon_path: String

# Duration (-1 = permanent, 0 = instant, >0 = number of turns)
var duration: int = 1
var max_duration: int = 99

# Stackable properties
var stackable: bool = false
var max_stacks: int = 1
var stacks: int = 1

# Value (damage amount, percentage, etc.)
var value: int = 0

# Source tracking
var source_entity: CombatEntity = null

func _init(p_status_type: StatusType, p_duration: int = 1, p_value: int = 0):
	status_type = p_status_type
	duration = p_duration
	value = p_value
	stacks = 1
	_init_from_type()

## Initialize properties based on status type
func _init_from_type():
	match status_type:
		StatusType.POISON:
			name = "中毒"
			description = "回合结束时受到%d点伤害"
			stackable = true
			max_stacks = 99
		
		StatusType.BURN:
			name = "燃烧"
			description = "回合结束时受到%d点伤害"
			stackable = true
			max_stacks = 99
		
		StatusType.STRENGTH:
			name = "力量"
			description = "造成的伤害+%d"
			stackable = true
			max_stacks = 99
		
		StatusType.WEAK:
			name = "虚弱"
			description = "造成的伤害减少25%"
			stackable = false
			max_stacks = 1
		
		StatusType.SHIELD:
			name = "护盾"
			description = "吸收%d点伤害"
			stackable = true
			max_stacks = 999
		
		StatusType.VULNERABLE:
			name = "易伤"
			description = "受到的伤害增加50%"
			stackable = false
			max_stacks = 1
		
		StatusType.DEFENSE_UP:
			name = "防御提升"
			description = "受到的伤害减少25%"
			stackable = false
			max_stacks = 1
		
		StatusType.STUN:
			name = "眩晕"
			description = "跳过下一回合"
			stackable = false
			max_stacks = 1
		
		StatusType.FREEZE:
			name = "冰冻"
			description = "无法行动，受到伤害后解除"
			stackable = false
			max_stacks = 1
		
		StatusType.REGENERATION:
			name = "再生"
			description = "回合结束时恢复%d点生命"
			stackable = true
			max_stacks = 99
		
		StatusType.INVULNERABLE:
			name = "无敌"
			description = "免疫所有伤害"
			stackable = false
			max_stacks = 1
		
		StatusType.BERSERK:
			name = "狂暴"
			description = "造成的伤害+%d%，受到的伤害+%d%"
			stackable = true
			max_stacks = 3

## Called when this status is applied to an entity
func on_apply(entity: CombatEntity) -> void:
	# Override in subclasses for special apply logic
	pass

## Called when this status is removed from an entity
func on_remove(entity: CombatEntity) -> void:
	# Override in subclasses for special remove logic
	pass

## Called at the start of the entity's turn
func on_turn_start(entity: CombatEntity) -> void:
	match status_type:
		StatusType.STUN:
			# Stun is consumed at turn start
			if duration > 0:
				duration = 0

## Called at the end of the entity's turn
func on_turn_end(entity: CombatEntity) -> void:
	match status_type:
		StatusType.POISON:
			if entity and entity.is_alive:
				entity.take_damage(value * stacks)
			decrement_duration()
		
		StatusType.BURN:
			if entity and entity.is_alive:
				entity.take_damage(value * stacks)
			decrement_duration()
		
		StatusType.REGENERATION:
			if entity and entity.is_alive:
				entity.heal(value * stacks)
			decrement_duration()
		
		_:
			# Default: just decrement duration
			decrement_duration()

## Called when entity takes damage
func on_take_damage(entity: CombatEntity, damage: int, source: CombatEntity) -> int:
	match status_type:
		StatusType.SHIELD:
			# Shield absorbs damage
			var shield_amount = value * stacks
			var absorbed = min(damage, shield_amount)
			var remaining_damage = damage - absorbed
			
			# Remove shield stacks
			var stacks_to_remove = ceili(absorbed / float(value)) if value > 0 else stacks
			stacks = max(stacks - stacks_to_remove, 0)
			
			if stacks <= 0:
				duration = 0  # Remove status
			
			return remaining_damage
		
		StatusType.VULNERABLE:
			# Increase damage taken by 50%
			return int(damage * 1.5)
		
		StatusType.DEFENSE_UP:
			# Decrease damage taken by 25%
			return int(damage * 0.75)
		
		StatusType.INVULNERABLE:
			# No damage taken
			return 0
		
		StatusType.FREEZE:
			# Freeze breaks on damage
			duration = 0
			return damage
		
		_:
			return damage

## Called when entity deals damage
func on_deal_damage(entity: CombatEntity, damage: int) -> int:
	match status_type:
		StatusType.STRENGTH:
			# Add strength value to damage
			return damage + (value * stacks)
		
		StatusType.WEAK:
			# Reduce damage by 25%
			return int(damage * 0.75)
		
		StatusType.BERSERK:
			# Increase damage by percentage
			return int(damage * (1.0 + value / 100.0))
		
		_:
			return damage

## Decrement duration (called each turn end)
func decrement_duration() -> void:
	if duration > 0:
		duration -= 1

## Check if this status has expired
func is_expired() -> bool:
	return duration == 0

## Add stacks to this status (if stackable)
func add_stacks(amount: int) -> void:
	if stackable:
		stacks = min(stacks + amount, max_stacks)

## Get formatted description for UI
func get_formatted_description() -> String:
	var desc = description
	
	# Replace %d with actual value
	if "%d" in desc:
		desc = desc % (value * stacks)
	
	# Add duration info
	if duration > 0:
		desc += " (%d回合)" % duration
	elif duration == -1:
		desc += " (永久)"
	
	# Add stack info
	if stackable and stacks > 1:
		desc += " x%d" % stacks
	
	return desc

## Get status color for UI
func get_color() -> Color:
	match status_type:
		StatusType.POISON:
			return Color(0.2, 0.8, 0.2)  # Green
		StatusType.BURN:
			return Color(0.9, 0.3, 0.1)  # Orange/Red
		StatusType.STRENGTH:
			return Color(0.9, 0.2, 0.2)  # Red
		StatusType.WEAK:
			return Color(0.5, 0.5, 0.5)  # Gray
		StatusType.SHIELD:
			return Color(0.2, 0.6, 0.9)  # Blue
		StatusType.VULNERABLE:
			return Color(0.9, 0.5, 0.1)  # Orange
		StatusType.DEFENSE_UP:
			return Color(0.2, 0.7, 0.9)  # Light Blue
		StatusType.STUN:
			return Color(0.9, 0.9, 0.2)  # Yellow
		StatusType.FREEZE:
			return Color(0.6, 0.8, 0.9)  # Ice Blue
		StatusType.REGENERATION:
			return Color(0.2, 0.9, 0.4)  # Bright Green
		StatusType.INVULNERABLE:
			return Color(0.9, 0.9, 0.9)  # White/Gold
		StatusType.BERSERK:
			return Color(0.8, 0.1, 0.1)  # Dark Red
		_:
			return Color(0.7, 0.7, 0.7)

## Clone this status effect
func clone() -> StatusEffect:
	var cloned = StatusEffect.new(status_type, duration, value)
	cloned.stacks = stacks
	cloned.source_entity = source_entity
	return cloned
