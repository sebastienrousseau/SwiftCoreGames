// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "GameEngineLib",
  platforms: [.iOS(.v17), .macOS(.v14), .tvOS(.v17)],
  products: [.library(name: "GameEngineLib", targets: ["GameEngineLib"])],
  dependencies: [
    .package(url: "https://github.com/sebastienrousseau/SwiftCore.git", from: "0.0.4")
  ],
  targets: [
    .target(
      name: "GameEngineLib",
      dependencies: [.product(name: "SwiftCore", package: "SwiftCore")]
    ),
    .testTarget(name: "GameEngineLibTests", dependencies: ["GameEngineLib"]),
  ]
)
