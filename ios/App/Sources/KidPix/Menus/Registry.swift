// The core tools' rows of choices, by the names Kid Pix shows them under (KiddoPaint.Submenu.pencil and so on).
// The other groups' rows are added by registerAll() (Groups/Main).
extension KP.Submenu {
    static func registerCore() {
        menus["pencil"] = { pencil }
        menus["line"] = { line }
        menus["square"] = { square }
        menus["circle"] = { circle }
        menus["flood"] = { flood }
    }
}
