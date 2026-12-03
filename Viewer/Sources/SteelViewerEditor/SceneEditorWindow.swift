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
        let catalog = try EditorCatalog(suggestedRobot: suggestedRobot)
        ViewerWindow.run(title: "Scene Editor — steel-viewer") { _ in
            EditorView(editor: editor, catalog: catalog)
        }
        editor.stopPreview()
    }
}

struct EditorView: View {
    @ObservedObject var editor: SceneEditor
    @ViewState var catalog: EditorCatalog
    @ViewState private var confirmsNewScene = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("New Scene") { confirmsNewScene = true }
                    .keyboardShortcut("n", modifiers: .command)
                    .disabled(editor.scene.isEmpty)
                if editor.preview == nil {
                    Menu("Add Robot") {
                        ForEach(catalog.robots) { robot in
                            Button(robot.name) { attempt { try editor.addRobot(robot.url, name: robot.name) } }
                        }
                        Divider()
                        Button("Import MJCF…") { importRobot() }
                    }
                    .fixedSize()
                    Menu("Add Object") {
                        ForEach(EditorCatalog.objects) { object in
                            Button(object.name) { attempt { try editor.addObject(object) } }
                        }
                    }
                    .fixedSize()
                    Divider().frame(height: 16)
                    Button("Delete", systemImage: "trash") { deleteSelection() }
                        .keyboardShortcut(.delete, modifiers: [])
                        .disabled(editor.selectedID == nil)
                }
                Spacer()
                Button(editor.preview == nil ? "Play" : "Return to Edit") { attempt { try editor.togglePreview() } }
                    .disabled(editor.scene.isEmpty)
            }
            .padding(10)
            Divider()
            if let preview = editor.preview {
                ViewerView(model: preview)
            } else {
                HStack(spacing: 0) {
                    if !editor.scene.isEmpty {
                        List(selection: Binding(get: { editor.selectedID }, set: { editor.select($0) })) {
                            Section("Scene") {
                                ForEach(editor.scene.entities) { item in
                                    Text(item.name).tag(item.id)
                                }
                            }
                        }
                        .accessibilityLabel("Scene items")
                        .listStyle(.sidebar)
                        .frame(width: 170)
                        .onDeleteCommand(perform: deleteSelection)
                        Divider()
                    }
                    ViewerCanvas(stage: editor.stage, onDelete: editor.selectedID == nil ? nil : deleteSelection) {
                        ray in attempt { try editor.click(ray) }
                    }
                    .overlay(alignment: .bottom) {
                        if let name = editor.selectedName {
                            Text("\(name) selected. Click a surface to place, or click it again to deselect.")
                                .padding(8).background(.regularMaterial, in: Capsule()).padding(10)
                                .allowsHitTesting(false)
                        }
                    }
                }
            }
        }
        .frame(minWidth: 680, minHeight: 460)
        .confirmationDialog(
            "Discard this scene and start a new one?", isPresented: $confirmsNewScene, titleVisibility: .visible
        ) {
            Button("Discard and Start New Scene", role: .destructive) { attempt { try editor.newScene() } }
            Button("Cancel", role: .cancel) {}
        }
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

    private func deleteSelection() {
        attempt { try editor.deleteSelection() }
    }

    private func importRobot() {
        let panel = NSOpenPanel()
        panel.title = "Import a fixed-base MJCF robot"
        panel.allowedContentTypes = [.xml]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt {
            let robot = EditorCatalog.Robot(file: url)
            try editor.addRobot(url, name: robot.name)
            catalog.remember(robot)
        }
    }
}
