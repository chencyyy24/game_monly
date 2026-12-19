extends RefCounted
## 月度版数据表。所有内部金额统一使用整角，只有展示时转换成元。
const BUDGETS = [1200, 1500, 2000, 3000]
const DAYS = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
const MOODS = ["心态崩了", "闷闷不乐", "平平淡淡", "心情不错", "超级开心"]
const HERO = {"f":"林夏", "m":"陆川"}
const MATES = ["宋禾", "周予", "陈小北"]
const MATE_INFO = [
	"寝室里的气氛组。游戏输了也能复盘出三件好笑的事，最怕大家客气。",
	"课代表，账单收藏家。书里夹着每个月的收据，还会给它们编页码。",
	"耳机里藏着一百首歌。喜欢画小画，正在收集校园里的二十八种声音。"
]
const BUDGET_HELP = ["先把三餐和账单安排好", "偶尔也给自己加个菜", "给朋友和爱好留点余地", "想试的事，可以多试几件"]
const LANDMARK = {
	"dorm":"南园 307", "night":"南园 307", "canteen":"梧桐食堂", "class":"教学楼",
	"avenue":"梧桐大道", "cafe":"街角网咖", "party":"星光 KTV", "mall":"南门商街",
	"movie":"晚风影城", "sunset":"湖畔步道", "table":"校外小馆", "library":"图书馆", "rain":"教学楼连廊"
}
# 名称、单价（角）、单份是否够饱、插画序号。
const BREAKFAST = [
	["热干面",50,true,0], ["肉包子",30,false,1], ["白菜包子",25,false,16],
	["番茄鸡蛋面",60,true,2], ["油条",20,false,3], ["小笼包",80,true,4],
	["蒸饺",80,true,5], ["茶叶蛋",20,false,6], ["馄饨",80,true,7],
	["煎饼果子",60,true,8], ["手抓饼",60,true,17], ["鸡蛋灌饼",60,true,18],
	["玉米",40,true,9], ["红薯",40,true,10], ["豆浆",20,false,11],
	["优酸乳",20,false,12], ["肠粉",60,true,13], ["小米粥",30,false,14],
	["南瓜粥",30,false,19], ["黑米粥",30,false,20], ["八宝粥",30,false,21]
]
# 午晚餐最后一项为逐餐心情变化。只有实际吃到的那一餐才生效。
const MEALS = [
	["蛋炒饭",100,"粒粒分明，葱花管够", -1],
	["鲜肉馄饨",120,"薄皮鲜汤，紫菜虾米", 0],
	["螺蛳粉",130,"酸笋和辣油分开装", 0],
	["白菜猪肉水饺",130,"手工现包，一勺香醋", 0],
	["牛肉面",140,"清炖牛肉，萝卜入味", 0],
	["鸡排饭",150,"酥脆鸡排，配当季蔬菜", 1],
	["石锅拌饭",150,"煎蛋下藏着一圈锅巴", 1],
	["黄焖鸡米饭",160,"土豆软糯，汤汁拌饭", 1],
	["麻辣烫",180,"普通荤素搭配，微辣", 1],
	["鸡公煲",200,"单人小份，另配米饭", 1]
]
const TEA = [
	["蜜雪冰城","珍珠奶茶","中杯",60], ["甜啦啦","清风茉白鲜奶茶","单一杯型",80],
	["益禾堂","烤奶牛乳茶","经典升级款 · 中杯",90], ["古茗","古茗奶茶","中杯 500 mL",100],
	["书亦烧仙草","书亦烧仙草","经典款 · 中杯",100], ["沪上阿姨","血糯米奶茶","中杯",120],
	["1点点","四季奶青","中杯 480 mL",120], ["CoCo都可","奶茶三兄弟","中杯",120],
	["快乐番薯","招牌薯圆奶茶","中杯 M",120], ["茶百道","豆乳玉麒麟","中杯",140],
	["茶话弄","桂花引","标准杯",150], ["悸动烧仙草","悸动烧仙草","热 · 中杯",150],
	["霸王茶姬","伯牙绝弦","中杯 500 mL",160], ["奈雪的茶","金色山脉珍珠奶茶","中杯 500 mL",160],
	["茉莉奶白","茉莉奶白","中杯",160], ["爷爷不泡茶","空山栀子","中杯",160],
	["茶颜悦色","幽兰拿铁","大杯 500 mL",180], ["喜茶","烤黑糖波波牛乳茶","500 mL",190],
	["乐乐茶","黑糖波霸脏脏茶","熟成普洱 · 标准杯",200], ["KOI Thé","黄金珍奶","中杯 480 mL",200],
	["阿嬷手作","打·米麻薯","奶茶底 · 常规杯",290]
]
# 稳定编号、商品名、系列、类别、价格（角）、商品文案。非奶茶全为每局每款一件。
const GOODS = [
	["gold","银杏烤奶","秋天来信","联动奶茶",180,"琥珀色的黑糖珍珠，配一张可以当书签的叶子杯套。"],
	["jade","云朵抹茶","秋天来信","联动奶茶",230,"细细的抹茶粉落在奶盖上，像早八操场的雾。"],
	["peach","桃气月兔","月台小店","联动奶茶",290,"桃子冻藏在杯底。喝到最后，小兔子才露出耳朵。"],
	["moon","月夜巡游","星轨邮局","游戏皮肤",680,"夜班邮差的深蓝斗篷。转身的时候，会落下一颗星星。"],
	["post","日落快递","星轨邮局","游戏皮肤",1280,"晚霞色的信使外观，披风上别着一张未寄出的明信片。"],
	["leaf","银杏小猫","秋天来信","徽章",150,"黄铜珐琅胸针，藏在叶子里的那双耳朵动了一下。"],
	["pin","蓝月站台","月台小店","徽章",220,"一枚小小的月台票，目的地是一场清醒的梦。"],
	["bird","耳机麻雀","课间十分钟","毛绒挂件",590,"挂在帆布包上，走到哪儿都有一只鸟陪你听歌。"],
	["cat","自习室长","课间十分钟","收藏手办",1190,"这只猫已经把同一本书读了三个学期。"]
]
const STAMPS = [
	["三次婉拒","在同一局的三次奶茶邀约中都选择不喝。"],
	["拒绝旷课","早餐没吃饱，饿着肚子坚持上完课。"],
	["早餐大胃王","同一周内两次早餐都吃太多。"],
	["奶茶收集者","一局内收齐同系列两款不同联动奶茶。"],
	["游戏皮肤收集者","一局内收齐同系列两款不同游戏皮肤。"],
	["周边收藏家","一局内购买三款不同的徽章、挂件或手办。"]
]
const CATEGORIES = ["三餐","通讯","宿舍","班级与学习","奶茶","社交娱乐","日用品","联动收藏","交通","其他"]
const WEEK_HEADINGS = ["第一周  ·  口袋满满","第二周  ·  朋友的份","第三周  ·  计划之外","第四周  ·  最后一页"]
const PARENT_CHAT = [
	["我","爸，妈，我这个月的生活费差一点。"],
	["爸","这么快就没了？要多少？"],
	["我","你看着发吧"],
	["爸","这段时间生意不好做，赚不到什么钱，你妈前两天还说有点不舒服，想去检查一下。发500够不够？"],
	["我","够了"],
	["妈","在学校省着点花，我们不比别人的家庭，咱们家压力大，平常不要大手大脚花"],
	["我","知道了"]
]
const SECOND_CHAT = [
	["我","那个……爸，妈，上回的五百里有一部分用来订这周的饭了。"],
	["爸","是又差了一点吗？先把饭吃好，我再给你转五百。"],
	["妈","刚才跟你爸算了半天，也没想明白你们食堂一顿饭得花多少。"],
	["我","我把这个月的小票都留着了。月底咱们坐下来一起算，好不好？"],
	["妈","好。别又为了省钱只吃一个包子。"]
]
const REPEAT_CHAT = [
	["我","妈，能先帮我把眼前这笔垫一下吗？"],
	["妈","这次还是五百。你爸把家里的账本也拿出来了。"],
	["爸","咱们一块儿找找，哪些钱是固定要花的，哪些是临时多出来的。"],
	["我","知道啦。我把今天的也记上。"]
]

static func money(jiao: int, sign: bool = false) -> String:
	var n = absi(jiao)
	var digits = str(int(n / 10))
	if n % 10:
		digits += "." + str(n % 10)
	return ("−" if jiao < 0 else ("+" if sign and jiao > 0 else "")) + "¥" + digits

static func level(value: int) -> int:
	if value >= 90: return 4
	if value >= 70: return 3
	if value >= 40: return 2
	if value >= 20: return 1
	return 0

static func weekday(day: int) -> String:
	return DAYS[(day - 1) % 7]

static func week(day: int) -> int:
	return int((day - 1) / 7) + 1

static func character(who: int, gender: String) -> String:
	if who == -1: return HERO[gender]
	if who >= 0 and who < 3: return MATES[who]
	return "校园记事"

static func breakfast_quote(day: int, portions: Dictionary) -> Dictionary:
	var n = 0
	var full = 0
	var cost = 0
	var names = PackedStringArray()
	for k in portions:
		if typeof(k) != TYPE_INT or k < 0 or k >= BREAKFAST.size(): return {}
		if typeof(portions[k]) != TYPE_INT or portions[k] < 0: return {}
		var qty: int = portions[k]
		if qty == 0: continue
		n += qty
		if n > 5: return {}
		var item = BREAKFAST[k]
		if item[2]: full += qty
		cost += item[1] * qty
		names.append(item[0] + ((" × " + str(qty)) if qty > 1 else ""))
	if n == 0: return {}
	var kind = "正常"
	if full == 0 and n == 1: kind = "吃不饱"
	if full >= 3 or n >= 4: kind = "吃太多"
	var retry = (day - 1) % 7 == 1
	var days = (6 if retry else 7) if kind == "正常" else 1
	var tail = 300 if retry and days == 1 else 0
	return {"kind":kind, "count":n, "price":cost, "days":days, "tail":tail, "amount":cost*days+tail,
		"summary":"、".join(names), "items":portions.duplicate()}

static func can_buy(s: Dictionary, index: int) -> bool:
	if index < 0 or index >= GOODS.size(): return false
	var item = GOODS[index]
	for bought in s.purchases:
		if bought.id == item[0] and (item[3] != "联动奶茶" or bought.day == s.day): return false
	return true
