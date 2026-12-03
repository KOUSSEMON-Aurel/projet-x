shader_type canvas_item;

// Onde de choc circulaire (parade parfaite, bris d'équilibre, Annulation = 0).
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 center = vec2(0.5, 0.5);
uniform float radius : hint_range(0.0, 1.5) = 0.0;
uniform float thickness : hint_range(0.01, 0.25) = 0.075;
uniform float force : hint_range(0.0, 0.15) = 0.0;
uniform vec4 ring_tint : source_color = vec4(0.95, 0.96, 0.99, 1.0);

void fragment() {
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 scaled_uv = (SCREEN_UV - center) * aspect;
	float dist = length(scaled_uv);

	float outer = smoothstep(radius + thickness, radius, dist);
	float inner = smoothstep(radius - thickness, radius, dist);
	float ring = outer * inner;

	vec2 dir = dist > 0.0001 ? normalize(scaled_uv) / aspect : vec2(0.0);
	vec2 disp = dir * ring * force;
	vec4 col = texture(screen_texture, SCREEN_UV - disp);

	// Subtil filet lumineux craie/or sur la crête de l'onde
	float rim = pow(ring, 3.0) * min(1.0, force * 11.0);
	col.rgb += ring_tint.rgb * rim * 0.42;
	COLOR = col;
}
