extends SceneTree
## 在菜单音乐、环境音和点击音同时播放时退出，配合详细日志检查音频资源清理。
const Main=preload("res://main.tscn")
var app

func _initialize():
	run.call_deferred()

func run():
	app=Main.instantiate()
	app.capture=true
	app.test_dir=OS.get_environment("TEMP").path_join("campus-quit-"+str(OS.get_process_id()))
	root.add_child(app)
	await create_timer(.3).timeout
	app._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	if app.stack.is_empty() or app.stack.back().page_id!="quit" or app.audio.tracks.size()!=2:
		quit(1)
		return
	app.audio.fx("tap")
	if app.audio.tracks.size()!=3:
		quit(1)
		return
	print("QUIT streams=",app.audio.tracks.size())
	DirAccess.remove_absolute(app.test_dir)
	await app.quit_game()
	print("QUIT stopped=",app.audio.tracks.is_empty() and app.audio.clips.is_empty())
