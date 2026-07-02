extends Control

# Game state
var simulation
var dungeon
var dungeon_script
var simulation_script
var dice_roll
var rng: RandomNumberGenerator

# Combat state
var in_combat: bool = false
var combat_enemy = null

# UI references
@onready var turn_label = $VBoxContainer/TopBar/TurnLabel
@onready var map_text = $VBoxContainer/MainContent/Column1/MapPanel/MapText
@onready var player_hp_label = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/CombatStatsPanel/PlayerHPLabel
@onready var npc_hp_label = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/CombatStatsPanel/NPCHPLabel
@onready var player_limbs_label = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/CombatStatsPanel/PlayerLimbsLabel
@onready var player_limbs_text = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/CombatStatsPanel/PlayerLimbsText
@onready var npc_limbs_label = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/CombatStatsPanel/NPCLimbsLabel
@onready var npc_limbs_text = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/CombatStatsPanel/NPCLimbsText
@onready var last_attack_label = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/CombatStatsPanel/LastAttackLabel
@onready var last_damage_label = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/CombatStatsPanel/LastDamageLabel
@onready var enemy_image = $VBoxContainer/MainContent/Column3/CombatScreenPanel/CombatScreenVBox/EnemyDisplayPanel/EnemyImage
@onready var hunger_label = $VBoxContainer/MainContent/Column2/StatusPanel/HungerLabel
@onready var thirst_label = $VBoxContainer/MainContent/Column2/StatusPanel/ThirstLabel
@onready var fatigue_label = $VBoxContainer/MainContent/Column2/StatusPanel/FatigueLabel
@onready var hp_status_label = $VBoxContainer/MainContent/Column2/StatusPanel/HPStatusLabel
@onready var messages_text = $VBoxContainer/MainContent/Column2/MessagesPanel/MessagesText

# Button references
@onready var w_button = $VBoxContainer/MainContent/Column1/ControlsPartAPanel/ControlsPartAButtonContainer/WButton
@onready var s_button = $VBoxContainer/MainContent/Column1/ControlsPartAPanel/ControlsPartAButtonContainer/SButton
@onready var a_button = $VBoxContainer/MainContent/Column1/ControlsPartAPanel/ControlsPartAButtonContainer/AButton
@onready var d_button = $VBoxContainer/MainContent/Column1/ControlsPartAPanel/ControlsPartAButtonContainer/DButton
@onready var attack_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatControlsButtonContainer/AttackButton
@onready var pray_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatControlsButtonContainer/PrayButton
@onready var whisper_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatControlsButtonContainer/WhisperButton
@onready var bag_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatControlsButtonContainer/BagButton
@onready var flee_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatControlsButtonContainer/FleeButton
@onready var combat_menu_container = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatControlsButtonContainer
@onready var combat_sub_menu_container = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatSubMenuContainer
@onready var head_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatSubMenuContainer/HeadButton
@onready var left_arm_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatSubMenuContainer/LeftArmButton
@onready var right_arm_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatSubMenuContainer/RightArmButton
@onready var left_leg_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatSubMenuContainer/LeftLegButton
@onready var right_leg_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatSubMenuContainer/RightLegButton
@onready var torso_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatSubMenuContainer/TorsoButton
@onready var back_button = $VBoxContainer/MainContent/Column3/CombatControlsPanel/CombatSubMenuContainer/BackButton

func _ready():
	# Initialize RNG
	rng = RandomNumberGenerator.new()
	rng.seed = 42
	
	# Load scripts
	dungeon_script = load("res://res/scripts/dungeon.gd")
	var statistics_script = load("res://res/scripts/statistics.gd")
	var ai_script = load("res://res/scripts/ai.gd")
	var survival_script = load("res://res/scripts/survival.gd")
	simulation_script = load("res://res/scripts/simulation.gd")
	var dice_script = load("res://res/scripts/dice.gd")
	
	# Initialize simulation
	simulation = simulation_script.Simulation.new(42)
	
	# Generate dungeon
	var bsp_gen = dungeon_script.BspGenerator.new(6, 12, 42)
	dungeon = bsp_gen.generate(40, 20)
	simulation.set_dungeon(dungeon)
	
	# Create player entity
	var player_stats = statistics_script.new(10, 12, 14, 10, 10, 10)
	var player = simulation_script.Entity.new(simulation_script.EntityType.PLAYER, "Player", player_stats)
	player.survival = survival_script.Survival.new()
	player.position = {"x": dungeon.rooms[0].rect.center().x, "y": dungeon.rooms[0].rect.center().y}
	simulation.add_entity(player)
	
	# Create NPC entity
	var npc_stats = statistics_script.new(8, 10, 12, 8, 8, 8)
	var npc = simulation_script.Entity.new(simulation_script.EntityType.NPC, "Goblin", npc_stats)
	npc.ai = ai_script.new()
	npc.ai._init(0)  # 0 = WANDER
	npc.position = {"x": dungeon.rooms[1].rect.center().x, "y": dungeon.rooms[1].rect.center().y}
	simulation.add_entity(npc)
	
	# Add initial message
	simulation.add_message("Welcome to Project Augur...")
	simulation.add_message("Dungeon generated with %d rooms." % dungeon.rooms.size())
	
	# Connect button signals
	print("Connecting button signals...")
	print("WButton: %s" % str(w_button != null))
	print("SButton: %s" % str(s_button != null))
	print("AButton: %s" % str(a_button != null))
	print("DButton: %s" % str(d_button != null))
	
	if w_button != null:
		print("WButton disabled: %s" % str(w_button.disabled))
		w_button.disabled = false
		w_button.pressed.connect(_on_w_pressed)
	if s_button != null:
		print("SButton disabled: %s" % str(s_button.disabled))
		s_button.disabled = false
		s_button.pressed.connect(_on_s_pressed)
	if a_button != null:
		print("AButton disabled: %s" % str(a_button.disabled))
		a_button.disabled = false
		a_button.pressed.connect(_on_a_pressed)
	if d_button != null:
		print("DButton disabled: %s" % str(d_button.disabled))
		d_button.disabled = false
		d_button.pressed.connect(_on_d_pressed)
	if attack_button != null:
		attack_button.disabled = false
		attack_button.pressed.connect(_on_attack_pressed)
	if pray_button != null:
		pray_button.disabled = false
		pray_button.pressed.connect(_on_pray_pressed)
	if whisper_button != null:
		whisper_button.disabled = false
		whisper_button.pressed.connect(_on_whisper_pressed)
	if bag_button != null:
		bag_button.disabled = false
		bag_button.pressed.connect(_on_bag_pressed)
	if flee_button != null:
		flee_button.disabled = false
		flee_button.pressed.connect(_on_flee_pressed)
	
	# Connect sub-menu buttons
	if head_button != null:
		head_button.disabled = false
		head_button.pressed.connect(_on_head_pressed)
	if left_arm_button != null:
		left_arm_button.disabled = false
		left_arm_button.pressed.connect(_on_left_arm_pressed)
	if right_arm_button != null:
		right_arm_button.disabled = false
		right_arm_button.pressed.connect(_on_right_arm_pressed)
	if left_leg_button != null:
		left_leg_button.disabled = false
		left_leg_button.pressed.connect(_on_left_leg_pressed)
	if right_leg_button != null:
		right_leg_button.disabled = false
		right_leg_button.pressed.connect(_on_right_leg_pressed)
	if torso_button != null:
		torso_button.disabled = false
		torso_button.pressed.connect(_on_torso_pressed)
	if back_button != null:
		back_button.disabled = false
		back_button.pressed.connect(_on_back_pressed)
	
	print("Button signals connected")
	
	# Apply dark fantasy theme
	apply_dark_fantasy_theme()
	
	# Initial UI update
	generate_map()
	update_ui()
	
	# Hide enemy stats initially (not in combat)
	npc_hp_label.visible = false
	npc_limbs_label.visible = false
	npc_limbs_text.visible = false

func _input(event):
	if event is InputEventKey:
		if event.pressed:
			match event.keycode:
				KEY_W:
					_on_w_pressed()
				KEY_S:
					_on_s_pressed()
				KEY_A:
					_on_a_pressed()
				KEY_D:
					_on_d_pressed()
	
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()

func apply_dark_fantasy_theme():
	# Dark background colors
	var bg_color = Color(0.08, 0.08, 0.12)
	var panel_color = Color(0.12, 0.12, 0.18)
	var text_color = Color(0.71, 0.63, 0.55)
	var accent_color = Color(0.18, 0.18, 0.25)
	
	# Set background color on root node
	get_viewport().transparent_bg = false
	get_viewport().msaa_2d = Viewport.MSAA_DISABLED
	get_viewport().use_hdr_2d = false
	
	# Apply theme to root Control node
	var theme = Theme.new()
	var style_box = StyleBoxFlat.new()
	style_box.bg_color = panel_color
	theme.set_stylebox("panel", "Panel", style_box)
	
	var label_color = Color(0.71, 0.63, 0.55)
	theme.set_color("font_color", "Label", label_color)
	theme.set_color("font_color", "Button", label_color)
	
	self.theme = theme

func generate_map():
	var player = simulation.get_player()
	var npcs = simulation.get_entities_by_type(simulation_script.EntityType.NPC)
	
	# Clear existing map cells
	for child in map_text.get_children():
		child.queue_free()
	
	# Viewport settings - render around player
	var viewport_radius = 10
	var start_x = 0
	var end_x = dungeon.width - 1
	var start_y = 0
	var end_y = dungeon.height - 1
	
	if player != null:
		start_x = max(0, player.position.x - viewport_radius)
		end_x = min(dungeon.width - 1, player.position.x + viewport_radius)
		start_y = max(0, player.position.y - viewport_radius)
		end_y = min(dungeon.height - 1, player.position.y + viewport_radius)
	
	# Update GridContainer columns to match viewport width
	map_text.columns = end_x - start_x + 1
	
	# Fog of war visibility radius
	var visibility_radius = 8
	
	# Create a grid of Label nodes for each cell in viewport
	for y in range(start_y, end_y + 1):
		for x in range(start_x, end_x + 1):
			var cell = dungeon.get_cell(x, y)
			var char = " "  # Default to unknown (fog of war)
			
			# Check if cell is visible (fog of war)
			var visible = false
			if player != null:
				var player_pos = dungeon_script.Position.new(player.position.x, player.position.y)
				var cell_pos = dungeon_script.Position.new(x, y)
				var distance = player_pos.distance(cell_pos)
				if distance <= visibility_radius:
					visible = true
			
			if visible:
				# Check if player is at this position
				if player != null and player.position.x == x and player.position.y == y:
					char = "@"
				# Check if any NPC is at this position
				else:
					var npc_here = false
					for npc in npcs:
						if npc.position.x == x and npc.position.y == y:
							char = "N"
							npc_here = true
							break
					if not npc_here:
						if cell == dungeon_script.CellType.FLOOR or cell == dungeon_script.CellType.CORRIDOR:
							char = "."
						elif cell == dungeon_script.CellType.WALL:
							char = "#"
						elif cell == dungeon_script.CellType.DOOR:
							char = "+"
			
			# Create a Label for this cell
			var cell_label = Label.new()
			cell_label.text = char
			cell_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			map_text.add_child(cell_label)

func update_ui():
	turn_label.text = "Turn: %d" % simulation.turn
	
	var player = simulation.get_player()
	var npcs = simulation.get_entities_by_type(simulation_script.EntityType.NPC)
	
	# Update player stats
	if player != null:
		player_hp_label.text = "Player HP: %d/%d" % [player.health.current, player.health.max]
		hp_status_label.text = "HP:      %d/%d" % [player.health.current, player.health.max]
		
		# Update survival stats
		if player.survival != null:
			var hunger_lvl = player.survival.hunger.process_turn()
			var thirst_lvl = player.survival.thirst.process_turn()
			var fatigue_lvl = player.survival.fatigue.process_turn()
			
			hunger_label.text = "Hunger:  %d/100 (%s)" % [player.survival.hunger.current, player.survival.hunger.get_level_name(hunger_lvl)]
			thirst_label.text = "Thirst:  %d/100 (%s)" % [player.survival.thirst.current, player.survival.thirst.get_level_name(thirst_lvl)]
			fatigue_label.text = "Fatigue: %d/100 (%s)" % [player.survival.fatigue.current, player.survival.fatigue.get_level_name(fatigue_lvl)]
	
	# Update NPC stats - only show if in combat (handled by update_combat_ui)
	# Don't update here to avoid showing enemy stats outside combat
	
	# Update messages
	var messages_str = ""
	for msg in simulation.get_messages():
		messages_str += msg + "\n\n"
	messages_text.text = messages_str

func add_message(msg: String):
	simulation.add_message(msg)
	update_ui()

func check_combat_collision():
	var player = simulation.get_player()
	var npcs = simulation.get_entities_by_type(simulation_script.EntityType.NPC)
	
	if player != null and not in_combat:
		for npc in npcs:
			if player.position.x == npc.position.x and player.position.y == npc.position.y:
				# Collision detected - start combat
				start_combat(npc)
				break

func start_combat(enemy):
	in_combat = true
	combat_enemy = enemy
	add_message("Combat started with %s!" % enemy.name)
	add_message("Use combat buttons to attack, defend, or flee.")
	# Update combat UI
	update_combat_ui()

func end_combat():
	in_combat = false
	combat_enemy = null
	add_message("Combat ended.")
	# Clear combat UI
	npc_hp_label.text = "No enemies nearby"
	npc_limbs_text.text = ""
	last_attack_label.text = "Last Attack: None"
	last_damage_label.text = "Last Damage: 0"
	enemy_image.texture = null

func update_combat_ui():
	var player = simulation.get_player()
	
	# Update player HP
	if player != null:
		player_hp_label.text = "Player HP: %d/%d" % [player.health.current, player.health.max]
		player_limbs_text.text = player.get_limb_status_summary()
	
	# Update enemy HP and limbs - only show if in combat
	if combat_enemy != null:
		npc_hp_label.text = "HP: %d/%d" % [combat_enemy.health.current, combat_enemy.health.max]
		npc_limbs_text.text = combat_enemy.get_limb_status_summary()
		npc_hp_label.visible = true
		npc_limbs_label.visible = true
		npc_limbs_text.visible = true
	else:
		npc_hp_label.text = ""
		npc_limbs_text.text = ""
		npc_hp_label.visible = false
		npc_limbs_label.visible = false
		npc_limbs_text.visible = false

# Movement buttons
func _on_w_pressed():
	print("W button pressed")
	
	# If in combat, don't allow movement
	if in_combat:
		add_message("Cannot move during combat!")
		return
	
	var player = simulation.get_player()
	print("Player: %s" % str(player != null))
	if player != null:
		print("Player position: %s" % str(player.position))
		var new_pos = {"x": player.position.x, "y": player.position.y - 1}
		print("Attempting to move to: %s" % str(new_pos))
		print("Calling simulation.move_entity...")
		var move_result = simulation.move_entity(player, new_pos)
		print("Move result: %s" % str(move_result))
		if move_result:
			print("Move successful, calling add_message...")
			add_message("Moved North")
			print("Calling simulation.process_turn...")
			simulation.process_turn()
			print("Checking for combat collision...")
			check_combat_collision()
			print("Calling generate_map...")
			generate_map()
		else:
			add_message("Cannot move North")
	else:
		print("Player is null!")

func _on_s_pressed():
	print("S button pressed")
	
	# If in combat, don't allow movement
	if in_combat:
		add_message("Cannot move during combat!")
		return
	
	var player = simulation.get_player()
	if player != null:
		var new_pos = {"x": player.position.x, "y": player.position.y + 1}
		print("Attempting to move to: %s" % str(new_pos))
		if simulation.move_entity(player, new_pos):
			add_message("Moved South")
			simulation.process_turn()
			check_combat_collision()
			generate_map()
		else:
			add_message("Cannot move South")
	else:
		print("Player is null!")

func _on_a_pressed():
	print("A button pressed")
	
	# If in combat, don't allow movement
	if in_combat:
		add_message("Cannot move during combat!")
		return
	
	var player = simulation.get_player()
	if player != null:
		var new_pos = {"x": player.position.x - 1, "y": player.position.y}
		print("Attempting to move to: %s" % str(new_pos))
		if simulation.move_entity(player, new_pos):
			add_message("Moved West")
			simulation.process_turn()
			check_combat_collision()
			generate_map()
		else:
			add_message("Cannot move West")
	else:
		print("Player is null!")

func _on_d_pressed():
	print("D button pressed")
	
	# If in combat, don't allow movement
	if in_combat:
		add_message("Cannot move during combat!")
		return
	
	var player = simulation.get_player()
	if player != null:
		var new_pos = {"x": player.position.x + 1, "y": player.position.y}
		print("Attempting to move to: %s" % str(new_pos))
		if simulation.move_entity(player, new_pos):
			add_message("Moved East")
			simulation.process_turn()
			check_combat_collision()
			generate_map()
		else:
			add_message("Cannot move East")
	else:
		print("Player is null!")

# Combat buttons
func _on_attack_pressed():
	if not in_combat or combat_enemy == null:
		add_message("Not in combat!")
		return
	
	# Show limb sub-menu
	combat_menu_container.visible = false
	combat_sub_menu_container.visible = true

func _on_pray_pressed():
	if not in_combat or combat_enemy == null:
		add_message("Not in combat!")
		return
	
	add_message("Pray not implemented yet.")

func _on_whisper_pressed():
	if not in_combat or combat_enemy == null:
		add_message("Not in combat!")
		return
	
	add_message("Whisper not implemented yet.")

func _on_bag_pressed():
	if not in_combat or combat_enemy == null:
		add_message("Not in combat!")
		return
	
	add_message("Bag not implemented yet.")

func _on_flee_pressed():
	if not in_combat or combat_enemy == null:
		add_message("Not in combat!")
		return
	
	var player = simulation.get_player()
	var dice_script = load("res://res/scripts/dice.gd")
	
	if player != null:
		add_message("Attempting to flee...")
		
		# Flee difficulty based on enemy health percentage
		var enemy_health_pct = combat_enemy.health.percentage()
		var difficulty = int(20 - (enemy_health_pct / 10))  # Lower health = easier flee
		
		var flee_roll = dice_script.DiceRoll.new(1, 20, player.stats.dexterity_mod())
		var result = flee_roll.roll(rng)
		
		if result.total >= difficulty:
			add_message("Flee roll: %d (total: %d)" % [result.rolls[0], result.total])
			add_message("Flee successful! (Needed %d)" % difficulty)
			last_attack_label.text = "Last Attack: Flee (Success)"
			# Remove enemy from simulation
			simulation.remove_entity(combat_enemy.id)
			end_combat()
		else:
			add_message("Flee roll: %d (total: %d)" % [result.rolls[0], result.total])
			add_message("Flee failed! (Needed %d)" % difficulty)
			last_attack_label.text = "Last Attack: Flee (Failed)"
			# Enemy attacks as penalty
			enemy_attack_turn()
		
		last_damage_label.text = "Last Damage: 0"
		update_combat_ui()
		update_ui()

# Limb attack buttons
func _on_head_pressed():
	perform_limb_attack("head")

func _on_left_arm_pressed():
	perform_limb_attack("left_arm")

func _on_right_arm_pressed():
	perform_limb_attack("right_arm")

func _on_left_leg_pressed():
	perform_limb_attack("left_leg")

func _on_right_leg_pressed():
	perform_limb_attack("right_leg")

func _on_torso_pressed():
	perform_limb_attack("torso")

func _on_back_pressed():
	# Return to main menu
	combat_menu_container.visible = true
	combat_sub_menu_container.visible = false

func perform_limb_attack(limb_name: String):
	if not in_combat or combat_enemy == null:
		return
	
	var player = simulation.get_player()
	var dice_script = load("res://res/scripts/dice.gd")
	
	if player != null:
		var attack_roll = dice_script.DiceRoll.new(1, 20, player.stats.strength_mod())
		var result = attack_roll.roll(rng)
		
		add_message("Attack roll: %d (total: %d)" % [result.rolls[0], result.total])
		
		last_attack_label.text = "Last Attack: Attack (%s)" % limb_name.replace("_", " ").capitalize()
		
		if result.is_critical:
			var damage = dice_script.DiceRoll.new(2, 6, player.stats.strength_mod())
			var dmg_result = damage.roll(rng)
			add_message("Damage roll: %d + %d = %d" % [dmg_result.rolls[0], dmg_result.rolls[1], dmg_result.total])
			combat_enemy.take_limb_damage(limb_name, dmg_result.total)
			add_message("CRITICAL HIT! You hit %s's %s for %d damage!" % [combat_enemy.name, limb_name.replace("_", " ").capitalize(), dmg_result.total])
			last_damage_label.text = "Last Damage: %d" % dmg_result.total
		elif result.total >= 15:
			var damage = dice_script.DiceRoll.new(1, 6, player.stats.strength_mod())
			var dmg_result = damage.roll(rng)
			add_message("Damage roll: %d" % dmg_result.total)
			combat_enemy.take_limb_damage(limb_name, dmg_result.total)
			add_message("You hit %s's %s for %d damage!" % [combat_enemy.name, limb_name.replace("_", " ").capitalize(), dmg_result.total])
			last_damage_label.text = "Last Damage: %d" % dmg_result.total
		else:
			add_message("Your attack missed!")
			last_damage_label.text = "Last Damage: 0"
		
		# Check if enemy died
		if combat_enemy.health.current <= 0:
			add_message("%s has been defeated!" % combat_enemy.name)
			simulation.remove_entity(combat_enemy.id)
			end_combat()
		else:
			# Enemy attacks back
			enemy_attack_turn()
		
		# Return to main menu after attack
		combat_menu_container.visible = true
		combat_sub_menu_container.visible = false
		
		update_combat_ui()
		update_ui()

func enemy_attack_turn():
	if combat_enemy == null:
		return
	
	var player = simulation.get_player()
	var dice_script = load("res://res/scripts/dice.gd")
	
	if player != null:
		# Enemy randomly targets a limb
		var limbs = ["head", "left_arm", "right_arm", "left_leg", "right_leg", "torso"]
		var target_limb = limbs[randi() % limbs.size()]
		
		var attack_roll = dice_script.DiceRoll.new(1, 20, 0)
		var result = attack_roll.roll(rng)
		
		add_message("%s attack roll: %d (total: %d)" % [combat_enemy.name, result.rolls[0], result.total])
		
		if result.is_critical:
			var damage = dice_script.DiceRoll.new(2, 6, 0)
			var dmg_result = damage.roll(rng)
			add_message("Damage roll: %d + %d = %d" % [dmg_result.rolls[0], dmg_result.rolls[1], dmg_result.total])
			player.take_limb_damage(target_limb, dmg_result.total)
			add_message("CRITICAL HIT! %s hits your %s for %d damage!" % [combat_enemy.name, target_limb.replace("_", " ").capitalize(), dmg_result.total])
		elif result.total >= 15:
			var damage = dice_script.DiceRoll.new(1, 6, 0)
			var dmg_result = damage.roll(rng)
			add_message("Damage roll: %d" % dmg_result.total)
			player.take_limb_damage(target_limb, dmg_result.total)
			add_message("%s hits your %s for %d damage!" % [combat_enemy.name, target_limb.replace("_", " ").capitalize(), dmg_result.total])
		else:
			add_message("%s's attack missed!" % combat_enemy.name)
		
		# Check if player died
		if player.health.current <= 0:
			add_message("You have been defeated!")
			end_combat()
