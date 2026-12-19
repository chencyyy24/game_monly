extends RefCounted
## 本地三槽存档。写入临时文件并校验成功后再替换，保留上一份有效备份。
const Run = preload("res://core/run.gd")
const DEFAULTS = {"master":78,"music":58,"ambience":42,"effects":68,"speed":1,"size":0,"full":false,"gentle":false}
var root: String
var settings: Dictionary
var slots: Array = []
var recovered = []
var pending = {}
var error_text = ""

func _init(where: String = "user://records") -> void:
	root = ProjectSettings.globalize_path(where)
	DirAccess.make_dir_recursive_absolute(root)
	settings = DEFAULTS.duplicate()
	var disk = _read("settings")
	for k in settings:
		if disk.has(k) and typeof(disk[k]) == typeof(settings[k]): settings[k] = disk[k]
	for k in ["master","music","ambience","effects"]:
		settings[k] = clampi(settings[k],0,100)
	settings.speed = clampi(settings.speed,0,3)
	settings.size = clampi(settings.size,0,2)
	for i in range(3):
		var slot = _read("slot%d" % i)
		if slot.is_empty(): slot = empty_slot()
		slots.append(slot)

func empty_slot() -> Dictionary:
	return {"run":{}, "history":[], "awards":[], "read":{}, "frugal_ever":false,
		"tuition_triggered":false, "updated":"", "id":0, "last_closed":-1}

func _hash(bytes: PackedByteArray) -> PackedByteArray:
	var digest = HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	return digest.finish()

func _decode(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file = FileAccess.open(path,FileAccess.READ)
	if file == null or file.get_length() <= 32: return {}
	var sum = file.get_buffer(32)
	var bytes = file.get_buffer(file.get_length()-32)
	file.close()
	if sum != _hash(bytes): return {}
	var v = bytes_to_var(bytes)
	return v if v is Dictionary else {}

func _usable(key: String, data: Dictionary) -> bool:
	if data.is_empty(): return false
	if not key.begins_with("slot"): return true
	var model = empty_slot()
	for field in model:
		if typeof(data.get(field)) != typeof(model[field]): return false
	return data.run.is_empty() or Run.valid(data.run)

func _read(key: String) -> Dictionary:
	var file = root.path_join(key+".sav")
	var exists = false
	var salvaged = {}
	# 替换主档的两次重命名之间若断电，.new 是最新且已完整校验的那一份。
	for candidate in [file,file+".new",file+".bak"]:
		if not FileAccess.file_exists(candidate): continue
		exists = true
		var data = _decode(candidate)
		if _usable(key,data):
			if candidate!=file: recovered.append(key)
			return data
		if key.begins_with("slot") and salvaged.is_empty() and data.get("run") is Dictionary:
			data.run = {}
			if _usable(key,data): salvaged = data
	if exists:
		error_text = "文件校验失败，请检查本地存档。" if salvaged.is_empty() else "有一份进度无法读取，历史账单仍保留。"
	return salvaged

func _write(key: String, v: Dictionary) -> bool:
	var path = root.path_join(key+".sav")
	var temp = path+".new"
	# 上次写入在最后一步中断时，先保护唯一能用的临时档。
	if FileAccess.file_exists(temp) and _usable(key,_decode(temp)) and not _usable(key,_decode(path)):
		if FileAccess.file_exists(path) and DirAccess.rename_absolute(path,path+".invalid-"+str(Time.get_ticks_usec()))!=OK:
			return _warn()
		if DirAccess.rename_absolute(temp,path)!=OK: return _warn()
	var file = FileAccess.open(temp,FileAccess.WRITE)
	if not file: return _warn()
	var bytes = var_to_bytes(v)
	file.store_buffer(_hash(bytes))
	file.store_buffer(bytes)
	file.flush()
	var err = file.get_error()
	file.close()
	if err != OK or not _usable(key,_decode(temp)): return _warn()
	if FileAccess.file_exists(path):
		var backup = path+".bak"
		if not _usable(key,_decode(path)):
			backup = path+".invalid-"+str(Time.get_ticks_usec())
		if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK: return _warn()
		if DirAccess.rename_absolute(path,backup)!=OK: return _warn()
	if DirAccess.rename_absolute(temp,path)!=OK:
		if FileAccess.file_exists(path+".bak"):
			DirAccess.copy_absolute(path+".bak",path)
		return _warn()
	error_text = ""
	return true

func _warn() -> bool:
	error_text = "未能写入存档。请检查磁盘空间和文件权限。"
	return false

func commit(index: int, game, fresh: bool = false) -> bool:
	if index < 0 or index > 2 or not Run.valid(game.s): return _warn()
	var slot = slots[index]
	if fresh:
		slot.id += 1
		game.s.seen.merge(slot.read,true)
	slot.run = game.s
	slot.read = game.s.seen.duplicate()
	if game.s.closed and slot.last_closed != slot.id:
		var record = game.report()
		slot.history.push_front(record)
		slot.last_closed = slot.id
		slot.frugal_ever = slot.frugal_ever or record.frugal
		for badge in record.stamps:
			if not slot.awards.has(badge): slot.awards.append(badge)
	return _flush_slot(index)

func _flush_slot(index: int) -> bool:
	var slot = slots[index]
	var previous = slot.updated
	slot.updated = Time.get_datetime_string_from_system(false,true)
	if not _write("slot%d" % index,slot):
		slot.updated = previous
		pending[index] = true
		return false
	pending.erase(index)
	return true

func retry_pending() -> bool:
	# 只重写内存快照，避免重跑结算、再次发放成就或改变局号。
	for index in pending.keys(): _flush_slot(index)
	return pending.is_empty()

func any_progress() -> bool:
	return slots.any(func(slot): return not slot.run.is_empty() or not slot.history.is_empty())

func save_settings() -> bool:
	return _write("settings",settings)

func feedback(text: String, channel: String, address: String) -> bool:
	# 未连接任何服务器。明确告知玩家此处只会保存本地草稿。
	return _write("feedback",{"message":text,"channel":channel,"address":address,"date":Time.get_datetime_string_from_system(false,true)})

func latest_feedback() -> Dictionary:
	var value = _read("feedback")
	if value.has("message") and value.has("channel") and value.has("address"): return value
	return {}
