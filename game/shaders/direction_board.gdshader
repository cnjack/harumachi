shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform sampler2D letters: filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 accent: source_color;
uniform int number;
uniform float facing=1.;
uniform vec4 front_caption;
uniform vec4 back_caption;
varying vec3 pos;
varying vec3 local_n;
void vertex(){pos=VERTEX;local_n=NORMAL;}
float rect(vec2 a, vec2 b){vec2 r=abs(a)-b;return max(r.x,r.y);}
float mark(vec2 p){
 if(number==0){
  float canopy=max(abs(p.y-.34)-.24,abs(p.x)-.78+.22*p.y);
  float room=rect(p+vec2(.0,.19),vec2(.62,.41));
  float door=rect(p-vec2(.27,-.38),vec2(.17,.47));
  float window=rect(p-vec2(-.26,-.23),vec2(.20,.18));
  return min(max(canopy,-max(abs(mod(p.x+.15,.30)-.15)-.041,p.y-.42)),max(room,-min(door,window)));
 }
 if(number==1){
  float roof=max(abs(p.y+abs(p.x)*.80-.64)-.124,abs(p.x)-.8);
  float house=max(rect(p+vec2(0.,.16),vec2(.54,.45)),p.y+.80*abs(p.x)-.51);
  return min(roof, max(house,-rect(p-vec2(-.08,-.51),vec2(.17,.34))));
 }
 if(number==3){
  float wave=abs(p.y+.29-.10*sin(p.x*6.))-.085;
  float hill=abs(p.y-.55+.87*abs(p.x+.17))-.11;
  return max(min(wave,hill),abs(p.x)-.75);
 }
 if(number==4){
  float bus=length(max(abs(p)-vec2(.39,.42),vec2(0.)))-.13;
  float glass=rect(p-vec2(0.,.13),vec2(.40,.25));
  float lights=length(vec2(abs(p.x)-.32,p.y+.32))-.076;
  float wheels=rect(vec2(abs(p.x)-.34,p.y+.54),vec2(.10,.13));
  return min(wheels,max(bus,-min(glass,lights)));
 }
 vec2 left=p-vec2(-.32,.15);vec2 right=p-vec2(.37,.34);
 float a=length(vec2(dot(left,vec2(.81,-.59))/.51,dot(left,vec2(.59,.81))/.217))-.93;
 float b=length(vec2(dot(right,vec2(.72,.694))/.54,dot(right,vec2(-.694,.72))/.236))-.98;
 float stem=rect(p-vec2(.03,-.24),vec2(.06,.38));
 return min(stem,min(a,b)*.33);
}
void fragment(){
 vec2 p=pos.xy;
 float v=float(min(number,2));
 float t=p.y+.008*sin(p.x*6.+v*3.)+.003*sin(p.x*16.+v*2.+p.y*19.);
 float band=sin(t*121.+v*.5)+.72*sin(t*77.+p.x*1.7);
 float grain=.92+.046*band+.046*sin(t*279.+v*2.+band*1.7)-.11*smoothstep(1.08,1.59,band);
 float fine=(1.-smoothstep(.002,.009,fwidth(t)))*sin(t*510.+v*13.+3.*band);
 vec3 base=vec3(.56,.292,.112)*(grain+.029*fine)*(1.-.085*v);
 vec3 rim=vec3(.195,.081,.035)*grain;
 vec3 ink=vec3(.029,.014,.010);
 vec3 cream=vec3(.998,.879,.59);
 vec3 stain=accent.rgb*(.70+.20*grain);
 vec3 color=rim;
 if(abs(local_n.z)>.96){
  float q=p.x-.013+.021*abs(p.y)+.00045*sin(107.*p.y+v);
  float edge=smoothstep(.361,.367,q);
  float slash=smoothstep(.331,.335,q)*(1.-smoothstep(.341,.345,q));
  vec2 m=(p-vec2(number==0?-.405:-.415,.0))/.078;
  float sym=mark(m*1.07);
  float circle=length(m);
  float aa=clamp(.6*fwidth(p.x)/.087,.015,.18);
  float logo=1.-smoothstep(-aa,aa,sym);
  float spot=1.-smoothstep(1.-aa,1.+aa,circle);
  bool rear=local_n.z*facing<0.;
  vec4 caption=rear?back_caption:front_caption;
  vec2 uv=(p-caption.xy)/vec2(caption.z,-caption.w)+.5;
  if(local_n.z<0.)uv.x=1.-uv.x;
  float cut=texture(letters,uv).r;
  cut=max(cut,texture(letters,uv+vec2(.002,.0)).r);
  cut=max(cut,texture(letters,uv-vec2(.002,.0)).r);
  cut=smoothstep(.045,.7,cut);
  color=mix(base,stain,max(slash,edge));
  color=mix(color,stain,spot);
  color=mix(color,cream,logo);
  color=mix(color,ink,cut*.98);
 }else if(abs(local_n.z)>.36){
  color=base*(local_n.y>0.?.99:.65);
 }
 ALBEDO=color;
 EMISSION=color*vec3(.136,.108,.085);
 ROUGHNESS=.93;
}
