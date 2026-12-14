shader_type canvas_item;
uniform vec3 metal = vec3(0.93, 0.72, 0.32);
void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	float l = dot(ink.rgb, vec3(0.299,0.587,0.114));
	float engraving = 1.0-smoothstep(0.12,0.88,l);
	float chroma = max(max(ink.r,ink.g),ink.b)-min(min(ink.r,ink.g),ink.b);
	engraving = max(engraving,chroma*0.72);
	vec3 black = vec3(0.035,0.040,0.055) + vec3(0.028)*l;
	vec3 tone = mix(black,metal,engraving);
	float edge = min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y));
	float frame = smoothstep(0.015,0.020,edge)*(1.0-smoothstep(0.023,0.030,edge));
	tone = mix(tone,metal*0.75,frame*0.65);
	COLOR = vec4(tone,ink.a);
}
