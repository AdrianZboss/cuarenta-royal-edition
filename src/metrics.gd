extends RefCounted
const PATH="user://noir_skill_v1.json"
static func read_data() -> Dictionary:
	var f=FileAccess.open(PATH,FileAccess.READ)
	if f:
		var v=JSON.parse_string(f.get_as_text())
		if v is Dictionary: return v
	return {"academy":[],"game":[]}
static func record(mode: String,entry: Dictionary) -> void:
	var d=read_data()
	var items: Array=d.get(mode,[])
	var v=entry.duplicate(true)
	v["date"]=Time.get_datetime_string_from_system(false,true)
	items.append(v)
	if items.size()>2000: items=items.slice(items.size()-2000)
	d[mode]=items
	var f=FileAccess.open(PATH,FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))
static func summary(items: Array) -> Dictionary:
	var total=0.0
	var best=INF
	var correct=0
	var hints=0
	var independent=0
	for e in items:
		var secs=float(e.get("seconds",0.0))
		total+=secs
		if e.get("correct",false):
			correct+=1
			best=minf(best,secs)
			if not e.get("hint",false): independent+=1
		if e.get("hint",false): hints+=1
	var n=items.size()
	return {"n":n,"avg":total/maxi(1,n),"best":best if correct>0 else 0.0,"accuracy":100.0*correct/maxi(1,n),"independent":100.0*independent/maxi(1,n),"hints":hints}
