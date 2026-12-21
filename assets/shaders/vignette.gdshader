shader_type canvas_item;
render_mode blend_mix;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float v = smoothstep(0.25, 1.15, dot(uv, uv));
	COLOR = vec4(0.0, 0.0, 0.015, v * 0.78);
}
