shader_type canvas_item;
uniform vec3 metal = vec3(0.93,0.72,0.32);
uniform bool face_motion = true;
uniform bool figure = false;
uniform float phase = 0.0;
uniform float life : hint_range(0.0,1.0) = 1.0;
void fragment(){
	vec2 uv=UV;
	float t=TIME+phase*4.0;
	float interior=smoothstep(.13,.25,uv.x)*smoothstep(.13,.25,1.0-uv.x)*smoothstep(.15,.27,uv.y)*smoothstep(.15,.27,1.0-uv.y);
	vec2 sample_uv=uv;
	if(face_motion){
		float power=figure ? .011 : .004;
		sample_uv.x+=sin(t*1.8+uv.y*7.0)*interior*power*life;
		sample_uv.y+=cos(t*1.4+uv.x*6.0)*interior*power*.65*life;
	}
	vec4 ink=texture(TEXTURE,sample_uv);
	float l=dot(ink.rgb,vec3(.299,.587,.114));
	float engraving=1.0-smoothstep(.12,.88,l);
	float chroma=max(max(ink.r,ink.g),ink.b)-min(min(ink.r,ink.g),ink.b);
	engraving=max(engraving,chroma*.72);
	vec3 black=vec3(.035,.040,.055)+vec3(.028)*l;
	vec3 tone=mix(black,metal,engraving);
	float edge=min(min(uv.x,1.0-uv.x),min(uv.y,1.0-uv.y));
	float frame=smoothstep(.015,.020,edge)*(1.0-smoothstep(.023,.030,edge));
	tone=mix(tone,metal*.75,frame*.65);
	float sweep_pos=fract(t*.29)*1.8-.25;
	float diagonal=uv.x+uv.y*.40;
	float sweep=1.0-smoothstep(.015,.14,abs(diagonal-sweep_pos));
	float broad=1.0-smoothstep(.02,.35,abs(diagonal-sweep_pos));
	float pulse=.55+.45*sin(t*2.1+uv.y*4.0);
	// Animated foil catches light on the face even where the original texture is dark.
	vec3 foil=mix(metal,vec3(1.0,.96,.84),.40);
	tone+=life*(foil*engraving*(sweep*.52+pulse*.075)+foil*broad*.085+foil*frame*(.16+sweep*.8));
	if(face_motion){
		vec2 star=vec2(.24+.52*(.5+.5*sin(t*.71)),.29+.42*(.5+.5*cos(t*.91)));
		vec2 d=abs(uv-star);
		float glint=max((1.0-smoothstep(.001,.009,d.x))*(1.0-smoothstep(.01,.062,d.y)),(1.0-smoothstep(.001,.007,d.y))*(1.0-smoothstep(.01,.047,d.x)));
		float blink=pow(max(0.0,sin(t*2.5)),6.0);
		tone+=life*foil*glint*blink*(figure ? .95 : .50)*interior;
		if(figure){
			float halo=exp(-length((uv-vec2(.5,.5))*vec2(1.0,1.2))*5.0);
			tone+=life*foil*halo*(.06+.055*sin(t*1.7))*engraving;
		}
	}
	COLOR=vec4(clamp(tone,vec3(0.0),vec3(1.0)),COLOR.a);
}
