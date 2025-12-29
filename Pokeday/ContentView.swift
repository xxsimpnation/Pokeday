import SwiftUI

// MARK: - LIST MODELS

struct PokemonListResponse: Decodable {
    let results: [Pokemon]
}
 
struct Pokemon: Decodable, Identifiable {
    let name: String
    let url: String

    var id: Int {
        Int(url.split(separator: "/").last!)!
    }
}

// MARK: - DETAIL MODELS

struct PokemonDetail: Decodable {
    let id: Int
    let name: String
    let height: Int
    let weight: Int
    let sprites: Sprites
    let types: [PokemonType]
}

struct Sprites: Decodable {
    let frontDefault: String?

    enum CodingKeys: String, CodingKey {
        case frontDefault = "front_default"
    }
}

struct PokemonType: Decodable, Identifiable {
    let slot: Int
    let type: TypeInfo

    var id: Int { slot }
}

struct TypeInfo: Decodable {
    let name: String
}

// MARK: - VIEW MODELS

@MainActor
class PokemonListViewModel: ObservableObject {
    @Published var pokemonList: [Pokemon] = []

    func fetchPokemon() async {
        do {
            let url = URL(string: "https://pokeapi.co/api/v2/pokemon?limit=50")!
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(PokemonListResponse.self, from: data)
            pokemonList = decoded.results
        } catch {
            print("List error:", error)
        }
    }
}

@MainActor
class PokemonDetailViewModel: ObservableObject {
    @Published var pokemon: PokemonDetail?

    func fetchPokemon(id: Int) async {
        do {
            let url = URL(string: "https://pokeapi.co/api/v2/pokemon/\(id)")!
            let (data, _) = try await URLSession.shared.data(from: url)
            pokemon = try JSONDecoder().decode(PokemonDetail.self, from: data)
        } catch {
            print("Detail error:", error)
        }
    }
}

// MARK: - LIST VIEW

struct ContentView: View {
    @StateObject private var vm = PokemonListViewModel()

    var body: some View {
        NavigationStack {
            List(vm.pokemonList) { pokemon in
                NavigationLink {
                    PokemonDetailView(pokemonID: pokemon.id)
                } label: {
                    HStack {
                        Text("#\(pokemon.id)")
                            .foregroundStyle(.secondary)

                        Text(pokemon.name.capitalized)
                            .fontWeight(.medium)
                    }
                }
            }
            .navigationTitle("Pokédex")
            .task {
                await vm.fetchPokemon()
            }
        }
    }
}

// MARK: - DETAIL VIEW

struct PokemonDetailView: View {
    let pokemonID: Int
    @StateObject private var vm = PokemonDetailViewModel()

    var body: some View {
        VStack(spacing: 16) {
            //image view
            if let pokemon = vm.pokemon {
                AsyncImage(url: URL(string: pokemon.sprites.frontDefault ?? "")) { image in
                    image
                        .resizable()
                        .scaledToFit()
                } placeholder: {
                    ProgressView()
                }
                .frame(width: 150, height: 150)

                // name
                Text(pokemon.name.capitalized)
                    .font(.largeTitle)
                    .fontWeight(.bold)

                //height and weight
                HStack(spacing: 20) {
                    Text("Height: \(pokemon.height)")
                    Text("Weight: \(pokemon.weight)")
                }

                HStack {
                    ForEach(pokemon.types) { type in
                        Text(type.type.name.capitalized)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.blue.opacity(0.2))
                            .cornerRadius(12)
                    }
                }
            } else {
                ProgressView()
            }
        }
        .padding()
        .navigationTitle("Detail")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await vm.fetchPokemon(id: pokemonID)
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
