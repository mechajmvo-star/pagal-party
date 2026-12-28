extends Node

signal state_changed
signal network_status_changed(msg: String)

const SAVE_KEY := "pagal_party_save_v1"

const MODES: Array[Dictionary] = [
	{
		"id": "crazy_race",
		"name": "Crazy Race",
		"desc": "Dash through spinning bars, banana peels & jump pads to the finish!",
		"color": Color(0.98, 0.56, 0.14),
		"duration": 55.0,
	},
	{
		"id": "slap_battle",
		"name": "Slap Battle",
		"desc": "Slap, grab & throw rivals off the floating arena! Last stickman wins!",
		"color": Color(0.95, 0.25, 0.36),
		"duration": 50.0,
	},
	{
		"id": "bomb_pass",
		"name": "Bomb Pass",
		"desc": "Pass the ticking bomb before it blows you sky-high!",
		"color": Color(0.62, 0.26, 0.94),
		"duration": 60.0,
	},
	{
		"id": "chicken_chase",
		"name": "Chicken Chase",
		"desc": "Catch and hold the Giant Screaming Chicken to rack up points!",
		"color": Color(0.96, 0.78, 0.14),
		"duration": 45.0,
	},
	{
		"id": "king_of_hill",
		"name": "King of the Hill",
		"desc": "Hold the moving golden mountain summit while shoving everyone off!",
		"color": Color(0.18, 0.78, 0.42),
		"duration": 45.0,
	},
	{
		"id": "boss_party",
		"name": "Boss Party",
		"desc": "Team up to defeat Giant Angry Chicken, Jungle Ape, Toilet Monster & Dancing Grandma!",
		"color": Color(0.16, 0.64, 0.96),
		"duration": 75.0,
	},
]

const MAPS: Array[Dictionary] = [
	{"id": "crazy_city", "name": "Crazy City", "accent": Color(0.98, 0.55, 0.2), "slippery": false},
	{"id": "sky_island", "name": "Floating Sky Island", "accent": Color(0.25, 0.82, 0.48), "slippery": false},
	{"id": "banana_factory", "name": "Banana Factory", "accent": Color(0.98, 0.84, 0.12), "slippery": false},
	{"id": "haunted_house", "name": "Haunted Cartoon House", "accent": Color(0.68, 0.34, 0.95), "slippery": false},
	{"id": "giant_kitchen", "name": "Giant Kitchen", "accent": Color(0.95, 0.34, 0.46), "slippery": false},
	{"id": "ice_arena", "name": "Slippery Ice Arena", "accent": Color(0.32, 0.82, 0.98), "slippery": true},
]

const BOSSES: Array[Dictionary] = [
	{"id": "angry_chicken", "name": "Giant Angry Chicken", "color": Color(0.98, 0.96, 0.88), "accent": Color(0.95, 0.2, 0.18), "reward": 120},
	{"id": "jungle_ape", "name": "Giant Jungle Ape", "color": Color(0.36, 0.24, 0.16), "accent": Color(0.95, 0.72, 0.18), "reward": 150},
	{"id": "toilet_monster", "name": "Crazy Toilet Monster", "color": Color(0.92, 0.96, 1.0), "accent": Color(0.2, 0.76, 0.98), "reward": 180},
	{"id": "dancing_grandma", "name": "Giant Dancing Grandma", "color": Color(0.92, 0.42, 0.78), "accent": Color(0.98, 0.86, 0.22), "reward": 220},
]

const COSTUMES: Array[Dictionary] = [
	{"id": "red", "name": "Classic Red", "price": 0, "color": Color(0.96, 0.24, 0.28), "accent": Color(1.0, 0.86, 0.2)},
	{"id": "blue", "name": "Electric Blue", "price": 0, "color": Color(0.18, 0.56, 0.98), "accent": Color(0.35, 0.95, 1.0)},
	{"id": "green", "name": "Neon Lime", "price": 60, "color": Color(0.24, 0.88, 0.34), "accent": Color(1.0, 0.96, 0.2)},
	{"id": "gold", "name": "Golden King", "price": 150, "color": Color(1.0, 0.78, 0.14), "accent": Color(1.0, 0.98, 0.72)},
	{"id": "ninja", "name": "Shadow Ninja", "price": 120, "color": Color(0.16, 0.16, 0.22), "accent": Color(0.96, 0.22, 0.3)},
	{"id": "panda", "name": "Momo Panda", "price": 140, "color": Color(0.96, 0.96, 0.98), "accent": Color(0.14, 0.14, 0.18)},
	{"id": "hero", "name": "Super Pagal", "price": 180, "color": Color(0.2, 0.38, 0.95), "accent": Color(0.96, 0.22, 0.22)},
	{"id": "party", "name": "Disco Berry", "price": 200, "color": Color(0.92, 0.24, 0.82), "accent": Color(0.25, 0.96, 0.86)},
]

const HATS: Array[Dictionary] = [
	{"id": "none", "name": "No Hat", "price": 0},
	{"id": "party_cone", "name": "Party Cone", "price": 0},
	{"id": "crown", "name": "Royal Crown", "price": 120},
	{"id": "cowboy", "name": "Cowboy Hat", "price": 80},
	{"id": "chef", "name": "Momo Chef", "price": 90},
	{"id": "banana_hat", "name": "Banana Hat", "price": 110},
	{"id": "viking", "name": "Viking Horns", "price": 150},
	{"id": "halo", "name": "Golden Halo", "price": 180},
]

const GLASSES: Array[Dictionary] = [
	{"id": "none", "name": "No Glasses", "price": 0},
	{"id": "shades", "name": "Cool Shades", "price": 50},
	{"id": "nerd", "name": "Smart Specs", "price": 60},
	{"id": "star", "name": "Star Specs", "price": 100},
	{"id": "visor", "name": "Cyber Visor", "price": 130},
]

const DANCES: Array[Dictionary] = [
	{"id": "disco", "name": "Disco Fever", "price": 0},
	{"id": "spin", "name": "Helicopter Spin", "price": 75},
	{"id": "wiggle", "name": "Rubber Wiggle", "price": 100},
	{"id": "bounce", "name": "Super Bounce", "price": 130},
]

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_win", "name": "Party Starter", "desc": "Win 1 match in any mode", "stat": "wins", "target": 1, "reward": 100},
	{"id": "slap_master", "name": "Slap Master", "desc": "Land 15 funny slaps", "stat": "slaps_landed", "target": 15, "reward": 120},
	{"id": "banana_king", "name": "Slippery Legend", "desc": "Slip on 5 banana peels", "stat": "banana_slips", "target": 5, "reward": 80},
	{"id": "boss_slayer", "name": "Boss Crusher", "desc": "Defeat 1 Crazy Boss", "stat": "bosses_defeated", "target": 1, "reward": 150},
	{"id": "champ_5", "name": "Pagal Champion", "desc": "Win 5 total matches", "stat": "wins", "target": 5, "reward": 250},
	{"id": "fashion", "name": "Drip Stickman", "desc": "Own 5 shop items", "stat": "items_owned", "target": 5, "reward": 150},
]

const BOT_NAMES: Array[String] = [
	"Babu Bhai", "Momo King", "Chiya Dai", "Pagal Pintu",
	"Disco Daju", "Noodle Ninja", "Bouncy Bimal", "Guffadi Gopi",
	"Samosa Sam", "Chappal Champ", "Jhol Hero", "Wacky Raju"
]

const COMEDY_CALLOUTS: Array[String] = [
	"AIYOO!", "KYA PAGAL!", "BHAG BHAG!", "BABAL!", "DHOKA BHAYO!", "OHO!", "HAIT!", "BACHAU!", "KHATRA!"
]

# Persistent progression
var coins: int = 120
var wins: int = 0
var slaps_landed: int = 0
var banana_slips: int = 0
var bosses_defeated: int = 0
var boss_level: int = 1
var player_name: String = "Pagal Hero"

var unlocked_costumes: Array[String] = ["red", "blue"]
var unlocked_hats: Array[String] = ["none", "party_cone"]
var unlocked_glasses: Array[String] = ["none"]
var unlocked_dances: Array[String] = ["disco"]

var equipped_costume: String = "red"
var equipped_hat: String = "party_cone"
var equipped_glasses: String = "none"
var equipped_dance: String = "disco"

var daily_streak: int = 0
var last_daily_day: String = ""
var claimed_achievements: Array[String] = []

# Settings & Match config
var music_volume: float = 0.65
var sfx_volume: float = 0.85
var camera_sensitivity: float = 1.0
var selected_mode_idx: int = 0
var selected_map_idx: int = 0
var selected_boss_idx: int = 0
var player_count: int = 6

# Multiplayer state
var is_lan_active: bool = false
var is_lan_host: bool = false
var lan_status: String = "Ready (Local Party + AI Bots)"
var lan_peers: Array[int] = []

var _unsub_auto_save: Callable
var _hydrated: bool = false


func _ready() -> void:
	_load_save()
	_unsub_auto_save = PillowfortStorage.on_auto_save(func(_reason: String) -> Dictionary:
		return {SAVE_KEY: _to_save_dict()}
	, {"intervalMs": 12000})


func _exit_tree() -> void:
	if _unsub_auto_save.is_valid():
		_unsub_auto_save.call()
	MapBuilder.clear_cache()


func _to_save_dict() -> Dictionary:
	return {
		"schemaVersion": 1,
		"coins": coins,
		"wins": wins,
		"slaps_landed": slaps_landed,
		"banana_slips": banana_slips,
		"bosses_defeated": bosses_defeated,
		"boss_level": boss_level,
		"player_name": player_name,
		"unlocked_costumes": unlocked_costumes,
		"unlocked_hats": unlocked_hats,
		"unlocked_glasses": unlocked_glasses,
		"unlocked_dances": unlocked_dances,
		"equipped_costume": equipped_costume,
		"equipped_hat": equipped_hat,
		"equipped_glasses": equipped_glasses,
		"equipped_dance": equipped_dance,
		"daily_streak": daily_streak,
		"last_daily_day": last_daily_day,
		"claimed_achievements": claimed_achievements,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"camera_sensitivity": camera_sensitivity,
	}


func _finite_float(val: Variant, fallback: float) -> float:
	if val is int or val is float:
		var f := float(val)
		if not is_nan(f) and not is_inf(f):
			return f
	return fallback


func _to_str_array(val: Variant, fallback: Array[String]) -> Array[String]:
	if val is Array:
		var out: Array[String] = []
		for item in val:
			out.append(str(item))
		if not out.is_empty():
			return out
	return fallback.duplicate()


func _load_save() -> void:
	var res: Dictionary = await PillowfortStorage.get_value(SAVE_KEY, null)
	if res.get("ok", false) and res.get("data") is Dictionary:
		var d: Dictionary = res["data"]
		coins = maxi(0, int(_finite_float(d.get("coins"), float(coins))))
		wins = maxi(0, int(_finite_float(d.get("wins"), 0.0)))
		slaps_landed = maxi(0, int(_finite_float(d.get("slaps_landed"), 0.0)))
		banana_slips = maxi(0, int(_finite_float(d.get("banana_slips"), 0.0)))
		bosses_defeated = maxi(0, int(_finite_float(d.get("bosses_defeated"), 0.0)))
		boss_level = maxi(1, int(_finite_float(d.get("boss_level"), 1.0)))
		var pn := str(d.get("player_name", player_name)).strip_edges()
		if not pn.is_empty():
			player_name = pn.substr(0, 16)
		unlocked_costumes = _to_str_array(d.get("unlocked_costumes"), unlocked_costumes)
		unlocked_hats = _to_str_array(d.get("unlocked_hats"), unlocked_hats)
		unlocked_glasses = _to_str_array(d.get("unlocked_glasses"), unlocked_glasses)
		unlocked_dances = _to_str_array(d.get("unlocked_dances"), unlocked_dances)
		equipped_costume = str(d.get("equipped_costume", equipped_costume))
		equipped_hat = str(d.get("equipped_hat", equipped_hat))
		equipped_glasses = str(d.get("equipped_glasses", equipped_glasses))
		equipped_dance = str(d.get("equipped_dance", equipped_dance))
		daily_streak = maxi(0, int(_finite_float(d.get("daily_streak"), 0.0)))
		last_daily_day = str(d.get("last_daily_day", ""))
		claimed_achievements = _to_str_array(d.get("claimed_achievements"), [])
		music_volume = clampf(_finite_float(d.get("music_volume"), 0.65), 0.0, 1.0)
		sfx_volume = clampf(_finite_float(d.get("sfx_volume"), 0.85), 0.0, 1.0)
		camera_sensitivity = clampf(_finite_float(d.get("camera_sensitivity"), 1.0), 0.4, 2.2)
	_hydrated = true
	if AudioManager != null:
		AudioManager.apply_volumes()
	state_changed.emit()


func save_now() -> void:
	PillowfortStorage.set_value(SAVE_KEY, _to_save_dict())
	state_changed.emit()


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	save_now()


func get_current_mode() -> Dictionary:
	return MODES[clampi(selected_mode_idx, 0, MODES.size() - 1)]


func get_current_map() -> Dictionary:
	return MAPS[clampi(selected_map_idx, 0, MAPS.size() - 1)]


func get_current_boss() -> Dictionary:
	return BOSSES[clampi(selected_boss_idx, 0, BOSSES.size() - 1)]


func get_costume_data(costume_id: String) -> Dictionary:
	for c in COSTUMES:
		if c["id"] == costume_id:
			return c
	return COSTUMES[0]


func can_claim_daily() -> bool:
	var today := Time.get_date_string_from_system()
	return last_daily_day != today


func claim_daily_reward() -> int:
	if not can_claim_daily():
		return 0
	var today := Time.get_date_string_from_system()
	last_daily_day = today
	daily_streak = (daily_streak % 7) + 1
	var reward := 50 + daily_streak * 25
	coins += reward
	save_now()
	return reward


func get_stat_value(stat_name: String) -> int:
	match stat_name:
		"wins":
			return wins
		"slaps_landed":
			return slaps_landed
		"banana_slips":
			return banana_slips
		"bosses_defeated":
			return bosses_defeated
		"items_owned":
			return unlocked_costumes.size() + unlocked_hats.size() + unlocked_glasses.size() + unlocked_dances.size() - 4
	return 0


func claim_achievement(ach_id: String) -> int:
	if claimed_achievements.has(ach_id):
		return 0
	for a in ACHIEVEMENTS:
		if a["id"] == ach_id:
			if get_stat_value(str(a["stat"])) >= int(a["target"]):
				claimed_achievements.append(ach_id)
				var r := int(a["reward"])
				coins += r
				save_now()
				return r
	return 0


func buy_or_equip(category: String, item_id: String, price: int) -> bool:
	var list: Array[String]
	match category:
		"costume":
			list = unlocked_costumes
		"hat":
			list = unlocked_hats
		"glasses":
			list = unlocked_glasses
		"dance":
			list = unlocked_dances
		_:
			return false

	if not list.has(item_id):
		if coins < price:
			return false
		coins -= price
		list.append(item_id)

	match category:
		"costume":
			equipped_costume = item_id
		"hat":
			equipped_hat = item_id
		"glasses":
			equipped_glasses = item_id
		"dance":
			equipped_dance = item_id
	save_now()
	return true


# Local/LAN Multiplayer via ENet (works on Desktop/Android; graceful notice on Web)
func host_lan_room(port: int = 7777) -> bool:
	if OS.has_feature("web"):
		lan_status = "Web mode: Local Party with 2-8 AI Bots active! (LAN UDP supported on Android/Desktop builds)"
		network_status_changed.emit(lan_status)
		return false
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 7)
	if err != OK:
		lan_status = "Could not host on port %d (code %d). Playing Local Party!" % [port, err]
		network_status_changed.emit(lan_status)
		return false
	multiplayer.multiplayer_peer = peer
	is_lan_active = true
	is_lan_host = true
	lan_peers.clear()
	if not multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.connect(_on_peer_connected)
	if not multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	lan_status = "Hosting LAN Room on port %d! (%d friends joined + AI fill)" % [port, lan_peers.size()]
	network_status_changed.emit(lan_status)
	return true


func join_lan_room(ip: String, port: int = 7777) -> bool:
	if OS.has_feature("web"):
		lan_status = "Web mode: Local Party with 2-8 AI Bots active! (LAN UDP supported on Android/Desktop builds)"
		network_status_changed.emit(lan_status)
		return false
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip.strip_edges(), port)
	if err != OK:
		lan_status = "Could not connect to %s:%d. Playing Local Party!" % [ip, port]
		network_status_changed.emit(lan_status)
		return false
	multiplayer.multiplayer_peer = peer
	is_lan_active = true
	is_lan_host = false
	lan_status = "Connecting to %s:%d..." % [ip, port]
	network_status_changed.emit(lan_status)
	return true


func disconnect_lan() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	is_lan_active = false
	is_lan_host = false
	lan_peers.clear()
	lan_status = "Ready (Local Party + AI Bots)"
	network_status_changed.emit(lan_status)


func _on_peer_connected(id: int) -> void:
	if not lan_peers.has(id):
		lan_peers.append(id)
	lan_status = "LAN Room Active! %d friend(s) connected + AI Bots" % lan_peers.size()
	network_status_changed.emit(lan_status)


func _on_peer_disconnected(id: int) -> void:
	lan_peers.erase(id)
	lan_status = "LAN Room Active! %d friend(s) connected + AI Bots" % lan_peers.size()
	network_status_changed.emit(lan_status)
