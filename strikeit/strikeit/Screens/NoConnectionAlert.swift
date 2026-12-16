import SwiftUI
import UIKit

extension View {
    /// Shows the no-connection message over whatever is on screen, sheets and other alerts included.
    func noConnectionAlert(_ model: NoConnectionModel) -> some View {
        background(NoConnectionAlert(model: model, showing: model.showing))
    }
}

/// A plain system alert in a window of its own: SwiftUI's `alert` can't appear while a sheet covers
/// the view it belongs to. Wording is a placeholder until it is designed (tasks.md Milestone 7).
private struct NoConnectionAlert: UIViewRepresentable {
    let model: NoConnectionModel
    let showing: Int?

    func makeUIView(context: Context) -> Anchor {
        Anchor()
    }

    func updateUIView(_ anchor: Anchor, context: Context) {
        anchor.model = model
        anchor.showing = showing
        anchor.update()
    }

    static func dismantleUIView(_ anchor: Anchor, coordinator: ()) {
        anchor.close()
    }

    /// An empty view that says which scene to put the alert's window in.
    final class Anchor: UIView {
        var model: NoConnectionModel?
        var showing: Int?
        private var alertWindow: UIWindow?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            update()
        }

        func update() {
            guard showing != nil else { return close() }
            guard alertWindow == nil, let scene = window?.windowScene else { return }
            let alert = UIAlertController(
                title: "Can't reach Apple Maps",
                message: "Check your connection and try again.",
                preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Not now", style: .cancel) { [weak self] _ in
                self?.close()
                self?.model?.notNow()
            })
            let retry = UIAlertAction(title: "Retry", style: .default) { [weak self] _ in
                self?.close()
                self?.model?.retry()
            }
            alert.addAction(retry)
            alert.preferredAction = retry

            let overlay = UIWindow(windowScene: scene)
            overlay.windowLevel = .alert + 1
            overlay.rootViewController = UIViewController()
            overlay.makeKeyAndVisible()
            alertWindow = overlay
            overlay.rootViewController?.present(alert, animated: true)
        }

        func close() {
            alertWindow?.isHidden = true
            alertWindow = nil
        }
    }
}
