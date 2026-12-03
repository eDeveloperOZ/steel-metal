// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import AppKit
import SteelViewer
import SwiftUI
import UniformTypeIdentifiers

@MainActor
public enum SceneEditorWindow {
    public static func run(suggestedRobot: URL?) throws {
        let editor = try SceneEditor()
        ViewerWindow.run(title: "Tabletop Editor — steel-viewer") { _ in
            EditorView(editor: editor, suggestedRobot: suggestedRobot)
        }
    }
}

struct EditorView: View {
    @ObservedObject var editor: SceneEditor
    let suggestedRobot: URL?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if editor.preview == nil {
                    if let suggestedRobot, editor.table.robot == nil {
                        Button("Add " + suggestedRobot.deletingPathExtension().lastPathComponent) {
                            attempt { try editor.addRobot(suggestedRobot) }
                        }
                    }
                    Button(editor.table.robot == nil ? "Import Robot…" : "Replace Robot…") { importRobot() }
                    Button("Add Cube") { attempt { try editor.addCube() } }
                        .disabled(editor.table.cube != nil)
                }
                Spacer()
                Button(editor.preview == nil ? "Play" : "Return to Edit") { attempt { try editor.togglePreview() } }
            }
            .padding(10)
            Divider()
            if let preview = editor.preview {
                ViewerView(model: preview)
            } else {
                ViewerCanvas(stage: editor.stage) { ray in attempt { try editor.click(ray) } }
                    .overlay(alignment: .bottom) {
                        if editor.table.cube != nil {
                            Text(
                                editor.selected
                                    ? "Cube selected · Click the tabletop to place it, or click the cube to deselect."
                                    : "Click the cube to select it."
                            )
                            .padding(8).background(.regularMaterial, in: Capsule()).padding(10)
                            .allowsHitTesting(false)
                        }
                    }
            }
        }
        .frame(minWidth: 700, minHeight: 460)
        .alert(
            "Scene editor", isPresented: Binding(get: { editor.error != nil }, set: { if !$0 { editor.error = nil } })
        ) {
            Button("OK") { editor.error = nil }
        } message: {
            Text(editor.error ?? "")
        }
    }

    private func attempt(_ operation: () throws -> Void) {
        do { try operation() } catch { editor.error = String(describing: error) }
    }

    private func importRobot() {
        let panel = NSOpenPanel()
        panel.title = "Import a fixed-base MJCF robot"
        panel.allowedContentTypes = [.xml]
        if let suggestedRobot { panel.directoryURL = suggestedRobot.deletingLastPathComponent() }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt { try editor.addRobot(url) }
    }
}
