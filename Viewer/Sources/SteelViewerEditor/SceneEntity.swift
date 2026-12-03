// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Foundation
import Scene

struct SceneEntity: Identifiable {
    enum Kind { case table, robot, object }

    let id = UUID()
    let kind: Kind
    let name: String
    let halfFootprint: SIMD2<Double>
    let model: SceneDescription
    var position: SIMD3<Double>
    var support: UUID?
}

extension SceneDescription {
    static var worktable: Self {
        var scene = Self(name: "Worktable")
        let top = SIMD3(EditorScene.halfWidth, EditorScene.halfDepth, 0.012)
        scene.bodies.append(.box(name: "Worktable", mass: 10, halfExtents: top))
        scene.joints.append(
            .fixed(
                "Worktable mount", parent: nil, child: 0, parentFrame: .translation(0, 0, EditorScene.tableHeight))
        )
        func addBox(_ name: String, _ center: SIMD3<Double>, _ half: SIMD3<Double>, _ color: SIMD3<Double>) {
            var shape = SceneDescription.Shape(
                name: name, body: 0, pose: .init(position: center),
                geometry: .box(halfExtents: half))
            shape.color = color
            scene.shapes.append(shape)
        }
        addBox("Tabletop", SIMD3(0, 0, -top.z), top, SIMD3(0.65, 0.45, 0.29))
        for x in [-0.34, 0.34] {
            for y in [-0.22, 0.22] {
                addBox("Leg", SIMD3(x, y, -0.162), SIMD3(0.014, 0.014, 0.138), SIMD3(0.30, 0.32, 0.35))
            }
        }
        return scene
    }

    static var editorCube: Self {
        var scene = Self(name: "Cube")
        let half = SIMD3<Double>(repeating: EditorScene.cubeHalf)
        scene.bodies.append(.box(name: "Cube", mass: 0.02, halfExtents: half))
        scene.joints.append(.free("Cube root", child: 0, pose: .translation(0, 0, EditorScene.cubeHalf)))
        var shape = SceneDescription.Shape(name: "Cube", body: 0, geometry: .box(halfExtents: half))
        shape.color = SIMD3(0.95, 0.18, 0.08)
        scene.shapes.append(shape)
        return scene
    }
}
