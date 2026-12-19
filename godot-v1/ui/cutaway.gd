extends "res://ui/paper.gd"
## 首日四段过场。动画完成和跳过都只提交一次相同的 next 指令。
const Motion = preload("res://ui/motion_art.gd")
var v
var time=0.0
var span=5.0
var done=false
var animation
var meter
var tip
var last_label=""
var triggered=[]
var cues=[]

func build():
	v=params.view
	time=params.get("time",0.0)
	span=clampf(v.text.length()*.122,4.8,6.7)
	match v.motion:
		"clock": cues=[[.05,"alarm"],[.414,"page"],[.684,"key"]]
		"phone": cues=[[.28,"message"],[.67,"tap"]]
		"bike": cues=[[.35,"bell"],[.68,"page"]]
		"key": cues=[[.19,"key"],[.62,"book"]]
	if v.motion!="bike":
		var clip=block(self,0,0,1920,803)
		clip.clip_contents=true
		var a=picture(clip,art.actor(app.game.s.gender,-1),261,127,566,1014)
		slide(a,Vector2(-49,0),.45)
	var base=box(self,113,764,1694,265,Color("fffdf2fa"),29,WHITE,4,17)
	txt(base,v.title,57,20,1270,57,38,FOREST,LEFT,Title)
	paragraph(base,v.text,59,84,1495,124,36,INK)
	var track=box(base,57,220,1572,9,LINE,5)
	meter=box(track,0,0,9,9,TEAL,5)
	button(base,"skip","跳过动画",1401,14,237,67,skip,"bare",25,"fast")
	animation=Motion.new()
	animation.kind=v.motion
	animation.gender=app.game.s.gender
	add_at(self,animation,FILL)
	move_child(animation,base.get_index())
	for cue in cues:
		if cue[0]<=time/span: triggered.append(cue[0])
	tip=block(self,1026,635,556,73)
	_frame()

func _frame():
	var phase=clampf(time/span,0,1)
	meter.size.x=maxf(10,1572*phase)
	animation.phase=phase
	animation.seconds=time
	animation.queue_redraw()
	var sub=""
	match v.motion:
		"clock": sub="再睡五分……不行！" if phase<.38 else ("洗脸，刷牙！" if phase<.68 else "换好衣服，出发！")
		"phone": sub="今日商店已刷新" if phase<.65 else "安全。没有想买的。"
		"key": sub="钥匙呢，钥匙呢……" if phase<.46 else "咔哒！"
	if last_label!=sub:
		last_label=sub
		clear(tip)
		var w=width_of(sub,30)+66
		var chip=pill(tip,sub,(556-w)/2,0,w,63,INK,PAPER,30)
		slide(chip,Vector2(0,9),.12)
	for cue in cues:
		if phase>=cue[0] and not triggered.has(cue[0]):
			triggered.append(cue[0])
			sound.fx(cue[1],.78)

func step(dt):
	if done or app.capture: return
	time+=dt
	_frame()
	if time>=span or app.db.settings.gentle:
		skip()

func skip():
	if done or not app.stack.is_empty(): return
	done=true
	app.pick("next")
