shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 bark : source_color;
varying vec3 branch;
void vertex() {
	branch=VERTEX;
}
void fragment() {
	vec2 uv=vec2(UV.x*2.,UV.y*.59);
	uv.x+=.015*sin(uv.y*18.+branch.x)+.023*sin(uv.y*7.+branch.z);
	vec3 fibre=texture(grain,uv).rgb;
	float value=clamp(dot(fibre,vec3(.6,1.5,.3)),.19,1.52);
	float creases=smoothstep(.15,.84,value);
	float basal=(1.-smoothstep(.1,1.75,branch.y))*smoothstep(.46,1.,1.-value);
	ALBEDO=mix(bark*(.58+.53*creases+.24*value),vec3(.067,.121,.025),basal*.54);
	ROUGHNESS=1.;
}
