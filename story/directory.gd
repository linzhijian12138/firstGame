extends CanvasLayer

const UI=preload("res://ui.gd")
var job
var card
var office:=false
var marker
const People = preload("res://story/people.gd")
const FACES={"龙师傅":4,"大老吴":5,"柚子":9,"玛茜":6,"驴踢":3,"诊所":2,"前台":7}
const ROOMS={"hr":"前台","desk":"工位 07","file":"器材架","box":"返修箱","out":"电梯"}
var last_target

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=14
	hide()

func _process(_dt):
	if get_tree().paused:hide()

func locate(world:Vector2)->Vector2:
	if office:return Vector2(469,292)+(world-job.HALL)*Vector2(898.0/2304.0,464.0/1296.0)
	return Vector2(71,92)+(world+Vector2(1152,648))*Vector2(786.0/3456.0,420.0/1944.0)

func draw_map():
	var goal=job.destination() if job.q.stage!=job.q.Stage.DONE and (job.q.stage!=job.q.Stage.SEARCH or job.q.tracked!="") else null
	# 内存条仍需要根据路灯和果丛自己找，不在地图上剧透。
	if job.q.tracked=="ram" and job.q.clinic_step==job.q.BURIED and not job.inside:goal=null
	if not is_instance_valid(card) or office!=job.inside or goal!=last_target:
		last_target=goal
		UI.clear(self)
		office=job.inside
		card=UI.panel(self,Rect2(107,53,938,543),"173345")
		UI.label(card,Rect2(29,15,870,44),"流影传媒    /    三楼" if office else "松风镇    /    通勤图",24,UI.GOLD)
		UI.label(card,Rect2(561,18,345,39),"橙点是你　·　金色是目标　·　松开 M 收起",17,UI.PAPER,true)
		var photo:=TextureRect.new()
		photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		photo.texture=preload("res://assets/town/floor.png") if office else preload("res://assets/town/riverside.png")
		UI.attach(photo,card,Rect2(20,60,898,464) if office else Rect2(71,92,786,420))
		if office:
			for key in ROOMS:tag(ROOMS[key],job.places[key])
		else:
			for key in ["cpu","psu","gpu","shop","yuzu"]:tag({"cpu":"龙师傅","psu":"大老吴","yuzu":"柚子","gpu":"玛茜","shop":"便利店"}[key],job.hub.places[key])
			for row in [[job.house.HOME_NAME,job.house.doorstep],["流影传媒",job.places.door],["驴踢",job.q.lvti],["诊所",job.q.clinic_door],["锦鲤池",job.q.pickups.case],["回收箱",job.q.pickups.cooler]]:
				tag(row[0],row[1])
		marker=UI.fill(card,Rect2(0,0,18,18),"291d3b")
		UI.fill(marker,Rect2(3,3,12,12),"ff7136")
		UI.fill(marker,Rect2(5,5,4,4),"fffbd4")
	marker.position=locate(job.hero.global_position).round()-Vector2(9,9)

func tag(caption:String,spot:Node2D):
	var pt:=locate(spot.global_position).round()
	var face=FACES.get(caption,-1)
	var active=spot==last_target
	var w=caption.length()*18+18+(30 if face!=-1 else 0)
	var pos=pt-Vector2(w*.5,39)
	if caption=="回收箱":pos.x+=14
	UI.fill(card,Rect2(pt-Vector2(3,10),Vector2(6,12)),UI.GOLD)
	UI.fill(card,Rect2(pos-Vector2(2,2),Vector2(w+4,34)),"5f412b" if active else "102638")
	var plate=UI.fill(card,Rect2(pos,Vector2(w,30)),UI.GOLD if active else "1c3048")
	if face!=-1:
		var picture=TextureRect.new()
		picture.texture=People.face(face)
		picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		UI.attach(picture,plate,Rect2(3,0,28,28))
		if face==People.YUZU:picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var inset=27 if face!=-1 else 0
	UI.label(plate,Rect2(inset,0,w-inset,29),caption,16,"4d2530" if active else UI.PAPER,true)
