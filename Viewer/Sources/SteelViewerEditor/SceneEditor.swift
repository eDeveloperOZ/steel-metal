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
    @Published private(set) var table = Tabletop()
    @Published private(set) var selected = false
    @Published private(set) var preview: PlayerModel?
    @Published var error: String?

    private var editPlayer: SessionPlayer?
    private var poses: [Transform] = []

    init() throws {
        guard let device = MTLCreateSystemDefaultDevice() else { throw ViewerError.rendering("No Metal device") }
        stage = try ViewerStage(player: EmptyScenePlayer(device: device), device: device)
    }

    func newScene() throws {
        try replaceTable(Tabletop())
        preview = nil
    }

    func addTable() throws {
        guard !table.hasTable else { return }
        var changed = table
        changed.hasTable = true
        if let xy = changed.cube,
            abs(xy.x) < Tabletop.halfWidth + Tabletop.cubeHalf && abs(xy.y) < Tabletop.halfDepth + Tabletop.cubeHalf
        {
            // Lift an existing cube onto the new support, keeping its full footprint on the surface.
            let limit = SIMD2(Tabletop.halfWidth - Tabletop.cubeHalf, Tabletop.halfDepth - Tabletop.cubeHalf)
            changed.cube = simd_clamp(xy, -limit, limit)
            changed.cubeZ = Tabletop.tableHeight + Tabletop.cubeHalf
        }
        try replaceTable(changed)
    }

    func deleteSelectedCube() throws {
        guard selected, preview == nil else { return }
        var changed = table
        changed.cube = nil
        try replaceTable(changed)
    }

    func addRobot(_ url: URL) throws {
        var options = MJCFImporter.Options()
        options.groundIfMissing = false
        options.base = .fixed
        var changed = table
        changed.robot = try MJCFImporter(options: options).load(url).scene
        try replaceTable(changed)
    }

    func addCube() throws {
        guard table.cube == nil else { return }
        var changed = table
        changed.cube = SIMD2(0.15, -0.10)
        changed.cubeZ = (table.hasTable ? Tabletop.tableHeight : 0) + Tabletop.cubeHalf
        try replaceTable(changed)
    }

    private func editPlayer(for table: Tabletop) throws -> SessionPlayer {
        let content = try SimulationContent.description(table.description)
        let session = try SimulationSession(content: content, backend: .metal)
        let device = stage.renderer.device
        let render = try RenderScene(
            device: device, visuals: content.visuals,
            worlds: 1, poses: session.bodyPoses(), textures: stage.textures)
        return SessionPlayer(session: session, renderScene: render, playing: false)
    }

    private func replaceTable(_ changed: Tabletop) throws {
        if changed.isEmpty {
            try stage.replace(player: EmptyScenePlayer(device: stage.renderer.device, textures: stage.textures))
            stage.resetCamera()
            editPlayer = nil
            poses = []
            table = changed
            selected = false
            return
        }
        let replacement = try editPlayer(for: changed)
        try stage.replace(player: replacement)
        if changed.hasTable != table.hasTable { stage.resetCamera() }
        editPlayer = replacement
        poses = replacement.session.bodyPoses()
        table = changed
        selected = false
    }

    func click(_ ray: PointerRay) throws {
        guard preview == nil, let cube = table.cubeBody, let editPlayer else { return }
        let render = editPlayer.renderScene
        let indices = editPlayer.session.content.solverBodyOfDescriptionBody
        let hit = render.visuals.pick(
            origin: ray.origin, direction: ray.direction, poses: poses,
            offsets: render.worldOffsets, accepts: { _, _ in true })
        let cubeBody = indices[cube]
        let offset = render.worldOffsets[0]
        if hit?.body == cubeBody {
            selected.toggle()
            return
        }
        guard selected else { return }

        let point: SIMD3<Double>
        if let tableBody = table.tableBody, let hit, hit.body == indices[tableBody],
            let xy = table.placement(at: hit.point)
        {
            point = SIMD3(xy.x, xy.y, Tabletop.tableHeight + Tabletop.cubeHalf)
        } else if hit == nil, ray.direction.z < -1e-6 {
            let origin = ray.origin - offset
            let distance = -origin.z / ray.direction.z
            guard distance >= 0 else { return }
            let surface = origin + distance * ray.direction
            if table.hasTable, abs(Double(surface.x)) < Tabletop.halfWidth + Tabletop.cubeHalf,
                abs(Double(surface.y)) < Tabletop.halfDepth + Tabletop.cubeHalf
            {
                return
            }
            point = SIMD3(Double(surface.x), Double(surface.y), Tabletop.cubeHalf)
        } else {
            return
        }
        var updated = poses
        updated[cubeBody].position = SIMD3<Float>(point)
        try render.update(poses: updated)
        poses = updated
        table.cube = SIMD2(point.x, point.y)
        table.cubeZ = point.z
        selected = false
    }

    func togglePreview() throws {
        guard let editPlayer else { return }
        if preview == nil {
            let content = try SimulationContent.description(table.description)
            let playback = try ConcurrentSessionPlayer.make(
                content, settings: SimulationSettings(content: content, backend: .metal),
                playing: true, speed: 1, textures: stage.textures)
            try stage.replace(player: playback)
            preview = PlayerModel(stage: stage)
        } else {
            try stage.replace(player: editPlayer)
            preview = nil
        }
        selected = false
    }

    /// Also release the preview's simulation thread when closing the editor window during playback.
    func stopPreview() {
        preview?.stage.player.stop()
        preview = nil
    }
}
