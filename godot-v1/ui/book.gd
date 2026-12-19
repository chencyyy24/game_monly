extends "res://ui/paper.gd"
## 账本和回看只读快照。展示历史时不运行剧情，不改余额、称号或成就。
const Graph=preload("res://ui/graph.gd")
const BARS=[Color("288e80"),Color("ed9163"),Color("d6a338"),Color("7291ae"),Color("8d83ac")]
var data
var tabbar
var inside
var tabs=[]
var finished=false
var log_day=1
var colony=-1

func build():
	match page_id:
		"people": _people()
		"moods": _moods()
		"log": _diary()
		"awards": _awards()
		"history": _history()
		"postcard": _postcard()
		"ledger","report": _book()

func _people():
	var s=app.game.s
	var q=modal("南园 307",1502,842,"室友关系   /   每个人都记得和你一起做过的事","group")
	for i in range(3):
		var card=box(q,46+i*476,142,455,593,PAPER,19,LINE,2,4)
		var bg=box(card,14,13,427,307,[Color("f9e2d4"),Color("e4edde"),Color("ece5f2")][i],14)
		bg.clip_contents=true
		picture(bg,art.actor(s.gender,i),39,4,349,631)
		var value=s.ties[i]
		txt(card,Data.MATES[i],31,331,230,69,40,INK,LEFT,Title)
		mark(card,"heart",321,353,31,31,TINTS[i])
		txt(card,str(value),357,333,67,64,34,TINTS[i],CENTER)
		bar(card,31,411,392,13,value/100.0,TINTS[i])
		paragraph(card,Data.MATE_INFO[i],30,454,392,120,26,SUB)
	txt(q,"关系低于 45 时，室友会拒绝借钱。达到 80 后，可能会主动来帮你。",56,751,1390,61,26,SUB,CENTER)

func _moods():
	var r=params.data if params.has("data") else app.game.report()
	var q=modal("心情日记",1450,841,"第 %d 天   /   %s" % [r.day,Data.HERO[r.gender]],"heart")
	picture(q,art.mood(r.gender,Data.level(r.mood)),53,128,165,154)
	txt(q,Data.MOODS[Data.level(r.mood)],234,149,325,60,38,INK,LEFT,Title)
	txt(q,"心情  %d / 100" % r.mood,235,214,315,52,28,ORANGE)
	paragraph(q,"每晚结算当天实际吃到的午餐和晚餐，聚餐替代原晚餐。\n睡前高于 70 的心情会自然平复，超出的部分每 8 点回落 1 点，不足 8 点按 1 点计算。",559,137,812,149,26,SUB)
	var labels=["日期","早晨","当天事件","午晚餐","睡前平复","日末"]
	var head=box(q,47,311,1324,60,MINT,13)
	for i in range(labels.size()):
		txt(head,labels[i],15+i*216,0,203,58,26,FOREST,CENTER)
	var list=scroll(q,48,385,1350,405)
	var rows=r.get("mood_journal",[])
	for i in range(rows.size()):
		var item=rows[rows.size()-1-i]
		var y=i*60
		if i%2==0: box(list,0,y,1324,60,PAPER,7)
		var numbers=[item.day,item.start,item.event,item.food,-item.calm,item.end]
		for j in range(numbers.size()):
			var value=numbers[j]
			var msg=str(value)
			if j==0: msg="第 %d 天" % value
			if j in [2,3,4]: msg="%+d" % value if value else "–"
			var fg=TEAL if (j==5 or (j in [2,3] and value>0)) else (ORANGE if value<0 else INK)
			txt(list,msg,15+j*216,y,203,58,26,fg,CENTER)
	list.custom_minimum_size.y=rows.size()*60
	if rows.is_empty():
		txt(list,"今夜结束后，会在这里留下第一条心情记录。",20,118,1279,70,28,SUB,CENTER)

func _diary():
	var s=app.game.s
	log_day=s.day
	var q=modal("剧情回看",1474,936,"只读日记   /   已经做过的选择也会留在这里","history")
	inside=block(q,45,128,1384,770)
	_page_diary(s.day)

func _page_diary(day):
	var s=app.game.s
	log_day=clampi(day,1,s.day)
	clear(inside)
	button(inside,"yesterday","前一天",12,0,212,60,_page_diary.bind(log_day-1),"light",25,"back",log_day==1)
	txt(inside,"第 %d 天    ·    第 %d 周  %s" % [log_day,Data.week(log_day),Data.weekday(log_day)],259,0,860,60,30,TEAL,CENTER)
	button(inside,"tomorrow","后一天",1160,0,212,60,_page_diary.bind(log_day+1),"light",25,"arrow",log_day==s.day)
	for i in range(28):
		var date=i+1
		var current=log_day==date
		var x=11+48*i+int(i/7)*8
		button(inside,"day"+str(date),str(date),x,85,44,48,_page_diary.bind(date),"primary" if current else "light",22,"",date>s.day,12)
	var entries=scroll(inside,7,160,1370,601)
	var y=0
	for row in s.log:
		if row.day!=log_day: continue
		var h=65 if width_of(row.text,27)<1091 else 105
		pill(entries,row.name,3,y+9,188,49,MINT,FOREST,25)
		txt(entries,row.text,216,y,1093,h,27,INK,LEFT,Body,true)
		y+=h
		if row.action:
			txt(entries,"我的选择    "+row.action,217,y+2,1081,54,25,ORANGE)
			y+=58
		y+=14
		dashed(entries,7,y,1317)
		y+=17
	if log_day==s.day:
		pill(entries,"正在发生",3,y+6,188,49,WHEAT,SUB,24)
		txt(entries,app.game.view().text,216,y,1093,91,27,INK,LEFT,Body,true)
		y+=118
	entries.custom_minimum_size.y=y
	if log_day==s.day: entries.get_parent().set_deferred("scroll_vertical",maxi(0,y-598))

func _awards():
	var q=modal("成就收藏册",1484,898,"每局重新计数，月末达成后永久收藏","medal")
	tabbar=block(q,54,129,1388,66)
	inside=block(q,51,215,1394,638)
	_draw_awards(app.slot if app.game else -1)

func _draw_awards(index):
	clear(tabbar)
	clear(inside)
	colony=index
	var earned=[]
	for i in range(3):
		if index!=-1 and index!=i: continue
		for n in app.db.slots[i].awards:
			if not earned.has(n): earned.append(n)
	for i in range(4):
		button(tabbar,"awards"+str(i),"全部存档" if i==0 else "存档 0"+str(i),i*230,0,211,60,_draw_awards.bind(i-1),"primary" if i-1==index else "light",26)
	txt(tabbar,"已收藏   %d / 6" % earned.size(),1025,0,343,62,30,TEAL,RIGHT)
	_stamps(inside,earned,1378,199)

func _stamps(host,earned,w,hh):
	for i in range(6):
		var got=earned.has(i)
		var ww=int(w/2)-10
		var card=box(host,(ww+20)*(i%2),int(i/2)*(hh+15),ww,hh,PAPER if got else Color("f3eede"),18,LINE,2,3 if got else 0)
		var x=hh*.5
		var edge=hh*.62
		box(card,x-edge*.5,x-edge*.5,edge,edge,WHEAT if got else Color("e5dfcc"),int(edge*.5),PAPER,3)
		if got:
			var tex=art.item(["foods","breakfast","breakfast","goods","goods","goods"][i],[10,6,4,2,3,7][i])
			picture(card,tex,x-edge*.49,x-edge*.49,edge*.98,edge*.98)
			mark(card,"glint",x+edge*.3,x-edge*.58,28,35,CORAL)
		else:
			mark(card,"lock",x-edge*.26,x-edge*.26,edge*.52,edge*.52,Color("999783"))
		txt(card,Data.STAMPS[i][0],hh-4,hh*.093,ww-hh-30,53,33,TEAL if got else SUB,LEFT,Title)
		txt(card,Data.STAMPS[i][1],hh-4,hh*.375,ww-hh-27,hh*.52,24,INK if got else SUB,LEFT,Body,true)

func _history():
	var slot=app.db.slots[params.index]
	var q=modal("历次月末账单",1397,824,"存档 %02d   /   已完成 %d 局" % [params.index+1,slot.history.size()],"book")
	var view=scroll(q,47,141,1301,627)
	for i in range(slot.history.size()):
		var r=slot.history[i]
		var bt=hit(view,"history"+str(i),0,i*149,1261,130,app.open.bind("report",{"data":r}),PAPER,WHEAT,17,LINE,2)
		picture(bt,art.mood(r.gender,Data.level(r.mood)),12,6,128,116)
		txt(bt,"第 %d 局   ·   %s" % [slot.history.size()-i,Data.HERO[r.gender]],164,13,370,53,31)
		txt(bt,r.time.left(16),164,66,370,44,24,SUB)
		txt(bt,"总支出  "+Data.money(r.spent),554,10,326,55,28)
		txt(bt,"余    额  "+Data.money(r.balance),554,64,326,51,26,TEAL)
		pill(bt,"生活节俭" if r.frugal else "成功体验",937,36,199,55,MINT if r.frugal else WHEAT,FOREST,26)
		mark(bt,"arrow",1172,43,42,42,TEAL)
	view.custom_minimum_size.y=slot.history.size()*149

func _book():
	finished=page_id=="report"
	if finished and params.get("new",false):
		background("sunset")
		on_back=app.home
		sound.fx("stamp",.79)
	data=params.data if finished else app.game.report()
	var title="我的月末手帐" if finished else "本月账本"
	var sub="第 28 天    /    成功体验" if finished else "第 %d 天    /    %s" % [data.day,Data.HERO[data.gender]]
	var q=modal(title,1740,973,sub,"book")
	if finished:
		pill(q,"生活节俭  ·  达成" if data.frugal else "生活节俭  ·  未达成",775,29,269,52,MINT if data.frugal else FAINT,FOREST if data.frugal else SUB,25)
		if params.get("new",false):
			button(q,"return","返回主菜单",1354,21,254,66,app.home,"primary",27,"home")
		else:
			button(q,"return","返回存档",1365,21,231,66,close,"light",27,"back")
	else:
		txt(q,"当前余额   "+Data.money(data.balance),1144,25,452,61,32,FOREST,RIGHT)
	tabbar=block(q,49,124,1643,68)
	inside=block(q,50,212,1640,718)
	tabs=["月末小结","分类收支","逐笔流水","借款与欠款","本月足迹","本局成就","三餐方案"] if finished else ["分类收支","逐笔流水","三餐方案","我的联动"]
	_tab(0)

func _tab(index):
	clear(tabbar)
	clear(inside)
	var step=minf(260,1648.0/tabs.size())
	for i in range(tabs.size()):
		button(tabbar,"tab"+str(i),tabs[i],i*step,0,step-14,63,_tab.bind(i),"primary" if i==index else "light",27)
	match tabs[index]:
		"月末小结": _recap()
		"分类收支": _categories()
		"逐笔流水": _transactions(false)
		"借款与欠款": _transactions(true)
		"本月足迹": _footprints()
		"本局成就":
			txt(inside,"本局达成   %d / 6" % data.stamps.size(),10,0,500,51,32,TEAL)
			txt(inside,"未达成的成就可以在下一局再试试。",822,0,807,51,25,SUB,RIGHT)
			_stamps(block(inside,0,78,1640,639),data.stamps,1640,198)
		"三餐方案": _plans()
		"我的联动": _collection()

func _recap():
	var r=data
	var story=box(inside,0,4,961,697,PAPER,22,LINE,2)
	picture(story,art.mood(r.gender,Data.level(r.mood)),26,14,161,149)
	txt(story,Data.HERO[r.gender]+"的这 28 天",217,20,692,62,41,INK,LEFT,Title)
	txt(story,"总支出 %s    ·    余额 %s    ·    欠款 %s" % [Data.money(r.spent),Data.money(r.balance),Data.money(r.borrowed)],217,88,701,49,27,FOREST)
	dashed(story,42,178,873)
	var x=43
	var y=203
	if r.titles.is_empty():
		txt(story,"这一次，平平常常也是一种答案。",x,y,840,52,28,SUB)
	for title in r.titles:
		var wide=width_of(title,25)+52
		if x+wide>922:
			x=43
			y+=61
		pill(story,title,x,y,wide,47,WHEAT,Color("85522a"),25)
		x+=wide+14
	var top=y+79
	var pt=28
	while pt>22 and Body.get_multiline_string_size(r.story,LEFT,864,pt).y>568-top: pt-=1
	paragraph(story,r.story,46,top,868,585-top,pt,INK)
	dashed(story,42,592,873)
	mark(story,"medal",46,623,45,45,TEAL if r.frugal else SUB)
	txt(story,"生活节俭要求支出不超过 ¥1100，且全月没有借款和父母补发。",109,608,805,69,24,SUB)
	var mood=hit(inside,"moods",983,4,655,337,app.open.bind("moods",{"data":r}),PALE,MINT,22,LINE,2)
	txt(mood,"心情轨迹",27,15,311,54,33,INK,LEFT,Title)
	mark(mood,"arrow",173,30,26,28,TEAL)
	txt(mood,"%s   %d" % [Data.MOODS[Data.level(r.mood)],r.mood],319,15,301,55,28,TEAL,RIGHT)
	var graph=Graph.new()
	graph.data=r.day_moods
	add_at(mood,graph,Rect2(22,94,597,216))
	var friends=box(inside,983,363,655,338,PAPER,22,LINE,2)
	txt(friends,"和室友的关系",28,15,557,52,32,INK,LEFT,Title)
	for i in range(3):
		var yy=76+i*79
		picture(friends,art.actor(r.gender,i,true),25,yy,87,71)
		txt(friends,Data.MATES[i],129,yy+5,128,56,28)
		bar(friends,267,yy+27,256,13,r.ties[i]/100.0,TINTS[i])
		txt(friends,str(r.ties[i]),527,yy+5,86,55,28,TINTS[i],CENTER)

func _categories():
	var r=data
	var total=r.budget+r.supplement+r.earned
	var q=box(inside,0,4,621,695,PAPER,24,LINE,2)
	txt(q,"收入",37,20,240,57,35,INK,LEFT,Title)
	txt(q,Data.money(total),272,20,305,58,38,TEAL,RIGHT)
	for i in range(3):
		txt(q,["开局生活费","父母补发","其他收入"][i],39,109+i*64,259,46,27,SUB)
		txt(q,Data.money([r.budget,r.supplement,r.earned][i]),312,109+i*64,261,47,28,INK,RIGHT)
	dashed(q,39,311,541)
	if finished:
		txt(q,"借入款项",39,325,263,59,28,INK)
		txt(q,Data.money(r.borrowed),293,325,280,59,31,ORANGE,RIGHT)
	txt(q,"总支出",39,388,273,56,29,INK)
	txt(q,Data.money(-r.spent),295,388,278,56,32,ORANGE,RIGHT)
	var remainder=box(q,31,465,558,88,MINT,16)
	txt(remainder,"余额",23,8,200,69,30,FOREST)
	txt(remainder,Data.money(r.balance),214,8,317,69,37,FOREST,RIGHT)
	var note="月末余额 = 收入 + 借入款项 − 总支出" if finished else "借款与欠款会在月末单列，不计入收入。"
	txt(q,note,28,574,562,91,24,SUB,CENTER,Body,true)
	var right=box(inside,642,4,998,695,PAPER,24,LINE,2)
	txt(right,"钱花到哪儿去了？",37,21,637,55,35,INK,LEFT,Title)
	txt(right,"合计   "+Data.money(r.spent),667,20,285,55,29,ORANGE,RIGHT)
	if r.categories.is_empty():
		mark(right,"wallet",425,226,136,136,TEAL)
		txt(right,"生活费刚到账，还没有支出。",50,397,900,57,30,SUB,CENTER)
	for j in range(r.categories.size()):
		var entry=r.categories[j]
		var yy=103+j*56
		txt(right,entry.category,41,yy,195,47,26,INK)
		bar(right,234,yy+14,400,16,float(entry.amount)/r.spent,BARS[j%BARS.size()],FAINT)
		txt(right,"%.1f%%" % (100.0*entry.amount/r.spent),645,yy,107,44,23,SUB,RIGHT)
		txt(right,Data.money(entry.amount),761,yy,194,44,27,INK,RIGHT)

func _transactions(loans):
	var entries=data.loans if loans else data.ledger
	var note="余额按实际到账和付款更新。"
	if loans: note="所有借款均在本月末列为未还款项。"
	elif not finished: note="本页按时间记录收入与消费。借款明细将在月末显示。"
	txt(inside,note,11,0,998,53,26,SUB)
	var tally="共 %d 笔" % entries.size()
	if loans: tally+="    ·    未还总额   "+Data.money(data.borrowed)
	txt(inside,tally,868,0,753,53,29,ORANGE if loans else TEAL,RIGHT)
	if entries.is_empty():
		mark(inside,"check",743,215,142,142,TEAL)
		txt(inside,"这个月没有借款，也没有欠款。",120,390,1392,72,34,TEAL,CENTER)
		return
	var heading=box(inside,0,71,1610,61,MINT,13)
	var columns=["日期","来源" if loans else "分类","项目","状态" if loans else "类型","未还金额" if loans else "金额"]
	for j in range(columns.size()):
		txt(heading,columns[j],[26,238,498,1183,1358][j],0,217,61,26,FOREST,RIGHT if j==4 else LEFT)
	var items=scroll(inside,0,142,1636,560)
	for i in range(entries.size()):
		var entry=entries[i]
		var y=i*65
		var style={"expense":[ORANGE,"支出"],"income":[TEAL,"收入"],"debt":[Color("926530"),"借入"]}[entry.kind]
		if i%2==0: box(items,0,y,1610,64,PAPER,8)
		txt(items,"第 %d 天" % entry.day,26,y,194,63,25,SUB)
		txt(items,entry.category,238,y,225,63,25,SUB)
		txt(items,entry.title,498,y,652,63,26,INK)
		txt(items,"未还" if loans else style[1],1183,y,158,63,26,style[0])
		txt(items,Data.money(-entry.amount if entry.kind=="expense" else entry.amount,not loans),1332,y,244,63,29,style[0],RIGHT)
	items.custom_minimum_size.y=entries.size()*65

func _footprints():
	var r=data
	var q=box(inside,0,4,935,693,PAPER,23,LINE,2)
	txt(q,"那些一起做过的决定",35,16,851,60,34,INK,LEFT,Title)
	var wall=scroll(q,32,94,873,563)
	for i in range(r.moments.size()):
		var event=r.moments[i]
		var y=65*i
		pill(wall,"第 %d 天" % event.day,1,y,140,49,MINT,TEAL,24)
		txt(wall,event.title,161,y,292,49,25,INK)
		txt(wall,event.choice,467,y,362,50,25,FOREST,RIGHT)
	wall.custom_minimum_size.y=r.moments.size()*65
	var right=box(inside,957,4,681,693,PAPER,23,LINE,2)
	txt(right,"日常小记",31,18,546,61,35,INK,LEFT,Title)
	var rows=[["课后作业",r.homework],["选择不旷课","%d 次" % r.stays],["实际旷课","%d 次" % r.skips],["婉拒奶茶","%d 次" % r.refused],["联动收藏","%d 款" % r.count]]
	for j in range(rows.size()):
		txt(right,rows[j][0],36,110+j*75,353,55,28,SUB)
		txt(right,rows[j][1],391,110+j*75,245,55,28,TEAL,RIGHT)
	dashed(right,36,507,603)
	button(right,"collection","联动收藏",40,554,281,78,_collection,"soft",28,"bag")
	button(right,"photo","宿舍合照",339,554,296,78,app.open.bind("postcard",{"data":r}),"primary",28,"group")

func _postcard():
	var r=params.data
	background("last_"+r.gender)
	gradient(self,0,759,1920,321,Color("0d243100"),Color("0d2431db"),true)
	var shot=hit(self,"back",0,0,1920,1080,close,CLEAR,CLEAR,0)
	txt(shot,"南园 307    ·    月末合照",73,922,842,83,48,PAPER,LEFT,Title)
	button(self,"return","返回手帐",1595,925,244,76,close,"light",27,"back")
	sound.fx("spoon" if r.get("recording")=="spoon" else "bell",.75)
	var playback=create_tween()
	playback.tween_interval(1.0)
	playback.tween_callback(sound.fx.bind("page"))
	playback.tween_interval(.42)
	playback.tween_callback(sound.fx.bind("book"))

func _plans():
	txt(inside,"每周最后确认的餐单   ·   单价为每日金额，特殊早餐按实际记录结算。",12,2,1609,51,26,SUB)
	for i in range(4):
		var row=box(inside,0,78+i*157,1637,142,PAPER if i<data.meals.size() else FAINT,17,LINE,2)
		pill(row,"第 %d 周" % (i+1),26,41,151,57,MINT if i<data.meals.size() else LINE,FOREST,27)
		if i>=data.meals.size():
			txt(row,"还没有到这一周",237,39,520,60,27,SUB)
			continue
		var w=data.meals[i]
		txt(row,"早餐",218,15,332,44,24,SUB)
		txt(row,w.plan+"  "+Data.money(w.bp) if w.bp else "待选择",218,57,521,58,28,INK)
		if not w.special.is_empty():
			var special=[]
			for day in w.special: special.append("%s%s" % [Data.weekday(day),w.special[day]])
			txt(row,"，".join(special),218,104,521,31,19,ORANGE)
		for j in range(2):
			var x=779+j*419
			var k=w[["lunch","dinner"][j]]
			rect(row,x-23,22,2,97,LINE)
			var label="待选择"
			if k>=0:
				picture(row,art.item("foods",k),x,15,112,109)
				label=Data.MEALS[k][0]+"  "+Data.money(Data.MEALS[k][1])
			txt(row,["午餐","晚餐"][j],x+117,15,215,44,24,SUB)
			txt(row,label,x+116,56,252,59,27,INK)

func _collection():
	clear(inside)
	var purchases=data.purchases
	var got={}
	for p in purchases:
		got[p.id]=got.get(p.id,0)+1
	txt(inside,"购买过 %d 款，共 %d 件   ·   同款重复购买只计一次收藏。" % [got.size(),purchases.size()],15,0,1206,57,26,SUB)
	if finished:
		button(inside,"back_to_footprints","返回足迹",1356,0,273,57,_tab.bind(tabs.find("本月足迹")),"soft",24,"back")
	for i in range(Data.GOODS.size()):
		var item=Data.GOODS[i]
		var count=got.get(item[0],0)
		var q=box(inside,(i%3)*552,77+int(i/3)*211,531,193,PAPER if count else FAINT,17,LINE,2)
		var clip=picture(q,art.item("goods",i),15,13,163,163)
		if not count: clip.modulate=Color("ffffff75")
		txt(q,item[1],201,15,298,52,32,INK if count else SUB)
		txt(q,item[2]+"  ·  "+item[3],201,71,310,43,23,SUB)
		if count: pill(q,"已收藏   × "+str(count),201,124,197,44,MINT,FOREST,24)
		else: txt(q,"未收藏",201,122,240,45,24,SUB)
