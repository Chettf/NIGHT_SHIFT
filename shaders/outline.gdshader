shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

// 反向外扩描边：material_overlay 里渲染「被撑大的背面」，
// 正面被剔除，于是只在轮廓外缘留下一圈亮边。

uniform vec4 outline_color : source_color = vec4(1.0, 0.86, 0.40, 1.0);
uniform float outline_width = 0.02;
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
	ALPHA = outline_color.a * amount;
}
