extends Node3D

# 所有尺寸用米。共用基础网格和材质，关节只更新局部变换，避免每帧重建几何体。
var paints:Dictionary={}
var shapes:Dictionary={}

func pivot(parent:Node,at:=Vector3.ZERO) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=at
	return n

func paint(hex:String) -> StandardMaterial3D:
	if paints.has(hex): return paints[hex]
	var mat:=StandardMaterial3D.new()
	var tone:=Color(hex.trim_prefix("+").trim_prefix("*"))
	mat.albedo_color=tone
	mat.roughness=.66
	mat.metallic_specular=.27
	if hex.begins_with("+"):
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if hex.begins_with("*"):
		mat.metallic=.65
		mat.roughness=.31
	if tone.a<.999:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	paints[hex]=mat
	return mat

func piece(parent:Node,shape:Mesh,center:Vector3,dim:Vector3,tint:String) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=paint(tint)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.position=center
	n.scale=dim
	return n

func box(parent:Node,at:Vector3,dim:Vector3,tint:String) -> MeshInstance3D:
	if not shapes.has("box"): shapes.box=BoxMesh.new()
	return piece(parent,shapes.box,at,dim,tint)

func oval(parent:Node,at:Vector3,dim:Vector3,tint:String) -> MeshInstance3D:
	if not shapes.has("egg"):
		var s:=SphereMesh.new()
		s.radial_segments=20
		s.rings=12
		shapes.egg=s
	return piece(parent,shapes.egg,at,dim,tint)

# 每层为高度、左右半径、前后半径、中心水平偏移、中心深度偏移。
# 按相邻截面的斜率计算平滑法线，用于脸型、弯曲发束、衣摆与肌肉收束。
func profile(parent:Node,rows:Array,tint:String,steps:=16) -> MeshInstance3D:
	var pts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var idx:=PackedInt32Array()
	for j in rows.size():
		var row:Array=rows[j]
		for k in steps:
			var a:=TAU*k/steps
			var q:=Vector3(sin(a),0,cos(a))
			pts.append(_sample(row,q))
			var line:=_sample(rows[mini(j+1,rows.size()-1)],q)-_sample(rows[maxi(0,j-1)],q)
			normals.append(Vector3(q.z*row[1],0,-q.x*row[2]).cross(line).normalized())
			if j==0: continue
			var i:=j*steps+k
			var b:=j*steps+(k+1)%steps
			idx.append_array(PackedInt32Array([i-steps,i,b,b,b-steps,i-steps]))
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=pts
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_INDEX]=idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return piece(parent,mesh,Vector3.ZERO,Vector3.ONE,tint)

func _sample(row:Array,q:Vector3) -> Vector3:
	return Vector3(q.x*row[1]+(row[3] if row.size()>3 else 0.),row[0],q.z*row[2]+(row[4] if row.size()>4 else 0.))

# 让局部 Y 轴贴着两关节，肢体长度由关节决定。
func span(n:Node3D,a:Vector3,b:Vector3) -> void:
	var y:=b-a
	var v:=y.normalized()
	var side:=Vector3.BACK if absf(v.z)<.94 else Vector3.RIGHT
	var x:=v.cross(side).normalized()
	n.transform=Transform3D(Basis(x,y,x.cross(v)),a)

func rod(parent:Node,a:Vector3,b:Vector3,r:float,tint:String) -> MeshInstance3D:
	if not shapes.has("rod"):
		var s:=CylinderMesh.new()
		s.radial_segments=10
		s.rings=1
		s.height=1.
		shapes.rod=s
	var n:=piece(parent,shapes.rod,Vector3.ZERO,Vector3.ONE,tint)
	span(n,a,b)
	n.position=(a+b)*.5
	n.scale=Vector3(r*2.,a.distance_to(b),r*2.)
	return n
