class_name DomainRegistry
extends RefCounted

## Registre extensible des domaines mathématiques (Palette 1C + Gammes musicales 7C).

enum DomainId {
	ORIGIN,
	ALGEBRA,
	GEOMETRY,
	SEQUENCES,
	ANALYSIS,
}

const COLOR_OBSIDIAN: Color = Color(0.02745, 0.03529, 0.05882, 1.0) # #07090F
const COLOR_CHALK: Color = Color(0.94902, 0.96078, 0.98039, 1.0)    # #F2F5FA
const COLOR_GOLD: Color = Color(0.90196, 0.77647, 0.47843, 1.0)     # #E6C67A

const DOMAINS: Dictionary = {
	DomainId.ORIGIN: {
		"name": "L'Origine",
		"accent": Color(0.90196, 0.92549, 0.96078, 1.0), # #E6ECF5
		"scale_midi": [60, 62, 67, 69, 72, 74, 79],
		"drone_midi": [48, 55],
	},
	DomainId.ALGEBRA: {
		"name": "Algèbre",
		"accent": Color(0.90196, 0.77647, 0.47843, 1.0), # #E6C67A (Or pâle)
		"scale_midi": [62, 64, 66, 69, 71, 74, 76, 78, 81], # D major pentatonic / Lydian hint
		"drone_midi": [50, 57], # D3 + A3 soft fifth
	},
	DomainId.GEOMETRY: {
		"name": "Géométrie",
		"accent": Color(0.43137, 0.77647, 0.90196, 1.0), # #6EC6E6
		"scale_midi": [64, 66, 67, 71, 74, 76, 78],
		"drone_midi": [52, 59],
	},
	DomainId.SEQUENCES: {
		"name": "Suites",
		"accent": Color(0.87843, 0.51765, 0.42353, 1.0), # #E0846C
		"scale_midi": [65, 67, 69, 72, 74, 77, 81],
		"drone_midi": [53, 60],
	},
	DomainId.ANALYSIS: {
		"name": "Analyse",
		"accent": Color(0.43137, 0.83922, 0.65882, 1.0), # #6ED6A8
		"scale_midi": [60, 64, 67, 71, 74, 76, 79],
		"drone_midi": [48, 55],
	},
}


static func get_accent(domain: DomainId) -> Color:
	return DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["accent"]


static func midi_to_hz(midi_note: float) -> float:
	return 440.0 * pow(2.0, (midi_note - 69.0) / 12.0)


static func get_scale_hz(domain: DomainId) -> PackedFloat32Array:
	var midi_list: Array = DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["scale_midi"]
	var out := PackedFloat32Array()
	for m in midi_list:
		out.append(midi_to_hz(float(m)))
	return out


static func get_drone_hz(domain: DomainId) -> PackedFloat32Array:
	var midi_list: Array = DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["drone_midi"]
	var out := PackedFloat32Array()
	for m in midi_list:
		out.append(midi_to_hz(float(m)))
	return out
