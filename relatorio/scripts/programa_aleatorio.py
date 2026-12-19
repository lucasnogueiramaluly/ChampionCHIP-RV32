import random,sys
random.seed(int(sys.argv[1])); r=random.randrange; w=[]
R=lambda f7,s2,s1,f3,d:(f7<<25)|(s2<<20)|(s1<<15)|(f3<<12)|(d<<7)|0x33
I=lambda im,s1,f3,d,op:((im&0xfff)<<20)|(s1<<15)|(f3<<12)|(d<<7)|op
S=lambda im,s2,s1,f3:(((im>>5)&0x7f)<<25)|(s2<<20)|(s1<<15)|(f3<<12)|((im&31)<<7)|0x23
w.append((0x10010<<12)|(31<<7)|0x37)
for d in range(1,31): w.append((r(1<<20)<<12)|(d<<7)|0x37); w.append(I(r(4096),d,0,d,0x13))
for a in range(16): w.append(S(4*a,r(31),31,2))
while len(w)<470:
    k=r(12); s1,s2,d=r(31),r(31),r(1,31)
    if k<4: f=r(8); w.append(R(0x20 if f in(0,5) and r(2) else 0,s2,s1,f,d))
    elif k<6:
        f=r(8); w.append(I((r(32)|(0x400 if f==5 and r(2) else 0)) if f in(1,5) else r(4096),s1,f,d,0x13))
    elif k==6: w.append(R(1,s2,s1,r(4),d))
    elif k==7: w.append(R(0x40,s2,s1,r(3),d))
    elif k==8: f=r(3); w.append(S((r(64)>>f)<<f,s2,31,f))
    elif k==9: f=random.choice([0,1,2,4,5]); z=f&3; w.append(I((r(64)>>z)<<z,31,f,d,0x03))
    elif k==10: f=random.choice([0,1,4,5,6,7]); w.append((s2<<20)|(s1<<15)|(f<<12)|(8<<7)|0x63)   # pula uma instrução
    else: w.append((8<<20)|0<<12|(d<<7)|0x6f if r(2) else (r(1<<20)<<12)|(d<<7)|0x17)
for d in range(1,31): w.append(S(4*(d%16)+(64 if d>15 else 0),d,31,2))
w+= [0x00100073]*(512-len(w)); print('\n'.join(f'{x:08x}' for x in w))
