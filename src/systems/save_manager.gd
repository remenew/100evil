class_name SaveManager
extends Node

## Save Manager - Handles game save/load functionality

const SAVE_FILE_PATH: String = "user://save_game.json"

# Current save data
var unlocked_cards = []
var total_gold_earned: int = 0
var victories: int = 0
var defeats: int = 0

signal data_saved
signal data_loaded

func _ready():
	load_game()

## Save game data to file
func save_game() -> void:
	var save_data = {
		"unlocked_cards": unlocked_cards,
		"total_gold_earned": total_gold_earned,
		"victories": victories,
		"defeats": defeats,
		"version": "1.0"
	}
	
	var json_string = JSON.stringify(save_data)
	var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	
	if file:
		file.store_string(json_string)
		file.close()
		data_saved.emit()
		print("Game saved successfully")
	else:
		push_error("Failed to save game")

## Load game data from file
func load_game() -> void:
	if not FileAccess.file_exists(SAVE_FILE_PATH):
		print("No save file found, creating new save")
		_initialize_default_data()
		return
	
	var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	if not file:
		push_error("Failed to open save file")
		_initialize_default_data()
		return
	
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(json_string)
	
	if error != OK:
		push_error("Failed to parse save file: " + json.get_error_message())
		_initialize_default_data()
		return
	
	var save_data = json.get_data()
	
	# Load data with defaults
	var loaded_cards = save_data.get("unlocked_cards", [])
	unlocked_cards.clear()
	for card_id in loaded_cards:
		unlocked_cards.append(str(card_id))
	total_gold_earned = save_data.get("total_gold_earned", 0)
	victories = save_data.get("victories", 0)
	defeats = save_data.get("defeats", 0)
	
	data_loaded.emit()
	print("Game loaded successfully")

## Initialize default data for new game
func _initialize_default_data() -> void:
	unlocked_cards.clear()
	total_gold_earned = 0
	victories = 0
	defeats = 0
	
	# Unlock starting cards
	var starting_deck = CardDatabase.get_starting_deck()
	for card in starting_deck:
		unlock_card(card.card_id)

## Check if a card is unlocked
func is_card_unlocked(card_id: String) -> bool:
	return card_id in unlocked_cards

## Unlock a card
func unlock_card(card_id: String) -> void:
	if card_id not in unlocked_cards:
		unlocked_cards.append(card_id)
		print("Unlocked card: " + card_id)

## Record a victory
func record_victory() -> void:
	victories += 1
	save_game()

## Record a defeat
func record_defeat() -> void:
	defeats += 1
	save_game()

## Get unlocked card data
func get_unlocked_cards():
	var cards = []
	for card_id in unlocked_cards:
		var card = CardDatabase.get_card(card_id)
		if card:
			cards.append(card)
	return cards

## Delete save file
func delete_save() -> void:
	if FileAccess.file_exists(SAVE_FILE_PATH):
		DirAccess.remove_absolute(SAVE_FILE_PATH)
		print("Save file deleted")
	_initialize_default_data()

## Get stats
func get_stats() -> Dictionary:
	return {
		"unlocked_cards_count": unlocked_cards.size(),
		"total_gold_earned": total_gold_earned,
		"victories": victories,
		"defeats": defeats,
		"win_rate": float(victories) / float(victories + defeats) if (victories + defeats) > 0 else 0.0
	}
