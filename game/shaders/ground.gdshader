shader_type spatial;
// Dry painted ground: world-space UVs (seamless across meshes), two-scale sampling and
// low-frequency tint noise to hide tiling. No specular, so the street always reads dry.
render_mode diffuse_lambert, specular_disabled;
#include "res://shaders/lakeside_shape.gdshaderinc"
#include "res://shaders/shore_sediment.gdshaderinc"
uniform bool landscape_contours=false;
uniform vec3 terrain_origin=vec3(700,0,0);

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tile = 3.0;
uniform bool structured_texture = false;
uniform float macro_strength = 0.10;
uniform float surface_wear = 0.0;
uniform sampler2D wear_tex : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool street_detail=false;
uniform sampler2D street_paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int entrance_count=0;
uniform vec4 entrances[8]; // actual interaction positions, ellipse x/z radii
uniform int wall_edge_count=0;
uniform vec4 wall_edges[18]; // actual wall centreline endpoints
uniform float wet = 0.0; // only used by the planter soil, never by streets
// v0.5 meadows: two more grass paintings mixed in by large-scale noise, plus bare dirt patches
uniform bool use_variety = false;
uniform sampler2D meadow_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dark_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dirt_amount = 0.12;
// v0.6 lawns: no photo texture; the same world-space palette as grass_blade.gdshader so the soil
// between the blades and the lawn beyond the blades' draw distance match the grass
uniform bool lawn_mode = false;
uniform sampler2D verge_grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 root_col : source_color = vec3(0.11, 0.26, 0.13);
uniform vec3 fresh_col : source_color = vec3(0.64, 0.85, 0.28);
uniform vec3 deep_col : source_color = vec3(0.22, 0.49, 0.31);
uniform float lawn_mix = 0.4;
uniform float painted_lawn_mix = 0.52;
// ragged edges: within `feather` metres of the plane's border, pixels drop out by noise
uniform float feather = 0.0;
instance uniform vec2 plane_size = vec2(0.0);

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

#include "res://shaders/pasture.gdshaderinc"
uniform float verge_width=0.;
uniform float corner_radius=.30;
uniform int join_count=0;
uniform vec4 joins[12];
float bank_distance(vec2 local,vec2 half_size,float radius){
	vec2 v=abs(local)-half_size+radius;
	return radius-length(max(v,0.))-min(0.,max(v.x,v.y));
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 lawn_tip(vec2 p) {
	float n1 = noise(p * 0.045 + 3.1) * 0.65 + noise(p * 0.13 + 9.0) * 0.35;
	float n2 = noise(p * 0.21 + 17.0);
	vec3 tip = mix(deep_col, fresh_col, smoothstep(0.3, 0.7, n1));
	// a few warm, sun-bleached patches
	tip = mix(tip, vec3(0.80, 0.82, 0.42), smoothstep(0.66, 0.9, noise(p * 0.03 + 41.0)) * 0.45);
	return tip * (0.93 + smoothstep(0.55, 0.95, n2) * 0.16);
}

void fragment() {
	float bank=1.;
	if(verge_width>0. && plane_size.x>0.){
		vec2 p=wpos.xz;
		float d=bank_distance((UV-.5)*plane_size,plane_size*.5,corner_radius);
		// Continue the surface across a T or a bend. Only the actual
		// intersecting roads are included, in the same world coordinates.
		if(d<verge_width*1.3){
			for(int k=0;k<join_count;k++){
				vec4 rect=joins[k];
				d=max(d,bank_distance(p-rect.xy,rect.zw,corner_radius));
			}
			float broken=.47*noise(p*1.65)+.31*noise(p*5.1+7.2)+.22*noise(p*21.);
			float distance_in=d/verge_width+.82*(broken-.5);
			if(distance_in<.085)discard;
			bank=smoothstep(.09,.94,distance_in+.19*(noise(p*43.)-.5));
		}
	} else if (feather > 0.0 && plane_size.x > 0.0) {
		vec2 e = min(UV, 1.0 - UV) * plane_size;
		float d = min(e.x, e.y);
		float n = noise(wpos.xz * 1.23) * 0.44 + noise(wpos.xz * 3.7 + 3.0) * 0.34 + noise(wpos.xz * 14.2) * 0.22;
		if (d < feather * n) { discard; }
	}
	if (lawn_mode) {
		vec3 lc = mix(root_col, lawn_tip(wpos.xz), lawn_mix);
		// soft painted strokes instead of a photographed texture
		float s1 = noise(vec2(wpos.x * 1.6 + wpos.z * 0.4, wpos.z * 5.5));
		float s2 = noise(wpos.xz * 0.6 + 11.0);
		vec2 diagonal = mat2(vec2(.8,.6),vec2(-.6,.8)) * wpos.xz;
		float roots = noise(diagonal * 3.6 + 8.9);
		float shade = noise(diagonal * .17 + 3.2);
		float loam = smoothstep(.62,.86,.46 * s2 + .32 * roots + .22 * s1);
		lc *= .79 + s1 * .14 + s2 * .12 + (roots - .5) * .10;
		vec3 painted = mix(texture(albedo_tex, wpos.xz / tile).rgb,
			texture(albedo_tex, diagonal / (tile * .62) + vec2(.16,.45)).rgb, .3 + .24*s2);
		vec3 field = mix(lc, painted * vec3(.73,.82,.66), painted_lawn_mix);
		field *= mix(vec3(.86,.92,.94),vec3(1.09,1.05,.94),shade);
		ALBEDO = mix(field,vec3(.22,.18,.081),loam*.33) * tint.rgb;
	} else {
	vec2 uv = wpos.xz / tile;
	vec3 a = texture(albedo_tex, uv).rgb;
	vec3 b = texture(albedo_tex, uv * 0.43 + vec2(0.31, 0.17)).rgb;
	float n = noise(wpos.xz * 0.07);
	vec3 c = structured_texture ? a : mix(a, b, smoothstep(0.3, 0.7, n) * 0.45);
	if (use_variety) {
		vec3 m = texture(meadow_tex, wpos.xz / (tile * 1.3) + vec2(0.13, 0.41)).rgb;
		vec3 dk = texture(dark_tex, wpos.xz / (tile * 1.1) + vec2(0.57, 0.23)).rgb;
		float n1 = noise(wpos.xz * 0.045 + 3.1) * 0.65 + noise(wpos.xz * 0.13 + 9.0) * 0.35;
		float n2 = noise(wpos.xz * 0.06 + 17.0) * 0.7 + noise(wpos.xz * 0.21) * 0.3;
		c = mix(c, m, smoothstep(0.42, 0.62, n1) * 0.85);
		c = mix(c, dk * 1.08, smoothstep(0.55, 0.75, n2) * 0.7);
		float nd = noise(wpos.xz * 0.09 + 31.0) * 0.6 + noise(wpos.xz * 0.35 + 5.0) * 0.4;
		vec3 dt = texture(dirt_tex, wpos.xz / (tile * 1.2)).rgb;
		c = mix(c, dt, smoothstep(1.0 - dirt_amount, 1.0 - dirt_amount * 0.4, nd) * 0.85);
	}
	c *= 1.0 + (noise(wpos.xz * 0.025 + 7.0) - 0.5) * macro_strength * 2.0;
	if(surface_wear>0.0){
		float scuff=smoothstep(.43,.70,noise(wpos.xz*.45+23.));
		vec3 grain=texture(wear_tex,wpos.xz/3.7).rgb;
		c=mix(c,grain,surface_wear*scuff);
		c*=1.0+(noise(wpos.xz*.18+9.)-.5)*surface_wear*.45;
	}
	if(street_detail){
		// Preserve the original paver joints; all additional variation stays inside their colour range.
		vec3 pigment=texture(street_paint,uv).rgb;
		float light=dot(pigment,vec3(.2126,.7152,.0722));
		c*=.96+.08*light;
		// Warm earth caught in the unpainted village paving near both kerbs.
		float shoulder=abs(abs(wpos.z+11.)-3.);
		float silt=1.-smoothstep(.13,.65+1.4*n,shoulder);
		float patina=.28+.40*noise(wpos.xz*.57+8.)+.32*n;
		c*=mix(vec3(.93,.84,.74), vec3(.75,.64,.51),silt*patina);
		vec2 slab=floor(wpos.xz/vec2(.72,.48));
		float replace=step(.977,hash(slab+7.));
		c=mix(c,c*vec3(1.025,1.035,1.04),replace*.7);
		float traffic=0.;
		for(int entry=0;entry<8;entry++){
			if(entry>=entrance_count)break;
			vec2 dist=(wpos.xz-entrances[entry].xy)/entrances[entry].zw;
			traffic=max(traffic,1.-smoothstep(.2,1.,length(dist)));
		}
		float centre=max(1.-smoothstep(.6,1.65,abs(wpos.z+11.)),(1.-smoothstep(.5,1.25,abs(wpos.x-19.7)))*step(-5.5,wpos.z));
		c=mix(c,c*1.055,max(traffic,centre*.32)); // matte foot polishing, no rain gloss
		float edge=100.;
		for(int wall=0;wall<18;wall++){
			if(wall>=wall_edge_count)break;
			vec2 a=wall_edges[wall].xy,b=wall_edges[wall].zw,ab=b-a;
			edge=min(edge,length(wpos.xz-(a+ab*clamp(dot(wpos.xz-a,ab)/max(dot(ab,ab),.001),0.,1.))));
		}
		float dust=(1.-smoothstep(.13,.37,edge))*smoothstep(.28,.73,noise(wpos.xz*1.7));
		c=mix(c,vec3(.66,.61,.49),dust*.14*(1.-traffic));
		// Very few shallow hairline cracks, broken across the slab rather than a town-wide grid.
		vec2 local=fract(wpos.xz/vec2(.72,.48));
		float crack=(1.-smoothstep(.001,.004,abs(local.x-(.26+.13*sin(local.y*8.)))))*step(.991,hash(slab+31.))*step(.15,local.y)*step(local.y,.85);
		c*=1.-crack*.15;
		// Weather the two outermost edges of the southern cobblestone lane.
		if(wpos.z>32.1 && wpos.z<85.21){
			float x=abs(wpos.x-19.7);
			float ragged=.31*(noise(wpos.xz*1.7)-.5)+.18*(noise(wpos.xz*6.4)-.5);
			float side=smoothstep(2.03,2.57,x+ragged);
			vec3 grass=texture(verge_grass,wpos.xz/2.6).rgb*vec3(.57,.78,.52);
			c=mix(c,grass,.78*side);
		}
	}
	c = mix(c, c * 0.55, wet);
	ALBEDO = c * tint.rgb;
	if(bank<1.){
		float grain=noise(wpos.xz*16.);
		vec3 margin=mix(vec3(.147,.092,.048),ALBEDO,.36+.37*grain);
		vec3 dirt=mix(margin,ALBEDO,smoothstep(.34,.99,bank));
		ALBEDO=mix(pasture(wpos.xz,verge_grass),dirt,smoothstep(.01,.58,bank));
	}
	}
	ROUGHNESS = 1.0;
	if(landscape_contours){
		float shore=water_distance(wpos.xz-terrain_origin.xz);
		ALBEDO=sand_verge(ALBEDO,wpos.xz,shore);
	}
	SPECULAR = 0.0;
}
