# FourVPS

Swift client for the [4VPS](https://4vps.su) API.

- Swift 6, `async`/`await`, typed throws (`FetchError`)
- iOS 16+ / macOS 12+

## Installation

Add the package via Swift Package Manager:

```swift
.package(url: "https://github.com/roman-okdi/four-vps-ios.git", from: "0.0.1")
```

## Usage

```swift
import FourVPS

let service = FourVPSService(apiKey: "<your API key>")

do {
    let balance = try await service.getBalance()
    let dataCenters = try await service.getDataCenters()
    let tariffs = try await service.getTariffs()

    if let panel = try await service.getPanels().first,
       let server = try await service.getServers(panelId: panel.id).first {
        try await service.reboot(serverId: server.id)
    }
} catch .responseError(let error) {
    // The API returned `"error": true`
} catch {
    print(error.localizedDescription)
}
```

## Example app

`Example/Example.xcodeproj` ("FourVPS Example") is a SwiftUI app for trying the API methods by hand. Enter your API key on the Settings tab; it is stored in the Keychain.

- **API**: balance, messages and charges of the next 30 days; panel → its servers and data centers → managing a server or ordering a new one
- **Log**: outgoing requests, raw JSON responses and errors from the current session, kept in memory only

The app works with your real account. Actions that charge the balance, interrupt or delete something ask for confirmation.

## Releasing

Releases are automated via `.github/workflows/release.yml`:

- Merging a PR into `main` that changes `Sources/` or `Package.swift` automatically bumps the version and creates a new git tag + GitHub Release (patch bump by default; add the `minor` or `major` label to the PR to bump minor/major).
- PRs that only touch `Example/`, `README.md`, or workflow files do not trigger a release.
- You can also trigger a release manually via **Actions → Release → Run workflow**.
