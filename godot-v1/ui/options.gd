extends "res://ui/paper.gd"
## 声音实时试听。分辨率与窗口状态在离开设置时一次性应用。
const HANDLE=preload("res://art/ui/handle.svg")
const LICENCES=[
	["霞鹜文楷","LXGW-OFL.txt"],["站酷快乐体","ZCOOL-OFL.txt"],
	["Godot 引擎","Godot-LICENSE.txt"],["第三方组件","Godot-COPYRIGHT.txt"]
]
var controls
var config
var original
var form
var contact
var field
var channel="邮箱"
var status
var count_text
var warning
var selection
var content
var tab=0

func build():
	match page_id:
		"settings": _settings()
		"feedback": _feedback()
		"about": _about()
		"licenses": _licenses()

func _settings():
	config=app.db.settings
	original=config.duplicate()
	var q=modal("游戏设置",1284,775,"","settings")
	on_back=_store
	txt(q,"声音",56,128,460,56,35,TEAL,LEFT,Title)
	var keys=["master","music","ambience","effects"]
	var labels=["主音量","背景音乐","环境音","操作音效"]
	for j in range(4):
		var y=203+104*j
		txt(q,labels[j],58,y,180,48,28)
		var key=keys[j]
		var amount=txt(q,str(config[key])+"%",470,y,80,50,26,TEAL,RIGHT)
		var slider=HSlider.new()
		slider.name=key
		slider.max_value=100
		slider.min_value=0
		slider.step=1
		slider.value=config[key]
		slider.focus_mode=FOCUS_NONE
		var rail=pane(LINE,7)
		rail.content_margin_top=6
		rail.content_margin_bottom=6
		var active=pane(TEAL,7)
		active.content_margin_top=6
		active.content_margin_bottom=6
		slider.add_theme_stylebox_override("slider",rail)
		for k in ["grabber_area","grabber_area_highlight"]: slider.add_theme_stylebox_override(k,active)
		for k in ["grabber","grabber_highlight"]: slider.add_theme_icon_override(k,HANDLE)
		add_at(q,slider,Rect2(189,y-2,266,56))
		slider.mouse_filter=MOUSE_FILTER_STOP
		slider.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		slider.value_changed.connect(_volume.bind(key,amount))
		slider.drag_ended.connect(_listen.bind(key))
	rect(q,595,146,2,451,LINE)
	txt(q,"阅读与画面",647,128,500,56,35,TEAL,LEFT,Title)
	controls=block(q,648,200,570,434)
	_draw_settings()
	dashed(q,48,631,1187)
	txt(q,"音量可实时试听，离开设置时自动保存。",58,660,613,71,26,SUB)
	button(q,"reset","恢复默认",731,661,210,68,_reset,"light",26)
	button(q,"done","完成",968,659,263,72,_store,"primary",30,"check")

func _volume(value,key,indicator):
	config[key]=int(value)
	indicator.text=str(int(value))+"%"

func _listen(_changed,key):
	if key=="effects" or key=="master": sound.fx("coin",.73)

func _draw_settings():
	clear(controls)
	var labels=["文字速度","显示模式","窗口分辨率","减少动态效果"]
	var keys=["speed","full","size","gentle"]
	var options=[["慢速","标准","快速","即时"],["窗口","全屏"],["1280 × 720","1600 × 900","1920 × 1080"],["关闭","开启"]]
	for i in range(4):
		var k=keys[i]
		var y=i*104
		var disabled=k=="size" and config.full
		txt(controls,labels[i],0,y,217,55,28,SUB if disabled else INK)
		button(controls,k+"_prev","",247,y,54,54,_cycle.bind(k,-1,options[i].size()),"light",26,"back",disabled)
		txt(controls,"跟随屏幕" if disabled else options[i][int(config[k])],307,y,207,55,27,SUB if disabled else TEAL,CENTER)
		button(controls,k+"_next","",522,y,54,54,_cycle.bind(k,1,options[i].size()),"light",26,"arrow",disabled)

func _cycle(key,delta,limit):
	if key in ["full","gentle"]: config[key]=not config[key]
	else: config[key]=posmod(config[key]+delta,limit)
	_draw_settings()

func _reset():
	for k in app.db.DEFAULTS: config[k]=app.db.DEFAULTS[k]
	clear(sheet.get_parent())
	var old=original
	_settings()
	original=old

func _store():
	# 设置不能落盘时，当前会话仍可使用新设置并正常离开面板。
	var saved=app.db.save_settings()
	if config.full!=original.full or config.size!=original.size: app.apply_window()
	app.back()
	if not saved: app.flash("设置已应用到本次游戏，未能保存到磁盘。",true)

func _field_style(node):
	theme_text(node,Body,27,INK)
	node.add_theme_color_override("caret_color",TEAL)
	node.add_theme_color_override("font_placeholder_color",Color("839391"))
	node.add_theme_color_override("selection_color",Color("b5dad7"))
	for k in ["normal","focus","read_only"]:
		var style=pane(PAPER,15,TEAL if k=="focus" else LINE,2)
		style.set_content_margin_all(16)
		node.add_theme_stylebox_override(k,style)
	node.mouse_filter=MOUSE_FILTER_STOP

func _feedback():
	var q=modal("意见反馈",1020,836,"","mail")
	txt(q,"反馈建议",58,124,410,54,30)
	count_text=txt(q,"0 / 1000",740,128,218,47,24,SUB,RIGHT)
	field=TextEdit.new()
	field.placeholder_text="哪段故事让你印象最深？也欢迎告诉我们遇到的问题。"
	field.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	field.context_menu_enabled=true
	add_at(q,field,Rect2(56,188,908,261))
	_field_style(field)
	field.text_changed.connect(_count)
	txt(q,"联系渠道",58,467,261,53,27)
	txt(q,"联系方式",392,467,510,53,27)
	contact=LineEdit.new()
	contact.max_length=160
	add_at(q,contact,Rect2(389,530,573,73))
	_field_style(contact)
	form=block(q,55,530,305,73)
	_contact()
	status=txt(q,"本地试玩版仅在这台电脑上保存草稿，不会发送。",56,623,907,55,26,SUB)
	button(q,"cancel","取消",56,718,200,67,close,"light",28)
	button(q,"save_draft","保存本地草稿",639,713,325,73,_draft,"primary",29,"pen")
	var prior=app.db.latest_feedback()
	if not prior.is_empty():
		channel=prior.channel
		_contact()
		field.text=prior.message
		contact.text=prior.address
		_count()
		status.text="已载入上次的本地草稿。保存后仍只留在这台电脑。"

func _count():
	var n=field.text.length()
	count_text.text="%d / 1000" % n
	count_text.add_theme_color_override("font_color",ORANGE if n>1000 else SUB)

func _contact():
	clear(form)
	for j in range(2):
		var value=["邮箱","QQ"][j]
		button(form,"contact"+str(j),value,157*j,0,143,72,_choose_channel.bind(value),"soft" if value==channel else "light",27)
	contact.placeholder_text="邮箱地址" if channel=="邮箱" else "QQ 号码"

func _choose_channel(value):
	if channel!=value: contact.clear()
	channel=value
	_contact()

func _draft():
	var msg=field.text.strip_edges()
	var address=contact.text.strip_edges()
	var rule=RegEx.new()
	rule.compile(r"^[^@\s]+@[^@\s.]+(?:\.[^@\s.]+)+$" if channel=="邮箱" else "^[1-9][0-9]{4,11}$")
	status.add_theme_color_override("font_color",ORANGE)
	if msg.is_empty() or msg.length()>1000:
		status.text="请填写 1–1000 字的反馈内容。"
		field.grab_focus()
		return
	if not rule.search(address):
		status.text="请检查邮箱地址。" if channel=="邮箱" else "请填写有效的 QQ 号码。"
		contact.grab_focus()
		return
	if not app.db.feedback(msg,channel,address):
		status.text=app.db.error_text
		return
	app.back()
	app.flash("草稿已保存到本机，下次打开可继续编辑")

func _about():
	var q=modal("关于游戏",1208,741,"","info")
	var art_frame=box(q,53,147,415,508,PAPER,12,LINE,2,6)
	art_frame.rotation_degrees=-1.6
	picture(art_frame,art.scene("avenue"),14,14,387,393,TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	txt(art_frame,"梧桐湾大学  ·  南园 307",18,420,379,68,28,TEAL,CENTER)
	mark(q,"leaf",400,545,100,111,HONEY,33)
	txt(q,"生活费是真的不够花",521,140,634,73,47,INK,LEFT,Title)
	paragraph(q,"一个月的生活费，能换来怎样的大学生活？同一张食堂小票，家长和学生也许会算出不同的答案。和家人坐在一起，把这四周过一遍吧。",523,239,611,171,28,SUB)
	dashed(q,523,425,625)
	txt(q,"创作者",524,453,165,51,29,TEAL)
	txt(q,"资助者",524,521,165,51,29,TEAL)
	for j in range(2): txt(q,"名单将在正式发行前补充",700,453+68*j,449,51,26,SUB)
	txt(q,"月度试玩版  v"+str(ProjectSettings.get_setting("application/config/version")),521,617,290,58,24,SUB)
	button(q,"licenses","引擎与字体许可",843,615,310,67,app.open.bind("licenses"),"light",26,"book")

func _licenses():
	var q=modal("开源许可",1440,914,"","book")
	selection=block(q,52,129,1352,68)
	content=TextEdit.new()
	content.editable=false
	content.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	add_at(q,content,Rect2(53,213,1335,639))
	_field_style(content)
	content.add_theme_font_size_override("font_size",23)
	_file(0)

func _file(index):
	tab=index
	clear(selection)
	for j in range(LICENCES.size()):
		button(selection,"doc"+str(j),LICENCES[j][0],j*338,0,319,61,_file.bind(j),"primary" if tab==j else "light",26)
	content.text=FileAccess.get_file_as_string("res://type/"+LICENCES[index][1])
	content.scroll_vertical=0
