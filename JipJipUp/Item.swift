//
//  Item.swift
//  JipJipUp
//
//  Created by 42 on 03.03.26.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
