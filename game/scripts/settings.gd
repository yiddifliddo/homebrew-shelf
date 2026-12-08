extends RefCounted
## Homebrew Shelf v0.11.0 - where things live.
##
##   --roms=<dir>   ROM root (default /userdata/roms on Batocera, else a folder in the app's data)
##   --es=<url>     EmulationStation's local service (default http://127.0.0.1:1234)
##   --bios-check=<program>  BIOS checker to run (default: Batocera's batocera-systems)
##   --first-launch  show the start-up screen as on the very first launch (waits for A)
##   --patches=<dir> the fan patches folder (default /userdata/patches on Batocera)
##   --mute          no sound for this run
##   --update-url=<url>  where to ask for the newest release (default: GitHub's API)
##   --app-dir=<dir>     where Homebrew Shelf is installed, for update tests
## Network: HTTPS_PROXY is honoured, and HBS_CA_FILE adds trusted certificates
## (only needed on machines that inspect TLS; Batocera needs neither).

const VERSION := "0.11.0"
const RELEASE_DATE := "2026-12-08"           # the day this version came out (in the Ports list)
const USER_AGENT := "HomebrewShelf/" + VERSION


static func _arg(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return ""


## The value of --<name>=<value> on the command line, or "".
static func arg(name: String) -> String:
	return _arg(name)


## Where to ask for Homebrew Shelf's newest release.
static func update_url() -> String:
	var u := _arg("update-url")
	return u if u != "" else "https://api.github.com/repos/yiddifliddo/homebrew-shelf/releases/latest"


static func roms_root() -> String:
	var r := _arg("roms")
	if r != "":
		return r
	if DirAccess.dir_exists_absolute("/userdata/roms"):
		return "/userdata/roms"
	return OS.get_user_data_dir().path_join("roms")


static func es_url() -> String:
	var e := _arg("es")
	return e if e != "" else "http://127.0.0.1:1234"


static func on_batocera() -> bool:
	return DirAccess.dir_exists_absolute("/userdata/roms") or OS.get_cmdline_user_args().has("--batocera")


## Batocera's BIOS checker, or "" where there is none (on a PC).
static func bios_command() -> String:
	var c := _arg("bios-check")
	if c != "":
		return c
	for p in ["/usr/bin/batocera-systems", "/usr/local/bin/batocera-systems"]:
		if FileAccess.file_exists(p):
			return p
	return ""


## Where you put fan patches: \\BATOCERA\share\patches, which is /userdata/patches.
static func patches_dir() -> String:
	var p := _arg("patches")
	if p != "":
		return p
	if DirAccess.dir_exists_absolute("/userdata/roms"):
		return "/userdata/patches"
	return data_dir().path_join("patches")


## True once the start-up notice (the disclaimer) has been accepted with A.
static func notice_seen() -> bool:
	if OS.get_cmdline_user_args().has("--first-launch"):
		return false
	var c := ConfigFile.new()
	return c.load(settings_path()) == OK and bool(c.get_value("notice", "accepted", false))


static func set_notice_seen() -> void:
	var c := ConfigFile.new()
	c.load(settings_path())                 # keep anything else in the file
	c.set_value("notice", "accepted", true)
	DirAccess.make_dir_recursive_absolute(data_dir())
	c.save(settings_path())


## The floppy drive sound while a game downloads: on unless it was turned off (X on
## the shelf). --mute turns it off for one run.
static func sound_on() -> bool:
	if OS.get_cmdline_user_args().has("--mute"):
		return false
	var c := ConfigFile.new()
	if c.load(settings_path()) != OK:
		return true
	return bool(c.get_value("sound", "on", true))


static func set_sound_on(on: bool) -> void:
	var c := ConfigFile.new()
	c.load(settings_path())
	c.set_value("sound", "on", on)
	DirAccess.make_dir_recursive_absolute(data_dir())
	c.save(settings_path())


## When GitHub was last asked for a newer Homebrew Shelf (Unix time, 0 = never).
static func update_checked() -> int:
	var c := ConfigFile.new()
	if c.load(settings_path()) != OK:
		return 0
	return int(c.get_value("update", "checked", 0))


static func set_update_checked(t: int) -> void:
	var c := ConfigFile.new()
	c.load(settings_path())
	c.set_value("update", "checked", t)
	DirAccess.make_dir_recursive_absolute(data_dir())
	c.save(settings_path())


## How a file in /userdata looks from a PC on the same network (Batocera shares
## /userdata as \\BATOCERA\share). "" for anywhere else.
static func share_path(path: String) -> String:
	if not path.begins_with("/userdata/"):
		return ""
	return "\\\\BATOCERA\\share\\" + path.trim_prefix("/userdata/").replace("/", "\\")


static func settings_path() -> String:
	return data_dir().path_join("settings.cfg")


static func data_dir() -> String:
	return OS.get_user_data_dir()


static func cache_dir() -> String:
	return data_dir().path_join("cache")


## Apply the proxy and extra certificates (if any) to an HTTPRequest that talks to
## the internet. Never used for EmulationStation's local service, and an address on
## this machine (127.0.0.1 or localhost, as the tests use) never goes through the proxy.
static func configure_internet(req: HTTPRequest, url: String = "") -> void:
	if url.begins_with("http://127.0.0.1") or url.begins_with("http://localhost"):
		return
	var proxy := OS.get_environment("HTTPS_PROXY")
	if proxy == "":
		proxy = OS.get_environment("https_proxy")
	if proxy != "":
		var hp := proxy.trim_prefix("http://").trim_prefix("https://").trim_suffix("/")
		if hp.find("@") >= 0:
			hp = hp.substr(hp.rfind("@") + 1)
		var host := hp.get_slice(":", 0)
		var port := int(hp.get_slice(":", 1)) if hp.find(":") >= 0 else 80
		req.set_https_proxy(host, port)
		req.set_http_proxy(host, port)
	var ca := OS.get_environment("HBS_CA_FILE")
	if ca != "" and FileAccess.file_exists(ca):
		var cert := X509Certificate.new()
		if cert.load(ca) == OK:
			req.set_tls_options(TLSOptions.client(cert))
