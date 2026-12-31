"""Bake Maui County's skyline and Molokini land colors for offline use.
Run with numpy, rasterio and Pillow. Inputs and credits are listed in README.md.
"""
from base64 import b64encode
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.request import urlopen

import numpy as np
from PIL import Image
import rasterio as rio
from rasterio.warp import transform

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / '.work' / 'islands'
CACHE.mkdir(parents=True, exist_ok=True)
# Same pixel centre, axes and scale as extract.py and seabed.gd.
LON = -156.5 + (130.5 - 6) / 32400
LAT = 20.75 - (3810.5 - 6) / 32400
DX, DZ = 3.216 * 32400, 3.417 * 32400
X_TILES = range(130, 137)
Y_TILES = range(901, 907)


def terrarium(pair):
    x, y = pair
    path = CACHE / f'{x}_{y}.png'
    if not path.exists():
        url = f'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/11/{x}/{y}.png'
        with urlopen(url, timeout=45) as response:
            path.write_bytes(response.read())
    rgb = np.asarray(Image.open(path), dtype=float)
    return rgb[:, :, 0]*256 + rgb[:, :, 1] + rgb[:, :, 2]/256 - 32768


def reflectance(tile, lon, lat, factor):
    """Sample true-colour pixels at geographic points, using an overview at range."""
    url = (f'https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/'
           f'4/Q/{tile}/2024/8/S2A_4Q{tile}_20240807_0_L2A/TCI.tif')
    with rio.Env(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', GDAL_HTTP_TIMEOUT=60,
                 GDAL_HTTP_MAX_RETRY=2), rio.open(url) as src:
        east, north = transform('EPSG:4326', src.crs, lon, lat)
        cols, rows = ~src.transform * (np.array(east), np.array(north))
        ok = (cols >= 0) & (rows >= 0) & (cols < src.width) & (rows < src.height)
        left, top = int(cols[ok].min()), int(rows[ok].min())
        width = int(cols[ok].max()) + 1 - left
        height = int(rows[ok].max()) + 1 - top
        win = rio.windows.Window(left, top, width, height)
        rgb = src.read(window=win, out_shape=(3, height//factor, width//factor),
                       resampling=rio.enums.Resampling.bilinear)
        ix = ((cols[ok]-left)*rgb.shape[2]/width).astype(int)
        iy = ((rows[ok]-top)*rgb.shape[1]/height).astype(int)
        colors = np.zeros((len(lon), 3), dtype=np.uint8)
        colors[ok] = rgb[:, iy, ix].T
        return colors


def write_resource(name, **fields):
    lines = ['[gd_resource type="Resource" format=3]', '', '[resource]']
    for key, array in fields.items():
        raw = b64encode(array.tobytes()).decode('ascii')
        lines.append(f'metadata/{key} = PackedByteArray("{raw}")')
    (ROOT / 'game' / name).write_text('\n'.join(lines)+'\n', encoding='ascii')


def bake():
    with ThreadPoolExecutor(6) as pool:
        tiles = list(pool.map(terrarium, [(x, y) for y in Y_TILES for x in X_TILES]))
    height = np.block([tiles[i:i+len(X_TILES)] for i in range(0,len(tiles),len(X_TILES))])
    # One vertex per 2 x 2 block, centred on the four elevation samples.
    height = height.reshape(height.shape[0]//2, 2, -1, 2).mean(axis=(1,3))
    rows, cols = height.shape
    n = 256 * 2**11
    lon = (X_TILES.start*256 + np.arange(cols)*2 + 1) / n*360 - 180
    lat = np.degrees(np.arctan(np.sinh(np.pi*(1-2*(Y_TILES.start*256 + np.arange(rows)*2 + 1)/n))))
    x, z = np.meshgrid((lon-LON)*DX, (LAT-lat)*DZ)
    distance = np.hypot(x, z)
    # Exclude the local NOAA mesh and retain a band of coast below the water.
    height[distance < 2300] = -30
    land = (height > 0) & (distance < 52000)
    cells = land[:-1,:-1] | land[1:,:-1] | land[:-1,1:] | land[1:,1:]
    i, j = np.where(cells)
    ids = (i*cols+j)[:,None] + [0, 1, cols, cols, 1, cols+1]
    keep, indices = np.unique(ids.ravel(), return_inverse=True)
    iz, ix = np.divmod(keep, cols)
    h = height[iz,ix]
    print('Skyline vertices, maximum height, nearest land', len(keep), h.max(),
          distance[land].min(), flush=True)
    assert 2950 < h.max() < 3100
    colors = reflectance('GH', lon[ix], lat[iz], 8)
    north = lat[iz] > 20.73
    colors[north] = reflectance('GJ', lon[ix[north]], lat[iz[north]], 8)
    # Limit clouds and fill gaps beyond the satellite swath with neutral earth.
    bad = (colors.max(axis=1)<16) | (colors.min(axis=1)>165)
    colors[bad] = [96, 105, 78]
    dz, dx = np.gradient(height, 143.)
    shade = np.clip(1+0.84*dx[iz,ix]-0.65*dz[iz,ix],0.35,1.55)
    rgba = np.ones((len(h),4), dtype='<f4')
    rgba[:,:3] = (colors/255)**2.2 * shade[:,None]
    vertices = np.column_stack([x[iz,ix], np.maximum(h,-70), z[iz,ix]])
    write_resource('islands.tres', points=vertices.astype('<f4'), indices=indices.astype('<i4'), colors=rgba)
    a, b = np.meshgrid(np.arange(513)-256, np.arange(513)-256)
    local = reflectance('GH', LON+a.ravel()/32400, LAT-b.ravel()/32400, 1)
    print('Local median RGB', np.median(local,axis=0))
    assert local.max() > 60
    write_resource('molokini_color.tres', rgb=local)


if __name__ == '__main__':
    bake()
