import UIKit

/// Quietly warms the first draggable frame without touching list data,
/// content offsets or the active scroll session. The two short passes let
/// UIKit finish its own layout transaction, flush the layer tree and run the
/// caller's read-only runway warm-up before a finger reaches the display.
enum NativeScrollPrewarmer {
    private final class State: NSObject {
        var token = 0
        var pending = false
        var attempts = 0
        var completedFingerprint = ""
        var lastBoundsSize = CGSize.zero
        var runway: (() -> Void)?
    }

    private static let states =
        NSMapTable<UIScrollView, State>.weakToStrongObjects()

    static func schedule(_ scrollView: UIScrollView,
                         fingerprint: String,
                         runway: (() -> Void)? = nil,
                         force: Bool = false) {
        let state: State
        if let existing = states.object(forKey: scrollView) {
            state = existing
        } else {
            state = State()
            states.setObject(state, forKey: scrollView)
        }
        let boundsChanged = state.lastBoundsSize != scrollView.bounds.size
        if !force,
           !state.pending,
           state.completedFingerprint == fingerprint,
           !boundsChanged {
            return
        }
        state.token &+= 1
        let token = state.token
        state.pending = true
        state.attempts = 0
        state.completedFingerprint = fingerprint
        state.runway = runway
        scheduleAttempt(
            scrollView,
            state: state,
            token: token,
            delay: 0
        )
    }

    private static func scheduleAttempt(_ scrollView: UIScrollView,
                                        state: State,
                                        token: Int,
                                        delay: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            [weak scrollView, weak state] in
            guard let scrollView,
                  let state,
                  state.token == token else { return }
            let ready = scrollView.window != nil
                && scrollView.bounds.width > 1
                && scrollView.bounds.height > 1
                && !scrollView.isTracking
                && !scrollView.isDragging
                && !scrollView.isDecelerating
            guard ready else {
                if state.attempts < 5 {
                    state.attempts += 1
                    scheduleAttempt(
                        scrollView,
                        state: state,
                        token: token,
                        delay: 0.05
                    )
                } else {
                    state.pending = false
                    state.completedFingerprint = ""
                }
                return
            }

            warm(scrollView)
            if state.attempts == 0 {
                state.runway?()
                state.runway = nil
            }
            if state.attempts == 0 {
                state.attempts = 1
                scheduleAttempt(
                    scrollView,
                    state: state,
                    token: token,
                    delay: 0.05
                )
            } else {
                state.lastBoundsSize = scrollView.bounds.size
                state.pending = false
            }
        }
    }

    private static func warm(_ scrollView: UIScrollView) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setAnimationDuration(0)
        scrollView.layoutIfNeeded()
        if let table = scrollView as? UITableView {
            warm(table: table)
        } else if let collection = scrollView as? UICollectionView {
            warm(collection: collection)
        }
        scrollView.layer.displayIfNeeded()
        CATransaction.commit()
        CATransaction.flush()
    }

    private static func warm(table: UITableView) {
        for cell in table.visibleCells {
            warm(cell)
        }
    }

    private static func warm(collection: UICollectionView) {
        for cell in collection.visibleCells {
            warm(cell)
        }
    }

    private static func warm(_ cell: UICollectionViewCell) {
        cell.layoutIfNeeded()
        cell.contentView.layoutIfNeeded()
        cell.layer.displayIfNeeded()
        cell.contentView.layer.displayIfNeeded()
    }

    private static func warm(_ cell: UITableViewCell) {
        cell.layoutIfNeeded()
        cell.contentView.layoutIfNeeded()
        cell.layer.displayIfNeeded()
        cell.contentView.layer.displayIfNeeded()
    }
}
