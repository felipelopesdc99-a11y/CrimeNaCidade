import sys, os, glob, json
out = {}
for kit in sys.argv[2:]:
    for f in sorted(glob.glob(os.path.join(sys.argv[1], kit, "Models", "OBJ format", "*.obj"))):
        xs=[];ys=[];zs=[]
        with open(f, encoding="utf-8", errors="ignore") as fh:
            for line in fh:
                if line.startswith("v "):
                    _, x, y, z = line.split()[:4]
                    xs.append(float(x)); ys.append(float(y)); zs.append(float(z))
        nome = os.path.basename(f)[:-4]
        out[kit + "/" + nome] = [round(min(xs),3), round(max(xs),3), round(min(ys),3), round(max(ys),3), round(min(zs),3), round(max(zs),3)]
json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "medidas.json"), "w", encoding="utf-8"), indent=0)
for k,v in out.items():
    print(f"{k:45s} x[{v[0]:6.2f},{v[1]:6.2f}] y[{v[2]:5.2f},{v[3]:5.2f}] z[{v[4]:6.2f},{v[5]:6.2f}]")
