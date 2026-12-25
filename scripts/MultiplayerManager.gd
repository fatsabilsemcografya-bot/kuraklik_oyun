extends Node

## Online Çok Oyunculu (Co-op & Şehir İttifakı) Ağ Yöneticisi
## ENet + WebSocket Oda Kurma/Katılma, Otomatik LAN Oda Tarayıcısı (UDP Broadcast), Canlı 3D Oyuncu Senkronizasyonu, Sohbet ve Yardımlaşma

signal connection_state_changed(is_online: bool, status_text: String)
signal players_roster_changed()
signal remote_transform_received(peer_id: int, pos: Vector3, yaw: float, speed_ratio: float)
signal chat_message_received(peer_id: int, sender_name: String, message: String)
signal co_op_resource_shared(sender_name: String, dw: float, df: float, do_ord: float, reason: String)
signal direct_aid_received(sender_name: String, water_amt: float, food_amt: float, coin_amt: int)
signal lan_rooms_updated(rooms: Dictionary)

const DEFAULT_PORT := 7777
const DISCOVERY_PORT := 7778
const MAX_PLAYERS := 16

var local_player_name: String = "Gezgin"
var active_room_name: String = "Anadolu & Ege İttifakı"
var is_online: bool = false
var is_host: bool = false
var active_port: int = DEFAULT_PORT
var using_websocket: bool = false

# peer_id -> { player_name, char_id, char_name, costume_style, era_index, pos, yaw }
var players: Dictionary = {}

# LAN Otomatik Oda Keşfi
var udp_broadcaster: PacketPeerUDP
var udp_listener: PacketPeerUDP
var discovered_lan_rooms: Dictionary = {} # "ip:port" -> { room_name, host_name, players_count, era_title, ip, port, proto, last_seen }
var broadcast_timer: float = 0.0
var discovery_cleanup_timer: float = 0.0


func _ready() -> void:
	local_player_name = "Oyuncu_%d" % (randi() % 900 + 100)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	if not OS.has_feature("web"): # Tarayıcıda yerel ağ dinlenemez
		_start_lan_listener()


func _start_lan_listener() -> void:
	udp_listener = PacketPeerUDP.new()
	udp_listener.set_broadcast_enabled(true)
	# Aynı bilgisayarda birden fazla istemci test edilebilmesi için hata verirse sessizce geçer
	udp_listener.bind(DISCOVERY_PORT)


func build_local_profile(pos: Vector3 = Vector3.ZERO, yaw: float = 0.0) -> Dictionary:
	var ch := GameData.get_selected_character()
	return {
		"player_name": local_player_name,
		"char_id": str(ch.get("id", "ionian_fisherman")),
		"char_name": str(ch.get("name", "İyonyalı Balıkçı")),
		"costume_style": str(ch.get("costume_style", "ionian_fisherman")),
		"era_index": GameData.current_era_index,
		"pos": pos,
		"yaw": yaw
	}


func host_room(port: int = DEFAULT_PORT, room_title: String = "Kuraklık İttifakı Odası", use_ws: bool = false) -> Dictionary:
	leave_room(true)
	active_port = clampi(port, 1024, 65530)
	active_room_name = room_title.strip_edges() if room_title.strip_edges() != "" else "Kuraklık İttifakı"
	using_websocket = use_ws

	var err: int = OK
	if use_ws:
		var ws_peer := WebSocketMultiplayerPeer.new()
		err = ws_peer.create_server(active_port)
		if err == OK:
			multiplayer.multiplayer_peer = ws_peer
	else:
		var enet_peer := ENetMultiplayerPeer.new()
		err = enet_peer.create_server(active_port, MAX_PLAYERS)
		if err == OK:
			multiplayer.multiplayer_peer = enet_peer

	if err != OK:
		connection_state_changed.emit(false, "Oda kurulamadı (Port %d kullanımda olabilir, kod: %d)." % [active_port, err])
		return {"ok": false, "msg": "Port %d açılamadı (Hata: %d)." % [active_port, err]}

	is_online = true
	is_host = true
	players.clear()
	players[1] = build_local_profile()

	udp_broadcaster = PacketPeerUDP.new()
	udp_broadcaster.set_broadcast_enabled(true)
	udp_broadcaster.set_dest_address("255.255.255.255", DISCOVERY_PORT)

	var proto_lbl := "WebSocket" if use_ws else "ENet"
	var msg := "Oda kuruldu: %s (Port: %d • %s)" % [active_room_name, active_port, proto_lbl]
	connection_state_changed.emit(true, msg)
	players_roster_changed.emit()
	return {"ok": true, "msg": msg}


func join_room(address: String = "127.0.0.1", port: int = DEFAULT_PORT, use_ws: bool = false) -> Dictionary:
	leave_room(true)
	var clean_ip := address.strip_edges()
	if clean_ip == "":
		clean_ip = "127.0.0.1"
	active_port = clampi(port, 1024, 65530)
	using_websocket = use_ws

	var err: int = OK
	if use_ws:
		var ws_peer := WebSocketMultiplayerPeer.new()
		var url := clean_ip if clean_ip.begins_with("ws://") or clean_ip.begins_with("wss://") else ("ws://%s:%d" % [clean_ip, active_port])
		err = ws_peer.create_client(url)
		if err == OK:
			multiplayer.multiplayer_peer = ws_peer
	else:
		var enet_peer := ENetMultiplayerPeer.new()
		err = enet_peer.create_client(clean_ip, active_port)
		if err == OK:
			multiplayer.multiplayer_peer = enet_peer

	if err != OK:
		connection_state_changed.emit(false, "Bağlantı başlatılamadı (%s:%d)." % [clean_ip, active_port])
		return {"ok": false, "msg": "Bağlantı hatası (%d)." % err}

	connection_state_changed.emit(false, "%s:%d adresindeki odaya bağlanılıyor..." % [clean_ip, active_port])
	return {"ok": true, "msg": "%s:%d odaya bağlanılıyor..." % [clean_ip, active_port]}


func leave_room(silent: bool = false) -> void:
	if udp_broadcaster != null:
		udp_broadcaster.close()
		udp_broadcaster = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_online = false
	is_host = false
	players.clear()
	players_roster_changed.emit()
	if not silent:
		connection_state_changed.emit(false, "Çevrimdışı (Tek Oyunculu Mod)")


func refresh_local_character_selection() -> void:
	if not is_online:
		return
	var my_id := multiplayer.get_unique_id()
	var prof := build_local_profile()
	players[my_id] = prof
	_rpc_register_player.rpc(prof)
	players_roster_changed.emit()


func broadcast_local_transform(pos: Vector3, yaw: float, speed_ratio: float) -> void:
	if not is_online or multiplayer.multiplayer_peer == null:
		return
	var my_id := multiplayer.get_unique_id()
	if players.has(my_id):
		players[my_id]["pos"] = pos
		players[my_id]["yaw"] = yaw
	_rpc_sync_transform.rpc(pos, yaw, speed_ratio)


func send_chat_message(msg: String) -> void:
	var clean := msg.strip_edges()
	if clean == "":
		return
	if not is_online:
		chat_message_received.emit(1, local_player_name, clean)
		return
	_rpc_receive_chat.rpc(local_player_name, clean)


func share_coop_progress(dw: float, df: float, do_ord: float, reason: String) -> void:
	if not is_online or (absf(dw) < 0.1 and absf(df) < 0.1 and absf(do_ord) < 0.1):
		return
	_rpc_receive_coop_progress.rpc(local_player_name, dw, df, do_ord, reason)


func send_aid_package(target_peer_id: int, water_amt: float, food_amt: float, coin_amt: int) -> Dictionary:
	if not is_online or not players.has(target_peer_id):
		return {"ok": false, "msg": "Hedef oyuncu bağlı değil."}
	if coin_amt > 0 and GameData.coins < coin_amt:
		return {"ok": false, "msg": "Yeterli sikken yok!"}
	if water_amt > 0.0 and GameData.water <= water_amt + 5.0:
		return {"ok": false, "msg": "Su rezervin çok düşük!"}
	if coin_amt > 0:
		GameData.coins -= coin_amt
		GameData.market_changed.emit()
	if water_amt > 0.0 or food_amt > 0.0:
		GameData.apply_resource_delta(-water_amt, -food_amt, 2.0)
	_rpc_receive_direct_aid.rpc_id(target_peer_id, local_player_name, water_amt, food_amt, coin_amt)
	var t_name: String = str(players[target_peer_id].get("player_name", "Müttefik"))
	return {"ok": true, "msg": "🤝 %s oyuncusuna yardım gönderildi!" % t_name}


func get_local_lan_ips() -> String:
	var ips: Array[String] = []
	for addr in IP.get_local_addresses():
		if addr.begins_with("192.168.") or addr.begins_with("10.") or addr.begins_with("172."):
			ips.append(addr)
	return ", ".join(ips) if not ips.is_empty() else "127.0.0.1"


func _on_connected_to_server() -> void:
	is_online = true
	is_host = false
	var my_id := multiplayer.get_unique_id()
	var prof := build_local_profile()
	players[my_id] = prof
	connection_state_changed.emit(true, "Odaya bağlanıldı! (Oyuncu #%d)" % my_id)
	_rpc_register_player.rpc(prof)
	players_roster_changed.emit()


func _on_connection_failed() -> void:
	leave_room(true)
	connection_state_changed.emit(false, "Sunucuya bağlanılamadı! IP ve Port bilgisini kontrol edin.")


func _on_server_disconnected() -> void:
	leave_room(true)
	connection_state_changed.emit(false, "Oda kurucusu bağlantıyı kapattı.")


func _on_peer_connected(id: int) -> void:
	if is_online:
		var my_prof := build_local_profile()
		_rpc_register_player.rpc_id(id, my_prof)
		if is_host:
			_rpc_sync_room_meta.rpc_id(id, active_room_name)


func _on_peer_disconnected(id: int) -> void:
	if players.has(id):
		var p_name: String = str(players[id].get("player_name", "Oyuncu"))
		players.erase(id)
		players_roster_changed.emit()
		chat_message_received.emit(0, "Sistem", "%s odadan ayrıldı." % p_name)


@rpc("any_peer", "reliable")
func _rpc_register_player(profile: Dictionary) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 0:
		sender_id = multiplayer.get_unique_id()
	var is_new := not players.has(sender_id)
	players[sender_id] = profile
	players_roster_changed.emit()
	if is_new and sender_id != multiplayer.get_unique_id():
		chat_message_received.emit(0, "Sistem", "%s (%s) şehre katıldı!" % [
			str(profile.get("player_name", "Oyuncu")),
			str(profile.get("char_name", "Gezgin"))
		])


@rpc("authority", "reliable")
func _rpc_sync_room_meta(r_name: String) -> void:
	active_room_name = r_name
	connection_state_changed.emit(true, "Bağlı Oda: %s (%d Oyuncu)" % [active_room_name, players.size()])


@rpc("any_peer", "unreliable_ordered")
func _rpc_sync_transform(pos: Vector3, yaw: float, speed_ratio: float) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 0 or sender_id == multiplayer.get_unique_id():
		return
	if players.has(sender_id):
		players[sender_id]["pos"] = pos
		players[sender_id]["yaw"] = yaw
	remote_transform_received.emit(sender_id, pos, yaw, speed_ratio)


@rpc("any_peer", "call_local", "reliable")
func _rpc_receive_chat(sender_name: String, message: String) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 0:
		sender_id = multiplayer.get_unique_id()
	chat_message_received.emit(sender_id, sender_name, message)


@rpc("any_peer", "reliable")
func _rpc_receive_coop_progress(sender_name: String, dw: float, df: float, do_ord: float, reason: String) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id == multiplayer.get_unique_id():
		return
	GameData.apply_resource_delta(dw * 0.55, df * 0.55, do_ord * 0.55)
	co_op_resource_shared.emit(sender_name, dw * 0.55, df * 0.55, do_ord * 0.55, reason)


@rpc("any_peer", "reliable")
func _rpc_receive_direct_aid(sender_name: String, water_amt: float, food_amt: float, coin_amt: int) -> void:
	if coin_amt > 0:
		GameData.coins += coin_amt
		GameData.market_changed.emit()
	if water_amt > 0.0 or food_amt > 0.0:
		GameData.apply_resource_delta(water_amt, food_amt, 3.0)
	direct_aid_received.emit(sender_name, water_amt, food_amt, coin_amt)


func _process(delta: float) -> void:
	# 1. Host ise LAN üzerinde odayı duyur
	if is_online and is_host and udp_broadcaster != null:
		broadcast_timer -= delta
		if broadcast_timer <= 0.0:
			broadcast_timer = 1.6
			var era := GameData.get_current_era()
			var payload := JSON.stringify({
				"magic": "KURAKLIK_V1",
				"room_name": active_room_name,
				"host_name": local_player_name,
				"players_count": players.size(),
				"era_title": str(era.get("number", "I. ÇAĞ")),
				"port": active_port,
				"ws": using_websocket
			})
			udp_broadcaster.put_packet(payload.to_utf8_buffer())

	# 2. LAN'daki açık odaları dinle
	if udp_listener != null and udp_listener.is_bound():
		var changed := false
		while udp_listener.get_available_packet_count() > 0:
			var pkt := udp_listener.get_packet()
			var sender_ip := udp_listener.get_packet_ip()
			var txt := pkt.get_string_from_utf8()
			var parsed = JSON.parse_string(txt)
			if parsed is Dictionary and parsed.get("magic") == "KURAKLIK_V1":
				var r_port := int(parsed.get("port", DEFAULT_PORT))
				if is_host and r_port == active_port and (sender_ip == "127.0.0.1" or get_local_lan_ips().contains(sender_ip)):
					continue
				var key := "%s:%d" % [sender_ip, r_port]
				discovered_lan_rooms[key] = {
					"room_name": str(parsed.get("room_name", "Oda")),
					"host_name": str(parsed.get("host_name", "Kurucu")),
					"players_count": int(parsed.get("players_count", 1)),
					"era_title": str(parsed.get("era_title", "I. ÇAĞ")),
					"ip": sender_ip if sender_ip != "" else "127.0.0.1",
					"port": r_port,
					"ws": bool(parsed.get("ws", false)),
					"last_seen": Time.get_ticks_msec()
				}
				changed = true

		discovery_cleanup_timer -= delta
		if discovery_cleanup_timer <= 0.0:
			discovery_cleanup_timer = 3.0
			var now_ms := Time.get_ticks_msec()
			for k in discovered_lan_rooms.keys():
				if now_ms - int(discovered_lan_rooms[k].get("last_seen", 0)) > 6500:
					discovered_lan_rooms.erase(k)
					changed = true

		if changed:
			lan_rooms_updated.emit(discovered_lan_rooms)
