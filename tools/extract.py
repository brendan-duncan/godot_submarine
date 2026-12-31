"""Rebuild the offline CUDEM resource using Python, tifffile, imagecodecs and numpy."""
from pathlib import Path
from urllib.request import urlretrieve
import numpy as np
import tifffile
import base64

root = Path(__file__).resolve().parents[1]
work = root / '.work'
work.mkdir(exist_ok=True)
url = 'https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/NCEI_ninth_Topobathy_Hawaii_9428/tiles/ncei19_n20x75_w156x{}_2021v1.tif'


def tile(name, west):
    source = work / (name + '.tif')
    if not source.exists():
        urlretrieve(url.format(west), source)
    with tifffile.TiffFile(source) as f:
        assert f.pages[0].shape == (8112, 8112)
        assert abs(f.geotiff_metadata['ModelPixelScale'][0] - 1 / 32400) < 1e-11
        return f.asarray()[3554:4067].copy()


# Origin at pixel (130,3810) of east tile. The two tiles overlap by 12 columns.
grid = np.hstack([tile('west', 75)[:, 8100-126:8100], tile('maui', 50)[:, :387]])
assert grid.shape == (513, 513) and np.isfinite(grid).all()
print(grid.min(), grid.max(), grid[256, 256])
assert grid.min() > -1000 and grid.max() < 80
encoded = base64.b64encode(grid.astype('<f4').tobytes()).decode()
(root/'game/molokini.tres').write_text(
    '[gd_resource type="Resource" format=3]\n\n[resource]\n'
    f'metadata/elevation = PackedByteArray("{encoded}")\n', encoding='ascii')
