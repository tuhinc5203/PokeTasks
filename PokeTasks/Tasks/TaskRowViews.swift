import SwiftUI
import AppKit
import UniformTypeIdentifiers

extension UTType {
    static let pokeTasksSubtask = UTType(exportedAs: "com.poketasks.subtask")
}

/// What a dragged subtask carries: enough to find it again on drop. Declared as an exported
/// type in `PokeTasks/Info.plist` so only this app's subtask drags match it (dropping one into
/// a text field does nothing).
struct SubtaskDragRef: Codable, Transferable {
    let taskID: UUID
    let subtaskID: UUID

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .pokeTasksSubtask)
    }
}

struct TaskRowView: View {
    let task: PetTask
    let onToggle: () -> Void
    let onDelete: () -> Void
    let onRename: (String) -> Void
    let onAddSubtask: (String) -> Void
    let onToggleSubtask: (Subtask) -> Void
    let onDeleteSubtask: (Subtask) -> Void
    let onRenameSubtask: (Subtask, String) -> Void
    let onMoveSubtask: (_ dragged: UUID, _ target: UUID) -> Void

    @State private var isEditing = false
    @State private var editedTitle = ""
    @State private var isAddingSubtask = false
    @State private var newSubtaskText = ""
    @State private var isExpanded = true
    @FocusState private var isNewSubtaskFieldFocused: Bool
    @FocusState private var isTitleFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Button(action: onToggle) {
                    Image(systemName: task.isCompleted ? "checkmark.square" : "square")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

                if isEditing {
                    TextField("", text: $editedTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13))
                        .focused($isTitleFieldFocused)
                        .onSubmit(commitRename)
                        .onExitCommand { isEditing = false }
                } else {
                    Text(task.title)
                        .strikethrough(task.isCompleted)
                        .foregroundStyle(task.isCompleted ? .secondary : .primary)
                        .font(.system(size: 13))
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                if !task.subtasks.isEmpty {
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            isExpanded.toggle()
                        }
                        if !isExpanded { cancelNewSubtask() }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.tertiary)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onDelete) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
            .contentShape(Rectangle())
            .contextMenu {
                Button {
                    editedTitle = task.title
                    isEditing = true
                    isTitleFieldFocused = true
                } label: {
                    Label("Edit", systemImage: "pencil")
                }

                Button {
                    isExpanded = true
                    isAddingSubtask = true
                    isNewSubtaskFieldFocused = true
                } label: {
                    Label("Add Subtask", systemImage: "plus")
                }
            }

            if isExpanded && (!task.subtasks.isEmpty || isAddingSubtask) {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(task.subtasks) { subtask in
                        SubtaskRowView(
                            subtask: subtask,
                            taskID: task.id,
                            onToggle: { onToggleSubtask(subtask) },
                            onDelete: { onDeleteSubtask(subtask) },
                            onRename: { onRenameSubtask(subtask, $0) },
                            onDropDragged: { onMoveSubtask($0, subtask.id) }
                        )
                    }

                    if isAddingSubtask {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundStyle(.tertiary)

                            TextField("New subtask…", text: $newSubtaskText)
                                .textFieldStyle(.plain)
                                .font(.system(size: 11))
                                .focused($isNewSubtaskFieldFocused)
                                .onSubmit(commitNewSubtask)
                                .onExitCommand(perform: cancelNewSubtask)
                                .onAppear { isNewSubtaskFieldFocused = true }
                                .onChange(of: isNewSubtaskFieldFocused) { _, isFocused in
                                    if !isFocused && newSubtaskText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        cancelNewSubtask()
                                    }
                                }

                            Spacer(minLength: 0)

                            Button(action: cancelNewSubtask) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 8, weight: .semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.leading, 22)
            }
        }
    }

    private func commitRename() {
        onRename(editedTitle)
        isEditing = false
    }

    private func commitNewSubtask() {
        onAddSubtask(newSubtaskText)
        newSubtaskText = ""
        isAddingSubtask = false
    }

    private func cancelNewSubtask() {
        newSubtaskText = ""
        isAddingSubtask = false
    }
}

/// A `List` row has a single context menu for the whole row, so a `.contextMenu` on a subtask is
/// shadowed by its task's own menu (right-clicking a subtask offered "Edit" for the *task*).
/// This overlay claims right-clicks only (taps, drags and hovering still reach the row beneath)
/// and pops its own menu instead.
struct RowContextMenu: NSViewRepresentable {
    struct Item {
        let title: String
        let systemImage: String
        let action: () -> Void
    }

    let items: [Item]

    func makeNSView(context: Context) -> RightClickMenuView { RightClickMenuView() }
    func updateNSView(_ view: RightClickMenuView, context: Context) { view.items = items }
}

final class RightClickMenuView: NSView {
    var items: [RowContextMenu.Item] = []
    private var targets: [MenuActionTarget] = []

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let event = NSApp.currentEvent else { return nil }
        let isSecondaryClick = event.type == .rightMouseDown
            || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
        return isSecondaryClick ? super.hitTest(point) : nil
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        guard !items.isEmpty else { return nil }
        targets = items.map { MenuActionTarget($0.action) }
        let menu = NSMenu()
        for (item, target) in zip(items, targets) {
            let menuItem = NSMenuItem(title: item.title, action: #selector(MenuActionTarget.run), keyEquivalent: "")
            menuItem.target = target
            menuItem.image = NSImage(systemSymbolName: item.systemImage, accessibilityDescription: nil)
            menu.addItem(menuItem)
        }
        return menu
    }
}

final class MenuActionTarget: NSObject {
    private let action: () -> Void
    init(_ action: @escaping () -> Void) { self.action = action }
    @objc func run() { action() }
}

struct SubtaskRowView: View {
    let subtask: Subtask
    let taskID: UUID
    let onToggle: () -> Void
    let onDelete: () -> Void
    let onRename: (String) -> Void
    let onDropDragged: (_ draggedSubtaskID: UUID) -> Void

    @State private var isEditing = false
    @State private var editedTitle = ""
    @State private var isDropTargeted = false
    @FocusState private var isTitleFieldFocused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onToggle) {
                Image(systemName: subtask.isCompleted ? "checkmark.square" : "square")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)

            if isEditing {
                TextField("", text: $editedTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11))
                    .focused($isTitleFieldFocused)
                    .onAppear { isTitleFieldFocused = true }
                    .onSubmit(commitRename)
                    .onExitCommand { isEditing = false }
            } else {
                Text(subtask.title)
                    .strikethrough(subtask.isCompleted)
                    .foregroundStyle(subtask.isCompleted ? .secondary : .primary)
                    .font(.system(size: 11))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .draggable(SubtaskDragRef(taskID: taskID, subtaskID: subtask.id))
            }

            Spacer(minLength: 0)

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 1)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.accentColor.opacity(isDropTargeted ? 0.2 : 0))
        )
        .contentShape(Rectangle())
        .overlay(
            RowContextMenu(items: [
                .init(title: "Edit", systemImage: "pencil") {
                    editedTitle = subtask.title
                    isEditing = true
                }
            ])
        )
        .dropDestination(for: SubtaskDragRef.self) { items, _ in
            // Reordering only happens inside one task; a subtask dragged from elsewhere is ignored.
            guard let item = items.first, item.taskID == taskID else { return false }
            onDropDragged(item.subtaskID)
            return true
        } isTargeted: { isDropTargeted = $0 }
    }

    private func commitRename() {
        onRename(editedTitle)
        isEditing = false
    }
}

struct NewTaskRowView: View {
    @Binding var text: String
    let onCommit: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "square")
                .foregroundStyle(.tertiary)

            TextField("Add a task…", text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .onSubmit(onCommit)
        }
    }
}
