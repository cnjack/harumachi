#include "res://shaders/water_motion.gdshaderinc"
#include "res://shaders/lakeside_shape.gdshaderinc"
#include "res://shaders/shallows.gdshaderinc"
#ifdef LOTUS_POND
uniform vec4 pens;
#endif
uniform vec4 deep_color : source_color=vec4(.018,.345,.435,1);
uniform vec4 middle_color : source_color=vec4(.022,.63,.665,1);
uniform vec4 shallow_color : source_color=vec4(.34,.84,.77,1);
uniform vec4 foam_color : source_color=vec4(.87,.97,.95,1);
uniform float flow_highlight=.18;
uniform float ripple_contrast=.072;
uniform float sun_path_width=24.0;
uniform float foam_amount=.22;
uniform float shallow_opacity=.34;
uniform float sunlight_amount=1.0;
uniform float lamp_amount=0.0;
uniform float moonlight_amount=1.0;
uniform vec3 moon_position=vec3(95,118,420);
// Positions of actual nearby farm lamps, filled after the farm finishes building.
uniform vec3 reflection_lamps[8];
uniform float reflection_lamp_weights[8];
uniform int reflection_lamp_count=0;
uniform sampler2D scene_depth : hint_depth_texture,repeat_disable,filter_nearest;
uniform sampler2D sky_day : source_color,filter_linear_mipmap;
uniform sampler2D sky_dusk : source_color,filter_linear_mipmap;
uniform sampler2D sky_night : source_color,filter_linear_mipmap;
uniform float dusk_w=0.0;
uniform float night_w=0.0;
uniform vec3 sun_direction=vec3(.5,.5,.3);
uniform float sky_drift=0.;
uniform float sky_dusk_offset=0.;
uniform float sky_night_offset=0.;
uniform float sky_vertical_scale=1.;
uniform float cloud_cover=.28;
uniform bool poc_sky=false;
#include "res://shaders/lakeside_reflection.gdshaderinc"
// Relative coordinates at the actual casting targets. Suppress surface tells during a cast.
uniform vec4 fish_sites[4];
uniform bool angling=false;
float feeding_ring(vec2 q,float time){
 if(angling)return 0.;
 float flash=0.;
 float aa=length(fwidth(q));
 for(int i=0;i<4;i++){
  vec4 site=fish_sites[i];
  vec2 delta=q-site.xy;
  if(site.z<=0.||dot(delta,delta)>1.9)continue;
  float age=mod(time*site.z+site.w,7.6);
  if(age>1.95)continue;
  float r=length(delta*vec2(.94,1.05))+.018*sin(dot(delta,vec2(8.1,3.6))+time*2.);
  float front=age*.58;
  float bank=min(abs(r-front),abs(r-front+.19));
  flash=max(flash,(1.-smoothstep(.006,.029+aa,bank))*(1.-smoothstep(.42,1.95,age))*.034/(.034+.69*aa));
 }
 return flash*.46;
}
varying vec2 p;
varying vec3 world_position;
void vertex(){
 p=VERTEX.xz;
 #ifndef LOTUS_POND
 VERTEX.y+=water_waves(p,water_clock()).z;
 #endif
 world_position=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;
}

void fragment(){
 float t=water_clock();
 #ifdef LOTUS_POND
 // The village pond is built over a flat, walkable field. Its floor stays
 // below both nursery schools. Use radial metres for the optical depth.
 float d=UV.x;
 float inland=d+.16;
 float basin=.045+1.72*smoothstep(.0,7.6,-d);
 float river_weight=0.;
 vec2 velocity=vec2(.025,.018);
 #else
 float d=water_distance(p);
 float inland=d-.49;
 float basin=water_depth_at(p);
 float river_weight=1.-smoothstep(70.,83.,p.x);
 vec2 velocity=mix(vec2(.035,.015),flow_direction(p)*.38,river_weight);
 #endif
 float raw_depth=textureLod(scene_depth,SCREEN_UV,0.0).r;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 vec3 ndc=vec3(SCREEN_UV*2.0-1.0,raw_depth*2.0-1.0);
 #else
 vec3 ndc=vec3(SCREEN_UV*2.0-1.0,raw_depth);
 #endif
 vec4 behind=INV_VIEW_MATRIX*INV_PROJECTION_MATRIX*vec4(ndc,1.0);
 float actual_depth=basin;
 vec2 bed=p;
 if(abs(behind.w)>.00001){
  behind.xyz/=behind.w;
  bed+=behind.xz-world_position.xz;
  actual_depth=clamp(world_position.y-behind.y,0.0,5.0);
 }
 float pixel=length(fwidth(p));
 float footprint=length(fwidth(bed));
 float shelf=water_noise(bed*.29)*.7 + water_noise(bed*.94)*.3;
 #ifdef LOTUS_POND
 vec2 frame=min(abs(p-pens.xy),abs(p-pens.zw));
 float nursery=1.-smoothstep(.96,1.12,max(frame.x/1.43,frame.y/1.22));
 float fry=nursery*(1.-smoothstep(.026,.056,actual_depth));
 float depth=basin;
 #else
 // Keep shallows transparent over the real rocks, supports and fish.
 float depth=mix(basin,actual_depth,.96);
 #endif
 depth*=.66+.68*shelf;
 float depth_weight=smoothstep(.22,2.25,depth);
 float flowing=flow_sample(p,velocity,t);
 vec3 ripple=water_waves(p,t);
 vec2 slopes=ripple.xy*.65+water_fine_slopes(p,t)*.18;
 vec3 normal=normalize(vec3(-slopes.x,1.0,-slopes.y));
 vec3 sight=normalize(CAMERA_POSITION_WORLD-world_position);
 vec3 reflected=reflect(-sight,normal);
 vec3 sky_ray=vec3(reflected.x,abs(reflected.y),reflected.z);
 vec2 sky_uv=vec2(atan(sky_ray.z,sky_ray.x)/6.2831853+.5,acos(clamp(sky_ray.y,-1,1))/3.14159265);
 sky_uv.y=clamp((poc_sky?.55:.5)+(sky_uv.y-.5)*sky_vertical_scale,0.,1.);
 // SKY_COORDS measures longitude from -Z. Our atan(z,x) starts a quarter turn away.
 sky_uv.x-=.25;
 sky_uv.x*=poc_sky?3.:1.;
 vec3 sky=mix(texture(sky_day,sky_uv+vec2(sky_drift,0.)).rgb,texture(sky_dusk,sky_uv+vec2(sky_dusk_offset+sky_drift*(poc_sky?1.:.5),0.)).rgb,dusk_w);
 sky=mix(sky,texture(sky_night,sky_uv+vec2(sky_night_offset+sky_drift*(poc_sky?1.:.25),0.)).rgb,night_w);
 float fresnel=pow(1.0-max(dot(sight,normal),0.0),3.0);
 vec3 col=mix(shallow_color.rgb,middle_color.rgb,smoothstep(.03,.53,depth));
 col=mix(col,deep_color.rgb,smoothstep(.49,2.48,depth));
 col*=.91+.16*water_noise(p*.38+slopes*1.4);

 sky=mix(sky,vec3(.20,.28,.38),smoothstep(.45,.96,cloud_cover)*.80);
 vec3 reflection_origin=(VIEW_MATRIX*vec4(world_position+normal*.06,1.)).xyz;
 vec3 reflection_ray=normalize((VIEW_MATRIX*vec4(reflected,0.)).xyz);
 vec4 scene_hit=lake_scene_reflection(reflection_origin,reflection_ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX,world_position.y);
 sky=mix(sky,scene_hit.rgb,scene_hit.a);
 col*=mix(1.0,.22,night_w);
 float sky_weight=mix(.049,.13,night_w)+.77*fresnel;
 col=mix(col,sky,sky_weight);
 float daylight=sunlight_amount*(1.-night_w)*(1.-rain_amount)*(1.-.82*dusk_w);
 float light=shoal_light(bed+slopes*.66,t,footprint);
 float clear=smoothstep(.025,.19,depth)*(1.-smoothstep(.41,1.61,depth));
 col+=vec3(.193,.46,.39)*light*clear*daylight*(1.-sky_weight);

 // Quiet, broken bands make small waves readable away from the exact
 // reflection angle. They move with the same analytic normals as the light.
 float wave_band=slopes.x*.55+slopes.y*.85;
 float band_aa=max(fwidth(wave_band),.004);
 float crest=smoothstep(.024-band_aa,.055+band_aa,wave_band);
 float broken_crest=crest*smoothstep(.28,.61,flowing);
 col=mix(col,vec3(.58,.79,.80),broken_crest*ripple_contrast*(1.0-night_w*.65));
 float streak=smoothstep(.70,.88,flowing)*river_weight;
 col=mix(col,vec3(.66,.88,.86),streak*flow_highlight*(1.0-night_w*.75));
 // Sparse moving dashes exist only inside the reflected sun/moon/light path.
 float fragments=water_sparkle_mask(p,velocity,t);
 float sun_path=pow(max(dot(reflected,normalize(sun_direction)),0.0),sun_path_width);
 float sun_glints=sun_path*fragments*sunlight_amount*(1.0-night_w)*(1.0-rain_amount);
 vec3 sun_color=mix(vec3(1.0,.98,.84),vec3(1.0,.76,.43),dusk_w);
 col=mix(col,sun_color,clamp(sun_glints*.72,0.0,.72));
 float moon_path=pow(max(dot(reflected,normalize(moon_position-world_position)),0.0),96.0);
 float moon_glints=moon_path*fragments*night_w*moonlight_amount*(1.0-rain_amount*.85);
 vec3 lamp_glints=vec3(0.0);
 for(int light_index=0;light_index<8;light_index++){
  if(light_index<reflection_lamp_count){
   vec3 to_lamp=reflection_lamps[light_index]-world_position;
   float distance_to_lamp=length(to_lamp);
   float path=pow(max(dot(reflected,normalize(to_lamp)),0.0),80.0);
   float falloff=1.0-smoothstep(2.0,9.0,distance_to_lamp);
   lamp_glints+=vec3(1.0,.69,.32)*path*falloff*(.035+fragments*.965)*lamp_amount*reflection_lamp_weights[light_index];
  }
 }
 vec3 night_palette=mix(vec3(.14,.30,.38),vec3(.045,.11,.25),depth_weight);
 col=mix(col,night_palette,night_w*.12);
 col=mix(col,vec3(.65,.82,.91),rain_rings(p,t));
 col=mix(col,vec3(.85,.97,1.),feeding_ring(p,t)*(1.-night_w*.65));
 float shore_foam=lapping_edge(inland,p,t,flowing,pixel);
 #ifdef LOTUS_POND
 float stone_foam=0.;
 #else
 float stone_foam=(1.-smoothstep(.015,.115,actual_depth))*smoothstep(.48,.78,flowing);
 #endif
 float foam=clamp(max(shore_foam*4.8,stone_foam*1.82)*foam_amount,0.,.93);
 col=mix(col,foam_color.rgb,foam*(1.-night_w*.86));
 col+=vec3(.24,.26,.21)*foam*daylight;
 NORMAL=normalize((VIEW_MATRIX*vec4(normal,0)).xyz);
 ALBEDO=col;
 // The panorama is already lit. Only the remaining 30% receives directional shadows.
 EMISSION=col*.70+sun_color*sun_glints*.42+
          vec3(.48,.69,.98)*moon_glints*.36+lamp_glints*.70;
 ROUGHNESS=1.0;
 float opacity=mix(shallow_opacity,.81,smoothstep(.045,.62,depth));
 opacity=mix(opacity,.974,smoothstep(.5,1.72,depth));
 opacity=clamp(opacity+rain_amount*.042+fresnel*.26,0.,1.);
 #ifdef LOTUS_POND
 // Hide the exact polygon boundary in a narrow fringe of damp sand.
 opacity=mix(opacity,.21,fry);
 float wet=smoothstep(.0,.17,-d+(flowing-.5)*.07);
 #else
 float wet=smoothstep(.001,.077,actual_depth);
 #endif
 ALPHA=mix(opacity,1.,foam)*wet;
}
void light(){
 if(LIGHT_IS_DIRECTIONAL)DIFFUSE_LIGHT+=vec3(.30)*ATTENUATION;
}
