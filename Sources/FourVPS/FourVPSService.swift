import Foundation

public actor FourVPSService: Sendable {
    
    private var apiKey: String?
    private let cachePolicy: URLRequest.CachePolicy
    private let decoder: JSONDecoder
    private let session: URLSession
    private let timeout: TimeInterval
    private let logger: (any FourVPSLogger)?
    
    /// - Parameter logger: optional observer that receives outgoing requests, raw responses, and errors.
    public init(
        apiKey: String?,
        cachePolicy: URLRequest.CachePolicy = .reloadIgnoringLocalAndRemoteCacheData,
        session: URLSession = .shared,
        timeout: TimeInterval = 60,
        logger: (any FourVPSLogger)? = nil
    ) {
        self.apiKey = apiKey
        self.cachePolicy = cachePolicy
        self.decoder = JSONDecoder()
        self.session = session
        self.timeout = timeout
        self.logger = logger
    }
    
    public func set(apiKey: String?) {
        self.apiKey = apiKey
    }
    
}

public extension FourVPSService {

    // MARK: Account

    /// Current account balance (`/api/userBalance`).
    func getBalance() async throws(FetchError) -> Double {
        try await makeRequest("userBalance", success: ResponseUserBalance.self).userBalance
    }

    /// Account messages (`/api/getMessages`).
    func getMessages() async throws(FetchError) -> [Message] {
        try await makeRequest("getMessages", success: ResponseMessages.self).messagesList
    }

    // MARK: Panels

    /// Control panels sorted by ID (`/api/public/getPanels`). Does not require an API key.
    func getPanels() async throws(FetchError) -> [Panel] {
        try await makeRequest("public/getPanels", success: ResponsePanels.self, withApiKey: false)
            .panels.values.sorted { $0.id < $1.id }
    }

    /// Control panel IDs (`/api/public/getPanelIds`). Does not require an API key.
    func getPanelIds() async throws(FetchError) -> [Int] {
        try await makeRequest("public/getPanelIds", success: ResponsePanelIds.self, withApiKey: false).panelIds
    }

    // MARK: Catalog

    /// Available data centers keyed by ID (`/api/getDcList`).
    func getDataCenters(panelId: Int? = nil) async throws(FetchError) -> [String: DataCenter] {
        try await makeRequest("getDcList", parameters: ["panel_id": panelId], success: ResponseDataCentersList.self).dcList
    }

    /// Tariffs keyed by cluster ID (`/api/getTarifList`).
    func getTariffs(panelId: Int? = nil) async throws(FetchError) -> [String: Tarif] {
        try await makeRequest("getTarifList", parameters: ["panel_id": panelId], success: ResponseTarifList.self).tarifList
    }

    /// Tariff details, `nil` if there is no such tariff in the data center (`/api/getTarifInfo`).
    func getTariffInfo(
        tariffId: Int,
        dataCenterId: Int,
        panelId: Int? = nil
    ) async throws(FetchError) -> TarifPreset? {
        try await makeRequest(
            "getTarifInfo/\(tariffId)/\(dataCenterId)",
            parameters: ["panel_id": panelId],
            success: ResponseTarifInfo.self
        ).tarifInfo
    }

    /// OS image names keyed by image ID (`/api/getImages`).
    func getImages(
        tariffId: Int,
        dataCenterId: Int,
        panelId: Int? = nil
    ) async throws(FetchError) -> [String: String] {
        try await makeRequest(
            "getImages/\(tariffId)/\(dataCenterId)",
            parameters: ["panel_id": panelId],
            success: ResponseImages.self
        ).images
    }

    // MARK: Servers

    /// Rented servers (`/api/myservers`).
    func getServers(panelId: Int? = nil) async throws(FetchError) -> [Server] {
        try await makeRequest("myservers", parameters: ["panel_id": panelId], success: ResponseServerList.self).serverlist
    }

    /// Server details (`/api/getServerInfo`).
    func getServerInfo(serverId: Int) async throws(FetchError) -> ServerInfo {
        try await makeRequest("getServerInfo/\(serverId)")
    }

    /// Orders a new server. Charges the balance (`/api/action/buyServer`).
    /// - Parameter name: must match `^[0-9A-Za-z-_]{3,125}$`.
    func buyServer(
        tariffId: Int,
        dataCenterId: Int,
        imageId: Int,
        name: String,
        domain: String? = nil,
        period: RentPeriod? = nil,
        panelId: Int? = nil
    ) async throws(FetchError) -> ServerOrder {
        try await makeRequest(
            "action/buyServer",
            parameters: [
                "tarif": tariffId,
                "datacenter": dataCenterId,
                "ostempl": imageId,
                "name": name,
                "domain": domain,
                "period": period?.rawValue,
                "panel_id": panelId
            ],
            method: .post
        )
    }

    /// Turns the server on (`/api/action/power_on`).
    func powerOn(serverId: Int) async throws(FetchError) {
        try await perform("power_on", ["serverid": serverId])
    }

    /// Turns the server off (`/api/action/shutdown`).
    func shutdown(serverId: Int) async throws(FetchError) {
        try await perform("shutdown", ["serverid": serverId])
    }

    /// Reboots the server (`/api/action/reboot`).
    func reboot(serverId: Int) async throws(FetchError) {
        try await perform("reboot", ["serverid": serverId])
    }

    /// Link that signs in to the VM panel; treat it as a secret (`/api/action/getVmLink`).
    func getVMLink(serverId: Int, domain: String? = nil) async throws(FetchError) -> String {
        try await makeRequest(
            "action/getVmLink",
            parameters: ["serverid": serverId, "domain": domain],
            method: .post,
            success: ResponseVMLink.self
        ).redirect
    }

    /// Prolongs the server for a month. Charges the balance (`/api/action/continueServer`).
    func prolong(serverId: Int) async throws(FetchError) {
        try await perform("continueServer", ["serverid": serverId])
    }

    /// Switches automatic prolongation to the opposite state and returns the new one (`/api/action/autoprolong`).
    func toggleAutoprolong(serverId: Int) async throws(FetchError) -> Bool {
        try await makeRequest("action/autoprolong", parameters: ["serverid": serverId], method: .post)
    }

    /// Deletes the server irreversibly (`/api/action/deleteServer`).
    func deleteServer(serverId: Int) async throws(FetchError) {
        try await perform("deleteServer", ["serverid": serverId])
    }

    /// Reinstalls the OS, erasing the server's data (`/api/action/reinstall`).
    /// - Parameter password: at least 6 characters.
    func reinstall(serverId: Int, imageId: Int, password: String) async throws(FetchError) {
        try await perform("reinstall", ["serverid": serverId, "ostempl": imageId, "password": password])
    }

    // MARK: Upgrades

    /// Tariffs the server can be switched to, keyed by ID (`/api/action/getAvailableUpgradePresets`).
    func getAvailableUpgradePresets(serverId: Int) async throws(FetchError) -> [String: AvailableUpgradePreset] {
        try await makeRequest(
            "action/getAvailableUpgradePresets",
            parameters: ["serverid": serverId],
            method: .post,
            success: LenientMap<AvailableUpgradePreset>.self
        ).values
    }

    /// Switches the server to another tariff. Charges the balance (`/api/action/changeTarif`).
    func changeTariff(serverId: Int, presetId: Int) async throws(FetchError) {
        try await perform("changeTarif", ["serverid": serverId, "preset": presetId])
    }

    /// Adds resources to the server. Charges the balance (`/api/action/changeSpec`).
    /// - Parameter additionalDiskGb: must be a multiple of 10.
    func changeSpec(
        serverId: Int,
        additionalCores: Int,
        additionalRamGb: Int,
        additionalDiskGb: Int
    ) async throws(FetchError) {
        try await perform("changeSpec", [
            "serverid": serverId,
            "cpu_count": additionalCores,
            "ram_count": additionalRamGb,
            "rom_count": additionalDiskGb
        ])
    }

    // MARK: IP addresses

    /// Additional IP addresses of the server (`/api/iplist`).
    func getIPAddresses(serverId: Int) async throws(FetchError) -> [IPAddress] {
        try await makeRequest("iplist/\(serverId)", success: ResponseIPList.self).iplist
    }

    /// Orders additional IP addresses. Charges the balance (`/api/action/buyIp`).
    func buyIPAddresses(serverId: Int, count: Int) async throws(FetchError) {
        try await perform("buyIp", ["serverid": serverId, "count": count])
    }

    /// Deletes an additional IP address (`/api/action/deleteIp`).
    func deleteIPAddress(serverId: Int, ipId: Int) async throws(FetchError) {
        try await perform("deleteIp", ["serverid": serverId, "ipid": ipId])
    }

    // MARK: Backups

    /// Prices of the available backup periods (`/api/action/getBackupPeriods`).
    func getBackupPeriods() async throws(FetchError) -> [BackupPeriod: Double] {
        let prices = try await makeRequest("action/getBackupPeriods", success: LenientMap<JSONScalar>.self).values
        var result: [BackupPeriod: Double] = [:]
        for period in BackupPeriod.allCases {
            result[period] = prices["\(period.rawValue)"]?.doubleValue
        }
        return result
    }

    /// Orders the backup service. Charges the balance (`/api/action/buyBackup`).
    func buyBackup(serverId: Int, period: BackupPeriod) async throws(FetchError) {
        try await perform("buyBackup", ["serverid": serverId, "period": period.rawValue])
    }

    /// Cancels the backup service (`/api/action/deleteBackup`).
    func deleteBackup(serverId: Int, period: BackupPeriod) async throws(FetchError) {
        try await perform("deleteBackup", ["serverid": serverId, "period": period.rawValue])
    }
}

private extension FourVPSService {
    
    enum HttpMethod: String {
        case get = "GET"
        case post = "POST"
    }
    
    /// Calls an `/api/action/` method that only reports success.
    func perform(
        _ action: String,
        _ parameters: [String: (any CustomStringConvertible & Sendable)?]
    ) async throws(FetchError) {
        _ = try await makeRequest(
            "action/\(action)",
            parameters: parameters,
            method: .post,
            success: Acknowledgement.self
        )
    }

    /// - Parameter parameters: sent in the query for GET and as a form for POST; `nil` values are omitted.
    func makeRequest<S: Decodable, F: Decodable & Sendable>(
        _ path: String,
        parameters: [String: (any CustomStringConvertible & Sendable)?] = [:],
        method: HttpMethod = .get,
        success: S.Type = S.self,
        failed: F.Type = APIErrorMessage.self,
        withApiKey: Bool = true
    ) async throws(FetchError) -> S {
        let requestID = UUID()
        let requestDate = Date()
        let startedAt = ProcessInfo.processInfo.systemUptime
        let form = Self.formEncoded(parameters)
        let requestBody: Data? = method == .post ? Data(form.utf8) : nil

        func makeRequestLog(url: URL?, headers: [String: String]) -> RequestLog {
            RequestLog(
                id: requestID,
                date: requestDate,
                method: method.rawValue,
                path: path,
                url: url,
                headers: Self.redactedHeaders(headers),
                body: requestBody
            )
        }

        func failBeforeSend(_ error: FetchError, url: URL?, headers: [String: String]) -> FetchError {
            let requestLog = makeRequestLog(url: url, headers: headers)
            logger?.didStartRequest(requestLog)
            logger?.didFinishRequest(
                requestLog,
                response: nil,
                error: error,
                duration: ProcessInfo.processInfo.systemUptime - startedAt
            )
            return error
        }

        let baseUrlString = "https://4vps.su/api/\(path)"
        guard var urlComponents = URLComponents(string: baseUrlString) else {
            throw failBeforeSend(.incorrectUrl(baseUrlString), url: nil, headers: [:])
        }
        if method == .get, !form.isEmpty {
            urlComponents.percentEncodedQuery = form
        }
        guard let url = urlComponents.url else {
            throw failBeforeSend(.failedGetUrlFromUrlComponents(urlComponents), url: nil, headers: [:])
        }
        var request = URLRequest(url: url, cachePolicy: cachePolicy, timeoutInterval: timeout)
        request.httpMethod = method.rawValue
        if method == .post {
            request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = requestBody
        }
        if withApiKey {
            guard let apiKey else {
                throw failBeforeSend(.missingApiKey, url: url, headers: request.allHTTPHeaderFields ?? [:])
            }
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }

        let requestLog = makeRequestLog(url: url, headers: request.allHTTPHeaderFields ?? [:])
        logger?.didStartRequest(requestLog)

        func fail(_ error: FetchError, response: ResponseLog? = nil) -> FetchError {
            logger?.didFinishRequest(
                requestLog,
                response: response,
                error: error,
                duration: ProcessInfo.processInfo.systemUptime - startedAt
            )
            return error
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw fail(.requestError(error))
        }
        guard let urlResponse = response as? HTTPURLResponse else {
            throw fail(.failedGetHttpUrlResponse(response))
        }
        let responseLog = ResponseLog(
            statusCode: urlResponse.statusCode,
            headers: Self.stringHeaders(urlResponse.allHeaderFields),
            data: data
        )
        if !(200..<300).contains(urlResponse.statusCode) {
            throw fail(
                .incorrectResponse(
                    FetchError.IncorrectResponse(
                        response: urlResponse,
                        data: data
                    )
                ),
                response: responseLog
            )
        }
        let decoded: Response<S, F>
        do {
            decoded = try decoder.decode(Response<S, F>.self, from: data)
        } catch {
            throw fail(
                .decodingFailure(FetchError.DecodingFailure(
                    originError: error,
                    data: data
                )),
                response: responseLog
            )
        }
        switch decoded {
        case let .success(res):
            logger?.didFinishRequest(
                requestLog,
                response: responseLog,
                error: nil,
                duration: ProcessInfo.processInfo.systemUptime - startedAt
            )
            return res
        case let .failed(error):
            throw fail(.responseError(ResponseError<F>(error: error)), response: responseLog)
        }
    }

    static func redactedHeaders(_ headers: [String: String]) -> [String: String] {
        var result = headers
        for (key, value) in headers where key.caseInsensitiveCompare("Authorization") == .orderedSame {
            result[key] = value.hasPrefix("Bearer ") ? "Bearer ***" : "***"
        }
        return result
    }

    static func stringHeaders(_ headers: [AnyHashable: Any]) -> [String: String] {
        var result: [String: String] = [:]
        result.reserveCapacity(headers.count)
        for (key, value) in headers {
            result[String(describing: key)] = String(describing: value)
        }
        return result
    }

    static func formEncoded(_ parameters: [String: (any CustomStringConvertible & Sendable)?]) -> String {
        // RFC 3986 unreserved characters. `URLComponents` leaves `+` as is, which PHP reads as a space.
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return parameters
            .compactMap { key, value in
                value.map { ($0.description.addingPercentEncoding(withAllowedCharacters: allowed) ?? "", key) }
            }
            .map { value, key in "\(key)=\(value)" }
            .sorted()
            .joined(separator: "&")
    }
}

/// Error reported by the 4VPS API itself (`"error": true` in the response body).
public struct ResponseError<T: Sendable>: LocalizedError {
    public let error: T

    public var errorDescription: String? {
        "\(error)"
    }
}
