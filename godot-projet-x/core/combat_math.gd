class_name CombatMath
extends RefCounted

## Règles mathématiques pures du combat : inversion physique de vitesse, Annulation (= 0) et équilibre du Boss.

const EQUILIBRIUM_BREAK_THRESHOLD: float = 1.0
const ANNIHILATION_RADIUS: float = 210.0
const ANNIHILATION_DAMAGE: int = 38
const ANNIHILATION_RESONANCE_BONUS: float = 42.0
const WALL_SLAM_SPEED_THRESHOLD: float = 420.0
const WALL_SLAM_DAMAGE: int = 24


static func is_annihilation_pair(sign_a: int, sign_b: int) -> bool:
	## Deux signes opposés (+1 et -1) déclenchent l'Annulation (= 0).
	return sign_a != 0 and sign_b != 0 and (sign_a + sign_b == 0)


static func compute_velocity_inversion(current_vel: Vector2, away_from_hero_x: float, min_launch_speed: float = 780.0) -> Vector2:
	## Appliquer '−' sur un mob qui fonce inverse brutalement son vecteur vitesse
	## et le projette s'écraser contre le mur ou dans un autre mob.
	var inverted := Vector2(-current_vel.x * 1.65, -absf(current_vel.y) * 0.45 - 150.0)
	if absf(inverted.x) < min_launch_speed:
		var dir_x: float = signf(inverted.x)
		if is_zero_approx(dir_x):
			dir_x = 1.0 if away_from_hero_x >= 0.0 else -1.0
		inverted.x = dir_x * min_launch_speed
	inverted.x = clampf(inverted.x, -1180.0, 1180.0)
	inverted.y = clampf(inverted.y, -420.0, -90.0)
	return inverted


static func apply_equilibrium_hit(current_tilt: float, hit_side: int, impulse: float) -> float:
	## hit_side = -1 (gauche / +x) fait pencher à gauche (-), +1 (droite / −a) penche à droite (+).
	return clampf(current_tilt + float(hit_side) * impulse, -1.25, 1.25)


static func is_equilibrium_broken(tilt: float) -> bool:
	return absf(tilt) >= EQUILIBRIUM_BREAK_THRESHOLD


static func decay_equilibrium(tilt: float, rate: float, delta: float) -> float:
	return move_toward(tilt, 0.0, rate * delta)
