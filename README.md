# Nereid / Molokini

Pilot a small research submarine through the flooded crater of Molokini, Hawaiʻi. Dive to three survey instruments or explore the slopes beyond the reef.

**[Build it from scratch with the illustrated tutorial](https://brendan-duncan.github.io/godot_submarine/tutorial.html)** — follow six runnable checkpoints, explore an interactive depth chart and study the complete game code.

Download the [starter assets](https://brendan-duncan.github.io/godot_submarine/starter.zip) and [reusable scripts](https://brendan-duncan.github.io/godot_submarine/scripts.zip) for a separate practice project. For offline use, open `docs/tutorial.html` in a browser after downloading the repository.

![Pilot view at the surface](docs/surface.png)
![Pilot view over the reef](docs/dive.png)

## Play

Clone or download the repository, open **project.godot** with Godot 4.8 and press **F5**. Use the Forward+ renderer with a compute-capable graphics card. The first import compiles shaders and builds texture and model caches. All runtime data is local.

On Windows, you can also double-click **Play.cmd**. If Godot is installed elsewhere, update the executable path in that file first.

| Control | Action |
| --- | --- |
| W / S | Drive ahead / reverse |
| A / D | Steer left / right |
| Q / E | Dive / rise |
| Space | Brake and hover |
| Hold right mouse | Look around, release to recenter |
| L / M | Toggle floodlights / motor sound |
| H or F1 | Show the field guide and suspend piloting |
| R | Return to launch and restart the survey |
| F11 / Esc | Toggle fullscreen / close the guide or quit |

**First dive.** Hold **Q** for about five seconds. The sub will automatically stop above the sand. Follow the amber pointer on the right screen. Straight up means the station is ahead. Drive forward with **W**, then hold **Space** as you approach 9 m range. The station logs automatically after 2.5 seconds within 8 m at low speed. The next bearing appears immediately. Hold **E** to surface.

Depth is measured down from mean sea level. Altitude is the distance from the pilot to the charted bottom. Speed is in knots. The right instrument shows the bearing, three-dimensional distance and target depth. The floodlights come on as you submerge when enabled.

## Project layout

- [game/dive.gd](game/dive.gd) configures the site, launch pose and stations. [game/dive.tscn](game/dive.tscn) is the main scene.
- [addons/abyss](addons/abyss) contains the GDScript expedition controller, cockpit and gauges, wildlife, near and distant terrain, audio and shaders. It is a runtime package. No editor plugin needs enabling.
- [addons/tessarakkt.oceanfft](addons/tessarakkt.oceanfft) provides the wave simulation. Copy both add-on directories together to reuse the package. Set the expedition's terrain resource, start position, heading in degrees and station coordinates before adding it to the scene tree.
- [tools/check.gd](tools/check.gd) drives the simulation through all three stations and resurfaces. Run it after import with `Godot_v4.8-stable_win64_console.exe --path . --script tools/check.gd` from the project folder. Captures go in `.work`.

## Terrain and scale

[NOAA NCEI CUDEM Hawaii, 1/9 arc-second, 2021 v1](https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/NCEI_ninth_Topobathy_Hawaii_9428/tiles/index.html) supplies the elevations. The two source tiles are [west](https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/NCEI_ninth_Topobathy_Hawaii_9428/tiles/ncei19_n20x75_w156x75_2021v1.tif) and [east](https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/NCEI_ninth_Topobathy_Hawaii_9428/tiles/ncei19_n20x75_w156x50_2021v1.tif). The 513 × 513 crop in `game/molokini.tres` retains the float32 elevations in metres relative to mean sea level. It covers about 1.65 × 1.75 km with a 40 m boundary margin. The deepest grid sample is about 187 m below sea level.

The origin is east-tile pixel (130, 3810), zero-based. X increases east, Z south and Y up. Horizontal spacing uses a local approximation of 3.216 × 3.417 m. The renderer and clearance calculation use the same triangle split. Run `python tools/extract.py` with NumPy, tifffile and imagecodecs to rebuild the resource from the original GeoTIFFs. Rebuilding downloads roughly 346 MB. No Cesium account or network access is needed to play.

This is a game. The source grid includes interpolated terrain and is unsuitable for navigation. Coral, rocks, wildlife and equipment are placed for gameplay. Clearance protects against terrain, with decorative objects excluded. The sub follows long swells and uses simplified thrust, drag and automatic depth hold. The buoy and driftwood also sample FFT displacement. Waterline blending, light shafts, fish and corals are real-time approximations. The sky photograph was taken elsewhere.

## Island scenery

![Maui from the northern approach to Molokini](docs/maui.png)

To see Maui above the water, head north through the open side of the crater, then turn toward 060°. The test capture above uses position (0, 1.1, −340) at heading 060°. The first station and normal launch point are still inside the crater.

- [Terrain Tiles on AWS](https://registry.opendata.aws/terrain-tiles/) by Mapzen supply the distant islands. The bake averages 2 × 2 samples from 42 zoom-11 Terrarium tiles for an approximately 143 m grid. The mesh covers regional land out to about 52 km with a 2.3 km central exclusion. It is visual scenery outside the playable chart. United States 3DEP and global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data from NOAA. See [source acknowledgments](https://github.com/tilezen/joerd/blob/master/docs/attribution.md).
- Contains modified Copernicus Sentinel data 2024. [Sentinel-2 L2A on AWS](https://registry.opendata.aws/sentinel-2-l2a-cogs/) provides the color samples for the distant terrain and exposed Molokini rock. The scenes are [4QGH](https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/4/Q/GH/2024/8/S2A_4QGH_20240807_0_L2A/TCI.tif) and [4QGJ](https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/4/Q/GJ/2024/8/S2A_4QGJ_20240807_0_L2A/TCI.tif) from 7 August 2024. The game blends these colors with material textures, relief shading and haze. A neutral fallback covers missing or unusually bright regional pixels. Some cloud artifacts may remain.
- To rebuild only these layers, install NumPy, Pillow and Rasterio, then run `python tools/islands.py`. This creates `game/islands.tres` and `game/molokini_color.tres`. No live map service, token or Python installation is required for gameplay.

## Maintaining the tutorial

GitHub Pages serves the `docs` folder on `main`. After rebuilding, commit and push the updated guide and ZIPs along with their sources. The [site root](https://brendan-duncan.github.io/godot_submarine/) opens the tutorial.

Run `python tools/guide.py` after changing lesson text, asset files or scripts. It reads `tools/guide.html.in`, the code, the grid and the PNGs in `docs`. It also runs `tools/lessons.py` to rebuild the ZIPs and checkpoint scripts. Checkpoints 03 through 05 share the input code in `docs/lessons/motion.txt`. The HTML embeds its images, terrain chart and code. Keep the two ZIPs beside it for students.

## Third-party work

- [The Sixth Domain](https://github.com/Vytek/thesixthdomaingodot) provided the package shortlist. The wave solver uses [Tessa Avery's Godot 4 Ocean FFT](https://github.com/tessarakkt/godot4-oceanfft/tree/01f32d7151a71c898e286b6f6049e6f32ff665bb), including work by Achal Pandey. The runtime subset keeps the [MIT license](addons/tessarakkt.oceanfft/LICENSE.txt). Local changes provide material injection and GPU resource cleanup, remove editor dependencies and correct a coordinate in the height query.
- [Poly Haven CC0 assets](https://polyhaven.com/license) include [Kloofendal sky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky), [Coast Sand 02](https://polyhaven.com/a/coast_sand_02), [Coral Gravel](https://polyhaven.com/a/coral_gravel), [Coast Rocks 03](https://polyhaven.com/a/coast_rocks_03), [Rock 09](https://polyhaven.com/a/rock_09) and [Ocean Buoy](https://polyhaven.com/a/ocean_buoy). The glTF files use local texture paths.
