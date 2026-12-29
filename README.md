# FourVPS

Swift client for the [4VPS](https://4vps.su) API.

- Swift 6, `async`/`await`, typed throws (`FetchError`)
- iOS 16+ / macOS 12+

## Installation

### Swift Package Manager

```swift
.package(url: "https://github.com/roman-okdi/four-vps-ios.git", from: "0.0.1")
```

### CocoaPods

```ruby
pod 'FourVPS', '~> 0.0.1'
```

Or directly from GitHub:

```ruby
pod 'FourVPS', :git => 'https://github.com/roman-okdi/four-vps-ios.git', :tag => '0.0.1'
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

Local CocoaPods commands are managed via Bundler (`bundle install`):

```bash
bundle install
bundle exec pod lib lint FourVPS.podspec
```

To release a new version:

1. Update `s.version` in `FourVPS.podspec` and commit.
2. Create and push a matching semver tag (for example, `git tag 0.0.1 && git push origin 0.0.1`).
3. GitHub Actions (`.github/workflows/release.yml`) verifies the version, runs `swift test`, lints the podspec, creates a GitHub Release, and pushes to CocoaPods Trunk if the `COCOAPODS_TRUNK_TOKEN` repository secret is configured (or run `bundle exec pod trunk push FourVPS.podspec` locally).
