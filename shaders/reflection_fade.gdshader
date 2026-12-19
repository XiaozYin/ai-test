shader_type spatial;
// depth_draw_always：倒影自身穿插的部件（轮子与车身）按深度裁剪，
// 避免相机转动时透明排序抖动导致轮子闪烁
render_mode unshaded, cull_disabled, depth_draw_always;

// 倒影主色
uniform vec4 tint : source_color = vec4(0.85, 0.31, 0.31, 1.0);
// 贴地处的整体浓度
uniform float strength : hint_range(0.0, 1.0) = 0.85;
// 向下深入多远后完全淡出（米）
uniform float fade_distance : hint_range(0.1, 8.0) = 1.2;

varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float depth_below = max(-world_y, 0.0);
	ALBEDO = tint.rgb;
	ALPHA = clamp(strength * (1.0 - smoothstep(0.0, fade_distance, depth_below)), 0.0, 1.0);
}
