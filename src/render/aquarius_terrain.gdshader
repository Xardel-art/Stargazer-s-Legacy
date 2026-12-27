shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform sampler2D weights_a : filter_linear, repeat_disable;
uniform sampler2D weights_b : filter_linear, repeat_disable;
uniform sampler2D grass_tex : filter_nearest, repeat_enable;
uniform sampler2D dirt_tex : filter_nearest, repeat_enable;
uniform sampler2D stone_tex : filter_nearest, repeat_enable;
uniform sampler2D silt_tex : filter_nearest, repeat_enable;
uniform sampler2D water_tex : filter_nearest, repeat_enable;
uniform sampler2D plank_tex : filter_nearest, repeat_enable;
uniform sampler2D curb_tex : filter_nearest, repeat_enable;
uniform vec2 canvas_origin;
uniform vec2 canvas_size;
uniform vec2 iso_origin;
uniform vec2 map_size;
uniform vec4 water_tint = vec4(0.78, 0.86, 0.90, 1.0);
uniform vec4 ambient_tint = vec4(1.0, 1.0, 1.0, 1.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 tile_at(vec2 world) {
	float lx = (world.x - iso_origin.x) / 32.0;
	float ly = (world.y - iso_origin.y) / 16.0;
	return vec2((lx + ly) * 0.5, (ly - lx) * 0.5);
}

vec4 sample_weights(sampler2D tex, vec2 tile) {
	vec2 uv = (tile + vec2(0.5)) / map_size;
	uv = clamp(uv, vec2(0.0), vec2(1.0));
	return texture(tex, uv);
}

void fragment() {
	vec2 world = canvas_origin + UV * canvas_size;
	vec2 tile = tile_at(world);
	if (tile.x < -0.55 || tile.y < -0.55 || tile.x > map_size.x - 0.45 || tile.y > map_size.y - 0.45) {
		COLOR = vec4(0.0);
	} else {
		float n = hash21(floor(world / 3.0));
		vec2 warp = vec2(n - 0.5, hash21(floor(world / 3.0) + 19.0) - 0.5) * 0.18;
		vec4 a = sample_weights(weights_a, tile + warp);
		vec4 b = sample_weights(weights_b, tile + warp);
		float grass_w = max(a.r + (n - 0.5) * 0.05, 0.0);
		float dirt_w = max(a.g + (hash21(floor(world / 4.0) + 7.0) - 0.5) * 0.05, 0.0);
		float stone_w = a.b;
		float silt_w = a.a;
		float water_w = b.r;
		float plank_w = b.g;
		float wear = b.b;
		float damp = b.a;
		float sum = grass_w + dirt_w + stone_w + silt_w + water_w + plank_w;
		if (sum < 0.001) {
			COLOR = vec4(0.0);
		} else {
			grass_w /= sum;
			dirt_w /= sum;
			stone_w /= sum;
			silt_w /= sum;
			water_w /= sum;
			plank_w /= sum;
			vec2 tuv = world / 64.0;
			vec3 grass_a = texture(grass_tex, tuv).rgb;
			vec3 grass_b = texture(grass_tex, tuv * 0.71 + vec2(0.37, 0.19)).rgb;
			vec3 dirt_a = texture(dirt_tex, tuv).rgb;
			vec3 dirt_b = texture(dirt_tex, tuv * 0.67 + vec2(0.21, 0.43)).rgb;
			vec3 stone_a = texture(stone_tex, tuv * 0.72).rgb;
			vec3 stone_b = texture(stone_tex, tuv * 0.53 + vec2(0.28, 0.11)).rgb;
			vec3 col = mix(grass_a, grass_b, 0.38) * grass_w;
			col += mix(dirt_a, dirt_b, 0.34) * dirt_w;
			col += mix(stone_a, stone_b, 0.28) * stone_w;
			col += texture(silt_tex, tuv).rgb * silt_w;
			float macro = 0.5 + 0.5 * sin(world.x * 0.013 + world.y * 0.009) * cos(world.x * 0.007 - world.y * 0.011);
			col *= 0.94 + 0.10 * macro;
			col += texture(water_tex, tuv * 0.85).rgb * water_w;
			col += texture(plank_tex, vec2(world.x / 64.0, world.y / 32.0)).rgb * plank_w;
			if (wear > 0.04 && water_w < 0.45) {
				col = mix(col, vec3(0.42, 0.32, 0.20), wear * 0.26);
			}
			if (damp > 0.05 && water_w < 0.55) {
				col = mix(col, vec3(0.28, 0.34, 0.26), damp * 0.20);
			}
			if (water_w > 0.18) {
				col *= water_tint.rgb;
				float edge = smoothstep(0.18, 0.55, water_w) * (1.0 - smoothstep(0.55, 0.92, water_w));
				col = mix(col, vec3(0.12, 0.22, 0.22), edge * 0.40);
			}
			float curb = 0.0;
			if (water_w < 0.38 && plank_w < 0.35) {
				curb = smoothstep(0.05, 0.16, water_w) * (1.0 - smoothstep(0.26, 0.40, water_w));
			}
			if (curb > 0.12) {
				vec3 curb_col = texture(curb_tex, world / 40.0).rgb;
				col = mix(col, curb_col, clamp(curb * 0.92, 0.0, 0.82));
			}
			COLOR = vec4(col * COLOR.rgb * ambient_tint.rgb, 1.0);
		}
	}
}
