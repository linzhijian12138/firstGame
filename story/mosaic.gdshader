shader_type canvas_item;
// 视频与手机相册都按逻辑像素取样，压缩色阶，保留原片时长和音轨。
uniform vec2 grid=vec2(90.0,160.0);
void fragment(){
	vec4 c=textureLod(TEXTURE,(floor(UV*grid)+0.5)/grid,0.0);
	COLOR=vec4(floor(c.rgb*vec3(14.,17.,14.)+0.5)/vec3(14.,17.,14.),c.a);
}
