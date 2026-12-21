shader_type canvas_item;
render_mode blend_mix;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float v = smoothstep(0.12, 0.92, dot(uv, uv));
	COLOR = vec4(0.0, 0.0, 0.02, v * 0.92);
}
