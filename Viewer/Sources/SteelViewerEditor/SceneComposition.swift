// SPDX-FileCopyrightText: Copyright (c) 2026 Skild AI and the Steel contributors
// SPDX-License-Identifier: Apache-2.0

import Scene
import simd

extension SceneDescription.Shape {
    var isEditorFloor: Bool {
        body == nil && geometry == .plane && abs(pose.position.z) < 1e-9
            && simd_distance(pose.rotation.act(SIMD3(0, 0, 1)), SIMD3(0, 0, 1)) < 1e-9
    }
}

extension SceneDescription {
    /// Give world-attached props a fixed body so picking them identifies their imported instance.
    func withOwnedWorldGeometry() -> Self {
        guard
            shapes.contains(where: { $0.body == nil && !$0.isEditorFloor && $0.geometry != .plane })
                || visuals.contains(where: { $0.body == nil })
        else { return self }
        var copy = self
        let anchor = copy.bodies.count
        copy.bodies.append(.init(name: name, mass: 1, principalInertia: .one))
        copy.joints.append(.fixed("World geometry mount", parent: nil, child: anchor, parentFrame: .identity))
        for i in copy.shapes.indices where copy.shapes[i].body == nil && copy.shapes[i].geometry != .plane {
            copy.shapes[i].body = anchor
        }
        for i in copy.visuals.indices where copy.visuals[i].body == nil { copy.visuals[i].body = anchor }
        return copy
    }

    /// Compose single-world assets. The shared editor floor is always shape zero.
    mutating func appendInstance(_ asset: Self, at offset: SIMD3<Double>) {
        let bodyStart = bodies.count, jointStart = joints.count
        let articulationStart = (joints.compactMap(\.sourceArticulation).max() ?? -1) + 1
        for var body in asset.bodies {
            body.passthrough?.pose.position += offset
            bodies.append(body)
        }
        for var joint in asset.joints {
            if let parent = joint.parent {
                joint.parent = parent + bodyStart
            } else if joint.kind == .free && !joint.isLoopClosure {
                var q = joint.position ?? joint.kind.neutralCoordinates
                for axis in 0..<3 { q[axis] += offset[axis] }
                joint.position = q
            } else {
                joint.parentFrame.position += offset
            }
            joint.child += bodyStart
            joint.mimic?.leader += jointStart
            if let group = joint.sourceArticulation, group >= 0 { joint.sourceArticulation = group + articulationStart }
            joints.append(joint)
        }
        for var constraint in asset.mimicConstraints {
            constraint.follower += jointStart
            constraint.relationship.leader += jointStart
            mimicConstraints.append(constraint)
        }
        importedEqualities.append(contentsOf: asset.importedEqualities)
        var shapeMap: [Int] = []
        for var shape in asset.shapes {
            if shape.isEditorFloor {
                shapeMap.append(0)
                continue
            }
            if let body = shape.body { shape.body = body + bodyStart } else { shape.pose.position += offset }
            shapeMap.append(shapes.count)
            shapes.append(shape)
        }
        for pair in asset.excludedShapePairs {
            let a = shapeMap[pair.a], b = shapeMap[pair.b]
            if a != b { excludedShapePairs.append(.init(a, b)) }
        }
        for var visual in asset.visuals {
            if let body = visual.body { visual.body = body + bodyStart } else { visual.pose.position += offset }
            visuals.append(visual)
        }
        for var actuator in asset.actuators {
            actuator.joint += jointStart
            actuators.append(actuator)
        }
    }
}
