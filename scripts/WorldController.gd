class_name WorldController
extends Node3D

const CityArchitect3D = preload("res://scripts/CityArchitect3D.gd")
const RemotePlayer3D = preload("res://scripts/RemotePlayer3D.gd")
const ObstacleBuilder = preload("res://scripts/ObstacleBuilder.gd")
const CharacterStories = preload("res://scripts/CharacterStories.gd")
const ExtraStories = preload("res://scripts/ExtraStories.gd")
const CityPaths = preload("res://scripts/CityPaths.gd")
const DayNight = preload("res://scripts/DayNight.gd")
const CustomContent = preload("res://scripts/CustomContent.gd")

## 12 Karaktere Özel Devasa (320x320m) Şehir, Online Çok Oyunculu 3D Senkronizasyon, Hızlı Seyahat ve Pazar/Görev Yöneticisi

signal dialogue_opened(npc_data: Dictionary, quest_step: Dictionary)
signal object_action_completed(title: String, desc: String, deltas: Dictionary)
signal work_requested(title: String, kind: String, steps: Array, done: Callable)
signal talk_opened(npc: NPC3D, step: Dictionary)
signal vendor_opened(vendor: Dictionary)
signal home_chest_opened(chest_node: Interactable3D)
signal market_stall_opened(stall_node: Interactable3D)
signal fishing_spot_opened(spot_node: Interactable3D)
signal farm_station_opened(farm_node: Interactable3D)
signal market_buyer_offer_arrived(offer_data: Dictionary)
signal speech_bubble_triggered(speaker_node: Node3D, speaker_name: String, text: String, duration: float)
signal right_click_menu_opened(target_node: Node3D, screen_pos: Vector2, world_pos: Vector3)
signal hover_entity_updated(entity: Node3D)
signal status_toast(message: String)
signal nearby_prompt_updated(text: String, visible_flag: bool)
signal current_zone_changed(zone_label: String)
signal era_victory_achieved()
signal history_erased(failure_reason: String)

## Bu kadar riskli karar alan karakter tarihten silinir. Her karakterin 3 karar anı vardır.
const MAX_RISKY_DECISIONS := 3
## Riskli kararların zararı bu kadar katlanır.
const RISK_DAMAGE := 1.4

var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D

var stage_container: Node3D
var player: Player3D
var npcs_by_id: Dictionary = {}
var ambient_npcs: Array[NPC3D] = []
var objects_by_id: Dictionary = {}
var remote_players: Dictionary = {} # peer_id -> RemotePlayer3D
var home_chest_node: Interactable3D
var market_stall_node: Interactable3D
var world_refs: Dictionary = {}
var active_theme_id: String = "hittite_palace"
var birds_ring: Node3D = null
var atmosphere_time: float = 0.0
var net_sync_timer: float = 0.0

var active_quests: Array = []
var current_quest_index: int = 0
var mission_running: bool = false
var risky_decisions: int = 0
var activity_progress: int = 0
var activity_ready: bool = false
var collect_markers: Array[Node3D] = []
var vendors: Array[Dictionary] = []
var day_night: DayNight
var dialogue_paused: bool = false
var last_zone_name: String = ""
var ambient_chatter_timer: float = 3.0
var market_offer_timer: float = 9.0
var market_weather_timer: float = 28.0
var prod_cooldown: float = 0.0


func _ready() -> void:
	_setup_environment_and_sun()
	GameData.market_changed.connect(_sync_stall_3d_goods)
	GameData.activity_done.connect(_on_activity_done)
	MultiplayerManager.players_roster_changed.connect(_sync_remote_player_nodes)
	MultiplayerManager.remote_transform_received.connect(_on_remote_transform_received)
	MultiplayerManager.chat_message_received.connect(_on_network_chat_bubble)
	MultiplayerManager.co_op_resource_shared.connect(_on_coop_resource_shared)
	MultiplayerManager.direct_aid_received.connect(_on_direct_aid_received)


func _setup_environment_and_sun() -> void:
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.26, 0.44, 0.68)
	sky_mat.sky_horizon_color = Color(0.88, 0.78, 0.60)
	sky_mat.sky_curve = 0.16
	sky_mat.ground_horizon_color = Color(0.72, 0.62, 0.46)
	sky_mat.ground_bottom_color = Color(0.30, 0.24, 0.16)
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.14
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_energy = 0.78
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.ssao_enabled = false
	env.glow_enabled = false

	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.78, 0.64)
	env.fog_light_energy = 0.92
	env.fog_sun_scatter = 0.22
	env.fog_density = 0.0012
	env.fog_aerial_perspective = 0.42
	env.fog_sky_affect = 0.26

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08

	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "ScorchingSun"
	sun_light.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	sun_light.light_color = Color(1.0, 0.94, 0.84)
	sun_light.light_energy = 1.24
	sun_light.shadow_enabled = true
	sun_light.shadow_blur = 1.4
	sun_light.shadow_bias = 0.04
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 105.0
	add_child(sun_light)

	day_night = DayNight.new()
	add_child(day_night)
	day_night.bind(env, sky_mat, sun_light)
	day_night.phase_changed.connect(_on_night_changed)


func get_active_city_layout() -> Dictionary:
	if world_refs.has("layout"):
		return world_refs["layout"]
	return CityArchitect3D.get_city_layout(active_theme_id)


func _spawn_living_atmosphere() -> void:
	birds_ring = Node3D.new()
	birds_ring.name = "SkyBirdsRing"
	birds_ring.position = Vector3(0.0, 24.0, 0.0)
	stage_container.add_child(birds_ring)

	var bird_mat := CharacterMeshBuilder.make_mat(Color(0.22, 0.20, 0.18), 0.78)
	for i in range(7):
		var b_node := Node3D.new()
		var ang := (TAU / 7.0) * float(i)
		var rad := 28.0 + float(i % 2) * 14.0
		b_node.position = Vector3(cos(ang) * rad, sin(float(i) * 1.3) * 2.5, sin(ang) * rad)
		b_node.rotation.y = -ang
		birds_ring.add_child(b_node)

		for side in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.62, 0.03, 0.18)
			wing.mesh = bm
			wing.material_override = bird_mat
			wing.position = Vector3(side * 0.28, 0.0, 0.0)
			wing.rotation_degrees = Vector3(0.0, 0.0, side * 12.0)
			b_node.add_child(wing)


func _sync_stall_3d_goods() -> void:
	if is_instance_valid(market_stall_node):
		market_stall_node.update_stall_visual_slots(GameData.market_stall_slots)


func load_active_era_mission() -> void:
	mission_running = false
	dialogue_paused = false
	npcs_by_id.clear()
	ambient_npcs.clear()
	objects_by_id.clear()
	remote_players.clear()
	home_chest_node = null
	market_stall_node = null
	last_zone_name = ""
	market_offer_timer = 9.0
	market_weather_timer = 28.0
	prod_cooldown = 0.0
	risky_decisions = 0
	activity_progress = 0
	activity_ready = false
	collect_markers.clear()
	vendors.clear()

	if stage_container != null:
		stage_container.queue_free()

	stage_container = Node3D.new()
	stage_container.name = "CharacterStage3D"
	add_child(stage_container)

	var era := GameData.get_current_era()
	var ch := GameData.get_selected_character()
	var char_id: String = ch.get("id", "ionian_fisherman")
	var roster := GameData.get_civilization_roster(char_id)
	var wp: Dictionary = ch.get("world_profile", {})
	var theme_id: String = wp.get("theme_id", "hittite_palace")
	active_theme_id = theme_id
	GameData.start_mission_stats()

	world_refs = WorldBuilder3D.build_character_world(stage_container, era, ch)
	var layout: Dictionary = world_refs["layout"]
	ObstacleBuilder.build(stage_container, theme_id)
	WorldBuilder3D.apply_irrigation_level(world_refs, 0.5 if GameData.free_mode else 0.0)
	_spawn_living_atmosphere()
	day_night.start_day(
		wp.get("sky_top", era.get("sky_top", Color(0.46, 0.36, 0.20))),
		wp.get("sky_horizon", era.get("sky_horizon", Color(0.82, 0.68, 0.46))),
		era.get("sun_color", Color(1.0, 0.92, 0.76))
	)

	var candidates: Array[Node3D] = []
	var soc_c: Vector3 = layout["social"]
	var home_c: Vector3 = layout["home"]
	var work_c: Vector3 = layout["work"]
	var mkt_c: Vector3 = layout["market"]
	var basin_c: Vector3 = layout["basin"]
	var farm_c: Vector3 = layout["farm"]
	var fish_c: Vector3 = layout["fishing"]

	# 1. Ana görev kişileri: çiftçi tarlada, din/bilim insanı meydanda, muhafız şehir merkezinde
	var base_npcs: Dictionary = era.get("npcs", {})
	var spacious_npc_positions := {
		"npc_farmer": farm_c + Vector3(-5.0, 0.0, 11.5),
		"npc_priest": soc_c + Vector3(3.5, 0.0, -6.8),
		"npc_warrior": Vector3(7.5, 0.0, 6.5)
	}
	var roster_keys := {
		"npc_farmer": "farmer",
		"npc_priest": "priest",
		"npc_warrior": "warrior"
	}

	for nid in base_npcs.keys():
		var npc_cfg: Dictionary = (base_npcs[nid] as Dictionary).duplicate()
		var r_key: String = roster_keys.get(nid, "farmer")
		var civ_person: Dictionary = roster.get(r_key, {})
		npc_cfg["name"] = civ_person.get("name", npc_cfg.get("name", "Köylü"))
		npc_cfg["role_title"] = "%s • %s" % [roster.get("civ_title", ""), civ_person.get("role", "Toplum Üyesi")]
		npc_cfg["pos"] = spacious_npc_positions.get(nid, soc_c)

		var npc := NPC3D.new()
		npc.name = nid
		stage_container.add_child(npc)
		npc.setup(nid, npc_cfg, false, theme_id)
		npcs_by_id[nid] = npc
		candidates.append(npc)

	# 1b. Ek görev kişileri: tüccar pazarda, usta iş sahasında, mahalle büyüğü evlerin arasında
	var modern: bool = era.get("id", "") == "era_4_modern"
	var elder_style: String = (base_npcs.get("npc_priest", {}) as Dictionary).get("costume_style", "antiquity_priest")
	var extra_people: Array = []
	var extra_spots := [mkt_c + Vector3(3.6, 0.0, -0.6), work_c + Vector3(4.5, 0.0, -6.5), home_c + Vector3(-5.5, 0.0, -6.0)]
	var extra_styles := ["modern_farmer" if modern else "villager_merchant", "modern_warrior" if modern else "villager_artisan", elder_style]
	var people: Array = roster.get("villagers", [])
	for i in range(3):
		var who: Dictionary = people[ExtraStories.PEOPLE_VILLAGER_INDEX[i]]
		extra_people.append(who)
		var x_npc := NPC3D.new()
		x_npc.name = ExtraStories.PEOPLE_IDS[i]
		stage_container.add_child(x_npc)
		x_npc.setup(ExtraStories.PEOPLE_IDS[i], {
			"name": who["name"], "role_title": "%s • %s" % [layout.get("city_name", ""), who["role"]],
			"costume_style": extra_styles[i], "pos": extra_spots[i], "yaw": 180.0,
			"bio_note": "%s. Kuraklıkta senin kararını bekleyen bir şehirli." % who["role"]
		}, false, theme_id)
		npcs_by_id[x_npc.npc_id] = x_npc
		candidates.append(x_npc)

	# 1c. Pazar esnafı: her tezgâhın başında bir satıcı
	var traders: Array = ExtraStories.get_data(char_id).get("esnaf", [])
	var trader_styles := ["modern_farmer", "modern_priest", "modern_warrior"] if modern else ["villager_merchant", "villager_artisan", "villager_water_carrier"]
	for i in range(mini(traders.size(), WorldBuilder3D.MARKET_STALLS.size())):
		var stall: Dictionary = WorldBuilder3D.MARKET_STALLS[i]
		var trade: String = traders[i][1]
		var info: Dictionary = ExtraStories.TRADES[trade]
		var v_yaw := float(stall["rot"])
		var seller := NPC3D.new()
		seller.name = "satici_%d" % i
		stage_container.add_child(seller)
		seller.setup(seller.name, {
			"name": traders[i][0], "role_title": info["unvan"], "costume_style": trader_styles[i % 3], "yaw": v_yaw,
			"pos": mkt_c + stall["pos"] + Vector3(0.0, 0.0, -1.15).rotated(Vector3.UP, deg_to_rad(v_yaw)),
			"lines": info["soz"], "bio_note": "%s sahibi. Yanına gidip sohbet edebilir, alışveriş yapabilirsin." % info["unvan"]
		}, true, theme_id)
		seller.set_meta("satici", i)
		var street: Array = CharacterStories.get_story(char_id).get("sokak", [])
		var talk: Array = (info["soz"] as Array).duplicate()
		talk.append(info["haber"])
		if not street.is_empty():
			talk.append(street[i % street.size()])
		vendors.append({
			"title": info["unvan"], "job": layout.get("city_name", "Çarşı"), "name": traders[i][0], "lines": talk,
			"goods": ExtraStories.goods_for(trade, GameData.current_era_index), "style": seller.costume_style,
			"variety": seller.look_id(), "mood": absi(hash(traders[i][0])) % 3
		})
		ambient_npcs.append(seller)
		candidates.append(seller)

	for lamp in [mkt_c + Vector3(1.2, 3.8, 0.4), mkt_c + Vector3(6.0, 3.0, 0.0), mkt_c + Vector3(-6.0, 3.0, 0.0), home_c + Vector3(0, 3.6, -4), soc_c + Vector3(-5, 4, 0), work_c + Vector3(4, 4, 2), basin_c + Vector3(3, 4, 4)]:
		day_night.add_lamp(stage_container, lamp + Vector3(0, WorldBuilder3D.sample_height(lamp.x, lamp.z, theme_id), 0))

	# 2. Büyük Şehir Bulvarlarında, Pazarda ve Mahallelerde Dolaşan 12 Şehir Sakini
	_spawn_moving_city_population(era, roster, theme_id, layout, candidates)

	# 3. Karaktere Özgü Şehir Bölgelerindeki Etkileşim Yapıları
	var prod_def := GameData.get_item_def(roster.get("specialty_item", "salted_fish"))
	var char_structures := {
		"work_site": {
			"label": wp.get("work_title", "Çalışma Alanı İş Noktası"),
			"desc": "Karakterinin kuraklığa karşı yürüttüğü ana mühendislik ve üretim sahası.",
			"type": wp.get("work_struct_type", "urartu_quarry_canal"),
			"pos": work_c + Vector3(3.2, 0.0, 0.5)
		},
		"production_bench": {
			"label": "Üretim Tezgâhı (%s)" % prod_def.get("name", "Ürün"),
			"desc": "Pazarda satmak veya depolamak için yeni ürün üretir.",
			"type": "production_bench",
			"pos": work_c + Vector3(5.5, 0.0, 7.2)
		},
		"fishing_spot": {
			"label": "Balık Tutma İskelesi",
			"desc": "Fare ve klavye ile olta atıp taze balık yakalayabileceğin su kıyısı iskelesi.",
			"type": "fishing_spot",
			"pos": fish_c
		},
		"farm_plot_station": {
			"label": "Tarla İşleme ve Ekim Sahası",
			"desc": "Kuraklığa uygun ürün seçip ekim, sulama ve hasat yapabileceğin tarla alanı.",
			"type": "farm_plot_station",
			"pos": farm_c + Vector3(0.0, 0.0, 10.5)
		},
		"player_market_stall": {
			"label": "Kişisel Pazar Tezgâhın (%s)" % layout.get("city_name", "Büyük Çarşı"),
			"desc": "İstediğin fiyattan ürün koyup gelen müşterilerle pazarlık yapabileceğin satış tezgâhı.",
			"type": "market_stall",
			"pos": mkt_c + Vector3(-1.8, 0.0, 1.2)
		},
		"water_basin": {
			"label": wp.get("basin_title", "Merkez Su Sarnıcı ve Savak Kapısı"),
			"desc": "Büyük şehrin su şebekesini ve tarım kuşağını besleyen ana su sarnıcı.",
			"type": "central_sluice",
			"pos": basin_c
		},
		"home_chest": {
			"label": "Ev Sandığı (%s)" % wp.get("home_title", "Konut"),
			"desc": "Konaklama avlusundaki 4x4 gridli kişisel erzak ve ev stoğu sandığın.",
			"type": "home_chest",
			"pos": home_c + Vector3(4.5, 0.0, -2.5)
		}
	}

	for sid in char_structures.keys():
		var obj := Interactable3D.new()
		obj.name = sid
		stage_container.add_child(obj)
		obj.setup(sid, char_structures[sid], world_refs["mat_stone"], world_refs["mat_water"], theme_id)
		objects_by_id[sid] = obj
		candidates.append(obj)
		if sid == "home_chest":
			home_chest_node = obj
		elif sid == "player_market_stall":
			market_stall_node = obj

	# 3b. Test Ekranında Eklenen Özel İçerikler (data/ozel_eklemeler.json)
	for custom_node in CustomContent.spawn_for_character(stage_container, char_id, theme_id, world_refs):
		if custom_node is NPC3D:
			ambient_npcs.append(custom_node)
		if custom_node is NPC3D or custom_node is Interactable3D:
			candidates.append(custom_node)

	# 4. Oyuncuyu Karakterin Kendi Konaklama Avlusunda Başlat
	player = Player3D.new()
	player.name = "Player3D"
	var spawn_xz := home_c + Vector3(0.0, 0.0, -6.5)
	var start_y := WorldBuilder3D.sample_height(spawn_xz.x, spawn_xz.z, theme_id)
	player.position = Vector3(spawn_xz.x, start_y + 0.15, spawn_xz.z)
	player.city_bounds_limit = float(layout.get("bounds", 114.0))
	stage_container.add_child(player)
	player.setup_player(ch, theme_id)
	if player.rig:
		player.rig.rotation.y = PI
	day_night.add_lamp(player, Vector3(0.6, 2.4, 0.4), 9.0)
	player.set_interact_candidates(candidates)
	player.interaction_requested.connect(_on_player_interaction_requested)
	player.right_click_requested.connect(func(t: Node3D, sp: Vector2, wpos: Vector3): right_click_menu_opened.emit(t, sp, wpos))
	player.hovered_entity_changed.connect(func(ent: Node3D): hover_entity_updated.emit(ent))
	player.nearby_target_changed.connect(func(txt: String, ok: bool): nearby_prompt_updated.emit(txt, ok))

	# 5. Online Çok Oyunculu Mod Aktifse Karakter Seçimini Bildir ve Diğer Oyuncuları 3D Sahneye Yerleştir
	MultiplayerManager.refresh_local_character_selection()
	_sync_remote_player_nodes()

	active_quests.clear()
	var quest_defs: Array = [] if GameData.free_mode else ExtraStories.weave(char_id, CharacterStories.arrange_quests(char_id, ch.get("quests", [])), extra_people)
	for raw_q in quest_defs:
		var q_copy: Dictionary = (raw_q as Dictionary).duplicate(true)
		q_copy["hud_hint"] = GameData.localize_text_for_civilization(str(q_copy.get("hud_hint", "")), char_id)
		match str(q_copy.get("target", "")):
			"npc_farmer": q_copy["hud_hint"] = "%s tarlada seni bekliyor. Yanına git ve kararını ver." % npcs_by_id["npc_farmer"].npc_name
			"npc_warrior": q_copy["hud_hint"] = "%s şehir merkezindeki kavşakta nöbette. Yanına git ve kararını ver." % npcs_by_id["npc_warrior"].npc_name
			"npc_priest": q_copy["hud_hint"] = "%s toplumsal meydanda seni bekliyor. Yanına git ve kararını ver." % npcs_by_id["npc_priest"].npc_name
		if q_copy.has("prompt"):
			q_copy["prompt"] = GameData.localize_text_for_civilization(str(q_copy.get("prompt", "")), char_id)
		active_quests.append(q_copy)

	current_quest_index = 0
	mission_running = true
	var city_paths := CityPaths.new()
	city_paths.build(stage_container, theme_id)
	player.paths = city_paths

	_refresh_quest_markers()
	_update_player_zone_indicator()
	_sync_stall_3d_goods()
	GameData.stats_changed.emit(GameData.water, GameData.food, GameData.social_order, GameData.drought_time_left)


func fast_travel_to_zone(zone_key: String) -> void:
	if player == null or not mission_running or dialogue_paused:
		return
	var layout := get_active_city_layout()
	if not layout.has(zone_key):
		return
	var target: Vector3 = layout[zone_key]
	var offset := Vector3(0.0, 0.0, -6.0) if zone_key == "home" else Vector3(0.0, 0.0, 5.5)
	if zone_key == "work":
		offset = Vector3(7.5, 0.0, 0.0)
	var dest := target + offset
	dest.y = WorldBuilder3D.sample_height(dest.x, dest.z, active_theme_id) + 0.18
	player.cancel_click_navigation()
	player.global_position = dest
	player.velocity = Vector3.ZERO
	_update_player_zone_indicator()
	var z_titles := {
		"home": "🏠 Konaklama Mahallesi",
		"work": "⚒ Çalışma Sahası",
		"market": "⚖ Büyük Pazar Meydanı",
		"social": "🏛 Toplumsal Meydan",
		"basin": "💧 Ana Su Sarnıcı",
		"farm": "🌾 Tarım Parselleri"
	}
	status_toast.emit("⚡ Hızlı Seyahat: %s bölgesine ulaştın." % str(z_titles.get(zone_key, "Bölge")))


# =============================================================================
# ONLINE ÇOK OYUNCULU 3D OYUNCU DÜĞÜMLERİ VE CO-OP SENKRONİZASYON
# =============================================================================
func _sync_remote_player_nodes() -> void:
	if stage_container == null:
		return
	var my_id := multiplayer.get_unique_id() if MultiplayerManager.is_online and multiplayer.multiplayer_peer != null else 1

	# Odadan ayrılan oyuncuları temizle
	for existing_id in remote_players.keys():
		if not MultiplayerManager.is_online or not MultiplayerManager.players.has(existing_id) or existing_id == my_id:
			var old_node: Node3D = remote_players[existing_id]
			if is_instance_valid(old_node):
				old_node.queue_free()
			remote_players.erase(existing_id)

	if not MultiplayerManager.is_online:
		return

	# Odadaki tüm diğer oyuncuları 3D şehirde oluştur veya güncelle
	for pid in MultiplayerManager.players.keys():
		var peer_id := int(pid)
		if peer_id == my_id:
			continue
		var info: Dictionary = MultiplayerManager.players[peer_id]
		if remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id]):
			(remote_players[peer_id] as RemotePlayer3D).apply_profile(info)
		else:
			var rp := RemotePlayer3D.new()
			rp.name = "RemotePlayer_%d" % peer_id
			stage_container.add_child(rp)
			var home_c: Vector3 = get_active_city_layout().get("home", Vector3(0, 0, 25))
			if info.get("pos", Vector3.ZERO) == Vector3.ZERO:
				var sy := WorldBuilder3D.sample_height(home_c.x + 3.0, home_c.z - 6.0, active_theme_id)
				info["pos"] = Vector3(home_c.x + 3.0, sy, home_c.z - 6.0)
			rp.setup_remote_player(peer_id, info)
			remote_players[peer_id] = rp


func _on_remote_transform_received(peer_id: int, pos: Vector3, yaw: float, speed_ratio: float) -> void:
	if remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id]):
		(remote_players[peer_id] as RemotePlayer3D).update_network_state(pos, yaw, speed_ratio)


func _on_network_chat_bubble(peer_id: int, sender_name: String, message: String) -> void:
	if not mission_running or peer_id <= 0:
		return
	var my_id := multiplayer.get_unique_id() if MultiplayerManager.is_online and multiplayer.multiplayer_peer != null else 1
	if peer_id == my_id and is_instance_valid(player):
		speech_bubble_triggered.emit(player, sender_name, message, 5.5)
	elif remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id]):
		speech_bubble_triggered.emit(remote_players[peer_id], sender_name, message, 6.0)


func _on_coop_resource_shared(sender_name: String, dw: float, _df: float, _do_ord: float, reason: String) -> void:
	if mission_running:
		status_toast.emit("🌐 İttifak Katkısı (%s — %s): +%.0f Ortak Destek!" % [sender_name, reason, maxf(dw, 5.0)])


func _on_direct_aid_received(sender_name: String, water_amt: float, food_amt: float, coin_amt: int) -> void:
	status_toast.emit("🤝 %s sana destek gönderdi! (+%.0f Su, +%.0f Gıda, +%d Sikke)" % [sender_name, water_amt, food_amt, coin_amt])


func _spawn_moving_city_population(era: Dictionary, roster: Dictionary, theme_id: String, layout: Dictionary, candidates: Array[Node3D]) -> void:
	var era_id: String = era.get("id", "era_1_antiquity")
	var style_worker := "antiquity_farmer"
	var style_guard := "antiquity_warrior"
	var style_elder := "antiquity_priest"

	match era_id:
		"era_2_medieval":
			style_worker = "medieval_farmer"
			style_guard = "medieval_warrior"
			style_elder = "medieval_priest"
		"era_3_early_modern":
			style_worker = "early_modern_farmer"
			style_guard = "early_modern_warrior"
			style_elder = "early_modern_priest"
		"era_4_modern":
			style_worker = "modern_farmer"
			style_guard = "modern_warrior"
			style_elder = "modern_priest"

	var style_carrier := "modern_priest" if era_id == "era_4_modern" else "villager_water_carrier"
	var style_trader := "modern_farmer" if era_id == "era_4_modern" else "villager_merchant"
	var style_artisan := "modern_warrior" if era_id == "era_4_modern" else "villager_artisan"
	var home_c: Vector3 = layout["home"]
	var work_c: Vector3 = layout["work"]
	var mkt_c: Vector3 = layout["market"]
	var soc_c: Vector3 = layout["social"]
	var basin_c: Vector3 = layout["basin"]
	var farm_c: Vector3 = layout["farm"]
	var hub := Vector3(0.0, 0.0, 0.0)

	var civ_villagers: Array = roster.get("villagers", [])
	var street_lines: Array = CharacterStories.get_story(str(GameData.get_selected_character().get("id", ""))).get("sokak", [])
	var route_templates := [
		{
			"costume_style": style_carrier,
			"pos": home_c.lerp(hub, 0.35),
			"walk_speed": 2.9,
			"waypoints": [home_c + Vector3(-4, 0, -6), hub, mkt_c + Vector3(3, 0, 3), basin_c + Vector3(2, 0, 4)],
			"lines": ["Testideki her damla çok kıymetli!", "Büyük şehrimizin su kemerleri ve sarnıçları bizi ayakta tutuyor."]
		},
		{
			"costume_style": style_trader,
			"pos": mkt_c + Vector3(4.0, 0.0, -2.5),
			"walk_speed": 2.4,
			"waypoints": [mkt_c + Vector3(5, 0, -4), mkt_c + Vector3(-5, 0, 4), mkt_c + Vector3(4, 0, 5), mkt_c + Vector3(-4, 0, -3)],
			"lines": ["Pazar tezgâhına ürün koyarsan hemen teklif veririm!", "Terazimiz doğru tartar, sıkı pazarlık severim."]
		},
		{
			"costume_style": style_artisan,
			"pos": work_c.lerp(mkt_c, 0.4),
			"walk_speed": 3.0,
			"waypoints": [work_c + Vector3(6, 0, 3), hub, mkt_c + Vector3(-4, 0, 2), work_c + Vector3(5, 0, -4)],
			"lines": ["Çalışma sahasındaki üretim tezgâhından yeni mal üretebilirsin!", "Sağ üstteki şehir radarından bölgelere hızlı seyahat edebilirsin."]
		},
		{
			"costume_style": style_worker,
			"pos": farm_c + Vector3(-2.0, 0.0, 8.0),
			"walk_speed": 2.4,
			"waypoints": [farm_c + Vector3(-6, 0, 8), farm_c + Vector3(6, 0, 8), basin_c + Vector3(3, 0, 5), farm_c + Vector3(0, 0, -8)],
			"lines": ["Su kanalı bir açılsa bu geniş şehir tarlaları hemen yeşerecek!", "Kuraklık uzadıkça tohum ve balık fiyatları artıyor."]
		},
		{
			"costume_style": style_guard,
			"pos": hub + Vector3(5.0, 0.0, 5.0),
			"walk_speed": 3.1,
			"waypoints": [hub + Vector3(6, 0, 6), soc_c + Vector3(-8, 0, 0), mkt_c + Vector3(6, 0, 0), hub + Vector3(-6, 0, -6)],
			"lines": ["Büyük şehir surlarımız da su sarnıçlarımız da güvencemiz altında.", "Online modda müttefiklerinle birlikte şehri kuraklıktan kurtarabilirsin!"]
		},
		{
			"costume_style": style_elder,
			"pos": home_c + Vector3(-6.5, 0.0, -5.5),
			"walk_speed": 2.0,
			"waypoints": [home_c + Vector3(-8, 0, -6), home_c + Vector3(8, 0, -6), home_c.lerp(mkt_c, 0.5), home_c + Vector3(0, 0, -9)],
			"lines": ["Konaklama mahallemiz büyüdü; evinin önündeki sandığa erzak depola.", "Adil ticaret toplumsal düzenimizi güçlendirir."]
		},
		{
			"costume_style": style_trader,
			"pos": soc_c.lerp(mkt_c, 0.45),
			"walk_speed": 2.8,
			"waypoints": [soc_c + Vector3(-7, 0, 3), mkt_c + Vector3(5, 0, 2), hub, soc_c + Vector3(-6, 0, -5)],
			"lines": ["Tezgâhına balık veya amfora koyduğun an müşteri bulursun!", "Pazarlıkta orta yolu bulursan herkes kazanır."]
		},
		{
			"costume_style": style_carrier,
			"pos": basin_c.lerp(hub, 0.5),
			"walk_speed": 2.8,
			"waypoints": [basin_c + Vector3(-4, 0, 4), hub + Vector3(-3, 0, -4), mkt_c + Vector3(0, 0, -6), basin_c + Vector3(4, 0, 4)],
			"lines": ["Kuzey sarnıcından çarşıya su taşıyorum.", "Şehrin her mahallesi su kemerlerine bakıyor."]
		},
		{
			"costume_style": style_guard,
			"pos": Vector3(0.0, 0.0, -76.0),
			"walk_speed": 2.9,
			"waypoints": [Vector3(-8, 0, -82), Vector3(8, 0, -82), basin_c + Vector3(0, 0, -5), Vector3(0, 0, -70)],
			"lines": ["Kuzey Şehir Kapısı nöbetindeyim; kervanlar susuz geliyor.", "Surların ardındaki tüm köyler bizim kararlarımızı bekliyor."]
		},
		{
			"costume_style": style_worker,
			"pos": work_c + Vector3(8.0, 0.0, -6.0),
			"walk_speed": 2.5,
			"waypoints": [work_c + Vector3(8, 0, -8), work_c + Vector3(8, 0, 8), hub + Vector3(-8, 0, 0), work_c + Vector3(4, 0, -5)],
			"lines": ["Üretim sahasında gece gündüz çalışıyoruz.", "Online odaya katılan dostlarınla kaynak paylaşabilirsin."]
		},
		{
			"costume_style": style_carrier,
			"shopper": "Sepetli Müşteri",
			"pos": mkt_c + Vector3(4.2, 0.0, 2.6),
			"walk_speed": 1.7,
			"waypoints": [mkt_c + Vector3(4.6, 0, 3.0), mkt_c + Vector3(4.2, 0, -2.8), mkt_c + Vector3(-3.8, 0, -3.2)],
			"lines": ["Balık da pahalı, ekmek de... Pazarlık şart!", "Su tezgâhının önü hep kalabalık."]
		},
		{
			"costume_style": style_worker,
			"shopper": "Pazarlıkçı Müşteri",
			"pos": mkt_c + Vector3(-4.0, 0.0, 2.8),
			"walk_speed": 1.7,
			"waypoints": [mkt_c + Vector3(-4.4, 0, 2.6), mkt_c + Vector3(0.6, 0, 5.8), mkt_c + Vector3(4.4, 0, 2.4)],
			"lines": ["Her satıcının huyu başka; birine övgü söker, öbürüne söz.", "Dün bu fiyat değildi!"]
		},
		{
			"costume_style": style_elder,
			"shopper": "Meraklı Yolcu",
			"pos": mkt_c + Vector3(0.6, 0.0, -5.6),
			"walk_speed": 1.7,
			"waypoints": [mkt_c + Vector3(0.6, 0, -5.8), mkt_c + Vector3(-4.2, 0, -2.8), mkt_c + Vector3(3.6, 0, -3.4)],
			"lines": ["Uzak yoldan geldim, bu pazarın ünü bize kadar ulaştı.", "Alet tezgâhında çağın yeniliği satılıyormuş."]
		}
	]

	for idx in range(route_templates.size()):
		var tpl: Dictionary = route_templates[idx]
		var civ_v: Dictionary = civ_villagers[idx % max(1, civ_villagers.size())] if not civ_villagers.is_empty() else {"name": "Şehir Sakini", "role": "Yurttaş"}
		var suffix := "" if idx < civ_villagers.size() else " (Lonca)"
		tpl["name"] = str(tpl.get("shopper", str(civ_v["name"]) + suffix))
		if not street_lines.is_empty() and not tpl.has("shopper"):
			# Her sakin, bu şehre özgü farklı bir konuşma ile başlar
			tpl["lines"] = [street_lines[idx % street_lines.size()], tpl["lines"][idx % 2]]
		tpl["role_title"] = "%s • %s" % [layout.get("city_name", roster.get("civ_title", "")), "Pazar Müşterisi" if tpl.has("shopper") else civ_v["role"]]
		tpl["bio_note"] = "%s büyük şehrinde yaşayan ve caddeleri dolaşan dönem insanı." % layout.get("city_name", "Şehir")

		var v_npc := NPC3D.new()
		v_npc.name = "villager_npc_%d" % idx
		stage_container.add_child(v_npc)
		v_npc.setup(v_npc.name, tpl, true, theme_id)
		ambient_npcs.append(v_npc)
		candidates.append(v_npc)


func command_player_walk_to(world_pos: Vector3, target_ent: Node3D = null) -> void:
	if player and not dialogue_paused:
		player.command_walk_to_point(world_pos, target_ent)


func set_chest_lid_visual(open_state: bool) -> void:
	if is_instance_valid(home_chest_node):
		home_chest_node.set_chest_open(open_state)


func _update_player_zone_indicator() -> void:
	if player == null:
		return
	var p := player.global_position
	var layout := get_active_city_layout()
	var city_title: String = str(layout.get("city_name", "Büyük Şehir"))
	var wp: Dictionary = GameData.get_selected_character().get("world_profile", {})
	var z_name := "🏛 %s — MERKEZ BULVARLAR" % city_title.to_upper()

	if p.distance_to(layout["home"]) <= 18.0:
		z_name = "🏠 %s • %s" % [city_title, wp.get("home_title", "Konaklama Mahallesi")]
	elif p.distance_to(layout["work"]) <= 19.0:
		z_name = "⚒ %s • %s" % [city_title, wp.get("work_title", "Çalışma Sahası")]
	elif p.distance_to(layout["market"]) <= 17.5:
		z_name = "⚖ %s • BÜYÜK PAZAR VE TİCARET MEYDANI" % city_title
	elif p.distance_to(layout["social"]) <= 19.5:
		z_name = "🏛 %s • %s" % [city_title, wp.get("social_title", "Toplumsal Meydan")]
	elif p.distance_to(layout["basin"]) <= 17.0:
		z_name = "💧 %s • %s" % [city_title, wp.get("basin_title", "Ana Su Sarnıcı")]
	elif p.distance_to(layout["farm"]) <= 18.0:
		z_name = "🌾 %s • TERASLI TARIM PARSELLERİ" % city_title

	if z_name != last_zone_name:
		last_zone_name = z_name
		current_zone_changed.emit(z_name)


func trigger_player_interact_from_ui() -> void:
	if player and not dialogue_paused and mission_running:
		player.try_interact()


func set_dialogue_pause(paused: bool) -> void:
	dialogue_paused = paused
	if player:
		player.controls_locked = paused


func request_instant_buyer_for_stall() -> void:
	if not GameData.has_listed_stall_items() or ambient_npcs.is_empty():
		return
	var buyer: NPC3D = ambient_npcs[randi() % ambient_npcs.size()]
	var offer := GameData.generate_random_buyer_offer(buyer.npc_name, buyer.role_title)
	if not offer.is_empty():
		speech_bubble_triggered.emit(buyer, buyer.npc_name, offer["pitch"], 5.0)
		market_buyer_offer_arrived.emit(offer)


func _process(delta: float) -> void:
	if not mission_running:
		return

	atmosphere_time += delta
	if is_instance_valid(birds_ring):
		birds_ring.rotation.y += delta * 0.09
		for idx in range(birds_ring.get_child_count()):
			var b := birds_ring.get_child(idx)
			var flap := sin(atmosphere_time * 5.2 + float(idx) * 1.4) * 20.0
			if b.get_child_count() >= 2:
				b.get_child(0).rotation_degrees.z = -12.0 - flap
				b.get_child(1).rotation_degrees.z = 12.0 + flap

	# Online Çok Oyunculu 20 Hz Gerçek Zamanlı Pozisyon Yayını
	if MultiplayerManager.is_online and player != null:
		net_sync_timer -= delta
		if net_sync_timer <= 0.0:
			net_sync_timer = 0.05
			var spd := Vector2(player.velocity.x, player.velocity.z).length() / maxf(player.walk_speed, 1.0)
			var yaw := player.rig.rotation.y if player.rig else 0.0
			MultiplayerManager.broadcast_local_transform(player.global_position, yaw, spd)

	if prod_cooldown > 0.0:
		prod_cooldown -= delta

	if not dialogue_paused:
		day_night.advance(delta)
		_check_collect_markers()
	_update_player_zone_indicator()

	if player and not dialogue_paused:
		ambient_chatter_timer -= delta
		if ambient_chatter_timer <= 0.0:
			ambient_chatter_timer = 5.2
			for anpc in ambient_npcs:
				if is_instance_valid(anpc) and anpc.visible and anpc.bubble_cooldown <= 0.0:
					if player.global_position.distance_to(anpc.global_position) < 9.5:
						anpc.bubble_cooldown = 15.0
						speech_bubble_triggered.emit(anpc, anpc.npc_name, anpc.get_random_ambient_line(), 4.2)
						break

		market_weather_timer -= delta
		if market_weather_timer <= 0.0:
			market_weather_timer = 30.0
			var cond := GameData.advance_market_weather()
			status_toast.emit("📈 PAZAR HABERİ: %s" % cond.get("title", ""))

		if GameData.has_listed_stall_items():
			market_offer_timer -= delta
			if market_offer_timer <= 0.0:
				market_offer_timer = 11.5
				request_instant_buyer_for_stall()

	if dialogue_paused:
		return

	if activity_ready:
		_complete_activity()
		return

	if GameData.tick_farm(delta):
		status_toast.emit("🌾 Tarladaki ekin olgunlaştı! Hasat edebilirsin.")
		WorldBuilder3D.apply_irrigation_level(world_refs, maxf(0.55, float(current_quest_index) / maxf(float(active_quests.size()), 1.0)))

	if GameData.free_mode:
		return

	var era := GameData.get_current_era()
	var drains: Dictionary = era.get("drain_rates", {"water": 0.42, "food": 0.36, "order": 0.25})
	var relief_factor := 1.0 - (float(current_quest_index) / maxf(float(active_quests.size()), 1.0)) * 0.42
	var stock_info := GameData.get_home_stockpile_summary()
	var stock_factor := 1.0 - float(stock_info.get("drain_reduction", 0.0))
	var final_drain := relief_factor * stock_factor

	GameData.water = clampf(GameData.water - float(drains["water"]) * final_drain * day_night.drain_factor() * delta, 0.0, 100.0)
	GameData.food = clampf(GameData.food - float(drains["food"]) * final_drain * delta, 0.0, 100.0)
	GameData.social_order = clampf(GameData.social_order - float(drains["order"]) * final_drain * delta, 0.0, 100.0)
	GameData.drought_time_left = maxf(GameData.drought_time_left - delta, 0.0)

	GameData.stats_changed.emit(GameData.water, GameData.food, GameData.social_order, GameData.drought_time_left)
	_check_extinction_conditions()


func _check_extinction_conditions() -> void:
	if not mission_running or GameData.free_mode:
		return

	if GameData.water <= 0.01:
		_trigger_history_erased("SU REZERVLERİ TAMAMEN TÜKENDİ! Kuruyan sarnıçlar ve su kaynakları nedeniyle şehir terk edildi.")
	elif GameData.food <= 0.01:
		_trigger_history_erased("TAHIL VE GIDA STOKLARI TÜKENDİ! Tohumlukların bile tükenmesiyle büyük kıtlık şehri çökertti.")
	elif GameData.social_order <= 0.01:
		_trigger_history_erased("TOPLUMSAL DÜZEN ÇÖKTÜ! Su ve erzak adaletsizliği büyük isyanlara ve dağılmaya yol açtı.")
	elif GameData.drought_time_left <= 0.01:
		_trigger_history_erased("MEGA KURAKLIK ZİRVEYE ULAŞTI! Su altyapısı zamanında tamamlanamadığı için şehir kumlara gömüldü.")


func _trigger_history_erased(reason: String) -> void:
	mission_running = false
	set_dialogue_pause(true)
	GameData.mark_current_character_erased()
	history_erased.emit(reason)


func _on_player_interaction_requested(target_node: Node3D) -> void:
	if not mission_running or dialogue_paused:
		return

	if target_node is Interactable3D:
		var inter := target_node as Interactable3D
		if inter.action_id == "home_chest":
			if inter == home_chest_node:
				inter.set_chest_open(true)
			home_chest_opened.emit(inter)
			return
		elif inter.action_id == "player_market_stall":
			market_stall_opened.emit(inter)
			return
		elif inter.action_id == "fishing_spot":
			fishing_spot_opened.emit(inter)
			return
		elif inter.action_id == "farm_plot_station":
			farm_station_opened.emit(inter)
			return
		elif inter.action_id == "production_bench":
			if prod_cooldown > 0.0:
				status_toast.emit("⏳ Yeni üretim için %.0f saniye bekle." % ceil(prod_cooldown))
			else:
				_start_production()
			return
		elif inter.has_meta("custom_id"):
			speech_bubble_triggered.emit(inter, inter.display_label, inter.inspect_desc, 4.5)
			return

	if target_node.has_meta("satici"):
		(target_node as NPC3D).face_towards(player.global_position)
		vendor_opened.emit(vendors[int(target_node.get_meta("satici"))])
		return

	if GameData.free_mode:
		if target_node is Interactable3D and (target_node as Interactable3D).object_id in ["work_site", "water_basin"]:
			_start_work((target_node as Interactable3D).object_id, {})
			return
		if target_node is NPC3D:
			var free_npc := target_node as NPC3D
			free_npc.face_towards(player.global_position)
			speech_bubble_triggered.emit(free_npc, free_npc.npc_name, _street_line(free_npc), 4.5)
		elif target_node is Interactable3D:
			var free_obj := target_node as Interactable3D
			speech_bubble_triggered.emit(free_obj, free_obj.display_label, free_obj.inspect_desc, 4.5)
		return

	if current_quest_index >= active_quests.size():
		return

	var step: Dictionary = active_quests[current_quest_index]
	var expected_target: String = step.get("target", "")

	if target_node is NPC3D:
		var npc := target_node as NPC3D
		if npc.is_ambient:
			npc.face_towards(player.global_position)
			speech_bubble_triggered.emit(npc, npc.npc_name, npc.get_random_ambient_line(), 4.5)
			return

		if step.get("type") == "talk" and npc.npc_id == expected_target:
			npc.face_towards(player.global_position)
			set_dialogue_pause(true)
			talk_opened.emit(npc, step)
		elif step.get("type") == "npc" and npc.npc_id == expected_target:
			set_dialogue_pause(true)
			dialogue_opened.emit({
				"id": npc.npc_id,
				"name": npc.npc_name,
				"role_title": npc.role_title
			}, step)
		else:
			speech_bubble_triggered.emit(npc, npc.npc_name, _street_line(npc), 4.2)
			status_toast.emit("📜 Sıradaki görev: %s" % str(step.get("hud_hint", "")))

	elif target_node is Interactable3D:
		var obj := target_node as Interactable3D
		if step.get("type") == "object" and obj.object_id == expected_target:
			_start_work(obj.object_id, step)
		else:
			status_toast.emit("%s şu an sırasını bekliyor. Önce aktif görev adımını tamamla!" % obj.display_label)


## İş sahası ve su kaynağı simülasyonu. Serbest alanda küçük, görevde tam ödül verir; ödül doğru karar oranına bağlıdır.
func _start_work(object_id: String, step: Dictionary) -> void:
	var ch := GameData.get_selected_character()
	var work := ExtraStories.get_work(str(ch["id"]), str(GameData.get_current_era()["id"]), object_id)
	set_dialogue_pause(true)
	work_requested.emit(work[0], work[1], work.slice(2), func(right: int, total: int): _finish_work(object_id, step, right, total))


func _finish_work(object_id: String, step: Dictionary, right: int, total: int) -> void:
	var share := float(right) / float(total)
	if step.is_empty():
		var bonus := 4.0 * right
		_apply_stat_deltas(bonus, bonus * 0.5, bonus * 0.5)
		set_dialogue_pause(false)
		status_toast.emit("⚒ İş bitti: %d / %d doğru karar." % [right, total])
		return
	var obj: Interactable3D = objects_by_id[object_id]
	obj.set_completed_state(true)
	var dw := roundf(float(step.get("water", 15)) * share)
	var df := roundf(float(step.get("food", 10)) * share)
	var do_val := roundf(float(step.get("order", 10)) * share)
	_apply_stat_deltas(dw, df, do_val)
	MultiplayerManager.share_coop_progress(dw, df, do_val, obj.display_label)
	var note := "\n\nKararların: %d / %d doğru." % [right, total]
	if right == total:
		GameData.add_item_to_grid(GameData.inventory_slots, "salted_fish" if object_id == "work_site" else "water_amphora", 1)
		note += " Kusursuz iş! Çantana 1 ürün eklendi."
	object_action_completed.emit(
		step.get("action_title", "Müdahale Tamamlandı"),
		step.get("action_desc", "Su ve gıda altyapısı güçlendirildi.") + note,
		{"water": int(dw), "food": int(df), "order": int(do_val)}
	)


## Üretim tezgâhı: malın nasıl yapılacağına oyuncu karar verir, yanlışta ürün çıkmaz.
func _start_production() -> void:
	var item_id: String = GameData.get_civilization_roster(str(GameData.get_selected_character()["id"])).get("specialty_item", "salted_fish")
	set_dialogue_pause(true)
	work_requested.emit("Üretim: %s" % GameData.get_item_def(item_id)["name"], "ahsap", [ExtraStories.CRAFT[item_id]], func(right: int, _total: int):
		set_dialogue_pause(false)
		prod_cooldown = 5.0
		if right > 0:
			status_toast.emit(str(GameData.produce_character_specialty_good().get("msg", "")))
		else:
			status_toast.emit("✖ Ürün bozuldu. Birazdan yeniden deneyebilirsin.")
	)


## Simülasyondaki yanlış kararın bedeli
func lose_stat(stat: String, amount: float) -> void:
	_apply_stat_deltas(-amount if stat == "water" else 0.0, -amount if stat == "food" else 0.0, -amount if stat == "order" else 0.0)


## Yeni kişilerle yapılan konuşmanın sonucu. rank: 0 doğru, 1 orta, 2 yanlış
func apply_talk_choice(step: Dictionary, rank: int) -> Dictionary:
	var opt: Array = step["talk"][rank + 1]
	var d := {"water": 0, "food": 0, "order": 0}
	match rank:
		0:
			d = {"su": {"water": 13, "food": 4, "order": 4}, "gida": {"water": 4, "food": 13, "order": 4},
				"duzen": {"water": 4, "food": 4, "order": 13}, "para": {"water": 4, "food": 5, "order": 5}}[opt[2]].duplicate()
			if opt[2] == "para":
				GameData.coins += 40
				GameData.market_changed.emit()
		1:
			d = {"water": 3, "food": 3, "order": 2}
		2:
			d[opt[2]] = -12
	_apply_stat_deltas(d["water"], d["food"], d["order"])
	return d


## Keşif görevi: şehrin farklı yerlerinde, yürünebilir üç noktaya ışıklı işaret koyar.
func _spawn_collect_markers(count: int) -> void:
	var layout: Dictionary = world_refs["layout"]
	var space := get_world_3d().direct_space_state
	var probe := SphereShape3D.new()
	probe.radius = 1.3
	var spots: Array[Vector3] = []
	var options: Array[Vector3] = []
	for s in [-58.0, -44.0, -32.0, -21.0, 21.0, 32.0, 44.0, 58.0]:
		for side in [-7.0, 7.0]:
			options.append(Vector3(side, 0.0, s))
			options.append(Vector3(s, 0.0, side))
	options.shuffle()
	for spread in [38.0, 20.0, 8.0]:
		for p in options:
			if spots.size() >= count:
				break
			if (layout.get("coastal", false) and p.x < -30.0) or (layout.get("has_river", false) and absf(p.z + 2.0) < 13.0):
				continue
			if spots.any(func(o): return o.distance_to(p) < spread):
				continue
			var at := Vector3(p.x, WorldBuilder3D.sample_height(p.x, p.z, active_theme_id), p.z)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = probe
			q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.9, 0.0))
			q.collision_mask = 1 | 4
			if space.intersect_shape(q, 1).is_empty():
				spots.append(at)
	for at in spots:
		var node := Node3D.new()
		node.position = at
		stage_container.add_child(node)
		var beam := CylinderMesh.new()
		beam.top_radius = 0.10
		beam.bottom_radius = 0.34
		beam.height = 5.0
		var mat := CharacterMeshBuilder.make_mat(Color(0.30, 0.86, 1.0, 0.55), 0.4, 0.0, 1.4)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		CharacterMeshBuilder._add_mesh(node, beam, mat, Vector3(0.0, 2.5, 0.0))
		var ring := TorusMesh.new()
		ring.inner_radius = 0.9
		ring.outer_radius = 1.1
		CharacterMeshBuilder._add_mesh(node, ring, mat, Vector3(0.0, 0.1, 0.0))
		collect_markers.append(node)


func _check_collect_markers() -> void:
	if collect_markers.is_empty() or player == null or activity_ready:
		return
	for m in collect_markers:
		var gap := m.global_position - player.global_position
		if Vector2(gap.x, gap.z).length() < 2.4:
			collect_markers.erase(m)
			m.queue_free()
			var step: Dictionary = active_quests[current_quest_index]
			activity_progress += 1
			status_toast.emit("🔍 %s bulundu: %d / %d" % [step["label"], activity_progress, int(step["count"])])
			if collect_markers.is_empty():
				activity_ready = true
			break
	_aim_at_nearest_marker()


func _aim_at_nearest_marker() -> void:
	var best := Vector3.INF
	for m in collect_markers:
		if best == Vector3.INF or m.global_position.distance_to(player.global_position) < best.distance_to(player.global_position):
			best = m.global_position
	if best != Vector3.INF:
		player.set_quest_compass_target(best, true)


## Gece olunca köylülerin yarısı evine çekilir; esnaf fener ışığında bekler.
func _on_night_changed(night: bool) -> void:
	for i in range(ambient_npcs.size()):
		var n := ambient_npcs[i]
		if is_instance_valid(n) and n.waypoints.size() > 1 and i % 2 == 0:
			n.visible = not night
			n.collision_layer = 0 if night else 1
			n.process_mode = Node.PROCESS_MODE_DISABLED if night else Node.PROCESS_MODE_INHERIT
	if mission_running:
		status_toast.emit("🌙 Gece oldu. Fenerler yandı, serinlikte su daha yavaş tükeniyor." if night else "☀ Gün doğdu. Sıcakta su daha hızlı tükenir.")


## Görev kişileri sırası gelmediğinde de şehre özgü bir şey söyler.
func _street_line(npc: NPC3D) -> String:
	if npc.is_ambient:
		return npc.get_random_ambient_line()
	var lines: Array = CharacterStories.get_story(str(GameData.get_selected_character().get("id", ""))).get("sokak", [])
	return npc.get_random_ambient_line() if lines.is_empty() else str(lines[randi() % lines.size()])


func _on_activity_done(event: String) -> void:
	if not mission_running or activity_ready or current_quest_index >= active_quests.size():
		return
	var step: Dictionary = active_quests[current_quest_index]
	if step.get("type") != "activity" or step.get("event") != event:
		return
	activity_progress += 1
	if activity_progress >= int(step.get("count", 1)):
		activity_ready = true # Açık pencere (balık, tarla, sandık) kapanınca tamamlanır
		status_toast.emit("✔ Görev tamam! Pencereyi kapatınca ilerleyeceksin.")
	else:
		status_toast.emit("📜 Görev ilerlemesi: %d / %d" % [activity_progress, int(step["count"])])


func _complete_activity() -> void:
	activity_ready = false
	activity_progress = 0
	var step: Dictionary = active_quests[current_quest_index]
	var dw := float(step["water"])
	var df := float(step["food"])
	var do_val := float(step["order"])
	_apply_stat_deltas(dw, df, do_val)
	set_dialogue_pause(true)
	object_action_completed.emit(step["action_title"], step["action_desc"], {"water": int(dw), "food": int(df), "order": int(do_val)})


## Riskli karar: zararı katlanır, ikinci tur (telafi) hakkı verilmez ve sayaç artar.
func apply_risky_choice(ch_opt: Dictionary) -> Dictionary:
	risky_decisions += 1
	var harsh := ch_opt.duplicate()
	for k in ["water", "food", "order"]:
		var v := float(harsh.get(k, 0))
		harsh[k] = roundf(v * RISK_DAMAGE) if v < 0.0 else v
	return apply_complex_dialogue_choice(harsh)


func is_doomed_by_risk() -> bool:
	return risky_decisions >= MAX_RISKY_DECISIONS


func erase_by_risk() -> void:
	_trigger_history_erased("ÜST ÜSTE ALINAN RİSKLİ KARARLAR HALKIN SON GÜVENİNİ DE BİTİRDİ! Kimse artık senin sözünle hareket etmiyor; şehir dağıldı ve adın tarihten silindi.")


func apply_complex_dialogue_choice(ch_opt: Dictionary) -> Dictionary:
	var req_coins := int(ch_opt.get("requires_coins", 0))
	if req_coins > 0:
		GameData.coins = maxi(0, GameData.coins - req_coins)
		GameData.market_changed.emit()

	var req_item: String = str(ch_opt.get("requires_item", ""))
	if req_item != "":
		GameData.consume_inventory_item_by_id(req_item)

	var bonus_coins := int(ch_opt.get("coins", 0))
	if bonus_coins > 0:
		GameData.coins += bonus_coins
		GameData.market_changed.emit()

	var reward_item: String = str(ch_opt.get("reward_item", ""))
	if reward_item != "":
		GameData.add_item_to_grid(GameData.inventory_slots, reward_item, 1)

	var dw := float(ch_opt.get("water", 0))
	var df := float(ch_opt.get("food", 0))
	var do_val := float(ch_opt.get("order", 0))
	_apply_stat_deltas(dw, df, do_val)
	if dw + df + do_val > 0.0:
		MultiplayerManager.share_coop_progress(dw, df, do_val, "Stratejik Anlaşma")

	return {
		"reply": str(ch_opt.get("reply", "")),
		"water": int(dw),
		"food": int(df),
		"order": int(do_val)
	}


func apply_dialogue_choice(choice_index: int) -> Dictionary:
	if current_quest_index >= active_quests.size():
		return {}
	var step: Dictionary = active_quests[current_quest_index]
	var choices: Array = step.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return {}

	var ch_opt: Dictionary = choices[choice_index]
	var dw := float(ch_opt.get("water", 0))
	var df := float(ch_opt.get("food", 0))
	var do_val := float(ch_opt.get("order", 0))
	_apply_stat_deltas(dw, df, do_val)

	if dw + df + do_val > 0:
		GameData.add_item_to_grid(GameData.inventory_slots, "waterskin", 1)
		MultiplayerManager.share_coop_progress(dw, df, do_val, "Meydan Kararı")

	return {
		"reply": ch_opt.get("reply", ""),
		"water": int(dw),
		"food": int(df),
		"order": int(do_val)
	}


func advance_quest_step_after_popup() -> void:
	set_dialogue_pause(false)
	_check_extinction_conditions()
	if not mission_running:
		return

	current_quest_index += 1
	var ratio := float(current_quest_index) / maxf(float(active_quests.size()), 1.0)
	WorldBuilder3D.apply_irrigation_level(world_refs, ratio)

	# Görevler ilerledikçe tozlu gökyüzü berraklaşır
	var wp: Dictionary = GameData.get_selected_character().get("world_profile", {})
	day_night.day_top = (wp.get("sky_top", Color(0.46, 0.36, 0.20)) as Color).lerp(Color(0.16, 0.48, 0.80), 0.35 + ratio * 0.45)

	if current_quest_index >= active_quests.size():
		mission_running = false
		set_dialogue_pause(true)
		era_victory_achieved.emit()
	else:
		_refresh_quest_markers()


func _apply_stat_deltas(dw: float, df: float, do_val: float) -> void:
	GameData.water = clampf(GameData.water + dw, 0.0, 100.0)
	GameData.food = clampf(GameData.food + df, 0.0, 100.0)
	GameData.social_order = clampf(GameData.social_order + do_val, 0.0, 100.0)
	GameData.stats_changed.emit(GameData.water, GameData.food, GameData.social_order, GameData.drought_time_left)


func _refresh_quest_markers() -> void:
	for nid in npcs_by_id.keys():
		(npcs_by_id[nid] as NPC3D).set_quest_highlight(false)
	for oid in objects_by_id.keys():
		(objects_by_id[oid] as Interactable3D).set_quest_highlight(false)

	if current_quest_index >= active_quests.size():
		if player:
			player.set_quest_compass_target(Vector3.ZERO, false)
		return

	var step: Dictionary = active_quests[current_quest_index]
	var target_id: String = step.get("target", "")
	var hint: String = step.get("hud_hint", "Görevi tamamla.")

	var target_pos := Vector3.ZERO
	if npcs_by_id.has(target_id):
		var n := npcs_by_id[target_id] as NPC3D
		n.set_quest_highlight(true)
		target_pos = n.global_position
	elif objects_by_id.has(target_id):
		var o := objects_by_id[target_id] as Interactable3D
		o.set_quest_highlight(true)
		target_pos = o.global_position

	if step.get("type") == "collect":
		_spawn_collect_markers(int(step["count"]))
		_aim_at_nearest_marker()
	elif player:
		player.set_quest_compass_target(target_pos, true)

	GameData.quest_updated.emit(current_quest_index + 1, active_quests.size(), hint, target_id)
