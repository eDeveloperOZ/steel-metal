# Viewer

The optional `Viewer/` Swift package fetches [metal-sim-renderer](https://github.com/LuckyIYI/metal-sim-renderer) via SwiftPM (set `METAL_SIM_RENDERER_PATH` to use a local checkout instead). The root simulation package builds independently. [Viewer package manifest](../Viewer/Package.swift)

Run this command from the repository root to open the included arm.

```sh
swift run -c release --package-path Viewer steel-viewer urdf Tests/AssetsTests/Fixtures/two_link_arm.urdf
```

Use `mjcf` or `usd` for MJCF and USDA files, `scene` for a Newton or [steel-webgpu](https://github.com/skild-ai/steel-webgpu/tree/main/assets/scenes) scene folder, or `gallery` for a directory with a scene index (such as `../steel-webgpu/assets/scenes`). Add `--mode colored` to select the colored solver. To capture a frame without opening a window, add `--headless --frames 60 --output frame.png`. [Asset formats](Assets.md) · [Command-line options](../Viewer/Sources/steel-viewer/main.swift)

Space pauses or resumes playback. Right arrow advances one frame, R resets the scene, C resets the camera, and S opens settings. Drag empty space to orbit or a movable body to pull it.

## Scene editor

Start a new scene from the repository root:

```sh
swift run -c release --package-path Viewer steel-viewer edit
```

The window opens on the checkerboard floor. Choose **Add Table**, **Add Cube**, or **Import Robot…**
to add your first object. The cube is 3 cm wide and can rest on the floor or on the table. For a
fixed-base MJCF robot, select its XML file with its meshes in the layout the model expects. Passing
the XML path after `edit` adds a shortcut to the toolbar.

Click the cube to select it. Click it again to cancel, or click an empty spot on the floor or tabletop
to place it. **Delete Cube** and the Delete key remove the selected cube. You can then add another.
Drag to orbit and scroll to zoom.

**Play** starts the simulation. **Return to Edit** restores the arrangement from before playback.
**New Scene** (⌘N) starts over in the same window and asks before discarding your objects.
Edits last for the lifetime of the window.
