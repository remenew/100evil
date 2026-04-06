class_name MapUI
extends Control

## Map UI - Displays the game map and allows node selection

var map_manager: MapManager = null

# UI Elements
var map_container: Control
var node_buttons: Dictionary = {}  # node_id -> MapNodeButton
var path_lines: Control

# Colors
const BG_COLOR = Color(0.05, 0.05, 0.08)
const PATH_COLOR = Color(0.4, 0.4, 0.4, 0.6)
const PATH_ACTIVE_COLOR = Color(0.6, 0.6, 0.4, 0.8)

signal node_clicked(node: MapNode)
signal map_ready

func _ready():
	setup_ui()

func setup_ui():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background
	var bg = ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Title
	var title = Label.new()
	title.text = "江湖行"
	title.position = Vector2(40, 30)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	add_child(title)
	
	# Subtitle
	var subtitle = Label.new()
	subtitle.text = "选择你的道路"
	subtitle.position = Vector2(40, 70)
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	add_child(subtitle)
	
	# Map container
	map_container = Control.new()
	map_container.name = "MapContainer"
	map_container.position = Vector2(100, 150)
	map_container.size = Vector2(1080, 500)
	add_child(map_container)
	
	# Path lines container
	path_lines = Control.new()
	path_lines.name = "PathLines"
	path_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_container.add_child(path_lines)
	
	# Progress indicator
	var progress_panel = Panel.new()
	progress_panel.position = Vector2(900, 30)
	progress_panel.size = Vector2(250, 60)
	add_child(progress_panel)
	
	var progress_label = Label.new()
	progress_label.name = "ProgressLabel"
	progress_label.text = "进度: 0/5"
	progress_label.position = Vector2(910, 40)
	progress_label.add_theme_font_size_override("font_size", 16)
	add_child(progress_label)

## Set the map manager
func set_map_manager(manager: MapManager) -> void:
	if map_manager:
		map_manager.map_generated.disconnect(_on_map_generated)
		map_manager.node_entered.disconnect(_on_node_entered)
		map_manager.node_selected.disconnect(_on_node_selected)
	
	map_manager = manager
	
	if map_manager:
		map_manager.map_generated.connect(_on_map_generated)
		map_manager.node_entered.connect(_on_node_entered)
		map_manager.node_selected.connect(_on_node_selected)
		
		# If map already exists, display it
		if map_manager.nodes.size() > 0:
			_display_map()

## Generate and display a new map
func generate_new_map() -> void:
	if map_manager:
		map_manager.generate_mvp_map()
		# _display_map will be called via signal

## Display the current map
func _display_map() -> void:
	# Ensure UI is initialized
	if not map_container or not path_lines:
		await ready
	
	_clear_display()
	
	if not map_manager or map_manager.nodes.size() == 0:
		return
	
	# Draw paths first
	_draw_paths()
	
	# Create node buttons
	for node in map_manager.nodes:
		_create_node_button(node)
	
	_update_progress_display()
	map_ready.emit()

## Create a button for a map node
func _create_node_button(node: MapNode) -> void:
	var button = MapNodeButton.new()
	button.setup(node)
	button.position = node.position - button.size / 2  # Center on position
	button.pressed.connect(func(): _on_node_button_pressed(node))
	
	map_container.add_child(button)
	node_buttons[node.node_id] = button

## Draw connection paths between nodes
func _draw_paths() -> void:
	for node in map_manager.nodes:
		for conn in node.connections:
			_draw_path_line(node, conn)

func _draw_path_line(from_node: MapNode, to_node: MapNode) -> void:
	var line = Line2D.new()
	line.width = 3
	line.default_color = PATH_COLOR
	
	# Check if this path is active (from completed node to available node)
	if from_node.is_completed and to_node.can_access() and not to_node.is_completed:
		line.default_color = PATH_ACTIVE_COLOR
		line.width = 4
	
	line.points = [from_node.position, to_node.position]
	path_lines.add_child(line)

## Clear the display
func _clear_display() -> void:
	# Remove node buttons
	for button in node_buttons.values():
		if button and is_instance_valid(button):
			button.queue_free()
	node_buttons.clear()
	
	# Remove path lines
	if path_lines:
		for child in path_lines.get_children():
			if child and is_instance_valid(child):
				child.queue_free()

## Update button states
func _update_button_states() -> void:
	for node_id in node_buttons:
		var button = node_buttons[node_id]
		var node = map_manager.get_node_by_id(node_id)
		if node:
			button.update_state(node)

## Update progress display
func _update_progress_display() -> void:
	var progress_label = get_node_or_null("ProgressLabel")
	if progress_label and map_manager:
		var completed = map_manager.get_completed_node_count()
		var total = map_manager.get_node_count()
		progress_label.text = "进度: %d/%d" % [completed, total]

## Event Handlers
func _on_map_generated() -> void:
	_display_map()

func _on_node_entered(node: MapNode) -> void:
	_update_button_states()
	_update_progress_display()

func _on_node_selected(node: MapNode) -> void:
	_update_button_states()

func _on_node_button_pressed(node: MapNode) -> void:
	if map_manager:
		# Try to select this node
		if map_manager.select_node(node):
			node_clicked.emit(node)
		else:
			print("Cannot select node: " + node.node_id)

## Get the currently selected node
func get_selected_node() -> MapNode:
	if map_manager:
		return map_manager.current_node
	return null

## Highlight available nodes
func highlight_available() -> void:
	for node_id in node_buttons:
		var button = node_buttons[node_id]
		var node = map_manager.get_node_by_id(node_id)
		if node and node.can_access() and not node.is_completed:
			button.highlight()

## Hide the map UI
func hide_map() -> void:
	visible = false

## Show the map UI
func show_map() -> void:
	visible = true
	_update_button_states()


## Map Node Button - Individual node button
class MapNodeButton:
	extends Button
	
	var node: MapNode = null
	var type_icon: Label
	var status_indicator: ColorRect
	
	const BUTTON_SIZE = Vector2(80, 80)
	
	func setup(p_node: MapNode) -> void:
		node = p_node
		
		custom_minimum_size = BUTTON_SIZE
		size = BUTTON_SIZE
		
		# Create icon label
		type_icon = Label.new()
		type_icon.set_anchors_preset(Control.PRESET_CENTER)
		type_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		type_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		type_icon.add_theme_font_size_override("font_size", 32)
		add_child(type_icon)
		
		# Create status indicator
		status_indicator = ColorRect.new()
		status_indicator.position = Vector2(5, 5)
		status_indicator.size = Vector2(10, 10)
		add_child(status_indicator)
		
		update_state(node)
	
	func update_state(p_node: MapNode) -> void:
		node = p_node
		
		# Update icon
		type_icon.text = node.get_type_icon()
		type_icon.add_theme_color_override("font_color", node.get_type_color())
		
		# Update tooltip
		tooltip_text = node.get_type_name()
		
		# Update style based on state
		if node.is_completed:
			# Completed - grayed out
			modulate = Color(0.5, 0.5, 0.5, 0.6)
			disabled = true
			status_indicator.color = Color.GRAY
		elif node.is_current:
			# Current - highlighted
			modulate = Color.WHITE
			disabled = true
			status_indicator.color = Color.GREEN
		elif node.can_access():
			# Available - normal
			modulate = Color.WHITE
			disabled = false
			status_indicator.color = Color.YELLOW
		else:
			# Locked - dimmed
			modulate = Color(0.3, 0.3, 0.3, 0.5)
			disabled = true
			status_indicator.color = Color.BLACK
	
	func highlight() -> void:
		# Pulse animation
		var tween = create_tween()
		tween.set_loops(3)
		tween.tween_property(self, "modulate", Color(1.3, 1.3, 1.0), 0.5)
		tween.tween_property(self, "modulate", Color.WHITE, 0.5)
