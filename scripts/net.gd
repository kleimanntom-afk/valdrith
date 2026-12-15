extends Node
## Online co-op (autoload "Net"). Host-authoritative monsters, every player keeps
## their own character, loot and save. Up to 4 players over ENet (UDP).

const PORT := 24680
const MAX_CLIENTS := 3

var active := false
var is_host := false
var my_name := "Held"
var status := ""
var host_ips := ""
var main: Node = null

## peer id -> {name, map, x, y, fx, fy, swing, hp, equip}
var peers := {}
## RemotePlayer nodes in the current map: peer id -> node
var remotes := {}
## client: mirrored monsters by network id
var mirrors := {}
var mirror_seen := {}
var _nid := 1
var _state_t := 0.0
var _snap_t := 0.0
var _world_t := 0.0
var _equip_key := ""
var _upnp_thread: Thread
## client: world state from the host
var host_regions := 1
var host_map := "world"
var host_pos := Vector2.ZERO
var _follow_snap := false

## Room codes: WebRTC through a public signaling server (no port forwarding needed).
const SIGNAL_URL := "wss://0.peerjs.com:443/peerjs"
const ICE := {"iceServers": [
	{"urls": ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302", "stun:stun.cloudflare.com:3478"]},
	{"urls": ["turn:openrelay.metered.ca:80", "turn:openrelay.metered.ca:443?transport=tcp"], "username": "openrelayproject", "credential": "openrelayproject"}]}
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var signal_url := SIGNAL_URL
var room_code := ""
var online := false
var _ws: WebSocketPeer = null
var _ws_state := -1
var _sig_id := ""
var _host_sig := ""
var _hb := 0.0
var _join_wait := 0.0
var _rtc: WebRTCMultiplayerPeer = null
var _conns := {}
var _next_id := 2
var _conn_ids := {}

signal changed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)
	var s: Variant = Game.flags.get("net_name", "")
	if str(s) != "":
		my_name = str(s)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--signal="):
			signal_url = a.substr(9)


# ------------------------------------------------------------------ room codes (WebRTC)
func host_online() -> void:
	if active:
		return
	if not ClassDB.class_exists("WebRTCPeerConnection") or not WebRTCPeerConnection.new().initialize(ICE) == OK:
		_set_status("Online-Räume werden auf diesem Gerät nicht unterstützt.")
		return
	online = true
	is_host = true
	active = true
	peers.clear()
	_conns.clear()
	_next_id = 2
	_rtc = WebRTCMultiplayerPeer.new()
	_rtc.create_server()
	multiplayer.multiplayer_peer = _rtc
	_new_room_code()
	_set_status("Raum wird geöffnet …")


func _new_room_code() -> void:
	room_code = ""
	for i in 5:
		room_code += CODE_CHARS[randi() % CODE_CHARS.length()]
	_sig_id = "valdrith-" + room_code.to_lower()
	_open_signal()


func join_online(code: String) -> void:
	if active:
		return
	code = code.strip_edges().to_upper().replace(" ", "")
	if code.length() < 4:
		_set_status("Bitte den Raum-Code des Gastgebers eingeben.")
		return
	online = true
	is_host = false
	active = true
	room_code = code
	_conns.clear()
	_host_sig = "valdrith-" + code.to_lower()
	_sig_id = _host_sig + "-" + str(randi() % 1000000)
	_join_wait = 20.0
	_open_signal()
	_set_status("Suche Raum %s …" % code)


func _open_signal() -> void:
	if _ws:
		_ws.close()
	_ws = WebSocketPeer.new()
	_ws_state = -1
	var url := "%s?key=peerjs&id=%s&token=%d&version=1.5.4" % [signal_url, _sig_id, randi() % 100000000]
	var err := _ws.connect_to_url(url)
	if err != OK:
		_set_status("Keine Verbindung zum Vermittlungsserver (Fehler %d)." % err)


func _sig_send(dst: String, payload: Dictionary) -> void:
	if _ws and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify({"type": "OFFER", "dst": dst, "payload": payload}))


func _signal_poll(delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var st := _ws.get_ready_state()
	if st != _ws_state:
		_ws_state = st
		if st == WebSocketPeer.STATE_CLOSED and online and active:
			if is_host:
				_set_status("Raum %s offen. (Vermittlung getrennt, neue Mitspieler können gerade nicht beitreten.)" % room_code)
			elif peers.is_empty():
				_fail_online("Keine Verbindung zum Vermittlungsserver. Ist das Internet an?")
				return
	while _ws.get_available_packet_count() > 0:
		var d: Variant = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
		if typeof(d) == TYPE_DICTIONARY:
			_on_signal(d)
	if st == WebSocketPeer.STATE_OPEN:
		_hb -= delta
		if _hb <= 0.0:
			_hb = 5.0
			_ws.send_text(JSON.stringify({"type": "HEARTBEAT"}))
	if not is_host and _join_wait > 0.0:
		_join_wait -= delta
		if _join_wait <= 0.0 and not peers.has(1):
			_fail_online("Raum %s nicht gefunden oder Verbindung blockiert." % room_code)


func _fail_online(msg: String) -> void:
	leave_game()
	_set_status(msg)


func _on_signal(d: Dictionary) -> void:
	var t := str(d.get("type", ""))
	match t:
		"OPEN":
			if is_host:
				_set_status("Raum offen! Dein Raum-Code: %s" % room_code)
				Game.toast.emit("Koop-Raum %s ist offen." % room_code, Color("a0ffa0"))
			else:
				_sig_send(_host_sig, {"t": "join", "name": my_name})
		"ID-TAKEN":
			if is_host:
				_new_room_code()
		"ERROR":
			_set_status("Vermittlung: " + str(d.get("payload", {}).get("msg", "Fehler")))
		"EXPIRE":
			if not is_host and not peers.has(1):
				_fail_online("Raum %s nicht gefunden." % room_code)
		"OFFER", "ANSWER", "CANDIDATE":
			var src := str(d.get("src", ""))
			var p: Variant = d.get("payload", {})
			if typeof(p) == TYPE_DICTIONARY and src != "":
				_on_rtc_msg(src, p)


func _on_rtc_msg(src: String, p: Dictionary) -> void:
	match str(p.get("t", "")):
		"join":
			if not is_host:
				return
			if _conns.size() >= MAX_CLIENTS:
				_sig_send(src, {"t": "full"})
				return
			var id := _next_id
			_next_id += 1
			var c := _new_conn(src)
			_rtc.add_peer(c, id)
			_conn_ids[id] = src
			_sig_send(src, {"t": "id", "id": id})
			c.create_offer()
		"full":
			_fail_online("Der Raum ist voll (4 Spieler).")
		"id":
			if is_host:
				return
			_join_wait = 25.0
			_rtc = WebRTCMultiplayerPeer.new()
			_rtc.create_client(int(p["id"]))
			multiplayer.multiplayer_peer = _rtc
			var c2 := _new_conn(src)
			_rtc.add_peer(c2, 1)
			_set_status("Raum gefunden, verbinde …")
		"sdp":
			if _conns.has(src):
				(_conns[src] as WebRTCPeerConnection).set_remote_description(str(p["type"]), str(p["sdp"]))
		"ice":
			if _conns.has(src):
				(_conns[src] as WebRTCPeerConnection).add_ice_candidate(str(p["mid"]), int(p["idx"]), str(p["name"]))


func _new_conn(dst: String) -> WebRTCPeerConnection:
	var c := WebRTCPeerConnection.new()
	c.initialize(ICE)
	c.session_description_created.connect(func(type: String, sdp: String):
		c.set_local_description(type, sdp)
		_sig_send(dst, {"t": "sdp", "type": type, "sdp": sdp}))
	c.ice_candidate_created.connect(func(mid: String, idx: int, nm: String):
		_sig_send(dst, {"t": "ice", "mid": mid, "idx": idx, "name": nm}))
	_conns[dst] = c
	return c


func client() -> bool:
	return active and not is_host


func _set_status(s: String) -> void:
	status = s
	changed.emit()


# ------------------------------------------------------------------ connect
func host_game() -> void:
	if active:
		return
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(PORT, MAX_CLIENTS)
	if err != OK:
		_set_status("Server konnte nicht starten (Fehler %d). Läuft Valdrith schon einmal?" % err)
		return
	multiplayer.multiplayer_peer = p
	active = true
	is_host = true
	peers.clear()
	var local := []
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			local.append(a)
	host_ips = "Im Heimnetz: " + (", ".join(local) if not local.is_empty() else "?")
	_set_status("Du bist Gastgeber. Warte auf Mitspieler...")
	_upnp_thread = Thread.new()
	_upnp_thread.start(_upnp_open)
	Game.toast.emit("Koop-Spiel gestartet (Port %d)" % PORT, Color("a0ffa0"))


func _upnp_open() -> void:
	var u := UPNP.new()
	var r := u.discover(2000, 2)
	var msg := ""
	if r == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		var m1 := u.add_port_mapping(PORT, PORT, "Valdrith", "UDP")
		var ext := u.query_external_address()
		if m1 == UPNP.UPNP_RESULT_SUCCESS and ext != "":
			msg = "Übers Internet: %s (Router-Port automatisch geöffnet)" % ext
		else:
			msg = "Router-Port %d (UDP) bitte von Hand freigeben. Internet-IP: %s" % [PORT, ext if ext != "" else "?"]
	else:
		msg = "Kein UPnP am Router. Für Internet-Spiel Port %d (UDP) freigeben." % PORT
	call_deferred("_upnp_done", msg)


func _upnp_done(msg: String) -> void:
	if _upnp_thread:
		_upnp_thread.wait_to_finish()
		_upnp_thread = null
	host_ips += "\n" + msg
	changed.emit()


func join_game(addr: String) -> void:
	if active:
		return
	addr = addr.strip_edges()
	if addr == "":
		_set_status("Bitte die Adresse des Gastgebers eingeben.")
		return
	var port := PORT
	if addr.contains(":") and addr.count(":") == 1:
		port = int(addr.split(":")[1])
		addr = addr.split(":")[0]
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(addr, port)
	if err != OK:
		_set_status("Verbindung fehlgeschlagen (Fehler %d)." % err)
		return
	multiplayer.multiplayer_peer = p
	active = true
	is_host = false
	_set_status("Verbinde mit %s..." % addr)


func leave_game() -> void:
	if _ws:
		_ws.close()
		_ws = null
	_conns.clear()
	_conn_ids.clear()
	_rtc = null
	online = false
	room_code = ""
	_join_wait = 0.0
	if not active:
		return
	multiplayer.multiplayer_peer = null
	active = false
	is_host = false
	peers.clear()
	_clear_remotes()
	_clear_mirrors()
	host_ips = ""
	_set_status("Nicht verbunden.")
	if main and main.player:
		main.update_locks()


func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(id: int) -> void:
	if _conn_ids.has(id):
		_conns.erase(_conn_ids[id])
		_conn_ids.erase(id)
	if peers.has(id):
		Game.toast.emit("%s hat das Spiel verlassen." % peers[id]["name"], Color("ffb080"))
	peers.erase(id)
	if remotes.has(id):
		if is_instance_valid(remotes[id]):
			remotes[id].queue_free()
		remotes.erase(id)
	if is_host:
		rpc("r_left", id)
		status = "Du bist Gastgeber. Mitspieler: %d" % peers.size()
	changed.emit()


## Equipment as sent to the others, with the hero's look.
func _eq_out() -> Dictionary:
	var eq := Game.equip.duplicate()
	eq["_look"] = Looks.get_look()
	return eq


func _on_connected() -> void:
	_join_wait = 0.0
	if online and _ws:
		_ws.close()
		_ws = null
	_set_status("Verbunden! Warte auf den Gastgeber...")
	var eq := _eq_out()
	eq["_wv"] = Game.WORLD_VERSION
	rpc_id(1, "h_hello", my_name, eq)


func _on_failed() -> void:
	leave_game()
	_set_status("Keine Verbindung. Raum-Code prüfen." if online else "Keine Verbindung. Adresse, Port %d und Firewall prüfen." % PORT)


func _on_server_gone() -> void:
	leave_game()
	_set_status("Der Gastgeber hat das Spiel beendet.")
	Game.toast.emit("Verbindung zum Gastgeber verloren.", Color("ff8070"))


# ------------------------------------------------------------------ lobby rpcs
@rpc("any_peer", "reliable")
func h_hello(nm: String, eq: Dictionary) -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	nm = nm.substr(0, 16)
	if int(eq.get("_wv", 1)) != Game.WORLD_VERSION:
		# an older game version has a different world: send it away
		rpc_id(id, "c_refused", "Andere Spielversion. Beide brauchen Valdrith 2.0.")
		Game.toast.emit("%s hat eine andere Spielversion." % nm, Color("ffb080"))
		return
	eq.erase("_wv")
	peers[id] = {"name": nm, "map": "", "x": 0.0, "y": 0.0, "fx": 0.0, "fy": 1.0, "swing": 0.0, "hp": 1.0, "equip": eq}
	Game.toast.emit("%s ist deinem Spiel beigetreten!" % nm, Color("a0ffa0"))
	status = "Du bist Gastgeber. Mitspieler: %d" % peers.size()
	var plist := {1: {"name": my_name, "equip": _eq_out()}}
	for pid in peers:
		plist[pid] = {"name": peers[pid]["name"], "equip": peers[pid]["equip"]}
	rpc_id(id, "sync_board", main.board())
	rpc_id(id, "c_welcome", main.map_name, main.player.position, int(Game.flags.get("regions_open", 1)), main.day_time,
		int(Game.flags.get("return_x", -1)), int(Game.flags.get("return_y", -1)), plist)
	for pid in peers:
		if pid != id:
			rpc_id(pid, "r_joined", id, nm, eq)
	changed.emit()


@rpc("authority", "reliable")
func c_refused(msg: String) -> void:
	leave_game()
	_set_status(msg)
	Game.toast.emit(msg, Color("ff8070"))


@rpc("authority", "reliable")
func c_welcome(map: String, pos: Vector2, regions: int, day: float, rx: int, ry: int, plist: Dictionary) -> void:
	host_regions = regions
	main.day_time = day
	for pid in plist:
		if int(pid) != multiplayer.get_unique_id():
			peers[int(pid)] = {"name": plist[pid]["name"], "map": "", "x": 0.0, "y": 0.0, "fx": 0.0, "fy": 1.0, "swing": 0.0, "hp": 1.0, "equip": plist[pid]["equip"]}
	_set_status("Verbunden mit %s." % plist[1]["name"])
	rpc_id(1, "sync_board", main.board())
	Game.toast.emit("Du spielst jetzt im Koop mit %s!" % plist[1]["name"], Color("a0ffa0"))
	_goto(map, pos, rx, ry)


@rpc("authority", "reliable")
func r_joined(id: int, nm: String, eq: Dictionary) -> void:
	peers[id] = {"name": nm, "map": "", "x": 0.0, "y": 0.0, "fx": 0.0, "fy": 1.0, "swing": 0.0, "hp": 1.0, "equip": eq}
	Game.toast.emit("%s ist der Gruppe beigetreten." % nm, Color("a0ffa0"))
	changed.emit()


@rpc("authority", "reliable")
func r_left(id: int) -> void:
	_on_peer_disconnected(id)


# ------------------------------------------------------------------ world boss announcements
func announce_wboss(info: String, toast: String) -> void:
	if active and is_host:
		rpc("c_wboss", info, toast)


@rpc("authority", "reliable")
func c_wboss(info: String, toast: String) -> void:
	main.wboss_info = info
	if toast != "":
		Game.toast.emit(toast, Color("ffb080"))


# ------------------------------------------------------------------ tavern games between players
func send_game(pid: int, msg: Dictionary) -> void:
	if not active or multiplayer.multiplayer_peer == null:
		return
	rpc_id(pid, "rx_game", msg)


@rpc("any_peer", "reliable")
func rx_game(msg: Dictionary) -> void:
	main.on_game_msg(multiplayer.get_remote_sender_id(), msg)


func peer_name(pid: int) -> String:
	return str(peers[pid]["name"]) if peers.has(pid) else "Mitspieler"


# ------------------------------------------------------------------ endless rift leaderboard
func share_board() -> void:
	if not active or multiplayer.multiplayer_peer == null:
		return
	if is_host:
		rpc("sync_board", main.board())
	elif peers.has(1):
		rpc_id(1, "sync_board", main.board())


@rpc("any_peer", "reliable")
func sync_board(entries: Array) -> void:
	main.board_merge(entries)
	if is_host and multiplayer.get_remote_sender_id() != 1:
		for pid in peers:
			if pid != multiplayer.get_remote_sender_id():
				rpc_id(pid, "sync_board", main.board())


# ------------------------------------------------------------------ map following
## Host changed the map: everybody follows.
func host_map_changed() -> void:
	if not (active and is_host):
		return
	rpc("c_goto", main.map_name, main.player.position, int(Game.flags.get("return_x", -1)), int(Game.flags.get("return_y", -1)))


@rpc("authority", "reliable")
func c_goto(map: String, pos: Vector2, rx: int, ry: int) -> void:
	_goto(map, pos, rx, ry)


func _goto(map: String, pos: Vector2, rx: int, ry: int) -> void:
	host_map = map
	host_pos = pos
	if rx >= 0:
		Game.flags["return_x"] = rx
		Game.flags["return_y"] = ry
	main.net_goto(map, pos)


# ------------------------------------------------------------------ per-frame
func _process(delta: float) -> void:
	_signal_poll(delta)
	if not active or main == null or main.player == null or not is_instance_valid(main.player):
		return
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if not is_host and not peers.has(1):
		return
	var pl: Player = main.player
	_state_t -= delta
	if _state_t <= 0.0:
		_state_t = 0.066
		var st := [main.map_name, pl.position.x, pl.position.y, pl.facing.x, pl.facing.y, pl.swing_t, Game.hp / maxf(1.0, Game.max_hp()), pl.mounted, pl.sailing]
		if is_host:
			rpc("r_state", 1, st)
		else:
			rpc_id(1, "h_state", st)
	var ek := str(Game.equip)
	if ek != _equip_key:
		_equip_key = ek
		if is_host:
			rpc("r_equip", 1, _eq_out())
		else:
			rpc_id(1, "h_equip", _eq_out())
	if is_host:
		_snap_t -= delta
		if _snap_t <= 0.0:
			_snap_t = 0.1
			_send_snapshots()
		_world_t -= delta
		if _world_t <= 0.0:
			_world_t = 2.0
			rpc("c_world", int(Game.flags.get("regions_open", 1)), main.day_time, main.weather)
	else:
		# monsters the host no longer reports vanish
		for nid in mirrors.keys():
			var m: Node = mirrors[nid]
			if not is_instance_valid(m):
				mirrors.erase(nid)
				continue
			if Time.get_ticks_msec() - int(mirror_seen.get(nid, 0)) > 1500:
				m.queue_free()
				mirrors.erase(nid)
	_sync_remote_nodes()


@rpc("any_peer", "unreliable_ordered")
func h_state(st: Array) -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	_apply_state(id, st)
	for pid in peers:
		if pid != id:
			rpc_id(pid, "r_state", id, st)


@rpc("authority", "unreliable_ordered")
func r_state(id: int, st: Array) -> void:
	_apply_state(id, st)


func _apply_state(id: int, st: Array) -> void:
	if not peers.has(id):
		if id == 1 and not is_host:
			peers[1] = {"name": "Gastgeber", "equip": {}, "map": "", "x": 0.0, "y": 0.0, "fx": 0.0, "fy": 1.0, "swing": 0.0, "hp": 1.0}
		else:
			return
	var p: Dictionary = peers[id]
	p["map"] = st[0]
	p["x"] = st[1]
	p["y"] = st[2]
	p["fx"] = st[3]
	p["fy"] = st[4]
	p["swing"] = st[5]
	p["hp"] = st[6]
	p["mounted"] = bool(st[7]) if st.size() > 7 else false
	p["sailing"] = bool(st[8]) if st.size() > 8 else false
	if id == 1:
		host_pos = Vector2(st[1], st[2])
		if _follow_snap and str(st[0]) == main.map_name:
			_follow_snap = false
			main.player.position = host_pos + Vector2(14, 10)


@rpc("any_peer", "reliable")
func h_equip(eq: Dictionary) -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	if peers.has(id):
		peers[id]["equip"] = eq
	for pid in peers:
		if pid != id:
			rpc_id(pid, "r_equip", id, eq)


@rpc("authority", "reliable")
func r_equip(id: int, eq: Dictionary) -> void:
	if peers.has(id):
		peers[id]["equip"] = eq


@rpc("authority", "unreliable_ordered")
func c_world(regions: int, day: float, wt: String) -> void:
	main.weather = wt
	if regions != host_regions:
		host_regions = regions
		main.update_locks()
		main.view.refresh_progress()
	main.day_time = day


func _sync_remote_nodes() -> void:
	for id in peers:
		var p: Dictionary = peers[id]
		var same: bool = str(p.get("map", "")) == main.map_name
		var node: Node = remotes.get(id, null)
		if same and (node == null or not is_instance_valid(node)):
			node = RemotePlayer.new()
			node.main = main
			node.peer_id = id
			node.pname = str(p["name"])
			node.position = Vector2(p["x"], p["y"])
			main.entities.add_child(node)
			remotes[id] = node
		elif not same and node != null:
			if is_instance_valid(node):
				node.queue_free()
			remotes.erase(id)
			continue
		if node and is_instance_valid(node):
			node.target = Vector2(p["x"], p["y"])
			node.facing = Vector2(p["fx"], p["fy"])
			node.swing_t = float(p["swing"])
			node.hp_ratio = float(p["hp"])
			node.mounted = bool(p.get("mounted", false))
			node.sailing = bool(p.get("sailing", false))
			node.equip = p.get("equip", {})
			node.pname = str(p.get("name", "?"))


func _clear_remotes() -> void:
	for id in remotes:
		if is_instance_valid(remotes[id]):
			remotes[id].queue_free()
	remotes.clear()


func _clear_mirrors() -> void:
	for nid in mirrors:
		if is_instance_valid(mirrors[nid]):
			mirrors[nid].queue_free()
	mirrors.clear()


## After any map load the old nodes are gone.
func on_map_loaded() -> void:
	remotes.clear()
	mirrors.clear()
	if active and is_host:
		host_map_changed()


# ------------------------------------------------------------------ monsters (host -> clients)
func nid_of(e: Node) -> int:
	if not e.has_meta("nid"):
		e.set_meta("nid", _nid)
		_nid += 1
	return int(e.get_meta("nid"))


func _send_snapshots() -> void:
	var all: Array = main.get_enemies()
	for pid in peers:
		var p: Dictionary = peers[pid]
		if str(p.get("map", "")) != main.map_name:
			continue
		var pp := Vector2(p["x"], p["y"])
		var data := []
		for e in all:
			if e.position.distance_to(pp) > 620.0:
				continue
			var row := [nid_of(e), e.position.x, e.position.y, e.hp, e.max_hp]
			if e is Enemy:
				row.append_array(["e", e.kind, e.variant, e.level, e.elite, e.display_name, e.draw_scale, int(e.get_meta("bounty", -1))])
			else:
				row.append_array(["w" if e is Witch else "b", e.variant, e.rift_k, e.level, e.active, e.mode, e.phase, e.alpha if e is Witch else 1.0])
			data.append(row)
		rpc_id(pid, "c_snap", main.map_name, data)


@rpc("authority", "unreliable_ordered")
func c_snap(map: String, data: Array) -> void:
	if map != main.map_name or main.player == null:
		return
	var now := Time.get_ticks_msec()
	for row in data:
		var nid := int(row[0])
		var m: Node = mirrors.get(nid, null)
		if m == null or not is_instance_valid(m):
			m = main.make_mirror(row)
			if m == null:
				continue
			mirrors[nid] = m
			m.set_meta("nid", nid)
		mirror_seen[nid] = now
		m.net_pos = Vector2(row[1], row[2])
		m.hp = float(row[3])
		m.max_hp = float(row[4])
		if str(row[5]) != "e":
			var was: bool = m.active
			m.mode = str(row[10])
			if int(row[11]) != m.phase:
				var ph := int(row[11])
				m.phase = ph
				if not m.phase_sets.is_empty() and ph >= 2:
					main.boss_phase(m, ph)
			if m is Witch:
				m.alpha = float(row[12])
			if bool(row[9]) and not was:
				m.active = true
				main.boss_intro(m)


## Client hits a mirrored monster: the host applies the damage.
func send_hit(e: Node, dmg: float, kb: Vector2, crit: bool) -> void:
	if e.has_meta("nid"):
		rpc_id(1, "h_hit", int(e.get_meta("nid")), dmg, kb, crit)


func send_status(e: Node, kind: String, power: float) -> void:
	if e.has_meta("nid"):
		rpc_id(1, "h_status", int(e.get_meta("nid")), kind, power)


func _find(nid: int) -> Node:
	for e in main.get_enemies():
		if e.has_meta("nid") and int(e.get_meta("nid")) == nid:
			return e
	return null


@rpc("any_peer", "reliable")
func h_hit(nid: int, dmg: float, kb: Vector2, crit: bool) -> void:
	if not is_host:
		return
	var e := _find(nid)
	if e:
		e.take_hit(clampf(dmg, 0.0, 99999.0), kb, crit)


@rpc("any_peer", "reliable")
func h_status(nid: int, kind: String, power: float) -> void:
	if not is_host:
		return
	var e := _find(nid)
	if e:
		e.apply_status(kind, power)


## Host: a monster died. Every client gets its own loot from its mirror.
func on_killed(e: Node) -> void:
	if active and is_host and e.has_meta("nid"):
		rpc("c_killed", int(e.get_meta("nid")))


@rpc("authority", "reliable")
func c_killed(nid: int) -> void:
	var m: Node = mirrors.get(nid, null)
	mirrors.erase(nid)
	if m and is_instance_valid(m) and not m.is_queued_for_deletion():
		m.set_meta("net_dead", true)
		m.die()


## Client asks the host to spawn a monster (escort ambush, bounty).
func request_spawn(kind: String, pos: Vector2, lvl: int, variant: String, elite: bool, bounty: int, nm: String) -> void:
	rpc_id(1, "h_spawn", kind, pos, lvl, variant, elite, bounty, nm)


@rpc("any_peer", "reliable")
func h_spawn(kind: String, pos: Vector2, lvl: int, variant: String, elite: bool, bounty: int, nm: String) -> void:
	if not is_host or main.map_name != "world" or not Enemy.TYPES.has(kind):
		return
	var e: Enemy = main.spawn_enemy(kind, pos, clampi(lvl, 1, 40), variant)
	if elite:
		e.make_elite()
	if bounty >= 0:
		e.max_hp *= 2.2
		e.hp = e.max_hp
		e.draw_scale = 1.6
		e.display_name = nm.substr(0, 40)
		e.set_meta("bounty", bounty)


# ------------------------------------------------------------------ shared effects
func share_projectile(kind: String, pos: Vector2, vel: Vector2, team: String, dmg: float) -> void:
	if team == "player":
		if is_host:
			rpc("r_proj", kind, pos, vel, "ghost", 0.0, main.map_name)
		else:
			rpc_id(1, "h_proj", kind, pos, vel, main.map_name)
	elif team == "enemy" and is_host:
		rpc("r_proj", kind, pos, vel, "enemy", dmg, main.map_name)


@rpc("any_peer", "unreliable")
func h_proj(kind: String, pos: Vector2, vel: Vector2, map: String) -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	if map == main.map_name:
		main.spawn_projectile(kind, pos, vel, 0.0, "ghost", "")
	for pid in peers:
		if pid != id:
			rpc_id(pid, "r_proj", kind, pos, vel, "ghost", 0.0, map)


@rpc("authority", "unreliable")
func r_proj(kind: String, pos: Vector2, vel: Vector2, team: String, dmg: float, map: String) -> void:
	if map != main.map_name:
		return
	main.spawn_projectile(kind, pos, vel, dmg, team, "")


func share_mark(pos: Vector2, r: float, life: float, col: Color) -> void:
	if active and is_host:
		rpc("c_mark", main.map_name, pos, r, life, col)


@rpc("authority", "unreliable")
func c_mark(map: String, pos: Vector2, r: float, life: float, col: Color) -> void:
	if map == main.map_name:
		main.fx.mark(pos, r, life, col)


func share_area(pos: Vector2, r: float, dmg: float) -> void:
	if active and is_host:
		rpc("c_area", main.map_name, pos, r, dmg)


@rpc("authority", "reliable")
func c_area(map: String, pos: Vector2, r: float, dmg: float) -> void:
	if map == main.map_name and main.player.position.distance_to(pos) < r:
		main.player.take_damage(dmg, main.player.position - pos)


func share_action(a: String) -> void:
	if not active:
		return
	if is_host:
		rpc("r_action", 1, a)
	else:
		rpc_id(1, "h_action", a)


@rpc("any_peer", "unreliable")
func h_action(a: String) -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	_play_action(id, a)
	for pid in peers:
		if pid != id:
			rpc_id(pid, "r_action", id, a)


@rpc("authority", "unreliable")
func r_action(id: int, a: String) -> void:
	_play_action(id, a)


func _play_action(id: int, a: String) -> void:
	var n: Node = remotes.get(id, null)
	if n and is_instance_valid(n):
		main.view.on_remote_action(n, a)


## Client died: wake up next to the host.
func follow_host_after_death() -> void:
	_follow_snap = true
	main.net_goto(host_map, host_pos)


func player_names() -> Array:
	var out := [my_name + (" (Gastgeber)" if is_host else "")]
	for id in peers:
		out.append(str(peers[id]["name"]) + (" (Gastgeber)" if id == 1 else ""))
	return out
