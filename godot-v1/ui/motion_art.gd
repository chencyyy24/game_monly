extends Control
## 插画前景的小物与步行小人。关节按步相计算，钟摆、钥匙和气泡各有独立轨迹。
const FontInk = preload("res://type/LXGWWenKai-Medium.ttf")
const PAPER=Color("fff9df")
const BRIGHT=Color("ffffff")
const INK=Color("243e49")
const LINE=Color("805039")
const SUN=Color("ffbf53")
const CORAL=Color("e86847")
const BLUE=Color("69a7b5")
const GREEN=Color("197b73")
const MINT=Color("b8e2d9")
const DARK=Color("172f3c")
const SKIN=Color("ffd3ab")
const HAIR=Color("553b38")
var kind=""
var phase=0.0
var seconds=0.0
var gender="f"

func _dot(at,r,col,edge=Color.TRANSPARENT,thick=4.0):
	draw_circle(at,r,col,true,-1,true)
	if edge.a: draw_circle(at,r,edge,false,thick,true)

func _arc(at,r,a,b,c,w):
	draw_arc(at,r,a,b,36,c,w,true)

func _line(a,b,c,w):
	draw_line(a,b,c,w,true)
	_dot(a,w*.5,c)
	_dot(b,w*.5,c)

func _poly(p,c,edge=Color.TRANSPARENT,w=4):
	var points=PackedVector2Array()
	for i in range(0,p.size(),2): points.append(Vector2(p[i],p[i+1]))
	draw_colored_polygon(points,c)
	if edge.a>0:
		points.append(points[0])
		draw_polyline(points,edge,w,true)

func _rect(x,y,w,h,r,c,edge=Color.TRANSPARENT,thick=4):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(round(r))
	style.border_color=edge
	if edge.a>0: style.set_border_width_all(thick)
	draw_style_box(style,Rect2(x,y,w,h))

func _label(text,x,y,w,pt,c):
	draw_string(FontInk,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER,w,pt,c)

func _spark(at,r,col=SUN):
	var p=PackedVector2Array()
	for i in range(8): p.append(at+Vector2.from_angle(i*PI/4)*r*(1 if i%2==0 else .25))
	draw_colored_polygon(p,col)

func _draw():
	var center=Vector2(1300,421)
	var pop=1-pow(1-clampf(phase*7.5,0,1),3)
	var unit=.81+pop*.19
	if kind!="bike":
		for i in range(6):
			var side=(-1.0 if i%2==0 else 1.0)
			var at=center+Vector2(side*(228+38*cos(seconds+i)),sin(i*11.4+seconds)*156)
			_spark(at,9+abs(sin(seconds*2+i))*18,PAPER if i%3 else SUN)
		draw_set_transform(center,0,Vector2.ONE*unit)
	match kind:
		"clock":
			if phase<.38:
				_alarm(center)
				if phase<.15:
					draw_set_transform(Vector2.ZERO)
					var lid=540*(1-smoothstep(.0,.15,phase))
					draw_rect(Rect2(-1,0,1922,lid),Color("13232bf5"))
					draw_rect(Rect2(-1,1080-lid,1922,lid),Color("13232bf5"))
			elif phase<.68: _wash(center)
			else: _shirt(center)
		"phone": _phone(center)
		"bike": _walk()
		"key": _lock(center)

func _alarm(at):
	var wobble=sin(seconds*36)*.093
	draw_set_transform(at+Vector2(0,-abs(sin(seconds*16))*13),wobble)
	for side in [-1,1]:
		_line(Vector2(side*79,81),Vector2(side*107,146),LINE,22)
		_line(Vector2(side*80,-71),Vector2(side*105,-112),LINE,15)
		_dot(Vector2(side*105,-106),53,PAPER,INK,6)
		_dot(Vector2(side*108,-107),43,CORAL)
		var dx=Vector2(side*167,-118)
		_line(dx,dx+Vector2(28*side,-17),PAPER,10)
		_line(dx+Vector2(6*side,30),dx+Vector2(37*side,29),SUN,11)
	_line(Vector2(0,-150),Vector2(0,-123),INK,16)
	_line(Vector2(-21,-151),Vector2(21,-151),SUN,18)
	_dot(Vector2.ZERO,147,PAPER)
	_dot(Vector2.ZERO,139,CORAL,INK,6)
	_dot(Vector2.ZERO,115,PAPER,LINE,5)
	for k in range(12):
		var step=Vector2.from_angle(k*TAU/12)
		_line(step*91,step*101,INK,6)
	_line(Vector2.ZERO,Vector2(-43,41),INK,13)
	_line(Vector2.ZERO,Vector2(-47,72),CORAL,8)
	_line(Vector2.ZERO,Vector2.from_angle(-1.6+seconds*PI)*80,GREEN,4)
	_dot(Vector2.ZERO,12,SUN,INK,4)

func _wash(at):
	draw_set_transform(at,-.08)
	_rect(-85,-45,189,184,23,PAPER,INK,6)
	_rect(-79,-8,177,109,7,BLUE)
	_line(Vector2(-93,-45),Vector2(112,-45),INK,13)
	for j in range(4):
		var x=-120+j*78
		var r=17+7*(j%2)
		var pos=Vector2(x+24*sin(j+seconds*3),-fposmod(seconds*133+j*77,197))
		_dot(pos,r,Color("dff7f7ee"),PAPER,4)
		_arc(pos,r*.63,PI,PI*1.42,BRIGHT,5)
	draw_set_transform(at+Vector2(26*sin(17*seconds),-77),.26)
	_rect(-164,-38,101,53,8,BRIGHT,INK,4)
	for i in range(6): _line(Vector2(-151+15*i,-27),Vector2(-151+15*i,-3),BLUE,5)
	_rect(-171,-4,345,32,17,CORAL,INK,4)
	_line(Vector2(22,10),Vector2(143,10),PAPER,6)

func _shirt(at):
	var p=smoothstep(.68,.79,phase)
	draw_set_transform(at+Vector2(0,130*(1-p)),.09*sin(seconds*4))
	_arc(Vector2(0,-145),20,-PI,PI*.55,INK,8)
	_line(Vector2(0,-125),Vector2(0,-96),INK,8)
	_poly([-44,-105,-100,-85,-176,4,-119,56,-83,27,-91,148,91,148,83,27,119,56,176,4,100,-85,44,-105],
		SUN if gender=="f" else BLUE,PAPER,12)
	_poly([-42,-105,0,139,42,-105],PAPER)
	_poly([-44,-107,-69,-33,-43,-46,0,132,44,-46,69,-33,44,-107,0,-22],GREEN if gender=="m" else CORAL,LINE,3)
	_rect(21,4,52,41,7,PAPER,LINE,3)
	_spark(Vector2(-139,-107),29)

func _phone(at):
	var enter=smoothstep(.01,.28,phase)
	var exit=smoothstep(.83,1.0,phase)
	draw_set_transform(at+Vector2(0,344*(1-enter)+466*exit),-.12+sin(seconds*3.8)*.018)
	_rect(-117,-212,234,424,41,PAPER,BRIGHT,5)
	_rect(-111,-206,222,412,36,INK)
	_rect(-99,-193,198,386,27,Color("374e68"))
	_rect(-37,-189,74,14,8,DARK)
	_label("08:00",-86,-134,172,28,PAPER)
	_label("每日刷新",-87,-89,174,29,PAPER)
	for j in range(4):
		var y=38*(1-smoothstep(.23+j*.038,.4+j*.038,phase))
		draw_set_transform(at+Vector2(-47+91*(j%2),-34+92*int(j/2)+y+344*(1-enter)+466*exit),-.12+sin(seconds*3.8)*.018)
		_rect(-39,-33,78,82,10,[CORAL,GREEN,BLUE,SUN][j],PAPER,2)
		if j%2==0: _spark(Vector2(0,1),26,PAPER)
		else:
			_dot(Vector2(0,1),21,PAPER)
			_dot(Vector2(8,-4),17,GREEN if j==1 else SUN)
		_line(Vector2(-14,32),Vector2(14,32),PAPER,4)

func _lock(at):
	var rotate=smoothstep(.42,.63,phase)
	draw_set_transform(at+Vector2(0,-22),.023)
	_rect(-101,-166,202,338,54,PAPER,INK,6)
	_rect(-83,-149,166,297,45,SUN,LINE,3)
	_label("307",-80,-77,160,44,LINE)
	_dot(Vector2(0,44),68,LINE,PAPER,8)
	_dot(Vector2(0,44),50,INK)
	var offset=Vector2(0,21)+Vector2(153,-94)*(1-smoothstep(.06,.4,phase))
	draw_set_transform(at+offset,.63+rotate*1.6+sin(seconds*5)*.07)
	_rect(-14,-9,52,166,9,Color("d2e2de"),INK,5)
	_rect(-15,4,80,20,4,Color("d2e2de"),INK,4)
	_rect(-15,36,71,18,4,Color("d2e2de"),INK,4)
	_dot(Vector2(10,145),58,CORAL,INK,6)
	_dot(Vector2(10,149),24,PAPER,INK,4)
	if phase>.62:
		draw_set_transform(at,0)
		for k in range(5):
			var dir=Vector2.from_angle(TAU*k/5)
			_line(dir*153,dir*(180+sin(seconds*6)*16),PAPER,8)

func _walk():
	# 脚底落地时相对地面保持静止，髋到足尖的两个等长关节按余弦定理解算。
	var pos=Vector2(376+phase*1110,693)
	var stride=100.0
	var cycle=(pos.x-376)/(stride*2.0)
	var rise=5.5*(1-cos(cycle*2*TAU))
	var hip=pos+Vector2(0,-121+rise)
	draw_set_transform(pos,0,Vector2(1,.16))
	_dot(Vector2.ZERO,129,Color("24354065"))
	draw_set_transform(hip)
	var arm=sin(cycle*TAU+PI/2)
	_line(Vector2(8,-85),Vector2(16-58*arm,-12),LINE,32)
	_leg(0,cycle,hip,pos)
	_leg(1,cycle,hip,pos)
	var shirt=SUN if gender=="f" else BLUE
	draw_set_transform(hip,.047)
	_rect(-54,-123,107,142,31,shirt,LINE,5)
	_poly([0,-100,31,-103,24,18,13,17],PAPER)
	_line(Vector2(-31,-112),Vector2(-33,14),GREEN,20)
	_rect(-103,-108,64,133,25,GREEN,INK,5)
	_rect(-106,-34,55,42,10,MINT,INK,4)
	_dot(Vector2(-76,-15),7,SUN)
	var hand=Vector2(-19+57*arm,-2-abs(arm)*9)
	_line(Vector2(-27,-85),hand,LINE,38)
	_line(Vector2(-27,-85),hand,shirt,29)
	_dot(hand,15,SKIN,LINE,3)
	draw_set_transform(hip+Vector2(6,-166),-.045+.022*arm)
	_dot(Vector2(-5,-15),86,HAIR,INK,4)
	if gender=="f":
		_rect(-94,-23,120,82,35,HAIR,INK,4)
	_line(Vector2(-57,-82),Vector2(-96,-48),HAIR,15)
	_dot(Vector2(14,-2),71,SKIN,LINE,4)
	_poly([-77,-43,-43,-81,3,-91,62,-68,85,-23,56,-29,46,-52,32,-24,11,-52,-12,0,-29,17,-38,47,-76,20],HAIR)
	_dot(Vector2(-30,12),16,SKIN,LINE,3)
	_dot(Vector2(53,-2),8,INK)
	_dot(Vector2(56,-5),2.5,BRIGHT)
	_arc(Vector2(65,21),9,.1,2.7,LINE,3)
	_line(Vector2(34,19),Vector2(44,18),Color("f69e7f"),7)
	if gender=="f": _line(Vector2(-41,-52),Vector2(-18,-39),SUN,8)
	_line(Vector2(-32,-71),Vector2(-16,-77),Color("a47251"),5)

func _leg(which,cycle,hip,pos):
	var t=fposmod(cycle+.5*which,1)
	var grounded=t<.5
	var p=clampf((t-.5)*2,0,1)
	var x=50-t*200 if grounded else -50+100*smoothstep(0,1,p)
	var y=-14 if grounded else -14-42*sin(p*PI)
	var ankle=pos+Vector2(x,y)-hip
	var midpoint=ankle*.5
	var forward=Vector2(ankle.y,-ankle.x).normalized()
	var knee=midpoint+forward*sqrt(maxf(0.0,62.5*62.5-midpoint.length_squared()))
	var c=INK if which==0 else Color("436177")
	draw_set_transform(hip)
	_line(Vector2.ZERO,knee,c,34)
	_line(knee,ankle,c,30)
	draw_set_transform(hip+ankle,.20*sin(p*TAU) if not grounded else 0.0)
	_rect(-19,-15,58,28,13,PAPER,LINE,3)
	_line(Vector2(-13,7),Vector2(30,7),CORAL,4)
