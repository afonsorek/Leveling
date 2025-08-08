//
//  Task.swift
//  Leveling
//
//  Created by Afonso Rekbaim on 29/07/25.
//

import SwiftUI
import SwiftData

@Model
class TaskModel {
    var title: String
    var detailes: String
    var date: Date
    var time: Int //In secconds
    var completed: Bool
    
    init(title: String = "", detailes: String = "", date: Date = Date(), time: Int = 0, completed: Bool = false) {
        self.title = title
        self.detailes = detailes
        self.date = date
        self.time = time
        self.completed = completed
    }
}
