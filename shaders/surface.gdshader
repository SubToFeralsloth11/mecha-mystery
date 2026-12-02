// World surface shader: procedural patterns in world space.
// MUST stay in sync with SurfaceLib.color_at() (GDScript mirror used for eyedropping and bot vision).
shader_type spatial;

uniform vec4 color_a : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec4 color_b : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform int pattern = 0;
uniform float scale = 1.0;
uniform float rough = 0.75;
uniform float metal = 0.0;
uniform float noise_amt = 0.05;
uniform float emission = 0.0;

varying vec3 wpos;
varying vec3 wnorm;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 plane_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y > a.x && a.y > a.z) return p.xz;
	if (a.x > a.z) return vec2(p.z, p.y);
	return vec2(p.x, p.y);
}

// returns colour; edge = 1 on grout / seams
vec3 pat(vec2 uv, out float edge) {
	edge = 0.0;
	vec3 a = color_a.rgb;
	vec3 b = color_b.rgb;
	float s = max(scale, 0.01);
	if (pattern == 1) { // planks
		float pw = 0.2 * s;
		float pl = 1.2 * s;
		float row = floor(uv.y / pw);
		float off = hash12(vec2(row, 7.0)) * pl;
		float col = floor((uv.x + off) / pl);
		float h = hash12(vec2(row, col));
		float fy = fract(uv.y / pw);
		float fx = fract((uv.x + off) / pl);
		if (fy < 0.05 || fx < 0.01) edge = 1.0;
		return mix(a, b, h);
	} else if (pattern == 2) { // checker tiles
		float c = mod(floor(uv.x / s) + floor(uv.y / s), 2.0);
		vec2 f = fract(uv / s);
		if (f.x < 0.03 || f.y < 0.03) edge = 1.0;
		return c < 0.5 ? a : b;
	} else if (pattern == 3) { // bricks, color_b = mortar
		float bh = 0.15 * s;
		float bw = 0.4 * s;
		float row = floor(uv.y / bh);
		float u = uv.x + mod(row, 2.0) * bw * 0.5;
		float col = floor(u / bw);
		vec2 f = vec2(fract(u / bw), fract(uv.y / bh));
		if (f.x < 0.04 || f.y < 0.1) return b;
		float h = hash12(vec2(col, row));
		return a * (0.86 + 0.28 * h);
	} else if (pattern == 4) { // vertical stripes
		float c = mod(floor(uv.x / (0.15 * s)), 2.0);
		return c < 0.5 ? a : b;
	} else if (pattern == 5) { // hazard diagonal
		float c = mod(floor((uv.x + uv.y) / (0.3 * s)), 2.0);
		return c < 0.5 ? a : b;
	} else if (pattern == 6) { // metal plates
		vec2 f = fract(uv / s);
		if (f.x < 0.015 || f.y < 0.015) return b;
		return a;
	} else if (pattern == 7) { // dotted damask
		vec2 g = uv / (0.3 * s);
		vec2 f = fract(g) - 0.5;
		if (length(f) < 0.2) return b;
		return a;
	}
	return a;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = plane_uv(wpos, wnorm);
	float edge;
	vec3 c = pat(uv, edge);
	float n = vnoise(uv * 6.0) * 0.6 + vnoise(uv * 23.0) * 0.4;
	c *= 1.0 + (n - 0.5) * noise_amt * 2.0;
	c *= 1.0 - edge * 0.35;
	ALBEDO = c;
	ROUGHNESS = clamp(rough + (n - 0.5) * 0.15 + edge * 0.2, 0.02, 1.0);
	METALLIC = metal;
	EMISSION = c * emission;
}
