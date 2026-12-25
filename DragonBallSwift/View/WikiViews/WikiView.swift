import SwiftUI

private struct CharacterCategory: Identifiable {
    let id: String
    let title: LocalizedStringResource
    let logo: String

    static let categories = [
        CharacterCategory(id: "all", title: "Todos los personajes", logo: "DBLogo"),
        CharacterCategory(id: "z-fighter", title: "Guerreros Z", logo: "ZLogo"),
        CharacterCategory(id: "villain", title: "Villanos", logo: "GTLogo"),
        CharacterCategory(id: "saiyan", title: "Saiyans", logo: "SuperLogo"),
        CharacterCategory(id: "android", title: "Androides", logo: "LogoDragones")
    ]
}

struct WikiView: View {
    @State private var showFavorites = false

    var body: some View {
        NavigationStack {
            List(CharacterCategory.categories) { category in
                NavigationLink {
                    DragonBallView(
                        referent: category.id, logo: category.logo,
                        sagas: String(localized: category.title)
                    )
                } label: {
                    MenuRow(title: Text(category.title), artwork: category.logo)
                }
            }
            .navigationTitle("Personajes")
            .toolbar {
                Button("Favoritos", systemImage: "heart") { showFavorites = true }
            }
            .sheet(isPresented: $showFavorites) { FavoriteCharactersView() }
        }
    }
}

#Preview { WikiView() }
