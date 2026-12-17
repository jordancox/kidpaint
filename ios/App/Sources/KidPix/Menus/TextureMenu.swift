// The twenty textures the pencil, line, box, circle and bucket menus all offer, in their order, with the names the
// pencil menu gives them (js/submenus/pencil.js; the other menus call them "Texture 1" to "Texture 13").
extension KP.Textures {
    static let menuList: [(name: String, texture: (String?) -> Style)] = [
        ("Solid", Solid), ("Partial 1", Partial1), ("Partial 2", Partial2), ("Partial 3", Partial3),
        ("Partial Artifact", PartialArtifactAlias), ("Speckles", Speckles), ("Stripes", Stripes), ("Thatch", Thatch),
        ("Shingles", Shingles), ("Bubbles", Bubbles), ("Diamond", Diamond), ("Ribbon", Ribbon), ("Sand", Sand),
        ("Brick", Brick), ("Chevron", Chevron), ("Stairs", Stairs), ("Cross", Cross), ("Diagonal Brick", DiagBrick),
        ("Corner Stair", CornerStair), ("Houndstooth", Houndstooth),
    ]
}

extension MenuItem {
    /// { name: 'spacer', invisible: true }
    static var spacer: MenuItem { MenuItem(name: "spacer", icon: .invisible) { _ in } }
}
