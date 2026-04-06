class_name ComboDisplay
extends Control

## Combo Display - Shows the current element combo chain

@export var combo_manager: ElementComboManager

var chain_container: HBoxContainer
var multiplier_label: Label
var description_label: Label

func _ready():
	setup_ui()
	connect_signals()

func setup_ui():
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	position = Vector2(-420, 20)
	size = Vector2(400, 120)
	
	var panel = Panel.new()
	panel.name = "Background"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	
	var title_label = Label.new()
	title_label.name = "Title"
	title_label.text = "Element Combo"
	title_label.position = Vector2(10, 10)
	title_label.add_theme_font_size_override("font_size", 18)
	add_child(title_label)
	
	chain_container = HBoxContainer.new()
	chain_container.name = "ChainContainer"
	chain_container.position = Vector2(10, 40)
	chain_container.size = Vector2(380, 40)
	add_child(chain_container)
	
	description_label = Label.new()
	description_label.name = "Description"
	description_label.text = "No active combo"
	description_label.position = Vector2(10, 85)
	description_label.size = Vector2(200, 25)
	add_child(description_label)
	
	multiplier_label = Label.new()
	multiplier_label.name = "Multiplier"
	multiplier_label.text = "x1.0"
	multiplier_label.position = Vector2(300, 85)
	multiplier_label.size = Vector2(80, 25)
	multiplier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	multiplier_label.add_theme_font_size_override("font_size", 20)
	add_child(multiplier_label)

func connect_signals():
	if combo_manager:
		combo_manager.combo_started.connect(_on_combo_started)
		combo_manager.combo_extended.connect(_on_combo_extended)
		combo_manager.combo_broken.connect(_on_combo_broken)
		combo_manager.combo_reset.connect(_on_combo_reset)
		combo_manager.multiplier_changed.connect(_on_multiplier_changed)

func update_display():
	if not combo_manager:
		return
	
	# Clear chain display
	for child in chain_container.get_children():
		child.queue_free()
	
	# Display combo chain
	var chain = combo_manager.combo_chain
	if chain.size() == 0:
		description_label.text = "No active combo"
	else:
		description_label.text = "Chain length: " + str(chain.size())
		
		for i in range(chain.size()):
			var element_icon = create_element_icon(chain[i])
			chain_container.add_child(element_icon)
			
			# Add arrow if not last
			if i < chain.size() - 1:
				var arrow = create_arrow()
				chain_container.add_child(arrow)
	
	# Update multiplier
	multiplier_label.text = "x" + str(combo_manager.current_multiplier)

func create_element_icon(element: Element.Type) -> ColorRect:
	var icon = ColorRect.new()
	icon.size = Vector2(32, 32)
	icon.color = get_element_color(element)
	
	var label = Label.new()
	label.text = Element.get_element_name(element)
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_child(label)
	
	return icon

func create_arrow() -> Label:
	var arrow = Label.new()
	arrow.text = "->"
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow.add_theme_font_size_override("font_size", 20)
	return arrow

func get_element_color(element: Element.Type) -> Color:
	match element:
		Element.Type.METAL: return Color(0.8, 0.8, 0.9, 1.0)
		Element.Type.WOOD: return Color(0.2, 0.7, 0.2, 1.0)
		Element.Type.WATER: return Color(0.2, 0.4, 0.9, 1.0)
		Element.Type.FIRE: return Color(0.9, 0.2, 0.1, 1.0)
		Element.Type.EARTH: return Color(0.8, 0.5, 0.1, 1.0)
		_: return Color.WHITE

func _on_combo_started(_element: Element.Type):
	update_display()

func _on_combo_extended(_element: Element.Type, _multiplier: float):
	update_display()

func _on_combo_broken(_reason: String):
	update_display()

func _on_combo_reset():
	update_display()

func _on_multiplier_changed(multiplier: float):
	multiplier_label.text = "x" + str(multiplier)
