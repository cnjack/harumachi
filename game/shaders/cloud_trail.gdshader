shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// UV.x is a signed distance to the closest track or clearing, in metres.
uniform sampler2D meadow : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D track : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 ground;

void vertex(){
	ground=VERTEX.xz;
}

float knot(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}

float patchiness(vec2 p){
	vec2 ip=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(knot(ip),knot(ip+vec2(1.,0.)),f.x),
		mix(knot(ip+vec2(0.,1.)),knot(ip+vec2(1.)),f.x),f.y);
}

void fragment(){
	vec2 diagonal=mat2(vec2(.8,.6),vec2(-.6,.8))*ground;
	float shade=patchiness(ground*.18+7.);
	float nest=patchiness(diagonal*.73);
	float roots=patchiness(ground*3.1);
	float grit=patchiness(diagonal*12.);
	vec3 blades=texture(meadow,ground/2.52).rgb;
	vec3 leaf=texture(meadow,diagonal/5.7+vec2(.38,.13)).rgb;
	vec3 clay=texture(track,ground/2.7).rgb;
	vec3 fines=texture(track,diagonal/8.1).rgb;
	vec3 rock=texture(paving,ground/3.7).rgb;
	float variation=shade*.54+nest*.32+roots*.14;
	vec3 grass=mix(blades,leaf,.24+.42*nest);
	grass*=mix(vec3(.47,.70,.58),vec3(1.05,1.02,.72),smoothstep(.16,.84,variation));
	vec3 path=mix(clay,fines,.18+.23*shade)*vec3(.94,.81,.66);
	float verge=UV.x+(nest-.5)*.68+(roots-.5)*.51+(grit-.5)*.24;
	float dust=1.-smoothstep(-.43,.86,verge);
	float worn=1.-smoothstep(-.41,.31,verge);
	float dry=smoothstep(.64,.91,.41*shade+.35*roots+.24*grit);
	grass=mix(grass,mix(path,vec3(.225,.202,.074),.55),.37*dry);
	grass=mix(grass,vec3(.21,.221,.079),dust*(.28+.43*roots));
	path*=mix(.93,1.02,grit);
	// Continue the village paving at the same width, scale and UV origin.
	// Three metres of worn slabs and weeds lead into the clay switchback.
	float break_up=(nest-.5)*1.19+(roots-.5)*.87+(grit-.5)*.4;
	float fade=1.-smoothstep(85.26,88.9,ground.y+break_up);
	float shoulder=abs(ground.x-19.7)+break_up*.34;
	float slabs=(1.-smoothstep(2.08,2.57,shoulder))*fade;
	vec3 street=texture(paving,ground/4.).rgb*vec3(.93,.81,.69);
	ALBEDO=mix(mix(grass,mix(path,rock,UV.y),worn),street,slabs);
	ROUGHNESS=.94;
}
