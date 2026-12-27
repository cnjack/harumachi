shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;

uniform sampler2D painting: source_color, filter_linear_mipmap_anisotropic;
uniform float seasoning = 0.0;
varying float along;

void vertex(){
	along=VERTEX.z;
}

void fragment(){
	vec3 original=texture(painting,UV).rgb;
	// Keep Rodin's wood, toasted edges and grill marks. Alternate the peppers
	// on the occupied part of the skewer, with a different order on each stick.
	float band=floor((along+.215)*24.);
	float type=mod(band+seasoning,4.);
	float flesh=smoothstep(.018,.073,original.g)*smoothstep(-.215,-.187,along)*(1.-smoothstep(.053,.071,along));
	vec3 tint=vec3(1.);
	if(type<1.)tint=vec3(.89,.22,.23);
	else if(type<2.)tint=vec3(.26,1.22,.52);
	else if(type<3.)tint=vec3(1.,.88,.65);
	ALBEDO=original*mix(vec3(1.),tint,flesh);
	ROUGHNESS=.81;
}
