"""Gera .glb com a textura embutida (sem arquivo externo) só para os modelos usados."""
import json, struct, os, re, sys
kits = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'kits')  # pasta com os zips da Kenney extraídos (roads/, suburban/, commercial/)
saida = sys.argv[2]
os.makedirs(saida, exist_ok=True)
usados = re.findall(r'^\t\["([^"]+)"\] = ', open(sys.argv[1], encoding='utf-8').read(), re.M)
achou = 0
for nome in usados:
    for kit in ('roads', 'suburban', 'commercial'):
        f = f'{kits}/{kit}/Models/GLB format/{nome}.glb'
        if not os.path.exists(f):
            continue
        b = open(f, 'rb').read()
        assert b[:4] == b'glTF'
        jlen = struct.unpack('<I', b[12:16])[0]
        j = json.loads(b[20:20 + jlen])
        resto = b[20 + jlen:]
        binario = b''
        if len(resto) >= 8:
            blen = struct.unpack('<I', resto[:4])[0]
            binario = resto[8:8 + blen]
        for img in j.get('images', []):
            uri = img.pop('uri', None)
            if uri is None:
                continue
            png = open(os.path.join(os.path.dirname(f), uri), 'rb').read()
            while len(binario) % 4:
                binario += b'\x00'
            j.setdefault('bufferViews', []).append({'buffer': 0, 'byteOffset': len(binario), 'byteLength': len(png)})
            img['bufferView'] = len(j['bufferViews']) - 1
            img['mimeType'] = 'image/png'
            binario += png
        while len(binario) % 4:
            binario += b'\x00'
        j['buffers'] = [{'byteLength': len(binario)}]
        js = json.dumps(j, separators=(',', ':')).encode()
        while len(js) % 4:
            js += b' '
        total = 12 + 8 + len(js) + 8 + len(binario)
        out = b'glTF' + struct.pack('<II', 2, total) + struct.pack('<I', len(js)) + b'JSON' + js + struct.pack('<I', len(binario)) + b'BIN\x00' + binario
        open(os.path.join(saida, nome + '.glb'), 'wb').write(out)
        achou += 1
        break
    else:
        print('NAO ACHEI', nome)
print('modelos prontos:', achou, 'de', len(usados))
