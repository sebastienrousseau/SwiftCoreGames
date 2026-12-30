// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "SwiftCoreGames",
  platforms: [.iOS(.v17), .macOS(.v14), .tvOS(.v17)],
  products: [.library(name: "SwiftCoreGames", targets: ["SwiftCoreGames"])],
  dependencies: [
    .package(url: "https://github.com/sebastienrousseau/SwiftCore.git", .upToNextMinor(from: "0.0.5"))
  ],
  targets: [
    .target(
      name: "SwiftCoreGames",
      dependencies: [.product(name: "SwiftCore", package: "SwiftCore")]
    ),
    .testTarget(name: "SwiftCoreGamesTests", dependencies: ["SwiftCoreGames"]),
  ]
)
