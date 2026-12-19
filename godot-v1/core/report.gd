extends RefCounted
## 纯计算模块，查看旧账单不会重放事件或再次触发结算。
const Data = preload("res://core/catalog.gd")

static func stamps(s: Dictionary) -> Array:
	var hits = []
	if s.refused >= 3: hits.append(0)
	if s.attended_hungry > 0: hits.append(1)
	if s.meals.any(func(w): return w.over >= 2): hits.append(2)
	var groups = [{},{},{}]
	for it in s.purchases:
		var group = 0 if it.category=="联动奶茶" else (1 if it.category=="游戏皮肤" else 2)
		var tag = "周边" if group == 2 else it.series
		if not groups[group].has(tag): groups[group][tag] = {}
		groups[group][tag][it.id] = true
	for i in range(3):
		for products in groups[i].values():
			if products.size() >= (3 if i == 2 else 2):
				hits.append(3+i)
				break
	return hits

static func build(s: Dictionary) -> Dictionary:
	var frugal: bool = s.closed and s.spent <= 11000 and s.borrowed == 0 and s.supplement == 0
	var titles = []
	var f: Dictionary = s.flags
	var attended = 0
	for key in ["internet","birthday","dinner_out","movie"]:
		if f.has(key) and f[key] != "no": attended += 1
	var unique = {}
	for item in s.purchases: unique[item.id] = true
	if s.closed:
		if frugal: titles.append("精打细算")
		if attended == 4: titles.append("校园社交达人")
		if s.balance < 500 and s.borrowed == 0: titles.append("月光大学生")
		if s.borrowed: titles.append("负债前行")
		if s.supplement >= 10000: titles.append("家庭财政支援")
		if s.mood >= 90: titles.append("快乐至上")
		if unique.size() >= 5: titles.append("收藏爱好者")
		if f.internet=="no" and f.dinner_out=="no" and f.movie=="no": titles.append("宿舍宅人")
	var amounts = {}
	var loans = []
	var ledger = []
	for item in s.ledger:
		if item.kind == "expense":
			amounts[item.category] = amounts.get(item.category,0) + item.amount
		if item.kind == "debt":
			if not s.closed: continue
			loans.append(item.duplicate())
		ledger.append(item.duplicate())
	var categories = []
	for k in amounts:
		categories.append({"category":k,"amount":amounts[k]})
	categories.sort_custom(func(a,b): return a.amount > b.amount)
	var r = {
		"gender":s.gender,"day":s.day,"closed":s.closed,"time":Time.get_datetime_string_from_system(false,true),
		"budget":s.budget,"supplement":s.supplement,"earned":s.earned,"spent":s.spent,"balance":s.balance,
		"borrowed":s.borrowed if s.closed else 0,"loans":loans,"ledger":ledger,"categories":categories,"mood":s.mood,
		"ties":s.ties.duplicate(),"homework":s.homework,"skips":s.skips,"stays":s.stays,"refused":s.refused,
		"moments":s.moments.duplicate(true),"day_moods":s.day_moods.duplicate(),"count":unique.size(),
		"titles":titles,"frugal":frugal,"stamps":stamps(s) if s.closed else [],"story":"",
		"meals":s.meals.duplicate(true),"purchases":s.purchases.duplicate(true),"played":s.time_played,
		"recording":s.flags.get("record","bike"),"mood_journal":s.get("mood_journal",[]).duplicate(true)
	}
	if not s.closed: return r
	var rows = []
	var meal_cost = amounts.get("三餐",0)
	rows.append("这 28 天，三餐共花了%s，另外五笔固定账单合计 ¥150。" % Data.money(meal_cost))
	if s.borrowed > 0: rows.append("钱包还剩%s，另有%s的借款没还。" % [Data.money(s.balance), Data.money(s.borrowed)])
	elif frugal: rows.append("没有借款或补发，你把支出控制在了%s。" % Data.money(s.spent))
	elif s.supplement > 0: rows.append("爸妈后来又补了%s，帮你接住了几笔计划外的花费。" % Data.money(s.supplement))
	else: rows.append("没有再向家里伸手，月末还剩%s。" % Data.money(s.balance))
	if s.earned: rows.append("活动中心发的%s，是你自己赚的。" % Data.money(s.earned))
	if f.get("dinner_out") == "go":
		rows.append("周日晚上的那顿聚餐，抵掉已付的晚饭后又花了%s。" % Data.money(400-Data.MEALS[s.meals[2].dinner][1]))
	elif f.get("ktv") == "yes": rows.append("生日歌唱得不太齐，陈小北却把录音留到了月底。")
	elif s.refused >= 1: rows.append("你在奶茶邀约里说了 %d 次「不喝」。" % s.refused)
	else: rows.append("挤满账本的除了小票，还有陪你一起上早八的人。")
	var high = s.ties.max()
	if high > 50:
		var names = PackedStringArray()
		for j in range(3):
			if s.ties[j] == high: names.append(Data.MATES[j])
		rows.append("这个月，跟你最亲近的是%s。" % "、".join(names))
	rows.append(["日子有点难熬。下个月，哪件事可以少让自己为难一点？","如果多留一些钱给自己喘口气，你会先改哪一笔？","下个月，哪一笔钱你还愿意照样花？","回想这些小小的开心，你最想保留哪一件？","心情满满的月底，和家人说说花得最值得的一笔吧。"][Data.level(s.mood)])
	r.story = "".join(rows)
	return r
