shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D cloth : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform int wearer;
uniform vec3 thread : source_color = vec3(.94,.69,.29);
uniform vec3 edge : source_color = vec3(.04,.35,.32);

// UV2 is the measured cutting plane of the garment. A woven strip must move
// along with the cloth, even at the bottom of a swaying skirt or apron.
float stroke(float d, float width, float aa) {
	return 1.0-smoothstep(width-aa,width+aa,abs(d));
}
vec3 ribbon(vec3 base, vec2 p, float scale, float enabled) {
	vec2 q = p/scale;
	vec2 footprint = fwidth(q);
	float aa = clamp(max(footprint.x,footprint.y)*.44,.012,.28);
	float warp = abs(fract(q.x + .5)-.5)*2.;
	float diamond = warp + abs(q.y);
	vec3 fill = mix(edge,base,.19);
	float lines = max(stroke(abs(q.y)-.86,.053,aa),stroke(diamond-.63,.105,aa));
	lines=max(lines,stroke(diamond,.18,aa));
	fill=mix(fill,thread,lines);
	fill=mix(fill,vec3(.62,.14,.062),stroke(abs(q.y)-.985,.036,aa));
	float band = stroke(q.y,1.025,aa)*enabled*(1.-smoothstep(.32,.85,aa*2.));
	return mix(base,fill,band);
}
void fragment() {
	vec3 src = texture(cloth,UV).rgb;
	vec3 col = src*COLOR.rgb;
	float x=abs(UV2.x);
	float h=UV2.y;
	if(wearer==1) {
		float jacket=step(.79,h)*step(h,1.315)*step(.008,src.g-src.r);
		col=ribbon(col,vec2(h*.54,x-.083),.012,jacket);
	} else if(wearer==2) {
		float skirt=step(.006,src.b-src.r)*step(src.r,.14);
		col=ribbon(col,vec2(UV2.x*.60,h-.503),.036,skirt);
		col=ribbon(col,vec2(UV2.x*.58,h-.572),.012,skirt);
		float cardi=step(.81,h)*step(h,1.23);
		col=ribbon(col,vec2(h*.62,x-.114),.011,cardi);
	} else if(wearer==3) {
		col=ribbon(col,vec2(UV2.x*.55,h-.534),.025,step(.32,src.b)*step(x,.231));
	} else if(wearer==4) {
		col=ribbon(col,vec2(UV2.x*.53,h-.788),.017,step(src.b,src.g)*step(x,.17));
	} else if(wearer==5) {
		col=ribbon(col,vec2(UV2.x*.55,h-.569),.029,step(.19,src.g-src.b));
	} else {
		col=ribbon(col,vec2(UV2.x*.50,h-1.06),.014,step(.48,src.r)*step(.41,src.b));
	}
	ALBEDO=col;
	ROUGHNESS=.95;
	if(!FRONT_FACING) NORMAL=-NORMAL;
}
