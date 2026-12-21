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
	var sweep := clampf((0.75 - arc) / 0.95, 0.05, 1.0) * 10.0
	var range_s := clampf(rng / 130.0, 0.05, 1.0) * 10.0
	var strength := clampf(dmg / 50.0, 0.05, 1.0) * 10.0
	var speed_s := clampf(spd / 1.85, 0.05, 1.0) * 10.0
	if str(w.get("attack", "")) == "magic":
		range_s = clampf(float(w.get("shot_speed", 300.0)) / 500.0, 0.05, 1.0) * 10.0
		strength = clampf((dmg * 1.12) / 50.0, 0.05, 1.0) * 10.0
		var style := str(w.get("style", "bolt"))
		if style == "flames":
			sweep = 7.5
		elif style == "shard":
			sweep = 2.0
		elif style == "orb":
			sweep = 4.0
		else:
			sweep = 3.0
	return {
		"sweep": sweep,
		"range": range_s,
		"strength": strength,
		"speed": speed_s,
	}


static func describe(reward: Dictionary) -> String:
	var rarity := str(reward.get("rarity", "common")).to_upper()
	var title := str(reward.get("title", "Reward"))
	var blurb := str(reward.get("blurb", ""))
	return "%s\n%s\n%s" % [rarity, title, blurb]


static func roll_reward(depth: int, luck: int) -> Dictionary:
	var rarity := _roll_rarity(depth, luck)
	var roll := randf()
	if roll < 0.34:
		return _consumable_reward(rarity)
	if roll < 0.58:
		return _wrap_talisman(_pick(_talismans(), rarity))
	return _wrap_weapon(_pick(_weapons(), rarity))


static func _roll_rarity(depth: int, luck: int) -> String:
	var tiers: Array[String] = ["common", "uncommon", "rare", "epic", "legendary"]
	var weights: Array[int] = [48, 28, 14, 7, 3]
	var bonus: int = (depth - 1) * 4 + luck * 6
	weights[0] = maxi(6, weights[0] - bonus)
	weights[2] += maxi(0, int(bonus * 0.35))
	weights[3] += maxi(0, int(bonus * 0.22))
	weights[4] += maxi(0, int(bonus * 0.12))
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
		blurb += "Magic  Spirit %d" % int(w["spirit"])
	else:
		blurb += "Melee"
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


static func _weapons() -> Array:
	return [
		_w("rusty_sword", "Rusty Sword", "normal", "melee", "sword", "common", 14, 1.15, 86, 0.34, 110, 0, 1.55, 0),
		_w("iron_sword", "Iron Sword", "normal", "melee", "sword", "uncommon", 19, 1.05, 90, 0.30, 120, 0, 1.6, 0),
		_w("hunter_dagger", "Hunter Dagger", "normal", "melee", "dagger", "common", 9, 1.75, 64, 0.62, 50, 0, 1.35, 0),
		_w("grave_axe", "Grave Axe", "normal", "melee", "axe", "uncommon", 26, 0.78, 88, 0.22, 170, 0, 1.75, 0),
		_w("crypt_greatsword", "Crypt Greatsword", "normal", "melee", "greatsword", "rare", 36, 0.62, 112, 0.08, 190, 0, 1.8, 0),
		_w("knights_edge", "Knight's Edge", "normal", "melee", "sword", "epic", 30, 1.12, 96, 0.28, 140, 0, 1.65, 0),
		_w("soul_cleaver", "Soul Cleaver", "normal", "melee", "greatsword", "legendary", 48, 0.86, 118, 0.12, 210, 0, 1.85, 0),
		_w("bone_wand", "Bone Wand", "magical", "magic", "wand", "common", 14, 1.4, 0, 0.0, 30, 8, 1.45, 440, "bolt"),
		_w("ash_staff", "Ash Staff", "magical", "magic", "staff", "uncommon", 22, 0.95, 0, 0.0, 40, 12, 1.55, 360, "bolt"),
		_w("cinder_spit", "Cinder Spit", "magical", "magic", "wand", "uncommon", 13, 1.45, 0, 0.0, 24, 7, 1.3, 240, "flames"),
		_w("frost_needle", "Frost Needle", "magical", "magic", "wand", "rare", 18, 1.65, 0, 0.0, 36, 9, 1.4, 520, "shard"),
		_w("void_sceptre", "Void Sceptre", "magical", "magic", "staff", "rare", 32, 0.9, 0, 0.0, 55, 15, 1.6, 340, "bolt"),
		_w("soul_orb", "Soul Orb", "magical", "magic", "staff", "epic", 34, 0.78, 0, 0.0, 48, 16, 1.7, 210, "orb"),
		_w("eclipse_staff", "Eclipse Staff", "magical", "magic", "staff", "epic", 42, 1.0, 0, 0.0, 70, 16, 1.65, 380, "bolt"),
		_w("pyre_fan", "Pyre Fan", "magical", "magic", "staff", "legendary", 28, 0.92, 0, 0.0, 40, 18, 1.45, 260, "flames"),
		_w("starfall_wand", "Starfall Wand", "magical", "magic", "wand", "legendary", 36, 1.45, 0, 0.0, 50, 14, 1.5, 480, "shard"),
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


static func _w(id: String, name: String, slot: String, attack: String, icon: String, rarity: String, damage: float, speed: float, range: float, arc: float, knock: float, spirit: float, heavy: float, shot_speed: float, style: String = "bolt") -> Dictionary:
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
