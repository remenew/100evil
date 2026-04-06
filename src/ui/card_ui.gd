class_name CardUI
extends Control

## Card UI - Visual representation of a single card

var card_instance: CardInstance

var is_hovered: bool = false
var is_selected: bool = false
var is_playable: bool = false

signal card_clicked(card_ui: Control)
signal card_hovered(card_ui: Control)
signal card_exited(card_ui: Control)

var card_button: Button
var name_label: Label
var cost_label: Label
var damage_label: Label
var element_icon: ColorRect

func _ready():
	setup_ui()
	update_display()

func setup_ui():
	custom_minimum_size = Vector2(140, 200)
	size = Vector2(140, 200)
	
	# Background panel with border
	var bg = Panel.new()
	bg.name = "Background"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.18, 0.2, 0.25)  # Card background
	bg_style.set_border_width_all(2)
	bg_style.border_color = Color(0.5, 0.55, 0.65)  # Light border
	bg_style.set_corner_radius_all(8)
	bg.add_theme_stylebox_override("panel", bg_style)
	add_child(bg)
	
	# Element color indicator (border circle)
	var element_container = Panel.new()
	element_container.name = "ElementContainer"
	element_container.position = Vector2(8, 8)
	element_container.size = Vector2(34, 34)
	var element_style = StyleBoxFlat.new()
	element_style.set_corner_radius_all(17)  # Circle
	element_container.add_theme_stylebox_override("panel", element_style)
	add_child(element_container)
	
	element_icon = ColorRect.new()
	element_icon.name = "ElementIcon"
	element_icon.position = Vector2(12, 12)
	element_icon.size = Vector2(26, 26)
	add_child(element_icon)
	
	# Cost label with background
	var cost_bg = Panel.new()
	cost_bg.name = "CostBg"
	cost_bg.position = Vector2(105, 8)
	cost_bg.size = Vector2(28, 28)
	var cost_style = StyleBoxFlat.new()
	cost_style.bg_color = Color(0.1, 0.12, 0.15)
	cost_style.set_border_width_all(2)
	cost_style.border_color = Color(0.7, 0.7, 0.7)
	cost_style.set_corner_radius_all(14)
	cost_bg.add_theme_stylebox_override("panel", cost_style)
	add_child(cost_bg)
	
	cost_label = Label.new()
	cost_label.name = "CostLabel"
	cost_label.position = Vector2(105, 8)
	cost_label.size = Vector2(28, 28)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_label.add_theme_font_size_override("font_size", 18)
	cost_label.add_theme_color_override("font_color", Color(1, 0.9, 0.4))  # Gold color for Qi cost
	add_child(cost_label)
	
	# Card name with better contrast
	name_label = Label.new()
	name_label.name = "NameLabel"
	name_label.position = Vector2(10, 50)
	name_label.size = Vector2(120, 40)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	add_child(name_label)
	
	# Damage/effect label
	damage_label = Label.new()
	damage_label.name = "DamageLabel"
	damage_label.position = Vector2(10, 160)
	damage_label.size = Vector2(120, 30)
	damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_label.add_theme_font_size_override("font_size", 14)
	damage_label.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	add_child(damage_label)
	
	# Click area
	card_button = Button.new()
	card_button.name = "CardButton"
	card_button.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_button.flat = true
	card_button.pressed.connect(_on_card_clicked)
	card_button.mouse_entered.connect(_on_card_hovered)
	card_button.mouse_exited.connect(_on_card_exited)
	add_child(card_button)

func set_card(card: CardInstance):
	card_instance = card
	update_display()

func update_display():
	if not card_instance or not card_instance.data:
		visible = false
		return
	
	visible = true
	
	# Update name
	name_label.text = card_instance.data.card_name
	
	# Update cost
	cost_label.text = str(card_instance.get_effective_qi_cost())
	
	# Update damage/effect text
	var effect_text = _get_card_effect_text()
	damage_label.text = effect_text
	
	# Update element color
	element_icon.color = get_element_color(card_instance.data.element)

func get_element_color(element: Element.Type) -> Color:
	match element:
		Element.Type.METAL: return Color(0.8, 0.8, 0.9, 1.0)  # Silver
		Element.Type.WOOD: return Color(0.2, 0.7, 0.2, 1.0)  # Green
		Element.Type.WATER: return Color(0.2, 0.4, 0.9, 1.0)  # Blue
		Element.Type.FIRE: return Color(0.9, 0.2, 0.1, 1.0)  # Red
		Element.Type.EARTH: return Color(0.8, 0.5, 0.1, 1.0)  # Orange/Brown
		_: return Color.WHITE

func _get_card_effect_text() -> String:
	if not card_instance or not card_instance.data:
		return ""
	
	var effects = card_instance.data.effects
	if effects.size() == 0:
		return ""
	
	# Get first effect description
	var first_effect = effects[0]
	match first_effect.effect_type:
		CardEffect.EffectType.DAMAGE:
			return "伤害: %d" % first_effect.value
		CardEffect.EffectType.HEAL:
			return "治疗: %d" % first_effect.value
		CardEffect.EffectType.SHIELD:
			return "护盾: %d" % first_effect.value
		CardEffect.EffectType.DRAW:
			return "抽牌: %d" % first_effect.value
		_:
			return "特效"

func set_playable(playable: bool):
	is_playable = playable
	
	# Get the background panel
	var bg = get_node_or_null("Background")
	if bg:
		var bg_style = StyleBoxFlat.new()
		if playable:
			bg_style.bg_color = Color(0.22, 0.24, 0.3)  # Normal
			bg_style.border_color = Color(0.6, 0.65, 0.75)
			self_modulate = Color.WHITE
		else:
			bg_style.bg_color = Color(0.12, 0.13, 0.15)  # Darker when unplayable
			bg_style.border_color = Color(0.35, 0.35, 0.4)
			self_modulate = Color(0.6, 0.6, 0.65)
		bg_style.set_border_width_all(2)
		bg_style.set_corner_radius_all(8)
		bg.add_theme_stylebox_override("panel", bg_style)
	
	card_button.disabled = not playable

func _on_card_clicked():
	if is_playable:
		card_clicked.emit(self)

func _on_card_hovered():
	is_hovered = true
	card_hovered.emit(self)
	# Scale up slightly
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.1)

func _on_card_exited():
	is_hovered = false
	card_exited.emit(self)
	# Scale back
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)

func select():
	is_selected = true
	modulate = Color(1.2, 1.2, 1.2, 1.0)

func deselect():
	is_selected = false
	modulate = Color.WHITE if is_playable else Color(0.5, 0.5, 0.5, 1.0)
