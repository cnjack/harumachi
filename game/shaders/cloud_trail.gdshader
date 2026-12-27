shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Painted meadow, warm clay tracks and ashlar in one continuous surface.
// UV.x measures distance from the trail and the little paths to each stop.
uniform sampler2D meadow : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D track : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec2 ground;

void vertex(){
	ground=VERTEX.xz;
}

void fragment(){
	vec3 green=texture(meadow,ground/3.8).rgb;
	vec3 clay=texture(track,ground/2.7).rgb;
	vec3 grit=texture(track,ground/12.0).rgb;
	vec3 rock=texture(paving,ground/3.7).rgb;
	float variation=.5+.22*sin(ground.x*.74+ground.y*.63)+.15*sin(ground.x*1.18-ground.y*.72)+.12*cos(.26*ground.y);
	float verge=UV.x+(green.r-.27)*.85+sin(ground.y*5.8+ground.x)*.085;
	float edge=1.0-smoothstep(-.46,.28,verge);
	float trail=1.0-smoothstep(-.32,.22,verge);
	vec3 grass=green*mix(vec3(.60,.84,.60),vec3(1.09,1.08,.74),variation);
	grass=mix(grass,vec3(.21,.26,.095),edge*.83);
	vec3 path=mix(clay,grit,.25)*vec3(.96,.82,.65);
	ALBEDO=mix(grass,mix(path,rock,UV.y),trail);
	ROUGHNESS=.94;
}
