shader_type canvas_item;

void fragment() {
	float g = texture(TEXTURE, UV).r;
	COLOR = vec4(g, g, g, 1.0);
}
