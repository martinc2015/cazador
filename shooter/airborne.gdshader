shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

varying flat float opacity;
varying flat float is_leaf;
varying flat vec3 pigment;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec3 eye = CAMERA_POSITION_WORLD;
	float age = fract(TIME * mix(0.055, 0.105, seed.w) + seed.z);
	float flutter = TIME * mix(1.7, 2.9, seed.z) + seed.w * 6.2831853;
	is_leaf = step(0.78, seed.w);
	// World-anchored drift. Recycle only at the invisible edges of the field.
	vec2 wind = vec2(0.24, 0.11) * TIME + vec2(sin(flutter), cos(flutter * 0.73)) * 0.24;
	vec2 offset = mod(seed.xy * 30.0 + wind - eye.xz + 15.0, 30.0) - 15.0;
	vec3 center = vec3(eye.x + offset.x,
		mix(0.24, 3.2, 1.0 - age) + 0.12 * sin(flutter), eye.z + offset.y);
	float distance_to_eye = length(center - eye);
	float envelope = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.81, 1.0, age));
	opacity = envelope * smoothstep(1.1, 2.4, distance_to_eye)
		* (1.0 - smoothstep(10.0, 14.5, length(offset))) * mix(0.36, 0.74, is_leaf);
	float twist = flutter * 0.60 + 0.38 * sin(flutter);
	vec2 side = vec2(cos(twist), sin(twist));
	float size = mix(mix(0.031, 0.053, seed.z), mix(0.075, 0.116, seed.z), is_leaf);
	vec2 local = VERTEX.xy * size;
	local.x *= mix(1.0, 0.34 + 0.66 * abs(sin(flutter)), is_leaf);
	vec2 curved = mat2(side, vec2(-side.y, side.x)) * local;
	VERTEX = center + INV_VIEW_MATRIX[0].xyz * curved.x + INV_VIEW_MATRIX[1].xyz * curved.y;
	vec3 leaf_color = mix(vec3(0.27, 0.32, 0.12), vec3(0.61, 0.39, 0.15), seed.z);
	pigment = mix(vec3(0.78, 0.72, 0.61), leaf_color, is_leaf);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float dust = 1.0 - smoothstep(0.03, 0.97, length(p));
	float spine = p.x - 0.18 * p.y * p.y;
	float leaf = 1.0 - smoothstep(0.78, 1.0, abs(p.y) + 1.38 * abs(spine));
	float vein = leaf * (1.0 - smoothstep(0.030, 0.098, abs(spine)));
	ALPHA = opacity * mix(dust, leaf, is_leaf);
	ALBEDO = pigment * mix(1.0, 0.80 + 0.26 * smoothstep(-0.65, 0.6, p.x) + 0.16 * vein, is_leaf);
}
