import re, json, sys, os
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
M = {k.split('/',1)[1]: v for k, v in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'medidas.json'), encoding='utf-8')).items()}
S=20
_mc=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'medidas_casas.json')
NOVOS=json.load(open(_mc,encoding='utf-8')) if os.path.exists(_mc) else {}
src=open(sys.argv[1],encoding='utf-8').read()
pecas=re.findall(r'\{ "([^"]+)", (-?[\d.]+), (-?[\d.]+), (-?\d+) \}', src)
fig,ax=plt.subplots(figsize=(10,10))
ax.set_facecolor('#7a9b5e')
cores={'casa-':'#d9a066','predio-':'#8fa9c9','road':'#555','light':'#ffd84d','traffic':'#e33','tree':'#2d6a2d','building-type':'#d9a066','building-sky':'#5b7db1','building-':'#8fa9c9','low-detail':'#9a9aa6','dumpster':'#000','construction':'#f80'}
for m,x,z,r in pecas:
    x,z,r=float(x),float(z),int(r)
    if m in NOVOS:
        w,d=NOVOS[m]['w'],NOVOS[m]['d']
    else:
        v=M[m]; w=(v[1]-v[0])*S; d=(v[5]-v[4])*S
    if r in (90,-90): w,d=d,w
    c=next(c for k,c in cores.items() if m.startswith(k))
    if m.startswith(('light','traffic','dumpster','construction')):
        ax.plot(x,-z,'o',color=c,ms=2)
    else:
        ax.add_patch(Rectangle((x-w/2,-z-d/2),w,d,color=c,ec='k' if m.startswith(('building','casa-','predio-')) else None,lw=0.3))
# lojas coladas (LOJAS no MontarCidade): x, z = meio da vitrine; o prédio vai 22 studs para trás
import math
for x,z,r,w in re.findall(r'\{ (-?[\d.]+), (-?[\d.]+), (-?\d+), (\d+), \d+, \d+, "[^"]*" \}', src):
    x,z,r,w=float(x),float(z),int(r),float(w)
    fx,fz=math.sin(math.radians(r)),math.cos(math.radians(r))  # para onde a vitrine olha
    cx,cz=x-fx*11,z-fz*11
    lw,ld=(22,w) if r in (90,-90) else (w,22)
    ax.add_patch(Rectangle((cx-lw/2,-cz-ld/2),lw,ld,color='#b5651d',ec='k',lw=0.3))
jogo={'Concessionária':(237,160,38,40),'Banco':(-70,-80,70,50),'Armas':(70,-70,40,30),'Delegacia':(-100,70,60,40),'Esconderijo':(250,230,30,26),'Prisão':(-240,-220,70,70),'Posto':(75,80,40,44),'Restaurante':(150,75,40,30),'Joalheria':(-125,-150,40,30),'Receptador':(255,-245,8,16),'Lava-jato':(230,-60,34,24),'Lavanderia':(-200,150,30,24),'Clube':(60,170,44,34)}
for n,(x,z,w,d) in jogo.items():
    ax.add_patch(Rectangle((x-w/2,-z-d/2),w,d,color='#c0392b',alpha=0.85))
    ax.text(x,-z,n,ha='center',va='center',fontsize=7,color='white',weight='bold')
ax.set_xlim(-400,400); ax.set_ylim(-400,400); ax.set_aspect('equal')
ax.set_title('Vista de cima (norte = -Z para cima). Vermelho = prédios do jogo')
plt.savefig(sys.argv[2],dpi=110,bbox_inches='tight')
