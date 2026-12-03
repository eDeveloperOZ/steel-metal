# Viewer

The optional `Viewer/` Swift package fetches [metal-sim-renderer](https://github.com/LuckyIYI/metal-sim-renderer) via SwiftPM (set `METAL_SIM_RENDERER_PATH` to use a local checkout instead). The root simulation package builds independently. [Viewer package manifest](../Viewer/Package.swift)

Run this command from the repository root to open the included arm.

```sh
swift run -c release --package-path Viewer steel-viewer urdf Tests/AssetsTests/Fixtures/two_link_arm.urdf
```

Use `mjcf` or `usd` for MJCF and USDA files, `scene` for a Newton or [steel-webgpu](https://github.com/skild-ai/steel-webgpu/tree/main/assets/scenes) scene folder, or `gallery` for a directory with a scene index (such as `../steel-webgpu/assets/scenes`). Add `--mode colored` to select the colored solver. To capture a frame without opening a window, add `--headless --frames 60 --output frame.png`. [Asset formats](Assets.md) · [Command-line options](../Viewer/Sources/steel-viewer/main.swift)

Space pauses or resumes playback. Right arrow advances one frame, R resets the scene, C resets the camera, and S opens settings. Drag empty space to orbit or a movable body to pull it.

## Scene editor

Double-click **New Scene.command** at the top of the cloned repository in Finder. From Terminal, run the same launcher from the repository root:

```sh
"./New Scene.command"
```

The first launch needs internet access to fetch the renderer and takes longer while Swift compiles it. The Command Line Tools listed in the [requirements](../README.md#requirements) are sufficient.

The window opens on the checkerboard floor. Choose **Add Object → Table**, **Add Robot → Two-link arm**, then **Add Object → Cube**. The bundled arm uses the same importer as a robot you supply. Click the cube to select it, then click the tabletop or floor to place it. Click the selected cube again to cancel. Drag to orbit and scroll to zoom.

**Play** starts the simulation. **Return to Edit** restores the arrangement from before playback. Select any item in the scene list or click its geometry, then choose **Delete** or press the Delete key. Clicking any link of a robot selects the whole robot. You can add multiple copies of the same item. **New Scene** (⌘N) starts over in the same window and asks before discarding your objects. Edits last for the lifetime of the window.

Choose **Add Robot → Import MJCF…** for a fixed-base robot. Keep its XML file and meshes in their expected relative locations. Imported robots appear in the menu for the session. To offer a local robot directly in the menu, pass its XML path after `edit`:

```sh
swift run -c release --package-path Viewer steel-viewer edit path/to/robot.xml
```

### Extend the menus

To contribute a robot, add its licensed MJCF and any required meshes under [Resources/Robots](../Viewer/Sources/SteelViewerEditor/Resources/Robots) and register the model in [catalog.json](../Viewer/Sources/SteelViewerEditor/Resources/Robots/catalog.json). To add a built-in object, define its geometry as a scene description and register an entry in [EditorCatalog.swift](../Viewer/Sources/SteelViewerEditor/EditorCatalog.swift). The entry inserts an instance using its local origin and footprint. The editor handles listing, picking and deletion for every entry. Follow the project's [asset licensing guidelines](../CONTRIBUTING.md#third-party-code-and-assets).
