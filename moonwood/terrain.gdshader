shader_type spatial;
render_mode cull_disabled, specular_disabled;

varying vec3 world_pos;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+1.0), f.x), f.y);
}
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = world_pos.xz;
	float path_x = sin((p.y + 4.0) * 0.115) * 3.1;
	float n = grain(p * 1.6);
	float fine = grain(p * 14.0);
	float trail = 1.0 - smoothstep(1.5, 3.05, abs(p.x - path_x) + n * 1.3);
	float plaza = 1.0 - smoothstep(4.0, 7.0, length(p - vec2(0.0, -20.0)) + n * 2.0);
	vec3 forest = mix(vec3(0.075, 0.135, 0.129), vec3(0.16, 0.24, 0.18), n);
	vec3 dirt = mix(vec3(0.18, 0.21, 0.185), vec3(0.34, 0.335, 0.25), n * 0.8);
	ALBEDO = mix(forest, dirt, max(trail, plaza * 0.8)) * (0.88 + fine * 0.24);
	ROUGHNESS = 1.0;
}
