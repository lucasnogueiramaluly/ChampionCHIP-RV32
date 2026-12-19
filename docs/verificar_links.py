#!/usr/bin/env python3
"""Check relative Markdown links (excluding code fences and external URLs)."""
from pathlib import Path
import re, sys
root=Path(__file__).resolve().parents[1]
missing=[]
for p in sorted(root.rglob('*.md')):
    if '.git' in p.parts: continue
    s=re.sub(r'```[\s\S]*?```','',p.read_text(encoding='utf-8'))
    for link in re.findall(r'\]\(([^)]+)\)',s):
        if re.match(r'\w+:|#',link): continue
        dest=link.split('#',1)[0]
        if dest and not (p.parent/dest).exists(): missing.append((str(p.relative_to(root)),dest))
for p,d in missing: print(f'{p}: {d}')
print(f'{len(missing)} links locais ausentes')
sys.exit(bool(missing))
