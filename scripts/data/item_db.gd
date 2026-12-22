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
	var strength := clampf(dmg / 50.0, 0.05, 1.0) * 10.0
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
		strength = clampf((dmg * 1.12) / 50.0, 0.05, 1.0) * 10.0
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
	if roll < cut + 0.48:
		return _wrap_weapon(_pick(_weapons(), rarity, world_index))
	return _wrap_armor(_pick(_armors(), rarity, world_index))


static func roll_stall(world_index: int) -> Dictionary:
	var depth := 8 + world_index * 3
	var guard := 0
	while guard < 12:
		guard += 1
		var rarity := _roll_rarity(depth, 5, world_index)
		if world_index <= 0 and rarity == "legendary":
			rarity = "epic"
		if world_index >= 1 and rarity == "common":
			rarity = "uncommon"
		var reward: Dictionary = _wrap_armor(_pick(_armors(), rarity, world_index))
		if randf() < 0.58:
			reward = _wrap_weapon(_pick(_weapons(), rarity, world_index))
		var got := str(reward.get("rarity", "common"))
		if world_index <= 0 and got == "legendary":
			continue
		if world_index >= 1 and got == "common":
			continue
		return reward
	return _wrap_weapon(_pick(_weapons(), "uncommon", world_index))


static func _roll_rarity(depth: int, luck: int, world_index: int = 0) -> String:
	var tiers: Array[String] = ["common", "uncommon", "rare", "epic", "legendary"]
	var band := 0
	if depth >= 11:
		band = 2
	elif depth >= 6:
		band = 1
	var table: Array = [
		[70, 26, 4, 0, 0],
		[40, 38, 18, 4, 0],
		[22, 34, 28, 14, 2],
	]
	if world_index == 1:
		table = [
			[18, 42, 30, 10, 0],
			[8, 28, 36, 22, 6],
			[2, 16, 32, 34, 16],
		]
	elif world_index == 2:
		table = [
			[4, 18, 40, 30, 8],
			[0, 10, 32, 38, 20],
			[0, 4, 22, 42, 32],
		]
	elif world_index >= 3:
		table = [
			[0, 6, 22, 44, 28],
			[0, 2, 14, 40, 44],
			[0, 0, 8, 32, 60],
		]
	var row: Array = table[band]
	var weights: Array[int] = [0, 0, 0, 0, 0]
	for i in 5:
		weights[i] = int(row[i])
	var nudge: int = luck * 6
	weights[0] = maxi(0, weights[0] - nudge)
	weights[1] = maxi(0, weights[1] - int(nudge * 0.35))
	weights[2] += int(nudge * 0.4)
	weights[3] += int(nudge * 0.3)
	weights[4] += int(nudge * 0.2)
	if world_index <= 0 and depth < 11:
		weights[4] = 0
	if world_index <= 0 and depth < 6:
		weights[3] = mini(weights[3], 2)
	if world_index >= 2 and depth >= 8:
		weights[0] = 0
	if world_index >= 3:
		weights[0] = 0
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
	var tiers: Array[String] = ["common", "uncommon", "rare", "epic", "legendary"]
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
	elif rarity == "legendary":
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
		_w("sand_khopesh", "Sand Khopesh", "normal", "melee", "sword", "rare", 30, 1.12, 94, 0.34, 150, 0, 1.6, 0, "bolt", 1, 1),
		_w("dune_spear", "Dune Spear", "normal", "melee", "spear", "epic", 32, 0.86, 162, 0.58, 160, 0, 1.6, 0, "bolt", 1, 1),
		_w("scarab_fang", "Scarab Fang", "normal", "melee", "dagger", "epic", 18, 2.15, 58, 0.62, 70, 0, 1.35, 0, "bolt", 1, 1),
		_w("sun_spit", "Sun Spit", "magical", "magic", "wand_cinder", "rare", 20, 1.2, 0, 0.0, 30, 9, 1.35, 230, "cinder", 1, 1),
		_w("pharaoh_crook", "Pharaoh Crook", "magical", "magic", "staff", "epic", 34, 0.8, 0, 0.0, 50, 14, 1.55, 190, "orb", 1, 1),
		_w("rivet_maul", "Rivet Maul", "normal", "melee", "axe", "epic", 46, 0.42, 88, 0.1, 230, 0, 1.85, 0, "bolt", 1, 2),
		_w("boiler_brand", "Boiler Brand", "magical", "melee", "sword", "epic", 30, 0.95, 118, 0.3, 140, 8, 1.55, 0, "blaze", 1, 2),
		_w("steam_needle", "Steam Needle", "magical", "magic", "wand_frost", "rare", 22, 1.55, 0, 0.0, 36, 10, 1.35, 500, "frost", 2, 2),
		_w("gauge_staff", "Gauge Staff", "magical", "magic", "staff", "epic", 40, 0.82, 0, 0.0, 55, 15, 1.55, 360, "bolt", 2, 2),
		_w("hymn_blade", "Pit Blade", "normal", "melee", "sword", "legendary", 44, 1.18, 100, 0.32, 160, 0, 1.6, 0, "bolt", 1, 3),
		_w("glass_greatsword", "Iron Greatsword", "normal", "melee", "greatsword", "legendary", 64, 0.5, 128, 0.12, 220, 0, 1.8, 0, "bolt", 1, 3),
		_w("cantor_staff", "Pit Staff", "magical", "magic", "staff", "legendary", 52, 0.74, 0, 0.0, 60, 18, 1.65, 200, "orb", 2, 3),
		_w("violet_lance", "Chain Lance", "magical", "magic", "wand_hex", "legendary", 32, 1.1, 0, 0.0, 48, 14, 1.45, 440, "hex", 1, 3),
		_w("pale_nova", "Drip Nova", "magical", "magic", "staff", "legendary", 36, 0.84, 0, 0.0, 52, 16, 1.5, 280, "nova", 2, 3),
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
