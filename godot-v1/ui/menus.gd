extends "res://ui/paper.gd"
## 开局与存档。只有在最后一次确认后才替换旧进度。
var gender="f"
var budget=1500
var choices

func build():
	match page_id:
		"new": _modes()
		"slots": _slots()
		"setup": _setup()
		"pause": _pause()
		"tutorial": _tutorial()
		"quit","overwrite","home": _confirm()
		"unsaved": _unsaved()

func _modes():
	var q=modal("选择模式",1220,698,"","calendar")
	var current=hit(q,"month",48,138,545,496,app.open.bind("slots",{"new":true}),PAPER,WHEAT,24,TEAL,3,7)
	var future=box(q,628,138,544,496,FAINT,24,LINE,2)
	for j in range(2):
		var host=[current,future][j]
		var photo=picture(host,art.scene(["avenue","library"][j]),16,16,512,256,TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		if j: photo.modulate=Color("b1bab49e")
		pill(host,["月度模式","学期模式"][j],32,33,149,46,TEAL if j==0 else SUB,PAPER,26)
		txt(host,["玩一个月","体验整个学期"][j],31,296,405,68,45,INK if not j else SUB,LEFT,Title)
		paragraph(host,["从月初的第一声闹铃开始。\n和室友一起，过完四周的校园生活。","下学期的故事还在准备中。"][j],32,376,482,111,26,SUB)
		mark(host,"next" if not j else "lock",451,308,49,49,TEAL if not j else SUB)
	pill(future,"暂未开放",31,431,142,43,LINE,SUB,24)
	txt(q,"28 个剧情日    ·    预计 10–30 分钟    ·    每次选择后自动保存",55,644,1110,38,23,SUB,CENTER)

func _slots():
	var fresh=params.new
	var q=modal("选择存档",1430,730,"新游戏   /   选择记录这一个月的位置" if fresh else "继续游戏   /   也可以翻看往月账单","book")
	for i in range(3):
		var slot=app.db.slots[i]
		var occupied=not slot.run.is_empty()
		var s=slot.run
		var x=48+451*i
		var item=box(q,x,144,430,497,PAPER,22,LINE,2,5)
		pill(item,"存档  %02d" % (i+1),26,24,152,46,[MINT,WHEAT,Color("eddef5")][i],INK,26)
		txt(item,"已完成 %d 局" % slot.history.size(),204,25,196,45,24,SUB,RIGHT)
		if occupied:
			var face=art.mood(s.gender,Data.level(s.mood))
			picture(item,face,24,104,151,147)
			txt(item,Data.HERO[s.gender],190,90,205,60,39,INK,LEFT,Title)
			txt(item,"已结算" if s.closed else "第 %d 天  ·  %s" % [s.day,Data.weekday(s.day)],191,154,209,41,27,TEAL)
			txt(item,"余额 "+Data.money(s.balance),191,205,204,40,27,INK)
			dashed(item,26,264,375)
			var pending=app.db.pending.has(i)
			txt(item,"尚未写入磁盘" if pending else "保存于  "+slot.updated.left(16),25,276,380,48,23,ORANGE if pending else SUB,CENTER)
		else:
			mark(item,"pen",171,119,88,88,Color("b5b9a8"))
			txt(item,"空白手帐",40,217,350,53,33,SUB,CENTER)
		if fresh:
			button(item,"slot"+str(i),"使用这个存档",26,339,377,68,app.open.bind("setup",{"index":i}),"primary",30,"next")
		elif occupied and not s.closed:
			button(item,"slot"+str(i),"继续游戏",26,339,377,68,app.resume.bind(i),"primary",30,"play")
		elif not slot.history.is_empty():
			button(item,"slot"+str(i),"查看最近一次结算",26,339,377,68,app.open.bind("report",{"data":slot.history[0]}),"primary",29,"book")
		else:
			button(item,"slot"+str(i),"还没有进度",26,339,377,68,Callable(),"off",28,"",true)
		if slot.history.size()>0:
			button(item,"past"+str(i),"历次月末账单",27,418,375,59,app.open.bind("history",{"index":i}),"bare",25,"history")
	txt(q,"三个存档独立记录。开始新的一局后，之前的月末账单与成就仍会保留。",41,655,1348,52,25,SUB,CENTER)

func _setup():
	var q=modal("新的一月",1440,838,"存档 %02d    /    月度模式" % (params.index+1),"pen")
	txt(q,"选一个你想体验的角色",51,120,620,60,33,INK)
	txt(q,"这一个月，有多少生活费？",771,120,614,60,33,INK)
	choices=block(q)
	_draw_choices()
	dashed(q,45,680,1350)
	button(q,"cancel","返回",49,717,207,74,close,"light",29,"back")
	txt(q,"生活费将在第一天早上到账",464,725,505,58,26,SUB,RIGHT)
	button(q,"start","开始这个月",1013,715,377,77,_begin,"primary",33,"next")

func _draw_choices():
	clear(choices)
	for j in range(2):
		var key=["f","m"][j]
		var active=key==gender
		var q=hit(choices,"gender_"+key,50+337*j,202,316,447,_gender.bind(key),
			[Color("ffedc3"),Color("deeef0")][j] if active else PAPER,WHEAT,20,TEAL if active else LINE,4 if active else 2,5 if active else 0)
		var clip=block(q,4,5,308,363)
		clip.clip_contents=true
		picture(clip,art.actor(key,-1),7,8,294,566)
		var footer=box(q,4,362,308,81,TEAL if active else FAINT,15)
		txt(footer,Data.HERO[key]+"    "+["女生","男生"][j],8,3,292,74,32,PAPER if active else INK,CENTER)
		if active:
			box(q,250,17,48,48,TEAL,24)
			mark(q,"check",259,26,30,30,PAPER)
	for j in range(4):
		var yuan=Data.BUDGETS[j]
		var active=budget==yuan
		var q=hit(choices,"budget"+str(yuan),773,202+j*116,616,99,_budget.bind(yuan),MINT if active else PAPER,
				WHEAT,20,TEAL if active else LINE,3 if active else 2,3 if active else 0)
		box(q,26,32,35,35,TEAL if active else PAPER,20,TEAL if active else LINE,3)
		if active: mark(q,"check",32,38,23,23,PAPER)
		txt(q,Data.money(yuan*10),80,12,167,74,42,FOREST)
		txt(q,Data.BUDGET_HELP[j],258,19,340,60,26,SUB)

func _gender(value):
	gender=value
	_draw_choices()

func _budget(value):
	budget=value
	_draw_choices()

func _begin():
	var i=params.index
	if not app.db.slots[i].run.is_empty():
		app.open("overwrite",{"index":i,"budget":budget,"gender":gender})
	else:
		app.start(i,budget,gender)

func _pause():
	var s=app.game.s
	var q=modal("暂停一下",742,708,"存档 %02d   /   第 %d 天" % [app.slot+1,s.day],"pause")
	picture(q,art.mood(s.gender,Data.level(s.mood)),75,116,151,145)
	txt(q,Data.HERO[s.gender],263,129,345,61,37,INK,LEFT,Title)
	txt(q,"本月余额  "+Data.money(s.balance),263,189,399,53,29,TEAL)
	button(q,"resume","继续游戏",67,292,608,74,close,"primary",32,"play")
	button(q,"settings","设置",67,384,293,70,app.open.bind("settings"),"light",28,"settings")
	button(q,"awards","成就",382,384,293,70,app.open.bind("awards"),"light",28,"medal")
	button(q,"home","返回主菜单",67,473,608,70,app.open.bind("home"),"light",28,"home")
	button(q,"quit","退出游戏",67,559,608,66,app.open.bind("quit"),"bare",27,"exit")
	var pending=app.db.pending.has(app.slot)
	txt(q,"存档尚未写入磁盘，请检查空间和权限。" if pending else "自动保存于  "+app.db.slots[app.slot].updated,32,638,678,39,22,ORANGE if pending else SUB,CENTER)

func _confirm():
	var label="退出游戏"
	var info="确定要离开梧桐湾吗？"
	var action=app.quit_game
	var kind="danger"
	if app.game and not app.game.s.closed: info="退出前会自动保存。下次可以从这里继续。"
	if page_id=="overwrite":
		label="确认开始新游戏"
		info="将替换存档 %02d 的当前进度。已完成的月末账单、节俭记录和永久成就都会保留。" % (params.index+1)
		action=app.start.bind(params.index,params.budget,params.gender)
	elif page_id=="home":
		label="返回主菜单"
		info="当前进度将自动保存。下次选择「继续游戏」即可回来。"
		action=app.home
		kind="primary"
	var q=modal(label,794,382,"","book" if page_id=="overwrite" else "exit")
	txt(q,info,60,114,674,128,30,INK,CENTER,Body,true)
	button(q,"cancel","取消",57,260,313,71,close,"light",29)
	button(q,"confirm","确认覆盖" if page_id=="overwrite" else label,403,260,330,71,action,kind,29)

func _unsaved():
	var quitting=params.quitting
	var q=modal("进度还没保存",956,408,"","book")
	var detail="现在退出会丢失未保存的进度，已保存的记录仍然保留。" if quitting else "回到主菜单后仍能继续这一局，关闭游戏前请重试保存。"
	txt(q,"请检查磁盘空间和写入权限。\n"+detail,45,119,866,133,30,INK,CENTER,Body,true)
	button(q,"cancel","取消",48,285,210,72,close,"light",29)
	button(q,"discard","仍然退出" if quitting else "先回主菜单",282,285,295,72,app.quit_game.bind(true) if quitting else app.home.bind(true),"danger",28)
	button(q,"retry","重试保存",601,285,307,72,_retry,"primary",29)

func _retry():
	var quitting=params.quitting
	app.back()
	if quitting: app.quit_game()
	else: app.home()

func _tutorial():
	var section=params.section
	var details={
		"breakfast":["食堂怎么点？","点食物卡片加一份，点减号撤回。先看搭配和本次实付，再按确认。","每周只在周一选三餐。早餐太少或太多，第二天还有一次重新搭配的机会。","cup"],
		"phone":["第一笔固定账单","电话费需要亲自点击「支付」。付款后，余额和账本会一起更新。","以后遇到款项不够时，可以借钱或找爸妈。非必付的消费还能改选。","wallet"],
		"ledger":["翻一翻本月账本","这里能查每笔花费和本周订好的三餐。点击左上角的日期，可以按天回看剧情。","点击主角头像看心情日记，点击三位室友查看关系。借款和欠款统一在月末展示。","book"]
	}[section]
	on_back=_finish_tip.bind(false)
	var q=modal(details[0],914,497,"新生指南",details[3])
	paragraph(q,details[1],60,143,795,97,31)
	paragraph(q,details[2],60,252,797,103,27,SUB)
	button(q,"skip_tutorial","跳过全部引导",58,371,328,75,_finish_tip.bind(true),"bare",27,"fast")
	button(q,"got_it","知道了",520,369,333,77,_finish_tip.bind(false),"primary",29,"check")

func _finish_tip(skip):
	var info=app.game.s.tutorial
	info[params.section]=true
	if skip: info.skip=true
	app.back()
	app.save()
