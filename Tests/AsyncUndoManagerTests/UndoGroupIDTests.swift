import Foundation
import Testing
import AsyncUndoManager

@Suite(.serialized, .timeLimit(.minutes(1)))
@MainActor
struct UndoGroupIDTests {

    @Test("AsyncUndoManager: Adjacent entries with one group ID undo and redo together")
    func adjacentEntries() async {
        let fixture: UndoGroupIDFixture = UndoGroupIDFixture()
        let groupID: UUID = UUID()
        await fixture.append("First")
        await fixture.append("Second", groupID: groupID)
        await fixture.append("Third", groupID: groupID)
        #expect(fixture.manager.undoGroups.count == 2)

        await fixture.manager.undo()
        #expect(fixture.values == ["First"])
        #expect(fixture.manager.redoGroups.count == 1)
        await fixture.manager.redo()
        #expect(fixture.values == ["First", "Second", "Third"])
        #expect(fixture.manager.undoGroups.count == 2)
    }

    @Test("AsyncUndoManager: An entry between two group members keeps them separate")
    func separatedEntries() async {
        let fixture: UndoGroupIDFixture = UndoGroupIDFixture()
        let groupID: UUID = UUID()
        await fixture.append("First", groupID: groupID)
        await fixture.append("Second")
        await fixture.append("Third", groupID: groupID)
        #expect(fixture.manager.undoGroups.count == 3)
        await fixture.manager.undo()
        #expect(fixture.values == ["First", "Second"])
    }

    @Test("AsyncUndoManager: An open grouping takes precedence over a group ID")
    func openGrouping() async {
        let fixture: UndoGroupIDFixture = UndoGroupIDFixture()
        fixture.manager.beginUndoGrouping(named: "Group")
        await fixture.append("First")
        await fixture.append("Second", groupID: UUID())
        fixture.manager.endUndoGrouping()
        #expect(fixture.manager.undoGroups.map(\.name) == ["Group"])
        await fixture.manager.undo()
        #expect(fixture.values.isEmpty)
    }
}

@MainActor
private final class UndoGroupIDFixture {
    let manager: AsyncUndoManager = AsyncUndoManager()
    var values: [String] = []

    func append(_ value: String, groupID: UUID? = nil) async {
        values.append(value)
        await manager.registerUndoAttempt(named: value, groupID: groupID) { [self] in
            await remove(value)
            return true
        }
    }

    private func remove(_ value: String) async {
        values.removeAll { $0 == value }
        await manager.registerUndoAttempt(named: value) { [self] in
            await append(value)
            return true
        }
    }
}
