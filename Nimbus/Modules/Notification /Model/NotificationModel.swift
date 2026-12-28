//
//  NotificationModel.swift
//  Nimbus
//
//  Created by Canticle Technologies on 05/12/26.
//

import Foundation

struct NotificationModel {
    
    var title:String
    var subTitle:String
    var date: String
    
    
    init(title: String, subTitle: String, date: String) {
        self.title = title
        self.subTitle = subTitle
        self.date = date
    }
    
    
}
