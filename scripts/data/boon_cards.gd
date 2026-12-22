extends RefCounted
class_name BoonCards

static var _by_id: Dictionary = {}
static var _order: Array[String] = []


static func _boot() -> void:
	if not _order.is_empty():
		return
	_add("keen_edge", "Keen Edge", "Boon", "blade", "sword", "The blade remembers how to cut.", "Damage +18%", "", {"dmg": 0.18}, {})
	_add("long_arm", "Long Arm", "Boon", "blade", "spear", "You strike from a step farther.", "Reach +22%", "", {"reach": 0.22}, {})
	_add("quick_wrist", "Quick Wrist", "Boon", "blade", "wing", "The swing comes back sooner.", "Attack speed +16%", "", {"haste": 0.16}, {})
	_add("heavy_hand", "Heavy Hand", "Pact", "blade", "hammer", "One swing, and it stays swung.", "Damage +22%", "Attack speed -12%", {"dmg": 0.22, "haste": -0.12}, {})
	_add("glass_vow", "Glass Vow", "Pact", "blade", "glass", "Everything breaks, including you.", "Damage +30%", "You take +15% damage", {"dmg": 0.30, "reduction": -0.15}, {})
	_add("blood_price", "Blood Price", "Pact", "blade", "heart", "You spend what keeps you standing.", "Damage +24%", "Max health -20", {"dmg": 0.24, "hp": -20.0}, {})
	_add("last_rite", "Last Rite", "Omen", "blade", "drop", "The end of you hits harder.", "Below 40% health, damage +35%", "", {"low": 0.35}, {})
	_add("crit_eye", "Crit Eye", "Boon", "body", "eye", "You see the seam in the bone.", "Crit chance +12%", "", {"crit": 0.12}, {})
	_add("iron_skin", "Iron Skin", "Boon", "body", "shield", "Hits land, then stop.", "Damage taken -10%", "", {"reduction": 0.10}, {})
	_add("thick_blood", "Thick Blood", "Pact", "body", "heart", "More blood. Slower feet.", "Max health +26", "Move speed -8%", {"hp": 26.0, "speed": -0.08}, {})
	_add("deep_well", "Deep Well", "Boon", "body", "moon", "The well under your ribs fills.", "Max spirit +30", "", {"spirit": 30.0}, {})
	_add("second_wind", "Second Wind", "Boon", "body", "heart", "A death nearby puts something back.", "Heal 6 on a kill", "", {"life": 6.0}, {})
	_add("regrowth", "Regrowth", "Boon", "body", "leaf", "The cut closes while you walk.", "Health regenerates", "", {"regen": 1.6}, {})
	_add("ward_sigil", "Ward Sigil", "Boon", "body", "star", "Shots lose their nerve.", "Magic resist +14%", "", {"magic": 0.14}, {})
	_add("shield_charm", "Shield Charm", "Boon", "body", "shield", "Close blows glance off.", "Melee resist +14%", "", {"melee": 0.14}, {})
	_add("spirit_siphon", "Spirit Siphon", "Boon", "body", "drop", "The swing drinks a little back.", "Hits return 2 spirit", "", {"spirit_hit": 2.0}, {})
	_add("light_step", "Light Step", "Boon", "body", "boot", "The floor gives under you.", "Move speed +14%", "", {"speed": 0.14}, {})
	_add("sprinter", "Sprinter", "Pact", "body", "boot", "You arrive early and hit late.", "Move speed +18%", "Damage -10%", {"speed": 0.18, "dmg": -0.10}, {})
	_add("starved", "Starved Bell", "Pact", "body", "bell", "The bell feeds on you.", "Spirit on kill +14", "Max health -16", {"spirit_kill": 14.0, "hp": -16.0}, {})
	_add("gem_tongue", "Gem Tongue", "Boon", "purse", "gem", "The dead pay you by name.", "+1 diamond on each kill", "", {"gems": 1}, {})
	_add("greedy_vein", "Greedy Vein", "Pact", "purse", "gem", "You want the stones. They last longer.", "Diamonds +50%", "Enemy health +16%", {"gem_mult": 1.5}, {"foe_hp": 1.16})
	_add("quiet_floor", "Quiet Floor", "Omen", "purse", "moon", "The halls are thin, and so is the pay.", "One fewer enemy a room", "Diamonds -40%", {"gem_mult": 0.6}, {"foes": -1})
	_add("packed_halls", "Packed Halls", "Pact", "floor", "skull", "Crowded, and they pay for it.", "Diamonds +35%", "+1 enemy in each room", {"gem_mult": 1.35}, {"foes": 1})
	_add("lucky_lock", "Lucky Lock", "Boon", "floor", "chest", "The lock was already half open.", "Chests roll rarer", "", {}, {"luck": 2})
	_add("twin_cache", "Twin Cache", "Pact", "floor", "chest", "More to take. More in the way.", "An extra chest each floor", "Enemy health +12%", {}, {"chests": 1, "foe_hp": 1.12})
	_add("dark_compact", "Dark Compact", "Pact", "floor", "moon", "You give the dark your eyes.", "Crit chance +14%", "Floors go dim", {"crit": 0.14}, {"dark": true})
	_add("elite_contract", "Elite Contract", "Pact", "floor", "skull", "Something larger walks with them.", "Damage +12%", "An extra elite each floor", {"dmg": 0.12}, {"elite": true})
	_add("warden_toll", "Warden's Toll", "Pact", "floor", "shield", "They hit like wardens. You endure it.", "Max health +32", "Enemies hit +18% harder", {"hp": 32.0}, {"foe_dmg": 1.18})
	_add("soft_bones", "Soft Bones", "Omen", "floor", "skull", "They crumble. So does your edge.", "Enemy health -15%", "Your damage -8%", {"dmg": -0.08}, {"foe_hp": 0.85})
	_add("open_cut", "Open Cut", "Pact", "floor", "drop", "More spirit. Harder hits coming back.", "Spirit on kill +12", "Enemies hit +12% harder", {"spirit_kill": 12.0}, {"foe_dmg": 1.12})
	_add("loaded", "Loaded Pockets", "Boon", "purse", "chest", "The hall slips you two more.", "+2 stims now", "", {}, {"stims": 2})
	_add("hearth_gift", "Hearth Gift", "Boon", "purse", "heart", "One more of each, from the hall.", "+1 stim and +1 vial", "", {}, {"stims": 1, "vials": 1})


static func _add(id: String, title: String, kind: String, family: String, mark: String, line: String, gain: String, toll: String, player: Dictionary, floor: Dictionary) -> void:
	_order.append(id)
	_by_id[id] = {
		"id": id,
		"name": title,
		"kind": kind,
		"family": family,
		"mark": mark,
		"line": line,
		"gain": gain,
		"toll": toll,
		"player": player,
		"floor": floor,
	}


static func ids() -> Array[String]:
	_boot()
	return _order.duplicate()


static func has_card(id: String) -> bool:
	_boot()
	return _by_id.has(id)


static func get_card(id: String) -> Dictionary:
	_boot()
	var raw: Variant = _by_id.get(id, {})
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {}


static func player_mods(id: String) -> Dictionary:
	var card := get_card(id)
	var raw: Variant = card.get("player", {})
	if raw is Dictionary:
		return raw
	return {}


static func floor_mods(id: String) -> Dictionary:
	var card := get_card(id)
	var raw: Variant = card.get("floor", {})
	if raw is Dictionary:
		return raw
	return {}


static func deal(count: int) -> Array[String]:
	_boot()
	var pool: Array[String] = _order.duplicate()
	pool.shuffle()
	var out: Array[String] = []
	var seen := {}
	for id in pool:
		var card: Dictionary = _by_id[id]
		var family := str(card.get("family", ""))
		if seen.has(family):
			continue
		seen[family] = true
		out.append(id)
		if out.size() >= count:
			return out
	for id in pool:
		if out.has(id):
			continue
		out.append(id)
		if out.size() >= count:
			break
	return out
