extends "res://tests/progtest.gd"
## Updater against a local server. `-- --test=updtest --update-base=http://127.0.0.1:8765/ --update-dir=/tmp/upd/out --update-nolaunch`
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = get_parent()
	hud = main.hud
	go()


func go() -> void:
	Updater.check()
	for i in 50:
		await wait(0.1)
		if Updater.state != "checking":
			break
	print("check ", Updater.state, " ", Updater.message)
	Updater.install()
	for i in 100:
		await wait(0.1)
		if Updater.state in ["launched", "error"]:
			break
	print("install ", Updater.state, " ", Updater.message, " file ", FileAccess.file_exists("/tmp/upd/out/Valdrith-9.9.exe"))
	get_tree().quit()
