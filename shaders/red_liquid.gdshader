shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.82, 0.05, 0.14, 1.0);
uniform vec4 deep_color : source_color = vec4(0.45, 0.01, 0.06, 1.0);
uniform vec4 highlight_color : source_color = vec4(1.0, 0.45, 0.58, 1.0);

uniform float wave_amplitude : hint_range(0.0, 0.18) = 0.18;
uniform float wave_speed = 1.4;
uniform float uv_shimmer_speed = 0.035;
uniform float fresnel_power : hint_range(1.0, 6.0) = 3.0;
uniform float fresnel_strength : hint_range(0.0, 1.0) = 0.45;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.12;
uniform float specular_value : hint_range(0.0, 1.0) = 0.85;

varying float v_wave_height;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Weights sum to 1.0 so displacement is strictly clamped within [-wave_amplitude, +wave_amplitude].
	float w1 = sin(world_pos.x * 0.14 + TIME * wave_speed);
	float w2 = cos(world_pos.z * 0.17 - TIME * wave_speed * 0.85);
	float w3 = sin((world_pos.x + world_pos.z) * 0.09 + TIME * wave_speed * 0.6);
	float normalized_wave = w1 * 0.45 + w2 * 0.35 + w3 * 0.20;

	VERTEX.y += normalized_wave * wave_amplitude;
	v_wave_height = normalized_wave * 0.5 + 0.5;
}

void fragment() {
	// Lightweight animated UV shimmer for glossy liquid motion.
	vec2 shimmer_uv = UV * 14.0;
	float s1 = sin(shimmer_uv.x + TIME * uv_shimmer_speed * 28.0 + shimmer_uv.y * 0.6);
	float s2 = cos(shimmer_uv.y - TIME * uv_shimmer_speed * 22.0 + shimmer_uv.x * 0.4);
	float shimmer = (s1 * s2) * 0.5 + 0.5;

	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, fresnel_power) * fresnel_strength;

	vec3 liquid_col = mix(deep_color.rgb, base_color.rgb, v_wave_height);
	float pink_mask = smoothstep(0.62, 1.0, shimmer) * 0.22 + smoothstep(0.68, 1.0, v_wave_height) * 0.18;
	liquid_col = mix(liquid_col, highlight_color.rgb, clamp(pink_mask + fresnel, 0.0, 0.65));

	ALBEDO = liquid_col;
	METALLIC = 0.08;
	ROUGHNESS = roughness_value;
	SPECULAR = specular_value;
	EMISSION = highlight_color.rgb * (fresnel * 0.22 + shimmer * 0.05) + base_color.rgb * 0.12;
}
