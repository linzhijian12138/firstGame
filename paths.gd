extends RefCounted

# 单次扫描只认地图、墙、家具，不把玩家或另一个 NPC 烘进导航。
# 每帧分批取样，之后来回进屋直接复用。格子比脚底略宽，禁止斜切墙角。
var grid := AStarGrid2D.new()
var query := PhysicsShapeQueryParameters2D.new()
var cursor := 0
var ready := false
var pitch := 12
var inside := false
var skip: Array[RID] = []

func _init(home: bool, villagers: Array) -> void:
	inside = home
	pitch = 12 if home else 20
	grid.region = Rect2i(390,43,412,160) if home else Rect2i(-54,-26,167,90)
	grid.cell_size = Vector2.ONE * pitch
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var shape := CapsuleShape2D.new()
	shape.height = 44
	shape.radius = 13
	query.shape = shape
	query.collision_mask = 1
	for npc in villagers:
		skip.append(npc.get_rid())
	query.exclude = skip

func reserve_walk(start: Vector2, finish: Vector2, clearance: float) -> void:
	# 给在固定范围来回走动的角色留出整条路线，避免只记录启动那一刻的位置。
	var bounds := Rect2(start,finish-start).abs().grow(clearance)
	var first := Vector2i((bounds.position/pitch).floor())
	var last := Vector2i((bounds.end/pitch).ceil())
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var cell := Vector2i(x,y)
			var pos := Vector2(cell*pitch)
			if grid.is_in_boundsv(cell) and pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,start,finish)) <= clearance:
				grid.set_point_solid(cell)

func scan(space: PhysicsDirectSpaceState2D, room: Node2D) -> void:
	if ready or (inside and not room):
		return
	var region := grid.region
	var end := mini(cursor + 2400, region.get_area())
	for i in range(cursor,end):
		var cell := region.position + Vector2i(i % region.size.x, floori(i/float(region.size.x)))
		if grid.is_point_solid(cell):
			continue
		var pos := Vector2(cell*pitch)
		if inside and not Geometry2D.is_point_in_polygon(room.to_local(pos),room.floor_shape.polygon):
			grid.set_point_solid(cell)
			continue
		query.transform = Transform2D(PI/2.0,pos)
		grid.set_point_solid(cell,not space.intersect_shape(query,1).is_empty())
	cursor = end
	ready = cursor == region.get_area()

func nearest(point: Vector2) -> Vector2i:
	var center := Vector2i((point/pitch).round())
	var nearest_id := center
	var best := INF
	for r in range(15):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y)) != r:
					continue
				var cell := center + Vector2i(x,y)
				if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
					continue
				var distance := Vector2(cell*pitch).distance_squared_to(point)
				if distance < best:
					best = distance
					nearest_id = cell
		if best < pow(r*pitch,2):
			break
	return nearest_id

func route(from: Vector2, goal: Vector2) -> PackedVector2Array:
	var a := nearest(from)
	var b := nearest(goal)
	return grid.get_point_path(a,b)
