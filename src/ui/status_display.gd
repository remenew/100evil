class_name StatusDisplay
extends Control

## Status Display - Shows status effects on an entity

var entity: CombatEntity = null
var status_container: HBoxContainer = null
var status_icons: Dictionary = {}  # status_type -> StatusIcon

const ICON_SIZE := 32
const SPACING := 4

func _ready():
	setup_ui()

func setup_ui():
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	
	# Create container for status icons
	status_container = HBoxContainer.new()
	status_container.name = "StatusContainer"
	status_container.position = Vector2(0, 0)
	status_container.add_theme_constant_override("separation", SPACING)
	add_child(status_container)

## Bind to an entity
func bind_to_entity(p_entity: CombatEntity) -> void:
	if entity != null:
		# Unbind from previous entity
		entity.status_effect_applied.disconnect(_on_status_applied)
		entity.status_effect_removed.disconnect(_on_status_removed)
		if entity.status_manager:
			entity.status_manager.status_updated.disconnect(_on_status_updated)
	
	entity = p_entity
	
	if entity != null:
		entity.status_effect_applied.connect(_on_status_applied)
		entity.status_effect_removed.connect(_on_status_removed)
		if entity.status_manager:
			entity.status_manager.status_updated.connect(_on_status_updated)
	
	refresh_display()

## Refresh the entire display
func refresh_display() -> void:
	# Clear existing icons
	for icon in status_icons.values():
		icon.queue_free()
	status_icons.clear()
	
	if entity == null or entity.status_manager == null:
		return
	
	# Create icons for all statuses
	var statuses = entity.status_manager.get_all_statuses()
	for status in statuses:
		_add_status_icon(status)

## Add a status icon
func _add_status_icon(status: StatusEffect) -> void:
	if status_icons.has(status.status_type):
		# Update existing
		_update_status_icon(status)
		return
	
	var icon = StatusIcon.new()
	icon.setup(status)
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	status_container.add_child(icon)
	status_icons[status.status_type] = icon

## Update a status icon
func _update_status_icon(status: StatusEffect) -> void:
	if not status_icons.has(status.status_type):
		return
	
	var icon = status_icons[status.status_type]
	icon.update_status(status)

## Remove a status icon
func _remove_status_icon(status_type: StatusEffect.StatusType) -> void:
	if not status_icons.has(status_type):
		return
	
	var icon = status_icons[status_type]
	icon.queue_free()
	status_icons.erase(status_type)

## Event handlers
func _on_status_applied(effect_name: String, duration: int) -> void:
	refresh_display()

func _on_status_removed(effect_name: String) -> void:
	# Find the status type by name and remove it
	if entity and entity.status_manager:
		for status in entity.status_manager.get_all_statuses():
			if status.name == effect_name:
				_remove_status_icon(status.status_type)
				return

func _on_status_updated(status: StatusEffect) -> void:
	_update_status_icon(status)

func _process(delta):
	# Update durations if needed
	if entity and entity.status_manager:
		for status in entity.status_manager.get_all_statuses():
			if status_icons.has(status.status_type):
				_update_status_icon(status)


## Status Icon - Individual status display
class StatusIcon:
	extends Control
	
	var status: StatusEffect = null
	var bg: ColorRect
	var icon_label: Label
	var stack_label: Label
	var duration_label: Label
	
	func setup(p_status: StatusEffect) -> void:
		status = p_status
		
		# Background
		bg = ColorRect.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.color = status.get_color()
		add_child(bg)
		
		# Icon label (first character of status name)
		icon_label = Label.new()
		icon_label.set_anchors_preset(Control.PRESET_CENTER)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_label.text = status.name.substr(0, 1)
		icon_label.add_theme_font_size_override("font_size", 16)
		icon_label.add_theme_color_override("font_color", Color.WHITE)
		add_child(icon_label)
		
		# Stack count (if > 1)
		if status.stackable and status.stacks > 1:
			stack_label = Label.new()
			stack_label.position = Vector2(size.x - 12, 0)
			stack_label.text = str(status.stacks)
			stack_label.add_theme_font_size_override("font_size", 10)
			stack_label.add_theme_color_override("font_color", Color.YELLOW)
			add_child(stack_label)
		
		# Duration (if not permanent)
		if status.duration > 0:
			duration_label = Label.new()
			duration_label.position = Vector2(0, size.y - 10)
			duration_label.text = str(status.duration)
			duration_label.add_theme_font_size_override("font_size", 10)
			duration_label.add_theme_color_override("font_color", Color.WHITE)
			add_child(duration_label)
		
		# Tooltip on hover
		mouse_entered.connect(_show_tooltip)
		mouse_exited.connect(_hide_tooltip)
	
	func update_status(new_status: StatusEffect) -> void:
		status = new_status
		
		# Update color
		bg.color = status.get_color()
		
		# Update stack label
		if stack_label:
			if status.stacks > 1:
				stack_label.text = str(status.stacks)
				stack_label.visible = true
			else:
				stack_label.visible = false
		elif status.stackable and status.stacks > 1:
			stack_label = Label.new()
			stack_label.position = Vector2(size.x - 12, 0)
			stack_label.text = str(status.stacks)
			stack_label.add_theme_font_size_override("font_size", 10)
			stack_label.add_theme_color_override("font_color", Color.YELLOW)
			add_child(stack_label)
		
		# Update duration
		if duration_label:
			if status.duration > 0:
				duration_label.text = str(status.duration)
				duration_label.visible = true
			else:
				duration_label.visible = false
	
	func _show_tooltip() -> void:
		# Show tooltip with status description
		if status:
			# This would integrate with a tooltip system
			print("Tooltip: %s - %s" % [status.name, status.get_formatted_description()])
	
	func _hide_tooltip() -> void:
		# Hide tooltip
		pass
