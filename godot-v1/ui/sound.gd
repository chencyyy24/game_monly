extends Node
## 4 个音量选项都只影响本游戏。两条常驻音轨在换景时淡入淡出。
var config: Dictionary
var channels = {"music":"", "ambience":""}
var tracks = []
var clips = {}
var quiet = false
var closing = false

func setup(settings: Dictionary):
	config = settings

func _clip(key: String, loop: bool):
	if not clips.has(key):
		var stream = load("res://audio/"+key+".ogg")
		if stream:
			stream.loop = loop
			clips[key] = stream
	return clips.get(key)

func _track(key: String, kind: String, base: float):
	if closing: return
	var p = AudioStreamPlayer.new()
	p.stream = _clip(key,kind != "effects")
	if not p.stream:
		p.free()
		return
	p.name = "Audio_"+key
	add_child(p)
	var state = {"player":p,"name":key,"kind":kind,"base":base,"fade":1.0 if kind=="effects" else 0.0,"out":false}
	tracks.append(state)
	p.volume_db = -80.0
	p.play()
	_level(state)

func _level(track: Dictionary):
	var strength = config.master * config[track.kind] / 10000.0
	var power = strength * track.base * track.fade
	if quiet and track.kind == "music": power *= .5
	track.player.volume_db = linear_to_db(maxf(.00001,power))

func _process(delta):
	for i in range(tracks.size()-1,-1,-1):
		var tr = tracks[i]
		if tr.out: tr.fade = maxf(0,tr.fade-delta*1.12)
		elif tr.fade<1: tr.fade = minf(1,tr.fade+delta*.88)
		if tr.fade<=0 and tr.out or not tr.player.playing:
			tr.player.queue_free()
			tracks.remove_at(i)
		else:
			_level(tr)

func swap(kind: String, key: String):
	if channels[kind]==key: return
	channels[kind] = key
	for tr in tracks:
		if tr.kind==kind: tr.out=true
	_track(key,kind,.7 if kind=="music" else .34)

func scene(bg: String, chapter: int = 1):
	var music = "campus"
	if bg=="cover": music = "morning"
	elif chapter==4 or bg=="ending": music = "evening"
	elif chapter==2: music = "morning"
	swap("music",music)
	var ambient = "inside"
	match bg:
		"cover","avenue","dorm": ambient="outdoors"
		"night","sunset","ending": ambient="crickets"
		"rain": ambient="rain"
		"canteen","cafe","table","mall","party": ambient="crowd"
	swap("ambience",ambient)

func fx(key: String, strength: float = 1):
	if config.effects>0 and config.master>0:
		_track(key,"effects",strength*(.36 if key=="alarm" else .72))

func shutdown():
	if closing: return
	closing=true
	set_process(false)
	for tr in tracks:
		tr.player.stop()
		tr.player.stream=null
		tr.player.queue_free()
	tracks.clear()
	clips.clear()
	# 音频线程按真实时间混音。重帧或截屏可能让场景计时器在下一帧就走完。
	# 用单调时钟留出几个混音周期，每帧让出主线程继续处理退出事件。
	var deadline=Time.get_ticks_msec()+160
	while Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
