import AppKit
import SwiftUI

// Lyrify
//   Lyrify                      the app
//   APP_SNAPSHOT=<dir> Lyrify   save a PNG of the bar in every state, light and dark, then quit
//   Lyrify --selftest           run the self-test and quit with 0 or 1 (tools/verify/selftest.sh)

@main
struct LyrifyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(controller: AppController.shared)
        } label: {
            let status = AppController.shared.session.menuBarStatus
            Image(systemName: status.symbol)
                .accessibilityLabel("Lyrify")
                .accessibilityValue(status.text)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        if SelfTest.requested {
            SelfTest.run()
        } else if Snapshot.requested {
            Snapshot.run()
        } else {
            AppController.shared.start()
        }
    }

    /// The self-test's result becomes the exit code, after a normal quit.
    func applicationWillTerminate(_ notification: Notification) {
        if SelfTest.requested { exit(SelfTest.exitCode) }
    }
}
