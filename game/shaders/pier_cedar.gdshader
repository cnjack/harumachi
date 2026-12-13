shader_type spatial;
render_mode diffuse_toon,specular_disabled;
uniform sampler2D cedar: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float waterline=-.28;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 grain=texture(cedar,UV).rgb;
 float wet=1.-smoothstep(waterline-.05,waterline+.09+.012*sin(p.x*31.+p.z*12.),p.y);
 vec3 wood=grain*vec3(.56,.51,.46);
 ALBEDO=mix(wood,wood*vec3(.29,.38,.48),wet);
 ROUGHNESS=1.-wet*.32;
}
