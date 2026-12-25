#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
TEST_BUILD_DIR="${TEST_BUILD_DIR:-.build/regression}"
mkdir -p "$TEST_BUILD_DIR"
# Compile the same app sources with test doubles, outside the iOS app target.
package=$(mktemp -d "$TEST_BUILD_DIR/package.XXXXXX")
trap 'rm -rf "$package"' EXIT
mkdir -p "$package/Tests/RegressionTests"
cat > "$package/Package.swift" <<'SWIFT'
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AppRegression",
    platforms: [.macOS(.v14)],
    targets: [.testTarget(name: "RegressionTests")]
)
SWIFT
cp \
  DragonBallSwift/Service/Network/{NetworkClient,NetworkClientProtocol,NetworkMethod,URLSessionProtocol,Log}.swift \
  DragonBallSwift/Tools/ProtocolAndEnum/ProtocolAndEnum.swift \
  DragonBallSwift/Tools/ProtocolAndEnum/ApiProtocol.swift \
  DragonBallSwift/Service/AllCheracteersService.swift \
  DragonBallSwift/Model/CharacterModels/{AllCheratersModel,SingleCheranterModel,DragonBallModel,CharacterMapping,FavoriteCharacter,FavoriteCharacterStore}.swift \
  DragonBallSwift/ViewModel/CharactersViewModelApi/CharactersViewModel.swift \
  DragonBallSwift/ViewModel/FavoritesViewModel/FavoritesViewModel.swift \
  DragonBallSwift/ViewModel/MemoriGameViewModel/MemoryGameViewModel.swift \
  DragonBallSwift/Model/ModelMemoryGame/CardMemryModel.swift \
  DragonBallSwift/ViewModel/TetrisViewModel/TetrisViewModel.swift \
  DragonBallSwift/Model/TetrisModel/{GridPosition,SquereGame}.swift \
  DragonBallSwift/Model/TetrisModel/PartsModel/*.swift \
  DragonBallSwift/Tools/TetrixTools/{Protocol,ExtensionsTetrix}.swift \
  DragonBallSwift/ViewModel/AudioPlayerViewModel/SongsViewModel.swift \
  Tests/RegressionTests.swift "$package/Tests/RegressionTests/"
xcrun swift test --disable-sandbox --package-path "$package" "$@"
