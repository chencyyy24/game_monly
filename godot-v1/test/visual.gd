extends SceneTree
## 直接渲染真实的主场景，使用临时存档和系统临时目录，不接触玩家数据。
const Main = preload("res://main.tscn")
var app
var outdir
var save_dir
var filters=[]
var errors=0

func _initialize():
	outdir=OS.get_environment("TEMP").path_join("campus-view")
	if OS.get_environment("CAMPUS_SCREENSHOTS"): outdir=OS.get_environment("CAMPUS_SCREENSHOTS")
	save_dir=outdir.path_join("save-"+str(OS.get_process_id()))
	DirAccess.make_dir_recursive_absolute(outdir)
	filters=OS.get_cmdline_user_args()
	run.call_deferred()

func wait_frames(n=2):
	for i in range(n): await process_frame

func snap(key):
	if filters.size() and not filters.has(key): return
	await wait_frames()
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	if OS.get_environment("CAMPUS_FULL_HD")=="1" and image.get_size()!=Vector2i(1920,1080):
		errors+=1
	var file=outdir.path_join(key+".png")
	var result=image.save_png(file)
	if result!=OK: errors+=1
	print("SNAP ",key," ",image.get_size()," rc=",result)

func run():
	# Windows 会在启动时按桌面工作区收窄窗口。验收可主动要求精确的 1080p 视口。
	if OS.get_environment("CAMPUS_FULL_HD")=="1" and DisplayServer.get_name()!="headless":
		root.borderless=true
		root.size=Vector2i(1920,1080)
		await wait_frames()
	app=Main.instantiate()
	app.test_dir=save_dir
	app.capture=true
	root.add_child(app)
	await snap("home")
	await scenes()
	if filters.is_empty() or filters.has("normal") or filters.has("spending") or filters.has("friends"):
		await normal_month()
	await app.audio.shutdown()
	app.queue_free()
	app=null
	await wait_frames(4)
	if DirAccess.dir_exists_absolute(save_dir):
		for file in DirAccess.get_files_at(save_dir): DirAccess.remove_absolute(save_dir.path_join(file))
		DirAccess.remove_absolute(save_dir)
	print("VISUAL errors: ",errors)
	quit(1 if errors else 0)

func scenes():
	app.open("new")
	await snap("new")
	app.open("slots",{"new":true})
	await snap("slots")
	app.open("setup",{"index":0})
	await snap("setup")
	app.dismiss()
	app.open("quit")
	await snap("quit")
	app.dismiss()
	for key in ["settings","about","feedback","licenses"]:
		app.open(key)
		await snap(key)
		app.dismiss()
	app.start(0,1200,"f")
	var stage=app.screen
	for pair in [["wake",.25],["wash",.53],["shirt",.74]]:
		await cut(pair[0],pair[1])
	stage.proceed()
	await snap("tutorial")
	app.stack.back()._finish_tip(false)
	await snap("breakfast")
	stage.menu._choose(8)
	stage.menu._choose(8)
	stage.menu._choose(14)
	await snap("breakfast_full")
	app.open("shop")
	await snap("shop")
	app.open("product",{"index":3})
	await snap("product")
	app.buy(3)
	await snap("purchased")
	app.back()
	stage.menu._send()
	await cut("lecture",.51)
	stage.proceed()
	app.stack.back()._finish_tip(false)
	await snap("phone")
	app.pick("pay")
	stage.menu._choose(8)
	await snap("lunch")
	stage.menu._send()
	stage.menu._choose(5)
	await snap("tea")
	app.pick("no")
	await cut("walk",.42)
	stage.proceed()
	await cut("key",.3)
	stage.proceed()
	await snap("games")
	app.open("pause")
	await snap("pause")
	app.back()
	app.pick("cs")
	await snap("reply")
	app.pick("next")
	app.pick("order",5)
	await snap("day2")
	for key in ["people","log","awards","moods"]:
		app.open(key)
		if key=="log": app.stack.back()._page_diary(1)
		await snap(key)
		app.back()
	app.open("ledger")
	for i in range(4):
		app.stack.back()._tab(i)
		await snap("ledger"+str(i))
	app.back()
	app.home()
	await snap("home2")
	app.open("continue")
	await snap("continued")
	app.resume(0)
	await tour()

func tour():
	var g=app.game
	var flags={}
	var steps=0
	var daily=0
	var spent_day=0
	while steps<320 and not g.s.closed:
		steps+=1
		if not g.has_funding() and g.s.day!=spent_day:
			spent_day=g.s.day
			for i in range(9):
				if g.has_funding(): break
				g.buy(i)
		var v=g.view()
		if v.id in ["fund.choose","fund.room","fund.result","fund.parents","utility","birthday","period","attendance","homework","dinner_out","pop","close","movie","midpoint","courier.yes","week4","delivery","track.run","notes"] and not flags.has(v.id):
			flags[v.id]=true
			app.screen.render()
			await snap(v.id.replace(".","_"))
			await wait_frames(1)
		var ok=false
		if v.kind=="breakfast": ok=g.choose("order",{7:1})
		elif v.kind=="meal": ok=g.choose("order",9)
		elif v.kind=="tea": ok=g.choose("no")
		elif v.kind in ["read","cut","special"]:
			if v.id=="close":
				app.pick("next")
				break
			ok=g.next()
		elif v.id=="fund.choose":
			daily+=1
			ok=g.choose("room" if daily==1 else "parents")
		elif v.id=="fund.room": ok=g.choose("mate0")
		elif v.id=="birthday": ok=g.choose("gift4")
		else: ok=g.choose(v.options[0].id)
		if not ok:
			print("stalled: ",v.id)
			errors+=1
			return
	if not g.s.closed:
		errors+=1
		return
	var panel=app.screen
	for i in range(7):
		panel._tab(i)
		await snap("report"+str(i))
		if i==0:
			app.open("moods",{"data":panel.data})
			await snap("journal")
			app.back()
		await wait_frames(1)
	panel._collection()
	await snap("album")
	app.open("postcard",{"data":panel.data})
	await snap("photo")
	app.back()
	app.home()
	app.open("history",{"index":0})
	await snap("history")
	print("TOUR ",steps," pages. ",g.s.balance," jiao, ",g.s.supplement," supplement, ",g.s.borrowed," loans")

func cut(key,p):
	if filters.size() and not filters.has(key): return
	var m=app.screen.motion
	m.time=p*m.span
	m._frame()
	await snap(key)

func normal_month():
	# 第二槽按常见餐单完成一局，给说明页提供一份由真实收支算出的普通账单。
	app.home()
	var run=app.Run.new()
	run.start(1500,"m",307)
	app.db.commit(1,run,true)
	app.resume(1)
	var g=app.game
	var picks={"internet":"go","birthday":"gift4","ktv":"no","dinner_out":"go","pop":"no","movie":"bus","homework":"help"}
	for n in range(300):
		var v=g.view()
		var ok=false
		if v.id=="close":
			app.pick("next")
			break
		match v.kind:
			"breakfast": ok=g.choose("order",{0:1})
			"meal": ok=g.choose("order",2 if v.id=="lunch" else 5)
			"tea": ok=g.choose("no")
			"read","special","cut": ok=g.next()
			_:
				var best=v.options[0]
				for o in v.options:
					if o.amount<best.amount: best=o
				ok=g.choose(picks.get(v.id,best.id))
		if not ok: break
	if not g.s.closed or g.s.borrowed or g.s.supplement:
		errors+=1
		return
	await snap("normal")
	app.screen._tab(1)
	await snap("spending")
	app.open("postcard",{"data":app.screen.data})
	await snap("friends")
	app.back()
	print("NORMAL spend=",g.s.spent," balance=",g.s.balance," mood=",g.s.mood)
