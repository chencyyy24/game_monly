extends Control
## 界面统一在 1920×1080 画布上排版。按钮的文字和图案不截获点击。
const Data = preload("res://core/catalog.gd")
const Ink = preload("res://ui/ink.gd")
const Body = preload("res://type/LXGWWenKai-Medium.ttf")
const Title = preload("res://type/ZCOOLKuaiLe-Regular.ttf")
const INK = Color("233e48")
const SUB = Color("557175")
const FOREST = Color("175759")
const TEAL = Color("167c76")
const JADE = Color("188d80")
const MINT = Color("dbf1e5")
const PALE = Color("edf6ed")
const ORANGE = Color("d05235")
const CORAL = Color("ef744d")
const HONEY = Color("ffcb61")
const WHEAT = Color("fff0c6")
const CREAM = Color("fff9e9")
const PAPER = Color("fffcf2")
const LINE = Color("e7dcc3")
const FAINT = Color("f4efdf")
const DUSK = Color("0d2534a6")
const SHADOW = Color("162c3440")
const CLEAR = Color.TRANSPARENT
const WHITE = Color.WHITE
const LEFT = HORIZONTAL_ALIGNMENT_LEFT
const CENTER = HORIZONTAL_ALIGNMENT_CENTER
const RIGHT = HORIZONTAL_ALIGNMENT_RIGHT
const FILL = Rect2(0,0,1920,1080)
const TINTS = [Color("d9683c"),Color("4d8266"),Color("8168a0"),Color("1a7976")]
var app
var art
var sound
var page_id = ""
var params = {}
var sheet: Control
var on_back = Callable()
var hovered_hint = ""

func init(controller, key: String, args: Dictionary = {}):
	app = controller
	art = app.art
	sound = app.audio
	page_id = key
	params = args
	mouse_filter = MOUSE_FILTER_IGNORE
	size = FILL.size
	name = key.capitalize().replace(" ","")

func add_at(parent: Node, node: Control, r: Rect2) -> Control:
	node.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = r.position
	node.size = r.size
	return node

func block(parent,x=0,y=0,w=1920,h=1080) -> Control:
	return add_at(parent,Control.new(),Rect2(x,y,w,h))

func clear(parent: Node):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func pane(fill: Color, radius: int=20, edge: Color=CLEAR, line: int=0, shadow: int=0, shade: Color=SHADOW) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	if line>0:
		sb.set_border_width_all(line)
		sb.border_color=edge
	if shadow>0:
		sb.shadow_size=shadow
		sb.shadow_offset=Vector2(0,round(shadow*.55))
		sb.shadow_color=shade
	sb.set_content_margin_all(0)
	sb.anti_aliasing=true
	return sb

func box(parent,x,y,w,h,fill: Color=PAPER,radius: int=18,edge: Color=CLEAR,line: int=0,shadow: int=0,shade: Color=SHADOW) -> Panel:
	var pl = Panel.new()
	pl.add_theme_stylebox_override("panel",pane(fill,radius,edge,line,shadow,shade))
	add_at(parent,pl,Rect2(x,y,w,h))
	return pl

func rect(parent,x,y,w,h,fill) -> ColorRect:
	var r = ColorRect.new()
	r.color=fill
	add_at(parent,r,Rect2(x,y,w,h))
	return r

func gradient(parent,x,y,w,h,first: Color,last: Color,vertical=false):
	var tex = GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([first,last])
	tex.fill_to = Vector2.DOWN if vertical else Vector2.RIGHT
	tex.width = 16 if vertical else 512
	tex.height = 512 if vertical else 16
	return picture(parent,tex,x,y,w,h,TextureRect.STRETCH_SCALE)

func dashed(parent,x,y,w,fill: Color=LINE):
	var row = block(parent,x,y,w,2)
	for n in range(0,int(w),18): rect(row,n,0,min(10,w-n),2,fill)
	return row

func picture(parent,texture: Texture2D,x,y,w,h,stretch=TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var t = TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = stretch
	t.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_at(parent,t,Rect2(x,y,w,h))
	return t

func background(key):
	return picture(self,art.scene(key),0,0,1920,1080,TextureRect.STRETCH_KEEP_ASPECT_COVERED)

func mark(parent,symbol,x,y,w,h,color: Color=INK,angle=0.0):
	var icon = Ink.new()
	icon.symbol=symbol
	icon.ink=color
	add_at(parent,icon,Rect2(x,y,w,h))
	if angle:
		icon.pivot_offset=icon.size/2
		icon.rotation_degrees=angle
	return icon

func theme_text(node,text_font,pt,fg):
	node.add_theme_font_override("font",text_font)
	node.add_theme_font_size_override("font_size",pt)
	node.add_theme_color_override("font_color",fg)

func width_of(text,pt,font=Body):
	return ceilf(font.get_string_size(str(text),LEFT,-1,pt).x)

func txt(parent,value,x,y,w,h,pt: int=30,fg: Color=INK,align=LEFT,font=Body,wrap=false) -> Label:
	var t = Label.new()
	t.text=str(value)
	t.horizontal_alignment=align
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	t.clip_text=true
	t.mouse_filter=MOUSE_FILTER_IGNORE
	if wrap:
		t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		t.add_theme_constant_override("line_spacing",5)
	elif not t.text.contains("\n"):
		while pt>15 and width_of(value,pt,font)>w-1: pt-=1
	theme_text(t,font,pt,fg)
	add_at(parent,t,Rect2(x,y,w,h))
	return t

func paragraph(parent,value,x,y,w,h,pt=29,fg=INK,align=LEFT):
	var t = txt(parent,value,x,y,w,h,pt,fg,align,Body,true)
	t.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	return t

func outlined(t: Label,color: Color,amount: int):
	t.add_theme_color_override("font_outline_color",color)
	t.add_theme_constant_override("outline_size",amount)
	return t

func pill(parent,text,x,y,w,h,bg=MINT,fg=FOREST,pt=24):
	var chip = box(parent,x,y,w,h,bg,roundi(h/2.0))
	txt(chip,text,8,-1,w-16,h,pt,fg,CENTER)
	return chip

func hit(parent,id,x,y,w,h,callback: Callable,fill=CLEAR,hover=Color("fff7d3"),radius=16,edge=CLEAR,border=0,shadow=0,off=false) -> Button:
	var b = Button.new()
	b.set_meta("action",id)
	b.name="Action_"+str(id)
	b.focus_mode=FOCUS_NONE
	b.disabled=off
	b.clip_text=true
	b.add_theme_stylebox_override("normal",pane(fill,radius,edge,border,shadow))
	b.add_theme_stylebox_override("hover",pane(hover,radius,edge,border,shadow+1 if shadow>0 else 0))
	b.add_theme_stylebox_override("pressed",pane(hover.darkened(.07),radius,edge,border))
	b.add_theme_stylebox_override("disabled",pane(fill,radius,edge,border))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	add_at(parent,b,Rect2(x,y,w,h))
	b.mouse_filter=MOUSE_FILTER_STOP
	if not off:
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		b.pressed.connect(_activate.bind(b,callback))
	return b

func _activate(button: Button,callback: Callable):
	if not button.is_inside_tree() or not button.is_visible_in_tree() or button.disabled: return
	sound.fx("tap",.74)
	if callback.is_valid(): callback.call()

func button(parent,id,label,x,y,w,h,callback: Callable,kind="light",pt=29,symbol="",off=false,radius=18):
	var palette = {
		"primary":[TEAL,JADE,WHITE,CLEAR,0,4],
		"gold":[HONEY,Color("ffda81"),INK,CLEAR,0,4],
		"dark":[INK,FOREST,PAPER,CLEAR,0,4],
		"danger":[Color("bf513d"),Color("d46344"),WHITE,CLEAR,0,3],
		"light":[PAPER,WHEAT,INK,LINE,2,0],
		"soft":[MINT,Color("c7ecdf"),FOREST,CLEAR,0,0],
		"bare":[CLEAR,Color("f1e9ce"),SUB,CLEAR,0,0],
		"off":[Color("eae6d8"),FAINT,Color("877f73"),CLEAR,0,0]
	}
	var c = palette["off" if off else kind]
	var b = hit(parent,id,x,y,w,h,callback,c[0],c[1],radius,c[3],c[4],c[5],off)
	if symbol.is_empty():
		txt(b,label,8,-1,w-16,h,pt,c[2],CENTER)
	elif str(label).is_empty():
		var edge = minf(w,h)*.58
		mark(b,symbol,(w-edge)/2,(h-edge)/2,edge,edge,c[2])
	else:
		var iw = minf(h*.61,pt*1.13)
		var tw = minf(w-iw-27,width_of(label,pt)+4)
		var x0 = (w-iw-10-tw)/2
		mark(b,symbol,x0,(h-iw)/2,iw,iw,c[2])
		txt(b,label,x0+iw+10,-1,tw,h,pt,c[2],CENTER)
	return b

func slide(node: Control,offset=Vector2(0,16),duration=.21):
	if app.db.settings.gentle or app.capture: return
	var target=node.position
	node.position=target+offset
	node.modulate.a=0
	var tween = node.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node,"position",target,duration)
	tween.tween_property(node,"modulate:a",1.0,duration*.84)

func close():
	if on_back.is_valid(): on_back.call()
	else: app.back()

func modal(title,w,h,sub="",icon=""):
	var shade = rect(self,0,0,1920,1080,DUSK)
	shade.mouse_filter=MOUSE_FILTER_STOP
	sheet = box(self,(1920-w)/2,(1080-h)/2,w,h,CREAM,32,WHITE,3,26)
	sheet.mouse_filter=MOUSE_FILTER_STOP
	var tape = box(sheet,w-254,-14,144,33,Color("ffd574db"),3)
	tape.rotation_degrees=4
	for j in range(6):
		var stripe=rect(tape,12+j*23,-1,8,33,Color("fff1bd88"))
		stripe.rotation_degrees=-22
	if not icon.is_empty():
		mark(sheet,icon,43,33,46,46,TEAL)
	var x0 = 100 if icon else 43
	var tw = width_of(title,45,Title)+7
	txt(sheet,title,x0,22,tw,64,45,INK,LEFT,Title)
	if sub: txt(sheet,sub,x0+tw+21,36,w-x0-tw-160,46,25,SUB)
	button(sheet,"back","",w-90,25,58,58,close,"bare",27,"cross",false,29)
	dashed(sheet,42,101,w-84)
	slide(sheet)
	return sheet

func scroll(parent,x,y,w,h):
	var holder=ScrollContainer.new()
	add_at(parent,holder,Rect2(x,y,w,h))
	holder.mouse_filter=MOUSE_FILTER_STOP
	holder.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	holder.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	holder.follow_focus=true
	var bar=holder.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll",pane(FAINT,6))
	for k in ["grabber","grabber_highlight","grabber_pressed"]: bar.add_theme_stylebox_override(k,pane(Color("71afa3"),6))
	bar.custom_minimum_size.x=12
	var content=Control.new()
	content.mouse_filter=MOUSE_FILTER_IGNORE
	content.custom_minimum_size=Vector2(w-24,h-1)
	holder.add_child(content)
	return content

func bar(parent,x,y,w,h,progress,color=TEAL,base=LINE):
	var track = box(parent,x,y,w,h,base,int(h*.5))
	if progress>0: box(track,0,0,maxf(h,w*clampf(progress,0,1)),h,color,int(h*.5))
	return track
