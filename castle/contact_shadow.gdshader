shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color = vec3(.018,.023,.062);
void fragment() {
	vec2 q=(UV-vec2(.5))*2.;
	float edge=length(q);
	ALBEDO=tint;
	ALPHA=.60*(1.-smoothstep(.19,.96,edge));
}
