shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
uniform sampler2D paint: source_color,filter_linear_mipmap_anisotropic;
uniform vec4 lacquer:source_color;
void fragment(){
	vec3 c=texture(paint,UV).rgb;
	float area=smoothstep(.006,.032,min(c.g,c.b)-c.r);
	float wear=clamp(dot(c,vec3(.27,.63,.1))*10.,.45,1.36);
	ALBEDO=mix(c,lacquer.rgb*wear,area);
	ROUGHNESS=.89;
}
