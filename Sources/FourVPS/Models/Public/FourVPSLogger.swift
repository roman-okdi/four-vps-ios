import Foundation

/// Observer for API requests, responses and errors produced by ``FourVPSService``.
public protocol FourVPSLogger: Sendable {
    /// Called before a request is executed.
    func didStartRequest(_ request: RequestLog)

    /// Called once a request finishes, either successfully (`error == nil`) or with an error.
    ///
    /// When an HTTP response was received before the error occurred (such as a non-2xx status,
    /// decoding failure, or an API-level error), `response` contains that raw response alongside `error`.
    func didFinishRequest(
        _ request: RequestLog,
        response: ResponseLog?,
        error: FetchError?,
        duration: TimeInterval
    )
}

public extension FourVPSLogger {
    func didStartRequest(_ request: RequestLog) {}

    func didFinishRequest(
        _ request: RequestLog,
        response: ResponseLog?,
        error: FetchError?,
        duration: TimeInterval
    ) {}
}
