extends Node

# Cell types for dungeon generation
enum CellType {
	WALL,
	FLOOR,
	DOOR,
	CORRIDOR
}

# Position in 2D grid
class Position:
	var x: int
	var y: int

	func _init(x: int, y: int):
		self.x = x
		self.y = y

	func distance(other: Position) -> float:
		var dx = (x - other.x) as float
		var dy = (y - other.y) as float
		return sqrt(dx * dx + dy * dy)

# Rectangle in dungeon grid
class Rect:
	var x: int
	var y: int
	var width: int
	var height: int

	func _init(x: int, y: int, width: int, height: int):
		self.x = x
		self.y = y
		self.width = width
		self.height = height

	func center() -> Position:
		return Position.new(x + width / 2, y + height / 2)

	func intersects(other: Rect) -> bool:
		return x < other.x + other.width and x + width > other.x and y < other.y + other.height and y + height > other.y

	func contains(pos: Position) -> bool:
		return pos.x >= x and pos.x < x + width and pos.y >= y and pos.y < y + height

# Room in dungeon
class Room:
	var rect: Rect
	var connected: Array = []

	func _init(rect: Rect):
		self.rect = rect

	func center() -> Position:
		return rect.center()

	func add_connection(pos: Position):
		connected.append(pos)

# Dungeon structure
class DungeonData:
	var width: int
	var height: int
	var grid: Array = []
	var rooms: Array = []

	func _init():
		width = 0
		height = 0

	func get_cell(x: int, y: int):
		if x >= 0 and x < width and y >= 0 and y < height:
			return grid[y][x]
		return null

	func set_cell(x: int, y: int, cell_type):
		if x >= 0 and x < width and y >= 0 and y < height:
			grid[y][x] = cell_type

	func is_walkable(x: int, y: int) -> bool:
		var cell = get_cell(x, y)
		return cell == CellType.FLOOR or cell == CellType.CORRIDOR or cell == CellType.DOOR

# BSP Dungeon Generator
class BspGenerator:
	var min_room_size: int = 6
	var max_room_size: int = 12
	var split_horizontal: bool = true
	var rng: RandomNumberGenerator

	func _init(min_room_size: int = 6, max_room_size: int = 12, seed: int = 0):
		self.min_room_size = min_room_size
		self.max_room_size = max_room_size
		rng = RandomNumberGenerator.new()
		if seed != 0:
			rng.seed = seed

	func generate(width: int, height: int) -> DungeonData:
		var dungeon = DungeonData.new()
		dungeon.width = width
		dungeon.height = height
		for y in range(height):
			var row = []
			for x in range(width):
				row.append(CellType.WALL)
			dungeon.grid.append(row)
		
		var root_rect = Rect.new(1, 1, width - 2, height - 2)
		
		var rooms = partition(root_rect)
		
		for room in rooms:
			carve_room(dungeon, room)
		
		connect_rooms(dungeon, rooms)
		
		dungeon.rooms = rooms
		return dungeon

	func partition(rect: Rect) -> Array:
		var rooms = []
		
		if rect.width < min_room_size * 2 or rect.height < min_room_size * 2:
			var room_rect = create_room_in_rect(rect)
			rooms.append(Room.new(room_rect))
			return rooms
		
		var split_horizontal = false
		if rect.width > rect.height * 2:
			split_horizontal = true
		elif rect.height > rect.width * 2:
			split_horizontal = false
		else:
			split_horizontal = rng.randi() % 2 == 0
		
		if split_horizontal:
			var split_y = rng.randi_range(rect.y + min_room_size, rect.y + rect.height - min_room_size)
			var top = Rect.new(rect.x, rect.y, rect.width, split_y - rect.y)
			var bottom = Rect.new(rect.x, split_y, rect.width, rect.y + rect.height - split_y)
			rooms.append_array(partition(top))
			rooms.append_array(partition(bottom))
		else:
			var split_x = rng.randi_range(rect.x + min_room_size, rect.x + rect.width - min_room_size)
			var left = Rect.new(rect.x, rect.y, split_x - rect.x, rect.height)
			var right = Rect.new(split_x, rect.y, rect.x + rect.width - split_x, rect.height)
			rooms.append_array(partition(left))
			rooms.append_array(partition(right))
		
		return rooms

	func create_room_in_rect(rect: Rect) -> Rect:
		var min_w = min(min_room_size, rect.width)
		var max_w = max(min_room_size, min(max_room_size, rect.width - 2))
		var min_h = min(min_room_size, rect.height)
		var max_h = max(min_room_size, min(max_room_size, rect.height - 2))
		
		var room_width = rng.randi_range(min_w, max_w)
		var room_height = rng.randi_range(min_h, max_h)
		
		var x = rng.randi_range(rect.x, rect.x + rect.width - room_width - 1)
		var y = rng.randi_range(rect.y, rect.y + rect.height - room_height - 1)
		
		return Rect.new(x, y, room_width, room_height)

	func carve_room(dungeon: DungeonData, room: Room):
		for x in range(room.rect.x, room.rect.x + room.rect.width):
			for y in range(room.rect.y, room.rect.y + room.rect.height):
				if x >= 0 and x < dungeon.width and y >= 0 and y < dungeon.height:
					dungeon.grid[y][x] = CellType.FLOOR

	func connect_rooms(dungeon: DungeonData, rooms: Array):
		for i in range(rooms.size() - 1):
			var room1 = rooms[i]
			var room2 = rooms[i + 1]
			
			var center1 = room1.center()
			var center2 = room2.center()
			
			if rng.randi() % 2 == 0:
				carve_h_corridor(dungeon, center1.x, center2.x, center1.y)
				carve_v_corridor(dungeon, center1.y, center2.y, center2.x)
			else:
				carve_v_corridor(dungeon, center1.y, center2.y, center1.x)
				carve_h_corridor(dungeon, center1.x, center2.x, center2.y)
			
			room1.add_connection(center1)
			room2.add_connection(center2)

	func carve_h_corridor(dungeon: DungeonData, x1: int, x2: int, y: int):
		var start = min(x1, x2)
		var end = max(x1, x2)
		
		for x in range(start, end + 1):
			if x >= 0 and x < dungeon.width and y >= 0 and y < dungeon.height:
				dungeon.grid[y][x] = CellType.CORRIDOR

	func carve_v_corridor(dungeon: DungeonData, y1: int, y2: int, x: int):
		var start = min(y1, y2)
		var end = max(y1, y2)
		
		for y in range(start, end + 1):
			if x >= 0 and x < dungeon.width and y >= 0 and y < dungeon.height:
				dungeon.grid[y][x] = CellType.CORRIDOR

# Cellular Automata Dungeon Generator
class CellularAutomataGenerator:
	var initial_wall_chance: float = 0.45
	var smoothing_iterations: int = 4
	var floor_threshold: int = 4
	var rng: RandomNumberGenerator

	func _init(initial_wall_chance: float = 0.45, smoothing_iterations: int = 4, floor_threshold: int = 4, seed: int = 0):
		self.initial_wall_chance = initial_wall_chance
		self.smoothing_iterations = smoothing_iterations
		self.floor_threshold = floor_threshold
		rng = RandomNumberGenerator.new()
		if seed != 0:
			rng.seed = seed

	func generate(width: int, height: int) -> DungeonData:
		var dungeon = DungeonData.new()
		dungeon.width = width
		dungeon.height = height
		for y in range(height):
			var row = []
			for x in range(width):
				row.append(CellType.WALL)
			dungeon.grid.append(row)
		
		# Random initialization
		for y in range(1, height - 1):
			for x in range(1, width - 1):
				if rng.randf() < initial_wall_chance:
					dungeon.grid[y][x] = CellType.WALL
				else:
					dungeon.grid[y][x] = CellType.FLOOR
		
		add_border(dungeon)
		
		# Smoothing iterations
		for i in range(smoothing_iterations):
			smooth(dungeon)
		
		find_floor_regions(dungeon)
		
		return dungeon

	func smooth(dungeon: DungeonData):
		var new_grid = []
		for y in range(dungeon.height):
			var row = []
			for x in range(dungeon.width):
				row.append(dungeon.grid[y][x])
			new_grid.append(row)
		
		for y in range(1, dungeon.height - 1):
			for x in range(1, dungeon.width - 1):
				var wall_neighbors = count_wall_neighbors(dungeon, x, y)
				var current = dungeon.grid[y][x]
				
				if current == CellType.WALL:
					if wall_neighbors < 2:
						new_grid[y][x] = CellType.FLOOR
				else:
					if wall_neighbors > floor_threshold:
						new_grid[y][x] = CellType.WALL
		
		dungeon.grid = new_grid

	func count_wall_neighbors(dungeon: DungeonData, x: int, y: int) -> int:
		var count = 0
		
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				
				var nx = x + dx
				var ny = y + dy
				
				if nx < 0 or nx >= dungeon.width or ny < 0 or ny >= dungeon.height:
					count += 1
				elif dungeon.grid[ny][nx] == CellType.WALL:
					count += 1
		
		return count

	func add_border(dungeon: DungeonData):
		for x in range(dungeon.width):
			dungeon.grid[0][x] = CellType.WALL
			dungeon.grid[dungeon.height - 1][x] = CellType.WALL
		
		for y in range(dungeon.height):
			dungeon.grid[y][0] = CellType.WALL
			dungeon.grid[y][dungeon.width - 1] = CellType.WALL

	func find_floor_regions(dungeon: DungeonData):
		var visited = []
		for y in range(dungeon.height):
			var row = []
			for x in range(dungeon.width):
				row.append(false)
			visited.append(row)
		
		for y in range(1, dungeon.height - 1):
			for x in range(1, dungeon.width - 1):
				if dungeon.grid[y][x] == CellType.FLOOR and not visited[y][x]:
					var region = flood_fill(dungeon, x, y, visited)
					if region.width > 3 and region.height > 3:
						dungeon.rooms.append(Room.new(region))

	func flood_fill(dungeon: DungeonData, start_x: int, start_y: int, visited: Array) -> Rect:
		var min_x = start_x
		var max_x = start_x
		var min_y = start_y
		var max_y = start_y
		
		var stack = [[start_x, start_y]]
		visited[start_y][start_x] = true
		
		while stack.size() > 0:
			var current = stack.pop_back()
			var x = current[0]
			var y = current[1]
			
			min_x = min(min_x, x)
			max_x = max(max_x, x)
			min_y = min(min_y, y)
			max_y = max(max_y, y)
			
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					
					var nx = x + dx
					var ny = y + dy
					
					if nx > 0 and nx < dungeon.width - 1 and ny > 0 and ny < dungeon.height - 1:
						if not visited[ny][nx] and dungeon.grid[ny][nx] == CellType.FLOOR:
							visited[ny][nx] = true
							stack.append([nx, ny])
		
		return Rect.new(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
