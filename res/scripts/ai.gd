extends Node

# AI behavior system for NPCs

enum AiBehavior {
	WANDER,
	PATROL,
	CHASE,
	FLEE,
	STATIONARY
}

var behavior: int
var target_id: String = ""
var patrol_points: Array = []
var current_patrol_index: int = 0
var last_action_turn: int = 0
var last_direction: Vector2 = Vector2.ZERO
var stuck_counter: int = 0

func _init(behavior: int = AiBehavior.WANDER):
	self.behavior = behavior

func process_turn(current_turn: int, my_position: Dictionary, player_position: Dictionary, dungeon):
	last_action_turn = current_turn
	
	# Calculate distance to player
	var dist_to_player = 999
	if player_position != null:
		var dx = my_position.x - player_position.x
		var dy = my_position.y - player_position.y
		dist_to_player = sqrt(dx*dx + dy*dy)
	
	# State transitions
	match behavior:
		AiBehavior.WANDER:
			# Switch to chase if player is close
			if dist_to_player < 8:
				behavior = AiBehavior.CHASE
			return wander(my_position, dungeon)
		AiBehavior.PATROL:
			return patrol(my_position, dungeon)
		AiBehavior.CHASE:
			# Switch back to wander if player is far
			if dist_to_player > 12:
				behavior = AiBehavior.WANDER
			if player_position != null:
				return chase(my_position, player_position, dungeon)
			else:
				return wander(my_position, dungeon)
		AiBehavior.FLEE:
			if player_position != null:
				return flee(my_position, player_position, dungeon)
			else:
				return wander(my_position, dungeon)
		AiBehavior.STATIONARY:
			return {"action": "wait"}
	
	return {"action": "wait"}

func wander(position: Dictionary, dungeon) -> Dictionary:
	var directions = [
		Vector2(0, -1),  # North
		Vector2(0, 1),   # South
		Vector2(-1, 0),  # West
		Vector2(1, 0),   # East
		Vector2(-1, -1), # Northwest
		Vector2(1, -1),  # Northeast
		Vector2(-1, 1),  # Southwest
		Vector2(1, 1)    # Southeast
	]
	
	# Shuffle directions for randomness
	directions.shuffle()
	
	# If we were stuck, avoid the last direction
	if stuck_counter > 2:
		directions = directions.filter(func(d): return d != last_direction)
		stuck_counter = 0
	
	var walkable = []
	for d in directions:
		var new_x = position.x + d.x
		var new_y = position.y + d.y
		if dungeon.is_walkable(new_x, new_y):
			walkable.append({"x": new_x, "y": new_y, "dir": d})
	
	if walkable.is_empty():
		stuck_counter += 1
		return {"action": "wait"}
	else:
		# Pick a random walkable direction
		var target = walkable[randi() % walkable.size()]
		last_direction = target.dir
		stuck_counter = 0
		return {"action": "move", "position": {"x": target.x, "y": target.y}}

func patrol(position: Dictionary, dungeon) -> Dictionary:
	if patrol_points.is_empty():
		return wander(position, dungeon)
	
	var target = patrol_points[current_patrol_index]
	
	if position.x == target.x and position.y == target.y:
		current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		return {"action": "wait"}
	else:
		var dx = sign(target.x - position.x)
		var dy = sign(target.y - position.y)
		var new_x = position.x + dx
		var new_y = position.y + dy
		
		if dungeon.is_walkable(new_x, new_y):
			return {"action": "move", "position": {"x": new_x, "y": new_y}}
		else:
			# Try alternative path
			if dungeon.is_walkable(new_x, position.y):
				return {"action": "move", "position": {"x": new_x, "y": position.y}}
			elif dungeon.is_walkable(position.x, new_y):
				return {"action": "move", "position": {"x": position.x, "y": new_y}}
			else:
				return {"action": "wait"}

func chase(position: Dictionary, target: Dictionary, dungeon) -> Dictionary:
	var dx = sign(target.x - position.x)
	var dy = sign(target.y - position.y)
	var new_x = position.x + dx
	var new_y = position.y + dy
	
	if dungeon.is_walkable(new_x, new_y):
		return {"action": "move", "position": {"x": new_x, "y": new_y}}
	else:
		# Try moving in just one direction
		if dungeon.is_walkable(new_x, position.y):
			return {"action": "move", "position": {"x": new_x, "y": position.y}}
		elif dungeon.is_walkable(position.x, new_y):
			return {"action": "move", "position": {"x": position.x, "y": new_y}}
		else:
			# Try diagonal movement
			var diagonals = [
				Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)
			]
			for d in diagonals:
				var diag_x = position.x + d.x
				var diag_y = position.y + d.y
				if dungeon.is_walkable(diag_x, diag_y):
					return {"action": "move", "position": {"x": diag_x, "y": diag_y}}
			return {"action": "wait"}

func flee(position: Dictionary, threat: Dictionary, dungeon) -> Dictionary:
	var dx = sign(position.x - threat.x)
	var dy = sign(position.y - threat.y)
	var new_x = position.x + dx
	var new_y = position.y + dy
	
	if dungeon.is_walkable(new_x, new_y):
		return {"action": "move", "position": {"x": new_x, "y": new_y}}
	else:
		# Try alternative direction
		var alternatives = [
			Vector2(dx, 0), Vector2(0, dy), Vector2(-dx, 0), Vector2(0, -dy)
		]
		for d in alternatives:
			var alt_x = position.x + d.x
			var alt_y = position.y + d.y
			if dungeon.is_walkable(alt_x, alt_y):
				return {"action": "move", "position": {"x": alt_x, "y": alt_y}}
		return {"action": "wait"}

func set_patrol_points(points: Array):
	patrol_points = points
	current_patrol_index = 0

func set_target(id: String):
	target_id = id
