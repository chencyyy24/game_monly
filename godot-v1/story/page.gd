extends RefCounted
## 剧情只描述选项。通过引擎确认付款后才产生副作用，兼容存档与读档。
const Data = preload("res://core/catalog.gd")

# 说话人 -2 为旁白，-1 为主角，0 至 2 为宋禾、周予、陈小北。
func page(bg: String, time: String, who: int, title: String, body: String, options: Array = [], kind: String = "read", extra: Dictionary = {}) -> Dictionary:
	var v = {"bg":bg,"time":time,"who":who,"title":title,"text":body,"options":options,"kind":kind}
	v.merge(extra, true)
	if not options.is_empty() and kind == "read":
		v.kind = "choice"
	return v

# 这里用元方便编写台词，进入引擎时统一换算为整角。
func opt(id: String, label: String, yuan: float = 0, reply: String = "", mood: int = 0,
		ties: Dictionary = {}, follow: Array = [], extra: Dictionary = {}) -> Dictionary:
	var o = {"id":id, "label":label, "amount":roundi(yuan*10.0), "reply":reply,
		"mood":mood, "ties":ties, "follow":follow, "category":"社交娱乐"}
	o.merge(extra, true)
	return o

func bill(bg: String, time: String, title: String, body: String, yuan: int, category: String, label: String = "支付") -> Dictionary:
	return page(bg,time,-2,title,body,[opt("pay",label,yuan,"",0,{},[],{"category":category,"ledger":title,"must":true})],"bill")
