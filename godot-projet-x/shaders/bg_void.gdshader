shader_type canvas_item;

// Fond atmosphérique obsidienne profond (#07090F) + transition focus combat (-50%)
// + grille cartésienne ultra-fine locale sous les pas du héros et les impacts uniquement.
uniform float focus_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 hero_uv = vec2(0.5, 0.7);
uniform vec2 impact_uv = vec2(0.5, 0.5);
uniform float impact_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 accent_color : source_color = vec4(0.902, 0.776, 0.478, 1.0);
uniform float time_sec = 0.0;

void fragment() {
	vec2 uv = UV;
	// Profondeur verticale + légère vignette obsidienne
	vec2 centered = uv - vec2(0.5, 0.42);
	float radial = length(centered * vec2(1.15, 0.95));
	vec3 top_col = vec3(0.048, 0.064, 0.112);
	vec3 mid_col = vec3(0.027, 0.035, 0.059); // #07090F
	vec3 edge_col = vec3(0.013, 0.017, 0.030);

	vec3 base = mix(top_col, mid_col, smoothstep(0.0, 0.65, uv.y));
	base = mix(base, edge_col, smoothstep(0.35, 0.98, radial));

	// Transition focus combat : assombrit l'atmosphère pour recentrer l'œil sur le duel
	base *= mix(1.0, 0.54, focus_amount);

	// Grille cartésienne locale ultra-discrète (allumée uniquement en combat ou autour des impacts)
	vec2 grid_px = uv * vec2(1600.0, 760.0);
	vec2 cell = abs(fract(grid_px / 64.0 - 0.5) - 0.5) / fwidth(grid_px / 64.0);
	float line_mask = 1.0 - min(min(cell.x, cell.y), 1.0);

	float hero_dist = length((uv - hero_uv) * vec2(2.1, 1.0));
	float hero_glow = exp(-hero_dist * hero_dist * 10.0) * (0.04 + 0.09 * focus_amount);

	float imp_dist = length((uv - impact_uv) * vec2(2.1, 1.0));
	float imp_glow = exp(-imp_dist * imp_dist * 7.5) * impact_strength * 0.24;

	vec3 grid_tint = mix(vec3(0.78, 0.83, 0.92), accent_color.rgb, impact_strength * 0.65);
	base += grid_tint * line_mask * (hero_glow + imp_glow);

	COLOR = vec4(base, 1.0);
}
