extends RefCounted
## 每张原稿只加载一次。所有切片都是运行时纹理区域，不复制或覆盖画稿。
const SHEETS = {
	"cafe":["outings",0], "party":["outings",1], "mall":["outings",2], "movie":["outings",3],
	"sunset":["places",0], "table":["places",1], "library":["places",2], "rain":["places",3]
}
var cache = {}

func raw(key: String) -> Texture2D:
	if not cache.has(key):
		cache[key] = load("res://art/" + key + ".png")
	return cache[key]

func region(sheet: String, x: int, y: int, w: int, h: int) -> AtlasTexture:
	var tag = "%s:%d:%d:%d:%d" % [sheet,x,y,w,h]
	if not cache.has(tag):
		var t = AtlasTexture.new()
		t.atlas = raw(sheet)
		t.region = Rect2(x,y,w,h)
		t.filter_clip = true
		cache[tag] = t
	return cache[tag]

func scene(key: String) -> Texture2D:
	if not SHEETS.has(key): return raw("backdrops/"+key)
	var part = SHEETS[key]
	var source = "backdrops/"+part[0]
	var w = int(raw(source).get_width()/2)
	var h = int(raw(source).get_height()/2)
	return region(source,(part[1]%2)*w+5,int(part[1]/2)*h+5,w-10,h-10)

func actor(gender: String, who: int, face: bool = false) -> Texture2D:
	var cuts = [0,447,917,1341,1774] if gender=="f" else [0,449,886,1322,1774]
	var idx = who+1
	return region("cast/cast_"+gender,cuts[idx]+2,0,cuts[idx+1]-cuts[idx]-4,380 if face else 854)

func expression(s: Dictionary, v: Dictionary) -> Texture2D:
	# 情境优先于数值。借钱时的室友、翻账本的主角各有专用姿态。
	var who: int = v.who
	var id: String = v.id.get_slice(".",0)
	var woman = s.gender=="f"
	var quiet = false
	if who>=0:
		quiet = (v.kind=="fund" or id in ["notes","borrow","sample","laundry_help","poster","rain","spare","delivery","aid1"]
			or s.ties[who]<45 and id not in ["birthday","sing"])
	else:
		var book = id in ["week3","week4","paper","sort","midpoint","review","family","small","notebook","materials"]
		var laugh = s.mood>=90 and id in ["games","track","credits","alarm","record","reflection","quiet","reunion","courier","racket","sunday","theater"]
		quiet = (s.mood<40 and not book) or (id in ["hungry","keycard","earbuds","wifi"] and s.balance<1800)
		if not quiet and (book or laugh):
			var cuts=[0,445,875,1323,1774]
			var i=(0 if woman else 2)+int(laugh)
			var y=102 if woman else 67
			return region("cast/leads",cuts[i]+3,y,cuts[i+1]-cuts[i]-6,808-y)
	if quiet:
		var cuts=[0,406,904,1350,1774] if woman else [0,448,901,1325,1774]
		var i=who+1
		return region("cast/quiet_"+s.gender,cuts[i]+3,0,cuts[i+1]-cuts[i]-6,866 if woman else 851)
	return actor(s.gender,who)

func mood(gender: String, index: int) -> Texture2D:
	var x = [1,409,810,1216,1625,2021]
	return region("cast/moods",x[index],2 if gender=="f" else 384,x[index+1]-x[index]-2,374)

func item(sheet: String, idx: int) -> Texture2D:
	# 新图集从 16 开始编号，保留原来的图集和菜单顺序。
	if idx>=16 and sheet=="breakfast":
		return region("items/breakfast_extra",(idx-16)%3*512+2,int((idx-16)/3)*512+2,508,508)
	if idx>=16 and sheet=="foods":
		idx-=16
		sheet="tea"
	var xs = [0,313,627,941,1254]
	var ys = xs
	if sheet == "goods":
		xs = [0,403,847,1254]
		ys = [0,400,805,1245]
	elif sheet=="tea":
		ys = [0,312,622,932,1254]
	elif sheet == "foods":
		xs = [0,319,624,935,1254]
		ys = [0,315,614,914,1254]
	elif sheet=="breakfast" and idx in [4,5,6,7]:
		xs = [0,311,630,907,1254]
	elif sheet=="breakfast" and idx >= 12:
		xs = [0,249,627,938,1254]
	var col = idx%(xs.size()-1)
	var row = int(idx/(xs.size()-1))
	return region("items/"+sheet,xs[col]+2,ys[row]+2,xs[col+1]-xs[col]-4,ys[row+1]-ys[row]-4)
