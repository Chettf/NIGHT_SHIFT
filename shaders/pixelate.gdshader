shader_type canvas_item;

// 全屏像素化后处理：把屏幕按 pixel_size 分块取色，再把颜色压到 color_levels 级。
// 挂在 CanvasLayer(layer=0) 的全屏 ColorRect 上：只作用于 3D 世界，
// UI（CanvasLayer layer=1）保持清晰。

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;

uniform float pixel_size : hint_range(1.0, 16.0) = 3.0;
uniform float color_levels : hint_range(2.0, 64.0) = 24.0;
uniform float amount : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 screen = 1.0 / SCREEN_PIXEL_SIZE;              // 屏幕实际像素数
	vec2 grid = max(screen / pixel_size, vec2(1.0));    // 像素块数量
	vec2 uv = (floor(SCREEN_UV * grid) + 0.5) / grid;   // 对齐到块中心

	vec3 src = texture(screen_tex, SCREEN_UV).rgb;
	vec3 px = texture(screen_tex, uv).rgb;
	px = floor(px * color_levels + 0.5) / color_levels; // 色阶量化

	COLOR = vec4(mix(src, px, amount), 1.0);
}
