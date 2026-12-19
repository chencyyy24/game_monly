extends "res://ui/paper.gd"
const Breeze = preload("res://ui/breeze.gd")
var wind
var title_piece

func build():
	clear(self)
	background("cover")
	gradient(self,0,0,965,1080,Color("fffae48a"),Color("fffae400"))
	wind=Breeze.new()
	add_child(wind)
	wind.start(app.db.settings.gentle,1.0)
	_logo()
	_choices()
	sound.scene("cover")
	if not app.db.pending.is_empty():
		app.flash("有进度尚未写入磁盘，关闭游戏时会再次尝试保存。",true)
	elif app.db.error_text:
		app.flash(app.db.error_text,true)
	elif app.db.recovered.size() and not app.noted_recovery:
		app.noted_recovery=true
		app.flash("已从可用的副本恢复本地记录")

func _logo():
	title_piece=block(self,57,79,756,346)
	var root=title_piece
	root.pivot_offset=Vector2(356,158)
	root.rotation_degrees=-5.8
	# 标题贴纸分三次上色，留出稳定的白边和套色阴影。
	mark(root,"ticket",529,142,110,143,PAPER,15)
	mark(root,"underline",80,253,500,86,Color("f5a537"),-1.6)
	mark(root,"rays",12,-12,82,91,ORANGE,-24)
	mark(root,"yen",587,4,95,95,HONEY,18)
	for row in [["生活费是真的",28,0,609,139,97,Color("205663")],["不够花",72,85,527,213,172,Color("e75b37")]]:
		var h=row[4]
		var size_pt=row[5]
		outlined(txt(root,row[0],row[1]+3,row[2]+10,row[3],h,size_pt,Color("9d6438"),CENTER,Title),Color("954b29a8"),24)
		outlined(txt(root,row[0],row[1],row[2],row[3],h,size_pt,PAPER,CENTER,Title),Color("fffdf2"),24)
		outlined(txt(root,row[0],row[1],row[2],row[3],h,size_pt,row[6],CENTER,Title),row[6],2)
	mark(root,"glint",3,175,58,71,Color("ffb620"),5)
	mark(root,"glint",42,142,29,38,TEAL,4)
	mark(root,"glint",634,144,43,62,PAPER,8)
	mark(root,"yen",575,242,68,68,HONEY,-14)
	slide(root,Vector2(0,-15),.38)

func _choices():
	var has_save=app.db.any_progress()
	var entries = [["new","新游戏","pen"],["continue","继续游戏","play"],["settings","设置","settings"],
		["awards","成就","medal"],["feedback","意见反馈","mail"],["about","关于游戏","info"],["quit","退出游戏","exit"]]
	if not has_save: entries.remove_at(1)
	var y = 438 if has_save else 447
	var nav = block(self,157,y,412,625)
	for j in range(entries.size()):
		var row=entries[j]
		var lead=j==0 or (has_save and j==1)
		var hh=76 if lead else 65
		var w=412 if lead else 380
		var x=int((412-w)/2)
		var bg=TEAL if j==0 else (Color("ffcc68") if lead else Color("fffdf1f5"))
		var hover=JADE if j==0 else (Color("ffdd8f") if lead else Color("ffe8af"))
		var fg=PAPER if j==0 else INK
		var action=app.open.bind(row[0])
		var b=hit(nav,row[0],x,y-nav.position.y,w,hh,action,bg,hover,int(hh/2),Color("fffff5"),3,6)
		mark(b,row[2],38,(hh-35)/2,35,35,fg)
		txt(b,row[1],63,-2,w-126,hh,36 if lead else 32,fg,CENTER)
		mark(b,"arrow",w-60,(hh-27)/2,27,27,fg)
		b.mouse_entered.connect(_shift.bind(b,x+9))
		b.mouse_exited.connect(_shift.bind(b,x))
		y+=hh+(9 if has_save else 14)
	slide(nav,Vector2(-18,0),.34)

func _shift(node,to):
	if app.db.settings.gentle or app.capture: return
	var prior=node.get_meta("slide_tween",null)
	if prior: prior.kill()
	var t=node.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	node.set_meta("slide_tween",t)
	t.tween_property(node,"position:x",float(to),.13)
