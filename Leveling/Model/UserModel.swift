//
//  UserModel.swift
//  SoloLeveling
//
//  Created by Afonso Rekbaim on 29/07/25.
//

import SwiftUI
import SwiftData

@Model
class UserModel {
    var name: String
    var level: Int
    var experience: Float
    var profilePic: String
    var profileImage: Data?
    
    init(name: String, level: Int, experience: Float, profilePic: String, profileImage: Data?) {
        self.name = name
        self.level = level
        self.experience = experience
        self.profilePic = profilePic
        self.profileImage = profileImage
    }
}

extension UserModel {
    static func null() -> UserModel {
        return UserModel(name: "Tap to Edit", level: 0, experience: 0, profilePic: "", profileImage: Data.init())
    }
}
