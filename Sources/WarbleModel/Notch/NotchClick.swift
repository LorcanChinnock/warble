public enum NotchClick {
    public static func opensMenu(isRightButtonDown: Bool, isLeftButtonDown: Bool, control: Bool) -> Bool {
        isRightButtonDown || (isLeftButtonDown && control)
    }
}
