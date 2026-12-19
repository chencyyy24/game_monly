extends SceneTree
## 文档中的边界用例。金额均按角断言，额外检查流水守恒、幂等和读档。
const Run=preload("res://core/run.gd")
const Data=preload("res://core/catalog.gd")
const Archive=preload("res://core/archive.gd")
const Report=preload("res://core/report.gd")
var failures=0
var checks=0
var all_titles={}
var g
var path=""
var base
var r
var seed_value=338

func _initialize():
	path=OS.get_environment("TEMP").path_join("campus-verification-"+str(OS.get_process_id()))
	_breakfast()
	_lesson()
	_money()
	_refusal_route()
	_store()
	_invites()
	_ledger()
	_earnings()
	_persistence()
	_thresholds()
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
	print("CASES assertions=",checks," failures=",failures," titles=",all_titles.keys())
	quit(1 if failures else 0)

func expect(value,description):
	checks+=1
	if value: return true
	if failures<14:
		var scene="none" if not g else ("end" if g.s.closed else g.view().id)
		push_error("%s @ D%d %s" % [description,0 if not g else g.s.day,scene])
	failures+=1
	return false

func new_game(gender="f",budget=1200,key=338):
	g=Run.new()
	g.start(budget,gender,key)
	expect(g.s.current.id=="wake" and g.s.mood==70 and g.s.ties==[50,50,50],"开局状态")
	expect(g.s.budget==g.s.balance and g.s.balance==budget*10,"生活费到账")
	expect(g.s.day==1 and g.s.meals.size()==1,"开局日期")

func action(id,payload=null):
	var before=g.s.rev
	expect(g.choose(id,payload),"无法提交 "+id)
	expect(g.s.rev==before+1,"一次选择只推进一次")
	expect(Run.valid(g.s),"选择后资金或档案无效")
	return g.view()

func options():
	var ids=[]
	for o in g.view().options: ids.append(o.id)
	return ids

func default_step():
	var v=g.view()
	match v.kind:
		"read","cut","special": action("next")
		"breakfast": action("order",{0:1})
		"meal": action("order",0 if v.id=="lunch" else 5)
		"tea": action("no")
		"chat": action("receive")
		"fund": action("parents" if v.id=="fund.choose" else v.options[0].id)
		_:
			var id=""
			var amount=99999
			for o in v.options:
				if o.amount<amount:
					id=o.id
					amount=o.amount
			action(id)

func until(target,day=0):
	for count in range(400):
		if g.s.closed: break
		if g.view().id==target and (not day or g.s.day==day): return true
		default_step()
		if failures>25: return false
	if target=="end" and g.s.closed: return true
	return expect(false,"没能到达 "+target+" day="+str(day))

func _pin_balance(value):
	# 人造测试前置状态，仅为精确覆盖短缺 0.5 元和关系阈值。
	var cost=g.s.balance-value
	g._entry("expense","测试前置支出",cost,"其他")
	expect(g.s.balance==value and Run.valid(g.s),"设置测试余额")

func _count(title):
	var n=0
	for entry in g.s.ledger:
		if entry.title==title: n+=1
	return n

func clone():
	var copy=Run.new()
	var state=bytes_to_var(var_to_bytes(g.s))
	var snapshot=g.view().duplicate(true)
	expect(copy.restore(state) and copy.view()==snapshot,"付款读档保持当前节点")
	g=copy

func _breakfast():
	expect(Data.breakfast_quote(1,{8:2,14:1}).amount==1260,"早餐正常")
	expect(Data.breakfast_quote(1,{8:3}).kind=="吃太多","三份主食")
	expect(Data.breakfast_quote(1,{1:4}).kind=="吃太多","四份小食")
	expect(Data.breakfast_quote(1,{2:6}).is_empty(),"六份无效")
	for again in [false,true]:
		new_game()
		until("breakfast")
		var initial=g.s.balance
		expect(not g.choose("order",{0:6}) and not g.choose("order",{}),"空单和超量不推进")
		action("order",{7:1})
		expect(g.s.balance==initial-20,"茶叶蛋 2 元")
		until("hungry")
		action("stay")
		expect(g.s.attended_hungry==1 and 1 in Report.stamps(g.s),"早餐不旷课")
		until("retry",2)
		initial=g.s.balance
		action("order",{7:1} if again else {0:1})
		expect(g.s.balance==initial-(320 if again else 300),"补选餐费")
		expect(not g.s.meals[0].retry,"只允许补选一次")
		until("breakfast",8)
		expect(_count("固定早餐（余下 5 天）")==int(again),"剩余五天仅扣一次")
		expect(g.s.stays==(2 if again else 1),"两次饥饿独立触发")
	new_game()
	until("breakfast")
	action("order",{8:3})
	until("retry")
	action("order",{1:3,8:1})
	expect(2 in Report.stamps(g.s),"同周超量")
	for pair in [[0,"counselor"],[34,"counselor"],[35,"meet"],[59,"meet"],[60,"stall"],[99,"stall"]]:
		new_game()
		until("breakfast")
		action("order",{7:1})
		until("hungry")
		g.s.rolls[0]=pair[0]
		action("skip")
		clone()
		expect(action("next").id==pair[1],"旷课概率边界")

func _lesson():
	new_game()
	until("breakfast",15)
	action("order",{8:3})
	until("retry",16)
	action("order",{7:1})
	until("hungry",16)
	action("skip")
	until("period")
	var balance=g.s.balance
	var mood=g.s.mood
	action("buy")
	expect(g.s.balance==balance-200 and g.s.mood==mood,"经期费用 20 且无额外情绪影响")
	until("attendance")
	action("stay")
	expect(g.s.attendance==[{"day":16,"period":"上午","skipped":true},{"day":16,"period":"下午","skipped":false}],"分别记录出勤")
	expect(1 not in Report.stamps(g.s),"下午出勤不能获早餐成就")
	until("homework")
	expect(options()==["help","paid"],"上午旷课阻止自己写")
	action("help")
	expect(options()==["paid"] and g.s.homework=="未完成","拒绝后只剩代做")
	_pin_balance(195)
	action("paid")
	expect("cancel" not in options(),"无备选的代做必须解决欠款")
	action("parents")
	action("receive")
	expect(g.s.homework=="付费代做" and _count("作业代做")==1,"付费后完成")
	new_game()
	until("homework")
	g.s.ties=[80,80,80]
	expect("self" in options(),"经期不旷课可以自己写")
	action("help")
	expect(options()==["self","paid"],"关系高仍拒绝，保留自己写")
	_pin_balance(50)
	action("paid")
	action("cancel")
	action("self")
	expect(g.s.homework=="独立完成" and not _count("作业代做"),"改选未扣代做费用")
	new_game("m")
	until("internet")
	action("go")
	until("birthday")
	action("gift3")
	until("homework")
	expect(not g.s.flags.has("period") and not options().has("self"),"没有遇到过出勤选择")
	g.s.ties=[0,0,0]
	action("help")
	expect(g.s.homework=="室友协助","帮忙与关系值无关")

func _money():
	for route in ["bro","credit","parents","refuse","mate"]:
		new_game()
		until("utility")
		_pin_balance(495)
		g.s.ties[0]=44 if route=="refuse" else 45
		action("pay")
		expect(not g.choose("cancel") and g.has_funding(),"水电费不能取消")
		clone()
		if route in ["mate","refuse"]:
			action("room")
			action("back")
			action("room")
			action("mate0")
		else: action(route)
		clone()
		if route!="parents":
			expect(not g.choose("done_twice"),"无效按钮不改变借款")
			action("done")
		if route in ["parents","refuse"]:
			expect(g.s.borrowed==0 and g.view().lines==Data.PARENT_CHAT,"拒绝不借款且家人群聊")
			action("receive")
			expect(g.s.balance==4995 and g.s.supplement==5000,"补发五百")
		else:
			expect(g.s.borrowed==2000 and g.s.balance==1995 and g.s.supplement==0,"借款二百与付款")
		expect(_count("宿舍电费")==1 and _count("饮用水费")==1,"水电分开记账")
		expect(not g.choose("receive") and not g.choose("done"),"禁止重复付款")
		expect(g.report().borrowed==0 and g.report().loans.is_empty(),"局内无借款明细")
		until("end")
		expect(not g.report().frugal,"有借款或补发不节俭")
		expect(g.report().loans.size()==int(route not in ["parents","refuse"]),"结算展示借款")
	new_game()
	until("phone")
	_pin_balance(500)
	g.buy(0)
	expect(g.s.fund.reserve==500,"提前保护必缴话费")
	action("cancel")
	action("pay")
	expect(g.s.balance==0 and _count("校园卡电话费")==1,"余额为零继续")
	expect(not g.choose("order",-1) and not g.choose("order",999),"异常餐号")
	action("order",9)
	action("cancel")
	expect(g.view().id=="lunch" and g.s.balance==0 and g.s.meals[0].lunch==-1,"餐单取消")
	action("order",0)
	action("parents")
	action("receive")
	expect(g.s.balance==4300 and g.s.meals[0].lunch==0,"改选后只付新餐")
	# 当前所有商品低于 200 元，此测试将待付款金额提高到 250，验证通用兜底路径。
	new_game()
	until("movie")
	_pin_balance(0)
	action("bus")
	g.s.fund.op.amount=2500
	action("credit")
	action("done")
	expect(g.view().id=="fund.parents" and g.s.borrowed==2000,"借款仍不足自动找父母")
	action("receive")
	expect(g.s.balance==4500 and g.s.supplement==5000,"原订单只扣一次")

func _refusal_route():
	# 完全通过普通选项和联动购买触发室友拒借，不调整余额或关系。
	new_game()
	until("record")
	action("later")
	until("birthday")
	action("no")
	expect(g.s.ties[2]==42,"推掉录音、生日未送礼后关系低于 45")
	var prior=0
	for i in range(42):
		if g.has_funding() or g.s.closed: break
		if g.s.day!=prior:
			prior=g.s.day
			for n in range(9):
				if Data.can_buy(g.s,n): expect(g.buy(n),"日常购买")
				if g.has_funding(): break
		else:
			default_step()
	if not expect(g.has_funding(),"正常游玩可触发缺口"): return
	var cost=g.s.fund.op.amount
	var wallet=g.s.balance
	action("room")
	action("mate2")
	expect(g.s.borrowed==0 and g.view().title.contains("没有借出"),"关系不足确实拒借")
	action("done")
	clone()
	action("receive")
	expect(g.s.balance==wallet+5000-cost and g.s.supplement==5000,"拒借后补款，继续原订单")
	until("end")
	expect(g.s.closed and not g.report().frugal,"完整拒借路线可结算")

func _store():
	new_game()
	for i in range(9):
		var item=Data.GOODS[i]
		var limits={"联动奶茶":[18,29],"游戏皮肤":[38,168],"徽章":[12,25],"毛绒挂件":[39,99],"收藏手办":[69,199]}[item[3]]
		expect(item[4]>=limits[0]*10 and item[4]<=limits[1]*10,"商品区间")
	expect(g.buy(0) and g.buy(3) and not g.buy(0) and not g.buy(3),"独立限购")
	clone()
	until("alarm")
	expect(g.buy(0) and not g.buy(3),"次日奶茶刷新，皮肤仍限购")
	expect(3 not in Report.stamps(g.s) and g.report().count==2,"同款奶茶不重复计数")
	expect(g.buy(1) and g.buy(4),"同系列购买")
	expect(3 in Report.stamps(g.s) and 4 in Report.stamps(g.s),"奶茶和皮肤成就")
	for i in [5,7,8]: expect(g.buy(i),"周边")
	expect(5 in Report.stamps(g.s),"三款周边")
	_pin_balance(0)
	var n=g.s.purchases.size()
	expect(g.buy(2) and g.has_funding(),"联动缺钱")
	clone()
	action("cancel")
	expect(g.s.purchases.size()==n and Data.can_buy(g.s,2),"取消不占限购")
	g.buy(2)
	action("parents")
	clone()
	action("receive")
	expect(g.s.purchases.size()==n+1 and not Data.can_buy(g.s,2) and g.view().id=="alarm","联动补款不跳主线")
	expect(g.s.purchases.back()=={"id":"peach","name":"桃气月兔","series":"月台小店","category":"联动奶茶","day":2,"price":290},"商品完整记录")
	for lines in [Data.SECOND_CHAT,Data.REPEAT_CHAT]:
		_pin_balance(0)
		until("fund.choose")
		action("parents")
		expect(g.view().lines==lines,"多次补发对话")
		action("receive")
	until("end")
	expect("家庭财政支援" in g.report().titles and "收藏爱好者" in g.report().titles,"补发与购买称号")

func _invites():
	new_game()
	g.buy(0)
	g.buy(1)
	until("internet")
	action("go")
	until("birthday")
	action("gift3")
	expect(g.s.refused==2,"生日奶茶非奶茶邀约")
	_pin_balance(375)
	action("yes")
	action("cancel")
	expect(g.view().id=="ktv" and g.s.flags.birthday=="gift3" and not g.s.flags.has("ktv") and not _count("KTV 分摊"),"取消 KTV 保留礼物")
	action("yes")
	action("bro")
	clone()
	action("done")
	expect(_count("KTV 分摊")==1 and g.s.balance==1995,"重选 KTV 只支付一次")
	until("dinner_out")
	var paid=g.s.spent
	expect(g.s.meals[2].dinner==5,"已付鸡排饭")
	action("go")
	until("pop")
	action("no")
	expect(g.s.spent==paid+250 and _count("聚餐补差价")==1,"差额 25，拒喝仍可逛街")
	expect(g.s.refused==3 and 0 in Report.stamps(g.s) and 3 in Report.stamps(g.s),"拒喝成就与收藏共存")
	until("movie")
	action("radio")
	until("end")
	expect("校园社交达人" in g.report().titles,"四次社交")
	new_game()
	until("end")
	expect(g.s.refused==1 and not g.s.flags.has("tea_net") and not g.s.flags.has("ktv") and not g.s.flags.has("tea_out"),"未参加不触发后续")
	expect("宿舍宅人" in g.report().titles,"宅人称号")

func _ledger():
	for budget in Data.BUDGETS:
		new_game("f",budget)
		# 排除不可免的打印支线，用纯基础三餐和固定账单验算文档示例。
		g.s.draws={}
		until("end")
		var report=g.report()
		expect(report.spent==9900 and report.balance==budget*10-9900,"基础开销 990")
		expect(report.frugal and "精打细算" in report.titles,"四档统一节俭")
		expect(report.categories[0].amount==8400,"三餐 840")
		expect(report.ledger.size()==18,"开局 1 笔 + 三餐 12 笔 + 固定 5 笔")
		expect(report.day_moods.size()==28,"每日心情")
		var previous=70
		expect(report.mood_journal.size()==28,"每晚一条明细")
		for note in report.mood_journal:
			expect(note.start==previous and note.end==report.day_moods[note.day-1],"日记首尾与曲线一致")
			expect(note.start+note.event+note.food-note.calm==note.end,"逐日心情守恒")
			previous=note.end
		if budget==1200: base=g.s.duplicate(true)
	new_game()
	until("dinner")
	g.s.mood=50
	action("order",5)
	expect(g.s.mood==50,"午餐 -1、晚餐 +1 只结算一天")
	g.s.mood=0
	until("end")
	expect(g.s.closed,"情绪低谷不会中断游戏")
	new_game()
	until("dinner_out")
	g.s.mood=30
	action("go")
	expect(g.s.mood==35,"聚餐单独增加 5 点")
	until("pop")
	action("no")
	until("reflection",21)
	var evening=g.s.mood
	expect(evening==36,"只逛逛也有 1 点心情")
	until("week4")
	expect(g.s.mood==evening-1,"午餐 -1，不叠加原晚餐 +1")
	new_game()
	until("dinner_out")
	g.s.mood=30
	action("no")
	until("week4")
	expect(g.s.mood==30,"未聚餐仍结算原晚饭")
	for day in [7,14,21,27]:
		new_game()
		until("reflection",day)
		for lv in [0,19,20,39,40,69,70,89,90,100]:
			g.s.mood=lv
			var note=g.book.get_event("reflection",g.s)
			expect((note.kind=="special")==(lv<20 or lv>=90),"五档心情")
	for value in [79,80]:
		new_game()
		until("homework")
		g.s.ties=[value,50,50]
		until("delivery")
		expect(("aid0" in g.s.queue)==(value>=80),"室友主动帮助阈值")

func _earnings():
	new_game()
	g.s.draws={11:"shift"}
	until("shift")
	action("take")
	expect(g.s.earned==0 and g.s.payday==18,"短班未提前发薪")
	until("payday")
	clone()
	expect(g.s.day==18 and g.s.earned==0,"D + 7 发薪")
	action("got")
	until("end")
	expect(g.s.earned==600 and _count("校内短班报酬")==1,"短班一次到账")

func _persistence():
	var db=Archive.new(path)
	g=Run.new()
	g.restore(base)
	expect(db.commit(0,g,true) and db.commit(0,g),"保存节俭月")
	expect(db.slots[0].history.size()==1 and db.slots[0].frugal_ever,"同月重复保存")
	new_game("m",2000)
	expect(db.commit(0,g,true),"开始新局")
	g.buy(4)
	g.buy(3)
	until("end")
	db.commit(0,g)
	new_game()
	db.commit(1,g,true)
	var disk=Archive.new(path)
	expect(disk.slots[0].history.size()==2 and disk.slots[0].frugal_ever and not disk.slots[0].history.front().frugal,"普通一局保留节俭记录")
	expect(disk.slots[1].history.is_empty() and not disk.slots[1].frugal_ever and disk.slots[1].awards.is_empty(),"其他槽独立")
	expect(disk.slots[0].history.back().ledger.size()==18 and not disk.slots[0].tuition_triggered,"旧月不变")
	expect(4 in disk.slots[0].awards and g.s.unlocks.is_empty(),"永久成就与当局分开")
	var original=g.s.duplicate(true)
	clone()
	expect(original==g.s and not g.s.draws.is_empty(),"存档不重抽")
	# 人为截断主文件，备份必须保留上一份有效版本。
	var file=FileAccess.open(path.path_join("slot0.sav"),FileAccess.WRITE)
	file.store_string("damaged")
	file.close()
	disk=Archive.new(path)
	expect("slot0" in disk.recovered and disk.slots[0].frugal_ever,"恢复最近备份")
	# 一次完整写入后在替换主档前断电，应优先读取 .new，后续仍可正常存盘。
	var target=path.path_join("slot1.sav")
	g.next()
	expect(disk.commit(1,g),"第二次写入")
	expect(DirAccess.rename_absolute(target,target+".new")==OK,"模拟中断")
	disk=Archive.new(path)
	expect("slot1" in disk.recovered and disk.slots[1].run==g.s,"新快照优先于旧备份")
	expect(disk.commit(1,g) and not FileAccess.file_exists(target+".new"),"中断后恢复写入")
	for key in ["borrowed","mood","current","queue","time_played","ties","budget","closed"]:
		var damaged=g.s.duplicate(true)
		damaged[key]=null
		expect(not Run.valid(damaged),"异常存档字段 "+key)
	var malformed=disk.slots[1].duplicate(true)
	malformed.run.erase("spent")
	var bytes=var_to_bytes(malformed)
	file=FileAccess.open(target,FileAccess.WRITE)
	file.store_buffer(disk._hash(bytes))
	file.store_buffer(bytes)
	file.close()
	disk=Archive.new(path)
	expect("slot1" in disk.recovered and disk.slots[1].run==g.s,"校验和正确但字段损坏时恢复备份")
	# 临时目录不可写时，记录只保留在当前进程；重试不重复结算。
	disk.root=path.path_join("missing")
	g.restore(base)
	expect(not disk.commit(2,g,true) and disk.pending.has(2),"未落盘进度可识别")
	expect(not disk.retry_pending() and disk.slots[2].updated.is_empty(),"失败时不伪造保存时间")
	disk.root=path
	expect(disk.retry_pending() and disk.pending.is_empty(),"恢复写入")
	var restored=Archive.new(path)
	expect(restored.slots[2].history.size()==1 and restored.slots[2].run==base,"重试后账单仅一份")

func _thresholds():
	for amount in [10995,11000,11005]:
		for debt in [0,2000]:
			for aid in [0,5000,10000]:
				var snap=base.duplicate(true)
				snap.spent=amount
				snap.borrowed=debt
				snap.supplement=aid
				snap.balance=snap.budget-amount+debt+aid
				var report=Report.build(snap)
				expect(report.frugal==(amount<=11000 and debt==0 and aid==0),"节俭边界")
				expect(("家庭财政支援" in report.titles)==(aid>=10000),"家庭支援门槛")
				expect(("负债前行" in report.titles)==(debt>0),"负债称号")
				for award in report.titles: all_titles[award]=true
	for amount in [0,495,500]:
		for debt in [0,2000]:
			var snap=base.duplicate(true)
			snap.borrowed=debt
			snap.balance=amount
			snap.spent=snap.budget+debt-amount
			var earned=Report.build(snap).titles
			expect(("月光大学生" in earned)==(amount<500 and debt==0),"月光只看无债且低于 50")
			for award in earned: all_titles[award]=true
