extends "res://ui/paper.gd"
## 常驻联动小店。只在购买成功时占用限购，不改变主线节点或餐单。
var state

func build():
	state=app.game.s
	if page_id=="shop": _catalog()
	else: _product(params.index)

func _catalog():
	var q=modal("校园联动",1572,916,"原创系列    /    仅使用本局生活费","bag")
	txt(q,"余额  "+Data.money(state.balance),1088,27,348,57,32,TEAL,RIGHT)
	for i in range(Data.GOODS.size()):
		var item=Data.GOODS[i]
		var available=Data.can_buy(state,i)
		var item_x=46+int(i%3)*499
		var item_y=137+int(i/3)*221
		var tile=hit(q,"product"+str(i),item_x,item_y,481,201,app.open.bind("product",{"index":i}),
			PAPER if available else FAINT,WHEAT,19,LINE,2,3 if available else 0)
		var art_box=box(tile,12,13,175,175,[Color("ffefd9"),Color("e4ede9"),Color("eee8f4")][i%3],13)
		picture(art_box,art.item("goods",i),6,6,163,163)
		txt(tile,item[1],210,18,251,52,34,INK)
		txt(tile,item[2]+"  ·  "+item[3],210,75,252,40,23,SUB)
		if available:
			txt(tile,Data.money(item[4]),210,120,173,62,35,ORANGE)
			mark(tile,"arrow",414,134,31,31,TEAL)
		else:
			pill(tile,"今日已购" if i<3 else "本局已购",207,126,155,48,MINT,FOREST,24)
			mark(tile,"check",407,128,39,39,TEAL)
	dashed(q,44,811,1480)
	var note=params.get("notice","")
	if note.is_empty(): note="联动奶茶每款每天限购一次，皮肤和实物周边每款每局限购一次。"
	txt(q,note,52,830,1165,57,26,TEAL if params.get("notice","") else SUB)
	button(q,"leave_shop","回到剧情",1260,828,257,63,close,"primary",27,"back")

func _product(i):
	var item=Data.GOODS[i]
	var q=modal(item[1],1034,609,item[2]+"   /   "+item[3],"bag")
	var well=box(q,54,149,356,356,[Color("ffefda"),Color("e2eeea"),Color("f1e8f7")][i%3],27)
	picture(well,art.item("goods",i),12,12,332,332)
	paragraph(q,item[5],456,148,514,146,32)
	txt(q,"每款每天限购一次" if i<3 else "每款每局限购一次",458,305,516,45,26,SUB)
	dashed(q,455,371,519)
	txt(q,Data.money(item[4]),458,385,202,71,43,ORANGE)
	txt(q,"余额 "+Data.money(state.balance),639,392,328,63,26,SUB,RIGHT)
	button(q,"cancel","返回",453,485,194,72,close,"light",28)
	var available=Data.can_buy(state,i)
	var label="确认购买" if available else ("今日已购" if i<3 else "本局已购")
	button(q,"buy",label,667,484,303,73,app.buy.bind(i),"primary",30,"bag",not available)
