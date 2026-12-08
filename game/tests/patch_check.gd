extends SceneTree
## Homebrew Shelf v0.10.0 - end-to-end check of fan patches: the test games are copied
## into a ROM folder and the test patches into a patches folder, then patched copies
## are made and removed the way the Fan patches screen does it.
## Run:  godot --headless --path game --script res://tests/patch_check.gd -- \
##         --roms=<empty tmp dir> --patches=<empty tmp dir> --es=<mock url>

const Settings = preload("res://scripts/settings.gd")
const Installer = preload("res://scripts/installer.gd")
const Patcher = preload("res://scripts/patcher.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _copy_tree(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_tree(from.path_join(d), to.path_join(d))


func _run() -> void:
	var fx := ProjectSettings.globalize_path("res://tests/fixtures/patches")
	var roms := Settings.roms_root()
	var pdir := Settings.patches_dir()
	print("Homebrew Shelf fan patch check (roms: %s, patches: %s)" % [roms, pdir])
	_copy_tree(fx.path_join("roms"), roms)
	_copy_tree(fx.path_join("patches"), pdir)
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(fx.path_join("expected.json")))
	var originals := {}
	for f in ["snes/Example Quest.sfc", "snes/Example Puzzle.smc", "megadrive/Example Racer.zip"]:
		originals[f] = FileAccess.get_sha256(roms.path_join(f))

	# start from an empty record of installs, and put the old one back at the end
	var record := Settings.data_dir().path_join("installed.json")
	var had := FileAccess.file_exists(record)
	var saved := FileAccess.get_file_as_string(record) if had else ""
	DirAccess.remove_absolute(record)

	var inst: Node = Installer.new()
	root.add_child(inst)
	var scan := Patcher.scan(pdir, roms)
	var ready := scan.filter(func(p): return p.kind == "ready")
	check(ready.size() == 4, "4 patches are ready to make")

	for p in ready:
		var r: Dictionary = await inst.install_patch(p)
		var want: Dictionary = expected[p.name]
		var out := str(r.get("rom", ""))
		var data := FileAccess.get_file_as_bytes(out)
		check(r.ok and data.size() == int(want.target_size) and Patcher.hex8(Patcher.crc32(data)) == want.target_crc,
			"%s: patched copy made, matching its fingerprint (%s)" % [p.name, r.get("error", out.get_file())])
		check(r.get("registered", false) and inst.is_installed(str(p.id)) and inst.installed()[p.id].source == "patch",
			"%s: added to Batocera's list and recorded" % p.name)
		check(not FileAccess.file_exists(out + ".part"), "%s: no half-written file left" % p.name)
	for f in originals:
		check(FileAccess.get_sha256(roms.path_join(f)) == originals[f], "your original %s is unchanged" % f.get_file())
	check(inst.patch_count() == 4 and inst.count_for("snes") == 0, "patched copies are counted on their own, not as shelf games")

	var again: Dictionary = await inst.install_patch(ready[0])
	check(not again.ok, "a patched copy isn't made twice (%s)" % again.get("error", ""))

	# removing a patched copy removes only that copy
	var first: Dictionary = ready[0]
	var made := str(inst.installed()[first.id].rom)
	var un: Dictionary = await inst.uninstall(str(first.id))
	check(un.ok and not FileAccess.file_exists(made) and not inst.is_installed(str(first.id)), "removing it deletes just the patched copy")
	for f in originals:
		check(FileAccess.get_sha256(roms.path_join(f)) == originals[f], "and your original %s is still there, unchanged" % f.get_file())

	# a file that is already there under the copy's name is never overwritten
	FileAccess.open(made, FileAccess.WRITE).store_string("my own file")
	var clash: Dictionary = await inst.install_patch(Patcher.scan(pdir, roms).filter(func(p): return p.id == first.id)[0])
	check(not clash.ok and FileAccess.get_file_as_string(made) == "my own file", "a file already there with that name is left alone (%s)" % clash.get("error", ""))
	DirAccess.remove_absolute(made)

	# a patch changed after it was looked at is not used
	var stale: Dictionary = Patcher.scan(pdir, roms).filter(func(p): return p.id == first.id)[0]
	var bytes := FileAccess.get_file_as_bytes(str(stale.path))
	FileAccess.open(str(stale.path), FileAccess.WRITE).store_buffer(bytes + PackedByteArray([0]))
	var changed: Dictionary = await inst.install_patch(stale)
	check(not changed.ok and not FileAccess.file_exists(str(stale.output)), "a patch that changed since it was checked isn't used (%s)" % changed.get("error", ""))

	for slug in inst.installed().keys():
		await inst.uninstall(slug)
	DirAccess.remove_absolute(record)
	if had:
		FileAccess.open(record, FileAccess.WRITE).store_string(saved)
	print("%s - %d failure(s)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)
