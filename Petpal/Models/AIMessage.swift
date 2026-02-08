//
//  AIMessage.swift
//  Petpal
//
//  Created by Claude on 2026/1/7.
//

import Foundation
import SwiftUI

struct AIMessage: Identifiable {
    let id: UUID
    var role: MessageRole
    var content: String
    var image: Data?  // 图片数据（可选）

    enum MessageRole: String, Codable {
        case user
        case ai
    }

    init(id: UUID = UUID(), role: MessageRole, content: String, image: Data? = nil) {
        self.id = id
        self.role = role
        self.content = content
        self.image = image
    }

    /// 是否包含图片
    var hasImage: Bool {
        image != nil
    }
}
