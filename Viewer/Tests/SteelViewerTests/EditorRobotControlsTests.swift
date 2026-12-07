// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Foundation
import Scene
import Solver
import SteelViewer
@testable import SteelViewerEditor
import XCTest

final class EditorRobotControlsTests: XCTestCase {
    func testCommandsReachOnlyTheSelectedInstance() throws {
        let robot = try XCTUnwrap(EditorCatalog().robots.first { $0.name == "Two-link arm" })
        var arm = try SceneEditor.importRobot(at: robot.url).scene
        let joint = try XCTUnwrap(arm.joints.firstIndex { $0.kind == .revolute })
        arm.joints[joint].dofs[0].drive = .init(stiffness: 20, damping: 1)
        arm.actuators = [.init(name: "Servo", joint: joint, kind: .position, controlRange: -0.4...0.4)]
        var scene = EditorScene()
        scene.addCube()
        scene.addRobot(arm)
        scene.addRobot(arm)
        let compiled = try SceneCompiler.compile(scene.description)
        let controls = RobotJointControls(scene: scene, compiled: compiled)
        XCTAssertEqual(controls.joints.count, 2)
        let first = controls.joints[0], second = controls.joints[1]
        XCTAssertNotEqual(first.id, second.id)
        controls.set(2, for: second)
        XCTAssertEqual(controls.target(first), 0)
        XCTAssertEqual(controls.target(second), 0.4)
        let content = try SimulationContent.description(scene.description) { _ in controls }
        let session = try SimulationSession(content: content, backend: .metal)
        try session.step(frames: 4)
        XCTAssertEqual(session.state.targetPos[first.id], 0)
        XCTAssertEqual(session.state.targetPos[second.id], 0.4, accuracy: 1e-6)
    }

    func testFloatingRobotStartsOnFloorRegardlessOfInsertionOrder() {
        let robot = SceneDescription.editorBox(half: .init(repeating: 0.05))
        for tableFirst in [true, false] {
            var scene = EditorScene()
            if tableFirst { scene.addTable() }
            let id = scene.addRobot(robot)
            if !tableFirst { scene.addTable() }
            XCTAssertEqual(scene.entity(id)?.position.z, 0)
            XCTAssertNil(scene.entity(id)?.support)
        }
    }
}
