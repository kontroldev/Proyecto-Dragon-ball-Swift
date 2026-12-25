//
//  ExampleView.swift
//  DragonBallSwift
//
//  Created by Proyecto Dragon Ball on 1/6/24.
//

import SwiftUI

struct DragonBallView: View {
    @State private var viewModel: CharactersViewModel
    @State private var query = ""

    init(referent: String, logo: String, sagas: String) {
        _viewModel = State(initialValue: CharactersViewModel(referent: referent, logo: logo, sagas: sagas))
    }

    var body: some View {
        let results = viewModel.searchCharacters(characterName: query)
        ScrollView {
            if viewModel.showError && viewModel.characterModel.isEmpty {
                ContentUnavailableView {
                    Label("No se pudieron cargar los personajes", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(viewModel.errorMessage)
                } actions: {
                    Button("Reintentar") { Task { await viewModel.getCharacters() } }
                }
            } else if !viewModel.isLoading && results.isEmpty {
                if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView("No hay personajes en esta categoría", systemImage: "person.2")
                } else {
                    ContentUnavailableView.search(text: query)
                }
            } else {
                CharacterGrid(characters: results, logo: viewModel.logo)
            }
        }
        .padding(.horizontal, 8)
        .background(Color.backgroundColor)
        .navigationTitle(viewModel.sagas)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Busca un personaje")
        .overlay { if viewModel.isLoading { ProgressView("Cargando personajes…") } }
        .task { if viewModel.characterModel.isEmpty { await viewModel.getCharacters() } }
    }
}

struct CharacterGrid: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let characters: [CharactersModel]
    let logo: String

    var body: some View {
        let column: GridItem.Size = textSize.isAccessibilitySize ? .flexible() : .adaptive(minimum: 160)
        LazyVGrid(columns: [GridItem(column, spacing: 16)], spacing: 16) {
            ForEach(characters, id: \.id) { character in
                VStack(spacing: 0) {
                    NavigationLink {
                        SagasViewDetails(character: character, logoDB: .constant(logo))
                    } label: {
                        BasicCharacterCardView(character: character, logo: logo)
                    }
                    FavoriteButton(character: character)
                        .font(.subheadline)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { DragonBallView(referent: "all", logo: "DBLogo", sagas: "Personajes") }
        .environment(FavoritesViewModel())
}
