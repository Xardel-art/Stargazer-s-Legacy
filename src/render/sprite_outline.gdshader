shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float outline_px = 1.0;

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	if (pixel.a > 0.1) {
		COLOR = pixel * COLOR;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_px;
		float nearby = 0.0;
		nearby += texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
		nearby += texture(TEXTURE, UV - vec2(px.x, 0.0)).a;
		nearby += texture(TEXTURE, UV + vec2(0.0, px.y)).a;
		nearby += texture(TEXTURE, UV - vec2(0.0, px.y)).a;
		if (nearby > 0.1) {
			COLOR = outline_color;
		} else {
			COLOR = vec4(0.0);
		}
	}
}
