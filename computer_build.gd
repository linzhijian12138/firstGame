extends RefCounted

# 真实接触和装配位置分开记录。允许扣条没压紧、线接错等情况，自检时才有对应现象。
const PARTS := ["board","cpu","ram","cooler","ssd","gpu","psu"]
const NEED := {"cpu":["board"],"ram":["board"],"ssd":["board"],"gpu":["board","ssd"],"cooler":["cpu","ram"]}
const LEADS:=["主板 24P","CPU 4+4","显卡 6+2","散热器风扇","机箱开关","前置 USB","显示器","机箱风扇"]
const PORTS:=["CPU_FAN","PWR_SW","PCIe 8P","主板 HDMI","SYS_FAN","EPS 8P","RESET","显卡 HDMI","ATX 24P","USB 3.0"]
const ANSWER:=[8,5,2,0,1,9,7,4]
const DIMMS:=["A1","A2","B1","B2"]
var installed:Array[String]=[]
var opened:=false
var turn:=2
var lever:=false
var clamped:=false
var screws:=0
var dimms:=0
var seated:=0
var film:=true
var paste:=0
var bolts:=0
var tight:=false
var lead:=[-1,-1,-1,-1,-1,-1,-1,-1]
var power:=false
var disk:=false
var launched:=false
var attempts:=0
const FLAGS:=["opened","lever","clamped","film","tight","power","disk","launched"]
const BOUNDS:={"turn":3,"screws":15,"dimms":15,"seated":15,"paste":3,"bolts":15,"attempts":9999}

func missing_support(part:String)->String:
	for id in NEED.get(part,[]):
		if id not in installed:return id
	return ""

func install(part:String,slot:String)->bool:
	if not opened or part!=slot or part not in PARTS or part in installed or missing_support(part)!="":return false
	installed.append(part)
	return true

func complete()->bool:
	return installed.size()==PARTS.size()

func attach(idx:int,port:int):
	if idx<0 or idx>=8 or port < -1 or port>=PORTS.size():return
	# 插口互斥。换线时原来的插头退回线束。
	if port>=0 and lead.has(port):lead[lead.find(port)]=-1
	lead[idx]=port

func self_test()->String:
	if not complete():return "PART"
	if not power or lead[0]!=8 or lead[4]!=1:return "PWR"
	if lead[1]!=5 or turn!=0 or not lever or not clamped:return "CPU"
	if dimms!=10 or seated!=10:return "DRAM"
	if lead[2]!=2:return "VGA"
	if lead[6]!=7:return "VIDEO"
	if lead[3]!=0:return "FAN"
	if film or paste!=2 or bolts!=15:return "HEAT"
	if not tight:return "BOOT"
	if lead[7]!=4 or lead[5]!=9 or screws!=15:return "CASE"
	return "OK"

func ready_to_ship()->bool:
	return launched and disk and self_test()=="OK"

func snapshot()->Dictionary:
	var d={"lead":lead.duplicate()}
	for key in FLAGS+BOUNDS.keys():d[key]=get(key)
	return d

func load_partial(parts:Variant,data:Variant={}) -> bool:
	if not parts is Array or not data is Dictionary:return false
	if data.is_empty():return parts.is_empty()
	for key in FLAGS:
		if not data.get(key) is bool:return false
		set(key,data[key])
	for key in BOUNDS:
		var n=data.get(key)
		if not number(n,0,BOUNDS[key]):return false
		set(key,int(n))
	if not data.get("lead") is Array or data.lead.size()!=8:return false
	if seated & ~dimms or not dimms in [0,1,2,3,4,5,6,8,9,10,12]:return false
	for i in 8:
		var socket=data.lead[i]
		if not number(socket,-1,9) or (socket>=0 and data.lead.count(socket)>1):return false
		lead[i]=int(socket)
	installed.clear()
	for id in parts:
		if not id is String or not install(id,id):return false
	return not launched and (not disk or complete())

func number(n,lo,hi)->bool:
	return typeof(n) in [TYPE_FLOAT,TYPE_INT] and is_finite(n) and n==int(n) and n>=lo and n<=hi
