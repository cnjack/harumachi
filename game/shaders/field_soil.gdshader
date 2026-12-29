shader_type spatial;
render_mode diffuse_toon,specular_disabled;
uniform sampler2D furrows : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 soil_tint : source_color=vec3(1.);
uniform bool watered=false;
varying float shoulder;
varying vec2 site;

void vertex(){
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	// The Rodin bed is roughly +/- .95 m. Preserve the actual furrow
	// heights at planting sockets, rolling just the outside into the verge.
	vec2 corner=abs(VERTEX.xz)-vec2(.65);
	float edge=length(max(corner,0.))+min(max(corner.x,corner.y),0.);
	float warp=.025*sin(dot(site,vec2(14.,8.)))+.022*cos(dot(site,vec2(9.,-19.)));
	shoulder=smoothstep(.045,.286,edge+warp);
	VERTEX.y-=shoulder*.255;
}
void fragment(){
	vec3 clods=texture(furrows,UV).rgb;
	float grit=fract(52.982*fract(dot(floor(site*96.),vec2(.06711,.00584))));
	vec3 earth=mix(clods*soil_tint,vec3(.205,.105,.048)*(.82+.34*grit),.64*shoulder);
	ALBEDO=earth*(watered?vec3(.44,.36,.34):vec3(.91,.88,.82));
	ROUGHNESS=watered?.59:.96;
}
