// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Foundation
import SteelViewer
@testable import SteelViewerEditor
import XCTest

final class EditorPlacementTests: XCTestCase {
    func testClickSelectionCancellationAndPlacement() async throws {
        try await MainActor.run {
            let editor = try SceneEditor()
            XCTAssertTrue(editor.table.isEmpty)
            XCTAssertTrue(editor.stage.player.renderScene.visuals.showsGround)
            XCTAssertTrue(editor.table.description.bodies.isEmpty)
            try editor.addTable()
            try editor.addCube()
            let initial = try XCTUnwrap(editor.table.cube)
            @MainActor func click(_ xy: SIMD2<Double>) throws {
                let eye = SIMD3(Float(xy.x), Float(xy.y), 1)
                try editor.click(
                    PointerRay(origin: eye, direction: SIMD3(0, 0, -1), eye: eye, forward: SIMD3(0, 0, -1)))
            }
            try click(initial)
            XCTAssertTrue(editor.selected)
            try click(initial)
            XCTAssertFalse(editor.selected)
            XCTAssertEqual(editor.table.cube, initial)
            try click(initial)
            try click(SIMD2(0.379, 0))  // The cube would overhang the edge.
            XCTAssertTrue(editor.selected)
            XCTAssertEqual(editor.table.cube, initial)
            let destination = SIMD2(-0.125, 0.125)
            try click(destination)
            XCTAssertFalse(editor.selected)
            XCTAssertEqual(editor.table.cube, destination)
            try click(initial)
            XCTAssertFalse(editor.selected)
            try click(destination)
            XCTAssertTrue(editor.selected)
            try editor.togglePreview()
            try XCTUnwrap(editor.preview).stage.player.advance(wallSeconds: 1.0 / 60)
            XCTAssertNil(editor.stage.player.status.error)
            try editor.togglePreview()
            XCTAssertFalse(editor.selected)
            try click(destination)
            XCTAssertTrue(editor.selected)
            try editor.deleteSelectedCube()
            XCTAssertNil(editor.table.cube)
            XCTAssertTrue(editor.table.hasTable)
            try editor.addCube()
            XCTAssertEqual(editor.table.cube, initial)
            try editor.newScene()
            XCTAssertTrue(editor.table.isEmpty)
            XCTAssertTrue(editor.stage.player.renderScene.visuals.showsGround)
        }
    }

    func testGroundPlacementAndDeletingLastCube() async throws {
        try await MainActor.run {
            let editor = try SceneEditor()
            try editor.addCube()
            let initial = try XCTUnwrap(editor.table.cube)
            @MainActor func click(_ xy: SIMD2<Double>) throws {
                let eye = SIMD3(Float(xy.x), Float(xy.y), 1)
                try editor.click(
                    PointerRay(origin: eye, direction: SIMD3(0, 0, -1), eye: eye, forward: SIMD3(0, 0, -1)))
            }
            try editor.deleteSelectedCube()
            XCTAssertEqual(editor.table.cube, initial)
            try click(initial)
            let destination = SIMD2(-0.125, 0.25)
            try click(destination)
            XCTAssertEqual(editor.table.cube, destination)
            XCTAssertEqual(editor.table.cubeZ, Tabletop.cubeHalf)
            try click(destination)
            try editor.deleteSelectedCube()
            XCTAssertTrue(editor.table.isEmpty)
            XCTAssertTrue(editor.table.description.bodies.isEmpty)
            XCTAssertTrue(editor.stage.player.renderScene.visuals.showsGround)
            try editor.addCube()
            XCTAssertEqual(editor.table.cube, initial)
            try editor.addTable()
            XCTAssertEqual(editor.table.cube, initial)
            XCTAssertEqual(editor.table.cubeZ, Tabletop.tableHeight + Tabletop.cubeHalf)
        }
    }

}
