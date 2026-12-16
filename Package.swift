// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Zones",
    platforms: [.macOS("26.0")],
    targets: [
        .executableTarget(
            name: "Zones",
            path: "Sources/Zones",
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
            ]
        )
    ]
)
