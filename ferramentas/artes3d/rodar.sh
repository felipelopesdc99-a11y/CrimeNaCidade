#!/bin/bash
cd "$(dirname "$0")"
P=../bvenv/bin/python
for n in banco carros mansao posto bairros; do $P cenas.py $n final/$n.png 1920 1080 64 2>&1 | grep -E "Error|OK" | tail -2; done
$P cenas.py icone final/icone.png 1024 1024 64 2>&1 | grep -E "Error|OK" | tail -2
for n in item_mansao item_carro item_fuzil item_xp item_bolsa item_kit; do $P cenas.py $n final/$n.png 768 768 48 2>&1 | grep -E "Error|OK" | tail -2; done
echo FIM
