import AppKit
import KeyboardShortcuts
import LyrifyKit
import SwiftUI

struct MenuContent: View {
    let controller: AppController

    var body: some View {
        Button(controller.bar.barVisible ? "Hide Lyrics" : "Show Lyrics") { controller.bar.toggleBar() }
            .globalKeyboardShortcut(.toggleLyrics)
        Toggle("Lock Position", isOn: Binding(get: { controller.bar.locked }, set: { controller.bar.locked = $0 }))
        Toggle("Click-Through", isOn: Binding(get: { controller.bar.clickThrough }, set: { controller.bar.clickThrough = $0 }))
        Divider()
        Button("Show Lyrics Earlier") { controller.session.nudgeTiming(by: Timings.step) }
            .disabled(!controller.session.canAdjustTiming)
        Button("Show Lyrics Later") { controller.session.nudgeTiming(by: -Timings.step) }
            .disabled(!controller.session.canAdjustTiming)
        Button(controller.session.timing == 0 ? "Reset Timing" : "Reset Timing (\(Timings.label(controller.session.timing)))") { controller.session.resetTiming() }
            .disabled(!controller.session.canAdjustTiming || controller.session.timing == 0)
        Divider()
        Button("Welcome to Lyrify") { controller.openWelcome() }
        Button("Settings…") { controller.bar.openSettings() }
            .keyboardShortcut(",")
        Button("Quit Lyrify") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
