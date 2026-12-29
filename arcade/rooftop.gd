extends "res://arcade/sculpt.gd"
const Fighter=preload("res://arcade/figure.gd")
const UI=preload("res://ui.gd")
var camera:=Camera3D.new()
var fighters:=[]
var flash:=OmniLight3D.new()
var stage_time:=0.
var deck:ShaderMaterial
var aim:=Vector3.ZERO
var preview_state:={"pose":"idle","move":-1,"amount":0.,"walking":false,"y":0.,"dash":0,"age":0,"parry":0,"flare":0,"ink":0,"stun":0,"od":false}

func _ready() -> void:
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("2a2554")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e8ddff")
	env.ambient_light_energy=.54
	var environment:=WorldEnvironment.new()
	environment.environment=env
	add_child(environment)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=6.48
	camera.current=true
	add_child(camera)
	_light(Vector3(3.5,5.5,4),"ffe5bf",1.18)
	_light(Vector3(-3,3,2),"a8baff",.48)
	_light(Vector3(-1,2,-4),"ff769c",1.86)
	flash.omni_range=3.9
	add_child(flash)
	_flash_off()
	_sky()
	_roof()
	_position_camera(0,0)

func _light(from:Vector3,tint:String,brightness:float) -> void:
	var sun:=DirectionalLight3D.new()
	add_child(sun)
	sun.position=from
	sun.look_at(Vector3.ZERO)
	sun.light_color=Color(tint)
	sun.light_energy=brightness
	sun.light_specular=.26

func _flash_off() -> void:
	flash.light_energy=0.

func _shader(source:String) -> ShaderMaterial:
	var s:=Shader.new()
	s.code=source
	var mat:=ShaderMaterial.new()
	mat.shader=s
	return mat

func _sky() -> void:
	# 远处保留冷色剪影。霓虹和路灯用自发光，近处的招式灯不改变天际线。
	var backdrop:=piece(self,QuadMesh.new(),Vector3(0,.94,-15),Vector3(24.,14.,1.),"+ffffff")
	backdrop.material_override=_shader("""
shader_type spatial;
render_mode unshaded, cull_disabled;
float noise(vec2 v){return fract(sin(dot(v,vec2(43.28,19.02)))*6543.2);}
void fragment() {
	vec2 p=vec2(UV.x, 1.0-UV.y);
	vec2 sun=(p-vec2(.509,.488))*vec2(1.714,.985);
	float r=length(sun);
	float haze=1.-smoothstep(.34,.67,p.y);
	vec3 sky=mix(vec3(.054,.066,.224),vec3(.793,.209,.366),pow(haze,1.4));
	sky+=vec3(.38,.235,.045)*exp(-r*8.);
	float wisps=noise(floor(vec2(p.x*6.,p.y*172.)));
	if(wisps>.67){sky+=vec3(.035,.007,.045)*wisps;}
	sky=mix(sky,vec3(1.,.46+.48*smoothstep(-.08,.09,sun.y),.38),1.-smoothstep(.067,.068,r));
	if(sun.y<-.007 && r<.069 && mod(p.y*165.,1.)<.18) sky*=.65;
	if(noise(floor(p*vec2(900.,600.)))>.9989) sky+=.47;
	ALBEDO=sky;
}
""")
	var rand:=RandomNumberGenerator.new()
	rand.seed=137
	for layer in 3:
		for i in 35:
			var z:float=-12.+layer*3.
			var x:float=-9.3+i*.544+rand.randf_range(-.17,.17)
			var w:=rand.randf_range(.32,.83)
			var h:=rand.randf_range(1.78,3.89)+-.135*(-z)-.36+absf(x)*.107-layer*.43
			var col:String=["+754068","+422954","+221d40"][layer]
			box(self,Vector3(x,h*.5-.49,z),Vector3(w,h+1,w*.62),col).material_override=_windows(layer,i)
			if i%3:
				box(self,Vector3(x-.04,h+.114,z),Vector3(w*.72,.24,w*.62),col)
			if i%4==1:
				rod(self,Vector3(x,h,z),Vector3(x,h+.489,z),.012,col)
				oval(self,Vector3(x,h+.48,z),Vector3.ONE*.038,"+ff5957")
			if i%5==2 and layer>0:
				box(self,Vector3(x,h-.03,z+w*.318),Vector3(w,.028,.015),"+ff478f" if i%2 else "+77d7ff")
	for side in [-1,1]:
		var x:float=3.69*side
		for j in 5:
			var h:float=1.04+j*.43
			var w:float=1.72-.212*j
			box(self,Vector3(x,h,-4.93),Vector3(w*.59,.309,.61),"+492346")
			box(self,Vector3(x,h+.07,-4.61),Vector3(w*.49,.12,.08),"+fa8362")
			for i in range(-2,3):
				box(self,Vector3(x+i*w*.096,h+.07,-4.56),Vector3(.024,.14,.055),"+481634")
			for sign_x in [-1,1]:
				var a:=Vector3(x,h+.463,-4.51)
				var b:=Vector3(x+w*.5*sign_x,h+.206,-4.51)
				rod(self,a,b,.125,"+1d183b")
				rod(self,b,b+Vector3(.095*sign_x,.066,0),.036,"+1d183b")
				rod(self,a+Vector3(0,.052,.11),b+Vector3(0,.066,.11),.018,"+f98e74")
		rod(self,Vector3(x,3.22,-4.9),Vector3(x,3.92,-4.9),.031,"+160e34")
		oval(self,Vector3(x,3.68,-4.9),Vector3.ONE*.14,"+ffa769")

func _windows(layer:int,i:int) -> ShaderMaterial:
	var name_key:=str(layer)+"-"+str(i%4)
	if paints.has(name_key): return paints[name_key]
	var windows:=_shader("""
shader_type spatial;
render_mode unshaded;
uniform vec3 wall;
uniform float seed;
void fragment(){
	vec2 g=UV*vec2(6.,29.);
	vec2 cell=fract(g);
	float v=fract(sin(dot(floor(g),vec2(12.371,72.137))+seed)*4124.412);
	vec3 tint=mix(vec3(.245,.754,1.),vec3(1.,.57,.265),step(.79,v));
	float f=step(.663,v)*step(cell.x,.55)*step(cell.y,.26);
	ALBEDO=mix(wall,tint,f*.47);
}
""")
	var col:=Color(["703657","462650","241c43"][layer])
	windows.set_shader_parameter("wall",Vector3(col.r,col.g,col.b))
	windows.set_shader_parameter("seed",float(i%4))
	paints[name_key]=windows
	return windows

func _roof() -> void:
	var floor_mesh:=piece(self,PlaneMesh.new(),Vector3(0,0,2.75),Vector3(11,1,7.5),"27304e")
	deck=_shader("""
shader_type spatial;
uniform float clock;
void fragment(){
	vec2 p=(UV-vec2(.5,.317))*vec2(22.,15.);
	vec2 tile=fract(p*vec2(.91,1.33));
	float grout=float(tile.x<.014||tile.y<.017);
	vec3 deck=mix(vec3(.088,.078,.175),vec3(.231,.132,.253),smoothstep(0.,1.,UV.y));
	deck+=vec3(.105,.078,.099)*grout;
	float ripple=.62+.26*sin(UV.y*420.+sin(p.x*14.)+clock)+.14*sin(UV.y*1200.+p.x*55.);
	float stripes=exp(-abs(abs(p.x)-4.48)*3.6);
	vec3 c=mix(vec3(.096,.796,1.),vec3(1.,.124,.331),step(.0,p.x));
	deck+=c*(.04+.28*stripes)*ripple;
	float d=length(p);
	float stripe=step(abs(d-2.912),.045)+step(abs(d-3.12),.019);
	deck+=vec3(.27,.221,.123)*stripe;
	deck+=.07*step(abs(p.x),.025);
	ALBEDO=deck;
	ROUGHNESS=.87;
	METALLIC=.22;
	SPECULAR=.095;
}
""")
	floor_mesh.material_override=deck
	for x in range(-8,9):
		box(self,Vector3(x,0.51,-2.44),Vector3(.078,1.05,.135),"*312f52")
		box(self,Vector3(x,.825,-2.34),Vector3(.038,.141,.03),"+fbc277")
	for y in [.13,.39,.91]:
		box(self,Vector3(0,y,-2.44),Vector3(17,.076,.09),"*44304a")
	box(self,Vector3(0,.945,-2.38),Vector3(17,.017,.025),"+f38387")
	for side in [-1,1]:
		var c:="+69f7ff" if side<0 else "+ff5281"
		var x:float=4.465*side
		box(self,Vector3(x,2.15,-2.36),Vector3(.71,2.55,.28),"*211636")
		for s in [-1,1]:
			box(self,Vector3(x+.321*s,2.15,-2.205),Vector3(.025,2.475,.02),c)
			box(self,Vector3(x,2.15+s*1.223,-2.205),Vector3(.64,.026,.03),c)
		for j in 4:
			var text:=Label3D.new()
			text.font=UI.FONT.default_font
			text.font_size=65
			text.pixel_size=.007
			text.text=("松风街机" if side<0 else "今夜开擂")[j]
			text.position=Vector3(x,2.981-.56*j,-2.173)
			text.modulate=Color(c.substr(1))
			text.outline_size=7
			add_child(text)
		for i in 9:
			var start:=float(i)*.62
			var x0:float=side*(1.2+start)
			var x1:float=x0+side*.62
			var y0:=3.35+.079*pow(start-2.3,2.)
			var y1:=3.35+.079*pow(start+.62-2.3,2.)
			var hub:=Vector3(x0,y0,-2.71)
			rod(self,hub,Vector3(x1,y1,-2.71),.013,"+231630")
			if i==0: rod(self,hub,Vector3(side*1.2,4.22,-2.71),.013,"+231630")
			var pt:=hub+Vector3(0,-.319,0)
			rod(self,hub,pt,.01,"+251635")
			oval(self,pt,Vector3(.265,.371,.252),"+ff7947" if i%3 else "+ff4779")
			oval(self,pt+Vector3(0,0,.051),Vector3(.198,.252,.207),"+ffce77")
			for k in [-1,1]:
				box(self,pt+Vector3(0,k*.165,0),Vector3(.149,.053,.169),"*502134")
			rod(self,pt,pt+Vector3(0,-.29,0),.013,"+ff464b")
		var glow:=OmniLight3D.new()
		add_child(glow)
		glow.position=Vector3(side*4.55,1.62,-.9)
		glow.omni_range=3.1
		glow.light_color=Color(c.substr(1))
		glow.light_energy=3.8
	for k in [-1,1]:
		box(self,Vector3(0,.006,k*1.87),Vector3(16,.006,.043),"+804469")

func _position_camera(offset:float,kick:float) -> void:
	aim=Vector3(0,1.98,0)
	camera.position=aim+Vector3(offset,3.02,17.98)
	camera.look_at(aim)
	camera.rotation.z+=kick

func present(pair:Array,data,practice:bool,seconds:float) -> void:
	if not is_node_ready(): return
	var idle:bool=data==null
	var tick:int=int(seconds*60.) if idle else data.tick
	stage_time=seconds if idle else data.beat/60.0
	deck.set_shader_parameter("clock",stage_time)
	_flash_off()
	var weight:=0.
	var sign_d:=1.
	if not idle and data.focus>0:
		weight=minf(1.,data.focus*.125)
		sign_d=float(1-2*data.focus_side)
		var p:Dictionary=data.people[data.focus_side]
		var blue:bool=data.focus_kind=="perfect"
		flash.light_color=Color("53deff" if blue else "ff813f")
		flash.position=Vector3((p.x-576)*.01+p.face*.769,1.25,.398)
		flash.light_energy=weight*(2.3 if blue else 1.25)
	_position_camera(0. if practice else sign_d*.74*weight,0. if practice else sign_d*.012*weight)
	for i in 2:
		var same:bool=i==1 and pair[0]==pair[1]
		if fighters.size()<=i: fighters.append(null)
		if not fighters[i] or fighters[i].who!=pair[i] or fighters[i].get_meta("mirror")!=same:
			if fighters[i]: fighters[i].queue_free()
			var actor:=Fighter.new()
			add_child(actor)
			actor.build(pair[i],same)
			actor.set_meta("mirror",same)
			fighters[i]=actor
		var body:Node3D=fighters[i]
		var f:Dictionary=preview_state if idle else data.people[i]
		var size:float=1.13 if idle else (1.0 if practice else 1.045)
		var dir:float=(1.-i*2.) if idle else float(f.face)
		var x:float=(-4.11+i*8.22) if idle else (f.x-576.)*.01
		body.position=Vector3(x,f.y*.01014,0)
		body.scale=Vector3(dir*size,size,size)
		body.drive(f,tick+(i*27 if idle else 0),idle)
