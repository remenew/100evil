class_name Player
extends CombatEntity

## Player combat entity
## Extends base combat entity with player-specific stats and abilities

@export var max_qi: int = 3
@export var current_qi: int = 3

var level: int = 1
var experience: int = 0
var cards_played_this_turn: int = 0
var damage_dealt_this_combat: int = 0

signal qi_changed(current: int, maximum: int)
signal card_played(card: CardInstance)
signal leveled_up(new_level: int)

func _ready():
	super._ready()
	entity_name = "Player"
	max_health = 50
	current_health = max_health
	max_qi = 3
	current_qi = max_qi

func start_turn():
	super.start_turn()
	cards_played_this_turn = 0
	restore_qi()

func end_turn():
	super.end_turn()

func spend_qi(amount: int) -> bool:
	if current_qi >= amount:
		current_qi -= amount
		qi_changed.emit(current_qi, max_qi)
		return true
	return false

func restore_qi():
	current_qi = max_qi
	qi_changed.emit(current_qi, max_qi)

func has_enough_qi(amount: int) -> bool:
	return current_qi >= amount

func get_qi_ratio() -> float:
	if max_qi <= 0:
		return 0.0
	return float(current_qi) / float(max_qi)

func play_card(card: CardInstance) -> bool:
	if not card or not has_enough_qi(card.get_effective_qi_cost()):
		return false
	
	if spend_qi(card.get_effective_qi_cost()):
		cards_played_this_turn += 1
		card_played.emit(card)
		return true
	
	return false

func add_experience(amount: int):
	experience += amount
	check_level_up()

func check_level_up():
	var required_exp = get_required_experience()
	while experience >= required_exp:
		experience -= required_exp
		level += 1
		leveled_up.emit(level)
		print("Level up! Now level " + str(level))
		required_exp = get_required_experience()

func get_required_experience() -> int:
	return level * 100

func increase_max_qi(amount: int):
	max_qi += amount
	qi_changed.emit(current_qi, max_qi)

func increase_max_health(amount: int):
	max_health += amount
	health_changed.emit(current_health, max_health)
