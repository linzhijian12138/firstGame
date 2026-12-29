extends TileMapLayer

@export var player: CharacterBody2D
## 单个物体遮住的人物像素比例超过这个百分比时，物体才会变淡。
@export_range(0, 100, 1, "suffix:%") var occlusion_threshold := 30
## 遮住人物时物体的不透明度。数值越低，人物越清楚。
@export_range(0.1, 0.9, 0.05) var occluded_opacity := 0.4
## 淡入或恢复原色需要的秒数。
@export_range(0.05, 0.5, 0.01) var fade_duration := 0.15

@onready var _sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
var _opacity: Dictionary[Vector2i, float] = {}
var _masks: Dictionary[Texture2D, BitMap] = {}
var _actor_rect: Rect2i
var _actor_mask: BitMap
var _threshold_pixels: float


func _process(delta: float) -> void:
	# 在装饰层的本地坐标中，人物和瓦片都是 1 单位对应 1 个原画像素。
	var frame := _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	_actor_mask = _mask(frame)
	_actor_rect = _sprite_rect(_sprite, frame)
	# 只统计当前动画帧里的人物像素，透明留白不计入总面积。
	_threshold_pixels = _actor_mask.get_true_bit_count() * occlusion_threshold / 100.0
	var feet_y := to_local(player.global_position).y
	var step := delta * (1.0 - occluded_opacity) / fade_duration
	var next_opacity: Dictionary[Vector2i, float] = {}

	# NPC 和树木共用同一套遮挡判断，只改变精灵本身的透明度。
	for sprite: AnimatedSprite2D in get_tree().get_nodes_in_group(&"occluding_sprites"):
		var target := 1.0
		if sprite.is_visible_in_tree() and (_sprite.z_index < sprite.z_index or sprite.get_parent().global_position.y > player.global_position.y):
			var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
			if _covers_player(texture, _sprite_rect(sprite, texture), Vector2i.ZERO, sprite.flip_h):
				target = occluded_opacity
		sprite.self_modulate.a = move_toward(sprite.self_modulate.a, target, step)

	# NPC 可以随玩家进屋，先更新其透明度，避免把门外遮挡时的半透明状态带到沙发上。
	if Travel.indoors:
		_update_furnishings(step, frame.get_size())
		return
	for cell in get_used_cells():
		var target := 1.0
		var base := map_to_local(cell)
		# Y 排序以脚底和物体落地点为准。只有画在人物前面的格子才会遮挡。
		if base.y > feet_y and _tile_covers_player(cell, base):
			target = occluded_opacity
		var previous: float = _opacity.get(cell, 1.0)
		# 恢复到 1.0 的那一帧也要交给渲染器，下一帧才移出更新列表。
		if target < 1.0 or previous < 1.0:
			var alpha := move_toward(previous, target, step)
			next_opacity[cell] = target if is_equal_approx(alpha, target) else alpha

	if next_opacity != _opacity:
		_opacity = next_opacity
		notify_runtime_tile_data_update()


# 家具按遮挡顺序排列。只把玩家插到两层之间，避免走动时把后墙画到桌子上。
func _update_furnishings(step: float, frame_size: Vector2) -> void:
	var half := frame_size * 0.5
	var foreground := false
	for body: StaticBody2D in get_tree().get_nodes_in_group(&"home_objects"):
		var relative := player.global_position - body.global_position
		if absf(relative.x) > 900 or absf(relative.y) > 600:
			body.z_index = 1 if foreground else -1
			continue
		var art: Sprite2D = body.get_node("Art")
		var target := 1.0
		if _sprite.z_index == 0 and (foreground or relative.y < absf(relative.x) * 0.5):
			var origin := art.to_local(_sprite.global_position)
			var ratio := _sprite.global_scale / art.global_scale
			if art.get_rect().intersects(Rect2(origin - half * ratio, frame_size * ratio)):
				foreground = true
				if _hides_actor(art, origin, half, ratio):
					target = occluded_opacity
		body.z_index = 1 if foreground else -1
		art.self_modulate.a = move_toward(art.self_modulate.a, target, step)


func _hides_actor(art: Sprite2D, origin: Vector2, half: Vector2, ratio: Vector2) -> bool:
	var hits := 0
	for y in _actor_mask.get_size().y:
		for x in _actor_mask.get_size().x:
			if not _actor_mask.get_bit(x, y):
				continue
			var offset := Vector2(x + 0.5, y + 0.5) - half
			if _sprite.flip_h:
				offset.x = -offset.x
			if art.is_pixel_opaque(origin + offset * ratio):
				hits += 1
				if hits > _threshold_pixels:
					return true
	return false


func _sprite_rect(sprite: AnimatedSprite2D, frame: Texture2D) -> Rect2i:
	var top_left := to_local(sprite.global_position) - frame.get_size() * 0.5
	return Rect2i(Vector2i(top_left.round()), Vector2i(frame.get_size()))


func _tile_covers_player(cell: Vector2i, base: Vector2) -> bool:
	var source := tile_set.get_source(get_cell_source_id(cell)) as TileSetAtlasSource
	if source == null:
		return false
	var region := source.get_tile_texture_region(get_cell_atlas_coords(cell))
	var origin := base - Vector2(region.size) * 0.5 - Vector2(get_cell_tile_data(cell).texture_origin)
	return _covers_player(source.texture, Rect2i(Vector2i(origin), region.size), region.position)


func _covers_player(texture: Texture2D, rect: Rect2i, offset: Vector2i, flipped := false) -> bool:
	var overlap := _actor_rect.intersection(rect)
	if overlap.get_area() <= _threshold_pixels:
		return false

	# 只比较重叠区里的实心像素，忽略树影和透明留白。
	var mask := _mask(texture)
	var hits := 0
	for y in range(overlap.position.y, overlap.end.y):
		for x in range(overlap.position.x, overlap.end.x):
			var point := Vector2i(x, y)
			var pixel := point - _actor_rect.position
			if _sprite.flip_h:
				pixel.x = _actor_rect.size.x - 1 - pixel.x
			var other := point - rect.position
			if flipped:
				other.x = rect.size.x - 1 - other.x
			if _actor_mask.get_bitv(pixel) and mask.get_bitv(offset + other):
				hits += 1
				if hits > _threshold_pixels:
					return true
	return false


func _mask(texture: Texture2D) -> BitMap:
	if not _masks.has(texture):
		var mask := BitMap.new()
		mask.create_from_image_alpha(texture.get_image(), 0.5)
		_masks[texture] = mask
	return _masks[texture]


# 只修改运行时的单格数据，同一张图画出的其他树仍保持原色。
func _use_tile_data_runtime_update(coords: Vector2i) -> bool:
	return _opacity.has(coords)


func _tile_data_runtime_update(coords: Vector2i, tile_data: TileData) -> void:
	tile_data.modulate.a *= _opacity[coords]
