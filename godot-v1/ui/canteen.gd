extends "res://ui/paper.gd"
## 菜单只是草稿。下单前展示预付天数、单日单价与当次实扣。
# 10–15 来自午餐图集，16–31 来自独立的奶茶图集。顺序对应普通邀约菜单。
const TEA_ART=[10,11,16,17,18,19,20,21,12,22,23,15,24,25,26,27,28,13,29,30,31]
var state
var current
var draft
var tiles
var footer
var plate
var remaining
var tag
var breakfast=false
var tea=false

func build():
	state=app.game.s
	current=app.game.view()
	draft=params.draft
	breakfast=current.kind=="breakfast"
	tea=current.kind=="tea"
	plate=box(self,73,151,1774,888,Color("fff9eafc"),33,WHITE,3,18)
	mark(plate,"cup" if tea else "leaf",39,20,53,54,TEAL if tea else Color("ecaa35"),9 if not tea else 0)
	var title=current.title
	var title_w=width_of(title,43,Title)+8
	txt(plate,title,105,14,title_w,66,43,INK,LEFT,Title)
	var who=Data.MATES[current.who]+"说  “"+current.text+"”" if tea else current.text
	txt(plate,who,134+title_w,21,1558-title_w,59,26,SUB)
	dashed(plate,39,95,1695)
	tiles=block(plate,37,111,1703,593)
	footer=block(plate,39,732,1696,148)
	dashed(plate,39,717,1695)
	_draw_menu()
	slide(plate,Vector2(0,14))

func _draw_menu():
	clear(tiles)
	clear(footer)
	if breakfast or tea:
		for i in range(21): _small(i)
	else:
		for i in range(10): _meal(i)
	_receipt()

func _small(i):
	var count=draft.food.get(i,0) if breakfast else int(draft.index==i)
	var active=count>0
	var x=(i%7)*244
	var y=int(i/7)*199
	var item=Data.BREAKFAST[i] if breakfast else Data.TEA[i]
	var tile=hit(tiles,"item"+str(i),x,y,231,186,_choose.bind(i),
		MINT if active else PAPER,Color("ffeab5"),16,TEAL if active else LINE,3 if active else 2)
	if breakfast:
		picture(tile,art.item("breakfast",item[3]),49,0,133,103)
		txt(tile,item[0],8,96,216,42,29,INK,CENTER)
		txt(tile,Data.money(item[1]),14,135,91,42,28,ORANGE,CENTER)
		pill(tile,"够饱" if item[2] else "小份",119,138,95,37,WHEAT if item[2] else FAINT,SUB,21)
		if active:
			pill(tile,"×"+str(count),172,9,50,44,TEAL,PAPER,23)
			button(tiles,"minus"+str(i),"",x+6,y+7,52,48,_minus.bind(i),"light",24,"minus",false,17)
		else:
			mark(tile,"plus",183,14,32,32,TEAL)
	else:
		picture(tile,art.item("foods",TEA_ART[i]),8,8,89,108)
		txt(tile,item[0],98,14,124,50,25,TEAL,CENTER)
		txt(tile,Data.money(item[3]),98,57,124,54,31,ORANGE,CENTER)
		txt(tile,item[1],6,117,219,52,26,INK,CENTER)
		if active:
			box(tile,8,8,40,40,TEAL,20)
			mark(tile,"check",15,15,26,26,PAPER)

func _meal(i):
	var item=Data.MEALS[i]
	var active=draft.index==i
	var tile=hit(tiles,"item"+str(i),(i%5)*342,int(i/5)*299,327,284,_choose.bind(i),
		MINT if active else PAPER,WHEAT,20,TEAL if active else LINE,3 if active else 2)
	picture(tile,art.item("foods",i),55,-1,217,170)
	txt(tile,item[0],20,165,196,51,31)
	txt(tile,Data.money(item[1]),216,166,92,49,31,ORANGE,RIGHT)
	txt(tile,item[2],19,223,288,40,23,SUB)
	if active:
		box(tile,267,12,46,46,TEAL,23)
		mark(tile,"check",275,20,30,30,PAPER)

func _choose(i):
	if breakfast:
		if _count()>=5:
			app.flash("一顿最多选 5 份，可以先用减号调整")
			return
		draft.food[i]=draft.food.get(i,0)+1
	else:
		draft.index=i
	_draw_menu()

func _count():
	var n=0
	for qty in draft.food.values(): n+=qty
	return n

func _minus(i):
	if not draft.food.has(i): return
	draft.food[i]-=1
	if not draft.food[i]: draft.food.erase(i)
	_draw_menu()

func _reset():
	draft.food.clear()
	_draw_menu()

func _receipt():
	var label=""
	var hint=""
	var total=0
	var x=10
	if breakfast:
		var quote=Data.breakfast_quote(state.day,draft.food)
		if quote.is_empty():
			label="选 1–5 份，搭一顿早餐"
			hint="小份单吃会饿，可以和其他食物搭配。点卡片加一份，点减号撤回。"
		else:
			var pretty={"正常":"刚刚好","吃太多":"吃太多","吃不饱":"吃不饱"}[quote.kind]
			label="%d / 5 份   ·   %s   ·   %s" % [quote.count,pretty,quote.summary]
			total=quote.amount
			if quote.tail:
				hint="今天 %s，另付余下 5 天的固定早餐费 ¥30，本周不再补选。" % Data.money(quote.price)
			elif quote.days==1:
				hint="只付今天的 %s。明早可以重新搭配一次。" % Data.money(quote.price)
			else:
				hint="每天 %s × %d 天，预付至本周日。" % [Data.money(quote.price),quote.days]
		button(footer,"reset","清空",0,28,130,69,_reset,"light",26,"",quote.is_empty())
		x=158
	elif tea:
		button(footer,"no","不喝奶茶",0,26,222,75,app.pick.bind("no"),"light",28)
		x=252
		if draft.index<0:
			label="要来一杯吗？"
			hint="选中的饮品只计这一次，不影响本周餐单。"
		else:
			var item=Data.TEA[draft.index]
			label=item[0]+"   ·   "+item[1]
			hint="杯型    "+item[2]
			total=item[3]
	else:
		if draft.index<0:
			label="选一道菜，连续吃七天"
			hint="聚餐时会抵扣对应餐次已预付的金额。"
		else:
			var item=Data.MEALS[draft.index]
			label="%s   ·   %s × 7 天" % [item[0],Data.money(item[1])]
			total=item[1]*7
			hint="每天实际用餐时结算心情，" + ["朴素的一餐，心情 −1。","味道刚好，心情不变。","这顿吃得满足，心情 +1。"][item[3]+1]
	txt(footer,label,x,4,1092-x,55,31,FOREST)
	txt(footer,hint,x,64,1097-x,50,25,SUB)
	var price="—" if total==0 else Data.money(total)
	txt(footer,"本次实付",1102,0,214,54,25,SUB,RIGHT)
	txt(footer,price,1099,49,219,65,42,ORANGE,RIGHT)
	var name="确认付款" if total<=state.balance else "解决余额不足"
	button(footer,"order",name,1360,20,331,85,_send,"primary",31,"check",total<=0,24)

func _send():
	app.pick("order",draft.food.duplicate() if breakfast else draft.index)
