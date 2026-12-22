extends RefCounted
class_name ItemDB

static func icon_path(key: String) -> String:
	return "res://assets/sprites/icon_%s.png" % key


static func rarity_color(rarity: String) -> Color:
	match rarity:
		"uncommon":
			return Color("6ecb6e")
		"rare":
			return Color("6aa6ff")
		"epic":
			return Color("c57bff")
		"legendary":
			return Color("ffb03a")
		"relic":
			return Color("ff5d78")
		_:
			return Color("c8c2b4")


static func weapon_by_id(id: String) -> Dictionary:
	for w in _weapons():
		if w["id"] == id:
			return w.duplicate(true)
	return _weapons()[0].duplicate(true)


static func consumable(id: String, amount: int) -> Dictionary:
	var is_stim := id == "stimpack"
	var rarity := "common"
	if amount >= 3:
		rarity = "legendary"
	elif amount == 2:
		rarity = "rare"
	return {
		"id": id,
		"name": "Stimpack" if is_stim else "Spirit Vial",
		"amount": amount,
		"rarity": rarity,
		"icon": "stim" if is_stim else "vial",
	}


static func weapon_stats(w: Dictionary) -> Dictionary:
	var dmg := float(w.get("damage", 10.0))
	var spd := float(w.get("speed", 1.0))
	var rng := float(w.get("range", 70.0))
	var arc := float(w.get("arc", 0.3))
	var magic: bool = str(w.get("attack", "")) == "magic"
	var sweep := clampf((1.0 - arc) / 0.95, 0.05, 1.0) * 10.0
	var range_s := clampf(rng / 150.0, 0.05, 1.0) * 10.0
	var strength := clampf(dmg / 130.0, 0.05, 1.0) * 10.0
	var speed_s := clampf(spd / 2.25, 0.05, 1.0) * 10.0
	if magic:
		var style := str(w.get("style", "bolt"))
		var life := 1.15
		if style == "flames":
			life = 0.32
			sweep = 7.6
		elif style == "shard":
			life = 0.95
			sweep = 2.2
		elif style == "orb":
			life = 1.55
			sweep = 4.2
		elif style == "nova":
			life = 1.25
			sweep = 5.2
		elif style == "bone":
			life = 0.9
			sweep = 4.4
		elif style == "cinder":
			life = 0.32
			sweep = 7.6
		elif style == "frost":
			life = 0.9
			sweep = 2.2
		elif style == "hex":
			life = 1.35
			sweep = 3.6
		elif style == "star":
			life = 1.0
			sweep = 6.4
		else:
			sweep = 3.1
		var travel := float(w.get("shot_speed", 300.0)) * life
		range_s = clampf(travel / 560.0, 0.05, 1.0) * 10.0
		strength = clampf((dmg * 1.12) / 130.0, 0.05, 1.0) * 10.0
	var cost := clampf(float(w.get("spirit", 0.0)) / 18.0, 0.0, 1.0) * 10.0
	return {
		"sweep": sweep,
		"range": range_s,
		"strength": strength,
		"speed": speed_s,
		"cost": cost,
		"pierce": float(int(w.get("pierce", 1))),
	}


static func is_magic(w: Dictionary) -> bool:
	return str(w.get("attack", "")) == "magic" or str(w.get("slot", "")) == "magical"


static func describe(reward: Dictionary) -> String:
	var rarity := str(reward.get("rarity", "common")).to_upper()
	var title := str(reward.get("title", "Reward"))
	var blurb := str(reward.get("blurb", ""))
	return "%s\n%s\n%s" % [rarity, title, blurb]


static func roll_reward(depth: int, luck: int, world_index: int = 0, owned: Array = []) -> Dictionary:
	var rarity := _roll_rarity(depth, luck, world_index)
	var cut := 0.22
	if world_index >= 2:
		cut = 0.12
	var roll := randf()
	if roll < cut:
		return _consumable_reward(rarity)
	if roll < cut + 0.16:
		var charm := _pick_talisman(rarity, world_index, owned)
		if not charm.is_empty():
			return _wrap_talisman(charm)
		return _wrap_weapon(_pick(_weapons(), rarity, world_index))
	if roll < cut + 0.50:
		return _wrap_weapon(_pick_weapon(rarity, world_index, randf() < 0.64))
	return _wrap_armor(_pick(_armors(), rarity, world_index))


static func roll_stall(world_index: int) -> Dictionary:
	var depth := 8 + world_index * 3
	var guard := 0
	while guard < 12:
		guard += 1
		var rarity := _roll_rarity(depth, 5, world_index)
		if world_index <= 0 and (rarity == "legendary" or rarity == "relic"):
			rarity = "epic"
		if world_index >= 1 and rarity == "common":
			rarity = "uncommon"
		var reward: Dictionary = _wrap_armor(_pick(_armors(), rarity, world_index))
		if randf() < 0.58:
			reward = _wrap_weapon(_pick_weapon(rarity, world_index, randf() < 0.64))
		var got := str(reward.get("rarity", "common"))
		if world_index <= 0 and (got == "legendary" or got == "relic"):
			continue
		if world_index >= 1 and got == "common":
			continue
		return reward
	return _wrap_weapon(_pick(_weapons(), "uncommon", world_index))


static func _roll_rarity(depth: int, luck: int, world_index: int = 0) -> String:
	var tiers: Array[String] = ["common", "uncommon", "rare", "epic", "legendary", "relic"]
	var band := 0
	if depth >= 11:
		band = 2
	elif depth >= 6:
		band = 1
	var table: Array = [
		[68, 26, 6, 0, 0, 0],
		[38, 38, 18, 6, 0, 0],
		[18, 32, 30, 16, 4, 0],
	]
	if world_index == 1:
		table = [
			[16, 40, 30, 12, 2, 0],
			[6, 24, 36, 24, 8, 2],
			[2, 12, 28, 32, 18, 8],
		]
	elif world_index == 2:
		table = [
			[2, 14, 34, 32, 14, 4],
			[0, 6, 24, 36, 24, 10],
			[0, 2, 14, 32, 34, 18],
		]
	elif world_index >= 3:
		table = [
			[0, 4, 14, 32, 32, 18],
			[0, 0, 8, 24, 40, 28],
			[0, 0, 4, 16, 42, 38],
		]
	var row: Array = table[band]
	var weights: Array[int] = [0, 0, 0, 0, 0, 0]
	for i in 6:
		weights[i] = int(row[i])
	var nudge: int = luck * 6
	weights[0] = maxi(0, weights[0] - nudge)
	weights[1] = maxi(0, weights[1] - int(nudge * 0.35))
	weights[2] += int(nudge * 0.35)
	weights[3] += int(nudge * 0.25)
	weights[4] += int(nudge * 0.16)
	weights[5] += int(nudge * 0.1)
	if world_index <= 0:
		weights[5] = 0
		if depth < 11:
			weights[4] = 0
		if depth < 6:
			weights[3] = mini(weights[3], 2)
	if world_index == 1 and depth < 8:
		weights[5] = 0
	if world_index >= 2 and depth >= 8:
		weights[0] = 0
	if world_index >= 3:
		weights[0] = 0
		weights[1] = mini(weights[1], 4)
	var total: int = 0
	for w in weights:
		total += int(w)
	var pick: int = randi() % maxi(1, total)
	var acc: int = 0
	for i in tiers.size():
		acc += int(weights[i])
		if pick < acc:
			return tiers[i]
	return "common"


static func buy_price(rarity: String, world_index: int) -> int:
	var base := 16
	match rarity:
		"uncommon":
			base = 32
		"rare":
			base = 58
		"epic":
			base = 96
		"legendary":
			base = 160
		"relic":
			base = 250
		"common", _:
			pass
	return base + world_index * 14


static func sell_price(item: Dictionary, level: int) -> int:
	var rarity := str(item.get("rarity", "common"))
	var world_i := int(item.get("min_world", 0))
	var base := int(round(float(buy_price(rarity, world_i)) * 0.58))
	var lv := clampi(level, 1, 5)
	var spent := 0
	var steps: Array[int] = [16, 34, 62, 110]
	for i in lv - 1:
		spent += steps[mini(i, steps.size() - 1)]
	return maxi(4, base + int(round(float(spent) * 0.6)))


static func _pick_weapon(rarity: String, world_index: int, prefer_normal: bool) -> Dictionary:
	var pool: Array = []
	var fallback: Array = []
	for item in _weapons():
		var row: Dictionary = item
		fallback.append(row)
		var normal := str(row.get("slot", "")) == "normal"
		if prefer_normal == normal:
			pool.append(row)
	if pool.is_empty():
		pool = fallback
	return _pick(pool, rarity, world_index)


static func _pick_talisman(rarity: String, world_index: int, owned: Array) -> Dictionary:
	var pool: Array = []
	for item in _talismans():
		var row: Dictionary = item
		if owned.has(str(row.get("id", ""))):
			continue
		pool.append(row)
	if pool.is_empty():
		return {}
	return _pick(pool, rarity, world_index)


static func _pick(pool: Array, rarity: String, world_index: int) -> Dictionary:
	var tiers: Array[String] = ["common", "uncommon", "rare", "epic", "legendary", "relic"]
	var preferred: Array = []
	var allowed: Array = []
	for item in pool:
		var row: Dictionary = item
		var gate: int = int(row.get("min_world", 0))
		if gate > world_index:
			continue
		allowed.append(row)
		if world_index >= 2 and gate >= world_index - 1:
			preferred.append(row)
		elif world_index < 2:
			preferred.append(row)
	if preferred.is_empty():
		preferred = allowed
	if preferred.is_empty():
		preferred = pool
	var start := tiers.find(rarity)
	if start < 0:
		start = 0
	for step in tiers.size():
		var up: int = start + step
		var down: int = start - step
		var order: Array[int] = []
		if step == 0:
			order.append(start)
		else:
			if up < tiers.size():
				order.append(up)
			if down >= 0:
				order.append(down)
		for idx in order:
			var want := tiers[idx]
			var exact: Array = []
			for item in preferred:
				var row: Dictionary = item
				if str(row.get("rarity", "")) == want:
					exact.append(row)
			if not exact.is_empty():
				return (exact[randi() % exact.size()] as Dictionary).duplicate(true)
	return (preferred[randi() % preferred.size()] as Dictionary).duplicate(true)


static func _consumable_reward(rarity: String) -> Dictionary:
	var id := "stimpack" if randf() < 0.55 else "spirit_vial"
	var amount := 1
	if rarity == "rare" or rarity == "epic":
		amount = 2
	elif rarity == "legendary" or rarity == "relic":
		amount = 3
	var item := consumable(id, amount)
	item["rarity"] = rarity if amount == 1 else item["rarity"]
	var blurb := "x%d\n%s" % [amount, "Restores health" if id == "stimpack" else "Restores spirit"]
	return {
		"kind": "consumable",
		"rarity": item["rarity"],
		"title": item["name"],
		"blurb": blurb,
		"item": item,
	}


static func _wrap_weapon(w: Dictionary) -> Dictionary:
	var blurb := "Damage %d\n" % int(w["damage"])
	if w["attack"] == "magic":
		blurb += "Magic  Cost %d  Pierce %d" % [int(w["spirit"]), int(w.get("pierce", 1))]
	elif float(w.get("spirit", 0.0)) > 0.0:
		blurb += "Melee  Cost %d" % int(w["spirit"])
	else:
		blurb += "Melee"
	match str(w.get("style", "")):
		"bone":
			blurb += "\nSplinters on hit"
		"cinder":
			blurb += "\nSets a burn"
		"frost":
			blurb += "\nChills movement"
		"hex":
			blurb += "\nHomes toward foes"
		"star":
			blurb += "\nDrops a starfall"
		_:
			pass
	return {
		"kind": "weapon",
		"rarity": w["rarity"],
		"title": w["name"],
		"blurb": blurb,
		"item": w,
	}


static func _wrap_talisman(t: Dictionary) -> Dictionary:
	return {
		"kind": "talisman",
		"rarity": t["rarity"],
		"title": t["name"],
		"blurb": t["blurb"],
		"item": t,
	}


static func _wrap_armor(a: Dictionary) -> Dictionary:
	return {
		"kind": "armor",
		"rarity": a["rarity"],
		"title": a["name"],
		"blurb": a["blurb"],
		"item": a,
	}


static func _weapons() -> Array:
	return [
		_w("rusty_sword", "Rusty Sword", "normal", "melee", "sword", "common", 14, 1.05, 80, 0.4, 100, 0, 1.5, 0),
		_w("iron_sword", "Iron Sword", "normal", "melee", "sword", "uncommon", 18, 1.0, 86, 0.38, 120, 0, 1.55, 0),
		_w("hunter_dagger", "Hunter Dagger", "normal", "melee", "dagger", "common", 8, 2.25, 50, 0.74, 40, 0, 1.3, 0),
		_w("moon_sickle", "Moon Sickle", "normal", "melee", "dagger", "uncommon", 11, 2.0, 56, 0.68, 55, 0, 1.35, 0),
		_w("grave_axe", "Grave Axe", "normal", "melee", "axe", "uncommon", 26, 0.5, 78, 0.14, 170, 0, 1.8, 0),
		_w("oath_axe", "Oath Axe", "normal", "melee", "axe", "rare", 34, 0.4, 84, 0.08, 200, 0, 1.85, 0),
		_w("crypt_greatsword", "Crypt Greatsword", "normal", "melee", "greatsword", "rare", 36, 0.48, 112, 0.16, 190, 0, 1.75, 0),
		_w("knights_edge", "Knight's Edge", "normal", "melee", "sword", "epic", 28, 1.1, 92, 0.36, 140, 0, 1.6, 0),
		_w("grave_spear", "Grave Spear", "normal", "melee", "spear", "rare", 20, 0.82, 148, 0.62, 130, 0, 1.55, 0),
		_w("soul_cleaver", "Soul Cleaver", "normal", "melee", "greatsword", "legendary", 48, 0.55, 120, 0.12, 210, 0, 1.8, 0),
		_w("ember_brand", "Ember Brand", "magical", "melee", "sword", "uncommon", 16, 1.12, 100, 0.34, 90, 4, 1.45, 0, "blaze"),
		_w("blaze_sword", "Blaze Sword", "magical", "melee", "sword", "epic", 22, 0.9, 136, 0.32, 120, 7, 1.6, 0, "blaze"),
		_w("bone_wand", "Bone Wand", "magical", "magic", "wand_bone", "common", 12, 1.35, 0, 0.0, 30, 8, 1.4, 420, "bone", 1),
		_w("ash_staff", "Ash Staff", "magical", "magic", "staff", "uncommon", 20, 0.9, 0, 0.0, 40, 11, 1.5, 340, "bolt", 1),
		_w("cinder_spit", "Cinder Spit", "magical", "magic", "wand_cinder", "uncommon", 12, 1.3, 0, 0.0, 24, 7, 1.3, 240, "cinder", 1),
		_w("frost_needle", "Frost Needle", "magical", "magic", "wand_frost", "rare", 16, 1.7, 0, 0.0, 36, 9, 1.35, 540, "frost", 2),
		_w("void_sceptre", "Void Sceptre", "magical", "magic", "staff", "rare", 28, 0.85, 0, 0.0, 55, 14, 1.55, 320, "bolt", 2),
		_w("hex_lance", "Hex Lance", "magical", "magic", "wand_hex", "epic", 18, 1.15, 0, 0.0, 40, 12, 1.4, 460, "hex", 1),
		_w("soul_orb", "Soul Orb", "magical", "magic", "staff", "epic", 32, 0.72, 0, 0.0, 48, 16, 1.65, 200, "orb", 1),
		_w("eclipse_staff", "Eclipse Staff", "magical", "magic", "staff", "epic", 36, 0.95, 0, 0.0, 70, 16, 1.6, 380, "bolt", 2),
		_w("choir_orb", "Grave Orb", "magical", "magic", "staff", "legendary", 40, 0.7, 0, 0.0, 60, 18, 1.7, 180, "orb", 2),
		_w("pyre_fan", "Pyre Fan", "magical", "magic", "staff", "legendary", 24, 0.88, 0, 0.0, 40, 18, 1.45, 250, "flames", 1),
		_w("starfall_wand", "Starfall Wand", "magical", "magic", "wand_star", "legendary", 22, 1.4, 0, 0.0, 50, 14, 1.45, 380, "star", 1),
		_w("void_fang", "Void Fang", "magical", "melee", "dagger", "rare", 13, 1.85, 62, 0.5, 70, 5, 1.4, 0, "void"),
		_w("grave_hook", "Grave Hook", "normal", "melee", "axe", "epic", 24, 0.72, 98, 0.2, 260, 0, 1.7, 0, "hook"),
		_w("rift_brand", "Rift Brand", "magical", "melee", "sword", "legendary", 26, 1.05, 108, 0.28, 150, 6, 1.55, 0, "void"),
		_w("ash_halo", "Ash Halo", "magical", "magic", "staff", "rare", 18, 1.0, 0, 0.0, 40, 10, 1.4, 280, "nova", 1),
		_w("saint_nova", "Saint Nova", "magical", "magic", "staff", "legendary", 26, 0.86, 0, 0.0, 48, 15, 1.5, 300, "nova", 2),
		_w("sand_khopesh", "Sand Khopesh", "normal", "melee", "khopesh", "rare", 32, 1.08, 96, 0.32, 155, 0, 1.6, 0, "bolt", 1, 1),
		_w("dune_spear", "Dune Spear", "normal", "melee", "spear", "epic", 36, 0.84, 166, 0.56, 165, 0, 1.6, 0, "bolt", 1, 1),
		_w("scarab_fang", "Scarab Fang", "normal", "melee", "dagger", "epic", 20, 2.1, 60, 0.6, 75, 0, 1.35, 0, "bolt", 1, 1),
		_w("sun_spit", "Sun Spit", "magical", "magic", "wand_cinder", "rare", 20, 1.2, 0, 0.0, 30, 9, 1.35, 230, "cinder", 1, 1),
		_w("pharaoh_crook", "Pharaoh Crook", "magical", "magic", "staff", "epic", 34, 0.8, 0, 0.0, 50, 14, 1.55, 190, "orb", 1, 1),
		_w("rivet_maul", "Rivet Maul", "normal", "melee", "hammer", "epic", 54, 0.44, 90, 0.1, 240, 0, 1.85, 0, "bolt", 1, 2),
		_w("boiler_brand", "Boiler Brand", "magical", "melee", "sword", "epic", 38, 0.92, 120, 0.28, 150, 8, 1.55, 0, "blaze", 1, 2),
		_w("steam_needle", "Steam Needle", "magical", "magic", "wand_frost", "rare", 22, 1.55, 0, 0.0, 36, 10, 1.35, 500, "frost", 2, 2),
		_w("gauge_staff", "Gauge Staff", "magical", "magic", "staff", "epic", 40, 0.82, 0, 0.0, 55, 15, 1.55, 360, "bolt", 2, 2),
		_w("hymn_blade", "Pit Blade", "normal", "melee", "sword", "legendary", 62, 1.12, 104, 0.3, 170, 0, 1.6, 0, "bolt", 1, 3),
		_w("glass_greatsword", "Iron Greatsword", "normal", "melee", "greatsword", "legendary", 86, 0.5, 132, 0.12, 230, 0, 1.85, 0, "bolt", 1, 3),
		_w("cantor_staff", "Pit Staff", "magical", "magic", "staff", "legendary", 72, 0.72, 0, 0.0, 64, 18, 1.65, 210, "orb", 2, 3),
		_w("violet_lance", "Chain Lance", "magical", "magic", "wand_hex", "legendary", 50, 1.05, 0, 0.0, 50, 14, 1.45, 440, "hex", 1, 3),
		_w("pale_nova", "Drip Nova", "magical", "magic", "staff", "legendary", 54, 0.8, 0, 0.0, 54, 16, 1.5, 280, "nova", 2, 3),
		_w("chapel_mace", "Chapel Mace", "normal", "melee", "mace", "uncommon", 20, 0.82, 74, 0.22, 160, 0, 1.7, 0),
		_w("bone_flail", "Bone Flail", "normal", "melee", "flail", "rare", 24, 0.7, 98, 0.18, 170, 0, 1.75, 0),
		_w("grave_hammer", "Grave Hammer", "normal", "melee", "hammer", "rare", 32, 0.46, 72, 0.12, 220, 0, 1.9, 0),
		_w("rib_scythe", "Rib Scythe", "normal", "melee", "scythe", "epic", 30, 0.78, 110, 0.2, 155, 0, 1.65, 0),
		_w("choir_rapier", "Choir Rapier", "normal", "melee", "rapier", "rare", 16, 1.7, 102, 0.55, 70, 0, 1.4, 0),
		_w("ossuary_cleaver", "Ossuary Cleaver", "normal", "melee", "cleaver", "epic", 34, 0.72, 80, 0.16, 185, 0, 1.75, 0),
		_w("crypt_pike", "Crypt Pike", "normal", "melee", "pike", "uncommon", 17, 0.9, 158, 0.68, 120, 0, 1.5, 0),
		_w("candle_wand", "Candle Wand", "magical", "magic", "candle", "common", 11, 1.4, 0, 0.0, 28, 7, 1.35, 400, "cinder", 1),
		_w("mourner_bell", "Mourner's Bell", "magical", "magic", "bell", "uncommon", 16, 0.95, 0, 0.0, 36, 9, 1.45, 260, "nova", 1),
		_w("jackal_claws", "Jackal Claws", "normal", "melee", "claws", "rare", 17, 2.05, 54, 0.4, 64, 0, 1.3, 0, "bolt", 1, 1),
		_w("dune_glaive", "Dune Glaive", "normal", "melee", "glaive", "epic", 38, 0.8, 132, 0.28, 165, 0, 1.65, 0, "bolt", 1, 1),
		_w("sun_mace", "Sun Mace", "normal", "melee", "mace", "legendary", 48, 0.72, 82, 0.18, 200, 0, 1.75, 0, "bolt", 1, 1),
		_w("scarab_whip", "Scarab Whip", "normal", "melee", "whip", "rare", 18, 1.22, 126, 0.3, 90, 0, 1.45, 0, "bolt", 1, 1),
		_w("pharaoh_trident", "Pharaoh Trident", "normal", "melee", "trident", "epic", 30, 0.9, 142, 0.4, 145, 0, 1.55, 0, "bolt", 1, 1),
		_w("golden_khopesh", "Golden Khopesh", "normal", "melee", "khopesh", "relic", 60, 1.02, 102, 0.3, 175, 0, 1.6, 0, "bolt", 1, 1),
		_w("sun_crook", "Sun Crook", "magical", "magic", "crook", "legendary", 40, 0.82, 0, 0.0, 52, 15, 1.55, 210, "orb", 2, 1),
		_w("dune_lantern", "Dune Lantern", "magical", "magic", "lantern", "epic", 28, 0.9, 0, 0.0, 40, 12, 1.4, 240, "cinder", 1, 1),
		_w("valve_wrench", "Valve Wrench", "normal", "melee", "hammer", "rare", 38, 0.54, 78, 0.14, 210, 0, 1.8, 0, "bolt", 1, 2),
		_w("saw_blade", "Saw Blade", "normal", "melee", "saw", "epic", 30, 1.32, 74, 0.24, 115, 0, 1.45, 0, "bolt", 1, 2),
		_w("chain_whip", "Chain Whip", "normal", "melee", "whip", "epic", 26, 1.12, 134, 0.26, 105, 0, 1.5, 0, "bolt", 1, 2),
		_w("cistern_pike", "Cistern Pike", "normal", "melee", "pike", "epic", 36, 0.86, 170, 0.6, 155, 0, 1.55, 0, "bolt", 1, 2),
		_w("furnace_heart", "Furnace Heart", "normal", "melee", "hammer", "relic", 82, 0.48, 86, 0.1, 250, 0, 1.9, 0, "blaze", 1, 2),
		_w("steam_saw", "Steam Saw", "magical", "melee", "saw", "legendary", 46, 1.02, 88, 0.22, 140, 8, 1.55, 0, "blaze", 1, 2),
		_w("boiler_bell", "Boiler Bell", "magical", "magic", "bell", "legendary", 48, 0.78, 0, 0.0, 52, 16, 1.55, 240, "nova", 2, 2),
		_w("cell_rapier", "Cell Rapier", "normal", "melee", "rapier", "epic", 34, 1.75, 110, 0.48, 85, 0, 1.4, 0, "bolt", 1, 3),
		_w("grate_halberd", "Grate Halberd", "normal", "melee", "halberd", "legendary", 74, 0.62, 140, 0.22, 195, 0, 1.7, 0, "bolt", 1, 3),
		_w("drip_scythe", "Drip Scythe", "normal", "melee", "scythe", "legendary", 68, 0.82, 120, 0.18, 175, 0, 1.65, 0, "bolt", 1, 3),
		_w("oubliette_flail", "Oubliette Flail", "normal", "melee", "flail", "legendary", 62, 0.68, 112, 0.16, 210, 0, 1.75, 0, "bolt", 1, 3),
		_w("heart_cleaver", "Heart Cleaver", "normal", "melee", "cleaver", "relic", 102, 0.56, 98, 0.12, 240, 0, 1.85, 0, "bolt", 1, 3),
		_w("warden_glaive", "Warden Glaive", "normal", "melee", "glaive", "relic", 88, 0.76, 148, 0.24, 185, 0, 1.7, 0, "bolt", 1, 3),
		_w("black_lantern", "Black Lantern", "magical", "magic", "lantern", "relic", 76, 0.78, 0, 0.0, 62, 16, 1.6, 230, "orb", 2, 3),
		_w("iron_trident", "Iron Trident", "magical", "magic", "trident", "relic", 52, 1.02, 0, 0.0, 46, 14, 1.45, 480, "frost", 2, 3),
	]


static func _talismans() -> Array:
	return [
		_t("copper_band", "Copper Band", "common", "damage", 0.08, "Damage +8%"),
		_t("vital_pendant", "Vital Pendant", "uncommon", "health", 25.0, "Max health +25"),
		_t("wraith_charm", "Wraith Charm", "uncommon", "spirit_kill", 4.0, "Spirit on kill +4"),
		_t("wind_sigil", "Wind Sigil", "rare", "speed", 0.16, "Move speed +16%"),
		_t("iron_oath", "Iron Oath", "rare", "reduction", 0.15, "Damage taken -15%"),
		_t("hawk_eye", "Hawk Eye", "epic", "crit", 0.12, "Crit chance +12%"),
		_t("martyr_stone", "Martyr Stone", "epic", "health", 45.0, "Max health +45"),
		_t("tyrant_seal", "Tyrant Seal", "legendary", "damage", 0.25, "Damage +25%"),
		_t("grave_ward", "Grave Ward", "legendary", "reduction", 0.22, "Damage taken -22%"),
		_t("bone_needle", "Bone Needle", "uncommon", "lifesteal", 6.0, "Heals 6 on a kill"),
		_t("grave_bell", "Grave Bell", "rare", "spirit", 20.0, "Max spirit +20"),
		_t("lantern_wick", "Lantern Wick", "rare", "haste", 0.14, "Attacks come faster"),
		_t("scarab_heart", "Scarab Heart", "rare", "damage", 0.12, "Damage +12%", 1),
		_t("sun_coin", "Sun Coin", "rare", "gems", 1.0, "Kills drop +1 diamond", 1),
		_t("dune_heart", "Dune Heart", "epic", "lifesteal", 8.0, "Heals 8 on a kill", 1),
		_t("pressure_seal", "Pressure Seal", "epic", "reduction", 0.18, "Damage taken -18%", 2),
		_t("gauge_heart", "Gauge Heart", "rare", "regen", 2.0, "Slowly restores health", 2),
		_t("rivet_tempo", "Rivet Tempo", "epic", "haste", 0.18, "Attacks come faster", 2),
		_t("hymn_stone", "Pit Stone", "legendary", "crit", 0.16, "Crit chance +16%", 3),
		_t("warden_pulse", "Warden Pulse", "epic", "lifesteal", 10.0, "Heals 10 on a kill", 3),
		_t("iron_lung", "Iron Lung", "legendary", "spirit", 30.0, "Max spirit +30", 3),
		_t("bone_charm", "Bone Charm", "common", "spirit_hit", 2.0, "A hit returns 2 spirit"),
		_t("mourner_bead", "Mourner Bead", "uncommon", "crit_power", 0.35, "Crits hit harder"),
		_t("rib_thread", "Rib Thread", "rare", "reach", 0.12, "Melee reaches farther"),
		_t("ash_coin", "Ash Coin", "uncommon", "gems", 1.0, "Kills drop +1 diamond"),
		_t("crypt_heart", "Crypt Heart", "epic", "lifesteal", 7.0, "Heals 7 on a kill"),
		_t("sand_purse", "Sand Purse", "rare", "gems", 1.0, "Kills drop +1 diamond", 1),
		_t("jackal_tooth", "Jackal Tooth", "epic", "crit", 0.1, "Crit chance +10%", 1),
		_t("pharaoh_eye", "Pharaoh Eye", "legendary", "crit_power", 0.5, "Crits hit much harder", 1),
		_t("dune_reach", "Dune Reach", "rare", "reach", 0.16, "Melee reaches farther", 1),
		_t("sun_siphon", "Sun Siphon", "epic", "spirit_hit", 3.0, "A hit returns 3 spirit", 1),
		_t("leak_ward", "Leak Ward", "rare", "reduction", 0.12, "Damage taken -12%", 2),
		_t("boiler_heart", "Boiler Heart", "legendary", "regen", 2.6, "Restores health faster", 2),
		_t("pipe_luck", "Pipe Luck", "epic", "gems", 2.0, "Kills drop +2 diamonds", 2),
		_t("valve_reach", "Valve Reach", "uncommon", "reach", 0.1, "Melee reaches farther", 2),
		_t("chain_oath", "Chain Oath", "legendary", "reduction", 0.2, "Damage taken -20%", 3),
		_t("heart_shard", "Heart Shard", "relic", "damage", 0.32, "Damage +32%", 3),
		_t("black_lung", "Black Lung", "relic", "spirit", 42.0, "Max spirit +42", 3),
		_t("warden_tooth", "Warden Tooth", "relic", "lifesteal", 14.0, "Heals 14 on a kill", 3),
		_t("drip_focus", "Drip Focus", "relic", "crit", 0.2, "Crit chance +20%", 3),
		_t("grate_reach", "Grate Reach", "epic", "reach", 0.18, "Melee reaches farther", 3),
		_t("pit_tempo", "Pit Tempo", "legendary", "haste", 0.22, "Attacks come faster", 3),
	]


static func _w(id: String, name: String, slot: String, attack: String, icon: String, rarity: String, damage: float, speed: float, range: float, arc: float, knock: float, spirit: float, heavy: float, shot_speed: float, style: String = "bolt", pierce: int = 1, min_world: int = 0) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"slot": slot,
		"attack": attack,
		"icon": icon,
		"rarity": rarity,
		"damage": damage,
		"speed": speed,
		"range": range,
		"arc": arc,
		"knock": knock,
		"spirit": spirit,
		"heavy": heavy,
		"shot_speed": shot_speed,
		"style": style,
		"pierce": pierce,
		"min_world": min_world,
	}


static func _t(id: String, name: String, rarity: String, effect: String, value: float, blurb: String, min_world: int = 0) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"rarity": rarity,
		"effect": effect,
		"value": value,
		"blurb": blurb,
		"icon": "talisman",
		"min_world": min_world,
	}


static func _armors() -> Array:
	return [
		_a("cloth_hood", "Cloth Hood", "helm", "common", 0.08, 0.0, 0.0, "Melee hits -8%"),
		_a("iron_cap", "Iron Cap", "helm", "uncommon", 0.16, 0.0, 0.0, "Melee hits -16%"),
		_a("warden_helm", "Warden Helm", "helm", "rare", 0.28, 0.0, 0.0, "Melee hits -28%"),
		_a("hex_visor", "Hex Visor", "helm", "rare", 0.0, 0.26, 0.0, "Magic shots -26%"),
		_a("crown_ash", "Crown of Ash", "helm", "epic", 0.0, 0.38, 0.0, "Magic shots -38%"),
		_a("grave_sallet", "Grave Sallet", "helm", "legendary", 0.42, 0.08, 12.0, "Melee hits -42%"),
		_a("ragged_vest", "Ragged Vest", "chest", "common", 0.10, 0.0, 0.0, "Melee hits -10%"),
		_a("bone_mail", "Bone Mail", "chest", "uncommon", 0.20, 0.0, 0.0, "Melee hits -20%"),
		_a("spellward", "Spellward Plate", "chest", "rare", 0.0, 0.30, 0.0, "Magic shots -30%"),
		_a("crypt_cuirass", "Crypt Cuirass", "chest", "epic", 0.36, 0.0, 0.0, "Melee hits -36%"),
		_a("void_harness", "Void Harness", "chest", "epic", 0.0, 0.40, 0.0, "Magic shots -40%"),
		_a("titan_shell", "Titan Shell", "chest", "legendary", 0.28, 0.22, 0.0, "Melee -28%   Magic -22%"),
		_a("linen_wrap", "Linen Wrap", "helm", "uncommon", 0.18, 0.0, 0.0, "Melee hits -18%", 1),
		_a("scarab_mail", "Scarab Mail", "chest", "rare", 0.26, 0.0, 8.0, "Melee hits -26%", 1),
		_a("breather_helm", "Breather Helm", "helm", "epic", 0.0, 0.34, 0.0, "Magic shots -34%", 2),
		_a("boiler_plate", "Boiler Plate", "chest", "epic", 0.32, 0.12, 0.0, "Melee -32%   Magic -12%", 2),
		_a("glass_veil", "Iron Visor", "helm", "legendary", 0.0, 0.46, 0.0, "Magic shots -46%", 3),
		_a("cantor_plate", "Warden Plate", "chest", "legendary", 0.34, 0.28, 18.0, "Melee -34%   Magic -28%", 3),
		_a("sun_visor", "Sun Visor", "helm", "relic", 0.1, 0.4, 10.0, "Magic shots -40%", 1),
		_a("furnace_mantle", "Furnace Mantle", "chest", "relic", 0.36, 0.16, 16.0, "Melee -36%   Magic -16%", 2),
		_a("heart_circlet", "Heart Circlet", "helm", "relic", 0.18, 0.34, 22.0, "Melee -18%   Magic -34%", 3),
		_a("heart_cuirass", "Heart Cuirass", "chest", "relic", 0.4, 0.22, 28.0, "Melee -40%   Magic -22%", 3),
	]


static func _a(id: String, name: String, slot: String, rarity: String, melee: float, magic: float, hp: float, blurb: String, min_world: int = 0) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"slot": slot,
		"rarity": rarity,
		"melee": melee,
		"magic": magic,
		"hp": hp,
		"blurb": blurb,
		"min_world": min_world,
	}
