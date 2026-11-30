import Foundation

/// Deterministic local avatar source for pressure tests. Every cache key is
/// unique while the encoded PNG remains tiny, so tests exercise image decoding,
/// task scheduling and cache eviction without requiring the network.
enum StressAvatarFixture {
    private static let base =
        "data:image/png;base64,"
        + "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAIAAABMXPacAAACiklEQVR42u2dMVIDMQxFNxpdBmquwBWgpOAiXIUSrsAV6LkOBTM0ZJKQtfwl+anMJEH/P0vGa2/2cPvyvBG6MCwAAAAIAACAAAAACAAAgAAAAAgAAIAAAAAIAACAAAAAiLjwWunePdxf8rbP9w8ATHX89Kcy8/BOvp/9toQkvLHvJUj4ItYf/XMZMPhq1mfD4GtanweDLe6+PB/DfW1WjvXadmS4r83TcF+breG+NmfDfW3mhvva/A33tSoM97VaDPe1itiS3BruCfcb/nG6DPe16gz3tRq9qAuvN49/X3z6eisn5DDwpwomDP+jvktIjLpi6qWH/Ok3lygIKzH8/+X+zk9N1uudBn7FUrDMw3/UEA4qhSGqWQlzOnrKsA2dD8QAIvpPhF8R37lfOy2IFjSxXSRsRMbFH60DtCBa0Nwuka0LUQEAAAAzsHAepgJoQQAgALBN203MtjdABQAAAOt0oYR7k1QAAGYN1Zxb83krYKxfaQ9G0IIAED9sM58L2ns2dM71uKsv4s+xfs850Rot6DofS5wNLXM498fNPKejF70/4NfZNvcHVL1Bo6LXIXNAoV/ozHmnBusA1gEAoAsJtVMBtCAA0IWEqqmALi1otSIYpZcKaDQJr1MEA5VSAb3+DV2hCMZqtOT59XY/qgV1ZRChizmg6aWIfkUQpMjKZdzJ/fAW1INBqAornX119ydNwnUZTMjc2igpmrM101MuW2upqlCeLtGW9hb7+UPEFtGZNitbSm3CfFyuWd6O1n2aqhwDzxOWYeCJ2md8CSLBM+U1JDKvP7zWmuhCHoVW3c71mY3DuRtbkgQAAEAAAAAEAABAAAAABAAAQAAAAAQAAEAAAABEVHwDfy37YWzq17cAAAAASUVORK5CYII="

    static func path(_ index: Int) -> String {
        base + "#stress-avatar-\(index)"
    }
}
