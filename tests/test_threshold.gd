extends SceneTree

var map: TileMapLayer
var actor: CharacterBody2D
var sprite: AnimatedSprite2D
var failed := 0
var checks := 0

func _initialize():
	call_deferred("run")

func test(ok:bool, name:String):
	checks += 1
	if not ok:
		failed += 1
		print("FAILED ",name," alphas ",map._opacity)

func counts():
	var actor_img:=sprite.sprite_frames.get_frame_texture(sprite.animation,sprite.frame).get_image()
	var atlases={}
	for id in 3:atlases[id]=map.tile_set.get_source(id).texture.get_image()
	var tl:=map.to_local(sprite.global_position).round()-Vector2(actor_img.get_size())/2
	var total:=0
	var hits:={}
	for y in actor_img.get_height():
		for x in actor_img.get_width():
			if actor_img.get_pixel(actor_img.get_width()-1-x if sprite.flip_h else x,y).a<=0.5:continue
			total+=1
			for cell in map.get_used_cells():
				var base:=map.map_to_local(cell)
				if base.y<=map.to_local(actor.global_position).y:continue
				var source_id=map.get_cell_source_id(cell)
				var source=map.tile_set.get_source(source_id)
				var rect=source.get_tile_texture_region(map.get_cell_atlas_coords(cell))
				var pt:Vector2i=Vector2i(tl+Vector2(x,y)-base)+rect.size/2+map.get_cell_tile_data(cell).texture_origin
				if not Rect2i(Vector2i.ZERO,rect.size).has_point(pt):continue
				var uv:Vector2i=rect.position+pt
				var atlas=atlases[source_id]
				if atlas.get_pixelv(uv).a>0.5:hits[cell]=hits.get(cell,0)+1
	return [total,hits]

func sample(point:Vector2, name:String) -> void:
	actor.position=point
	for i in 13:await process_frame
	var result=counts()
	print(name," ",point," pixels ",result," alpha ",map._opacity)
	for cell in map.get_used_cells():
		var should_fade:bool=result[1].get(cell,0)*100 > result[0]*30
		test(is_equal_approx(map._opacity.get(cell,1.0),0.4 if should_fade else 1.0), name+str(cell))

func run():
	if not ProjectSettings.globalize_path("user://").contains("/check/save-"):
		quit(3)
		return
	var main=load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene=main
	map=main.get_node("Map/Decorations")
	actor=main.get_node("Player")
	sprite=actor.get_node("AnimatedSprite2D")
	actor.set_physics_process(false)
	sprite.pause()
	test(map.occlusion_threshold==30,"default percentage")
	await sample(Vector2(576,510),"stone")
	await sample(Vector2(576,514),"stone2")
	await sample(Vector2(171,391),"fence")
	await sample(Vector2(96,140),"apple")
	await sample(Vector2(1056,466),"tree")
	await sample(Vector2(1088,470),"two trees")
	await sample(Vector2(96,244),"front")
	await sample(Vector2(672,162),"sign")
	sprite.play("walk_right")
	sprite.pause()
	sprite.frame=3
	sprite.flip_h=true
	await sample(Vector2(168,140),"flip")
	sprite.flip_h=false
	await sample(Vector2(168,140),"walk")
	# Exact boundary: synthetic 10-pixel character straddling the edge of a real tile.
	var cell:=Vector2i(-4,1)
	var base:=map.map_to_local(cell)
	var atlas:Image=map.tile_set.get_source(0).texture.get_image()
	var uv:=map.get_cell_atlas_coords(cell)*Vector2i(48,64)
	var origin:=Vector2i(base)-Vector2i(24,52)
	var tl:=origin+Vector2i(4,3)
	actor.position=map.to_global(tl+Vector2i(12,28))
	var inside:=[]
	var outside:=[]
	for x in 24:
		for y in 24:
			var pixel:=Vector2i(x,y)
			if atlas.get_pixelv(uv+tl-origin+pixel).a>0.5:inside.append(pixel)
			else:outside.append(pixel)
	for n in [2,3,4,3]:
		var img:=Image.create(24,24,false,Image.FORMAT_RGBA8)
		for j in 10:img.set_pixelv(inside[j] if j<n else outside[j],Color.WHITE)
		var frames:=SpriteFrames.new()
		frames.add_frame("default",ImageTexture.create_from_image(img))
		sprite.sprite_frames=frames
		sprite.animation="default"
		await sample(actor.position,"exact %d/10"%n)
		test(map._opacity.has(cell)==(n>3),"boundary "+str(n))
	print("Threshold checks ",checks," failures ",failed)
	quit(1 if failed else 0)
