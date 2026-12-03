// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Assets
import Metal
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

    private var editPlayer: SessionPlayer
    private var poses: [Transform]

    init() throws {
        let content = try SimulationContent.description(Tabletop().description)
        let session = try SimulationSession(content: content, backend: .metal)
        poses = session.bodyPoses()
        guard let device = MTLCreateSystemDefaultDevice() else { throw ViewerError.rendering("No Metal device") }
        let render = try RenderScene(device: device, visuals: content.visuals, worlds: 1, poses: poses)
        let player = SessionPlayer(session: session, renderScene: render, playing: false)
        editPlayer = player
        stage = try ViewerStage(player: player, device: device)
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
        try replaceTable(changed)
    }

    private func player(for table: Tabletop, playing: Bool) throws -> SessionPlayer {
        let content = try SimulationContent.description(table.description)
        let session = try SimulationSession(content: content, backend: .metal)
        let render = try RenderScene(
            device: stage.renderer.device, visuals: content.visuals,
            worlds: 1, poses: session.bodyPoses(), textures: stage.textures)
        return SessionPlayer(session: session, renderScene: render, playing: playing)
    }

    private func replaceTable(_ changed: Tabletop) throws {
        let replacement = try player(for: changed, playing: false)
        try stage.replace(player: replacement)
        editPlayer = replacement
        poses = replacement.session.bodyPoses()
        table = changed
        selected = false
    }

    func click(_ ray: PointerRay) throws {
        guard preview == nil, let cube = table.cubeBody else { return }
        let render = editPlayer.renderScene
        let indices = editPlayer.session.content.solverBodyOfDescriptionBody
        guard
            let hit = render.visuals.pick(
                origin: ray.origin, direction: ray.direction, poses: poses,
                offsets: render.worldOffsets, accepts: { _, _ in true })
        else { return }
        let cubeBody = indices[cube]
        if hit.body == cubeBody {
            selected.toggle()
        } else if selected, hit.body == indices[table.tableBody], let position = table.placement(at: hit.point) {
            var updated = poses
            updated[cubeBody].position = SIMD3(Float(position.x), Float(position.y), Float(Tabletop.cubeHalf))
            try render.update(poses: updated)
            poses = updated
            table.cube = position
            selected = false
        }
    }

    func togglePreview() throws {
        if preview == nil {
            let playback = try player(for: table, playing: true)
            try stage.replace(player: playback)
            preview = PlayerModel(stage: stage)
        } else {
            try stage.replace(player: editPlayer)
            preview = nil
        }
        selected = false
    }
}
