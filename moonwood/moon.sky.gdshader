shader_type sky;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 313.7))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 sky_tone = mix(vec3(0.16, 0.26, 0.33), vec3(0.027, 0.048, 0.113), pow(h, 0.47));
	vec3 moon_dir = normalize(vec3(-0.25, 0.25, -1.0));
	float md = max(dot(d, moon_dir), 0.0);
	float halo = pow(md, 22.0) * 0.15 + pow(md, 230.0) * 0.25;
	float disk = smoothstep(0.9981, 0.99835, md);
	float noise = sin(d.x * 156.0 + sin(d.y * 210.0)) * sin(d.y * 183.0);
	vec2 grid = SKY_COORDS * vec2(510.0, 275.0);
	vec2 cell = floor(grid);
	float stars = step(0.992, hash(cell)) * (1.0 - smoothstep(0.04, 0.23, length(fract(grid) - 0.5)));
	stars *= smoothstep(0.09, 0.5, h) * (1.0 - disk);
	COLOR = sky_tone + vec3(0.31, 0.51, 0.66) * halo + vec3(0.75, 0.88, 0.87) * disk * (1.0 + noise * 0.06) + vec3(0.48, 0.62, 0.89) * stars;
}
