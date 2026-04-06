class_name ShopUI
extends Control

## Shop UI - Allows player to buy cards

var map_manager: MapManager = null
var player_deck = []
var player_gold: int = 100

# Shop items
var shop_cards = []
const CARDS_IN_SHOP: int = 3
const CARD_COST_BASE: int = 50

# UI Elements
var card_container: HBoxContainer
var gold_label: Label
var leave_button: Button

signal card_purchased(card: CardData)
signal shop_left

func _ready():
	setup_ui()

func setup_ui():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Title
	var title = Label.new()
	title.text = "商人"
	title.position = Vector2(540, 40)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	add_child(title)
	
	# Subtitle
	var subtitle = Label.new()
	subtitle.text = "购买卡牌强化你的卡组"
	subtitle.position = Vector2(440, 90)
	subtitle.size = Vector2(400, 30)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	add_child(subtitle)
	
	# Gold display
	var gold_panel = Panel.new()
	gold_panel.position = Vector2(1000, 30)
	gold_panel.size = Vector2(200, 60)
	add_child(gold_panel)
	
	var gold_icon = Label.new()
	gold_icon.text = "💰"
	gold_icon.position = Vector2(1010, 35)
	gold_icon.add_theme_font_size_override("font_size", 24)
	add_child(gold_icon)
	
	gold_label = Label.new()
	gold_label.name = "GoldLabel"
	gold_label.text = "100"
	gold_label.position = Vector2(1040, 40)
	gold_label.size = Vector2(150, 30)
	gold_label.add_theme_font_size_override("font_size", 24)
	gold_label.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	add_child(gold_label)
	
	# Card container
	card_container = HBoxContainer.new()
	card_container.name = "CardContainer"
	card_container.position = Vector2(200, 250)
	card_container.size = Vector2(880, 300)
	card_container.add_theme_constant_override("separation", 40)
	add_child(card_container)
	
	# Leave button
	leave_button = Button.new()
	leave_button.name = "LeaveButton"
	leave_button.text = "离开商店"
	leave_button.position = Vector2(540, 600)
	leave_button.size = Vector2(200, 60)
	leave_button.add_theme_font_size_override("font_size", 20)
	leave_button.pressed.connect(_on_leave_pressed)
	add_child(leave_button)

## Initialize shop with available cards
func init_shop(gold: int, current_deck: Array) -> void:
	player_gold = gold
	player_deck = current_deck
	_update_gold_display()
	_generate_shop_cards()
	_display_cards()

## Generate random cards for shop
func _generate_shop_cards() -> void:
	shop_cards.clear()
	
	var all_cards = CardDatabase.get_all_cards()
	var available = []
	
	# Filter cards not already in deck (optional - can remove to allow duplicates)
	for card in all_cards:
		if card.rarity in [CardData.Rarity.COMMON, CardData.Rarity.UNCOMMON, CardData.Rarity.RARE]:
			available.append(card)
	
	if available.size() == 0:
		return
	
	# Shuffle and pick
	available.shuffle()
	for i in range(min(CARDS_IN_SHOP, available.size())):
		shop_cards.append(available[i])

## Display shop cards
func _display_cards() -> void:
	# Clear existing
	for child in card_container.get_children():
		child.queue_free()
	
	for card in shop_cards:
		var card_button = _create_card_button(card)
		card_container.add_child(card_button)

## Create a card button
func _create_card_button(card: CardData) -> Button:
	var btn = Button.new()
	
	var cost = _calculate_card_cost(card)
	var can_afford = player_gold >= cost
	
	btn.text = "%s\n[%s]\n%d Gold" % [card.card_name, card.get_element_name(), cost]
	btn.custom_minimum_size = Vector2(200, 250)
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	# Color based on element
	btn.modulate = card.get_element_color()
	
	# Disable if can't afford
	if not can_afford:
		btn.disabled = true
		btn.modulate = Color(0.5, 0.5, 0.5)
	
	btn.pressed.connect(func(): _on_card_pressed(card, cost))
	
	return btn

## Calculate card cost based on rarity
func _calculate_card_cost(card: CardData) -> int:
	match card.rarity:
		CardData.Rarity.COMMON:
			return CARD_COST_BASE
		CardData.Rarity.UNCOMMON:
			return int(CARD_COST_BASE * 1.5)
		CardData.Rarity.RARE:
			return CARD_COST_BASE * 2
		CardData.Rarity.LEGENDARY:
			return CARD_COST_BASE * 3
		_:
			return CARD_COST_BASE

## Handle card purchase
func _on_card_pressed(card: CardData, cost: int) -> void:
	if player_gold < cost:
		return
	
	player_gold -= cost
	player_deck.append(card)
	
	_update_gold_display()
	card_purchased.emit(card)
	
	# Remove from shop and refresh
	shop_cards.erase(card)
	_display_cards()

## Update gold display
func _update_gold_display() -> void:
	gold_label.text = str(player_gold)

## Handle leave button
func _on_leave_pressed() -> void:
	shop_left.emit()

## Show shop
func show_shop() -> void:
	visible = true

## Hide shop
func hide_shop() -> void:
	visible = false
