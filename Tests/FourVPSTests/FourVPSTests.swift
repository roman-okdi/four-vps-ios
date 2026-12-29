import Foundation
import Testing
@testable import FourVPS

final class StubURLProtocol: URLProtocol {

    struct Stub {
        let statusCode: Int
        let body: String
        let headers: [String: String]
        let error: Error?

        init(statusCode: Int = 200, body: String = "", headers: [String: String] = [:], error: Error? = nil) {
            self.statusCode = statusCode
            self.body = body
            self.headers = headers
            self.error = error
        }
    }

    nonisolated(unsafe) static var stub = Stub()
    nonisolated(unsafe) static var lastRequest: URLRequest?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lastRequest = request
        if let error = Self.stub.error {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }
        let response = HTTPURLResponse(
            url: request.url!,
            statusCode: Self.stub.statusCode,
            httpVersion: nil,
            headerFields: Self.stub.headers.isEmpty ? nil : Self.stub.headers
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(Self.stub.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class RecordingLogger: FourVPSLogger, @unchecked Sendable {

    struct FinishedEvent {
        let request: RequestLog
        let response: ResponseLog?
        let error: FetchError?
        let duration: TimeInterval
    }

    private let lock = NSLock()
    private var _started: [RequestLog] = []
    private var _finished: [FinishedEvent] = []

    var started: [RequestLog] {
        lock.withLock { _started }
    }

    var finished: [FinishedEvent] {
        lock.withLock { _finished }
    }

    func didStartRequest(_ request: RequestLog) {
        lock.withLock { _started.append(request) }
    }

    func didFinishRequest(
        _ request: RequestLog,
        response: ResponseLog?,
        error: FetchError?,
        duration: TimeInterval
    ) {
        lock.withLock {
            _finished.append(FinishedEvent(request: request, response: response, error: error, duration: duration))
        }
    }
}

@Suite(.serialized)
struct FourVPSServiceTests {

    func makeService(
        apiKey: String? = "key",
        statusCode: Int = 200,
        body: String = "",
        headers: [String: String] = [:],
        transportError: Error? = nil,
        logger: (any FourVPSLogger)? = nil
    ) -> FourVPSService {
        StubURLProtocol.stub = .init(statusCode: statusCode, body: body, headers: headers, error: transportError)
        StubURLProtocol.lastRequest = nil
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return FourVPSService(apiKey: apiKey, session: URLSession(configuration: configuration), logger: logger)
    }

    @Test func balanceSuccess() async throws {
        let service = makeService(body: #"{"error": false, "data": {"userBalance": 12.5}}"#)
        let balance = try await service.getBalance()
        #expect(balance == 12.5)
        #expect(StubURLProtocol.lastRequest?.url?.absoluteString == "https://4vps.su/api/userBalance")
        #expect(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == "Bearer key")
    }

    @Test func apiErrorIsResponseError() async {
        let service = makeService(body: #"{"error": true, "errorMessage": "Invalid token"}"#)
        do {
            _ = try await service.getBalance()
            Issue.record("Expected error")
        } catch {
            guard case let .responseError(responseError) = error,
                  let responseError = responseError as? ResponseError<APIErrorMessage> else {
                Issue.record("Unexpected error: \(error)")
                return
            }
            #expect(responseError.error.message == "Invalid token")
        }
    }

    @Test func missingApiKey() async {
        let service = makeService(apiKey: nil, body: "")
        do {
            _ = try await service.getBalance()
            Issue.record("Expected error")
        } catch {
            guard case .missingApiKey = error else {
                Issue.record("Unexpected error: \(error)")
                return
            }
        }
        #expect(StubURLProtocol.lastRequest == nil)
    }

    @Test func httpErrorStatus() async {
        let service = makeService(statusCode: 500, body: "oops")
        do {
            _ = try await service.getBalance()
            Issue.record("Expected error")
        } catch {
            guard case let .incorrectResponse(response) = error else {
                Issue.record("Unexpected error: \(error)")
                return
            }
            #expect(response.response.statusCode == 500)
        }
    }

    @Test func malformedBodyIsDecodingFailure() async {
        let service = makeService(body: #"{"error": false, "data": {"wrong": 1}}"#)
        do {
            _ = try await service.getBalance()
            Issue.record("Expected error")
        } catch {
            guard case .decodingFailure = error else {
                Issue.record("Unexpected error: \(error)")
                return
            }
        }
    }

    /// Body of the last request; `URLProtocol` receives it as a stream.
    var lastBody: String? {
        guard let stream = StubURLProtocol.lastRequest?.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var buffer = [UInt8](repeating: 0, count: 4096)
        let count = stream.read(&buffer, maxLength: buffer.count)
        return String(decoding: buffer.prefix(max(count, 0)), as: UTF8.self)
    }

    var lastURL: String? { StubURLProtocol.lastRequest?.url?.absoluteString }

    @Test func rebootSendsForm() async throws {
        let service = makeService(body: #"{"error":false,"data":"ok"}"#)
        try await service.reboot(serverId: 4140)
        #expect(StubURLProtocol.lastRequest?.httpMethod == "POST")
        #expect(lastURL == "https://4vps.su/api/action/reboot")
        #expect(lastBody == "serverid=4140")
    }

    @Test func formIsPercentEncoded() async throws {
        let service = makeService(body: #"{"error":false,"data":"ok"}"#)
        try await service.reinstall(serverId: 1, imageId: 10, password: "a+b&c=d é")
        #expect(lastBody == "ostempl=10&password=a%2Bb%26c%3Dd%20%C3%A9&serverid=1")
    }

    @Test func panelsNeedNoApiKey() async throws {
        let service = makeService(apiKey: nil, body: """
        {"error":false,"data":{"panels":{
        "b.app":{"id":2,"name":"b","vmLink":"b.app"},"a.app":{"id":1,"name":"a","vmLink":"a.app"}}}}
        """)
        #expect(try await service.getPanels().map(\.id) == [1, 2])
        #expect(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test func serversArePerPanel() async throws {
        let service = makeService(body: """
        {"error":false,"data":{"serverlist":[{"id":4140,"parent":"4server","s4":null,"sid":1723,"uid":40,"tid":"13",
        "name":"MyFirstServer","price":"420","dc":7,"image":"Alma Linux 8","mem":1,"cpu":1,"disk":10,
        "ipv4":"185.143.223.29","status":"active","tname":"USA-cx01","time":1664275501,"expired":1666781101,
        "notified":null,"autoprolong":1,"deleted":0}]}}
        """)
        let server = try #require(try await service.getServers(panelId: 2).first)
        #expect(lastURL == "https://4vps.su/api/myservers?panel_id=2")
        #expect(server.tariffId == 13)
        #expect(server.price == 420)
        #expect(server.isAutoprolongEnabled)
    }

    @Test func serverInfoSurvivesIncompleteDataCenter() async throws {
        let service = makeService(body: """
        {"error":false,"data":{"serverInfo":{"id":1,"name":"s"},"dcInfo":{},"ipPrice":"199","ipList":[]}}
        """)
        let info = try await service.getServerInfo(serverId: 1)
        #expect(info.ipPrice == 199)
        #expect(info.dataCenter == nil)
    }

    @Test func dataCenterWithNumericStringsAndObjectComment() async throws {
        let service = makeService(body: """
        {"error":false,"data":{"dcList":{"1":{"id":"1","city":"","country":"","commentParsed":{},"core_price":200,
        "cpu_name":"","dc_name":"DC","description":"","disk_price":"200","eth":"","flag":"ae","frequency":"",
        "info_name":"","ip_price":"199","ipv6":0,"max_core":32,"max_disk":"900","max_ram":"64","name":"",
        "need_verification":"1","order":1,"pingdomain":"","presets":[],"presetspl":[],"ram_price":"200",
        "t_name":"AE-","title":""}}}}
        """)
        let dataCenter = try #require(try await service.getDataCenters()["1"])
        #expect(dataCenter.corePrice == "200")
        #expect(dataCenter.needVerification == true)
        #expect(dataCenter.commentParsed?.count == 1)
    }

    /// Field sets taken from a real response: `order`, `pingdomain`, `ipv6id` and `unavailable` are not always there.
    @Test(arguments: [
        (#""order":"off","pingdomain":"ping-uae.4vps.su""#, false),
        (#""ipv6id":"25""#, true),
        (#""ipv6id":"74","pingdomain":"ping-dk.4vps.su","unavailable":true"#, false)
    ])
    func dataCenterOptionalFields(fields: String, isOrderable: Bool) async throws {
        let common = """
        "city":"Город","core_price":"200","country":"Страна","cpu_name":"EPYC","dc_name":"DC","description":"",
        "disk_price":"200","eth":"2Gbit/s","flag":"xx","frequency":"3.3 GHz","info_name":"","ip_price":"199",
        "max_core":"32","max_disk":"900","max_ram":"64","periods":[{"discount":3,"period":2160}],"presets":[13],
        "presetspl":[100],"ram_price":"200","t_name":"XX-","title":"",\(fields)
        """
        let dataCenter = """
        {"id":1,"ipv6":true,"name":"XX","need_verification":false,"commentParsed":{\(common)},\(common)}
        """
        let list = makeService(body: #"{"error":false,"data":{"dcList":{"1":\#(dataCenter)}}}"#)
        #expect(try await list.getDataCenters()["1"]?.isOrderable == isOrderable)
        let tariffs = makeService(body: """
        {"error":false,"data":{"tarifList":{"1":{"clusterInfo":\(dataCenter),"presets":[]}}}}
        """)
        #expect(try await tariffs.getTariffs()["1"]?.clusterInfo.isOrderable == isOrderable)
    }

    /// Panel 2 DC #17 ("RU - Low Price") omits `eth` and `t_name`; other DCs may omit arbitrary `commentParsed` fields.
    @Test func dataCenterSurvivesMissingEthTNameAndMetadata() async throws {
        let lowPriceDC = """
        {"city":"Новосибирск","commentParsed":{"city":"Новосибирск","core_price":"400","country":"Россия",
        "cpu_name":"VPS на базе 2xE5-2696v3(Promo)","dc_name":"Low Price","groupName":"low-cost","type_ram":"DDR4"},
        "core_price":"400","country":"Россия","cpu_name":"VPS на базе 2xE5-2696v3(Promo)","dc_name":"Low Price",
        "disk_price":"400","flag":"ru","frequency":"3.6 GHz","groupName":"low-cost","id":17,"info_name":"России",
        "ip_price":"109","ipv6":false,"max_core":"10","max_disk":"120","max_ram":"12","name":"RU - Low Price",
        "need_verification":false,"order":"off","periods":[{"discount":0,"period":720}],"pingdomain":"ping-ru-nsk.4vps.su",
        "presets":[37],"presetspl":[100],"ram_price":"400","title":"Аренда VPS/VDS в России | 4VPS.SU","type_ram":"DDR4"}
        """
        let minimalDC = #"{"id":99,"name":"Minimal"}"#
        let list = makeService(body: #"{"error":false,"data":{"dcList":{"17":\#(lowPriceDC),"99":\#(minimalDC)}}}"#)
        let dcs = try await list.getDataCenters(panelId: 2)
        let dc17 = try #require(dcs["17"])
        #expect(dc17.eth == nil)
        #expect(dc17.tName == nil)
        #expect(dc17.groupName == "low-cost")
        #expect(dc17.typeRam == "DDR4")
        #expect(!dc17.isOrderable)
        #expect(dcs["99"]?.name == "Minimal")

        let tariffs = makeService(body: """
        {"error":false,"data":{"tarifList":{"17":{"clusterInfo":\(lowPriceDC),"presets":[]},
        "99":{"clusterInfo":\(minimalDC),"presets":[]}}}}
        """)
        let result = try await tariffs.getTariffs(panelId: 2)
        #expect(result["17"]?.clusterInfo.eth == nil)
        #expect(result["17"]?.clusterInfo.tName == nil)
        #expect(result["99"]?.clusterInfo.name == "Minimal")
    }

    @Test func emptyMapsArriveAsArrays() async throws {
        let service = makeService(body: #"{"error":false,"data":{"images":[]}}"#)
        #expect(try await service.getImages(tariffId: 1, dataCenterId: 2).isEmpty)
        #expect(lastURL == "https://4vps.su/api/getImages/1/2")
    }

    @Test func tariffInfo() async throws {
        let service = makeService(body: """
        {"error":false,"data":{"tarifInfo":{"id":13,"rom":10240,"disks":[{"boot_order":1,"size_mib":10240,
        "tags":[{"id":1,"name":"nvme"}]}],"ram_mib":1024,"cpu_number":1,"name":"cx01",
        "commentParsed":{"price":"420"},"osList":[1],"osNames":{"1":"NoOS"},"nameFull":"AE-cx01"}}}
        """)
        #expect(try await service.getTariffInfo(tariffId: 13, dataCenterId: 1)?.commentParsed.price == 420)
        let missing = makeService(body: #"{"error":false,"data":{"tarifInfo":[]}}"#)
        #expect(try await missing.getTariffInfo(tariffId: 0, dataCenterId: 0) == nil)
    }

    @Test func upgradePresetsAndBackupPrices() async throws {
        let presets = makeService(body: """
        {"error":false,"data":{"14":{"id":14,"name":"cx11","nameFull":"AE-cx11","price":"550","cpu_number":1,
        "ram_mib":2000,"rom_mib":20480,"ram":2,"rom":20}}}
        """)
        #expect(try await presets.getAvailableUpgradePresets(serverId: 1)["14"]?.price == 550)
        let backups = makeService(body: #"{"error":false,"data":{"1":300,"2":"200","3":100}}"#)
        #expect(try await backups.getBackupPeriods() == [.daily: 300, .weekly: 200, .monthly: 100])
    }

    @Test func autoprolongReturnsNewState() async throws {
        let service = makeService(body: #"{"error":false,"data":false}"#)
        #expect(try await service.toggleAutoprolong(serverId: 1) == false)
    }

    @Test func orderErrorCarriesRedirect() async {
        let service = makeService(body: """
        {"error":true,"errorMessage":{"redirect":"/Api/deposit/80","message":"No money"},"data":false}
        """)
        do {
            _ = try await service.buyServer(
                tariffId: 1, dataCenterId: 2, imageId: 3, name: "test", period: .month, panelId: 1
            )
            Issue.record("Expected error")
        } catch {
            guard case let .responseError(responseError) = error,
                  let responseError = responseError as? ResponseError<APIErrorMessage> else {
                Issue.record("Unexpected error: \(error)")
                return
            }
            #expect(responseError.error.redirect == "/Api/deposit/80")
            #expect(error.localizedDescription == "No money")
        }
        #expect(lastBody == "datacenter=2&name=test&ostempl=3&panel_id=1&period=720&tarif=1")
    }

    @Test func orderResult() async throws {
        let service = makeService(body: #"{"error":false,"data":{"serverid":"190568","password":"abc"}}"#)
        let order = try await service.buyServer(tariffId: 1, dataCenterId: 2, imageId: 3, name: "test")
        #expect(order.serverId == 190568)
    }

    @Test func loggerCapturesRequestResponseAndRedactsAuthorization() async throws {
        let logger = RecordingLogger()
        let service = makeService(
            apiKey: "super-secret-token",
            body: #"{"error":false,"data":"ok"}"#,
            headers: ["Content-Type": "application/json"],
            logger: logger
        )
        try await service.reboot(serverId: 4140)

        let started = try #require(logger.started.first)
        let finished = try #require(logger.finished.first)
        #expect(logger.started.count == 1)
        #expect(logger.finished.count == 1)
        #expect(started.id == finished.request.id)
        #expect(started.method == "POST")
        #expect(started.path == "action/reboot")
        #expect(started.url?.absoluteString == "https://4vps.su/api/action/reboot")
        #expect(started.headers["Authorization"] == "Bearer ***")
        #expect(!started.headers.values.contains { $0.contains("super-secret-token") })
        #expect(started.body.map { String(decoding: $0, as: UTF8.self) } == "serverid=4140")
        #expect(finished.response?.statusCode == 200)
        #expect(finished.response?.headers["Content-Type"] == "application/json")
        #expect(finished.response.map { String(decoding: $0.data, as: UTF8.self) } == #"{"error":false,"data":"ok"}"#)
        #expect(finished.error == nil)
        #expect(finished.duration >= 0)
    }

    @Test func loggerCapturesMissingApiKeyError() async throws {
        let logger = RecordingLogger()
        let service = makeService(apiKey: nil, logger: logger)
        do {
            _ = try await service.getBalance()
            Issue.record("Expected error")
        } catch {}

        let started = try #require(logger.started.first)
        let finished = try #require(logger.finished.first)
        #expect(started.id == finished.request.id)
        #expect(started.method == "GET")
        #expect(started.url?.absoluteString == "https://4vps.su/api/userBalance")
        #expect(finished.response == nil)
        guard case .missingApiKey = finished.error else {
            Issue.record("Expected missingApiKey, got \(String(describing: finished.error))")
            return
        }
    }

    @Test func loggerCapturesTransportError() async throws {
        let logger = RecordingLogger()
        let service = makeService(transportError: URLError(.notConnectedToInternet), logger: logger)
        do {
            _ = try await service.getBalance()
            Issue.record("Expected error")
        } catch {}

        let finished = try #require(logger.finished.first)
        #expect(finished.response == nil)
        guard case .requestError = finished.error else {
            Issue.record("Expected requestError, got \(String(describing: finished.error))")
            return
        }
    }

    @Test func loggerCapturesHttpDecodingAndApiErrorsWithRawResponse() async throws {
        let httpLogger = RecordingLogger()
        let httpService = makeService(statusCode: 502, body: "bad gateway", logger: httpLogger)
        _ = try? await httpService.getBalance()
        let httpEvent = try #require(httpLogger.finished.first)
        #expect(httpEvent.response?.statusCode == 502)
        #expect(httpEvent.response.map { String(decoding: $0.data, as: UTF8.self) } == "bad gateway")
        guard case .incorrectResponse = httpEvent.error else {
            Issue.record("Expected incorrectResponse, got \(String(describing: httpEvent.error))")
            return
        }

        let decodingLogger = RecordingLogger()
        let decodingService = makeService(body: #"{"error":false,"data":{"wrong":1}}"#, logger: decodingLogger)
        _ = try? await decodingService.getBalance()
        let decodingEvent = try #require(decodingLogger.finished.first)
        #expect(decodingEvent.response?.statusCode == 200)
        guard case .decodingFailure = decodingEvent.error else {
            Issue.record("Expected decodingFailure, got \(String(describing: decodingEvent.error))")
            return
        }

        let apiLogger = RecordingLogger()
        let apiService = makeService(body: #"{"error":true,"errorMessage":"Invalid token"}"#, logger: apiLogger)
        _ = try? await apiService.getBalance()
        let apiEvent = try #require(apiLogger.finished.first)
        #expect(apiEvent.response?.statusCode == 200)
        guard case .responseError = apiEvent.error else {
            Issue.record("Expected responseError, got \(String(describing: apiEvent.error))")
            return
        }
    }
}
