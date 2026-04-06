class_name RewardUI
extends Control

## Reward UI - Allows player to choose a reward card after combat victory

var reward_cards = []  # Array of CardData
var selected_card: CardData = null

# UI Elements
var card_container: HBoxContainer
var title_label: Label
var confirm_button: Button
var skip_button: Button

signal card_selected(card: CardData)
signal reward_skipped

func _ready():
	setup_ui()

func setup_ui():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12, 0.95)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Title
	title_label = Label.new()
	title_label.text = "战斗胜利！\n选择一张卡牌加入你的牌组"
	title_label.position = Vector2(540, 80)
	title_label.add_theme_font_size_override("font_size", 28)
	title_label.add_theme_color_override("font_color", Color(1, 0.9, 0.3))  # Gold
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title_label)
	
	# Card container
	card_container = HBoxContainer.new()
	card_container.name = "CardContainer"
	card_container.position = Vector2(290, 200)
	card_container.size = Vector2(700, 300)
	card_container.add_theme_constant_override("separation", 30)
	add_child(card_container)
	
	# Confirm button (initially hidden)
	confirm_button = Button.new()
	confirm_button.name = "ConfirmButton"
	confirm_button.text = "确认选择"
	confirm_button.position = Vector2(540, 550)
	confirm_button.size = Vector2(200, 60)
	confirm_button.add_theme_font_size_override("font_size", 20)
	confirm_button.visible = false
	confirm_button.pressed.connect(_on_confirm_pressed)
	
	# Style the button
	var button_style = StyleBoxFlat.new()
	button_style.bg_color = Color(0.2, 0.6, 0.3)  # Green
	button_style.set_corner_radius_all(10)
	confirm_button.add_theme_stylebox_override("normal", button_style)
	add_child(confirm_button)
	
	# Skip button
	skip_button = Button.new()
	skip_button.name = "SkipButton"
	skip_button.text = "跳过奖励"
	skip_button.position = Vector2(800, 550)
	skip_button.size = Vector2(150, 50)
	skip_button.add_theme_font_size_override("font_size", 16)
	skip_button.pressed.connect(_on_skip_pressed)
	
	var skip_style = StyleBoxFlat.new()
	skip_style.bg_color = Color(0.4, 0.4, 0.4)  # Gray
	skip_style.set_corner_radius_all(8)
	skip_button.add_theme_stylebox_override("normal", skip_style)
	add_child(skip_button)

## Set the available reward cards
func set_reward_cards(cards: Array) -> void:
	reward_cards = cards
	_display_cards()

## Display the reward cards
func _display_cards() -> void:
	# Clear existing
	for child in card_container.get_children():
		child.queue_free()
	
	selected_card = null
	confirm_button.visible = false
	
	# Create card displays
	for i in range(reward_cards.size()):
		var card = reward_cards[i]
		var card_button = _create_card_button(card, i)
		card_container.add_child(card_button)

## Create a button for a reward card
func _create_card_button(card: CardData, index: int) -> Button:
	var btn = Button.new()
	btn.name = "RewardCard_" + str(index)
	btn.custom_minimum_size = Vector2(200, 280)
	btn.size = Vector2(200, 280)
	
	# Card content
	var card_name = card.card_name if card else "Unknown"
	var card_desc = _get_card_description(card)
	var element_name = Element.get_element_name(card.element) if card else "?"
	
	btn.text = "[%s]\n%s\n\n%s" % [element_name, card_name, card_desc]
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 14)
	
	# Color based on element
	if card:
		var color = card.get_element_color()
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_pressed_color", Color.WHITE)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		
		# Style
		var normal_style = StyleBoxFlat.new()
		normal_style.bg_color = Color(color.r * 0.3, color.g * 0.3, color.b * 0.3, 0.8)
		normal_style.set_border_width_all(2)
		normal_style.border_color = color
		normal_style.set_corner_radius_all(12)
		btn.add_theme_stylebox_override("normal", normal_style)
		
		var hover_style = StyleBoxFlat.new()
		hover_style.bg_color = Color(color.r * 0.5, color.g * 0.5, color.b * 0.5, 0.9)
		hover_style.set_border_width_all(3)
		hover_style.border_color = Color(1, 1, 0.8)
		hover_style.set_corner_radius_all(12)
		btn.add_theme_stylebox_override("hover", hover_style)
		
		var pressed_style = StyleBoxFlat.new()
		pressed_style.bg_color = Color(color.r * 0.7, color.g * 0.7, color.b * 0.7, 1.0)
		pressed_style.set_border_width_all(4)
		pressed_style.border_color = Color(1, 1, 1)
		pressed_style.set_corner_radius_all(12)
		btn.add_theme_stylebox_override("pressed", pressed_style)
	
	btn.pressed.connect(func(): _on_card_selected(card, btn))
	
	return btn

## Get card description
func _get_card_description(card: CardData) -> String:
	if not card:
		return ""
	
	var desc = ""
	for effect in card.effects:
		match effect.effect_type:
			CardEffect.EffectType.DAMAGE:
				desc += "伤害: %d\n" % effect.value
			CardEffect.EffectType.HEAL:
				desc += "治疗: %d\n" % effect.value
			CardEffect.EffectType.SHIELD:
				desc += "护盾: %d\n" % effect.value
			CardEffect.EffectType.DRAW:
				desc += "抽牌: %d\n" % effect.value
			_:
				desc += "特效\n"
	
	return desc.strip_edges()

## Handle card selection
func _on_card_selected(card: CardData, button: Button) -> void:
	print("RewardUI: Card selected: " + card.card_name)
	selected_card = card
	confirm_button.visible = true
	
	# Highlight selected card
	for child in card_container.get_children():
		if child is Button:
			child.modulate = Color(0.7, 0.7, 0.7)  # Dim unselected
	
	button.modulate = Color(1, 1, 1)  # Bright selected

## Handle confirm button
func _on_confirm_pressed() -> void:
	if selected_card:
		print("RewardUI: Confirming selection of " + selected_card.card_name)
		card_selected.emit(selected_card)
		hide_reward()

## Handle skip button
func _on_skip_pressed() -> void:
	print("RewardUI: Reward skipped")
	reward_skipped.emit()
	hide_reward()

## Show the reward UI
func show_reward() -> void:
	visible = true
	print("RewardUI: Showing reward screen")

## Hide the reward UI
func hide_reward() -> void:
	visible = false
	print("RewardUI: Hiding reward screen")
