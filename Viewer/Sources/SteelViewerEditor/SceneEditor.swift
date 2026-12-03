// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Assets
import Metal
import simd
import Scene
import SteelViewer
import SwiftUI

@MainActor
final class SceneEditor: ObservableObject {
    let stage: ViewerStage
    @Published private(set) var scene = EditorScene()
    @Published private(set) var selectedID: UUID?
    var selectedName: String? { selectedID.flatMap { scene.entity($0)?.name } }
    @Published private(set) var preview: PlayerModel?
    @Published var error: String?

    private var editPlayer: SessionPlayer?
    private var poses: [Transform] = []

    init() throws {
        guard let device = MTLCreateSystemDefaultDevice() else { throw ViewerError.rendering("No Metal device") }
        stage = try ViewerStage(player: EmptyScenePlayer(device: device), device: device)
    }

    func newScene() throws {
        try replaceScene(EditorScene())
        preview = nil
    }

    func select(_ id: UUID?) {
        guard preview == nil else { return }
        selectedID = id.flatMap { scene.entity($0)?.id }
    }

    func addObject(_ entry: EditorCatalog.Object) throws {
        guard preview == nil else { return }
        var changed = scene
        _ = entry.insert(&changed)
        try replaceScene(changed, frameContents: true)
    }

    func deleteSelection() throws {
        guard preview == nil, let selectedID else { return }
        var changed = scene
        changed.remove(selectedID)
        try replaceScene(changed)
    }

    func addRobot(_ url: URL, name: String? = nil) throws {
        guard preview == nil else { return }
        var options = MJCFImporter.Options()
        options.groundIfMissing = false
        options.base = .fixed
        var changed = scene
        let asset = try MJCFImporter(options: options).load(url).scene
        guard !asset.bodies.isEmpty || asset.shapes.contains(where: { $0.geometry != .plane }) || !asset.visuals.isEmpty
        else {
            throw ViewerError.rendering("This MJCF contains no objects to add.")
        }
        _ = changed.addRobot(asset, name: name ?? url.deletingPathExtension().lastPathComponent)
        try replaceScene(changed, frameContents: true)
    }

    private func editPlayer(for scene: EditorScene) throws -> SessionPlayer {
        let content = try SimulationContent.description(scene.description)
        let session = try SimulationSession(content: content, backend: .metal)
        let device = stage.renderer.device
        let render = try RenderScene(
            device: device, visuals: content.visuals,
            worlds: 1, poses: session.bodyPoses(), textures: stage.textures)
        return SessionPlayer(session: session, renderScene: render, playing: false)
    }

    private func replaceScene(_ changed: EditorScene, frameContents: Bool = false) throws {
        if changed.isEmpty {
            try stage.replace(player: EmptyScenePlayer(device: stage.renderer.device, textures: stage.textures))
            stage.resetCamera()
            editPlayer = nil
            poses = []
            scene = changed
            selectedID = nil
            return
        }
        let replacement = try editPlayer(for: changed)
        try stage.replace(player: replacement)
        if frameContents { stage.resetCamera() }
        editPlayer = replacement
        poses = replacement.session.bodyPoses()
        scene = changed
        selectedID = nil
    }

    /// Placement translates an instance and its supported objects without changing their articulation.
    /// Keep the edit renderer paused at those poses. Playback compiles the new authored scene.
    private func applyPlacement(_ changed: EditorScene, player: SessionPlayer) throws {
        var updated = poses
        let bodies = player.session.content.solverBodyOfDescriptionBody
        var bodyStart = 0
        for (before, after) in zip(scene.entities, changed.entities) {
            let shift = SIMD3<Float>(after.position - before.position)
            if shift != .zero {
                // World-attached planes have no pose slot to update.
                if after.model.shapes.contains(where: { $0.body == nil && !$0.isEditorFloor }) {
                    try replaceScene(changed)
                    return
                }
                for body in bodyStart..<(bodyStart + after.model.bodies.count) {
                    let solverBody = bodies[body]
                    if updated.indices.contains(solverBody) { updated[solverBody].position += shift }
                }
            }
            bodyStart += after.model.bodies.count
        }
        try player.renderScene.update(poses: updated)
        poses = updated
        scene = changed
        selectedID = nil
    }

    func click(_ ray: PointerRay) throws {
        guard preview == nil, let editPlayer else { return }
        let render = editPlayer.renderScene
        let hit = render.visuals.pick(
            origin: ray.origin, direction: ray.direction, poses: poses,
            offsets: render.worldOffsets, accepts: { _, _ in true })

        var changed = scene
        if let hit {
            let indices = editPlayer.session.content.solverBodyOfDescriptionBody
            guard let body = indices.firstIndex(of: hit.body), let target = scene.entity(forBody: body) else { return }
            if target.id == selectedID {
                selectedID = nil
            } else if target.kind == .table, let selectedID, scene.entity(selectedID)?.kind != .table {
                if changed.move(selectedID, to: SIMD3<Double>(hit.point), on: target.id) {
                    try applyPlacement(changed, player: editPlayer)
                }
            } else {
                select(target.id)
            }
        } else if let selectedID, ray.direction.z < -1e-6 {
            let origin = ray.origin - render.worldOffsets[0]
            let distance = -origin.z / ray.direction.z
            guard distance >= 0 else { return }
            let point = origin + distance * ray.direction
            if changed.move(selectedID, to: SIMD3(Double(point.x), Double(point.y), 0), on: nil) {
                try applyPlacement(changed, player: editPlayer)
            }
        }
    }

    func togglePreview() throws {
        guard let editPlayer else { return }
        if preview == nil {
            let content = try SimulationContent.description(scene.description)
            let playback = try ConcurrentSessionPlayer.make(
                content, settings: SimulationSettings(content: content, backend: .metal),
                playing: true, speed: 1, textures: stage.textures)
            try stage.replace(player: playback)
            preview = PlayerModel(stage: stage)
        } else {
            try stage.replace(player: editPlayer)
            preview = nil
        }
        selectedID = nil
    }

    /// Also release the preview's simulation thread when closing the editor window during playback.
    func stopPreview() {
        preview?.stage.player.stop()
        preview = nil
    }
}
