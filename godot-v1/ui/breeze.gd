extends Control
## 风里有两层银杏叶，前景叶片随气流翻面，日光随风轻轻变亮。
const Ink = preload("res://ui/ink.gd")
var leaves = []
var elapsed = 0.0
var gentle = false
var density = 1.0
var gust = 0.0

func start(calm: bool, amount: float = 1.0):
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1920,1080)
	gentle=calm
	density=amount
	var rng = RandomNumberGenerator.new()
	rng.seed=30728
	for i in range(int(19*amount)):
		var leaf=Ink.new()
		leaf.symbol="leaf"
		leaf.ink=[Color("ffbf34"),Color("ffdc60"),Color("ffd470"),Color("d8cf59")][i%4]
		var w=rng.randf_range(15,58)
		add_child(leaf)
		leaf.size=Vector2(w,w*.9)
		leaf.pivot_offset=leaf.size/2
		leaf.modulate.a=clampf(.36+w/114,0,1)
		leaves.append([leaf,rng.randf_range(-110,2000),rng.randf_range(-90,1120),rng.randf_range(0,TAU),w])
	_process(0)
	set_process(not calm)

func _process(dt):
	elapsed+=dt
	for p in leaves:
		var leaf=p[0]
		var z=p[4]/45.0
		var phase = elapsed*(.76+.35*z)+p[3]
		var y=fposmod(p[2]+elapsed*(35+33*z)+sin(phase)*14,1250)-100
		var x=fposmod(p[1]+sin(phase*.84)*96+(1.12+z)*elapsed*(26+gust),2140)-110
		leaf.position=Vector2(x,y)
		# 封面人物面部区域保留干净轮廓。
		if density == 1.0:
			var d=minf(leaf.position.distance_to(Vector2(1170,222)),leaf.position.distance_to(Vector2(1530,416)))
			leaf.modulate.a=clampf(.36+p[4]/114,0,1)*smoothstep(147.0,240.0,d)
		leaf.rotation=phase+sin(phase*1.4)*.43
		leaf.scale.x=.23+.77*absf(sin(phase*.94))
	queue_redraw()

func _draw():
	var q=.5+.5*sin(elapsed*.7)
	for j in range(5):
		var at=378*j+sin(elapsed*.53+j)*31
		var pts=PackedVector2Array([Vector2(at,0),Vector2(at+100+32*j,0),Vector2(at-290,1080),Vector2(at-520,1080)])
		draw_colored_polygon(pts,Color(1,.94,.66,(.016+q*.025)*density))
	for j in range(int(48*density)):
		var x=fposmod(j*173.7+sin(j+elapsed*.8)*21+elapsed*9,1920)
		var y=fposmod(j*947.4-elapsed*(10+j%9),1080)
		var a=sin(elapsed*1.2+j)*.4+.44
		draw_circle(Vector2(x,y),1+j%4,Color(1,.99,.81,a),true,-1,true)
