// js/util/array.js

import Foundation

extension Array {
    // Array.prototype.random
    func random() -> Element { self[Int(floor(JS.random() * Double(count)))] }
}

// https://stackoverflow.com/a/25984542
func fisherYatesArrayShuffle<T>(_ array: inout [T]) {
    var count = array.count
    while count != 0 {
        let randomnumber = Int(JS.random() * Double(count)) // Math.random() * count-- | 0 (count before it goes down)
        count -= 1
        array.swapAt(count, randomnumber)
    }
}
