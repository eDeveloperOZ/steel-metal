// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Scene

/// The editable objects share one floor at z = 0.
struct Tabletop {
    static let halfWidth = 0.38, halfDepth = 0.26
    static let cubeHalf = 0.015
    var hasTable = false
    static let tableHeight = 0.30
    var robot: SceneDescription?
    var cube: SIMD2<Double>?
    var cubeZ = cubeHalf
    var isEmpty: Bool { !hasTable && robot == nil && cube == nil }
    var tableBody: Int? { hasTable ? robot?.bodies.count ?? 0 : nil }
    var cubeBody: Int? { cube == nil ? nil : (robot?.bodies.count ?? 0) + (hasTable ? 1 : 0) }

    /// Only accept the upper face, and keep the entire cube on the tabletop.
    func placement(at point: SIMD3<Float>) -> SIMD2<Double>? {
        guard hasTable, abs(Double(point.z) - Self.tableHeight) < 1e-5,
            abs(Double(point.x)) <= Self.halfWidth - Self.cubeHalf,
            abs(Double(point.y)) <= Self.halfDepth - Self.cubeHalf
        else { return nil }
        return SIMD2(Double(point.x), Double(point.y))
    }

    var description: SceneDescription {
        var scene = robot ?? SceneDescription(name: "Untitled Scene")
        if hasTable {
            for index in scene.joints.indices where scene.joints[index].parent == nil {
                scene.joints[index].parentFrame.position.z += Self.tableHeight
            }
            for index in scene.shapes.indices
            where scene.shapes[index].body == nil && scene.shapes[index].geometry != .plane {
                scene.shapes[index].pose.position.z += Self.tableHeight
            }
            for index in scene.visuals.indices where scene.visuals[index].body == nil {
                scene.visuals[index].pose.position.z += Self.tableHeight
            }
        }
        if !scene.shapes.contains(where: { $0.body == nil && $0.geometry == .plane && $0.pose.isIdentity }) {
            scene.shapes.append(.ground())
        }
        if let tableBody {
            let top = SIMD3(Self.halfWidth, Self.halfDepth, 0.012)
            scene.bodies.append(.box(name: "Worktable", mass: 10, halfExtents: top))
            scene.joints.append(
                .fixed(
                    "Worktable mount", parent: nil, child: tableBody, parentFrame: .translation(0, 0, Self.tableHeight))
            )
            func addBox(_ name: String, _ center: SIMD3<Double>, _ half: SIMD3<Double>, _ color: SIMD3<Double>) {
                var shape = SceneDescription.Shape(
                    name: name, body: tableBody, pose: .init(position: center),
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
        }
        if let cube, let body = cubeBody {
            let half = SIMD3<Double>(repeating: Self.cubeHalf)
            scene.bodies.append(.box(name: "Cube", mass: 0.02, halfExtents: half))
            scene.joints.append(.free("Cube root", child: body, pose: .translation(cube.x, cube.y, cubeZ)))
            var shape = SceneDescription.Shape(name: "Cube", body: body, geometry: .box(halfExtents: half))
            shape.color = SIMD3(0.95, 0.18, 0.08)
            scene.shapes.append(shape)
        }
        let height = hasTable ? Self.tableHeight : 0
        scene.camera = .init(eye: SIMD3(0.62, -0.84, 0.58 + height), target: SIMD3(0, 0, 0.055 + height))
        return scene
    }
}
