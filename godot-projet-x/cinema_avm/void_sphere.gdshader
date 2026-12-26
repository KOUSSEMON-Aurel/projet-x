shader_type canvas_item;

uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform vec2 sphere_center = vec2(1015.0, 128.0);
uniform float sphere_radius = 405.0;
uniform float sphere_alpha = 0.0;
uniform vec3 light_dir = vec3(-0.64, -0.60, 0.48);

void fragment() {
	if (sphere_alpha <= 0.002 || sphere_radius <= 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec2 p = UV * viewport_size;
		vec2 d = (p - sphere_center) / sphere_radius;
		float r2 = dot(d, d);
		float r = sqrt(r2);
		float aa = max(fwidth(r), 1.35 / sphere_radius);
		float mask = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
		if (mask <= 0.001) {
			COLOR = vec4(0.0);
		} else {
			float z = sqrt(max(0.0, 1.0 - min(r2, 1.0)));
			vec3 n = normalize(vec3(d.x, d.y, z));
			vec3 l = normalize(light_dir);
			float ndotl = dot(n, l);
			// Smooth wrap falloff matching Animation vs. Math whiteout sphere:
			// luminous white top-left blending into sky, deep charcoal bottom-right.
			float wrap = clamp(ndotl * 0.56 + 0.54, 0.0, 1.0);
			float shade = mix(0.025, 0.996, pow(wrap, 1.42));
			// Subtle ambient rim darkening on lower-left limb for crisp contrast against white sky
			float fresnel = pow(1.0 - z, 3.0);
			float bottom_limb = clamp(d.y * 0.65 + 0.35, 0.0, 1.0);
			shade = mix(shade, shade * 0.68, fresnel * bottom_limb * 0.45);
			// Micro 1-LSB dither to prevent 8-bit quantization banding
			float dither = (fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
			shade = clamp(shade + dither, 0.0, 1.0);
			COLOR = vec4(vec3(shade), mask * sphere_alpha);
		}
	}
}
