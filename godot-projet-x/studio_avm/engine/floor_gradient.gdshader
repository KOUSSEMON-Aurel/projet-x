shader_type canvas_item;

// Sol horizon exact mesuré sur /home/aurel/GAME/captures-cinema-avm/test1/ref_frames/ :
// Noir pur #000000 au-dessus de l'horizon, fondu gris neutre (R==G==B) sans bande
// jusqu'à floor_peak_gray (~0.125 = RGB(32,32,32)) en bas de l'écran.
uniform float horizon_uv_y = 0.72;
uniform float fade_above = 0.08;
uniform float floor_peak_gray = 0.125;
uniform float enabled = 1.0;

void fragment() {
	if (enabled < 0.5) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		float y0 = clamp(horizon_uv_y - fade_above, 0.0, 0.98);
		float u = clamp((UV.y - y0) / max(0.02, 1.0 - y0), 0.0, 1.0);
		float ramp = u * u * (3.0 - 2.0 * u);
		// Légère courbe convexe vers le bas comme test1/duel (13 -> 24 -> 33 -> 34)
		float g = floor_peak_gray * pow(ramp, 0.85);
		// Dithering triangulaire +/- 0.5/255 pour éliminer tout banding 8-bit
		float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
		g = clamp(g + n / 255.0, 0.0, 1.0);
		COLOR = vec4(g, g, g, 1.0);
	}
}
