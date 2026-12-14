"""Original procedural Foley for Cuarenta. No external recordings or music."""
import math, random, struct, wave
from pathlib import Path
SR=44100
TAU=math.tau
rng=random.Random(5342)
OUT=Path("assets/audio")
OUT.mkdir(parents=True,exist_ok=True)
def noise():
    return rng.uniform(-1,1)
def env(t,attack,decay):
    return min(1,t/max(.0001,attack))*math.exp(-t/decay)
def thud(t):
    return (math.sin(TAU*112*t)*.43+math.sin(TAU*174*t)*.17)*env(t,.001,.032)
def paper(t):
    return (noise()*.30+math.sin(TAU*1750*t)*.06)*env(t,.006,.025)
def chip(t):
    return (math.sin(TAU*1900*t)*.20+math.sin(TAU*2770*t)*.13+math.sin(TAU*680*t)*.23+noise()*.12)*env(t,.0007,.032)
def bell(t,f):
    return (math.sin(TAU*f*t)*.26+math.sin(TAU*f*2.01*t)*.10+math.sin(TAU*f*3.02*t)*.035)*env(t,.005,.20)
def event(length,parts,peak=.75):
    n=int(length*SR)
    out=[0.0]*n
    for at,fn,gain in parts:
        for i in range(int(at*SR),n):
            t=i/SR-at
            out[i]+=fn(t)*gain
    return out
def save(name,raw,peak=.74,stereo=False):
    n=len(raw)
    maxv=max(max(abs(x) for x in raw),.001)
    gain=peak/maxv
    frames=bytearray()
    for i,x in enumerate(raw):
        # Short fade to silence prevents cut-off clicks; room is periodic.
        fade=1 if stereo else min(1,i/(SR*.001),(n-1-i)/(SR*.012))
        v=max(-1,min(1,x*gain*fade))
        frames.extend(struct.pack("<h",int(v*32767)))
        if stereo:
            right=v*.92+.045*math.sin(TAU*113*i/SR)
            frames.extend(struct.pack("<h",int(max(-1,min(1,right))*32767)))
    with wave.open(str(OUT/("casino_"+name+".wav")),"wb") as f:
        f.setnchannels(2 if stereo else 1); f.setsampwidth(2); f.setframerate(SR); f.writeframes(frames)
save("deal",event(.15,[(0,paper,.8),(.035,thud,.35)]),.54)
save("play",event(.22,[(0,paper,.7),(.055,thud,1),(.06,chip,.18)]),.76)
save("select",event(.10,[(0,paper,.5),(.014,chip,.20)]),.31)
save("capture",event(.42,[(0,paper,.85),(.045,paper,.65),(.09,paper,.5),(.16,thud,.7),(.19,chip,.55),(.24,chip,.28)]),.68)
save("fall",event(.62,[(0,chip,1),(.065,chip,.7),(.095,lambda t:bell(t,659.25),.8)]),.75)
save("clean",event(.76,[(0,paper,.8),(.08,thud,.65),(.13,chip,.7),(.18,lambda t:bell(t,523.25),.7),(.29,lambda t:bell(t,783.99),.75)]),.77)
save("combo",event(1.04,[(0,chip,1),(.055,chip,.85),(.11,chip,.65),(.15,lambda t:bell(t,523.25),.70),(.29,lambda t:bell(t,659.25),.75),(.43,lambda t:bell(t,1046.50),.8)]),.81)
save("win",event(1.68,[(0,chip,.85),(.12,lambda t:bell(t,392),.7),(.26,lambda t:bell(t,523.25),.8),(.42,lambda t:bell(t,659.25),.9),(.58,lambda t:bell(t,783.99),.8),(.75,lambda t:bell(t,1046.5),.8)]),.80)
save("correct",event(.42,[(0,lambda t:bell(t,783.99),.8),(.085,lambda t:bell(t,1046.5),.7)]),.46)
save("error",event(.23,[(0,lambda t:bell(t,293.66),.5),(.05,thud,.25)]),.33)
# A seamless, low-volume stylized room texture, not recorded conversations.
length=8
room=[]
partials=[(rng.randrange(350,4200)/length,rng.random()*TAU,rng.uniform(.003,.02)) for _ in range(80)]
for i in range(length*SR):
    t=i/SR
    room.append(sum(a*math.sin(TAU*f*t+p) for f,p,a in partials)*(.65+.25*math.sin(TAU*.25*t))+.03*math.sin(TAU*60*t))
for at in [.6,1.9,2.08,4.1,5.75,6.6,6.77]:
    for i in range(int(at*SR),min(len(room),int((at+.14)*SR))):
        room[i]+=chip(i/SR-at)*.12
save("room",room,.27,True)
print("Generated 11 original casino audio cues (44.1 kHz)")
