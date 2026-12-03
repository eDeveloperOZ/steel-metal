// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Assets
import Foundation
@testable import SteelViewerEditor
import XCTest

final class EditorCatalogTests: XCTestCase {
    func testBundledRobotsCanBeImportedFromTheirCatalogURLs() throws {
        let catalog = try EditorCatalog()
        XCTAssertFalse(catalog.robots.isEmpty)
        XCTAssertEqual(Set(catalog.robots.map(\.id)).count, catalog.robots.count)
        var options = MJCFImporter.Options()
        options.base = .fixed
        for robot in catalog.robots {
            let scene = try MJCFImporter(options: options).load(robot.url).scene
            XCTAssertFalse(scene.bodies.isEmpty, robot.name)
        }
    }

    func testRememberingTheSameLocalModelKeepsOneMenuEntry() throws {
        let file = URL(fileURLWithPath: "/models/arm.xml")
        var catalog = try EditorCatalog(suggestedRobot: file)
        let count = catalog.robots.count
        catalog.remember(.init(file: file))
        XCTAssertEqual(catalog.robots.count, count)
        XCTAssertEqual(catalog.robots.last?.url, file)
    }
}
