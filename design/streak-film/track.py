# track.py out.wav length land : the celebration's sounds at their beats (the same as StreakPush.swift), a little louder than in the app
import sys,wave,struct
out,length,land=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); R=44100; b=[0.0]*int(R*length); o=land-3.40
for name,at,v in [('peep',.30,.12),('nudge',1.58,.20),('nudge',2.02,.20),('fall',2.66,.12),('land',3.40,.28),('shades',4.60,.12)]:
    w=wave.open(f'adhdy/Goj/Sounds/streak_{name}.wav'); n=w.getnframes(); s=struct.unpack(f'<{n}h',w.readframes(n)); i0=int((at+o)*R)
    for i,x in enumerate(s):
        if 0<=i0+i<len(b): b[i0+i]+=x/32768*v*1.8
w=wave.open(out,'w'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(b''.join(struct.pack('<h',int(max(-1,min(1,x))*32767)) for x in b)); print('peak',max(map(abs,b)))
