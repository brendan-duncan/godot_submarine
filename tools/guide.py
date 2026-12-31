"""Rebuild the portable illustrated HTML with the project's actual code and screenshots."""
from base64 import b64encode
from html import escape
from pathlib import Path
import re
import textwrap
from lessons import ROOT, DOCS, LESSONS, build

build()
ABYSS = ROOT/'addons'/'abyss'
src = {p.stem: p for p in [*ABYSS.glob('*.gd'), *LESSONS.glob('*.gd'), ROOT/'game'/'dive.gd']}
src.update({p.name:p for p in (ABYSS/'shaders').glob('*') if not p.name.endswith('.uid')})
src.update({p.name:p for p in (ROOT/'tools').glob('*.py') if p.stem in ('islands','extract')})

def show(spec):
    name, _, part = spec.partition('/')
    path = src[name]
    content = path.read_text(encoding='utf8').strip()
    if part:
        content = '\n\n'.join(re.search(r'(?ms)^(?:static )?func '+func+r'\(.*?(?=^(?:static )?func |\Z)',content)[0].rstrip() for func in part.split(','))
        content = textwrap.dedent(content)
    title = 'game/dive.gd' if path.parent == LESSONS else path.relative_to(ROOT).as_posix()
    label = 'Read only · excerpt' if part else 'Complete file'
    if path.parent == LESSONS and not part:
        label = 'Checkpoint '+name[:2]+' · replace file'
    return f'<div class="source"><header><span>{title}<small>{label}</small></span><button class="copy">Copy</button></header><pre tabindex="0"><code>{escape(content)}</code></pre></div>'

def insert(m):
    action, _, spec = m[1].partition(' ')
    if action=='code': return show(spec)
    if action=='file':
        return f'<details><summary>Read the full {src[spec].name}</summary>{show(spec)}</details>'
    if action=='photo':
        return 'data:image/png;base64,'+b64encode((DOCS/(spec+'.png')).read_bytes()).decode()
    if action=='grid':
        return (ROOT/'game/molokini.tres').read_text().split('PackedByteArray("')[1].split('"')[0]
    if action=='motion':
        return '<pre tabindex="0"><code>'+escape((LESSONS/'motion.txt').read_text().strip())+'</code></pre>'
    raise KeyError(action)

html = (ROOT/'tools'/'guide.html.in').read_text(encoding='utf8')
html = re.sub(r'\[\[([^\]\n]+)\]\]',insert,html)
(DOCS/'tutorial.html').write_text(html, encoding='utf8')
