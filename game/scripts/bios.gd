extends RefCounted
## Homebrew Shelf v0.11.1 - BIOS status, from Batocera's own check.
##
## Batocera's "Missing BIOS" check is the batocera-systems script: it compares the
## files in /userdata/bios with the fingerprints it knows, and lists what is missing
## ("MISSING") or present but not a version it knows ("UNTESTED"). Homebrew Shelf
## runs it once, in the background, and only reads its report. It never downloads,
## moves or changes a BIOS file.

## The shelf's consoles that use a BIOS, and the file that matters. Every other
## console on the shelf (and the Ports) runs without one.
const NEEDS := {
	"gba": {"file": "bios/gba_bios.bin", "required": false},   # mGBA runs without it
}

const FOUND := "FOUND"


## batocera-systems' report as {"gba": {"bios/gba_bios.bin": "MISSING"}, ...}.
## Its lines look like "> gba" then "MISSING <md5> bios/gba_bios.bin".
static func parse(report: String) -> Dictionary:
	var out := {}
	var system := ""
	for line in report.split("\n"):
		var l := line.strip_edges()
		if l.begins_with("> "):
			system = l.substr(2).strip_edges()
			out[system] = {}
		elif system != "" and (l.begins_with("MISSING ") or l.begins_with("UNTESTED ")):
			var parts := l.split(" ", false, 2)
			if parts.size() == 3:
				out[system][parts[2]] = parts[0]
	return out


## What to tell the player about a console's BIOS, as {text, level}. level is "ok",
## "note" (worth knowing, games still run) or "bad" (games won't start). checked is
## false when Batocera's check hasn't run (not on Batocera, or still running).
static func status(system: String, report: Dictionary, checked: bool) -> Dictionary:
	if not NEEDS.has(system):
		return {"text": "No BIOS needed", "level": "ok"}
	if not checked:
		return {"text": "", "level": "ok"}
	var need: Dictionary = NEEDS[system]
	var name := str(need.file).get_file()
	var state := str(report.get(system, {}).get(need.file, FOUND))
	if state == FOUND:
		return {"text": "BIOS found (%s)" % name, "level": "ok"}
	if state == "UNTESTED":
		return {"text": "BIOS %s is there, but not a version Batocera knows" % name, "level": "note"}
	if need.required:
		return {"text": "BIOS missing: %s (add it to the bios folder)" % name, "level": "bad"}
	return {"text": "Optional BIOS %s not found (games still run)" % name, "level": "note"}
