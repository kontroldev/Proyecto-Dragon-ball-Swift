//
//  ContentView.swift
//  DragonBallSwift
//
//  Created by Raúl Gallego Alonso on 29/5/24.
//
import SwiftUI

struct ContentView: View {
    @Environment(SessionStore.self) private var session
    @State private var showsLogin = false

    @State private var favoritesViewModel: FavoritesViewModel = FavoritesViewModel()

    var body: some View {
        TabView {
            Tab("Wiki", systemImage: "books.vertical") { WikiView() }
            Tab("Reproductor", systemImage: "music.note") { SongListView(songs: SongsModel()) }
            Tab("Juegos", systemImage: "gamecontroller") { GamesView() }
            Tab("Opciones", systemImage: "gearshape") { ProfileSettingsView() }
        }
        .tint(.blue)
        .environment(favoritesViewModel)
        .task(id: session.userID) {
            favoritesViewModel.resetForSession()
            await favoritesViewModel.getFavoriteCharactersIDs()
        }
        .sheet(isPresented: $showsLogin) { LoginView() }
        .alert("Favoritos", isPresented: $favoritesViewModel.showError) {
            if session.userID == nil {
                Button("Iniciar sesión") { showsLogin = true }
            }
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(favoritesViewModel.errorMessage)
        }
    }
}

struct MenuRow: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let title: Text
    let artwork: String

    var body: some View {
        HStack(spacing: 16) {
            if !textSize.isAccessibilitySize {
                Image(decorative: artwork)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 60)
            }
            title
                .font(.headline)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}

#Preview {
    ContentView().environment(SessionStore())
}
