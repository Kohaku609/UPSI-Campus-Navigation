"""Build the bundled UPSI Sentinel-2 true-colour mosaic from public COGs.
Run from the project root with Python, rasterio, numpy and Pillow.
Source: https://registry.opendata.aws/sentinel-2-l2a-cogs/
Contains modified Copernicus Sentinel data 2026. No generated pixels.
"""
from pathlib import Path

import numpy as np
import rasterio as rio
from PIL import Image
from rasterio.transform import from_bounds
from rasterio.vrt import WarpedVRT
from rasterio.warp import transform_bounds

# T47NQE. Cloud and shadow obscure the campuses on 18, 23 and 25 December.
SCENES = ['B0929', 'B1019', 'C1103', 'C1203', 'A1205', 'C1213']
EXTENT = (101.502, 3.6765, 101.548, 3.737)  # matches upsiArea in map_points.dart
WIDTH, HEIGHT = 512, 675
CACHE = Path('.work')
ROOT = 'https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/47/N/QE/2026'


def band(scene, key):
    tile = f'S2{scene[0]}_47NQE_2026{scene[1:]}_0_L2A'
    cache = CACHE / f'{tile}-{key}.png'
    if cache.exists():
        return np.array(Image.open(cache))
    source = 'SCL' if key == 'scl' else 'TCI'
    url = f'{ROOT}/{int(scene[1:3])}/{tile}/{source}.tif'
    affine = from_bounds(*transform_bounds('EPSG:4326', 'EPSG:3857', *EXTENT), WIDTH, HEIGHT)
    method = rio.enums.Resampling.nearest if key == 'scl' else rio.enums.Resampling.bilinear
    with rio.Env(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', GDAL_HTTP_TIMEOUT='120',
                 CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif', GDAL_HTTP_MAX_RETRY='2'):
        with rio.open('/vsicurl/' + url) as src:
            with WarpedVRT(src, crs='EPSG:3857', transform=affine, width=WIDTH,
                           height=HEIGHT, resampling=method) as view:
                data = view.read().transpose(1, 2, 0).squeeze()
    Image.fromarray(data).save(cache)
    return data


def build():
    CACHE.mkdir(exist_ok=True)
    base = band(SCENES[0], 'visual')
    # The September fallback has an elevated black level from haze. Match
    # each channel's dark and light percentiles to the clear December pixels.
    reference = band('C1213', 'visual')
    mask = np.isin(band('C1213', 'scl'), [4, 5, 6])
    low, high = np.percentile(base[mask], [4, 95], axis=0)
    rlow, rhigh = np.percentile(reference[mask], [4, 95], axis=0)
    rgb = np.clip((base-low)*(rhigh-rlow)/(high-low)+rlow, 0, 255).astype(np.uint8)
    dates = np.zeros((HEIGHT, WIDTH), dtype=np.uint8)
    for i, scene in enumerate(SCENES[1:], start=1):
        # Class 4 vegetation, 5 exposed surfaces and 6 water. Keep a margin
        # around clouds and shadows, including extreme changes in brightness.
        tci = band(scene, 'visual')
        valid = np.isin(band(scene, 'scl'), [4, 5, 6])
        change = (tci.mean(axis=2) - base.mean(axis=2))
        valid &= (change < 105) & (change > -110)
        margin = 2 if scene == 'A1205' else 4
        windows = np.lib.stride_tricks.sliding_window_view(
            np.pad(valid, margin, mode='edge'), (2 * margin + 1,) * 2)
        clear = windows.all(axis=(-1, -2))
        if scene == 'B1019':
            # Correct the same haze in the October fallback.
            low, high = np.percentile(tci[mask], [4, 95], axis=0)
            tci = np.clip((tci-low)*(rhigh-rlow)/(high-low)+rlow, 0, 255).astype(np.uint8)
        rgb[clear] = tci[clear]
        dates[clear] = i
    Image.fromarray(rgb).save('assets/data/upsi_2026.png')
    Image.fromarray(dates).save(CACHE / 'upsi-scene-index.png')
    print('Scene counts', np.bincount(dates.ravel()))
    print('PKU', SCENES[dates[162, 366]], 'FKMT', SCENES[dates[578, 239]])


if __name__ == '__main__':
    build()
