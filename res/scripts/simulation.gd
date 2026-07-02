extends Node

# Simulation engine - main game state and turn processing

class Limb:
	var name: String
	var current: int
	var max: int
	var broken: bool = false
	var severed: bool = false

	func _init(limb_name: String, max_hp: int):
		self.name = limb_name
		self.current = max_hp
		self.max = max_hp

	func take_damage(amount: int):
		current = max(current - amount, 0)
		if current <= 0:
			broken = true
		if current <= -max / 2:
			severed = true

	func heal(amount: int):
		if severed:
			return  # Cannot heal severed limbs
		current = min(current + amount, max)
		if current > 0:
			broken = false

	func percentage() -> float:
		if max == 0:
			return 0.0
		return float(current) / float(max) * 100.0

	func get_status() -> String:
		if severed:
			return "SEVERED"
		elif broken:
			return "BROKEN"
		elif current < max * 0.5:
			return "WOUNDED"
		else:
			return "OK"

class Health:
	var current: int
	var max: int

	func _init(max_hp: int):
		current = max_hp
		max = max_hp

	func take_damage(amount: int):
		current = max(current - amount, 0)

	func heal(amount: int):
		current = min(current + amount, max)

	func percentage() -> float:
		if max == 0:
			return 0.0
		return float(current) / float(max) * 100.0

class Entity:
	var id: String
	var entity_type: int
	var name: String
	var stats: Statistics
	var health: Health
	var position: Dictionary
	var ai = null
	var survival = null
	var limbs: Dictionary = {}  # Dictionary of limb_name -> Limb

	func _init(entity_type: int, name: String, stats: Statistics):
		self.id = str(randi())  # Simple ID generation
		self.entity_type = entity_type
		self.name = name
		self.stats = stats
		var con_mod = stats.constitution_mod()
		var max_hp = 10 + con_mod
		self.health = Health.new(max_hp)
		self.position = {"x": 0, "y": 0}
		
		# Initialize limbs for humanoid entities
		if entity_type == EntityType.PLAYER or entity_type == EntityType.NPC:
			initialize_limbs()

	func initialize_limbs():
		# Fear and Hunger style limb system
		limbs["head"] = Limb.new("Head", 10)
		limbs["left_arm"] = Limb.new("Left Arm", 8)
		limbs["right_arm"] = Limb.new("Right Arm", 8)
		limbs["left_leg"] = Limb.new("Left Leg", 10)
		limbs["right_leg"] = Limb.new("Right Leg", 10)
		limbs["torso"] = Limb.new("Torso", 15)

	func take_limb_damage(limb_name: String, amount: int):
		if limbs.has(limb_name):
			limbs[limb_name].take_damage(amount)
			# Limb damage also affects overall health
			health.take_damage(amount / 2)

	func get_limb(limb_name: String) -> Limb:
		if limbs.has(limb_name):
			return limbs[limb_name]
		return null

	func get_limb_status_summary() -> String:
		var summary = ""
		for limb_name in limbs:
			var limb = limbs[limb_name]
			summary += "%s: %s (%d/%d)\n" % [limb.name, limb.get_status(), limb.current, limb.max]
		return summary

	func process_turn(rng: RandomNumberGenerator):
		if ai != null:
			# AI will be processed by the simulation
			pass

	func take_damage(amount: int):
		health.take_damage(amount)

	func heal(amount: int):
		health.heal(amount)

	func is_alive() -> bool:
		return health.current > 0

	func is_dead() -> bool:
		return not is_alive()

enum EntityType {
	PLAYER = 0,
	NPC = 1,
	CREATURE = 2,
	OBJECT = 3
}

class Simulation:
	var id: String
	var seed: int
	var rng: RandomNumberGenerator
	var turn: int
	var entities: Array = []
	var dungeon = null
	var messages: Array = []

	func _init(seed: int):
		self.id = str(randi())
		self.seed = seed
		rng = RandomNumberGenerator.new()
		rng.seed = seed
		turn = 0

	func process_turn() -> Dictionary:
		turn += 1
		var results = []
		
		# Process each entity
		for entity in entities:
			if entity.ai != null and entity.entity_type != EntityType.PLAYER:
				var action = entity.ai.process_turn(turn, entity.position, get_player_position(), dungeon)
				
				# Execute the AI action
				if action.has("action"):
					match action.action:
						"move":
							if action.has("position"):
								move_entity(entity, action.position)
								results.append({"entity": entity, "action": action})
						"wait":
							results.append({"entity": entity, "action": action})
		
		# Process survival for all entities
		for entity in entities:
			if entity.survival != null:
				var effects = entity.survival.process_turn()
				if entity.survival.is_critical():
					add_message(entity.name + " is in critical condition!")
		
		return {"turn": turn, "results": results}

	func add_entity(entity: Entity):
		entities.append(entity)

	func get_entity(id: String) -> Entity:
		for entity in entities:
			if entity.id == id:
				return entity
		return null

	func get_entity_mut(id: String) -> Entity:
		return get_entity(id)

	func remove_entity(id: String) -> Entity:
		for i in range(entities.size()):
			if entities[i].id == id:
				return entities.pop_at(i)
		return null

	func get_entities_by_type(entity_type: int) -> Array:
		var result = []
		for entity in entities:
			if entity.entity_type == entity_type:
				result.append(entity)
		return result

	func get_player() -> Entity:
		for entity in entities:
			if entity.entity_type == EntityType.PLAYER:
				return entity
		return null

	func get_player_position() -> Dictionary:
		var player = get_player()
		if player != null:
			return player.position
		return {"x": 0, "y": 0}

	func add_message(msg: String):
		messages.append(msg)
		if messages.size() > 100:  # Keep last 100 messages
			messages.pop_front()

	func get_messages() -> Array:
		return messages.duplicate()

	func set_dungeon(d):
		self.dungeon = d

	func move_entity(entity: Entity, new_pos: Dictionary):
		if dungeon != null and dungeon.is_walkable(new_pos.x, new_pos.y):
			entity.position = new_pos
			return true
		return false
