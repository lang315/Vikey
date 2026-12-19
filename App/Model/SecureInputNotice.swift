import AppKit
import Carbon
import UserNotifications

/// D83: while any app holds macOS Secure Input, the event tap gets no keys and Vikey types nothing ("vieetj").
/// A password field holds it on purpose. Held for 10 s while the focus is not in a password field, it is likely
/// left on by another app: Vikey says so in a notification, once each time Secure Input turns on.
/// The holder is not named: the PID macOS reports for it (ioreg kCGSSessionSecureInputPID) was often wrong.
enum SecureInputNotice {
    private static var onSince: Date?
    private static var notified = false

    static func start() {
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in check() }
    }

    private static func check() {
        guard VikeyCore.isRunning(), IsSecureEventInputEnabled() else { onSince = nil; notified = false; return }
        if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.loginwindow" { return }   // the lock screen holds it too
        let since = onSince ?? Date()
        onSince = since
        if !notified && Date().timeIntervalSince(since) >= 10 && !focusInPasswordField() {
            notified = true
            post()
        }
    }

    private static func focusInPasswordField() -> Bool {
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(), kAXFocusedUIElementAttribute as CFString, &focused) == .success,
              let focused, CFGetTypeID(focused) == AXUIElementGetTypeID() else { return false }
        var subrole: CFTypeRef?
        AXUIElementCopyAttributeValue(focused as! AXUIElement, kAXSubroleAttribute as CFString, &subrole)
        return subrole as? String == kAXSecureTextFieldSubrole
    }

    private static func post() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert]) { granted, _ in   // macOS asks the user only the first time
            guard granted else { return }
            let c = UNMutableNotificationContent()
            c.title = "Vikey tạm không gõ được tiếng Việt"
            c.body = "Một ứng dụng đang bật Secure Input, thường là một ô mật khẩu còn mở (trang đăng nhập, lời nhắc sudo). macOS chặn Vikey nhận phím cho đến khi ô đó được đóng."
            center.add(UNNotificationRequest(identifier: "secureInput", content: c, trigger: nil))
        }
    }
}
