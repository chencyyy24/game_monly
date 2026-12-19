extends SceneTree
## 仅用于评估节奏与数值分布。四种偏好的选择均通过真实剧情接口提交。
const Run=preload("res://core/run.gd")
const Data=preload("res://core/catalog.gd")
var rng=RandomNumberGenerator.new()
var visited={}
var moves={}
var counts={}
var exceptions=0
var fixed_seed=307

func _initialize():
	var count=40
	for mode in range(4):
		for budget in Data.BUDGETS:
			run_batch(count,budget,mode)
	print("COVERAGE nodes=",visited.size()," actions=",moves.size()," endings=",counts.size()," labels=",counts.keys()," errors=",exceptions)
	quit(1 if exceptions else 0)

func run_batch(n,budget,mode):
	var spend=0
	var mood=0
	var ending=[0,0,0,0,0]
	var support=0
	var happy_days=0
	var length=0
	var total=0
	var economical=0
	var friends=0
	var rejected=0
	var actual=0
	for index in range(n):
		var g=Run.new()
		g.start(budget,"f" if index%2==0 else "m",fixed_seed+index)
		rng.seed=fixed_seed+index*2
		var count=0
		var shopping=0
		while not g.s.closed and count<301:
			count+=1
			var v=g.view()
			visited[v.id]=true
			if not g.has_funding() and shopping<g.s.day:
				shopping=g.s.day
				var idx=-1
				if mode==3 and g.s.day in [2,5,8,11,14,17,20,23,26]:
					idx=int((g.s.day-2)/3)
				if mode==2 and g.s.day in [7,18]:
					idx=0 if g.s.day==7 else 5
				if idx!=-1:
					if not g.buy(idx): exceptions+=1
					continue
			if v.id.begins_with("aid"): friends+=1
			if v.id=="fund.result" and v.title.contains("没有借出"): rejected+=1
			length+=v.text.length()
			for option in v.options: length+=option.label.length()
			total+=1
			if not choose(g,mode):
				print("Rejected ",v.id)
				exceptions+=1
				break
		if not g.s.closed:
			exceptions+=1
			continue
		var r=g.report()
		actual+=1
		spend+=r.spent
		mood+=r.mood
		happy_days+=r.day_moods.count(100)
		ending[Data.level(r.mood)]+=1
		if r.borrowed or r.supplement: support+=1
		if r.frugal: economical+=1
		for title in r.titles: counts[title]=counts.get(title,0)+1
	if not actual: return
	var f=float(actual)
	print("%s %4d | cost %6.1f | mood %4.1f %s | capDays %4.1f | funding %2d | frugal %2d | click %4.0f | chars %4.0f | proactive %2d | refused %d" % [
		["省钱","平衡","随性","收藏"][mode],budget,spend/(f*10),mood/f,str(ending),happy_days/f,support,economical,total/f,length/f,friends,rejected])

func choose(g,mode):
	var v=g.view()
	if v.kind in ["cut","read","special"]: return g.next()
	match v.kind:
		"breakfast":
			var set_menu=[{7:1},{2:2},{6:1},{8:3},{14:1,1:1},{0:1},{1:2}]
			if mode==0: return g.choose("order",{7:1})
			if mode==1: return g.choose("order",{0:1})
			if mode==3: return g.choose("order",{5:1,14:1})
			return g.choose("order",set_menu[rng.randi_range(0,set_menu.size()-1)])
		"meal":
			if mode==0: return g.choose("order",0)
			if mode==1: return g.choose("order",2 if v.id=="lunch" else 5)
			if mode==3: return g.choose("order",9)
			return g.choose("order",rng.randi_range(0,9))
		"tea":
			if mode==0 or (mode==1 and v.id!="tea_first") or (mode==2 and rng.randf()<.38): return g.choose("no")
			return g.choose("order",rng.randi_range(0,20))
		"chat": return g.choose("receive")
		"fund":
			if v.id=="fund.choose": return g.choose("room" if g.s.borrowed<2000 else "parents")
			return g.choose(v.options[0].id)
	var opt=v.options[0]
	match mode:
		0:
			for o in v.options:
				if o.amount<opt.amount or (o.amount==opt.amount and o.mood<opt.mood): opt=o
		1:
			if v.id in ["birthday","internet","dinner_out","movie","ktv","pop"]:
				var id={"birthday":"gift4","internet":"go","dinner_out":"go","movie":"bus","ktv":"no","pop":"no"}[v.id]
				for o in v.options:
					if o.id==id: opt=o
			else:
				for o in v.options:
					if o.amount<opt.amount: opt=o
		2: opt=v.options[rng.randi_range(0,v.options.size()-1)]
		3:
			for o in v.options:
				if o.amount>opt.amount: opt=o
	moves[v.id+"."+opt.id]=true
	return g.choose(opt.id)
