class_name MapManager
extends Node

## Map Manager - Manages the game map and node navigation

# Map data
var nodes = []
var current_node: MapNode = null
var start_node: MapNode = null
var boss_node: MapNode = null

# Map configuration
const MVP_NODE_COUNT: int = 5
const MAP_WIDTH: float = 1000.0
const MAP_HEIGHT: float = 600.0

# Signals
signal map_generated
signal node_selected(node: MapNode)
signal node_entered(node: MapNode)
signal map_completed
signal combat_node_selected(enemy_data: Dictionary)
signal shop_node_selected
signal rest_node_selected

func _ready():
	pass

# ========== Map Generation ==========

## Generate a new map for MVP (5 nodes: Start -> 3 random -> Boss)
func generate_mvp_map() -> void:
	clear_map()
	
	# Create start node
	start_node = MapNode.new("start", MapNode.NodeType.START, Vector2(100, 300))
	start_node.is_unlocked = true
	nodes.append(start_node)
	
	# Create intermediate nodes (3 nodes)
	var intermediate_types = [
		MapNode.NodeType.COMBAT,
		MapNode.NodeType.ELITE,  # 添加精英节点
		MapNode.NodeType.SHOP
	]
	intermediate_types.shuffle()
	
	var prev_node = start_node
	for i in range(3):
		var x_pos = 250 + i * 250
		var y_pos = 200 + (randi() % 200)  # Random Y for variety
		
		var node_type = intermediate_types[i]
		var node = MapNode.new("node_%d" % i, node_type, Vector2(x_pos, y_pos))
		node.generate_enemy_data()
		nodes.append(node)
		
		print("MapManager: Created node %d of type %s" % [i, node.get_type_name()])
		
		# Connect from previous
		prev_node.connect_to(node)
		prev_node = node
	
	# Create boss node
	boss_node = MapNode.new("boss", MapNode.NodeType.BOSS, Vector2(1000, 300))
	boss_node.generate_enemy_data()
	nodes.append(boss_node)
	
	# Connect last intermediate to boss
	prev_node.connect_to(boss_node)
	
	# Set current node
	current_node = start_node
	start_node.enter()
	
	# Mark start node as completed so connected nodes are accessible
	start_node.is_completed = true
	
	map_generated.emit()
	print("Map generated with %d nodes" % nodes.size())

## Generate a more complex map (for future use)
func generate_random_map(complexity: int = 3) -> void:
	clear_map()
	
	# TODO: Implement more complex map generation with branches
	# For now, use simple MVP map
	generate_mvp_map()

func clear_map() -> void:
	nodes.clear()
	current_node = null
	start_node = null
	boss_node = null

# ========== Node Navigation ==========

## Get available nodes (unlocked and not completed)
func get_available_nodes() -> Array:
	var available = []
	
	if current_node:
		for node in current_node.connections:
			if node.can_access() and not node.is_completed:
				available.append(node)
	
	return available

## Get all reachable nodes from current position
func get_reachable_nodes() -> Array:
	var reachable = []
	var visited = []
	
	if not current_node:
		return reachable
	
	_to_visit = [current_node]
	
	while _to_visit.size() > 0:
		var node = _to_visit.pop_front()
		
		if node in visited:
			continue
		
		visited.append(node)
		
		for conn in node.connections:
			if not conn in visited and conn.can_access():
				reachable.append(conn)
				_to_visit.append(conn)
	
	return reachable

var _to_visit = []

## Select a node to travel to
func select_node(node: MapNode) -> bool:
	print("MapManager: select_node called for %s" % node.node_id)
	
	if not node.can_access():
		print("MapManager: Node %s is not accessible" % node.node_id)
		return false
	
	if not current_node.connections.has(node):
		print("MapManager: Node %s is not connected to current" % node.node_id)
		return false
	
	# Leave current node
	if current_node:
		current_node.leave()
	
	# Enter new node
	current_node = node
	node.enter()
	
	print("MapManager: current_node set to %s, boss_node is %s" % [current_node.node_id, boss_node.node_id if boss_node else "null"])
	print("MapManager: Is boss? %s" % (current_node == boss_node))
	
	node_selected.emit(node)
	
	# Handle node type
	_handle_node_entry(node)
	
	return true

## Move to the next node (auto-select if only one option)
func move_to_next() -> bool:
	var available = get_available_nodes()
	
	if available.size() == 0:
		return false
	
	if available.size() == 1:
		return select_node(available[0])
	
	# Multiple options - player must choose
	return false

## Complete current node and unlock next ones
func complete_current_node() -> void:
	print("MapManager: complete_current_node called")
	print("MapManager: current_node: %s, boss_node: %s" % [current_node.node_id if current_node else "null", boss_node.node_id if boss_node else "null"])
	
	if current_node:
		current_node.complete()
		
		# Check if map is completed (reached boss and defeated it)
		var is_boss = (current_node == boss_node)
		print("MapManager: Is boss node? %s (current_node == boss_node: %s)" % [is_boss, is_boss])
		
		if is_boss:
			print("MapManager: Map completed! Emitting map_completed signal")
			map_completed.emit()
		else:
			print("MapManager: Not boss node, continuing map")

# ========== Node Handling ==========

func _handle_node_entry(node: MapNode) -> void:
	node_entered.emit(node)
	
	match node.node_type:
		MapNode.NodeType.COMBAT, MapNode.NodeType.ELITE, MapNode.NodeType.BOSS:
			combat_node_selected.emit(node.enemy_data)
		
		MapNode.NodeType.SHOP:
			shop_node_selected.emit()
		
		MapNode.NodeType.REST:
			rest_node_selected.emit()
		
		MapNode.NodeType.START:
			# Start node - auto-complete and move to next
			complete_current_node()

## Get current node type name
func get_current_node_type_name() -> String:
	if current_node:
		return current_node.get_type_name()
	return "None"

## Check if current node is combat
func is_current_node_combat() -> bool:
	if not current_node:
		return false
	return current_node.node_type in [
		MapNode.NodeType.COMBAT,
		MapNode.NodeType.ELITE,
		MapNode.NodeType.BOSS
	]

## Check if current node is shop
func is_current_node_shop() -> bool:
	return current_node != null and current_node.node_type == MapNode.NodeType.SHOP

## Check if current node is boss
func is_current_node_boss() -> bool:
	return current_node != null and current_node.node_type == MapNode.NodeType.BOSS

# ========== Queries ==========

func get_node_by_id(node_id: String) -> MapNode:
	for node in nodes:
		if node.node_id == node_id:
			return node
	return null

func get_node_count() -> int:
	return nodes.size()

func get_completed_node_count() -> int:
	var count = 0
	for node in nodes:
		if node.is_completed:
			count += 1
	return count

func get_progress_ratio() -> float:
	if nodes.size() <= 1:
		return 0.0
	return float(get_completed_node_count()) / float(nodes.size() - 1)

# ========== Serialization ==========

func to_dict() -> Dictionary:
	var node_data = []
	for node in nodes:
		node_data.append(node.to_dict())
	
	return {
		"nodes": node_data,
		"current_node_id": current_node.node_id if current_node else "",
		"start_node_id": start_node.node_id if start_node else "",
		"boss_node_id": boss_node.node_id if boss_node else ""
	}

func from_dict(data: Dictionary) -> void:
	clear_map()
	
	# Create all nodes first
	var node_dict = {}
	for node_data in data.get("nodes", []):
		var node = MapNode.new("", MapNode.NodeType.COMBAT)
		node.from_dict(node_data)
		nodes.append(node)
		node_dict[node.node_id] = node
	
	# Reconnect nodes (need to store connections in dict)
	# TODO: Implement connection reconstruction
	
	# Restore current node
	var current_id = data.get("current_node_id", "")
	if current_id in node_dict:
		current_node = node_dict[current_id]
	
	var start_id = data.get("start_node_id", "")
	if start_id in node_dict:
		start_node = node_dict[start_id]
	
	var boss_id = data.get("boss_node_id", "")
	if boss_id in node_dict:
		boss_node = node_dict[boss_id]
