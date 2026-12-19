extends RefCounted
## 核心规则与界面分离。s 只含可持久化的值，读档不重新推演已发生的剧情。
const Data = preload("res://core/catalog.gd")
const Month = preload("res://story/month.gd")
const Report = preload("res://core/report.gd")
var book = Month.new()
var s: Dictionary = {}
var rng = RandomNumberGenerator.new()

func start(budget: int, gender: String, seed_value: int = -1) -> void:
	assert(budget in Data.BUDGETS and Data.HERO.has(gender))
	if seed_value == -1: rng.randomize()
	else: rng.seed = seed_value
	s = {
		"version":1, "budget":budget*10, "gender":gender, "day":1, "current":{}, "queue":[],
		"draws":book.side.draw(rng), "ledger":[], "purchases":[], "balance":0, "borrowed":0,
		"supplement":0, "earned":0, "spent":0, "payday":0, "fund":{}, "mood":70,
		"ties":[50,50,50], "aided":[], "meals":[], "flags":{}, "refused":0,
		"attended_hungry":0, "skips":0, "stays":0, "attendance":[], "homework":"未完成",
		"seen":{}, "log":[], "notice":"", "closed":false, "tutorial":{}, "rev":0,
		"rolls":[], "unlocks":[], "day_moods":[], "mood_journal":[], "moments":[], "time_played":0
	}
	for i in range(8):
		s.rolls.append(rng.randi_range(0,99))
	_entry("income","开局生活费",s.budget,"生活费")
	s.notice = "收到生活费  " + Data.money(s.budget,true)
	_day_start()
	_advance()

func restore(saved: Dictionary) -> bool:
	if not valid(saved): return false
	s = saved.duplicate(true)
	if not s.has("mood_journal"): s.mood_journal=[]
	return true

static func valid(v: Dictionary) -> bool:
	# 校验字段再做算术。即使损坏的存档有正确的校验和，也不让它中断读档。
	for key in ["version","day","budget","balance","borrowed","earned","supplement","spent","payday",
			"mood","refused","skips","stays","attended_hungry","time_played","rev"]:
		if not v.get(key) is int or v[key] < 0: return false
	for key in ["queue","ledger","purchases","ties","aided","meals","attendance","log","rolls",
			"unlocks","day_moods","moments"]:
		if not v.get(key) is Array: return false
	for key in ["current","fund","draws","flags","tutorial","seen"]:
		if not v.get(key) is Dictionary: return false
	for key in ["gender","homework","notice"]:
		if not v.get(key) is String: return false
	if not v.get("closed") is bool or not v.get("mood_journal",[]) is Array: return false
	if v.version != 1 or not Data.HERO.has(v.gender) or v.day < 1 or v.day > 28: return false
	if v.budget % 10 != 0 or int(v.budget/10) not in Data.BUDGETS or v.mood>100: return false
	if v.ties.size()!=3 or v.meals.size()!=Data.week(v.day): return false
	for value in v.ties:
		if not value is int or value < 0 or value > 100: return false
	if v.day_moods.size() != v.day-1+int(v.closed): return false
	if v.closed and (v.day!=28 or not v.current.is_empty() or not v.fund.is_empty()): return false
	if not v.closed and not v.current.has_all(["id","kind","bg","time","text","options"]): return false
	if not v.fund.is_empty():
		if not v.fund.get("op") is Dictionary or not v.fund.get("reserve") is int: return false
		if v.fund.get("step") not in ["choose","room","result","parents"]: return false
		if v.fund.step=="result" and not v.fund.has_all(["head","body","who"]): return false
	return v.budget + v.earned + v.supplement + v.borrowed - v.spent == v.balance

func _day_start() -> void:
	if s.day % 7 == 1:
		s.meals.append({"retry":false,"over":0,"bp":0,"plan":"","special":{},
			"lunch":-1,"dinner":-1})
	s.queue = book.day_plan(s)

func _day_end() -> void:
	var w: Dictionary = s.meals.back()
	var food_effect = 0
	if w.lunch >= 0: food_effect += Data.MEALS[w.lunch][3]
	if w.dinner >= 0 and not (s.day == 21 and s.flags.get("dinner_out") == "go"):
		food_effect += Data.MEALS[w.dinner][3]
	# 早餐的即时反馈在购买时处理。午晚餐预付后每天只结算实际用餐的心情。
	var start:int = s.day_moods.back() if s.day_moods.size() else 70
	var event_value:int=s.mood
	# 兴奋会在睡前平复一点，低落时不再额外扣分。保留逐日明细，供玩家复盘。
	var calm = clampi(ceili((event_value-70)/8.0),0,4)
	_status(food_effect-calm, {})
	s.mood_journal.append({"day":s.day,"start":start,"event":event_value-start,"food":s.mood-event_value+calm,
		"calm":calm,"end":s.mood})
	s.day_moods.append(s.mood)
	if s.day == 28:
		s.closed = true
		s.current = {}
		s.unlocks = Report.stamps(s)
		return
	s.day += 1
	_day_start()

func _advance() -> void:
	if s.queue.is_empty():
		_day_end()
	if s.closed: return
	var k = s.queue.pop_front()
	if k is Dictionary:
		s.current = k
	else:
		s.current = book.get_event(k,s)
		s.current.id = k

func _entry(type: String, title: String, amount: int, category: String) -> void:
	if amount <= 0: return
	match type:
		"expense":
			s.spent += amount
			s.balance -= amount
		"debt":
			s.borrowed += amount
			s.balance += amount
		"income":
			if category == "补发": s.supplement += amount
			elif category != "生活费": s.earned += amount
			s.balance += amount
	s.ledger.append({"day":s.day, "title":title, "kind":type, "category":category, "amount":amount})

func _note(msg: String) -> void:
	if not s.notice.is_empty(): s.notice += "   ·   "
	s.notice += msg

func _status(delta: int, ties: Dictionary) -> void:
	var prior: int = s.mood
	s.mood = clampi(prior + delta,0,100)
	for i in ties:
		prior = s.ties[i]
		s.ties[i] = clampi(prior+ties[i],0,100)
		if s.ties[i] != prior: _note("%s %+d" % [Data.MATES[i],s.ties[i]-prior])

func _history(speaker: String, body: String, choice: String = "") -> void:
	s.log.append({"day":s.day,"name":speaker,"text":body,"action":choice})

func _read(v: Dictionary, action: String) -> void:
	var speaker = Data.character(-2 if v.get("narrate",false) else v.who, s.gender)
	if v.kind in ["breakfast","meal","tea","bill","income"]: speaker = v.title
	_history(speaker,v.text,action)
	s.seen[stamp(v)] = true

static func stamp(v: Dictionary) -> String:
	return str(v.get("id","")) + "_" + str(hash(v.get("text","")))

func is_read() -> bool:
	return not s.closed and s.seen.has(stamp(s.current))

func has_funding() -> bool:
	return not s.fund.is_empty()

func view() -> Dictionary:
	if s.closed: return {}
	if not has_funding(): return s.current
	return _fund_view()

func _touch() -> void:
	s.rev += 1
	s.notice = ""

func next() -> bool:
	return choose("next")

func choose(id: String, payload = null) -> bool:
	if s.is_empty() or s.closed: return false
	var before=s.mood
	var accepted=_choose(id,payload)
	if accepted and s.mood!=before: _note("心情 %+d" % (s.mood-before))
	return accepted

func _choose(id: String, payload = null) -> bool:
	if has_funding(): return _fund_choice(id)
	var v: Dictionary = s.current
	var o: Dictionary = {}
	match v.kind:
		"cut", "read", "special":
			if id != "next": return false
			o = book.opt("next","")
		"breakfast":
			if id != "order" or not payload is Dictionary: return false
			var quote = Data.breakfast_quote(s.day,payload)
			if quote.is_empty(): return false
			var first = "早餐 · " + quote.summary + ("（%d 天）" % quote.days if quote.days>1 else "")
			var charges = [[first,quote.amount-quote.tail,"三餐"]]
			if quote.tail: charges.append(["固定早餐（余下 5 天）",quote.tail,"三餐"])
			o = book.opt(id,quote.summary,0,"",0,{},[],{"amount":quote.amount,"quote":quote,"charges":charges,"ledger":"早餐","reorder":true})
		"meal":
			if id != "order" or not payload is int or payload < 0 or payload >= Data.MEALS.size(): return false
			var item = Data.MEALS[payload]
			var name = "午餐" if v.id == "lunch" else "晚餐"
			o = book.opt(id,item[0],0,"",0,{},[],{"item":payload,"category":"三餐","amount":item[1]*7,
				"ledger":name+" · "+item[0]+"（7 天）","reorder":true})
		"tea":
			if id == "no":
				o = book.opt("no","不喝奶茶")
			elif id == "order" and payload is int and payload >= 0 and payload < Data.TEA.size():
				var tea = Data.TEA[payload]
				o = book.opt(id,tea[0]+" · "+tea[1],0,"",2,{},[],{"amount":tea[3],"category":"奶茶"})
			else: return false
		_:
			for c in v.options:
				if c.id == id:
					o = c.duplicate(true)
					break
	if o.is_empty(): return false
	_touch()
	_process_order(o)
	return true

func buy(index: int) -> bool:
	if s.is_empty() or s.closed or has_funding() or not Data.can_buy(s,index): return false
	var item = Data.GOODS[index]
	var before=s.mood
	var o = book.opt("buy",item[1],0,"",2,{},[],{"product":index, "amount":item[4],
		"ledger":"联动 · "+item[1], "category":"联动收藏"})
	_touch()
	_process_order(o)
	if s.mood!=before: _note("心情 %+d" % (s.mood-before))
	return true

func _process_order(o: Dictionary) -> void:
	# 首日电话费确认前，任何自主消费都需保留足额话费。
	var reserve = 500 if s.day == 1 and not s.flags.has("phone") and (s.current.id != "phone" or o.has("product")) else 0
	if o.amount > 0 and s.balance < o.amount + reserve:
		s.fund = {"op":o.duplicate(true), "reserve":reserve, "step":"choose"}
	else:
		_commit(o)

func _commit(o: Dictionary) -> void:
	if o.amount > 0:
		var charges = o.get("charges",[[o.get("ledger",o.label),o.amount,o.category]])
		for c in charges:
			_entry("expense",c[0],c[1],c[2])
		_note(Data.money(-o.amount))
	if o.has("income"):
		_entry("income",o.ledger,o.income,"兼职")
		_note(Data.money(o.income,true))
		s.payday = 0
	if o.has("product"):
		var item = Data.GOODS[o.product]
		s.purchases.append({"id":item[0],"name":item[1],"series":item[2],"category":item[3],"day":s.day,"price":item[4]})
		_note("已收藏「"+item[1]+"」")
		_status(o.mood,{})
		_history("校园联动",item[2],item[1]+"  "+Data.money(item[4]))
		return
	var v: Dictionary = s.current
	var action = o.label + ("  "+Data.money(o.amount) if o.amount else "")
	_read(v,action)
	var w: Dictionary = s.meals.back()
	var more: Array = o.follow.duplicate()
	var reply: String = o.reply
	var f: Dictionary = s.flags
	f[v.id] = o.id
	_status(o.mood,o.ties)
	match v.id:
		"breakfast","retry":
			var q: Dictionary = o.quote
			var unusual = q.kind != "正常"
			w.retry = unusual and v.id == "breakfast"
			w.bp = 60 if q.tail else q.price
			w.plan = "固定早餐" if q.tail else q.summary
			if unusual:
				w.special[s.day] = q.kind
				if q.kind == "吃太多": w.over += 1
				_status(-3 if q.kind == "吃不饱" else -2,{})
		"lunch","dinner":
			w[v.id] = o.item
		"lecture","classroom":
			match w.special.get(s.day,""):
				"吃不饱": more.append("hungry")
				"吃太多": more.append("stuffed")
		"hungry","attendance":
			s.attendance.append({"day":s.day,"period":"上午" if v.id == "hungry" else "下午","skipped":o.id == "skip"})
			if o.id == "skip":
				s.skips += 1
				if v.id == "hungry":
					var roll = s.rolls.pop_front()
					more.append("counselor" if roll < 35 else ("meet" if roll < 60 else "stall"))
			else:
				s.stays += 1
				if v.id == "hungry": s.attended_hungry += 1
		"tea_first","tea_net","tea_out":
			if o.id == "no": s.refused += 1
		"meet":
			if o.id=="yes": f.radio_invited=true
		"homework","refusal":
			if o.id == "help" and (f.internet == "no" or f.birthday == "no"):
				more.append("refusal")
			else:
				s.homework = {"paid":"付费代做","self":"独立完成","help":"室友协助"}[o.id]
				if o.id == "help": reply = "室友帮忙理清了思路，作业已完成。"
		"shift":
			if o.id == "take": s.payday = s.day+7
		"aid0","aid1","aid2":
			s.aided.append(v.who)
	if v.id in ["internet","birthday","ktv","homework","refusal","dinner_out","movie","shift","family"]:
		s.moments.append({"day":s.day,"title":v.title,"choice":o.label})
	if not reply.is_empty():
		var result = book.page(v.bg,v.time,-2 if v.id in ["homework","refusal","attendance","period"] else -1,v.title,reply)
		result.id = v.id+"."+o.id
		more.push_front(result)
	s.queue = more + s.queue
	_advance()

func _fund_view() -> Dictionary:
	var fund: Dictionary = s.fund
	var o: Dictionary = fund.op
	var required: int = o.amount+fund.reserve
	var bg = s.current.bg
	var now = s.current.time
	var options = []
	match fund.step:
		"choose":
			var detail = "%s  %s，手里还差 %s。" % [o.get("ledger",o.label), Data.money(o.amount), Data.money(required-s.balance)]
			if fund.reserve > 0: detail += " 其中要给今天的电话费留 50 元。"
			options = [book.opt("room","找室友借 200 元"),book.opt("bro","找好兄弟借 200 元"),book.opt("parents","找爸妈要 500 元"),book.opt("credit","通过「花吧」借 200 元")]
			if not o.get("must",false):
				options.append(book.opt("cancel","重选餐食" if o.get("reorder",false) else ("回去改选" if s.current.id in ["homework","refusal"] else "取消这笔消费")))
			return book.page(bg,now,-2,"余额不足",detail,options,"fund",{"id":"fund.choose"})
		"room":
			for i in range(3):
				options.append(book.opt("mate"+str(i),"%s     关系 %d" % [Data.MATES[i], s.ties[i]]))
			options.append(book.opt("back","再想想"))
			return book.page(bg,now,-2,"找哪位室友？","借款金额 200 元。对方没借出，或借完仍不够，会自动进入家人群聊。",options,"fund",{"id":"fund.room"})
		"result":
			return book.page(bg,now,fund.who,fund.head,fund.body,[book.opt("done","打开家人群聊" if s.balance < required else "完成原付款")],"fund",{"id":"fund.result"})
		_:
			return book.page(bg,now,-2,"家人群聊","爸妈转来一笔生活费。",[book.opt("receive","收下 500 元并继续付款")],"chat",{"id":"fund.parents","lines":_family_lines()})

func _family_lines() -> Array:
	if s.supplement == 0: return Data.PARENT_CHAT
	if s.supplement == 5000: return Data.SECOND_CHAT
	return Data.REPEAT_CHAT

func _fund_choice(id: String) -> bool:
	var fund: Dictionary = s.fund
	var o: Dictionary = fund.op
	var valid_action = false
	for c in _fund_view().options:
		if c.id == id: valid_action = true
	if not valid_action: return false
	_touch()
	if id == "cancel":
		s.fund = {}
		_note("已取消，未扣款")
	elif id == "back": fund.step = "choose"
	elif id == "room": fund.step = "room"
	elif id == "parents": fund.step = "parents"
	elif id == "receive" or id == "done":
		if id == "receive":
			for line in _family_lines(): _history(line[0],line[1])
			_entry("income","爸妈补发生活费",5000,"补发")
			_note("生活费 +¥500")
			_status(-7,{})
		if s.balance < o.amount+fund.reserve:
			fund.step = "parents"
		else:
			s.fund = {}
			_commit(o)
	else:
		var who = int(id.right(1)) if id.begins_with("mate") else -2
		var refused = who >= 0 and s.ties[who] < 45
		var from_name = Data.MATES[who] if who >= 0 else ("好兄弟" if id == "bro" else "「花吧」")
		fund.step = "result"
		fund.who = who
		if refused:
			fund.head = from_name+" 没有借出这笔钱"
			fund.body = "抱歉，这段时间我也有点紧，手里剩下的刚够吃饭。要不，跟家里商量一下？"
		else:
			fund.head = from_name+"  ·  到账 200 元"
			if who >= 0: fund.body = ["先拿去顶一下。今天晚饭可别给我省了。","我给你转了两百。先把眼前的事处理完，咱们晚点再一起算算。","到账了吗？刚才在排练，差点没听见手机响。"][who]
			elif id == "bro": fund.body = "哟，大财主也有找我周转的一天！两百块已经过去了，记得查收啊。"
			else: fund.body = "游戏内借款已到账。本月无需操作还款，月末将单独列出未还金额。"
			_entry("debt",from_name+"借款",2000,from_name)
			_status(-6,{})
		_history(from_name,fund.body)
	return true

func report() -> Dictionary:
	return Report.build(s)
