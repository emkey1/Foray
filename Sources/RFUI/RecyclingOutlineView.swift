import AppKit

/// An outline view that reuses its disclosure triangles. AppKit makes new ones for the visible
/// expandable rows on every `reloadData` and never lets the old ones go (seen on macOS 27: each
/// lives on with its layer, gesture recognizer and observers), so a list view open on a busy
/// folder grew by gigabytes over days. The triangles a reload takes off their rows are handed back
/// out instead, so there are never more than the most rows ever showing at once.
class RecyclingOutlineView: NSOutlineView {
    private var triangles: [NSView] = []

    override func makeView(withIdentifier identifier: NSUserInterfaceItemIdentifier, owner: Any?) -> NSView? {
        guard identifier == NSOutlineView.disclosureButtonIdentifier || identifier == NSOutlineView.showHideButtonIdentifier else {
            return super.makeView(withIdentifier: identifier, owner: owner)
        }
        if let free = triangles.first(where: { $0.superview == nil && $0.identifier == identifier }) { return free }
        let made = super.makeView(withIdentifier: identifier, owner: owner)
        if let made { triangles.append(made) }
        return made
    }

    /// How many triangles it has made (tests).
    var trianglesMade: Int { triangles.count }
}
