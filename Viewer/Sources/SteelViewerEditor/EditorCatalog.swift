// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Foundation
import SteelViewer

struct EditorCatalog {
    struct Robot: Identifiable {
        let name: String
        let url: URL
        var id: URL { url.standardizedFileURL }

        init(name: String, url: URL) {
            self.name = name
            self.url = url
        }

        init(file: URL) {
            self.init(name: file.deletingPathExtension().lastPathComponent, url: file)
        }
    }

    struct Object: Identifiable {
        let name: String
        let insert: (inout EditorScene) -> UUID
        var id: String { name }
    }

    static let table = Object(name: "Table", insert: { $0.addTable() })
    static let cube = Object(name: "Cube", insert: { $0.addCube() })
    static let objects = [table, cube]

    private(set) var robots: [Robot]

    init(suggestedRobot: URL? = nil) throws {
        struct Entry: Decodable {
            let name: String
            let file: String
        }
        guard let index = Bundle.module.url(forResource: "catalog", withExtension: "json", subdirectory: "Robots")
        else {
            throw ViewerError.rendering("The bundled robot catalog is missing.")
        }
        let entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: index))
        robots = entries.map {
            Robot(name: $0.name, url: index.deletingLastPathComponent().appendingPathComponent($0.file))
        }
        if let suggestedRobot { remember(Robot(file: suggestedRobot)) }
    }

    mutating func remember(_ robot: Robot) {
        if !robots.contains(where: { $0.id == robot.id }) { robots.append(robot) }
    }
}
