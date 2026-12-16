"""Render the waystation from the in-game orthographic camera.
blender -b -P tools/desert.py -- art 2048 18
Append 'geometry' to only update the depth, surface and collision data.
"""
import gzip, json, struct
import numpy as np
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
s.cycles.adaptive_threshold=0.042
s.cycles.diffuse_bounces=2
s.cycles.glossy_bounces=1
s.cycles.sample_clamp_indirect=4
s.cycles.use_adaptive_sampling=True
s.render.resolution_percentage=100
s.render.resolution_x=width
s.render.resolution_y=width*2
s.render.image_settings.file_format='PNG'
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - High Contrast'
s.view_settings.exposure=0.24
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
sun=light('Sun','SUN',(0,0,15),'ffd29a',7.35)
sun.data.angle=.032
def direct(x,y,z):sun.rotation_euler=Vector((x,y,z)).to_track_quat('Z','Y').to_euler()
direct(-10.0,-4.0,7.6)
cam=bpy.data.cameras.new("Portrait")
co=bpy.data.objects.new("Portrait",cam)
s.collection.objects.link(co)
s.camera=co
co.rotation_euler=(radians(54.73561),0,radians(45))
co.location=co.rotation_euler.to_matrix()@Vector((0,0,60))
cam.type='ORTHO'
cam.ortho_scale=52.8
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
leaves=['0d6056','147465','6da342','158965','6e9d48']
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

# The same local transforms drive the collision shapes exported for Godot.
bodies=[]
def block(label,x,y,w,d):
    centre=at((x,y,0))
    a=math.atan2(frame[1][0],frame[0][0])
    bodies.append([label]+[round(v,4) for v in (centre.x,centre.y,w*.5,d*.5,a)])
def circle(label,x,y,r):block(label,x,y,r*2,0)

def hill(x,y,cx,cy,w,d,a):
    u=(x-cx)*cos(a)+(y-cy)*sin(a)
    v=(y-cy)*cos(a)-(x-cx)*sin(a)
    return np.exp(-((u/w)**2+(v/d)**2))
def terrain(x,y):
    # Long migrating crests, smaller drifts against masonry, a sheltered hollow.
    edge=np.clip((np.hypot(x*.94,y*.73)-4.25)*.15,0,1)
    wave=.88*np.sin(x*.32+y*.45+.48*np.sin(y*.47))+.43*np.sin(y*.66-x*.12)
    z=edge*(.26+.29*wave)+.039*np.sin(x*1.25+y*.69)+.042*np.sin(y*.97-x*.49)
    for j in (-3,-2,-1,0,1,2,3):
        off=(y+.38*x+1.59*np.sin(x*.45+j*.78)+.86*np.cos(y*.32)-j*9.85)
        z+=edge**2*1.48*np.exp(-(off/np.where(off<0,5.4,1.46))**2)
    z+=.72*hill(x,y,-4.25,-2.75,3.1,1.35,-.61)
    z+=.90*hill(x,y,9.7,-5.41,2.38,1.34,-.4)
    z+=.54*hill(x,y,5.94,-5.19,1.25,1.12,.58)
    z+=.54*hill(x,y,5.75,1.5,2.48,1.07,.53)
    z+=.61*hill(x,y,-8.17,2.05,1.39,2.95,.48)
    yard=np.maximum(np.abs(x+4.65)-2.88,np.abs(y-3.30)-3.24)
    return z*np.clip(yard/1.65,0,1)

def ground(x,y):return float(terrain(np.asarray(x),np.asarray(y)))

def wall_piece(label,x,y,w,d,top):
    # Sand can come right up to the broken crown. An ankle-high stone is
    # a step, so omit it from the solid wall instead of blocking open sand.
    p=at((x,y,top))
    if p.z-ground(p.x,p.y)>.175:
        block(label,x,y,w,d)

def adobe(x,y,w,d,h,c):
    # A slight batter on the outside walls catches the morning light.
    b=.11
    def level(z,t):
        u=w*.5+t;v=d*.5+t
        return [(x+i,y+j,z) for i,j in [(-u+b,-v),(u-b,-v),(u,-v+b),(u,v-b),(u-b,v),(-u+b,v),(-u,v-b),(-u,-v+b)]]
    strip([level(-.52,.13),level(.32,.097),level(h-.085,0),level(h,-.075)],c)

def teeth(w,z,count):
    box(0,0,z,w,.27,.29,'bb724d',.05)
    box(0,0,z+.15,w+.06,.297,.075,'ffe4ac',.014)
    for i in range(count):
        x=((i+.5)/count-.5)*w
        w0=w/count*.37
        tri=[(x-w0,z+.17),(x+w0,z+.17),(x+.058,z+.54),(x-.058,z+.54)]
        strip([[(u,y,v) for u,v in tri] for y in [.117,-.117]],'e3a06a')
        sheet([(x-w0*.68,-.119,z+.17),(x+w0*.68,-.119,z+.17),(x,-.119,z+.458)],'ffe0aa')

def vent(x,y,z,r):
    for i,c in enumerate(['ffe2ad','633439','301f2a']):
        h=r*(1.23-.17*i)
        sheet([(x-h*.72,y-i*.012,z-h*.36),(x+h*.72,y-i*.012,z-h*.36),(x,y-i*.012,z+h*.78)],c)

def window(x,y,z,w,h):
    box(x,y,z,w+.16,.15,h+.18,'f6c48d',.06)
    box(x,y-.096,z,w,.05,h,'light',.021)
    for i in [-1,1]:
        box(x+i*w*.50,y-.167,z,.085,.116,h+.06,wood,.014)
        box(x,y-.181,z+i*h*.49,w+.14,.125,.087,'904334',.016)
    for j in range(-3,4):
        u=j*h/6.
        for side in [-1,1]:
            a=Vector((x-w*.42+max(0.,-u*w/h),y-.15,z+side*(max(u,0.)-.43*h)))
            b=Vector((x+w*.42-max(0.,u*w/h),y-.15,z+side*(min(u,0.)+.43*h)))
            pole(a,b,.017,'dfa16c',5)
    box(x,y-.183,z-h*.56,w+.27,.437,.10,'6a3832',.02)

def textile():
    # Goat-hair weave, alternating narrow bands and a trailing knotted hem.
    lo=-2.36; hi=1.62
    def pt(u,t):
        return (u,-.13-1.28*t,3.02-.49*t-.29*sin(pi*t)+.076*cos(u*1.61)*t+.019*cos(u*27.)*t)
    cloth=['651f31','b2392b','c0472b','bf372a','b3382e','ad352d','f0a94c','ffdc91','4c2a38','ffd38d','be3f2f','852535']
    for j in range(48):
        l=lo+(hi-lo)*j/48;r=lo+(hi-lo)*(j+1)/48
        color=cloth[(j+8)%len(cloth)]
        for k in range(8):
            t=k/8
            sheet([pt(l,t),pt(r,t),pt(r,t+.125),pt(l,t+.125)],color)
        p=Vector(pt(l,1));q=Vector(pt(r,1))
        drop=Vector((.045,-.066,-.14-.079*abs(sin((j+.5)*pi/12))))
        sheet([p,q,q+drop,p+drop],color)
        if j%3==0:
            v=p+drop
            pole(v,v+Vector((.035,-.015,-.118)),.019,'ecb76f',5,.032)
    a,b=pt(lo,1),pt(hi,1)
    pole((a[0]-.17,a[1],a[2]),(b[0]+.17,b[1],b[2]),.055,wood)
    for x in [lo+.06, hi-.06]:
        u,v,z=pt(x,1)
        pole((x,v,0),(x,v,z+.18),.058,'753d2d',9,.047)
        pole((x,v,z-.056),(x,v,z+.052),.071,'daa459',9)
        circle('canopy',x,v,.075)

def house():
    block('house',0,2.05,5.76,4.28)
    adobe(0,2.05,5.56,4.1,3.47,'f3b879')
    box(0,2.05,.09,5.96,4.48,.37,'a9573d',.075)
    box(0,2.05,3.25,5.79,4.32,.132,'f9c987',.031)
    box(0,2.05,3.393,5.74,4.29,.128,'e5a067',.023)
    for y in [.052,4.05]:
        with local(0,y):teeth(5.64,3.57,9)
    for x in [-2.68,2.68]:
        with local(x,2.05,0,pi/2):teeth(3.88,3.57,6)
    for i in range(12):
        x=-2.55+i*.458
        box(x,-.154,3.12,.142,.44,.12,wood,.018)
    with local(2.82,2.05,0,pi/2):
        for i in range(8):box(-1.76+.49*i,-.09,3.12,.124,.35,.11,wood,.018)
        window(-.78,-.09,1.73,.68,1.03)
        window(.68,-.09,1.73,.68,1.03)
        for i in range(5):vent(-1.52+i*.755,-.094,2.665,.18)
        for i in range(49):
            box(R(-1.88,1.88),-.072,R(.42,1.06),R(.11,.46),.075,.105,pick(['d98353','de8c5b','bd7146']),.018)
    # Raised windcatcher, timber lintels and openings on all four sides.
    with local(.99,2.46,3.46):
        box(0,0,.88,1.68,1.61,1.83,'e5a566',.048)
        for j in range(4):
            with local(angle=j*pi/2):
                box(0,-.837,1.12,1.27,.088,1.04,'6e3930',.025)
                box(0,-.893,1.12,1.15,.038,.94,'422831',.017)
                for x in [-.33,0,.33]:box(x,-.906,1.1,.099,.19,1.163,'f5bd73',.02)
                for x in [-.61,-.31,.31,.61]:box(x,-.943,1.692,.089,.44,.09,wood)
                for i in [-1,0,1]:vent(.39*i,-.852,.32,.139)
        for z,w,h,c in [(1.82,1.97,.16,'ffc981'),(2,1.81,.21,'d68b4c'),(2.15,1.87,.08,'ffdc91')]:
            box(0,0,z,w,w,h,c,.031)
        for i in [-1,1]:
            for j in [-1,1]:box(.784*i,.784*j,2.244,.246,.246,.29,'eeaa64',.044)
    # A folded textile hanging over the parapet.
    for side in [-1,1]:
        x=-1.45+side*.66
        box(x,1.58,3.642,.072,2.14,.081,wood)
    carpet(-1.45,1.62,1.38,2.3,'843345','e1b15f',3.683)
    for i in range(3):jug(-2.17+.52*i,3.17,3.47,R(.164,.237),pick(['b55234','dda766','864539']))
    with local(-.47,-.06):
        arch(0,-.117,.08,1.97,2.78,'a45531')
        arch(0,-.156,.08,1.81,2.66,'ffda93')
        arch(0,-.204,.08,1.60,2.51,'613238')
        arch(0,-.259,.08,1.38,2.36,'116264')
        for i in range(-4,5):
            h=1.94-.26*abs(i/4)**2
            box(i*.149,-.317,h*.5+.13,.136,.026,h,pick(['1a7475','267a78','187075']))
        for side in [-1,1]:
            for j in range(3):box(.347*side,-.339,.44+.566*j,.63,.04,.064,'503035')
            bead(.114*side,-.374,1.04,.063,brass)
        star(0,-.348,2.08,.187,gold)
        star(0,-.354,2.08,.116,blue)
        for j in range(2):box(0,-.366-.136*j,.101-.052*j,2.13+.26*j,.56+.35*j,.14,'f9c282',.023)
    window(1.99,-.11,1.85,.75,1.06)
    for i in [-1,0,1]:vent(1.954+.342*i,-.094,2.71,.137)
    textile()
    carpet(-.47,-1.57,1.36,2.15,'9f3031','ffd282',.042)
    for x,z in [(-1.87,1.43),(.93,1.41)]:sconce(x,z)
    for x,y,r,c in [(-2.17,-.78,.298,'a84733'),(-1.82,-1.09,.159,teal),(1.82,-.66,.34,'a8512d'),(2.31,-.82,.215,'df9555'),(2.03,-1.21,.229,'943939')]:
        jug(x,y,.0,r,c)
        circle('jar',x,y,r*.95)
    lamp(1.28,-1.13,0,.164)
    circle('lantern',1.28,-1.13,.145)
    plant(-2.92,-.34,0,.28)
    circle('pot',-2.92,-.34,.26)

with local(-4.65,2.52):house()


limestone=['d99857','e8aa6b','dd9757','f2bc79','d6874e','edb16c']
inlay=['1b6c74','23606d','227879','628e85','e5af60']

def archway():
    # Split sandstone voussoirs around open air. Only the piers are solid.
    for side in [-1,1]:
        x=side*1.457
        block('arch pier',x,0,.946,1.018)
        for j in range(7):
            box(x+R(-.058,.058),0,-.43+j*.362,.78+R(-.08,.04),.868+R(-.11,.09),.349,pick(limestone),.048)
        for z,w,h,c in [(1.629,.86,.149,'bf7446'),(1.794,.916,.175,'ebac68'),(1.938,.99,.133,'ffc77d')]:
            box(x,0,z,w,w*1.10,h,c,.029)
        for j in range(3):
            box(x,-.458,.74+j*.296,.262,.039,.258,pick(inlay),.019)
            star(x,-.484,.74+j*.296,.103,'e8b562',4)
        box(x,0,.444,.98,1.037,.275,'d0935c',.044)
    for j in range(15):
        a=(j+.016)*pi/15;b=(j+.98)*pi/15
        w=1.728+R(-.137,.068)
        def v(t,r,d):return (r*cos(t),d,1.97+r*.817*sin(t)+.29*(1-abs(cos(t))))
        def wedge(low,high,c,front,back):
            strip([[v(a,low,d),v(b,low,d),v(b,high,d),v(a,high,d)] for d in [back,front]],c)
        wedge(1.079,w,pick(limestone),-.437+R(-.022,.02),.443)
        if j not in (2,3,8,13):wedge(1.131,1.247,pick(inlay),-.464,-.391)
        if j not in (2,3,4,9,10,11,12):
            wedge(w-.03,w+.125,pick(limestone),-.468,.459)
    box(0,-.489,3.453,.338,.161,.47,'bb6b39',.038)
    star(0,-.586,3.435,.181,'f2cb78')
    star(0,-.593,3.435,.12,'276970')
    for i in range(3):
        x=2.32+.854*i
        wall_piece('east wall',x,0,.85,.776,-.17+(5-i)*.351+.1645)
        for j in range(6-i):
            with local(x,0,-.17+.351*j,R(-.07,.07)):
                box(0,0,0,.82,.747,.329,pick(limestone),.042)
    lamp(-1.479,-.706,.605,.184)
with local(7.74,-5.09,0,.125):archway()

def ruin(x,y,angle,rows):
    with local(x,y,0,angle):
        for i,n in enumerate(rows):
            dx=(i-(len(rows)-1)*.5)*.814
            wall_piece('ruin',dx,0,.80,.806,-.27+(n-1)*.347+.1685)
            for j in range(n):
                with local(dx+R(-.041,.041),R(-.073,.073),-.27+j*.347,R(-.055,.055)):
                    box(0,0,0,.777,.754,.337,pick(limestone),R(.032,.086))
            if n>4:
                box(dx,-.4,-.27+(n-1)*.347,.742,.048,.223,'b46643',.017)
                for k in range(4):
                    if R(0,1)>.25:box(dx+(k-1.5)*.174,-.436,-.27+(n-1)*.347,.165,.024,.177,pick(inlay))
ruin(-3.89,-2.57,-.53,[4,5,7,6,4])
ruin(-6.29,-.98,1.29,[5,4,3])
ruin(5.88,1.81,.44,[4,5,4])
ruin(-.65,9.76,.23,[5,6,5,4])
ruin(1.16,-10.07,-.3,[5,4,4,3])
def broken_column(x,y,tall):
    z=ground(x,y)
    circle('column',x,y,.502)
    box(x,y,z+.026,1.04,1.04,.227,'b57449',.054)
    spin(x,y,z+.134,[(0,.532),(.16,.47),(.24,.396),(.32,.354)],'eda65d',8)
    for j in range(tall):
        spin(x,y,z+.43+j*.426,[(0,.35),(.039,.364),(.392,.354),(.418,.329)],pick(limestone),9)
    if tall>=3:
        spin(x,y,z+.422+tall*.426,[(0,.37),(.11,.425),(.184,.423),(.27,.484)],'edb875',8)
        for i in range(8):
            with local(x,y,z+.422+tall*.426,i*pi/4):star(0,-.411,.14,.074,teal,4)
broken_column(-2.1,-3.48,2)
broken_column(5.45,.619,3)
broken_column(2.9,-8.99,1)
broken_column(-.36,8.22,3)
broken_column(3.8,-9.77,2)
palm(-8.06,1.86,5.23,1.57)
circle('date palm',-8.06,1.86,.237)

def wash(x,y,z,r,h,c,n=7):
    # Irregular wind-worn shards.
    base=[(cos(2*pi*i/n)*R(.72,1.1),sin(2*pi*i/n)*R(.68,1.14)) for i in range(n)]
    strip([[(x+r*(a*t+u*.227),y+r*.68*b*t,z+(u+R(-.11,.11))*h) for a,b in base] for u,t in [(-.64,.74),(.25,1),(.78,.64)]],c)
def shrub(x,y,z,r,c):
    for i in range(14):
        with local(x,y,z,i*2.39):
            d=R(.24,1.31)*r; w=r*R(.09,.22); h=R(.39,1.16)*r
            tip=(d,0,h*.731)
            for a in (-1,1):
                sheet([(0,0,-r*.086),(.52*d,w*a,h*.66),tip,(.58*d,0,h*.53)],pick(c))

# Plants and chips gather against lee sides, preserving open negative space.
garden=[(-8.07,1.97,1.34),(-7.28,1.76,.64),(-1.54,2.53,.97),(-1.44,4.36,.87),(-2.02,-3.09,.97),(-5.11,-1.52,1.09),(6.25,-5.47,.87),(9.12,-5.17,.94),(5.42,1.39,1.24),(1.87,-9.28,1.18),(-.51,8.15,.99),(-8.46,4.06,.97),(-8.22,-4.5,1.17),(7.78,6.76,.91),(2.13,-10.96,.94),(-2.1,12.71,.87)]
for x,y,size in garden:
    for i in range(24):
        a=R(-pi,pi); dist=size*R(.176,1.35)
        u=x+dist*cos(a);v=y+dist*sin(a)
        z=ground(u,v)
        if i<=8:
            r=R(.13,.434)*size
            shrub(u,v,z,r,pick([['507459','487d71','8da467','afd26d'],['9f6938','c88a3b','efbf57','e8a940'],['385848','758647','799753','c7b347']]))
            if i%3==0:
                petal=pick(['ed7747','b53040','efae20','fff3c2'])
                for j in range(6):
                    bead(u+R(-.22,.22),v+R(-.135,.135),z+r*R(.51,.91),R(.031,.064),petal,5)
        else:
            r=R(.055,.247)*size
            wash(u,v,z,r,r*R(.41,1.07),pick(limestone+['b9633d','a5412a','f6c383']))
    for i in range(37):
        a=R(0,2*pi);d=R(.39,2.076)*size
        u=x+d*cos(a);v=y+d*sin(a)
        r=R(.021,.127)
        wash(u,v,ground(u,v),r,.051,pick(['c47c4d','edaa59','fada8a','bb6e3c','e1a15b']),5)

# A few dislodged ring stones sit at an angle, their lower edges in the drift.
def fragment(x,y,a,w,rise):
    z=ground(x,y)
    with local(x,y,z,a):
        block('carved fragment',0,0,w,.74)
        def tilt(p):
            i,j,k=p
            return (i,j+.17*k,k+i*.31)
        outline=[(-w*.5,-.52),(w*.5,-.52),(w*.47,rise-.25),(w*.29,rise-.086),(w*.264,rise+.033),(-w*.39,rise),(-w*.48,rise-.17)]
        strip([[tilt((i,y,k)) for i,k in outline] for y in [.322,-.322]],'d58a4d')
        for i in range(4):
            u=(i-1.5)*w*.196
            def band_point(p,q):return tilt((u+p,-.33-abs(p)*.023,rise-.316+q))
            sheet([band_point(-.14,-.135),band_point(.14,-.135),band_point(.14,.135),band_point(-.14,.135)],'227477' if i!=3 else '94513f')
            sheet([band_point(-.117,0),band_point(0,.108),band_point(.117,0),band_point(0,-.108)],'ebb460')
        for i in range(12):
            u=R(-.46,.5)*w
            v=R(-.264,.24)
            wash(u,v,rise+.006+.31*u,.048,.019,'fdd28a')
fragment(4.9,-9.38,.14,1.58,.647)
fragment(-3.66,-4.2,-.67,1.58,.628)
fragment(6.11,3.56,1.09,1.57,.95)
fragment(-6.77,7.82,1.26,1.61,.71)
fragment(8.82,-8.89,1.42,1.31,.63)
for x,y in [(4.9,-9.38),(9.57,-6.2),(-4.12,-2.94),(-6.29,1.39),(-1.71,2.18),(-4.19,.99),(4.8,1.54),(2.94,-8.71),(-4.92,9.07),(8.86,-8.8)]:
    for j in range(34):
        a=R(-pi,pi); r=R(.43,1.46)
        u=x+cos(a)*r; v=y+sin(a)*r
        q=R(.023,.179)
        wash(u,v,ground(u,v),q,q*.43,pick(['c06436','ce8544','d58e51','f8c16e','ffdda0','b75731','f2aa61','478283']))
# Shallow triangular vents and exposed hand-laid brickwork in the limewash.
with local(-4.65,2.52):
    for x in [-2.63,1.38,2.43]:
        for j in range(8):
            with local(x+R(-.09,.12),-.108,R(.2,2.71),0):
                box(0,0,0,R(.137,.31),.032,.109,pick(['bd683f','d67b49','e8a865']),.016)
    with local(.99,2.46,5.706):
        for j in range(8):
            with local(angle=pi/4*j):
                sheet([(.63,0,-.048),(.221,.079,-.048),(.108,0,-.048),(.221,-.079,-.048)],'ba6947')
        spin(0,0,-.059,[(.014,.134),(.138,.08)],'be7542',8)
        bead(0,0,.16,.078,brass)

# Broken paving follows the old path into the doorway. Keep the middle clear.
for cx,cy,theta in [(-3.6,-4.51,.2),(-4.9,-.13,-.08),(4.86,-5.75,.16),(2.87,3.06,.87)]:
    with local(cx,cy,0,theta):
        for k in range(-3,4):
            for m in range(-2,3):
                if R(0,1)>.90-math.hypot(k,m)*.16: continue
                u=k*.47;v=m*.47
                r=.214
                def corner(a,b):
                    xyz=at((u+r*a,v+r*b,0))
                    return u+r*a,v+r*b,ground(xyz.x,xyz.y)+.009
                sheet([corner(-1,-1),corner(1,-1),corner(1,1),corner(-1,1)],pick(['de9554','eeb774','efb26b','c1774f','256368','d09866','eba86d']))
# A few pale bands of glazing in the cornice and a second star on the roof.
with local(-4.65,2.52):
    for j in range(28):
        box(-2.68+j*.199,-.119,3.367,.187,.099,.104, '236268' if j%5 else 'e1ac67')
    with local(2.82,2.05,0,pi/2):
        for j in range(20):
            box(-1.89+j*.199,-.055,3.367,.187,.082,.104, '236268' if j%5 else 'e1ac67')
    for i in range(8):
        with local(.99,2.46,5.665,pi/4*i):
            sheet([(.70,0,0),(.221,.079,0),(.108,0,0),(.221,-.079,0)],'1c6366' if i%2 else 'a7532c')
data=bpy.data.meshes.new('Waystation')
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

# The low sun grazes shallow wind ripples. Fading the small details in patches
# makes the broad sweeps of sand visible at phone resolution.
def dunes():
    side=964
    X,Y=np.meshgrid(np.linspace(-47,47,side),np.linspace(-47,47,side+260))
    Z=terrain(X,Y)
    phase=19*(Y+.385*X)+3.4*np.sin(X*2.09+.834*Y)+.32*np.sin(6.8*X)+1.442*np.sin(Y*3)
    strength=np.clip((np.sin(X*1.03+Y*.748)+.38*np.cos(Y*1.497)+.51*np.cos(Y*.84-X*.927))*.81,0,1)
    Z+=.0169*strength*np.sin(phase)
    drift=np.clip(.41+.247*np.sin(Y*.77+X*.28)+.16*np.cos(Y*.35-X*.76)+.067*np.sin(X*1.34+Y*1.86)-.125*Z,0,1)
    col=np.array(rgb('cf682b'))+(np.array(rgb('ffdb7a'))-np.array(rgb('cf682b')))*drift[:,:,None]
    coords=np.stack([X,Y,Z],axis=-1).reshape(-1,3)
    mesh=bpy.data.meshes.new('Windblown sand')
    ids=np.arange(len(coords),dtype=np.int32).reshape(X.shape)[:-1,:-1].reshape(-1)
    loops=(ids[:,None]+np.array([0,1,side+1,side],dtype=np.int32)).reshape(-1)
    mesh.vertices.add(len(coords))
    mesh.vertices.foreach_set('co',coords.astype('f').reshape(-1))
    mesh.loops.add(len(loops))
    mesh.loops.foreach_set('vertex_index',loops)
    mesh.polygons.add(len(ids))
    mesh.polygons.foreach_set('loop_start',np.arange(0,len(loops),4,dtype=np.int32))
    mesh.polygons.foreach_set('use_smooth',np.ones(len(ids),dtype=bool))
    mesh.update()
    colors=mesh.color_attributes.new(name='Sand',type='FLOAT_COLOR',domain='POINT')
    colors.data.foreach_set('color',col.astype('f').reshape(-1))
    sandobj=bpy.data.objects.new('Erg',mesh)
    s.collection.objects.link(sandobj)
    sm=bpy.data.materials.new('saffron')
    sm.use_nodes=True
    tex=sm.node_tree.nodes.new('ShaderNodeVertexColor')
    tex.layer_name='Sand'
    sh=sm.node_tree.nodes.get('Principled BSDF')
    sh.inputs['Roughness'].default_value=.97
    sm.node_tree.links.new(tex.outputs['Color'],sh.inputs['Base Color'])
    mesh.materials.append(sm)
if 'geometry' not in args[3:]:dunes()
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
    # Keep full detail around the building and ruins. Very small sand chips
    # can stay in the colour render without adding triangles on the phone.
    extent=np.ptp(pos[tri],axis=1)
    keep=(extent.max(axis=1)>.068)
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
    # Sample the full dune field at 12 points/m, including camera visibility.
    from mathutils.bvhtree import BVHTree
    tree=BVHTree.FromPolygons(verts,faces)
    to_sun=Vector((-10,-4,7.6)).normalized()
    to_camera=co.location.normalized()
    X,Y=np.meshgrid(np.arange(541)/12-22.5,np.arange(793)/12-33)
    Z=terrain(X,Y)
    samples=np.zeros((*X.shape,3),dtype=np.uint8)
    for row,col in np.ndindex(X.shape):
        x,y,z=(float(f[row,col]) for f in (X,Y,Z))
        light=[int(tree.ray_cast((x,y,z+h),to_sun,32)[0] is None) for h in (.07,.87,1.61)]
        hidden=sum(tree.ray_cast((x,y,z+h),to_camera,18)[0] is not None for h in (.3,1.05,1.62))
        samples[row,col]=(255*light[0],85*sum(light),85*hidden)
    for channel in (0,1,2):
        field=samples[:,:,channel].astype(np.float32)
        for _ in range(4):
            pad=np.pad(field,1,mode='edge')
            field=(pad[1:-1,1:-1]*2+pad[2:,1:-1]+pad[:-2,1:-1]+pad[1:-1,2:]+pad[1:-1,:-2])/6
        samples[:,:,channel]=field
    with open(os.path.join(folder,'surface.gz'),'wb') as target:
        with gzip.GzipFile(filename="",fileobj=target,mode='wb',mtime=0) as out:
            out.write((Z*1000).round().astype('<i2').tobytes())
            out.write(samples.tobytes(order='C'))
    with open(os.path.join(folder,'field.json'),'w') as out:
        out.write('[\n'+',\n'.join('    '+json.dumps(b) for b in bodies)+'\n]\n')
export_street_geometry()
background.inputs['Color'].default_value=rgb('93a8ff')
background.inputs['Strength'].default_value=1.35
def render(title):
    s.render.filepath=os.path.join(os.path.abspath(folder),title+'.png')
    bpy.ops.render.render(write_still=True)
if 'geometry' not in args[3:]:
    render('sun')
    sun.data.color=rgb('589dfa')[:3]
    sun.data.energy=2.82
    sun.data.angle=.085
    direct(-7,2,7)
    s.view_settings.exposure=.25
    background.inputs['Color'].default_value=rgb('8283f5')
    background.inputs['Strength'].default_value=.69
    glow.inputs['Emission Strength'].default_value=8
    for i,p in enumerate(lanterns):
        if abs(p.x)<10 and abs(p.y)<11:
            light('Amber','POINT',p+Vector((0,0,-.32)),'ffae56',83,.32)
    for x,y,z,w in [(-1.07,3.78,1.68,32),(-1.13,5.21,1.68,31),(-5.16,1.24,1.38,51),(-7.55,2.42,1.44,27),(6.32,-5.9,1.19,51),(5.96,.88,.76,19)]:
        light('Lantern','POINT',(x,y,z),'ff9645',w,.44)
    if 'preview' not in args[3:]:render('moon')
    
