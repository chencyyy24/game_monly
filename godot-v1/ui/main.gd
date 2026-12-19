extends Control
## 主场景负责换页和存档边界。剧情推进、支付逻辑完全交给 Run。
const Run = preload("res://core/run.gd")
const Archive = preload("res://core/archive.gd")
const Art = preload("res://ui/illustrations.gd")
const Sound = preload("res://ui/sound.gd")
const Home = preload("res://ui/home.gd")
const Stage = preload("res://ui/stage.gd")
const Menus = preload("res://ui/menus.gd")
const Options = preload("res://ui/options.gd")
const Book = preload("res://ui/book.gd")
const Shop = preload("res://ui/shopping.gd")
const Paper = preload("res://ui/paper.gd")
const RESOLUTIONS = [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
var db
var art = Art.new()
var audio = Sound.new()
var game
var slot = -1
var screen
var stack=[]
var capture=false
var test_dir=""
var noted_recovery=false
var toast
var active_time=0.0
var busy=false
var returning_to_shop=false

func _ready():
	get_tree().auto_accept_quit=false
	db=Archive.new(test_dir if test_dir else "user://records")
	add_child(audio)
	audio.setup(db.settings)
	if not capture: apply_window()
	home()

func apply_window():
	if capture or DisplayServer.get_name()=="headless": return
	var win=get_window()
	win.min_size=Vector2i(960,540)
	if db.settings.full:
		win.mode=Window.MODE_FULLSCREEN
		return
	if win.mode!=Window.MODE_WINDOWED: win.mode=Window.MODE_WINDOWED
	var desired=RESOLUTIONS[db.settings.size]
	var area=DisplayServer.screen_get_usable_rect(win.current_screen)
	var ratio=minf(1.0,minf((area.size.x-20)/float(desired.x),(area.size.y-52)/float(desired.y)))
	var fitted=Vector2i(Vector2(desired)*ratio)
	win.size=fitted
	win.position=area.position+Vector2i((area.size-fitted)/2)+Vector2i(0,11)

func _process(dt):
	if game!=null and not game.s.closed and stack.is_empty() and (capture or get_window().has_focus()):
		active_time+=dt
		game.s.time_played=int(active_time)

func dispose(node):
	if not is_instance_valid(node): return
	if node.get_parent(): node.get_parent().remove_child(node)
	node.queue_free()

func dismiss():
	while not stack.is_empty(): dispose(stack.pop_back())

func _switch(scene,key,args={}):
	dismiss()
	dispose(screen)
	screen=scene.new()
	screen.init(self,key,args)
	add_child(screen)
	screen.build()

func home(keep_in_memory=false):
	if game and not keep_in_memory and not save():
		open("unsaved",{"quitting":false})
		return
	game=null
	slot=-1
	audio.quiet=false
	returning_to_shop=false
	_switch(Home,"home")

func open(key: String, args: Dictionary = {}):
	if key=="continue":
		open("slots",{"new":false})
		return
	var script=Menus
	if key in ["settings","feedback","about","licenses"]: script=Options
	if key in ["ledger","people","log","awards","history","report","postcard","moods"]: script=Book
	elif key in ["shop","product"]: script=Shop
	if not stack.is_empty(): stack.back().hide()
	if screen and screen.page_id=="stage" and key in ["pause","shop","ledger","log","people","quit","moods"]:
		screen.stop_play()
	var panel=script.new()
	panel.init(self,key,args)
	stack.append(panel)
	add_child(panel)
	panel.build()

func back():
	if stack.is_empty(): return
	dispose(stack.pop_back())
	if not stack.is_empty(): stack.back().show()
	elif screen.page_id=="home" and screen.wind.gentle!=db.settings.gentle: screen.build()
	elif screen.page_id=="stage" and not screen.ending and screen.reduced_motion!=db.settings.gentle:
		screen.render(true)

func save(fresh=false):
	if not game: return true
	var ok=db.commit(slot,game,fresh)
	if not ok: flash(db.error_text,true)
	return ok

func start(index: int, budget: int, gender: String):
	slot=index
	game=Run.new()
	game.start(budget,gender)
	active_time=0
	returning_to_shop=false
	_switch(Stage,"stage")
	save(true)

func resume(index: int):
	var run=Run.new()
	if not run.restore(db.slots[index].run):
		flash("读取失败，请检查本地存档",true)
		return
	game=run
	slot=index
	active_time=game.s.time_played
	returning_to_shop=game.has_funding() and game.s.fund.op.has("product")
	_switch(Stage,"stage")

func _paid(before: int):
	var diff=game.s.balance-before
	if diff<0: audio.fx("coin")
	elif diff>0: audio.fx("receive")

func pick(id: String,payload=null):
	if busy or game==null or not stack.is_empty(): return
	var before=game.s.balance
	var in_funding=game.has_funding()
	if not game.choose(id,payload): return
	busy=true
	_paid(before)
	save()
	if game.s.closed:
		audio.scene("ending")
		_switch(Book,"report",{"data":db.slots[slot].history.front(),"new":true})
	elif returning_to_shop and in_funding and not game.has_funding():
		returning_to_shop=false
		screen.render(true)
		open("shop",{"notice":game.s.notice})
	else: screen.render(in_funding and not game.has_funding() and id=="cancel")
	busy=false

func buy(index:int):
	if busy or game==null: return
	var before=game.s.balance
	if not game.buy(index): return
	busy=true
	dismiss()
	_paid(before)
	save()
	returning_to_shop=game.has_funding()
	screen.render(true)
	if not returning_to_shop: open("shop",{"notice":game.s.notice})
	busy=false

func flash(message: String,important=false):
	if is_instance_valid(toast): dispose(toast)
	toast=Paper.new()
	toast.init(self,"toast")
	toast.z_index=50
	add_child(toast)
	var wide=clampf(toast.width_of(message,26)+88,320,1680)
	var q=toast.box(toast,(1920-wide)*.5,52,wide,64,Paper.ORANGE if important else Paper.INK,32,Paper.PAPER,2,9)
	toast.txt(q,message,20,0,wide-40,64,26,Paper.PAPER,Paper.CENTER)
	var task=toast.create_tween()
	task.tween_interval(4.2 if important else 2.2)
	task.tween_property(toast,"modulate:a",0.0,.26)
	task.tween_callback(toast.queue_free)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and not audio.closing:
		if stack.is_empty() or stack.back().page_id not in ["quit","unsaved"]: open("quit")

func _unhandled_key_input(event):
	if audio.closing or not event.pressed or event.echo: return
	if event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not stack.is_empty(): stack.back().close()
		elif screen.page_id=="home": open("quit")
		elif screen.page_id=="stage": screen.escape()
		else: home()
	elif stack.is_empty() and screen.page_id=="stage" and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		screen.proceed()
		get_viewport().set_input_as_handled()

func quit_game(discard=false):
	if audio.closing: return
	# 磁盘不可写时既不能静默丢失本局，也不应让玩家卡在退出对话框。
	if not discard and (not save() or not db.retry_pending()):
		open("unsaved",{"quitting":true})
		return
	get_viewport().gui_disable_input=true
	await audio.shutdown()
	get_tree().quit()
