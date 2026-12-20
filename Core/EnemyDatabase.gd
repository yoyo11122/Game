class_name EnemyDatabase
extends RefCounted
## All enemy and boss stats in one place. Tune balance here, not in the AI scripts.
## IDs match the era config contract in README.md ("enemy_types" and "boss_id").
##
## ai:    swarm | charger | fast_charger | ranged | boss | chronarch
## shape: humanoid | beast | drone   (placeholder primitives until real models arrive)
## model_scene: set to a res:// .glb/.tscn path to replace the placeholder with a real model.

const SND_RAPTOR := ["res://Sounds/Level 1/raptor_dino_attack_1.mp3", "res://Sounds/Level 1/raptor_dino_attack_2.mp3"]

const ENEMIES := {
	# ---------- Era 1: Prehistoric ----------
	"dinosaur_charger": {
		"name": "Horned Charger", "ai": "charger", "shape": "beast",
		"health": 45.0, "speed": 3.5, "damage": 15.0, "attack_range": 2.0,
		"windup": 0.7, "cooldown": 1.8, "charge_range": 10.0, "charge_speed": 13.0,
		"color": Color(0.45, 0.35, 0.2), "scale": 1.2,
		"sounds": {"attack": SND_RAPTOR},
	},
	"raptor": {
		"name": "Raptor", "ai": "fast_charger", "shape": "beast",
		"health": 25.0, "speed": 6.5, "damage": 10.0, "attack_range": 1.6,
		"windup": 0.45, "cooldown": 1.2, "charge_range": 7.0, "charge_speed": 16.0, "charge_time": 0.5,
		"color": Color(0.3, 0.5, 0.25), "scale": 0.8,
		"sounds": {"attack": SND_RAPTOR},
	},
	# ---------- Era 2: Ancient Rome ----------
	"lion": {
		"name": "Arena Lion", "ai": "charger", "shape": "beast",
		"health": 50.0, "speed": 5.0, "damage": 16.0, "attack_range": 1.8,
		"windup": 0.55, "cooldown": 1.5, "charge_range": 9.0, "charge_speed": 16.0, "charge_time": 0.7,
		"color": Color(0.8, 0.6, 0.25), "scale": 1.0,
	},
	"wolf": {
		"name": "Wolf", "ai": "fast_charger", "shape": "beast",
		"health": 30.0, "speed": 7.0, "damage": 10.0, "attack_range": 1.5,
		"windup": 0.4, "cooldown": 1.1, "charge_range": 6.0, "charge_speed": 15.0, "charge_time": 0.45,
		"color": Color(0.45, 0.45, 0.48), "scale": 0.75,
	},
	# ---------- Era 3: World War I ----------
	"rifleman": {
		"name": "Rifleman", "ai": "ranged", "shape": "humanoid",
		"health": 35.0, "speed": 3.0, "damage": 10.0,
		"windup": 0.6, "cooldown": 2.2, "preferred_min": 8.0, "preferred_max": 15.0,
		"projectile_speed": 24.0, "projectile_color": Color(1.0, 0.85, 0.3),
		"color": Color(0.4, 0.42, 0.28),
	},
	"bayonet_soldier": {
		"name": "Bayonet Soldier", "ai": "charger", "shape": "humanoid",
		"health": 40.0, "speed": 4.0, "damage": 14.0, "attack_range": 1.8,
		"windup": 0.6, "cooldown": 1.6, "charge_range": 8.0, "charge_speed": 12.0, "charge_time": 0.7,
		"color": Color(0.45, 0.38, 0.3),
	},
	# ---------- Era 4: Space Wars ----------
	"alien_drone": {
		"name": "Alien Drone", "ai": "ranged", "shape": "drone", "hover": 1.2,
		"health": 30.0, "speed": 5.0, "damage": 7.0,
		"windup": 0.5, "cooldown": 1.5, "preferred_min": 6.0, "preferred_max": 12.0,
		"shots": 3, "spread": 12.0, "projectile_speed": 18.0, "projectile_color": Color(0.3, 1.0, 0.9),
		"color": Color(0.5, 0.3, 0.75),
	},
	"alien_stalker": {
		"name": "Alien Stalker", "ai": "fast_charger", "shape": "humanoid",
		"health": 35.0, "speed": 7.5, "damage": 12.0, "attack_range": 1.6,
		"windup": 0.4, "cooldown": 1.2, "charge_range": 7.0, "charge_speed": 17.0, "charge_time": 0.45,
		"color": Color(0.2, 0.6, 0.6),
	},
	# ---------- Era 5: Zombie Apocalypse ----------
	"zombie": {
		"name": "Zombie", "ai": "swarm", "shape": "humanoid",
		"health": 30.0, "speed": 2.2, "damage": 10.0, "attack_range": 1.6,
		"windup": 0.7, "cooldown": 1.4,
		"color": Color(0.4, 0.5, 0.35),
	},
	"mutant": {
		"name": "Mutant", "ai": "charger", "shape": "humanoid",
		"health": 70.0, "speed": 2.8, "damage": 18.0, "attack_range": 2.0,
		"windup": 0.8, "cooldown": 2.0, "charge_range": 8.0, "charge_speed": 11.0,
		"color": Color(0.55, 0.6, 0.3), "scale": 1.3,
	},
}

const BOSSES := {
	"prehistoric_champion": {
		"name": "T-Rex Alpha", "ai": "boss", "shape": "beast", "scale": 2.2,
		"health": 600.0, "speed": 3.5, "damage": 22.0, "attack_range": 3.0,
		"preferred_range": 4.0, "stomp_radius": 5.5, "charge_speed": 16.0,
		"color": Color(0.35, 0.3, 0.15),
		"sounds": {"attack": SND_RAPTOR},
		"phases": [
			{"name": "The Alpha", "attacks": ["charge", "stomp"]},
			{"at": 0.5, "name": "Primal Rage", "attacks": ["charge", "stomp", "summon"],
				"summon_ids": ["raptor"], "charge_count": 2, "speed_mult": 1.3, "color": Color(0.5, 0.25, 0.12)},
		],
	},
	"roman_champion": {
		"name": "Lion of the Colosseum", "ai": "boss", "shape": "beast", "scale": 1.8,
		"health": 550.0, "speed": 6.0, "damage": 18.0, "attack_range": 2.5,
		"preferred_range": 5.0, "stomp_radius": 4.0, "charge_speed": 20.0, "charge_time": 0.6,
		"charge_count": 3,
		"color": Color(0.85, 0.6, 0.2),
		"phases": [
			{"name": "The Champion", "attacks": ["charge", "stomp"]},
			{"at": 0.5, "name": "The Pack", "attacks": ["charge", "stomp", "summon"],
				"summon_ids": ["wolf"], "speed_mult": 1.25, "color": Color(0.85, 0.35, 0.15)},
		],
	},
	"wwi_champion": {
		"name": "Iron Commander", "ai": "boss", "shape": "humanoid", "scale": 1.6,
		"health": 550.0, "speed": 3.5, "damage": 15.0, "projectile_damage": 12.0,
		"preferred_range": 10.0, "projectile_speed": 22.0, "projectile_color": Color(1.0, 0.85, 0.3),
		"color": Color(0.3, 0.32, 0.3),
		"phases": [
			{"name": "Hold the Line", "attacks": ["volley", "grenade", "burst"]},
			{"at": 0.5, "name": "Last Stand", "attacks": ["volley", "grenade", "burst", "summon"],
				"summon_ids": ["rifleman", "bayonet_soldier"], "speed_mult": 1.25},
		],
	},
	"space_champion": {
		"name": "Xenarch Overlord", "ai": "boss", "shape": "drone", "scale": 2.0, "hover": 1.5,
		"health": 600.0, "speed": 4.5, "damage": 12.0, "projectile_damage": 10.0,
		"preferred_range": 11.0, "projectile_speed": 20.0, "projectile_color": Color(0.3, 1.0, 0.9),
		"color": Color(0.45, 0.2, 0.7),
		"phases": [
			{"name": "Orbital Assault", "attacks": ["burst", "ring", "volley"]},
			{"at": 0.5, "name": "Hive Call", "attacks": ["burst", "ring", "orbs", "summon"],
				"summon_ids": ["alien_drone", "alien_stalker"], "speed_mult": 1.3, "color": Color(0.7, 0.15, 0.6)},
		],
	},
	"zombie_champion": {
		"name": "The Abomination", "ai": "boss", "shape": "humanoid", "scale": 2.4,
		"health": 800.0, "speed": 2.5, "damage": 25.0, "projectile_damage": 12.0, "attack_range": 3.0,
		"preferred_range": 3.0, "stomp_radius": 5.0, "charge_speed": 12.0,
		"grenade_color": Color(0.5, 1.0, 0.2),
		"color": Color(0.45, 0.55, 0.3), "summon_count": 4, "max_minions": 8,
		"phases": [
			{"name": "Patient Zero", "attacks": ["stomp", "charge", "summon"], "summon_ids": ["zombie"]},
			{"at": 0.5, "name": "Feeding Frenzy", "attacks": ["stomp", "charge", "summon", "grenade"],
				"summon_ids": ["zombie", "mutant"], "speed_mult": 1.35, "color": Color(0.6, 0.4, 0.25)},
		],
	},
	"chronarch": {
		"name": "The Chronarch", "ai": "chronarch", "shape": "humanoid", "scale": 2.3,
		"health": 1500.0, "speed": 4.0, "damage": 22.0, "projectile_damage": 11.0, "attack_range": 2.8,
		"preferred_range": 8.0, "stomp_radius": 5.5, "charge_speed": 18.0, "stagger_time": 1.5,
		"projectile_color": Color(0.5, 0.85, 1.0), "summon_count": 3, "max_minions": 6,
		"color": Color(0.3, 0.2, 0.5),
		"phases": [
			{"name": "Echoes", "attacks": ["volley", "burst", "ring"],
				"summon_ids": ["rifleman", "alien_drone"]},
			{"at": 0.66, "name": "The Hunt", "attacks": ["charge", "stomp", "summon"],
				"summon_ids": ["raptor", "zombie", "wolf"], "charge_count": 2, "speed_mult": 1.2,
				"color": Color(0.5, 0.15, 0.25)},
			{"at": 0.33, "name": "Convergence", "attacks": ["orbs", "ring", "grenade", "blink", "summon"],
				"summon_ids": ["raptor", "lion", "rifleman", "alien_stalker", "zombie"],
				"hover": 2.5, "speed_mult": 1.35, "color": Color(0.55, 0.25, 0.8)},
		],
	},
}


static func has_id(id: String) -> bool:
	return ENEMIES.has(id) or BOSSES.has(id)


static func get_config(id: String) -> Dictionary:
	var src: Dictionary = ENEMIES.get(id, BOSSES.get(id, {}))
	if src.is_empty():
		return {}
	var cfg: Dictionary = src.duplicate(true)
	cfg["id"] = id
	return cfg
