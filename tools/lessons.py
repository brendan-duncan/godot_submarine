"""Build practice scripts and the two offline workbook kits."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / 'docs'
LESSONS = DOCS / 'lessons'


def build():
    motion = (LESSONS / 'motion.txt').read_text().strip()
    limit = (LESSONS / 'limit.txt').read_text().strip()
    for name, prefix in [('03_controls','02_buoy.gd'), ('04_floor','terrain.txt'), ('05_skyline','ocean.txt')]:
        source = (LESSONS/prefix).read_text().strip()+'\n\n'+motion
        if name != '03_controls':
            source += '\n\t'+limit
        (LESSONS/(name+'.gd')).write_text(source+'\n',encoding='utf8')
    with ZipFile(DOCS/'starter.zip','w',ZIP_DEFLATED) as kit, ZipFile(DOCS/'scripts.zip','w',ZIP_DEFLATED) as code:
        for p in (ROOT/'addons').rglob('*'):
            if p.is_file() and not p.name.endswith('.uid'):
                target = code if p.parent.name=='abyss' and p.suffix=='.gd' else kit
                target.write(p,p.relative_to(ROOT))
        for p in (ROOT/'game').glob('*.tres'):
            kit.write(p,p.relative_to(ROOT))
        readme = (ROOT/'README.md').read_text(encoding='utf8')
        sources = readme.split('## Terrain and scale')[1].split('## Maintaining the tutorial')[0]
        credits = readme.split('## Third-party work')[1]
        lines = [line for line in (sources+credits).splitlines() if line.startswith(('[NOAA','- [Terrain','- Contains','- [The Sixth','- [Poly'))]
        kit.writestr('CREDITS.md', '# Nereid asset sources\n\n'+'\n\n'.join(lines)+'\n')


if __name__ == '__main__':
    build()
