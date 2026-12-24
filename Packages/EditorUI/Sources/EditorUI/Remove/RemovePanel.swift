import SwiftUI

/// The remove tool's controls: what to do, how many things are gone, a warning for an area
/// that is too large, and Cancel while a removal is being worked out.
struct RemovePanel: View {
    let model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.removeSession.wasTooLarge {
                Label {
                    Text(
                        "This is too large to remove cleanly. Try cropping it out instead.",
                        bundle: .module)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
            } else {
                Text("Draw around what should disappear, or brush over it.", bundle: .module)
            }
            HStack {
                let count = model.history.current.removals.count
                if count > 0 {
                    Text("Objects removed: \(count)", bundle: .module)
                }
                Spacer()
                if model.isRemoving {
                    Button {
                        model.cancelRemoving()
                    } label: {
                        Text("Cancel", bundle: .module).frame(minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .font(.callout)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal)
    }
}
