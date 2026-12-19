extends Control
## 标题贴纸、手绘线框按钮与手帐装饰，均在本地画布绘制。
var symbol = ""
var ink = Color("274650")
var width = 3.1
var accent = Color("ffc058")
const PAPER = Color("fffbee")

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE

func path(points: Array, col: Color = ink, thick: float = width):
	var data = PackedVector2Array()
	for i in range(0,points.size(),2):
		data.append(Vector2(points[i],points[i+1]))
	draw_polyline(data,col,thick,true)
	draw_circle(data[0],thick/2,col,true,-1,true)
	draw_circle(data[-1],thick/2,col,true,-1,true)

func polygon(points: Array, col: Color = ink):
	var data = PackedVector2Array()
	for i in range(0,points.size(),2):
		data.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(data,col)

func circle(x,y,r,col: Color = ink, fill: bool = false, thick: float = width):
	draw_circle(Vector2(x,y),r,col,fill,-1.0 if fill else thick,true)

func arc(x,y,r,a,b,col: Color = ink, thick: float = width):
	draw_arc(Vector2(x,y),r,a*PI/180,b*PI/180,32,col,thick,true)

func border(x,y,w,h,r,col: Color=ink, fill: bool=false, thick: float=width):
	var pen = StyleBoxFlat.new()
	pen.bg_color = col if fill else Color.TRANSPARENT
	pen.set_corner_radius_all(roundi(r))
	pen.set_border_width_all(0 if fill else roundi(thick))
	pen.border_color = col
	pen.anti_aliasing = true
	draw_style_box(pen,Rect2(x,y,w,h))

func star(x,y,r,col: Color):
	var pts = PackedVector2Array()
	for j in range(10):
		pts.append(Vector2(x,y)+Vector2.from_angle(j*PI/5-PI/2)*r*(1 if j%2==0 else .53))
	draw_colored_polygon(pts,col)

func _draw():
	draw_set_transform(Vector2.ZERO,0.0,size/48.0)
	match symbol:
		"play": polygon([13,6,41,24,13,42],ink)
		"pause":
			border(11,7,9,34,3,ink,true)
			border(28,7,9,34,3,ink,true)
		"arrow": path([17,11,31,24,17,37])
		"back": path([31,11,17,24,31,37])
		"next":
			path([7,24,40,24])
			path([26,10,40,24,26,38])
		"down": polygon([6,15,42,15,24,34],ink)
		"fast":
			polygon([4,9,23,24,4,39])
			polygon([23,9,42,24,23,39])
		"menu":
			for j in [12,24,36]: path([7,j,41,j])
		"history":
			arc(24,24,17,-149,165)
			path([6,8,8,18,18,16])
			path([24,14,24,25,31,29])
		"clock":
			circle(24,24,17)
			path([24,14,24,25,31,29])
		"check": path([7,24,19,36,41,11],ink,4.2)
		"cross":
			path([12,12,36,36])
			path([12,36,36,12])
		"minus": path([8,24,40,24])
		"plus":
			path([8,24,40,24])
			path([24,8,24,40])
		"pen":
			path([8,39,11,28,32,7,41,16,19,37,8,39])
			path([27,13,35,21])
			path([10,29,19,37])
			path([25,40,42,40])
		"settings":
			var pts = PackedVector2Array()
			for j in range(32):
				var r = 19.5 if j%4 in [0,1] else 15.2
				pts.append(Vector2(24,24)+Vector2.from_angle(j*PI/16+PI/32)*r)
			pts.append(pts[0])
			draw_polyline(pts,ink,width,true)
			circle(24,24,6.4)
		"mail":
			border(4,10,40,29,6)
			path([7,14,24,27,41,14])
			path([6,35,17,24])
			path([41,35,31,24])
		"info":
			circle(24,24,18)
			circle(24,15,2.25,ink,true)
			path([20,22,24,22,24,34])
			path([19,34,29,34])
		"exit":
			arc(24,25,16.8,-60,240)
			path([24,4,24,23],ink,3.6)
		"medal":
			path([9,5,18,5,24,14,30,5,39,5,32,19])
			path([9,5,16,19])
			circle(24,29,13)
			star(24,29,8,ink)
		"star": star(24,24,20,ink)
		"lock":
			arc(24,18,10,180,360)
			path([14,18,14,22])
			path([34,18,34,22])
			border(8,20,32,22,6)
			path([24,29,24,34])
		"home":
			path([4,22,24,5,44,22])
			path([10,18,10,40,20,40,20,28,28,28,28,40,38,40,38,18])
		"book":
			border(8,5,32,38,5)
			path([16,8,16,40])
			path([22,16,33,16])
			path([22,23,29,23])
			for j in [13,24,35]: path([5,j,11,j])
		"pin":
			arc(24,19,14,150,390)
			path([12,26,24,43,36,26])
			circle(24,19,5)
		"calendar":
			border(5,8,38,34,6)
			path([7,19,41,19])
			for j in [15,33]: path([j,5,j,13])
			for j in [14,24,34]: circle(j,29,2.1,ink,true)
		"group":
			circle(17,16,7.2)
			arc(17,39,12,180,360)
			arc(30,16,6.5,-91,91)
			arc(31,38,11,-90,0)
		"bag":
			path([7,15,41,15,43,41,5,41,7,15])
			arc(24,15,9,180,360)
			path([15,15,15,20])
			path([33,15,33,20])
			star(24,29,7,ink)
		"wallet":
			border(4,12,39,30,6)
			path([8,14,35,5,37,13])
			border(26,21,18,13,5)
			circle(33,27.6,1.7,ink,true)
		"heart":
			var pts = PackedVector2Array()
			for j in range(64):
				var a = j*TAU/64.0
				pts.append(Vector2(24+19*pow(sin(a),3),22-1.2*(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))))
			draw_colored_polygon(pts,ink)
		"cup":
			path([9,14,14,42,34,42,39,14])
			path([6,14,42,14])
			path([24,14,28,5,37,5])
			for j in range(3): circle(18+6*j,32+3*(j%2),2.1,ink,true)
		"glint": polygon([24,0,29,18,45,24,29,30,24,48,19,30,3,24,19,18])
		"rays":
			path([6,11,16,24],ink,5)
			path([28,4,28,19],ink,5)
			path([43,21,37,31],ink,5)
		"yen":
			circle(24,24,23,PAPER,true)
			circle(24,25,20,Color("d48932"),true)
			circle(24,23,19,Color("ffcd54"),true)
			circle(24,23,15,Color("efa02c"),false,1.5)
			arc(24,23,17,201,269,Color("fff6ba"),2.7)
			path([16,14,24,23,32,14],Color("a55a2c"),3.2)
			path([24,23,24,33],Color("a55a2c"),3.2)
			for j in [23,28]: path([16,j,32,j],Color("a55a2c"),2.2)
		"ticket":
			polygon([4,1,44,1,44,46,37,41,30,46,24,41,18,46,11,41,4,46],PAPER)
			for j in [9,15,21,34]:
				path([10,j,37 if j!=21 else 26,j],Color("dfae71"),1.4)
			path([26,29,38,29],Color("e77554"),2.7)
		"leaf":
			var pts = PackedVector2Array([Vector2(24,41)])
			for j in range(26):
				var a = deg_to_rad(-150+4.8*j)
				var r = 35.0+sin(j*3.1)*1.1-(7 if j==13 else 0)
				pts.append(Vector2(24,41)+Vector2.from_angle(a)*r)
			draw_colored_polygon(pts,ink)
			for j in range(6):
				var a = deg_to_rad(-143+21.1*j)
				draw_line(Vector2(24,40),Vector2(24,40)+Vector2.from_angle(a)*30,Color("d081295f"),.82,true)
			path([24,38,26,47],ink,1.8)
		"underline":
			polygon([0,33,7,20,18,13,31,11,47,17,46,22,34,18,19,21,7,30],ink)
			polygon([11,34,25,24,40,24,45,29,31,29],ink)
