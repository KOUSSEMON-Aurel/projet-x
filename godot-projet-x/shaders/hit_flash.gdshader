shader_type canvas_item;

// Flash blanc craie net sur le sprite ou glyphe touché (2 frames max — jamais de flash plein écran).
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(0.98, 0.99, 1.0, 1.0);
uniform float hdr_boost : hint_range(1.0, 2.5) = 1.35;

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	vec3 flashed = mix(tex.rgb, flash_color.rgb * hdr_boost, flash_amount);
	COLOR = vec4(flashed, tex.a);
}
