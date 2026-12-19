extends SceneTree
## 按键和鼠标事件经真实 Viewport 分发，不直接发按钮 pressed 信号。
## 这套验收覆盖首局、续档、已读、覆盖确认、4 周全程、月末翻页和跨局收藏。
const Game=preload("res://main.tscn")
const Data=preload("res://core/catalog.gd")
const Run=preload("res://core/run.gd")
var app
var root_dir
var failures=0
var assertions=0
var clicks=0
var tapped={}
var step_id=""

func _initialize():
	root_dir=OS.get_environment("TEMP").path_join("wutong-clicks-"+str(OS.get_process_id()))
	main.call_deferred()

func expect(ok,msg):
	assertions+=1
	if not ok:
		failures+=1
		if failures<=8: push_error(str(msg)+"   @ "+step_id)

func _find(node,id):
	if node is CanvasItem and not node.is_visible_in_tree(): return null
	if node is Button and node.get_meta("action","")==id: return node
	for child in node.get_children():
		var result=_find(child,id)
		if result: return result
	return null

func active():
	return app.stack.back() if app.stack.size() else app.screen

func _text(node):
	if not is_instance_valid(node): return "(no control)"
	return str(node.get_path())+" @"+str(node.get_meta("action","-"))

func click(action):
	if failures>=5: return
	step_id=active().page_id+" → "+str(action)
	var b=_find(active(),action)
	expect(is_instance_valid(b),"缺少按钮")
	if not b: return
	expect(not b.disabled,"按钮不可用")
	if b.disabled: return
	var point=b.get_global_transform_with_canvas()*(b.size*.5)
	var motion=InputEventMouseMotion.new()
	motion.position=point
	motion.global_position=point
	root.push_input(motion,true)
	var over=root.gui_get_hovered_control()
	expect(over==b,"点击遮挡，期望 %s 实际 %s 位置 %s" % [_text(b),_text(over),str(point)])
	if over!=b: return
	for pressed in [true,false]:
		var mouse=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.position=point
		mouse.global_position=point
		mouse.pressed=pressed
		mouse.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(mouse,true)
	clicks+=1
	tapped[step_id]=true
	await process_frame

func key(k):
	for down in [true,false]:
		var event=InputEventKey.new()
		event.keycode=k
		event.pressed=down
		root.push_input(event,true)
	await process_frame

func start_app():
	app=Game.instantiate()
	app.test_dir=root_dir
	app.capture=true
	root.add_child(app)
	await process_frame
	await process_frame

func stop_app():
	await app.audio.shutdown()
	root.remove_child(app)
	app.queue_free()
	await process_frame
	await process_frame

func main():
	if OS.get_environment("CAMPUS_FULL_HD")=="1" and DisplayServer.get_name()!="headless":
		root.borderless=true
		root.size=Vector2i(1920,1080)
	await start_app()
	if DisplayServer.get_name()!="headless":
		print("PLAY window=",DisplayServer.window_get_size()," viewport=",root.get_texture().get_size())
		if OS.get_environment("CAMPUS_FULL_HD")=="1":
			expect(root.get_texture().get_size()==Vector2(1920,1080),"未取得 1080p 视口")
	await menu_checks()
	if not failures: await play(false)
	if not failures: await play(true)
	if not failures: await old_month()
	if is_instance_valid(app): await stop_app()
	if DirAccess.dir_exists_absolute(root_dir):
		for f in DirAccess.get_files_at(root_dir): DirAccess.remove_absolute(root_dir.path_join(f))
		DirAccess.remove_absolute(root_dir)
	print("PLAY clicks=",clicks," unique=",tapped.size()," checks=",assertions," failures=",failures)
	quit(1 if failures else 0)

func menu_checks():
	expect(_find(active(),"continue")==null,"首次进入不应该有继续")
	await click("settings")
	if failures: return
	await click("speed_next")
	await click("full_next")
	expect(_find(active(),"size_next").disabled,"全屏分辨率")
	await click("full_next")
	await click("size_next")
	await click("gentle_next")
	await click("done")
	expect(app.db.settings.gentle and app.db.settings.speed==2 and app.db.settings.size==1,"设置写入")
	await click("settings")
	await click("reset")
	await click("done")
	expect(not app.db.settings.gentle and app.db.settings.size==0,"恢复默认")
	app.db.root=root_dir.path_join("missing")
	await click("settings")
	await click("done")
	expect(active().page_id=="home","磁盘写入失败时仍可关闭设置")
	app.db.root=root_dir
	await click("about")
	await click("licenses")
	for j in range(4):
		await click("doc"+str(j))
		expect(active().content.text.length()>200,"许可文件读取")
	await click("back")
	await key(KEY_ESCAPE)
	await click("feedback")
	await click("save_draft")
	expect(active().page_id=="feedback","空反馈不能保存")
	active().field.text="检查本地草稿"
	await click("contact1")
	active().contact.text="12"
	await click("save_draft")
	expect(active().page_id=="feedback","非法 QQ 不保存")
	active().contact.text="123456"
	await click("save_draft")
	await click("feedback")
	expect(active().contact.text=="123456" and active().field.text=="检查本地草稿","本地草稿重开")
	await click("contact0")
	active().contact.text="campus@example.invalid"
	await click("save_draft")
	await click("awards")
	await click("awards2")
	await click("back")
	await click("quit")
	await click("cancel")
	expect(active().page_id=="home","取消退出")

func same_progress(before,after):
	# 玩家点菜单时游玩时长正常增长，除此以外，所有手帐和剧情数据均须保持不变。
	if after.time_played<before.time_played: return false
	var copy=after.duplicate(true)
	copy.time_played=before.time_played
	if before!=copy:
		for k in copy:
			if copy[k]!=before.get(k): print("CHANGED ",k)
	return before==copy

func check_menu(kind):
	# 逐个点选菜品，在内存副本验证实付金额。原局仅作预览，余额应保持不变。
	var snapshot=app.game.s.duplicate(true)
	var menu=app.screen.menu
	var options={"breakfast":Data.BREAKFAST,"meal":Data.MEALS,"tea":Data.TEA}[kind]
	var seen_icons={}
	for i in range(options.size()):
		await click("item"+str(i))
		if failures: return
		var tile=_find(menu,"item"+str(i))
		var texture=tile.get_child(0).texture
		var fingerprint=str(texture.atlas.resource_path)+str(texture.region)
		expect(not seen_icons.has(fingerprint),"同一张菜单使用了重复图标")
		seen_icons[fingerprint]=true
		expect(Rect2(Vector2.ZERO,texture.atlas.get_size()).encloses(texture.region),"图标越过图集边界")
		var cost=0
		var request
		var title=options[i][1] if kind=="tea" else options[i][0]
		if kind=="breakfast":
			request={i:1}
			expect(menu.draft.food==request,"点选早餐")
			cost=options[i][1]*(7 if options[i][2] else 1)
		else:
			request=i
			expect(menu.draft.index==i,"点选午晚餐或饮品")
			cost=options[i][3] if kind=="tea" else options[i][1]*7
		var labels=[]
		for child in menu.footer.get_children():
			if child is Label: labels.append(child.text)
		expect(" ".join(labels).contains(title) and Data.money(cost) in labels,"小票名称、实付费用")
		var probe=Run.new()
		expect(probe.restore(snapshot) and probe.choose("order",request),"实付选择有效")
		expect(probe.s.balance==snapshot.balance-cost,"实际扣款和小票金额一致")
		if kind=="breakfast": await click("minus"+str(i))
	expect(same_progress(snapshot,app.game.s),"预览餐品不改变状态")
	print("MENU ",kind," unique=",seen_icons.size())

func play(again):
	await click("new")
	await click("month")
	await click("slot0")
	await click("gender_m" if again else "gender_f")
	await click("budget3000" if again else "budget1200")
	await click("start")
	if failures: return
	if again:
		expect(active().page_id=="overwrite","覆盖确认")
		await click("cancel")
		expect(app.db.slots[0].history.size()==1 and app.db.slots[0].run.closed,"取消覆盖保持上局")
		await click("start")
		await click("confirm")
	expect(active().page_id=="stage","进入第一天")
	var g=app.game
	expect(g.is_read()==again,"跨局已读记录")
	expect(g.s.gender==("m" if again else "f"),"主角选择")
	expect(g.s.budget==(30000 if again else 12000),"生活费选择")
	if again:
		for gentle in [true,false]:
			await click("pause")
			await click("settings")
			await click("gentle_next")
			await click("done")
			await click("resume")
			expect((app.screen.motion==null)==gentle and g.view().id=="wake","中途调整动画不影响剧情")
	var method="complete" if again else "skip"
	var seen={}
	var days={}
	var cut_ids=[]
	var calls=0
	var last_leg=0
	var shopping_days={}
	while not g.s.closed and failures==0 and calls<380:
		calls+=1
		var v=g.view()
		days[g.s.day]=true
		seen[v.id]=true
		if active().page_id=="tutorial":
			await click("skip_tutorial" if again else "got_it")
			continue
		if active().page_id=="shop":
			await click("leave_shop")
			continue
		if not again and not g.has_funding() and g.s.day>=2 and not shopping_days.has(g.s.day):
			shopping_days[g.s.day]=true
			if g.s.day==13:
				var old=g.s.duplicate(true)
				await click("journal")
				await click("day4")
				expect(active().log_day==4 and _find(active(),"day14").disabled,"按日跳转不开放未来")
				await click("tomorrow")
				await click("yesterday")
				await click("back")
				await click("moods")
				await click("back")
				expect(same_progress(old,g.s),"回看日记无副作用")
			await click("open_shop")
			for i in (range(9) if g.s.day==2 else [0,1,2]):
				await click("product"+str(i))
				if failures: break
				if _find(active(),"buy").disabled: await click("cancel")
				else: await click("buy")
				if g.has_funding(): break
			if active().page_id=="shop": await click("leave_shop")
			continue
		match v.kind:
			"cut":
				cut_ids.append(v.id)
				if method=="skip": await click("skip")
				else:
					var motion=app.screen.motion
					expect(motion!=null,"完整动画加载")
					if motion:
						app.capture=false
						for j in range(41):
							if not is_instance_valid(motion) or motion.done: break
							motion.step(motion.span/40)
						app.capture=true
						await process_frame
			"breakfast","tea","meal":
				if not again and g.s.day==1 and v.id in ["breakfast","lunch","tea_first"]:
					await check_menu(v.kind)
					if failures: break
				if v.kind=="breakfast":
					if v.id=="breakfast" and g.s.day==1 and not again:
						await click("item7")
						await click("item7")
						await click("minus7")
						await click("ledger")
						await click("got_it")
						for i in range(4): await click("tab"+str(i))
						await click("back")
						await click("open_shop")
						await click("product6")
						await click("cancel")
						await click("leave_shop")
						expect(app.screen.draft.food.get(7,0)==1,"弹窗往返保留餐单")
						await click("reset")
					if g.s.day==1:
						await click("item7")
					elif g.s.day in [8,9]:
						await click("item8")
						await click("item8")
						await click("item8")
					else:
						await click("item0")
				elif v.kind=="meal":
					await click("item0" if again else "item8")
				elif g.s.day==1 and again:
					await click("item17")
				else:
					await click("no")
					continue
				await click("order")
			"read","special":
				if v.get("end",false):
					await click("next")
					await click("finish")
				elif v.id.begins_with("games."):
					var s=g.s.duplicate(true)
					await click("log")
					await click("back")
					await click("people")
					await click("back")
					expect(same_progress(s,g.s),"回看未改变本局状态")
					await click("auto")
					expect(app.screen.auto_play,"启动自动播放")
					app.screen._playback(12)
					await process_frame
					expect(not app.screen.auto_play and g.view().kind=="meal","自动在选餐前停止")
					var bill=g.s.balance
					app.screen._playback(60)
					await key(KEY_SPACE)
					expect(g.view().kind=="meal" and g.s.balance==bill,"不能自动完成付款")
				elif v.id=="alarm.call" and again:
					await click("fast")
					expect(app.screen.fast,"跨局已读可快进")
					app.screen._playback(.5)
					await process_frame
					expect(g.view().id!="alarm.call" and not app.screen.fast,"快进到下一个选择时停止")
				else: await click("next")
			"fund","chat":
				if v.id=="fund.choose": await click("parents" if g.s.supplement==0 and g.s.borrowed>0 else "bro")
				else: await click(v.options[0].id)
			_:
				if v.id=="games":
					await click("pause")
					await click("resume")
					await click("cs")
				elif v.id=="period": await click("buy")
				elif v.id=="internet" or v.id=="dinner_out": await click("go")
				elif v.id=="birthday": await click("gift4")
				elif v.id=="homework": await click("help")
				elif v.id=="pop": await click("no")
				else: await click(v.options[0].id)
		if failures: break
		if not again and ((last_leg==0 and g.s.day>=2) or (last_leg==1 and g.has_funding() and g.view().id=="fund.result")):
			last_leg+=1
			var before=g.s.duplicate(true)
			await click("pause")
			await click("home")
			if last_leg==1:
				app.db.root=root_dir.path_join("missing")
				await click("confirm")
				expect(active().page_id=="unsaved" and app.db.pending.has(0),"保存失败前不能直接退回菜单")
				await click("discard")
				await click("quit")
				await click("confirm")
				expect(active().page_id=="unsaved","退出游戏前再次检查未保存进度")
				await click("cancel")
				await click("cancel")
				await click("continue")
				await click("slot0")
				expect(same_progress(before,app.game.s),"内存中的进度保持不变")
				await click("pause")
				await click("home")
				await click("confirm")
				app.db.root=root_dir
				await click("retry")
				expect(active().page_id=="home" and app.db.pending.is_empty(),"写入恢复后重试成功")
			else:
				await click("confirm")
			await stop_app()
			await start_app()
			await click("continue")
			await click("slot0")
			g=app.game
			expect(same_progress(before,g.s),"重启后待付款、账本或剧情漂移")
	if failures: return
	expect(again or last_leg==2,"需要实际恢复借款中间状态")
	expect(days.size()==28 and g.s.closed,"游玩 28 天")
	expect(cut_ids==["wake","lecture","walk","key"],"首日动画顺序")
	expect(seen.has("period")!=again,"角色专属分支")
	expect(active().page_id=="report","月末页面")
	for i in range(7):
		await click("tab"+str(i))
		if i==0:
			await click("moods")
			await click("back")
		if i==4:
			await click("photo")
			await click("return")
			await click("collection")
			await click("back_to_footprints")
	await click("return")
	expect(app.db.slots[0].history.size()==(2 if again else 1),"结算记录只增加一次")
	print("PLAY path=",method," days=",days.size()," nodes=",calls," stamps=",g.s.unlocks," day=",g.s.day)

func old_month():
	var before=app.db.slots[0].history.duplicate(true)
	await click("continue")
	await click("past0")
	await click("history1")
	await click("tab3")
	await click("return")
	await click("back")
	await click("slot0")
	await click("return")
	await click("back")
	await click("awards")
	await click("awards1")
	await click("back")
	expect(app.db.slots[0].history==before,"旧账单回看只读")
	expect(app.db.slots[0].awards.size()==6,"永久成就")
	expect(app.db.slots[1].history.is_empty() and app.db.slots[2].awards.is_empty(),"槽位独立")
