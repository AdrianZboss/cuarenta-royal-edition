shader_type canvas_item;
void fragment(){
	vec2 p=UV-vec2(.5);
	float r=length(p*vec2(1.1,1.0));
	float edge=1.0-smoothstep(.47,.55,r);
	float center=1.0-smoothstep(.0,.72,r);
	float weave=sin(UV.x*1800.0)*sin(UV.y*1800.0)*.006;
	vec3 color=mix(vec3(.025,.037,.036),vec3(.075,.125,.105),center)+weave;
	float ring=1.0-smoothstep(.001,.004,abs(length(p*vec2(1.0,1.0))-.39));
	color+=vec3(.19,.13,.05)*ring*.18;
	vec2 q=abs(p)-vec2(.45,.46);
	float round_mask=1.0-smoothstep(.025,.027,length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0));
	COLOR=vec4(color,round_mask);
}