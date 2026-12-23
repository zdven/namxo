shader_type sky;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 313.7))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 sky_tone = mix(vec3(0.090, 0.125, 0.235), vec3(0.010, 0.021, 0.073), pow(h, 0.47));
	vec3 moon_dir = normalize(vec3(0.76, 0.29, -1.0));
	float md = max(dot(d, moon_dir), 0.0);
	float halo = pow(md, 22.0) * 0.15 + pow(md, 230.0) * 0.25;
	float disk = smoothstep(0.9963, 0.9968, md);
	float noise = sin(d.x * 156.0 + sin(d.y * 210.0)) * sin(d.y * 183.0);
	vec2 grid = SKY_COORDS * vec2(510.0, 275.0);
	vec2 cell = floor(grid);
	float stars = step(0.992, hash(cell)) * (1.0 - smoothstep(0.04, 0.23, length(fract(grid) - 0.5)));
	stars *= smoothstep(0.09, 0.5, h) * (1.0 - disk);
	float band = sin(d.x*14.0 + sin(d.z*10.0)*.7 + d.y*55.0) * sin(d.z*12.0);
	float cloud = smoothstep(0.20, .80, band) * smoothstep(.06,.16,h) * (1.0-smoothstep(.17,.43,h));
	COLOR = sky_tone + cloud * vec3(.055,.065,.14) + vec3(0.31, 0.51, 0.66) * halo + vec3(0.75, 0.88, 0.87) * disk * (1.0 + noise * 0.06) + vec3(0.48, 0.62, 0.89) * stars;
}
