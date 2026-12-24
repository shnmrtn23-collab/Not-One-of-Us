shader_type canvas_item;
// Not One of Us: crisp noir black-and-white over the 3D scene - hard
// contrast, a whisper of grain and a vignette. No scratches or projector
// flicker any more. The end of a night dissolves into TV static.
// amount: 0 = plain color, 1 = full film (the finale fades this to 0).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float contrast = 1.45;
uniform float grain = 0.035;
uniform float flicker = 0.0;
uniform float scratch_rate = 0.0;
uniform float vignette = 0.7;
uniform float weave = 0.0;
// Film burn: 0 = none, rises to 1 as the frame melts, then cuts to black.
uniform float burn = 0.0;
uniform vec2 burn_center = vec2(0.6, 0.45);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float frame = floor(TIME * 24.0);
	vec2 uv = SCREEN_UV;
	uv += (vec2(hash(vec2(frame, 1.0)), hash(vec2(frame, 2.0))) - 0.5) * weave * amount;

	vec3 col = texture(screen_tex, uv).rgb;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	lum = clamp((lum - 0.45) * contrast + 0.47, 0.0, 1.0);
	vec3 film = vec3(lum) * vec3(0.97, 0.99, 1.02);

	film *= 1.0 + (hash(vec2(frame, 7.0)) - 0.5) * flicker * 2.0;
	film += (hash(SCREEN_UV * vec2(1931.0, 1087.0) + frame * 17.0) - 0.5) * grain;

	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		if (hash(vec2(frame, fi * 3.1)) < scratch_rate) {
			float x = hash(vec2(frame, fi + 11.0));
			float w = 0.0006 + 0.0012 * hash(vec2(frame, fi + 5.0));
			float line = smoothstep(w, 0.0, abs(SCREEN_UV.x - x));
			line *= step(0.3, hash(vec2(floor(SCREEN_UV.y * 9.0), frame + fi)));
			film = mix(film, vec3(0.93), line * 0.55);
		}
	}

	vec2 c = SCREEN_UV - 0.5;
	film *= 1.0 - dot(c, c) * vignette * 2.0;

	vec3 outc = mix(col, film, amount);

	if (burn > 0.0) {
		// Signal lost: rolling bars, then snow, then black.
		float snow = hash(floor(SCREEN_UV * vec2(320.0, 180.0)) + floor(TIME * 30.0) * 7.0);
		float bars = 0.5 + 0.5 * sin(SCREEN_UV.y * 40.0 + TIME * 25.0);
		float s = smoothstep(0.0, 0.6, burn);
		outc = mix(outc, vec3(snow * (0.6 + 0.4 * bars)), s);
		outc *= 1.0 - smoothstep(0.8, 1.0, burn);
	}
	COLOR = vec4(outc, 1.0);
}
