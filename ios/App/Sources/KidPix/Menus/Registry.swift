// Every tool's row of choices by the name Kid Pix shows it under (KiddoPaint.Submenu.pencil and so on).
extension KP.Submenu {
    static func registerAll() {
        menus["pencil"] = { pencil }
        menus["line"] = { line }
        menus["square"] = { square }
        menus["circle"] = { circle }
        menus["flood"] = { flood }
    }
}
