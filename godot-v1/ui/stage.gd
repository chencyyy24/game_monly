extends "res://ui/paper.gd"
## 局内舞台。自动播放、已读快进和跳过动画只拥有「继续」权限。
## 选项、账单与消费确认只通过按钮进入相应规则。
const Canteen = preload("res://ui/canteen.gd")
const Cutaway = preload("res://ui/cutaway.gd")
const Breeze = preload("res://ui/breeze.gd")
const READABLE = ["cut","read","special"]
var game
var s
var v
var bg
var bg_key=""
var canvas
var heads
var top
var controls
var body
var choices
var menu
var motion
var text_clock=0.0
var wait_clock=0.0
var letters=0
var auto_play=false
var fast=false
var draft={"food":{},"index":-1}
var draft_id=""
var motion_at=0.0
var last_day=0
var t=0.0
var who_picture
var just_opened=false
var ending=false
var reduced_motion=false

func build():
	game=app.game
	s=game.s
	bg=block(self)
	canvas=block(self)
	top=block(self)
	render()

func stop_play():
	if auto_play or fast:
		auto_play=false
		fast=false
		_draw_controls()

func render(retain=false):
	v=game.view()
	if reduced_motion!=app.db.settings.gentle:
		reduced_motion=app.db.settings.gentle
		bg_key=""
	var backdrop="last_"+s.gender if v.get("end",false) else v.bg
	var changed=backdrop!=bg_key
	var carry=retain and not game.has_funding()
	if game.has_funding(): carry=false
	if changed:
		bg_key=backdrop
		clear(bg)
		picture(bg,art.scene(bg_key),0,0,1920,1080,TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		sound.scene(v.bg,Data.week(s.day))
		if bg_key in ["avenue","sunset"] and not app.db.settings.gentle:
			var wind=Breeze.new()
			bg.add_child(wind)
			wind.start(false,.45)
	if not carry and draft_id!=s.current.id+str(s.day):
		draft={"food":{},"index":-1}
		draft_id=s.current.id+str(s.day)
		motion_at=0
	elif is_instance_valid(motion):
		motion_at=motion.time
	just_opened=s.day!=last_day
	last_day=s.day
	clear(canvas)
	clear(top)
	controls=null
	choices=null
	body=null
	menu=null
	motion=null
	who_picture=null
	text_clock=0
	wait_clock=0
	letters=0
	t=0
	if v.kind not in READABLE or v.get("end",false):
		auto_play=false
		fast=false
	elif fast and not game.is_read():
		fast=false
	gradient(canvas,0,0,1920,264,Color("162a3d59"),Color("162a3d00"),true)
	gradient(canvas,0,535,1920,545,Color("18263900"),Color("1826396b"),true)
	_hud()
	match v.kind:
		"meal","breakfast","tea":
			rect(canvas,0,0,1920,1080,Color("17303445"))
			menu=Canteen.new()
			menu.init(app,"food",{"draft":draft})
			canvas.add_child(menu)
			menu.build()
		"bill","income":
			_bill()
		"chat":
			_chat()
		"cut":
			if app.db.settings.gentle or (fast and game.is_read()): _dialogue()
			else: _cut()
		_:
			if v.who==-2: _event_panel()
			else: _dialogue()
	if not s.notice.is_empty():
		_notice()
	if s.day==1 and not game.has_funding() and not s.tutorial.get("skip",false):
		if v.id in ["breakfast","phone"] and not s.tutorial.get(v.id,false):
			app.open("tutorial",{"section":v.id})
	if changed and not app.db.settings.gentle and not app.capture:
		var cover=rect(self,0,0,1920,1080,Color("fff1cb62"))
		var transition=cover.create_tween()
		transition.tween_property(cover,"modulate:a",0.0,.21)
		transition.tween_callback(cover.queue_free)

func _notice():
	var note=s.notice
	var wide=clampf(width_of(note,26)+66,228,1190)
	var y=128
	var flash=box(top,(1920-wide)/2,y,wide,53,Color("123d43f5"),27,Color("fffdde"),2,6)
	txt(flash,note,13,0,wide-26,52,26,PAPER,CENTER)
	if app.capture: return
	var tw=flash.create_tween()
	tw.tween_interval(2.15 if v.kind in READABLE else 1.65)
	tw.tween_property(flash,"modulate:a",0.0,.22)
	tw.tween_callback(flash.queue_free)

func _hud():
	var date=hit(top,"journal",33,24,356,94,app.open.bind("log"),Color("fffdf1fa"),WHEAT,24,WHITE,3,7)
	var badge=box(date,7,6,88,82,CORAL,18)
	txt(badge,"%02d" % s.day,2,1,84,75,48,PAPER,CENTER)
	txt(date,"第 %d 周   %s" % [Data.week(s.day),Data.weekday(s.day)],114,6,225,40,27,INK)
	mark(date,"history",306,10,30,30,TEAL)
	txt(date,v.time+"  "+Data.LANDMARK.get(v.bg,"校园"),114,46,228,36,23,SUB)
	if just_opened: slide(date,Vector2(0,-8))
	var money=box(top,407,24,233,94,Color("fffdf1fa"),24,WHITE,3,7)
	mark(money,"wallet",18,25,45,45,TEAL)
	txt(money,"余额",78,7,115,32,21,SUB)
	txt(money,Data.money(s.balance),76,35,147,49,34,ORANGE if s.balance<1000 else FOREST)
	var face=hit(top,"moods",659,24,265,94,app.open.bind("moods"),Color("fffdf1fa"),WHEAT,24,WHITE,3,7)
	var lv=Data.level(s.mood)
	picture(face,art.mood(s.gender,lv),4,3,98,87)
	mark(face,"heart",106,13,28,28,Color("e06350"))
	txt(face,str(s.mood),144,3,97,45,28,ORANGE)
	mark(face,"arrow",225,13,23,26,TEAL)
	txt(face,Data.MOODS[lv],104,42,147,44,25,INK)
	heads=hit(top,"people",942,24,394,94,app.open.bind("people"),Color("fffdf1fa"),WHEAT,24,WHITE,3,7)
	for i in range(3):
		var x=9+126*i
		picture(heads,art.actor(s.gender,i,true),x,12,68,70)
		txt(heads,str(s.ties[i]),x+67,22,51,50,27,TINTS[i],CENTER)
		if i<2: rect(heads,x+122,26,2,40,LINE)
	var ledger=hit(top,"ledger",1354,24,172,94,_ledger,Color("fffdf1fa"),WHEAT,24,WHITE,3,7)
	mark(ledger,"book",22,27,42,42,TEAL)
	txt(ledger,"账本",73,17,86,60,30,INK)
	var shop=hit(top,"open_shop",1544,24,209,94,app.open.bind("shop"),HONEY,Color("ffe08e"),24,WHITE,3,7,game.has_funding())
	mark(shop,"bag",16,25,43,43,INK)
	txt(shop,"原创联动",64,15,132,63,28,INK)
	if game.has_funding(): shop.modulate=Color("ffffff99")
	var pause=hit(top,"pause",1771,24,111,94,app.open.bind("pause"),Color("fffdf1fa"),WHEAT,24,WHITE,3,7)
	mark(pause,"menu",30,23,50,50,INK)

func _ledger():
	app.open("ledger")
	if s.day==1 and not s.tutorial.get("skip",false) and not s.tutorial.get("ledger",false):
		app.open("tutorial",{"section":"ledger"})

func _cut():
	motion=Cutaway.new()
	motion.init(app,"cut",{"view":v,"time":motion_at})
	canvas.add_child(motion)
	motion.build()

func escape():
	if is_instance_valid(motion): motion.skip()
	else: app.open("pause")

func _dialogue():
	var option_count=v.options.size()
	var active=v.who
	var narrator=v.get("narrate",false)
	var color=TINTS[active] if active>=0 else TEAL
	var who=Data.character(-2 if narrator else active,s.gender)
	var x=256 if option_count>0 else 522
	var y=116 if active>=0 else 117
	if not v.get("end",false):
		var clip=block(canvas,0,0,1920,798)
		clip.clip_contents=true
		who_picture=picture(clip,art.expression(s,v),x,y,566,1002)
		if not app.capture: slide(who_picture,Vector2(-24,0),.25)
	if v.kind=="special":
		var deco=mark(canvas,"glint" if s.mood>89 else "leaf",x+503,220,105,113,HONEY,-7)
		mark(canvas,"glint",x-17,318,57,74,PAPER,-3)
		slide(deco)
	if option_count: _options(canvas,1048,708,option_count,749)
	var card=box(canvas,119,747,1682,284,Color("fffdf2fa"),29,WHITE,4,17)
	hit(card,"reveal",0,0,1682,280,proceed,CLEAR,CLEAR,29)
	var tab=box(card,47,-41,244,70,color,21,PAPER,3,5)
	txt(tab,who,9,-1,226,70,36,PAPER,CENTER,Title)
	txt(card,v.title,324,4,963,48,26,SUB)
	mark(card,"leaf",1567,-19,71,72,HONEY,17)
	body=paragraph(card,v.text,62,58,1559,127,36,INK)
	body.add_theme_constant_override("line_spacing",9)
	_begin_type()
	dashed(card,59,192,1564)
	controls=block(card,47,203,1569,67)
	_draw_controls()
	slide(card,Vector2(0,15),.15)

func _options(host,x,w,n,bottom):
	var h=78 if n<5 else 73
	var gap=15
	var start_y=bottom-n*(h+gap)
	choices=block(host,x,start_y,w,(h+gap)*n)
	for i in range(n):
		var o=v.options[i]
		var row=hit(choices,o.id,0,i*(h+gap),w,h,app.pick.bind(o.id),Color("fffdf2fa"),Color("ffe3a6"),24,WHITE,3,8)
		var tag=box(row,18,(h-46)*.5,47,46,MINT,23)
		txt(tag,str(i+1),0,-1,47,46,25,TEAL,CENTER)
		txt(row,o.label,86,0,w-291 if o.amount else w-159,h-1,30)
		if o.amount:
			txt(row,Data.money(o.amount),w-183,0,121,h,30,ORANGE,RIGHT)
		mark(row,"arrow",w-48,(h-29)*.5,29,29,TEAL)
	slide(choices,Vector2(19,0),.24)

func _begin_type():
	letters=body.text.length()
	body.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
	if app.capture or app.db.settings.speed==3 or fast:
		body.visible_characters=-1
	else:
		body.visible_characters=0

func _draw_controls():
	if not is_instance_valid(controls): return
	clear(controls)
	button(controls,"log","回看",0,1,157,63,app.open.bind("log"),"bare",25,"history")
	if v.kind in READABLE and not v.get("end",false):
		button(controls,"auto","停止自动" if auto_play else "自动",174,1,195,63,_auto,"soft" if auto_play else "bare",25,"pause" if auto_play else "play")
		button(controls,"fast","停止快进" if fast else "已读快进",385,1,219,63,_fast,"soft" if fast else "bare",25,"fast")
		button(controls,"next","继续",1350,0,222,64,proceed,"primary",28,"next")
	elif v.get("end",false):
		button(controls,"next","播放录音，翻到月末",1147,0,425,64,proceed,"primary",27,"play")
	else:
		txt(controls,"请做出选择",1131,1,413,60,26,SUB,RIGHT)

func _auto():
	auto_play=not auto_play
	fast=false
	wait_clock=0
	_draw_controls()

func _fast():
	if not fast and not game.is_read():
		app.flash("这段还没读过，读过的剧情才可以快进")
		return
	fast=not fast
	auto_play=false
	wait_clock=0
	_draw_controls()

func _revealing():
	return is_instance_valid(body) and body.visible_characters>=0 and body.visible_characters<letters

func proceed():
	if ending or not app.stack.is_empty(): return
	if is_instance_valid(motion):
		motion.skip()
		return
	if _revealing():
		body.visible_characters=-1
		wait_clock=0
		return
	if v.kind not in READABLE: return
	if v.get("end",false):
		_recording()
		return
	sound.fx("page",.59)
	app.pick("next")

func _process(dt):
	if not game or s.closed or ending or not app.stack.is_empty() or app.screen!=self: return
	if not app.capture and not get_window().has_focus(): return
	t+=dt
	if is_instance_valid(motion):
		motion.step(dt)
		return
	if _revealing():
		text_clock+=dt
		var speed=[18,34,60,1000][app.db.settings.speed]
		body.visible_characters=mini(letters,floori(text_clock*speed))
		if fast or app.db.settings.speed==3: body.visible_characters=-1
		return
	if not app.capture: _playback(dt)

func _playback(dt):
	if not app.stack.is_empty() or v.kind not in READABLE or v.get("end",false): return
	wait_clock+=dt
	if (auto_play and wait_clock>1.42+letters*.036) or (fast and game.is_read() and wait_clock>.15):
		app.pick("next")

func _bill():
	var income=v.kind=="income"
	var choice=v.options[0]
	var total=choice.income if income else choice.amount
	rect(canvas,0,0,1920,1080,Color("10273856"))
	var q=box(canvas,527,194,866,797,PAPER,28,WHITE,3,18)
	pill(q,"款项到账" if income else "缴费提醒",323,37,220,55,MINT if income else WHEAT,FOREST if income else ORANGE,27)
	txt(q,v.title,58,113,750,70,46,INK,CENTER,Title)
	txt(q,v.text,75,202,716,122,29,SUB,CENTER,Body,true)
	dashed(q,64,345,738)
	if v.id=="utility":
		txt(q,"电费  ¥30      +      饮用水费  ¥20",52,363,762,51,26,SUB,CENTER)
	else:
		txt(q,"本次收入" if income else "本次应付",63,361,737,51,28,SUB,CENTER)
	txt(q,Data.money(total,income),50,414,766,99,69,TEAL if income else ORANGE,CENTER)
	var after=s.balance+(total if income else -total)
	var msg="到账后余额  " if income else "付款后余额  "
	txt(q,msg+Data.money(after) if after>=0 else "资金不足，可在支付时选择求助方式",50,521,766,47,26,FOREST,CENTER)
	dashed(q,64,593,738)
	button(q,choice.id,choice.label,112,645,642,96,app.pick.bind(choice.id),"primary",35,"wallet",false,24)
	slide(q)
	sound.fx("message",.7)

func _event_panel():
	rect(canvas,0,0,1920,1080,Color("10273869"))
	var n=v.options.size()
	var h=361+90*maxi(1,n)
	var q=box(canvas,422,146+(913-h)/2,1076,h,CREAM,29,WHITE,3,17)
	mark(q,"wallet" if v.kind=="fund" else "pen",57,39,52,52,TEAL)
	txt(q,v.title,128,25,885,74,42,INK,LEFT,Title)
	dashed(q,54,119,961)
	body=paragraph(q,v.text,66,155,945,135,30,INK)
	_begin_type()
	if n==0:
		button(q,"next","继续",267,h-136,542,79,proceed,"primary",32,"next")
	else:
		for i in range(n):
			var o=v.options[i]
			var y=294+90*i
			var only=n==1
			var bt=hit(q,o.id,66,y,944,75,app.pick.bind(o.id),
				TEAL if only else PAPER,JADE if only else WHEAT,19,LINE if not only else TEAL,2)
			var c=WHITE if only else INK
			txt(bt,o.label,32,0,688,73,29,c)
			if o.amount: txt(bt,Data.money(o.amount),711,0,156,73,31,WHITE if only else ORANGE,RIGHT)
			mark(bt,"arrow",879,21,34,34,c)
	slide(q)

func _chat():
	rect(canvas,0,0,1920,1080,Color("10273870"))
	var q=box(canvas,388,154,1144,887,Color("f6f4e9"),33,WHITE,3,16)
	mark(q,"group",46,24,47,47,TEAL)
	txt(q,"家人群聊",106,12,750,68,40,INK,LEFT,Title)
	txt(q,"3 人",859,19,223,54,27,SUB,RIGHT)
	dashed(q,46,93,1051)
	var y=115
	for i in range(v.lines.size()):
		var entry=v.lines[i]
		var me=entry[0]=="我"
		var line=entry[1]
		var w=clampf(width_of(line,26)+47,109,820)
		var hh=66 if width_of(line,26)<777 else 108
		var x=1007-w if me else 135
		var bubble=box(q,x,y,w,hh,MINT if me else PAPER,19,LINE,1,2)
		txt(bubble,line,20,3,w-40,hh-6,26,INK,LEFT,Body,true)
		var user=box(q,1028 if me else 50,y,65,65,TEAL if me else (Color("6383a0") if entry[0]=="爸" else Color("c87554")),23)
		txt(user,entry[0],2,0,61,63,28,PAPER,CENTER)
		y+=hh+15
	var o=v.options[0]
	button(q,o.id,o.label,230,774,684,77,app.pick.bind(o.id),"primary",31,"wallet")
	slide(q)
	sound.fx("message")

func _recording():
	if ending: return
	ending=true
	var curtain=rect(self,0,0,1920,1080,Color("143441cb"))
	curtain.mouse_filter=MOUSE_FILTER_STOP
	var record=box(curtain,464,311,992,457,CREAM,36,WHITE,3,14)
	pill(record,"南园 307    /    声音日记",264,40,465,58,MINT,TEAL,27)
	txt(record,"第二十八种声音",38,106,916,79,50,INK,CENTER,Title)
	var waves=block(record,122,205,750,95)
	for i in range(62):
		var h=16+64*absf(sin(i*.47)*cos(i*.14))
		var line=box(waves,i*12,(95-h)*.5,6,h,TEAL if i<31 else CORAL,3)
		if not app.db.settings.gentle:
			line.pivot_offset=Vector2(3,h*.5)
			var tw=line.create_tween().set_loops()
			tw.tween_property(line,"scale:y",.28,.18+(i%5)*.06)
			tw.tween_property(line,"scale:y",1.0,.29+(i%3)*.08)
	button(record,"finish","翻到月末账单",275,331,443,77,_close_book,"primary",29,"next")
	sound.quiet=true
	sound.fx("spoon" if s.flags.record=="spoon" else "bell")
	var tween=curtain.create_tween()
	tween.tween_interval(1.01)
	tween.tween_callback(sound.fx.bind("page"))
	tween.tween_interval(.41)
	tween.tween_callback(sound.fx.bind("book"))
	tween.tween_interval(1.25)
	tween.tween_callback(_close_book)

func _close_book():
	if not ending or not app.stack.is_empty(): return
	ending=false
	sound.quiet=false
	app.pick("next")
