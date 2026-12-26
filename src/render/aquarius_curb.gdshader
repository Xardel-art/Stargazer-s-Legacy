shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform sampler2D weights_b : filter_linear, repeat_disable;
uniform vec2 canvas_origin;
uniform vec2 canvas_size;
uniform vec2 iso_origin;
uniform vec2 map_size;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec2 tile_at(vec2 world) {
	float lx = (world.x - iso_origin.x) / 32.0;
	float ly = (world.y - iso_origin.y) / 16.0;
	return vec2((lx + ly) * 0.5, (ly - lx) * 0.5);
}

void fragment() {
	vec2 tile = tile_at(world_pos);
	vec2 uv = (tile + vec2(0.5)) / map_size;
	uv = clamp(uv, vec2(0.0), vec2(1.0));
	vec4 b = texture(weights_b, uv);
	if (b.r > 0.22 || b.g > 0.22) {
		COLOR.a = 0.0;
	}
}
