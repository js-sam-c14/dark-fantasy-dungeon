shader_type canvas_item;

uniform float progress = 0.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	uv.x *= 1.78;
	float d = length(uv);
	float cover = 1.05 - progress;
	float alpha = smoothstep(cover, cover + 0.11, d);
	COLOR = vec4(0.012, 0.008, 0.012, alpha);
}
