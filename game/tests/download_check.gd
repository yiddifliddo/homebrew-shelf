extends SceneTree
## Homebrew Shelf v0.10.0 - checks how downloads cope with a poor connection, against
## tools/test_server.py on this machine:
##   - a slow but steady download finishes, however long it takes (there is no overall
##     time limit);
##   - a download that stops sending gives up once nothing has arrived for a while
##     (30 seconds in the app; shortened here so the check is quick), says so, and
##     doesn't offer to report it as a broken link.
## Run:  python3 tools/test_server.py 18797 <dir> &
##       godot --headless --path game --script res://tests/download_check.gd -- \
##         --server=http://127.0.0.1:18797 --dir=<dir> [--long]
## --long also downloads for longer than the old 120-second limit (about 2.5 minutes).

const Settings = preload("res://scripts/settings.gd")
const HubClient = preload("res://scripts/hub_client.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var server := Settings.arg("server")
	var dir := Settings.arg("dir")
	print("Homebrew Shelf download check (%s)" % server)
	var hub: Node = HubClient.new()
	root.add_child(hub)
	hub.stall_seconds = 3.0
	var data := PackedByteArray()
	data.resize(400 * 1024)
	for i in data.size():
		data[i] = (i * 7 + 3) % 256
	var src := FileAccess.open(dir.path_join("steady.bin"), FileAccess.WRITE)
	src.store_buffer(data)
	src.close()
	var out := OS.get_user_data_dir().path_join("download_check/out.bin")

	# 400 KB at 64 KB a second: about 6 seconds, longer than the (shortened) stall limit
	var t := Time.get_ticks_msec()
	var r: Dictionary = await hub.download(server + "/slow/steady.bin?rate=65536", out, data.size())
	var took := (Time.get_ticks_msec() - t) / 1000.0
	check(r.ok and FileAccess.get_file_as_bytes(out) == data and took > hub.stall_seconds,
		"a slow but steady download finishes (%.1f s, longer than the %d-second stall limit)" % [took, int(hub.stall_seconds)])

	# sends 8 KB, then nothing
	DirAccess.remove_absolute(out)
	t = Time.get_ticks_msec()
	var s: Dictionary = await hub.download(server + "/stall/steady.bin?after=8192", out, data.size())
	took = (Time.get_ticks_msec() - t) / 1000.0
	check(not s.ok and took >= hub.stall_seconds and took < hub.stall_seconds + 3.0,
		"a download that stops sending gives up after %d seconds of nothing (%.1f s)" % [int(hub.stall_seconds), took])
	check(str(s.get("error", "")).contains("stopped (no data for 3 seconds)") and not s.get("report", true),
		"it says the download stopped, and offers no broken-link report (%s)" % s.get("error", ""))
	check(not FileAccess.file_exists(out) and not FileAccess.file_exists(out + ".part"), "nothing is left behind")

	if OS.get_cmdline_user_args().has("--long"):
		hub.stall_seconds = 30.0
		var big := PackedByteArray()
		big.resize(150 * 20 * 1024)
		var bf := FileAccess.open(dir.path_join("long.bin"), FileAccess.WRITE)
		bf.store_buffer(big)
		bf.close()
		t = Time.get_ticks_msec()
		var l: Dictionary = await hub.download(server + "/slow/long.bin?rate=20480", out, big.size())
		took = (Time.get_ticks_msec() - t) / 1000.0
		check(l.ok and took > 120.0, "a download taking longer than the old 120-second limit finishes (%.0f s)" % took)
		DirAccess.remove_absolute(dir.path_join("long.bin"))
	DirAccess.remove_absolute(out)
	DirAccess.remove_absolute(dir.path_join("steady.bin"))
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)
