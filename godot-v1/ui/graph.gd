extends Control
## 每个点是当天最后一次结算后的心情。区间固定 0 至 100。
var data=[]
const FONT=preload("res://type/LXGWWenKai-Medium.ttf")
const SOFT=Color("bcd2be")
const INK=Color("567774")
const TEAL=Color("197b73")

func _draw():
	if data.is_empty(): return
	var w=size.x-73
	var h=size.y-58
	for j in range(3):
		var y=12+h*j/2.0
		draw_dashed_line(Vector2(49,y),Vector2(49+w,y),SOFT,1.9,8,true,true)
		draw_string(FONT,Vector2(0,y+7),str(100-50*j),HORIZONTAL_ALIGNMENT_RIGHT,40,20,INK)
	for day in [1,7,14,21,28]:
		var x=49+w*(day-1)/27.0
		draw_string(FONT,Vector2(x-19,h+46),str(day),HORIZONTAL_ALIGNMENT_CENTER,38,20,INK)
	var points=PackedVector2Array()
	for i in range(data.size()):
		var pt=Vector2(49+w*i/27.0,12+h*(1-data[i]/100.0))
		points.append(pt)
		if i>0:
			var a=points[i-1]
			if data[i]+data[i-1]>0:
				var shape=PackedVector2Array([a,pt,Vector2(pt.x,h+12.6),Vector2(a.x,h+12.6)])
				draw_colored_polygon(shape,Color("5ebda029"))
	if points.size()>1: draw_polyline(points,TEAL,3.4,true)
	for i in range(points.size()):
		var major=i==0 or (i+1)%7==0
		draw_circle(points[i],6 if major else 3,Color("e8764d") if major else TEAL,true,-1,true)
