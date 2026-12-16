"""Run with Blender in background mode. Arguments after -- are output folder, width and samples."""
import bpy, os, sys, random, math
from math import sin, cos, pi, sqrt, radians, atan2
from mathutils import Vector, Matrix, Euler
from contextlib import contextmanager
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
folder, width, samples=(args+['.', '960','4'][len(args):])[:3]
width=int(width)
os.makedirs(folder,exist_ok=True)
random.seed(313)
R=random.uniform
pick=random.choice
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='CYCLES'
s.cycles.samples=int(samples)
s.cycles.use_denoising=False
s.cycles.max_bounces=3
s.cycles.diffuse_bounces=2
s.cycles.glossy_bounces=1
s.cycles.sample_clamp_indirect=4
s.cycles.use_adaptive_sampling=True
s.render.resolution_percentage=100
s.render.resolution_x=width
s.render.resolution_y=width*2
s.render.image_settings.file_format='PNG'
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.view_settings.exposure=0.19
s.world=bpy.data.worlds.new('Horizon')
s.world.use_nodes=True
background=s.world.node_tree.nodes.get('Background')
def rgb(col):
    return [((int(col[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
def light(name,ty,pos,c,power,r=.3):
    data=bpy.data.lights.new(name,ty)
    data.energy=power
    data.color=rgb(c)[:3]
    o=bpy.data.objects.new(name,data)
    s.collection.objects.link(o)
    o.location=pos
    if ty=='POINT':data.shadow_soft_size=r
    return o
sun=light('Sun','SUN',(0,0,15),'ffe0ac',6.0)
sun.data.angle=.12
def direct(x,y,z):sun.rotation_euler=Vector((x,y,z)).to_track_quat('Z','Y').to_euler()
direct(-4.8,-7.3,9)
cam=bpy.data.cameras.new("Portrait")
co=bpy.data.objects.new("Portrait",cam)
s.collection.objects.link(co)
s.camera=co
co.rotation_euler=(radians(46),0,radians(21))
co.location=co.rotation_euler.to_matrix()@Vector((0,0,60))
cam.type='ORTHO'
cam.ortho_scale=38.4
# World in metres. A façade looks down local -Y.
frame=Matrix.Identity(4)
@contextmanager
def local(x=0,y=0,z=0,angle=0):
    global frame
    old=frame
    frame=frame@Matrix.Translation(Vector((x,y,z)))@Matrix.Rotation(angle,4,'Z')
    yield
    frame=old
def at(p):return frame@Vector(p)
mats={}
verts=[];faces=[];indices=[]
def mesh(v,f,c):
    if c not in mats:mats[c]=len(mats)
    k=len(verts)
    verts.extend([tuple(at(p)) for p in v])
    for ff in f:
        faces.append(tuple(i+k for i in ff))
        indices.append(mats[c])
def sheet(p,c): mesh(p,[list(range(len(p)))],c)
def strip(rows,c,caps=True):
    n=len(rows[0]); f=[]
    if caps:f=[list(reversed(range(n))),list(range(len(rows)*n-n,len(rows)*n))]
    for j in range(len(rows)-1):
        for i in range(n):
            a=j*n+i;b=j*n+(i+1)%n
            f.append((a,b,b+n,a+n))
    mesh(sum(rows,[]),f,c)
def box(x,y,z,w,d,h,c,b=0):
    b=min(b,w*.24,d*.24,h*.24)
    def ring(q,t):
        u=w*.5-t;v=d*.5-t;k=max(.0001,b-t*.55)
        ln=[(-u,-v),(u,-v),(u,v),(-u,v)] if b==0 else [(-u+k,-v),(u-k,-v),(u,-v+k),(u,v-k),(u-k,v),(-u+k,v),(-u,v-k),(-u,-v+k)]
        return [(x+i,y+j,z+q) for i,j in ln]
    strip([ring(-h*.5,0),ring(h*.5,0)] if b==0 else [ring(-h*.5,b),ring(-h*.5+b,0),ring(h*.5-b,0),ring(h*.5,b)],c)
def spin(x,y,z,profile,c,n=12):
    strip([[(x+r*cos(a*2*pi/n),y+r*sin(a*2*pi/n),z+zz) for a in range(n)] for zz,r in profile],c)
def pole(a,b,r,c,n=8,tip=None):
    u=Vector(a);v=Vector(b);m=(v-u).to_track_quat('Z','Y').to_matrix()
    strip([[base+m@Vector((cos(i*2*pi/n)*radius,sin(i*2*pi/n)*radius,0)) for i in range(n)] for base,radius in [(u,r),(v,tip or r)]],c)
def bead(x,y,z,r,c,n=10):
    spin(x,y,z,[(sin(i*pi/6)*r,max(.001,cos(i*pi/6)*r)) for i in range(-3,4)],c,n)
sand='ddaa75';earth='ad6845';cream='ffe2ae';plaster='f5bd82';white='fff1ce';shade='663d40';dark='35263a';wood='81432e';cedar='ac6036';teal='147172';blue='17424e';indigo='343363';turq='34b1a2';wine='a53243';red='d44739';peach='ff9262';gold='f4ae45';brass='ba6f2d'
leaves=['26785b','4f994f','9dbc50','338459','71b447']
def star(x,y,z,r,c,sides=8):
    sheet([(x+r*(1 if i%2==0 else .47)*cos(i*pi/sides),y,z+r*(1 if i%2==0 else .47)*sin(i*pi/sides)) for i in range(sides*2)],c)
def band(x,y,z,w,h,c,ink=cream):
    box(x,y,z,w,.05,h,c)
    n=max(2,round(w/(h*1.55)))
    for j in range(n):
        a=x-w/2+w*(j+.5)/n
        star(a,y-.029,z,h*.46,ink,4)
        if j:box(a-w/n/2,y-.029,z,.024,.012,h*.38,ink)
def arch(x,y,z,w,h,c,depth=.04):
    # Paired curves rise to a soft point.
    rim=[(x-w*.5,z),(x+w*.5,z)]
    for i in range(21):
        a=pi*i/20
        rim.append((x+w*.5*cos(a), z+h-w*.64+w*(.48*sin(a)+.16*(1-abs(cos(a))))))
    strip([[(u,v,k) for u,k in rim] for v in [y+depth,y]],c)
def doorway(x,z,w,h,c,door=False):
    arch(x,-.065,z,w+.28,h+.20,earth)
    arch(x,-.108,z,w+.19,h+.14,cream)
    arch(x,-.136,z,w+.035,h+.025,shade)
    arch(x,-.16,z,w,h,dark)
    if door:
        arch(x,-.18,z,w*.93,h-.055,c)
        hh=h-w*.59
        for i in range(1,10):
            box(x+w*.93*(i/10-.5),-.19,z+hh*.5,.014,.016,hh,blue if c==teal else shade)
        for i in (-1,1):
            dx=x+w*.234*i
            for yy in (.08,.86):
                box(dx,-.206,z+hh*yy,w*.436,.026,.062,brass)
                for d in (-1,1):bead(dx+w*d*.153,-.223,z+hh*yy,.019,gold,6)
            bead(x+i*.095,-.236,z+hh*.53,.046,gold)
        star(x,-.213,z+hh+.18*w,w*.138,gold)
        box(x,-.22,z+.05,w+.48,.48,.13,sand,.03)
    else:
        for a in range(-2,3):box(x+a*w/6,-.18,z+h*.38,.024,.035,h*.76,wood)
        for a in [.2,.42,.66]:box(x,-.185,z+a*h,w,.036,.03,cedar)
        box(x,-.13,z,w+.25,.34,.11,plaster,.02)
def jug(x,y,z,r,c):
    spin(x,y,z,[(r*a,r*b) for a,b in [(0,.55),(.22,.74),(.82,1),(1.22,.96),(1.65,.49),(1.86,.44),(1.89,.54),(2,.54),(2,.39),(1.72,.36)]],c)
    spin(x,y,z,[(1.76*r,.37*r),(1.8*r,.38*r)],shade)
    spin(x,y,z,[(.88*r,1.01*r),(1.02*r,1.008*r)],cream)
def plant(x,y,z,r):
    jug(x,y,z,r,pick([earth,red,teal,cream]))
    for j in range(11):
        with local(x,y,z+1.9*r,j*2.39):
            h=R(.9,2.95)*r;d=R(.5,1.6)*r
            sheet([(0,0,0),(d*.35,-.32*r,h*.5),(d,0,h),(d*.35,.32*r,h*.5)],pick(leaves))
lanterns=[]
def lamp(x,y,z,r=.14,lit=True):
    spin(x,y,z,[(0,r*.35),(.36*r,r),(1.65*r,.84*r),(2.07*r,.15*r)],brass,6)
    spin(x,y,z,[(.39*r,r*1.03),(1.51*r,r*.94)],'light',6)
    for i in range(6):
        a=i*pi/3
        pole((x+cos(a)*r,y+sin(a)*r,z+.3*r),(x+cos(a)*.87*r,y+sin(a)*.87*r,z+1.63*r),.06*r,wood,5)
    bead(x,y,z+r*2.1,r*.21,gold)
    if lit:lanterns.append(at((x,y,z+r)))
def sconce(x,z):
    box(x,-.36,z+.6,.075,.73,.08,wood)
    pole((x,-.65,z+.6),(x,-.65,z+.3),.012,brass)
    lamp(x,-.65,z,.159)
def carpet(x,y,w,h,c,c2,z=.04):
    box(x,y,z,w,h,.021,c)
    for i in (-1,1):
        box(x+i*(w*.5-.108),y,z+.012,.087,h-.09,.009,c2)
        for j in range(2):
            box(x,y+i*(h*.5-.07-j*.1),z+.012,w-.095,.037,.01,c2)
        for j in range(24):
            box(x+w*(j/24-.48),y+i*(h/2+.035),z,.025,.095,.015,cream)
    for i in (-1,0,1):
        for k,col in enumerate([c2,c,gold]):
            t=.22-k*.076
            sheet([(x+t*w*cos(a*pi/2),y+h*i*.27+t*h*.55*sin(a*pi/2),z+.021+k*.002) for a in range(4)],col)
def parapet(x,y,z,w,wall):
    box(x,y,z,w,.27,.46,wall,.055)
    box(x,y,z+.237,w+.08,.33,.09,cream,.03)
    n=max(2,int(w/.77))
    for i in range(n):
        mid=x-w*.5+w*(i+.5)/n
        for step in range(3):
            box(mid,y,z+.32+step*.088,.49-.138*step,.262,.097,wall,.02)
def house(w,d,h,wall,colour,balcony,roof):
    box(0,d/2,h/2,w,d,h,wall,.095)
    box(0,d/2,.21,w+.11,d+.11,.42,earth,.04)
    box(0,d/2,h-.14,w+.32,d+.31,.16,cream,.04)
    box(0,d/2,h-.29,w+.16,d+.16,.09,earth)
    doorway(.05,0,1.06,2.16,colour,True)
    for k in [-1,1]:
        if w>3.55:doorway(k*w*.316,1.03,.55,.92,wood)
        sconce(k*.96,1.83) if k==1 else plant(-1,-.53,0,.23)
    if h>4.25:
        box(0,-.07,2.71,w+.23,.26,.16,cream,.04)
        for i in range(-1,2):doorway(i*w*.292,3.23,.82,1.36,colour)
        if balcony:
            box(0,-.41,3,w*.75,.97,.18,wood,.04)
            box(0,-.87,3.64,w*.76,.16,.11,wood)
            for j in range(17):
                dx=w*.355*(j/8-1)
                box(dx,-.87,3.36,.066,.09,.63,cedar)
                if j%4==0:bead(dx,-.87,3.74,.082,gold)
            dx=w*.12
            box(dx,-.972,3.14,1.12,.056,1.14,colour)
            for xx in (-.47,.47):box(dx+xx,-1.01,3.134,.046,.026,1.08,gold)
            star(dx,-1.012,3.13,.35,cream)
            star(dx,-1.017,3.13,.2,colour)
        band(0,-.064,h-.55,w,.22,colour)
    for i in range(1,int(w/.36)):
        box(-w/2+i*.36,-.12,h-.25,.12,.46,.14,wood,.02)
    for i in range(27):
        px=R(-w*.46,w*.46);zz=R(.56,h-.46)
        box(px,-.01,zz,R(.09,.32),.026,.073,pick([wall,wall,plaster,sand]),.01)
    if roof:
        parapet(0,.16,h+.19,w,wall)
        for a in (-1,1):
            with local(a*(w/2-.15),d/2,h,pi/2):parapet(0,0,.18,d,wall)
    else:
        box(0,d/2,h+.09,w,d,.22,sand,.03)
        for j in range(3):jug(R(-w*.32,w*.32),R(.45,d*.73),h+.2,R(.2,.38),pick([earth,teal,wood]))

def palm(x,y,h,a):
    with local(x,y,0,a):
        k=int(h/.245)
        for i in range(k):
            f=i/k
            spin(f*f*.53,0,f*h,[(0,.157),(.18,.218),(h/k+.016,.145)],pick(['976043','99553d','b47746']),9)
        for j in range(13):
            with local(.53,0,h,j*2.4):
                d=R(1.42,2.2);rise=R(.6,1.42);sag=R(.2,1.08)
                if j<4:rise+=.7;d*=.66;sag*=.29
                def stem(t):return (d*t,.15*t*t,4*t*(1-t)*rise*.63+(rise*.5-sag)*t)
                c=pick(leaves)
                for m in range(9):
                    u=(m+.54)/10;v=(m+1.56)/10
                    p=stem(u);q=stem(v)
                    pole(p,q,.021,c,4)
                    w=.31*sin(u*pi)**.56
                    for t in [-1,1]:
                        xx,yy,zz=p
                        sheet([p,q,(xx+.26+w*.5,yy+w*t,zz-w*.78),(xx+.18,yy+w*.9*t,zz-w*.81)],pick([c,c,c,'418760']))
        for i in (-1,1):
            bead(.52,i*.21,h-.12,.185,brass)
def canopy(w,d,z,c,pattern):
    for k in [-1,1]:
        pole((w*k*.475,-d,.01),(w*k*.475,-d,z+.09),.054,wood)
        pole((w*k*.475,0,z+.58),(w*k*.475,-d,z),.054,wood)
    pole((-w*.54,-d,z),(w*.54,-d,z),.062,wood)
    for i in range(11):
        l=w*(i/11-.5);r=l+w/11
        cc=pick([cream,white]) if pattern and i%2 else c
        if not pattern and i in [1,9]:cc=gold
        for j in range(7):
            def f(x,u):return (x,-d*u,z+.585*(1-u)-.13*sin(u*pi)+.049*cos(x*22))
            sheet([f(l,j/7),f(r,j/7),f(r,(j+1)/7),f(l,(j+1)/7)],cc)
        sheet([(l,-d-.07,z+.008),(r,-d-.07,z+.008),(r,-d-.081,z-.169),((l+r)*.5,-d-.08,z-.27),(l,-d-.081,z-.169)],cc)
        bead((l+r)/2,-d-.082,z-.289,.029,gold)
def market(colour):
    canopy(3.53,1.64,2.13,colour,True)
    box(0,-1.26,.408,2.95,.89,.795,wood,.037)
    box(0,-1.29,.806,3.17,.95,.09,cedar,.027)
    band(0,-1.74,.54,2.91,.37,colour)
    for j in [-1,0,1]:
        dx=j*.962
        box(dx,-1.287,.926,.896,.768,.15,brass,.03)
        hue=[red,gold,leaves[1]][j+1]
        for l in range(4):
            for k in range(4):
                bead(dx+(l-1.5)*.183,-1.29+(k-1.5)*.16,1.045+R(-.018,.038),.108,hue,7)
        for l in range(8):
            bead(dx+R(-.26,.26),R(-1.47,-1.1),1.196,.102,hue,8)
    for j in [-1,1]:jug(j*1.72,-1.83,.008,.244,earth)
    lamp(1.44,-1.6,1.57,.165)
def dome(x,y,z,r,c):
    spin(x,y,z,[(0,r*1.15),(.4,r*1.12),(.44,r*1.16),(.52,r*.95)],cream,24)
    spin(x,y,z+.5,[(r*sin(i*pi/20),r*cos(i*pi/20)) for i in range(11)],c,32)
    pole((x,y,z+r+.38),(x,y,z+r+1.02),.04,brass)
    bead(x,y,z+r+.72,.13,gold)
def gate():
    box(0,1,2.8,6.2,2,5.6,plaster,.12)
    box(0,1,5.58,6.29,2.22,.18,cream,.036)
    band(0,-.083,5.18,6.13,.38,teal,gold)
    parapet(0,.03,5.845,6.2,plaster)
    arch(0,-.16,.0,4.82,4.8,earth)
    arch(0,-.208,.0,4.66,4.72,cream)
    arch(0,-.25,.0,4.265,4.5,teal)
    arch(0,-.28,.0,3.98,4.34,cream)
    arch(0,-.32,.0,3.63,4.184,dark)
    arch(0,-.34,.0,3.39,4.005,blue)
    for a in [-1,1]:
        for j in range(7):
            x=(j+.5)*.234*a;h=3.99-1.72*(abs(x)/1.69)**1.82
            box(x,-.355,h/2,.222,.053,h,pick([teal,teal,'195658']))
        for z in [.3,1.45,2.14]:
            box(.84*a,-.418,z,1.56,.066,.102,wood,.018)
            for i in range(5):bead(a*(.22+.299*i),-.46,z,.039,gold,6)
        bead(.244*a,-.467,1.25,.124,gold)
        for j in range(8):
            star(a*2.6,-.034,.42+j*.574,.152,cream,4)
        sconce(2.5*a,2.22)
        with local(4.22*a,-.38,0):
            box(0,1.41,3.42,2.54,2.82,6.84,earth,.09)
            box(0,1.41,3.94,2.47,2.91,5.79,plaster,.09)
            box(0,1.41,6.8,2.91,3.17,.27,cream,.055)
            band(0,-.09,6.18,2.41,.33,teal)
            parapet(0,.12,7.08,2.76,plaster)
            for dx in [-.52,.52]:doorway(dx,4.31,.61,1.36,blue)
            box(0,-.074,2.19,1.16,.071,3.59,teal)
            for zz in [1.44,2.86]:
                star(0,-.117,zz,.5,gold)
                star(0,-.124,zz,.32,teal)
            plant(.78,-.69,0,.389)
    box(0,-.46,1.95,.073,.04,3.9,brass)
    star(0,-.52,3.02,.59,gold)
    star(0,-.53,3.02,.434,blue)
    star(0,-.54,3.02,.241,cream)
    for i in range(3):box(0,-.5-i*.25,.095-i*.031,4.66+i*.36,.54,.1,plaster,.02)
    carpet(0,-1.8,2.42,2.39,wine,gold,.152)
def well():
    spin(0,0,0,[(0,1.12),(.12,1.12),(.19,1.01),(.25,.98)],earth,16)
    spin(0,0,.12,[(0,1.05),(.08,1.06),(.13,.88),(.51,.86),(.53,.62),(.23,.61)],sand,16)
    for i in range(16):
        with local(angle=i*pi/8):
            box(0,.784,.72,.302,.367,.206,cream if i%2 else plaster,.025)
            box(0,.87,.414,.316,.048,.157,teal)
    spin(0,0,.444,[(0,.62),(.03,.62)],turq,20)
    for a in [-1,1]:
        box(a*.83,0,1.55,.148,.195,1.87,wood,.04)
        box(a*.83,0,2.388,.284,.249,.122,gold,.02)
    box(0,0,2.51,2.16,.29,.17,cedar,.04)
    jug(-.86,-.72,.01,.214,teal)
    jug(-1.08,-.38,.01,.165,earth)
    lamp(.81,-.129,.862,.143)
# Ground and the worn path
box(0,0,-.152,65,68,.288,'e6b27c')
for i in range(-18,19):
    for j in range(-24,24):
        x=i*.601+(j%2)*.305; y=j*.467
        if abs(x)<2.32+.38*sin(y*1.23) and R(0,1)>.22+abs(x)*.15:
            with local(x,y,0,R(-.047,.047)):
                box(0,0,R(-.035,-.019),R(.508,.594),R(.34,.456),.064,pick(['eac094','f1ce9a','daa97e','efbf86','e1af7a']),.034)
        if abs(x)>3.06 and R(0,1)<.58:
            box(x,y,-.021,.59,.45,.08,pick(['bc8766','cf9c77','e2aa7b']),.017)
for i in range(940):
    x=R(-5,5);y=R(-11,10)
    if abs(x)<2.65 and random.random()<.69:continue
    r=R(.023,.127)
    with local(x,y,0,R(0,pi)):
        box(0,0,.018,r,r*R(.5,1.14),.03,pick(['c18a63','f3cb90','d89669','c89569']),.01)
# Distant town and rooftops
for j in range(-3,5):
    for i in [-3,-2,2,3]:
        with local(i*5,j*5,0):
            h=R(3.76,7.7);house(4.98,4.97,h,pick([sand,earth,plaster]),pick([teal,red]),False,False)
            if random.random()>.6:dome(0,2,h,1.74,pick([teal,plaster,cream]))
for i in range(-2,3):
    with local(i*4.71,12.3,0):
        h=R(4.2,6.9)
        house(4.67,4.43,h,sand,wood,False,True)
        if i%2:dome(0,2,h,1.75,teal)
with local(0,8.31,0):gate()
for j,(y,h,c,clr) in enumerate([(-9.5,4.94,earth,wine),(-4.73,5.76,plaster,red),(.04,3.33,cream,teal),(4.81,5.63,sand,teal)]):
    with local(-4.4,y,0,pi/2):
        house(4.74,4.9,h,c,clr,j%2,True)
        if j==1:market(wine)
        if j==3:canopy(3.26,1.23,2.49,teal,False)
        if j==2:dome(0,2.32,h,1.69,turq)
for j,(y,h,c,clr) in enumerate([(-9.86,3.35,sand,wood),(-4.99,3.29,cream,teal),(-.12,3.51,sand,wine),(4.75,4.99,plaster,teal)]):
    with local(5.28,y,0,-pi/2):
        house(4.82,3.9,h,c,clr,False,False)
        if j==2:market(teal)
        if j==1:canopy(3.3,1.23,2.32,wine,False)
        if j==3:canopy(2.33,1.17,2.12,red,True)
with local(-2,1.12,0):well()
carpet(-2.45,-5,1.74,3.29,teal,gold,.053)
carpet(3.34,-4.61,2.15,3.06,wine,cream,.052)
for x,y,h,a in [(-3.72,2.89,4.7,-1.1),(-3.68,-2.29,4.41,1.38),(4.58,2.49,4.29,.73),(4.35,-7.59,4.62,.37),(-3.29,-7.82,4.84,2),(3.67,6.67,5,.81),(-5.89,8.43,7.89,2.2),(-2.83,-11.5,5.95,2.52)]:
    palm(x,y,h,a)
    for i in range(6):
        with local(x,y,0,2.39*i):
            plant(.43,0,0,R(.14,.24))
for y in [-1.9,3.72,5.61,-7.68,-9.18]:
    for j in range(4):
        x=(3.12 if j<2 else -3.33)+R(-.16,.29)
        jug(x,y+j%2*.53,0,R(.155,.314),pick([earth,teal,cream,wine]))
# Forecourt ends at a shallow set of steps.
for i in range(4):box(0,-8.68-i*.37,.07+i*.12,8,.47,.19,sand,.04)
with local(0,-12.21):
    box(0,1.4,.62,10,3.68,1.33,earth,.1)
    parapet(0,-.12,1.45,9.99,plaster)
    carpet(-.66,1.48,2.58,3.08,indigo,cream,1.32)
for y in [-12,-17,-22]:
    for x in [-4,1,6]:
        with local(x,y-5):
            house(4.9,4.9,3.19,sand,teal,False,False)

# A chipped radial band around the well, brass insets in the paving.
with local(-2,1.12,0):
    for i in range(48):
        a=i*pi/24
        with local(angle=a):
            for rr,ww,cc in [(1.21,.072,cream),(1.36,.194,teal if i%2 else sand),(1.50,.067,cream)]:
                box(rr,0,.052,ww,rr*.12,.028,cc,.006)
for yy in [-5.3,-1.9,3.82]:
    with local(.31,yy,.061):
        for rr,c in [(.63,'c88d60'),(.56,cream),(.433,'c88d60'),(.33,sand)]:
            sheet([(rr*(1 if i%2==0 else .62)*cos(i*pi/8),rr*(1 if i%2==0 else .62)*sin(i*pi/8),-.008*rr) for i in range(16)],c)
# Roof courtyards visible at the extreme ends of the travelling camera.
for x,y,z in [(-3.81,-14.41,3.4),(.78,-14.61,3.4),(6.31,-14.02,3.4),(-4.91,14,5.23),(9.81,-3.61,4.32)]:
    with local(x,y,z):
        carpet(0,.2,2.12,2.9,pick([wine,teal]),gold,.033)
        parapet(0,1.86,.19,4.63,plaster)
        plant(.82,1.39,0,.36)
        lamp(-1.03,1.21,0)
        for j in range(4):jug(-1.68,.8*j-1.4,0,R(.21,.36),pick([teal,earth,wood]))
for x,y,h,w in [(-4.51,-3.36,6.12,1.14),(-4.62,5.26,6.03,1.76),(-4.62,1.73,3.69,.84),(5.39,-3.26,3.51,1.97),(5.55,4.21,5.23,1.24),(5.31,-1.31,3.76,1.32),(-3.68,-12.39,1.61,1.2)]:
    with local(x,y,h,pi/2 if x<0 else -pi/2):
        for j in range(31):
            u=R(-w/2,w/2);v=R(-.65,.3);q=R(-.13,.37)
            bead(u,v,q,R(.116,.28),pick(leaves),6)
            if j%3==0:
                for k in range(random.randint(3,9)):bead(u+.057*sin(k),-.51,-.107*k,R(.065,.146),pick(leaves),6)
            if j%2==0:bead(u,v-.112,q+.16,.081,pick([red,wine,peach]),6)
# A short line of dyed flags at the edge of each market.
for x,y,h,a in [(-4.3,-3.77,3.33,pi*.41),(4.8,1.98,3.36,-pi*.38),(-4.42,6.46,3.6,pi*.58)]:
    with local(x,y,h,a):
        def line(t):return (-2+4*t,-.48-1.82*t,-.528*sin(pi*t)-.53*t)
        for j in range(14):
            p=line(j/14);q=line((j+1)/14)
            pole(p,q,.012,wood,4)
            if j%2:
                mid=Vector(line((j+.5)/14))-Vector((.04,.156,R(.31,.46)))
                sheet([p,q,mid],pick([red,teal,cream,gold]))
        p=line(1)
        pole(p,(p[0],p[1],-h),.043,wood)
        bead(*p,.078,brass)

data=bpy.data.meshes.new('Madinah')
data.from_pydata(verts,[],faces)
scene=bpy.data.objects.new('Courtyard',data)
s.collection.objects.link(scene)
for c in mats:
    mat=bpy.data.materials.new(c)
    mat.use_nodes=True
    shader=mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=rgb(c if c!='light' else 'ffbc4d')
    shader.inputs['Roughness'].default_value=.85
    if c=='light':
        glow=shader
        glow.inputs['Emission Color'].default_value=rgb('ffb63d')
        glow.inputs['Emission Strength'].default_value=.45
    data.materials.append(mat)
data.polygons.foreach_set('material_index',indices)
data.update()
def export_street_geometry():
    """Bake the camera coordinates and the actual 3D silhouettes together.
    Pass geometry as the fourth argument to rebuild without the two colour renders."""
    import gzip, struct
    import numpy as np
    data.calc_loop_triangles()
    pos=np.empty(len(data.vertices)*3,dtype=np.float32)
    tri=np.empty(len(data.loop_triangles)*3,dtype=np.int32)
    data.vertices.foreach_get("co",pos)
    data.loop_triangles.foreach_get("vertices",tri)
    pos=pos.reshape((-1,3))
    tri=tri.reshape((-1,3))
    xyz=pos[tri]
    # Only structures capable of overlapping the playable corridor need depth.
    # Exclude paving so feet and contact shadows share one continuous ground plane.
    projected_floor=pos[:,:2]-pos[:,2:3]*np.array([[sin(radians(21)),-cos(radians(21))]])/math.tan(radians(44))
    screen=projected_floor[tri]
    lo,hi=screen.min(axis=1),screen.max(axis=1)
    keep=(hi[:,0]>-4.6)&(lo[:,0]<3.75)&(hi[:,1]>-10.1)&(lo[:,1]<10.7)&(xyz[:,:,2].max(axis=1)>.19)
    active,idx=np.unique(tri[keep].reshape(-1),return_inverse=True)
    v=pos[active]
    # Blender X,Y,Z -> Godot X,Z,-Y. The shader intentionally renders both sides.
    view=v @ np.array(co.rotation_euler.to_matrix())
    uv=view[:,:2]/np.array([[cam.ortho_scale*.5,-cam.ortho_scale]])+.5
    vertices=v[:,[0,2,1]]*[1.0,1.0,-1.0]
    with open(os.path.join(folder,'courtyard.gz'),'wb') as target:
        with gzip.GzipFile(filename="",fileobj=target,mode='wb',mtime=0) as out:
            out.write(struct.pack('<II',len(v),len(idx)))
            for a in (vertices.astype('<f4'),uv.astype('<f4'),idx.astype('<i4')):
                out.write(a.tobytes(order='C'))
    print('Projected street',len(v),'vertices',len(idx)//3,'triangles')
export_street_geometry()

background.inputs['Color'].default_value=rgb('aebffa')
background.inputs['Strength'].default_value=1.05
def render(title):
    s.render.filepath=os.path.join(os.path.abspath(folder),title+'.png')
    bpy.ops.render.render(write_still=True)
if 'geometry' not in args[3:]:
    render('sun')
    sun.data.color=rgb('648eff')[:3]
    sun.data.energy=1.75
    sun.data.angle=.18
    direct(-6,4,9)
    s.view_settings.exposure=-.18
    background.inputs['Color'].default_value=rgb('6669d7')
    background.inputs['Strength'].default_value=.69
    glow.inputs['Emission Strength'].default_value=6
    for i,p in enumerate(lanterns):
        if abs(p.x)<6 and abs(p.y)<11:
            light('Amber','POINT',p+Vector((0,0,-.32)),'ffae56',83,.32)
    for x,y,z,w in [(-1.89,1.1,1.81,24),(3,-4.2,1.6,43),(0,6.58,2.4,61),(-2.9,-4.43,1.7,45),(2.67,.16,1.6,41),(-2,-9,2.9,49)]:
        light('Lantern','POINT',(x,y,z),'ff9645',w,.44)
    render('moon')
    
