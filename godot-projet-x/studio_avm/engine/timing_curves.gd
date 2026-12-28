class_name StudioTimingCurves
extends RefCounted

## Courbes de timing inspirées d'Animation vs. Math :
##   LINEAR / LINEAR_BALLISTIC : trajectoires pures
##   SMOOTH                    : ease-in-out cubique
##   SNAP_OUT                  : départ explosif, freinage brutal
##   SNAP_IN                   : accélération franche vers l'impact
##   ANTICIPATE_OVERSHOOT      : contre-mouvement bref (-0.14) puis overshoot (1.08 -> 1.0)
##   HOLD_ON_2S                : quantification 12 FPS (on 2s) pour acting sec lisible

static func eval(u_raw: float, curve_name: String = "SMOOTH") -> float:
	var u: float = clampf(u_raw, 0.0, 1.0)
	match curve_name:
		"LINEAR", "LINEAR_BALLISTIC":
			return u
		"SMOOTH":
			return u * u * (3.0 - 2.0 * u)
		"SNAP_OUT":
			var om: float = 1.0 - u
			return 1.0 - om * om * om * om
		"SNAP_IN":
			return pow(u, 3.5)
		"ANTICIPATE_OVERSHOOT":
			if u < 0.22:
				var a: float = u / 0.22
				return -0.14 * sin(a * PI)
			var b: float = (u - 0.22) / 0.78
			var om2: float = 1.0 - b
			var snap: float = 1.0 - om2 * om2 * om2
			var over: float = sin(b * PI) * om2 * 0.22
			return snap + over
		"HOLD_ON_2S":
			return floorf(u * 12.0 + 0.0001) / 12.0
		_:
			return u * u * (3.0 - 2.0 * u)
