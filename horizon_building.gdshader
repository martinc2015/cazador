shader_type spatial;
render_mode cull_back;

varying vec3 district_position;
varying vec3 facade_normal;
varying vec3 district_tint;

void vertex() {
	district_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facade_normal = NORMAL;
	district_tint = COLOR.rgb;
}

void fragment() {
	float horizontal = abs(facade_normal.z) > 0.5 ? district_position.x : district_position.z;
	vec2 level = vec2(horizontal / 2.58, district_position.y / 3.32);
	vec2 cell = floor(level);
	vec2 pane = abs(fract(level) - vec2(0.5, 0.52));
	vec2 soft_edge = clamp(fwidth(level) * 0.75, vec2(0.002), vec2(0.16));
	vec2 mask = 1.0 - smoothstep(vec2(0.28, 0.27) - soft_edge, vec2(0.28, 0.27) + soft_edge, pane);
	float wall = (1.0 - step(0.5, abs(facade_normal.y))) * step(2.0, district_position.y);
	float shop = 1.0 - step(3.3, district_position.y);
	float frontage = smoothstep(0.24, 0.36, district_position.y) * (1.0 - smoothstep(2.76, 2.85, district_position.y));
	float bays = 1.0 - smoothstep(0.41 - soft_edge.x, 0.41 + soft_edge.x, pane.x);
	float windows = mix(mask.x * mask.y * wall, frontage * bays, shop);
	float room = fract(dot(cell, vec2(0.75487766, 0.56984029)) + district_tint.r * 4.14);
	vec3 glass = mix(vec3(0.11, 0.16, 0.24), vec3(0.38, 0.45, 0.51), step(0.80, room));
	vec3 stone = district_tint * mix(0.55, 0.88, smoothstep(0.15, 3.4, district_position.y));
	// Recessed frames, transoms and a brighter sky reflection above street level.
	vec2 inset = mix(vec2(0.28, 0.27), vec2(0.41, 0.37), shop) - pane;
	vec2 bevel = smoothstep(vec2(0.012) - soft_edge, vec2(0.025) + soft_edge, inset);
	float divider = smoothstep(0.006 - soft_edge.x, 0.012 + soft_edge.x, pane.x);
	float transom = smoothstep(0.005 - soft_edge.y, 0.013 + soft_edge.y, abs(fract(level.y) - 0.68));
	float clear = bevel.x * bevel.y * divider * transom;
	glass *= mix(1.0, 0.32 + 0.6 * smoothstep(0.32, 0.72, level.y), shop);
	glass = mix(vec3(0.035, 0.043, 0.052), glass, clear);
	stone *= 0.80 + 0.20 * smoothstep(0.02, 0.09, fract(level.y));
	// Original procedural masonry detail, restricted to the visual-only skyline.
	// Broader bands fade smoothly with pixel footprint instead of producing distant moire.
	float floor_edge = min(fract(level.y), 1.0 - fract(level.y));
	float cornice = 1.0 - smoothstep(max(0.0, 0.05 - soft_edge.y), 0.05 + soft_edge.y, floor_edge);
	float jamb_edge = min(fract(level.x), 1.0 - fract(level.x));
	float pilaster = 1.0 - smoothstep(max(0.0, 0.035 - soft_edge.x), 0.035 + soft_edge.x, jamb_edge);
	float facade = 1.0 - step(0.5, abs(facade_normal.y));
	stone *= mix(1.0, 0.96 + 0.04 * room, facade);
	stone *= mix(1.0, 1.0 - 0.12 * cornice - 0.045 * pilaster, facade * (1.0 - shop));
	ALBEDO = mix(stone, glass, windows);
	EMISSION = vec3(0.075, 0.092, 0.101) * windows * clear * (1.0 - shop) * step(0.86, room);
	ROUGHNESS = mix(0.93, 0.32, windows * clear);
}
