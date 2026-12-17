class_name WorldController
extends Node3D

## Genişletilmiş Ferah 3D Dünya, Medeniyete Özgü NPC İsimleri, Canlı Pazar Alanı ve Müşteri Pazarlık Yöneticisi

signal dialogue_opened(npc_data: Dictionary, quest_step: Dictionary)
signal object_action_completed(title: String, desc: String, deltas: Dictionary)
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

var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D

var stage_container: Node3D
var player: Player3D
var npcs_by_id: Dictionary = {}
var ambient_npcs: Array[NPC3D] = []
var objects_by_id: Dictionary = {}
var home_chest_node: Interactable3D
var market_stall_node: Interactable3D
var world_refs: Dictionary = {}
var birds_ring: Node3D = null
var atmosphere_time: float = 0.0

var active_quests: Array = []
var current_quest_index: int = 0
var mission_running: bool = false
var dialogue_paused: bool = false
var last_zone_name: String = ""
var ambient_chatter_timer: float = 3.0
var market_offer_timer: float = 9.0
var market_weather_timer: float = 28.0
var prod_cooldown: float = 0.0


func _ready() -> void:
	_setup_environment_and_sun()
	GameData.market_changed.connect(_sync_stall_3d_goods)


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

	# Akıcı 60 FPS ACES Filmic Tonemapping (Intel UHD / Entegre GPU dostu yüksek netlik)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.ssao_enabled = false
	env.glow_enabled = false

	# Derinlik sisi + ufuk atmosferi
	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.78, 0.64)
	env.fog_light_energy = 0.92
	env.fog_sun_scatter = 0.22
	env.fog_density = 0.0018
	env.fog_aerial_perspective = 0.45
	env.fog_sky_affect = 0.28

	# Dengeli canlı renk ayarı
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
	sun_light.directional_shadow_max_distance = 78.0
	add_child(sun_light)


func _spawn_living_atmosphere() -> void:
	# Gökyüzünde doğal süzülen 5 kuş (ekranda kare beyaz nokta yaratan toz parçacıkları kaldırıldı)
	birds_ring = Node3D.new()
	birds_ring.name = "SkyBirdsRing"
	birds_ring.position = Vector3(0.0, 19.0, 0.0)
	stage_container.add_child(birds_ring)

	var bird_mat := CharacterMeshBuilder.make_mat(Color(0.22, 0.20, 0.18), 0.78)
	for i in range(5):
		var b_node := Node3D.new()
		var ang := (TAU / 5.0) * float(i)
		var rad := 18.0 + float(i % 2) * 8.0
		b_node.position = Vector3(cos(ang) * rad, sin(float(i) * 1.3) * 2.0, sin(ang) * rad)
		b_node.rotation.y = -ang
		birds_ring.add_child(b_node)

		for side in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.58, 0.03, 0.16)
			wing.mesh = bm
			wing.material_override = bird_mat
			wing.position = Vector3(side * 0.27, 0.0, 0.0)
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
	home_chest_node = null
	market_stall_node = null
	last_zone_name = ""
	market_offer_timer = 9.0
	market_weather_timer = 28.0
	prod_cooldown = 0.0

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
	GameData.start_mission_stats()

	if sky_mat:
		sky_mat.sky_top_color = wp.get("sky_top", era.get("sky_top", Color(0.46, 0.36, 0.20)))
		sky_mat.sky_horizon_color = wp.get("sky_horizon", era.get("sky_horizon", Color(0.82, 0.68, 0.46)))
	if sun_light:
		sun_light.light_color = era.get("sun_color", Color(1.0, 0.92, 0.76))

	world_refs = WorldBuilder3D.build_character_world(stage_container, era, ch)
	WorldBuilder3D.apply_irrigation_level(world_refs, 0.0)
	_spawn_living_atmosphere()

	var candidates: Array[Node3D] = []

	# 1. Doğudaki Ferah Toplumsal Meydan Ana Görev NPC'leri (Medeniyete özgü isimlerle!)
	var base_npcs: Dictionary = era.get("npcs", {})
	var spacious_npc_positions := {
		"npc_farmer": Vector3(19.5, 0.0, -0.5),
		"npc_priest": Vector3(30.2, 0.0, -3.5),
		"npc_warrior": Vector3(22.5, 0.0, 11.2)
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
		npc_cfg["pos"] = spacious_npc_positions.get(nid, Vector3(22.0, 0.0, 2.0))

		var npc := NPC3D.new()
		npc.name = nid
		stage_container.add_child(npc)
		npc.setup(nid, npc_cfg, false, theme_id)
		npcs_by_id[nid] = npc
		candidates.append(npc)

	# 2. Geniş vadi, pazar alanı ve sokaklarda yürüyen medeniyete özgü 7 hareketli NPC
	_spawn_moving_village_population(era, roster, theme_id, candidates)

	# 3. Genişletilmiş Harita Yapıları: İş Yeri + Üretim Tezgâhı + Pazar Tezgâhı + Merkez Sarnıç + Ev Sandığı
	var prod_def := GameData.get_item_def(roster.get("specialty_item", "salted_fish"))
	var char_structures := {
		"work_site": {
			"label": wp.get("work_title", "Çalışma Alanı İş Noktası"),
			"desc": "Karakterinin kuraklığa karşı yürüttüğü ana mühendislik ve üretim sahası.",
			"type": wp.get("work_struct_type", "urartu_quarry_canal"),
			"pos": Vector3(-23.5, 0.0, 3.2)
		},
		"production_bench": {
			"label": "Üretim Tezgâhı (%s)" % prod_def.get("name", "Ürün"),
			"desc": "Pazarda satmak veya depolamak için yeni ürün üretir.",
			"type": "production_bench",
			"pos": Vector3(-19.5, 0.0, 9.8)
		},
		"fishing_spot": {
			"label": "Balık Tutma İskelesi",
			"desc": "Fare ve klavye ile olta atıp taze balık yakalayabileceğin su kıyısı iskelesi.",
			"type": "fishing_spot",
			"pos": Vector3(-18.5, 0.0, -6.5)
		},
		"farm_plot_station": {
			"label": "Tarla İşleme ve Ekim Sahası",
			"desc": "Kuraklığa uygun ürün seçip ekim, sulama ve hasat yapabileceğin tarla alanı.",
			"type": "farm_plot_station",
			"pos": Vector3(-11.5, 0.0, -14.8)
		},
		"player_market_stall": {
			"label": "Kişisel Pazar Tezgâhın (%s Pazarı)" % roster.get("civ_title", "Çarşı"),
			"desc": "İstediğin fiyattan ürün koyup gelen müşterilerle pazarlık yapabileceğin satış tezgâhı.",
			"type": "market_stall",
			"pos": Vector3(8.6, 0.0, -9.2)
		},
		"water_basin": {
			"label": wp.get("basin_title", "Merkez Su Sarnıcı ve Savak Kapısı"),
			"desc": "Geniş tarım parsellerini ve yerleşimi besleyen ana su sarnıcı.",
			"type": "central_sluice",
			"pos": Vector3(-1.0, 0.0, -25.5)
		},
		"home_chest": {
			"label": "Ev Sandığı (%s)" % wp.get("home_title", "Konut"),
			"desc": "Konaklama bahçesindeki 4x4 gridli kişisel erzak ve malzeme sandığın.",
			"type": "home_chest",
			"pos": Vector3(4.2, 0.0, 24.8)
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

	# 4. Oyuncuyu geniş Konaklama Mahallesi bahçe girişinde başlat
	player = Player3D.new()
	player.name = "Player3D"
	var start_y := WorldBuilder3D.sample_height(0.0, 21.2, theme_id)
	player.position = Vector3(0.0, start_y + 0.15, 21.2)
	stage_container.add_child(player)
	player.setup_player(ch, theme_id)
	if player.rig:
		player.rig.rotation.y = PI
	player.set_interact_candidates(candidates)
	player.interaction_requested.connect(_on_player_interaction_requested)
	player.right_click_requested.connect(func(t: Node3D, sp: Vector2, wpos: Vector3): right_click_menu_opened.emit(t, sp, wpos))
	player.hovered_entity_changed.connect(func(ent: Node3D): hover_entity_updated.emit(ent))
	player.nearby_target_changed.connect(func(txt: String, ok: bool): nearby_prompt_updated.emit(txt, ok))

	# Görev metinlerindeki NPC isimlerini seçilen medeniyete göre uyarla
	active_quests.clear()
	for raw_q in ch.get("quests", []):
		var q_copy: Dictionary = (raw_q as Dictionary).duplicate(true)
		q_copy["hud_hint"] = GameData.localize_text_for_civilization(str(q_copy.get("hud_hint", "")), char_id)
		if q_copy.has("prompt"):
			q_copy["prompt"] = GameData.localize_text_for_civilization(str(q_copy.get("prompt", "")), char_id)
		active_quests.append(q_copy)

	current_quest_index = 0
	mission_running = true

	_refresh_quest_markers()
	_update_player_zone_indicator()
	_sync_stall_3d_goods()
	GameData.stats_changed.emit(GameData.water, GameData.food, GameData.social_order, GameData.drought_time_left)


func _spawn_moving_village_population(era: Dictionary, roster: Dictionary, theme_id: String, candidates: Array[Node3D]) -> void:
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

	var civ_villagers: Array = roster.get("villagers", [])
	var route_templates := [
		{
			"costume_style": "villager_water_carrier",
			"pos": Vector3(2.2, 0.0, 15.5),
			"walk_speed": 2.4,
			"waypoints": [Vector3(2.2, 0.0, 17.5), Vector3(1.5, 0.0, 4.0), Vector3(10.5, 0.0, -7.2), Vector3(1.5, 0.0, -18.5)],
			"lines": ["Testideki her damla çok kıymetli!", "Kurak günlerde pazarda balık ve su amforası çok değerleniyor."]
		},
		{
			"costume_style": "villager_merchant",
			"pos": Vector3(11.5, 0.0, -8.0),
			"walk_speed": 2.1,
			"waypoints": [Vector3(7.8, 0.0, -6.5), Vector3(13.5, 0.0, -9.5), Vector3(11.2, 0.0, -14.2), Vector3(8.6, 0.0, -6.8)],
			"lines": ["Pazar tezgâhına ürün koyarsan hemen teklif veririm!", "Terazimiz doğru tartar, sıkı pazarlık severim."]
		},
		{
			"costume_style": "villager_artisan",
			"pos": Vector3(-13.5, 0.0, 4.2),
			"walk_speed": 2.5,
			"waypoints": [Vector3(-18.5, 0.0, 6.2), Vector3(-9.5, 0.0, 3.8), Vector3(6.8, 0.0, -7.2), Vector3(-14.5, 0.0, 1.5)],
			"lines": ["Çalışma alanındaki üretim tezgâhından yeni mal üretebilirsin!", "Ürettiğin malları Pazar Alanı'nda istediğin fiyata sat."]
		},
		{
			"costume_style": style_worker,
			"pos": Vector3(-9.5, 0.0, -14.5),
			"walk_speed": 2.0,
			"waypoints": [Vector3(-15.5, 0.0, -14.0), Vector3(-7.5, 0.0, -16.5), Vector3(-4.5, 0.0, -23.0), Vector3(-14.2, 0.0, -21.0)],
			"lines": ["Su kanalı bir açılsa bu geniş tarlalar hemen yeşerecek!", "Kuraklık uzadıkça tohum ve balık fiyatları artıyor."]
		},
		{
			"costume_style": style_guard,
			"pos": Vector3(12.5, 0.0, 8.5),
			"walk_speed": 2.6,
			"waypoints": [Vector3(8.5, 0.0, 16.5), Vector3(14.0, 0.0, 4.0), Vector3(23.5, 0.0, 6.5), Vector3(13.5, 0.0, -5.8)],
			"lines": ["Pazar alanı da su sarnıçları da güvencemiz altında.", "Sağ tıklayarak herkesle etkileşim menüsünü açabilirsin."]
		},
		{
			"costume_style": style_elder,
			"pos": Vector3(-8.5, 0.0, 22.5),
			"walk_speed": 1.65,
			"waypoints": [Vector3(-12.5, 0.0, 23.0), Vector3(-3.5, 0.0, 19.8), Vector3(6.5, 0.0, 20.5), Vector3(12.5, 0.0, 23.2)],
			"lines": ["Mahallemiz geniş ve ferah; evinin önündeki sandığa erzak bıraktık.", "Adil ticaret toplumsal düzenimizi de güçlendirir."]
		},
		{
			"costume_style": "villager_merchant",
			"pos": Vector3(16.5, 0.0, -2.5),
			"walk_speed": 2.45,
			"waypoints": [Vector3(19.5, 0.0, 2.0), Vector3(11.5, 0.0, -6.5), Vector3(7.5, 0.0, -7.0), Vector3(15.0, 0.0, -4.0)],
			"lines": ["Tezgâhına balık veya amfora koyduğun an müşteri bulursun!", "Pazarlıkta orta yolu bulursan herkes kazanır."]
		}
	]

	for idx in range(route_templates.size()):
		var tpl: Dictionary = route_templates[idx]
		var civ_v: Dictionary = civ_villagers[idx] if idx < civ_villagers.size() else {"name": "Gezgin Tacir", "role": "Pazar Alıcısı"}
		tpl["name"] = civ_v["name"]
		tpl["role_title"] = "%s • %s" % [roster.get("civ_title", ""), civ_v["role"]]
		tpl["bio_note"] = "%s yerleşiminde yaşayan ve pazar/üretim alanlarını dolaşan dönem insanı." % roster.get("civ_title", "")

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
	var wp: Dictionary = GameData.get_selected_character().get("world_profile", {})
	var z_name := ""
	if p.z >= 16.5:
		z_name = "🏠 KONAKLAMA MAHALLESİ: " + wp.get("home_title", "Konut")
	elif p.x <= -14.0:
		z_name = "⚒ ÇALIŞMA VE ÜRETİM ALANI: " + wp.get("work_title", "İş Yeri")
	elif p.distance_to(Vector3(10.5, p.y, -10.5)) <= 10.5:
		z_name = "⚖ PAZAR VE TİCARET ALANI (Tezgâh & Pazarlık Meydanı)"
	elif p.x >= 15.5:
		z_name = "🏛 TOPLUMSAL MEYDAN: " + wp.get("social_title", "Meydan")
	elif p.z <= -13.5:
		z_name = "💧 TARIM VE MERKEZ SARNIÇ: " + wp.get("basin_title", "Sarnıç")
	else:
		z_name = "🌿 VADİ MERKEZ BULVARI VE TAŞ KÖPRÜ"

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
		birds_ring.rotation.y += delta * 0.11
		for idx in range(birds_ring.get_child_count()):
			var b := birds_ring.get_child(idx)
			var flap := sin(atmosphere_time * 5.2 + float(idx) * 1.4) * 20.0
			if b.get_child_count() >= 2:
				b.get_child(0).rotation_degrees.z = -12.0 - flap
				b.get_child(1).rotation_degrees.z = 12.0 + flap

	if prod_cooldown > 0.0:
		prod_cooldown -= delta

	_update_player_zone_indicator()

	if player and not dialogue_paused:
		ambient_chatter_timer -= delta
		if ambient_chatter_timer <= 0.0:
			ambient_chatter_timer = 5.2
			for anpc in ambient_npcs:
				if is_instance_valid(anpc) and anpc.bubble_cooldown <= 0.0:
					if player.global_position.distance_to(anpc.global_position) < 8.0:
						anpc.bubble_cooldown = 15.0
						speech_bubble_triggered.emit(anpc, anpc.npc_name, anpc.get_random_ambient_line(), 4.2)
						break

		# Pazar İklim & Fiyat Dalgalanması (Kurak günlerde balık ve su fiyatları yükselir!)
		market_weather_timer -= delta
		if market_weather_timer <= 0.0:
			market_weather_timer = 30.0
			var cond := GameData.advance_market_weather()
			status_toast.emit("📈 PAZAR HABERİ: %s" % cond.get("title", ""))

		# Tezgâhta ürün varsa NPC müşteriler gelip rastgele fiyat teklif eder!
		if GameData.has_listed_stall_items():
			market_offer_timer -= delta
			if market_offer_timer <= 0.0:
				market_offer_timer = 11.5
				request_instant_buyer_for_stall()

	if dialogue_paused:
		return

	# Tarla büyüme sayacı
	if GameData.tick_farm(delta):
		status_toast.emit("🌾 Tarladaki ekin olgunlaştı! Hasat edebilirsin.")
		WorldBuilder3D.apply_irrigation_level(world_refs, maxf(0.55, float(current_quest_index) / maxf(float(active_quests.size()), 1.0)))

	var era := GameData.get_current_era()
	var drains: Dictionary = era.get("drain_rates", {"water": 0.42, "food": 0.36, "order": 0.25})
	var relief_factor := 1.0 - (float(current_quest_index) / maxf(float(active_quests.size()), 1.0)) * 0.42
	# Evde eşya stoğu yapmanın kuraklık kaybını azaltan pasif koruması
	var stock_info := GameData.get_home_stockpile_summary()
	var stock_factor := 1.0 - float(stock_info.get("drain_reduction", 0.0))
	var final_drain := relief_factor * stock_factor

	GameData.water = clampf(GameData.water - float(drains["water"]) * final_drain * delta, 0.0, 100.0)
	GameData.food = clampf(GameData.food - float(drains["food"]) * final_drain * delta, 0.0, 100.0)
	GameData.social_order = clampf(GameData.social_order - float(drains["order"]) * final_drain * delta, 0.0, 100.0)
	GameData.drought_time_left = maxf(GameData.drought_time_left - delta, 0.0)

	GameData.stats_changed.emit(GameData.water, GameData.food, GameData.social_order, GameData.drought_time_left)
	_check_extinction_conditions()


func _check_extinction_conditions() -> void:
	if not mission_running:
		return

	if GameData.water <= 0.01:
		_trigger_history_erased("SU REZERVLERİ TAMAMEN TÜKENDİ! Kuruyan sarnıçlar ve su kaynakları nedeniyle yerleşim terk edildi.")
	elif GameData.food <= 0.01:
		_trigger_history_erased("TAHIL VE GIDA STOKLARI TÜKENDİ! Tohumlukların bile tükenmesiyle büyük kıtlık medeniyeti çökertti.")
	elif GameData.social_order <= 0.01:
		_trigger_history_erased("TOPLUMSAL DÜZEN ÇÖKTÜ! Su ve erzak adaletsizliği büyük isyanlara ve dağılmaya yol açtı.")
	elif GameData.drought_time_left <= 0.01:
		_trigger_history_erased("MEGA KURAKLIK ZİRVEYE ULAŞTI! Su altyapısı zamanında tamamlanamadığı için yerleşim kumlara gömüldü.")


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
		if inter.object_id == "home_chest":
			inter.set_chest_open(true)
			home_chest_opened.emit(inter)
			return
		elif inter.object_id == "player_market_stall":
			market_stall_opened.emit(inter)
			return
		elif inter.object_id == "fishing_spot":
			fishing_spot_opened.emit(inter)
			return
		elif inter.object_id == "farm_plot_station":
			farm_station_opened.emit(inter)
			return
		elif inter.object_id == "production_bench":
			if prod_cooldown > 0.0:
				status_toast.emit("⏳ Yeni üretim için %.0f saniye bekle." % ceil(prod_cooldown))
			else:
				var res := GameData.produce_character_specialty_good()
				if bool(res.get("ok", false)):
					prod_cooldown = 5.0
				status_toast.emit(str(res.get("msg", "")))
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

		if step.get("type") == "npc" and npc.npc_id == expected_target:
			set_dialogue_pause(true)
			dialogue_opened.emit({
				"id": npc.npc_id,
				"name": npc.npc_name,
				"role_title": npc.role_title
			}, step)
		else:
			speech_bubble_triggered.emit(npc, npc.npc_name, "Önce aktif görev adımını tamamlamalısın; pusula okunu takip et!", 4.2)

	elif target_node is Interactable3D:
		var obj := target_node as Interactable3D
		if step.get("type") == "object" and obj.object_id == expected_target:
			obj.set_completed_state(true)
			var dw := float(step.get("water", 15))
			var df := float(step.get("food", 10))
			var do_val := float(step.get("order", 10))
			_apply_stat_deltas(dw, df, do_val)

			GameData.add_item_to_grid(GameData.inventory_slots, "salted_fish" if obj.object_id == "work_site" else "water_amphora", 1)

			set_dialogue_pause(true)
			object_action_completed.emit(
				step.get("action_title", "Müdahale Tamamlandı"),
				step.get("action_desc", "Su ve gıda altyapısı güçlendirildi.") + "\n\nÇantana 1 adet yeni ürün eklendi (Pazar tezgâhında satabilir veya kullanabilirsin).",
				{"water": int(dw), "food": int(df), "order": int(do_val)}
			)
		else:
			status_toast.emit("%s şu an sırasını bekliyor. Önce aktif görev adımını tamamla!" % obj.display_label)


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

	if sky_mat:
		var wp: Dictionary = GameData.get_selected_character().get("world_profile", {})
		var base_top: Color = wp.get("sky_top", Color(0.46, 0.36, 0.20))
		sky_mat.sky_top_color = base_top.lerp(Color(0.16, 0.48, 0.80), ratio * 0.65)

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

	if player:
		player.set_quest_compass_target(target_pos, true)

	GameData.quest_updated.emit(current_quest_index + 1, active_quests.size(), hint, target_id)
