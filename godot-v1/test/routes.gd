extends SceneTree
## 在内存中跑不同消费与选项组合。测试存档单独写入系统临时目录。
const Run = preload("res://core/run.gd")
const Data = preload("res://core/catalog.gd")
const Archive = preload("res://core/archive.gd")
const Report = preload("res://core/report.gd")
var rng = RandomNumberGenerator.new()
var fail = 0
var checks = 0
var seen = {}
var titles = {}
var stamps = {}
var paths = 0

func expect(condition: bool, msg: String) -> void:
	checks += 1
	if not condition:
		if fail < 10: push_error(msg)
		fail += 1

func _initialize():
	rng.seed = 21338
	quotes()
	for i in range(160):
		play(i)
	save_test()
	print("ROUTES complete: ",paths," | checks: ",checks," | errors: ",fail," | nodes: ",seen.size())
	print("Titles: ",titles.keys(), "  stamps: ",stamps.keys())
	if "--verbose-routes" in OS.get_cmdline_user_args(): print("Story coverage: ",seen.keys())
	quit(1 if fail else 0)

func quotes():
	var count = 0
	for a in range(7):
		for b in range(7):
			for d in [1,2]:
				# 茶叶蛋 2 元、馄饨 8 元，分别代表单份吃不饱和够饱的食物。
				var q = Data.breakfast_quote(d,{7:a,8:b})
				count = a+b
				if count>5 or count==0:
					expect(q.is_empty(),"早餐上限或空餐")
					continue
				var kind = "吃太多" if (b>=3 or count>=4) else ("吃不饱" if a==1 and b==0 else "正常")
				var day_cost = a*20 + b*80
				var total = (day_cost*(8-d)) if kind=="正常" else (day_cost + (300 if d==2 else 0))
				expect(q.kind == kind and q.amount==total,"早餐金额")
	expect(Data.breakfast_quote(1,{2:3}).amount==525,"白菜包子计价")
	for a in [{-1:1},{40:1},{0:-1},{0:1.5},{"a":2}]:
		expect(Data.breakfast_quote(1,a).is_empty(),"异常餐单")

func pick(g, index: int) -> bool:
	var v = g.view()
	var mode = index%8
	match v.kind:
		"breakfast":
			var combos = [{0:1},{6:1},{0:3},{7:4},{2:2},{9:1,1:1},{15:1},{2:1,11:1}]
			return g.choose("order",combos[mode if index<8 else rng.randi_range(0,combos.size()-1)])
		"meal":
			return g.choose("order",(0 if v.id=="lunch" else 5) if index == 0 else (9 if mode==2 else rng.randi_range(0,9)))
		"tea":
			if mode in [0,1,4] or rng.randf()<0.4: return g.choose("no")
			return g.choose("order",rng.randi_range(0,20))
		"cut","read","special":
			return g.next()
		"fund","chat":
			if v.id == "fund.choose":
				return g.choose(["parents","credit","room","bro"][index%4])
			if v.id == "fund.room": return g.choose("mate"+str(index%3))
			return g.choose(v.options[0].id)
	if v.id in ["internet","dinner_out","birthday","movie"] and mode==0: return g.choose("no")
	if v.id in ["internet","dinner_out"] and mode==1: return g.choose("go")
	if v.id == "period" and mode==0: return g.choose("spare")
	if v.id=="homework" and mode==0: return g.choose("help")
	return g.choose(v.options[rng.randi_range(0,v.options.size()-1)].id)

func play(index: int):
	var g = Run.new()
	g.start(Data.BUDGETS[int(index/4)%4],"f" if index%2==0 else "m",index*7+33)
	var days = {}
	var count = 0
	var week_draws = [0,0,0,0]
	var used = {}
	var last_time = ""
	for day in g.s.draws:
		week_draws[Data.week(day)-1]+=1
		expect(not used.has(g.s.draws[day]),"整局不重复抽取日常")
		used[g.s.draws[day]]=true
	for c in week_draws: expect(c in [2,3],"随机支线数量")
	while not g.s.closed and count<400:
		count += 1
		var v = g.view()
		seen[v.id] = true
		if not days.has(g.s.day): last_time=""
		expect(last_time<=v.time,"同一天时间倒退 D%d %s %s>%s" % [g.s.day,v.id,last_time,v.time])
		last_time=v.time
		days[g.s.day] = true
		if index%8 in [1,2,3,6] and not g.has_funding() and count%3==1 and g.s.purchases.size()<9:
			for i in range(9):
				if Data.can_buy(g.s,i):
					expect(g.buy(i),"商品购买")
					if not g.has_funding(): expect(not g.buy(i),"限购检查")
					break
		else:
			expect(pick(g,index),"无法前进 %s %s" % [v.id,index])
		expect(Run.valid(g.s),"资金守恒或状态失败 %s" % v.id)
		expect(g.s.mood >= 0 and g.s.mood<=100 and g.s.balance>=0,"数值越界")
		if count%13==0:
			var before = g.view().duplicate(true)
			var resume = Run.new()
			expect(resume.restore(bytes_to_var(var_to_bytes(g.s))) and before==resume.view(),"读档后场景漂移")
			g = resume
	expect(days.size()==28 and g.s.closed and count<400,"第 %d 条路线未结算" % index)
	if not g.s.closed: return
	paths += 1
	var r = g.report()
	for a in r.titles: titles[a] = true
	for a in r.stamps: stamps[a] = true
	expect(g.s.meals.size()==4 and g.s.day_moods.size()==28,"周或天数错误")
	expect(g.s.flags.has("period") == (g.s.gender=="f"),"经期分支")
	expect(g.s.homework!="未完成","作业未完成")
	expect(g.s.flags.has("ktv")== (g.s.flags.birthday!="no"),"KTV前置")
	expect(g.s.flags.has("pop")== (g.s.flags.dinner_out=="go"),"商场前置")
	expect(g.s.flags.has("tea_net")== (g.s.flags.internet=="go"),"网吧前置")
	var mandatory = 0
	var expense = 0
	var debts = 0
	var income = 0
	for item in r.ledger:
		if item.kind=="income": income+=item.amount
		elif item.kind=="debt": debts+=item.amount
		else: expense+=item.amount
		if item.title in ["校园卡电话费","宿舍电费","饮用水费","班级活动分摊","宿舍公共用品"]: mandatory+=item.amount
		if item.title=="聚餐补差价": expect(item.amount==400-Data.MEALS[g.s.meals[2].dinner][1],"晚餐抵扣")
	expect(mandatory==1500,"固定账单错误")
	expect(income+debts-expense==r.balance and debts==r.borrowed and expense==r.spent,"流水汇总错误")
	expect(g.s.payday==0,"工资未结")
	expect(not g.next(),"已结算不能继续")
	if index==0:
		var snap = g.s.duplicate(true)
		snap.spent=11000
		snap.supplement=0
		snap.borrowed=0
		expect(Report.build(snap).frugal,"节俭上界")
		snap.spent+=5
		expect(not Report.build(snap).frugal,"越过节俭上界")

func save_test():
	var path = OS.get_environment("TEMP").path_join("campus-rule-test-"+str(OS.get_process_id()))
	var db = Archive.new(path)
	var g = Run.new()
	g.start(1200,"f",662)
	expect(db.commit(0,g,true),"新进度保存")
	for i in range(9): g.buy(i)
	var total = 0
	while not g.s.closed and total<400:
		total+=1
		if g.has_funding():
			expect(db.commit(0,g),"借款阶段保存")
			var another = Archive.new(path)
			expect(another.slots[0].run==g.s,"借款阶段读档")
			g.restore(another.slots[0].run)
		pick(g,6)
	expect(g.s.closed and db.commit(0,g) and db.commit(0,g),"月末保存")
	g = Run.new()
	g.start(3000,"m",1)
	expect(db.commit(0,g,true),"下一局存盘")
	expect(db.commit(2,g,true),"独立槽存盘")
	var after = Archive.new(path)
	expect(after.slots[0].history.size()==1 and after.slots[1].run.is_empty() and after.slots[2].history.is_empty(),"历史与分槽")
	var broken = FileAccess.open(path.path_join("slot0.sav"),FileAccess.WRITE)
	broken.store_string("broken")
	broken.close()
	after = Archive.new(path)
	expect(after.recovered.has("slot0") and after.slots[0].history.size()==1,"备份恢复")
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
