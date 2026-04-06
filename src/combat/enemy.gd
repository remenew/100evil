class_name Enemy
extends CombatEntity

## Enemy combat entity
## Extends base combat entity with enemy-specific AI and abilities

enum EnemyType { NORMAL, ELITE, BOSS }

@export var enemy_type: EnemyType = EnemyType.NORMAL
@export var reward_experience: int = 10
@export var reward_gold: int = 5

var ai_behavior: String = "basic"
var next_move: Dictionary = {}
var move_history = []

signal move_selected(move: Dictionary)
signal intent_shown(intent: String)

func _ready():
	super._ready()
	setup_enemy_stats()
	select_next_move()

func setup_enemy_stats():
	match enemy_type:
		EnemyType.NORMAL:
			max_health = 30 + randi() % 20
			base_attack = 5 + randi() % 3
			reward_experience = 10
			reward_gold = 5
			entity_name = "basic"
		EnemyType.ELITE:
			max_health = 60 + randi() % 40
			base_attack = 8 + randi() % 5
			reward_experience = 25
			reward_gold = 15
			entity_name = "Elite"
		EnemyType.BOSS:
			max_health = 150 + randi() % 100
			base_attack = 15 + randi() % 10
			reward_experience = 100
			reward_gold = 50
			entity_name = "Boss"
	
	current_health = max_health

func select_next_move():
	match ai_behavior:
		"basic":
			select_basic_move()
		"aggressive":
			select_aggressive_move()
		"defensive":
			select_defensive_move()
		_:
			select_basic_move()
	
	move_selected.emit(next_move)
	intent_shown.emit(get_intent_description())

func select_basic_move():
	var roll = randf()
	
	if roll < 0.7:
		next_move = {
			"type": "attack",
			"damage": get_attack_damage(),
			"description": "Attack for " + str(get_attack_damage()) + " damage"
		}
	else:
		next_move = {
			"type": "defend",
			"block": 5,
			"description": "Gain 5 block"
		}

func select_aggressive_move():
	next_move = {
		"type": "attack",
		"damage": int(get_attack_damage() * 1.5),
		"description": "Strong attack for " + str(int(get_attack_damage() * 1.5)) + " damage"
	}

func select_defensive_move():
	var roll = randf()
	
	if roll < 0.5:
		next_move = {
			"type": "defend",
			"block": 8,
			"description": "Gain 8 block"
		}
	else:
		next_move = {
			"type": "attack",
			"damage": int(get_attack_damage() * 0.7),
			"description": "Weak attack for " + str(int(get_attack_damage() * 0.7)) + " damage"
		}

func decide_move(target: CombatEntity) -> Dictionary:
	"""Decide the next move for this enemy. Called by Combat Manager."""
	if next_move.is_empty():
		select_next_move()
	return next_move

func get_next_move_preview() -> Dictionary:
	"""Get preview of next move for UI display."""
	if next_move.is_empty():
		select_next_move()
	return next_move

func execute_move(target: CombatEntity) -> Dictionary:
	var result = {
		"move_type": next_move.get("type", "none"),
		"damage_dealt": 0,
		"effects": [],
		"move_name": next_move.get("description", "Unknown")
	}
	
	match next_move.get("type", ""):
		"attack":
			var damage = next_move.get("damage", 0)
			var actual_damage = target.take_damage(damage, self)
			result.damage_dealt = actual_damage
			result.effects.append("dealt " + str(actual_damage) + " damage")
		
		"defend":
			var block = next_move.get("block", 0)
			add_shield(block)
			result.effects.append("gained " + str(block) + " shield")
	
	move_history.append(next_move)
	select_next_move()
	
	return result

func get_intent_description() -> String:
	return next_move.get("description", "Unknown")

func start_turn():
	super.start_turn()

func end_turn():
	super.end_turn()
