shader_type canvas_item;
render_mode blend_mix;
uniform float pixels = 76.0;
varying vec4 tint;
void vertex(){
	tint = COLOR;
}
void fragment(){
	vec2 grid = vec2(3.0,1.0)*pixels;
	vec4 c = texture(TEXTURE, (floor(UV*grid)+0.5)/grid);
	// 在地图像素网格上采样，透明边缘按覆盖度裁切，防止缩放时出现白边。
	float coverage = step(0.865,c.a);
	COLOR = vec4(c.rgb,coverage)*tint;
}
