import AppKit
import Testing

@testable import RFUI

extension UISerial {
    /// AppKit makes new disclosure triangles on every reload and keeps the old ones forever;
    /// the list view and sidebar hand them back out instead.
    @MainActor
    @Suite(.serialized) final class RecyclingOutlineViewTests {
        final class Item: NSObject { let kids: [Item]; init(_ kids: [Item] = []) { self.kids = kids } }
        final class Source: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
            let roots = (0..<20).map { _ in Item([Item()]) }
            func outlineView(_ o: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int { (item as? Item)?.kids.count ?? roots.count }
            func outlineView(_ o: NSOutlineView, child index: Int, ofItem item: Any?) -> Any { (item as? Item)?.kids[index] ?? roots[index] }
            func outlineView(_ o: NSOutlineView, isItemExpandable item: Any) -> Bool { !(item as! Item).kids.isEmpty }
            func outlineView(_ o: NSOutlineView, viewFor column: NSTableColumn?, item: Any) -> NSView? {
                o.makeView(withIdentifier: .init("c"), owner: nil) ?? {
                    let t = NSTextField(labelWithString: "x"); t.identifier = .init("c"); return t
                }()
            }
        }

        @Test func reloadsReuseTheTriangles() throws {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
            let outline = RecyclingOutlineView()
            let column = NSTableColumn(identifier: .init("c"))
            outline.addTableColumn(column)
            outline.outlineTableColumn = column
            let source = Source()
            outline.dataSource = source
            outline.delegate = source
            let scroll = NSScrollView(frame: window.contentView!.bounds)
            scroll.documentView = outline
            window.contentView = scroll
            outline.frame = scroll.contentView.bounds
            for _ in 0..<200 {
                outline.reloadData()
                outline.layoutSubtreeIfNeeded()
            }
            #expect(outline.trianglesMade > 0)
            #expect(outline.trianglesMade <= 2 * source.roots.count)

            // A reused triangle still works: clicking it expands its row, and again collapses it.
            func triangle(_ row: Int) -> NSButton? {
                var views = outline.rowView(atRow: row, makeIfNecessary: true).map { [$0 as NSView] } ?? []
                while !views.isEmpty {
                    let v = views.removeFirst()
                    if let b = v as? NSButton, b.identifier == NSOutlineView.disclosureButtonIdentifier { return b }
                    views += v.subviews
                }
                return nil
            }
            let button = try #require(triangle(3))
            button.performClick(nil)
            #expect(outline.isItemExpanded(source.roots[3]))
            outline.layoutSubtreeIfNeeded()
            let again = try #require(triangle(3))
            again.performClick(nil)
            #expect(!outline.isItemExpanded(source.roots[3]))
        }
    }
}
