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


static func roll_reward(depth: int, luck: int) -> Dictionary:
	var rarity := _roll_rarity(depth, luck)
	var roll := randf()
	if roll < 0.22:
		return _consumable_reward(rarity)
	if roll < 0.40:
		return _wrap_talisman(_pick(_talismans(), rarity))
	if roll < 0.68:
		return _wrap_weapon(_pick(_weapons(), rarity))
	return _wrap_armor(_pick(_armors(), rarity))


static func _roll_rarity(depth: int, luck: int) -> String:
	var tiers: Array[String] = ["common", "uncommon", "rare", "epic", "legendary"]
	var weights: Array[int] = [48, 28, 14, 7, 3]
	var bonus: int = (depth - 1) * 7 + luck * 8
	weights[0] = maxi(4, weights[0] - bonus)
	weights[1] = maxi(6, weights[1] - int(bonus * 0.35))
	weights[2] += maxi(0, int(bonus * 0.5))
	weights[3] += maxi(0, int(bonus * 0.34))
	weights[4] += maxi(0, int(bonus * 0.22))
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


static func _pick(pool: Array, rarity: String) -> Dictionary:
	var exact: Array = []
	for item in pool:
		if item["rarity"] == rarity:
			exact.append(item)
	var source: Array = exact if not exact.is_empty() else pool
	return (source[randi() % source.size()] as Dictionary).duplicate(true)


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
		_w("choir_orb", "Choir Orb", "magical", "magic", "staff", "legendary", 40, 0.7, 0, 0.0, 60, 18, 1.7, 180, "orb", 2),
		_w("pyre_fan", "Pyre Fan", "magical", "magic", "staff", "legendary", 24, 0.88, 0, 0.0, 40, 18, 1.45, 250, "flames", 1),
		_w("starfall_wand", "Starfall Wand", "magical", "magic", "wand_star", "legendary", 22, 1.4, 0, 0.0, 50, 14, 1.45, 380, "star", 1),
		_w("void_fang", "Void Fang", "magical", "melee", "dagger", "rare", 13, 1.85, 62, 0.5, 70, 5, 1.4, 0, "void"),
		_w("grave_hook", "Grave Hook", "normal", "melee", "axe", "epic", 24, 0.72, 98, 0.2, 260, 0, 1.7, 0, "hook"),
		_w("rift_brand", "Rift Brand", "magical", "melee", "sword", "legendary", 26, 1.05, 108, 0.28, 150, 6, 1.55, 0, "void"),
		_w("ash_halo", "Ash Halo", "magical", "magic", "staff", "rare", 18, 1.0, 0, 0.0, 40, 10, 1.4, 280, "nova", 1),
		_w("saint_nova", "Saint Nova", "magical", "magic", "staff", "legendary", 26, 0.86, 0, 0.0, 48, 15, 1.5, 300, "nova", 2),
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
	]


static func _w(id: String, name: String, slot: String, attack: String, icon: String, rarity: String, damage: float, speed: float, range: float, arc: float, knock: float, spirit: float, heavy: float, shot_speed: float, style: String = "bolt", pierce: int = 1) -> Dictionary:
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
	}


static func _t(id: String, name: String, rarity: String, effect: String, value: float, blurb: String) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"rarity": rarity,
		"effect": effect,
		"value": value,
		"blurb": blurb,
		"icon": "talisman",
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
	]


static func _a(id: String, name: String, slot: String, rarity: String, melee: float, magic: float, hp: float, blurb: String) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"slot": slot,
		"rarity": rarity,
		"melee": melee,
		"magic": magic,
		"hp": hp,
		"blurb": blurb,
	}
