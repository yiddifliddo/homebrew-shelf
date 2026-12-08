extends RefCounted
## Homebrew Shelf v0.10.1 - fan patches for games you already own.
##
## You put BPS or UPS patch files (fan translations, bug fixes, improvements) in the
## patches folder. For each one, Homebrew Shelf looks through your own ROM folders for
## the exact game the patch was made for, using the size and CRC32 fingerprint the
## patch itself records. When it finds it, it can make a separate patched copy next
## to it, with its own name (so its own saves), and checks that the result matches the
## fingerprint the patch records for it. Your original is only ever read.
##
## Only BPS and UPS are used, because they carry those fingerprints. IPS patches don't,
## so a wrong game can't be told from the right one; they are listed but not used.
## MSU-1 music patches are not supported. No patcher program is ever run: the patch
## is applied here, in GDScript. Nothing is downloaded.

const Catalog = preload("res://scripts/catalog.gd")
const Settings = preload("res://scripts/settings.gd")

## The shelf's consoles, whose ROM folders are searched for the game a patch needs.
const SYSTEMS := ["gb", "gbc", "gba", "nes", "snes", "megadrive", "mastersystem"]
## Files in the patches folder that are listed. Anything else (readmes, pictures) is ignored.
const PATCH_EXTS := ["bps", "ups", "ips", "xdelta", "vcdiff", "ppf", "aps", "bdf", "rup"]
const MAX_PATCH := 64 * 1024 * 1024
const MAX_ROM := 64 * 1024 * 1024
const SKIP_DIRS := ["images", "manuals", "videos", "media", "downloaded_images"]
const COPIER_HEADER := 512          # old Super Nintendo copier header, not part of the game

static var _crc_table := PackedInt64Array()


# --- CRC32 (the fingerprint BPS and UPS use) -------------------------------------------
static func crc32(data: PackedByteArray, from: int = 0, to: int = -1) -> int:
	if _crc_table.is_empty():
		_crc_table.resize(256)
		for n in 256:
			var c := n
			for k in 8:
				c = (0xEDB88320 ^ (c >> 1)) if (c & 1) else (c >> 1)
			_crc_table[n] = c
	var t := _crc_table
	var end := data.size() if to < 0 else to
	var c := 0xFFFFFFFF
	for i in range(from, end):
		c = t[(c ^ data[i]) & 0xFF] ^ (c >> 8)
	return c ^ 0xFFFFFFFF


static func hex8(n: int) -> String:
	return "%08x" % n


static func _u32(d: PackedByteArray, at: int) -> int:
	return d[at] | (d[at + 1] << 8) | (d[at + 2] << 16) | (d[at + 3] << 24)


static func _u16(d: PackedByteArray, at: int) -> int:
	return d[at] | (d[at + 1] << 8)


## BPS and UPS numbers: [value, next position], value -1 if the number is broken.
static func _num(d: PackedByteArray, pos: int, end: int) -> Array:
	var data := 0
	var shift := 1
	while true:
		if pos >= end:
			return [-1, pos]
		var x := d[pos]
		pos += 1
		data += (x & 0x7f) * shift
		if x & 0x80:
			break
		shift <<= 7
		data += shift
		if shift > (1 << 42):
			return [-1, pos]
	return [data, pos]


# --- reading a patch -----------------------------------------------------------------
## Everything about one patch file. kind is "patch" (usable), "music" (MSU-1),
## "unsupported" (not BPS or UPS), or "damaged". error says why it can't be used.
static func read_patch(path: String, keep_data: bool = false) -> Dictionary:
	var ext := path.get_extension().to_lower()
	var info := {"path": path, "name": path.get_file(), "title": path.get_file().get_basename(),
		"format": ext.to_upper(), "ok": false, "kind": "", "error": "", "id": ""}
	if is_music(path):
		info.kind = "music"
		info.error = "MSU-1 music patches aren't supported."
		return info
	if ext == "ips":
		info.kind = "unsupported"
		info.error = "IPS patches don't record which game they're for, so Homebrew Shelf can't check them. Look for a BPS version of this patch."
		return info
	if not ["bps", "ups"].has(ext):
		info.kind = "unsupported"
		info.error = "Only BPS and UPS patches are supported."
		return info
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		info.kind = "damaged"
		info.error = "The patch file couldn't be opened."
		return info
	var n := f.get_length()
	if n < 16 or n > MAX_PATCH:
		f.close()
		info.kind = "damaged"
		info.error = "This isn't a working %s patch." % info.format
		return info
	var d := f.get_buffer(n)
	f.close()
	info.id = "patch-" + FileAccess.get_sha256(path).substr(0, 16)
	var magic := d.slice(0, 4).get_string_from_ascii()
	if magic != info.format + "1":
		info.kind = "damaged"
		info.error = "This isn't a working %s patch." % info.format
		return info
	if crc32(d, 0, n - 4) != _u32(d, n - 4):
		info.kind = "damaged"
		info.error = "The patch file is damaged: its own fingerprint doesn't match."
		return info
	var end := n - 12
	var r := _num(d, 4, end)
	var src_size: int = r[0]
	r = _num(d, r[1], end)
	var tgt_size: int = r[0]
	var pos: int = r[1]
	var meta := ""
	if info.format == "BPS":
		r = _num(d, pos, end)
		if r[0] < 0 or r[1] + r[0] > end:
			pos = -1
		else:
			meta = d.slice(r[1], r[1] + r[0]).get_string_from_utf8().strip_edges()
			pos = r[1] + r[0]
	if src_size <= 0 or tgt_size <= 0 or src_size > MAX_ROM or tgt_size > MAX_ROM or pos < 0:
		info.kind = "damaged"
		info.error = "This isn't a working %s patch." % info.format
		return info
	info.ok = true
	info.kind = "patch"
	info.source_size = src_size
	info.target_size = tgt_size
	info.source_crc = _u32(d, n - 12)
	info.target_crc = _u32(d, n - 8)
	info.body = pos
	info.metadata = meta.substr(0, 400)
	if keep_data:
		info.data = d
	return info


## MSU-1 music patches: "MSU" in the name, or the .msu / .pcm music files beside it.
static func is_music(path: String) -> bool:
	var base := path.get_file().get_basename().to_lower()
	if base.contains("msu"):
		return true
	var d := DirAccess.open(path.get_base_dir())
	if d:
		for f in d.get_files():
			var lf := f.to_lower()
			if (lf.ends_with(".msu") or lf.ends_with(".pcm")) and lf.begins_with(base):
				return true
	return false


# --- applying a patch -----------------------------------------------------------------
## {ok, data, error}. The source must be the exact game the patch was made for, and
## the result must match the fingerprint the patch records, or nothing is returned.
static func apply(info: Dictionary, source: PackedByteArray) -> Dictionary:
	var d: PackedByteArray = info.get("data", PackedByteArray())
	if d.is_empty():
		return {"ok": false, "error": "The patch wasn't read.", "data": PackedByteArray()}
	if source.size() != int(info.source_size) or crc32(source) != int(info.source_crc):
		return {"ok": false, "error": "This isn't the game the patch was made for.", "data": PackedByteArray()}
	var out: PackedByteArray
	if info.format == "BPS":
		out = _apply_bps(d, int(info.body), source, int(info.target_size))
	else:
		out = _apply_ups(d, int(info.body), source, int(info.target_size))
	if out.size() != int(info.target_size) or crc32(out) != int(info.target_crc):
		return {"ok": false, "error": "The patched game didn't come out the way the patch says it should, so it wasn't saved.", "data": PackedByteArray()}
	return {"ok": true, "error": "", "data": out}


## BPS: four actions, each copying a run of bytes from the original, the patch, or
## earlier in either. Returns an empty array if the patch tries anything out of range.
static func _apply_bps(d: PackedByteArray, pos: int, source: PackedByteArray, target_size: int) -> PackedByteArray:
	var out := PackedByteArray()
	var fail := PackedByteArray()
	var end := d.size() - 12
	var src_rel := 0
	var tgt_rel := 0
	while pos < end:
		var r := _num(d, pos, end)
		if r[0] < 0:
			return fail
		pos = r[1]
		var cmd: int = r[0] & 3
		var length: int = (r[0] >> 2) + 1
		if out.size() + length > target_size:
			return fail
		match cmd:
			0:      # SourceRead: the original's bytes at the same place
				var at := out.size()
				if at + length > source.size():
					return fail
				out.append_array(source.slice(at, at + length))
			1:      # TargetRead: new bytes from the patch
				if pos + length > end:
					return fail
				out.append_array(d.slice(pos, pos + length))
				pos += length
			2:      # SourceCopy: the original's bytes from elsewhere
				r = _num(d, pos, end)
				if r[0] < 0:
					return fail
				pos = r[1]
				src_rel += (-1 if r[0] & 1 else 1) * (r[0] >> 1)
				if src_rel < 0 or src_rel + length > source.size():
					return fail
				out.append_array(source.slice(src_rel, src_rel + length))
				src_rel += length
			3:      # TargetCopy: bytes already written (it may overlap itself)
				r = _num(d, pos, end)
				if r[0] < 0:
					return fail
				pos = r[1]
				tgt_rel += (-1 if r[0] & 1 else 1) * (r[0] >> 1)
				if tgt_rel < 0 or tgt_rel >= out.size():
					return fail
				if tgt_rel + length <= out.size():
					out.append_array(out.slice(tgt_rel, tgt_rel + length))
				else:
					for k in length:
						out.append(out[tgt_rel + k])
				tgt_rel += length
	return out


## UPS: skip a number of bytes, then change bytes (XOR) up to a zero; repeat.
static func _apply_ups(d: PackedByteArray, pos: int, source: PackedByteArray, target_size: int) -> PackedByteArray:
	var out := source.duplicate()
	out.resize(target_size)                 # a bigger game is padded with zeros first
	var end := d.size() - 12
	var at := 0
	while pos < end:
		var r := _num(d, pos, end)
		if r[0] < 0:
			return PackedByteArray()
		pos = r[1]
		at += r[0]
		while true:
			if pos >= end:
				return PackedByteArray()
			var x := d[pos]
			pos += 1
			if at < target_size:
				out[at] = out[at] ^ x
			at += 1
			if x == 0:
				break
	return out


# --- finding the game a patch needs -----------------------------------------------------
## The games inside a zip, from its directory: [{name, size, crc}]. Nothing is unpacked.
static func zip_entries(path: String) -> Array:
	var out := []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var n := f.get_length()
	var tail_len := mini(n, 65557)
	f.seek(n - tail_len)
	var tail := f.get_buffer(tail_len)
	var eocd := -1
	for i in range(tail.size() - 22, -1, -1):
		if tail[i] == 0x50 and tail[i + 1] == 0x4b and tail[i + 2] == 0x05 and tail[i + 3] == 0x06:
			eocd = i
			break
	if eocd < 0:
		f.close()
		return out
	var cd_size := _u32(tail, eocd + 12)
	var cd_offset := _u32(tail, eocd + 16)
	if cd_offset + cd_size > n or cd_size > 16 * 1024 * 1024:
		f.close()
		return out
	f.seek(cd_offset)
	var cd := f.get_buffer(cd_size)
	f.close()
	var p := 0
	while p + 46 <= cd.size() and _u32(cd, p) == 0x02014b50:
		var name_len := _u16(cd, p + 28)
		var extra_len := _u16(cd, p + 30)
		var comment_len := _u16(cd, p + 32)
		if p + 46 + name_len > cd.size():
			break
		var name := cd.slice(p + 46, p + 46 + name_len).get_string_from_utf8()
		if not name.ends_with("/"):
			out.append({"name": name, "size": _u32(cd, p + 24), "crc": _u32(cd, p + 16)})
		p += 46 + name_len + extra_len + comment_len
	return out


## ROM files in a console's folder and its subfolders (artwork folders are skipped).
static func rom_files(dir: String, depth: int = 0) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if not f.begins_with("."):
			out.append(dir.path_join(f))
	if depth < 2:
		for sub in d.get_directories():
			if not sub.begins_with(".") and not SKIP_DIRS.has(sub.to_lower()):
				out.append_array(rom_files(dir.path_join(sub), depth + 1))
	return out


## Where the game the patch needs is: {system, path, member, skip}, or {} if it isn't
## in any of the shelf's ROM folders. Files are matched by size first, so only likely
## ones are read; zips are matched from their directory. crc_cache saves re-reading.
static func find_base(info: Dictionary, roms_root: String, crc_cache: Dictionary = {}) -> Dictionary:
	var size := int(info.source_size)
	var crc := int(info.source_crc)
	var maybe := []
	for system in SYSTEMS:
		var exts: Array = Catalog.ACCEPTED[system]
		for path in rom_files(roms_root.path_join(system)):
			var ext := str(path).get_extension().to_lower()
			if ext == "zip":
				for e in zip_entries(path):
					if not exts.has(str(e.name).get_extension().to_lower()):
						continue
					var found := {"system": system, "path": path, "member": e.name, "skip": 0}
					if int(e.size) == size and int(e.crc) == crc:
						return found
					if system == "snes" and int(e.size) == size + COPIER_HEADER:
						found.skip = COPIER_HEADER
						maybe.append(found)
			elif exts.has(ext) and ext != "7z":
				var f := FileAccess.open(path, FileAccess.READ)
				if f == null:
					continue
				var n := f.get_length()
				f.close()
				if n == size:
					maybe.append({"system": system, "path": path, "member": "", "skip": 0})
				elif system == "snes" and n == size + COPIER_HEADER:
					maybe.append({"system": system, "path": path, "member": "", "skip": COPIER_HEADER})
	for m in maybe:
		var key := "%s|%s|%d|%d" % [m.path, m.member, m.skip, FileAccess.get_modified_time(m.path)]
		if not crc_cache.has(key):
			crc_cache[key] = crc32(read_base(m))
		if int(crc_cache[key]) == crc:
			return m
	return {}


## The game's bytes, from its file or its zip, without a copier header.
static func read_base(found: Dictionary) -> PackedByteArray:
	var data := PackedByteArray()
	if str(found.get("member", "")) != "":
		var z := ZIPReader.new()
		if z.open(str(found.path)) == OK:
			data = z.read_file(str(found.member))
			z.close()
	else:
		data = FileAccess.get_file_as_bytes(str(found.path))
	var skip := int(found.get("skip", 0))
	return data.slice(skip) if skip > 0 else data


## The patched copy's file name: "<your game's name> [<patch name>].<ext>".
static func output_name(found: Dictionary, info: Dictionary) -> String:
	var src := str(found.member) if str(found.get("member", "")) != "" else str(found.path).get_file()
	var ext := src.get_extension().to_lower()
	if ext == "smc" and int(found.get("skip", 0)) > 0:
		ext = "sfc"                                 # no copier header any more
	var base := src.get_file().get_basename()
	var label := str(info.title)
	# "Example Quest - Translation" on Example Quest becomes "Example Quest [Translation]"
	if label.to_lower().begins_with(base.to_lower()):
		var rest := label.substr(base.length()).lstrip(" -_:.\u2013\u2014")
		if rest != "":
			label = rest
	return Catalog.safe_name("%s [%s]" % [base, label], "patched game") + "." + ext


# --- the patches folder -----------------------------------------------------------------
static func patch_files(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if not f.begins_with(".") and PATCH_EXTS.has(f.get_extension().to_lower()):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out.append_array(patch_files(dir.path_join(sub)))
	return out


## Every patch in the folder, with what can be done with it. kind "ready" means your
## game was found and "output" is where the patched copy would go; "nogame" means it
## wasn't found. Slow work (reading games), so it is run off the main thread.
static func scan(patches_dir: String, roms_root: String) -> Array:
	var out := []
	var cache := {}
	for path in patch_files(patches_dir):
		var info := read_patch(path)
		if info.ok:
			var found := find_base(info, roms_root, cache)
			if found.is_empty():
				info.kind = "nogame"
				info.error = "Your copy of the game this patch is for wasn't found. It needs a file of %d bytes with the CRC32 fingerprint %s." % [int(info.source_size), hex8(int(info.source_crc))]
			else:
				info.kind = "ready"
				info.base = found
				info.output = roms_root.path_join(str(found.system)).path_join(output_name(found, info))
		out.append(info)
	out.sort_custom(func(a, b): return str(a.name).naturalnocasecmp_to(str(b.name)) < 0)
	return out


## Make the patched copy of a "ready" patch. {ok, error, rom}. The patch and your game
## are read again and checked, the copy is written beside the folder's other games
## under its own name, and it is read back and checked once more.
static func make(info: Dictionary) -> Dictionary:
	var p := read_patch(str(info.path), true)
	if not p.ok or p.id != info.id:
		return {"ok": false, "error": "The patch file has changed since it was checked. Look again (Y)."}
	var out_path := str(info.output)
	if FileAccess.file_exists(out_path):
		return {"ok": false, "error": "%s is already in the %s folder, so Homebrew Shelf leaves it alone." % [out_path.get_file(), Catalog.system_name(str(info.base.system))]}
	var r := apply(p, read_base(info.base))
	if not r.ok:
		return r
	var part := out_path + ".part"
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "The patched game couldn't be written to the ROM folder."}
	f.store_buffer(r.data)
	f.close()
	if crc32(FileAccess.get_file_as_bytes(part)) != int(p.target_crc) or DirAccess.rename_absolute(part, out_path) != OK:
		DirAccess.remove_absolute(part)
		return {"ok": false, "error": "The patched game couldn't be saved properly, so it was removed again."}
	return {"ok": true, "error": "", "rom": out_path}


## Batocera's game list entry for a patched copy.
static func gamelist_xml(info: Dictionary, rom_path: String) -> String:
	var base := str(info.base.member) if str(info.base.get("member", "")) != "" else str(info.base.path).get_file()
	var desc := "Your own copy of %s, with the fan patch %s (%s) applied by Homebrew Shelf. The patch belongs to its author, and the game to its creator / developer. Homebrew Shelf doesn't host games or patches." % [base, info.name, info.format]
	if str(info.get("metadata", "")) != "" and not str(info.metadata).begins_with("<"):
		desc += "\n\n" + str(info.metadata)
	var x := "<?xml version=\"1.0\"?><gameList><game>"
	x += "<path>%s</path>" % Catalog.xml_escape(rom_path)
	x += "<name>%s</name>" % Catalog.xml_escape(rom_path.get_file().get_basename())
	x += "<desc>%s</desc>" % Catalog.xml_escape(desc)
	x += "<developer>Fan patch</developer>"
	x += "</game></gameList>"
	return x


## What the patches folder should explain to someone who opens it.
const README := """Homebrew Shelf - fan patches

Put BPS or UPS patch files here (fan translations, bug fixes, improvements) for games
you already own. Then open "Fan patches" in Homebrew Shelf.

- Your game must be in its usual ROM folder (snes, megadrive, gba ...), as a file or in
  a zip. Homebrew Shelf finds it by the fingerprint the patch records.
- It makes a separate patched copy in that console's ROM folder, with its own name and
  its own saves. Your original is never changed.
- IPS patches can't be checked, so they aren't used. MSU-1 music patches aren't
  supported.
- Homebrew Shelf doesn't host or download games or patches. Patches belong to their
  authors, and games to their creators / developers.
"""
