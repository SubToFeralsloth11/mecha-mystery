// Robot body: albedo comes from a shared paint atlas, projected cylindrically in the
// robot's rest pose so paint sticks to the body while limbs animate.
// MUST stay in sync with RobotRig.rest_to_atlas().
shader_type spatial;

uniform sampler2D paint_tex : source_color, filter_linear, repeat_disable;
uniform vec4 rect = vec4(0.0, 0.0, 0.5, 1.0);
uniform vec2 axis = vec2(0.0, 0.0);
uniform vec2 yrange = vec2(0.0, 2.0);
uniform mat4 rest_xform = mat4(1.0);
uniform float rough = 0.45;
uniform float metal = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash = 0.0;

varying vec3 rest_pos;

void vertex() {
	rest_pos = (rest_xform * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 d = rest_pos.xz - axis;
	float u = atan(d.x, d.y) / 6.2831853 + 0.5;
	float v = clamp((rest_pos.y - yrange.x) / (yrange.y - yrange.x), 0.0, 1.0);
	vec2 uv = rect.xy + vec2(clamp(u, 0.002, 0.998), 1.0 - v) * rect.zw;
	vec3 c = texture(paint_tex, uv).rgb;
	ALBEDO = mix(c, flash_color.rgb, flash);
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = flash_color.rgb * flash * 0.8;
}
