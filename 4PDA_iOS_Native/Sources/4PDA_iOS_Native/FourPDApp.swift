//
//  FourPDApp.swift
//  4PDA_iOS_Native
//
//  Полноценный клиент 4PDA для iOS
//

import SwiftUI

@main
struct FourPDApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var authManager = AuthManager()
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(authManager)
                .tint(.blue)
        }
    }
}
