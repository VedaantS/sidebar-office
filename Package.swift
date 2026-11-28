// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SidebarOffice",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "SidebarOffice", targets: ["SidebarOffice"])],
    dependencies: [
        .package(
            url: "https://github.com/VedaantS/SidebarShell.git",
            revision: "9b0f03974157addb2731462207782ef6e237c2b8"
        )
    ],
    targets: [
        .executableTarget(
            name: "SidebarOffice",
            dependencies: [.product(name: "SidebarShell", package: "SidebarShell")]
        )
    ]
)
