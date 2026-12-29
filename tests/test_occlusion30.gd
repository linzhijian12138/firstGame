extends SceneTree

const APPLE = Vector2i(-4,1)
const SIGN = Vector2i(-1,-2)
const LOW = Vector2i(5,0)
const ADJACENT = Vector2i(5,-1)
const SPAWN = Vector2(576,364)
var checks := 0
var failures: Array[String] = []
var actor: CharacterBody2D
var map: TileMapLayer
var sprite: AnimatedSprite2D
var hz:float

func check(value: bool, message: String):
	checks+=1
	if not value:
		failures.append(message)
		if failures.size()<=12: printerr("FAIL ",message," opacity ",map._opacity)

func alpha(p:Vector2i)->float:
	return map._opacity.get(p,1.0)

func wait_for(seconds: float) -> void:
	for n in ceili(hz*seconds):
		await process_frame

func at(p:Vector2) -> void:
	actor.position=p
	await wait_for(0.33)

func _initialize():
	call_deferred("run")

func run():
	if not ProjectSettings.globalize_path("user://").contains("/check/save-"):
		quit(3)
		return
	hz=Engine.get_frames_per_second()
	hz=OS.get_cmdline_user_args()[0].to_float()
	var main: Node=load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene=main
	actor=main.get_node("Player")
	map=main.get_node("Map/Decorations")
	sprite=actor.get_node("AnimatedSprite2D")
	check(map.player==actor,"scene reference")
	check(main.y_sort_enabled and map.y_sort_enabled and map.get_parent().y_sort_enabled,"nested y sort")
	check(main.get_node("Map/Paths").z_index<0 and main.get_node("Map/Ground").z_index<0,"floor below decorations")
	var count:=map.get_used_cells().size()
	var initial:=map.get_tile_map_data_as_array()
	await at(SPAWN)
	check(map._opacity.is_empty(),"no spawn fade")
	await at(Vector2(96,244))
	check(map._opacity.is_empty(),"standing directly in front")
	actor.position=Vector2(96,140)
	await wait_for(0.08)
	check(alpha(APPLE)>0.4 and alpha(APPLE)<1.0,"gradual reveal")
	var partial:=alpha(APPLE)
	actor.position=Vector2(270,140)
	await process_frame
	check(alpha(APPLE)>partial,"reverses out early")
	actor.position=Vector2(96,140)
	await wait_for(0.23)
	check(map._opacity.size()==1 and is_equal_approx(alpha(APPLE),0.4),"only occluding apple")
	check(is_equal_approx(alpha(LOW),1),"second copy shares tile yet stays solid")
	check(map.tile_set.get_source(0).get_tile_data(Vector2i.ZERO,0).modulate.a==1.0,"resource not changed")
	check(map.modulate.a==1 and actor.modulate.a==1 and sprite.modulate.a==1,"player and map unaffected")
	await wait_for(0.4)
	check(map._opacity.size()==1 and is_equal_approx(alpha(APPLE),0.4),"steady while behind")
	Input.action_press("move_down")
	await wait_for(0.45)
	check(abs(actor.position.y-182)<0.25 and actor.get_slide_collision_count()>0,"trunk still solid while faded")
	check(is_equal_approx(alpha(APPLE),0.4),"no flicker against trunk")
	Input.action_release("move_down")
	await at(Vector2(96,244))
	check(map._opacity.is_empty(),"front restored")
	await at(Vector2(222,182))
	check(alpha(APPLE)==1.0,"texture whitespace beside tree")
	await at(Vector2(672,162))
	check(map._opacity.size()==1 and is_equal_approx(alpha(SIGN),0.4),"sign")
	await at(Vector2(171,391))
	check(map._opacity.is_empty(),"minor overlaps from two fence segments")
	await at(Vector2(576,510))
	check(map._opacity.is_empty(),"rock only covers feet")
	await at(Vector2(1056,466))
	check(map._opacity.size()==1 and is_equal_approx(alpha(LOW),0.4),"minor overlap only on adjacent tree")
	await at(Vector2(1096,466))
	check(map._opacity.size()==2 and is_equal_approx(alpha(LOW),0.4) and is_equal_approx(alpha(ADJACENT),0.4),"overlapping canopies")
	await at(Vector2(1000,480))
	check(map._opacity.size()==1 and is_equal_approx(alpha(LOW),0.4),"only one remains")
	await at(SPAWN)
	check(map._opacity.is_empty(),"all restored")
	var cell:=Vector2i(2,1)
	var old_uv:=map.get_cell_atlas_coords(cell)
	map.set_cell(cell,0,Vector2i(0,0))
	await at(Vector2(672,402))
	check(is_equal_approx(alpha(cell),0.4) and map._opacity.size()==1,"newly painted tree")
	map.erase_cell(cell)
	await wait_for(0.2)
	check(not map._opacity.has(cell),"clean up an erased tile")
	map.set_cell(cell,0,old_uv)
	await at(SPAWN)
	check(map.get_used_cells().size()==count,"map cells intact")
	map.occluded_opacity=0.6
	map.fade_duration=0.3
	await at(Vector2(96,140))
	check(is_equal_approx(alpha(APPLE),0.6),"user controlled opacity")
	await at(SPAWN)
	check(map._opacity.is_empty(),"fade out to fully solid")
	print("Coverage at ",hz," FPS: checks ",checks," failed ",failures.size())
	quit(0 if failures.is_empty() else 1)
