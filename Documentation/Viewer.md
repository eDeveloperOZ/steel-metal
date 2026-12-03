# Viewer

The optional `Viewer/` Swift package fetches [metal-sim-renderer](https://github.com/LuckyIYI/metal-sim-renderer) via SwiftPM (set `METAL_SIM_RENDERER_PATH` to use a local checkout instead). The root simulation package builds independently. [Viewer package manifest](../Viewer/Package.swift)

Run this command from the repository root to open the included arm.

```sh
swift run -c release --package-path Viewer steel-viewer urdf Tests/AssetsTests/Fixtures/two_link_arm.urdf
```

Use `mjcf` or `usd` for MJCF and USDA files, `scene` for a Newton or [steel-webgpu](https://github.com/skild-ai/steel-webgpu/tree/main/assets/scenes) scene folder, or `gallery` for a directory with a scene index (such as `../steel-webgpu/assets/scenes`). Add `--mode colored` to select the colored solver. To capture a frame without opening a window, add `--headless --frames 60 --output frame.png`. [Asset formats](Assets.md) · [Command-line options](../Viewer/Sources/steel-viewer/main.swift)

Space pauses or resumes playback. Right arrow advances one frame, R resets the scene, C resets the camera, and S opens settings. Drag empty space to orbit or a movable body to pull it.

## Tabletop editor

Open the editor from the repository root. An optional MJCF path adds a shortcut for that robot.

```sh
swift run -c release --package-path Viewer steel-viewer edit
```

Choose **Import Robot…** and select the robot's MJCF XML file with its meshes beside it in the
layout the model expects. The editor starts with a table at z = 0 and imports one robot with a fixed
base. **Add Cube** places a free 3 cm cube on the table. Click the cube and then an empty spot on the
tabletop to place it. Clicking the selected cube again cancels. A click beyond the edge keeps the
selection. Drag to orbit and scroll to zoom.

**Play** runs the authored scene. **Return to Edit** restores the arrangement from before playback.
Edits in this first version last for the lifetime of the window.
