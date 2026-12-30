shader_type spatial;
render_mode diffuse_toon,specular_disabled,cull_disabled;
global uniform float wind_strength;
global uniform vec2 wind_direction;
global uniform vec4 grass_push;
uniform sampler2D leaves : source_color,filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color=vec3(1.);
uniform vec3 root;
uniform float height;
uniform float maturity=1.;
varying float tip;
void vertex() {
	tip=clamp((VERTEX.y-root.y)/height,0.,1.);
	vec3 anchor=(MODEL_MATRIX*vec4(root,1.)).xyz;
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float h=length(MODEL_MATRIX[1].xyz)*height;
	float gust=dot(anchor.xz,vec2(1.04,.67))-TIME*2.36;
	float ripple=sin(gust)+.35*sin(gust*1.75+dot(p.xz,vec2(3.,-1.4))+TIME);
	float band=dot(anchor.xz,wind_direction)*.21-TIME*1.55;
	float swell=.66+.63*pow(.5+.5*sin(band),2.);
	vec2 wind=wind_direction*wind_strength*(.038*ripple+.021)*swell;
	vec2 away=anchor.xz-grass_push.xz;
	float reach=length(away);
	float push=(1.-smoothstep(.08,max(.1,grass_push.w),reach))*(1.-smoothstep(1.3,2.6,h))*(1.-smoothstep(.4,1.4,abs(grass_push.y-anchor.y)));
	// A shared pivot keeps the blades of a hill together as the walker passes.
	vec2 bend=wind+away/max(reach,.14)*.47*push;
	float flex=tip*tip*min(h,2.7);
	vec3 delta=vec3(bend.x,-.62*dot(bend,bend),bend.y)*flex;
	VERTEX+=(inverse(MODEL_MATRIX)*vec4(delta,0.)).xyz;
}
void fragment(){
	vec3 leaf=texture(leaves,UV).rgb*tint;
	vec3 green=vec3(.32,.87,.24)*dot(leaf,vec3(.31,.61,.08));
	ALBEDO=mix(green,leaf,maturity)*mix(.69,1.,smoothstep(.02,.54,tip));
	ROUGHNESS=.91;
}
