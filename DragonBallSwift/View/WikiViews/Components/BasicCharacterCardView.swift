//
//  BasicCharacterCardView.swift
//  DragonBallSwift
//
//  Created by Jacob Aguilar on 25-07-24.
//

import Kingfisher
import SwiftUI

struct BasicCharacterCardView: View {
    let character: CharactersModel
    let logo: String
    @State private var isLoading = true
    @State private var imageFailed = false

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                KFImage(URL(string: character.image))
                    .downsampling(size: CGSize(width: 140, height: 140))
                    .scaleFactor(displayScale)
                    .cancelOnDisappear(true)
                    .onSuccess { _ in
                        isLoading = false
                        imageFailed = false
                    }
                    .onFailure { _ in
                        isLoading = false
                        imageFailed = true
                    }
                    .resizable()
                    .scaledToFit()
                    .frame(height: 140)
                if isLoading { ProgressView() }
                if imageFailed { Image(systemName: "photo").font(.largeTitle) }
            }
            .accessibilityHidden(true)
            Text(character.name)
                .font(.headline)
                .foregroundStyle(Color.textColor)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(12)
        .background(LinearGradient(colors: [.cardColor, .cardColorEX], startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .task(id: character.image) {
            if URL(string: character.image)?.scheme == nil {
                isLoading = false
                imageFailed = true
            }
        }
        .accessibilityElement(children: .combine)
        .contextMenu { FavoriteButton(character: character) }
    }
}

struct FavoriteButton: View {
    @Environment(FavoritesViewModel.self) private var favorites
    let character: CharactersModel

    var body: some View {
        let saved = favorites.isFavorite(characterID: character.id)
        Button {
            Task {
                if saved {
                    _ = await favorites.removeFromFavorites(characterID: character.id)
                } else {
                    await favorites.addToFavorites(characterID: character.id)
                }
            }
        } label: {
            Label {
                if saved {
                    Text("Quitar de favoritos")
                } else {
                    Text("Guardar favorito")
                }
            } icon: {
                Image(systemName: saved ? "heart.fill" : "heart")
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(saved ? Text("Quitar a \(character.name) de favoritos") : Text("Guardar a \(character.name) en favoritos"))
    }
}

#Preview {
    BasicCharacterCardView(character: Mocks().character, logo: "DBLogo")
        .environment(FavoritesViewModel())
}
