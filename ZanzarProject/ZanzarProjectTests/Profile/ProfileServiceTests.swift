import Foundation
import Testing
@testable import ZanzarProject

@MainActor
@Suite("ProfileService")
struct ProfileServiceTests {
    private static let readmeJSON = """
    {
      "username": "tiago",
      "checkInCount": 12,
      "itinerariesCount": 2,
      "stampsCount": 9,
      "recentCheckIns": [
        {
          "placeId": "ChIJ1",
          "placeName": "Bar do Zé",
          "datetime": "2026-10-05T18:30:00.000Z",
          "imageUrl": "https://img.example/a.jpg",
          "stamp": { "stampId": "stamp_bar", "imageUrl": "/assets/stamps/bar.png" },
          "impressionTag": "happy"
        },
        {
          "placeId": "ChIJ2",
          "placeName": null,
          "datetime": "2026-10-04T10:00:00Z",
          "imageUrl": null,
          "stamp": null
        },
        {
          "placeId": "ChIJ3",
          "placeName": "Lugar novo",
          "datetime": "2026-10-03T10:00:00.000Z",
          "imageUrl": null,
          "stamp": { "stampId": "stamp_future", "imageUrl": "/assets/stamps/future.png" }
        }
      ]
    }
    """

    // MARK: - Mapping

    @Test("maps the backend payload to the domain profile")
    func mapsSummary() throws {
        let profile = try Self.decodeProfile(Self.readmeJSON)

        #expect(profile.summary == ProfileSummary(name: "tiago", checkInCount: 12, itineraryCount: 2, sealCount: 9))
        #expect(profile.recentCheckIns.count == 3)
    }

    @Test("accepts the legacy completedItinerariesCount key")
    func decodesLegacyItineraryCount() throws {
        let json = """
        {
          "username": "tiago", "checkInCount": 2, "completedItinerariesCount": 4, "stampsCount": 1,
          "recentCheckIns": []
        }
        """

        let profile = try Self.decodeProfile(json)

        #expect(profile.summary.itineraryCount == 4)
    }

    @Test("prefers itinerariesCount when the legacy key is also present")
    func prefersCurrentItineraryCount() throws {
        let json = """
        {
          "username": "tiago", "checkInCount": 2, "itinerariesCount": 7,
          "completedItinerariesCount": 4, "stampsCount": 1, "recentCheckIns": []
        }
        """

        let profile = try Self.decodeProfile(json)

        #expect(profile.summary.itineraryCount == 7)
    }

    @Test("maps null and unknown impression tags")
    func mapsImpressionTags() throws {
        let json = """
        {
          "username": "tiago", "checkInCount": 2, "itinerariesCount": 0, "stampsCount": 0,
          "recentCheckIns": [
            { "placeId": "ChIJ1", "datetime": "2026-10-05T18:30:00Z", "impressionTag": null },
            { "placeId": "ChIJ2", "datetime": "2026-10-04T10:00:00Z", "impressionTag": "not-a-tag" }
          ]
        }
        """
        let checkIns = try Self.decodeProfile(json).recentCheckIns

        #expect(checkIns[0].impressionTag == nil)
        #expect(checkIns[1].impressionTag == nil)
    }

    @Test("maps check-in fields, including fractional-second dates and nullable values")
    func mapsCheckIns() throws {
        let checkIns = try Self.decodeProfile(Self.readmeJSON).recentCheckIns

        #expect(checkIns[0].placeName == "Bar do Zé")
        #expect(checkIns[0].photoURL == URL(string: "https://img.example/a.jpg"))
        #expect(checkIns[0].sealCategory == .bar)
        #expect(checkIns[0].impressionTag == .happy)
        #expect(checkIns[0].date == Date(timeIntervalSince1970: 1_791_225_000))

        #expect(checkIns[1].placeName == nil)
        #expect(checkIns[1].photoURL == nil)
        #expect(checkIns[1].sealCategory == nil)
        #expect(checkIns[1].date == Date(timeIntervalSince1970: 1_791_108_000))
    }

    @Test("an unknown stamp id shows no seal instead of a wrong one")
    func unknownStampHasNoSeal() throws {
        let checkIns = try Self.decodeProfile(Self.readmeJSON).recentCheckIns

        #expect(checkIns[2].sealCategory == nil)
    }

    @Test("the special stamp is told apart from the ordinary seal of its category")
    func mapsSpecialStamp() throws {
        let json = Self.readmeJSON.replacingOccurrences(of: "stamp_future", with: "stamp_macro")

        let checkIns = try Self.decodeProfile(json).recentCheckIns

        #expect(checkIns[2].specialSeal == .macro)
        #expect(checkIns[2].sealCategory == .curiosity)
        #expect(checkIns[0].specialSeal == nil)
    }

    @Test("check-in ids are unique per place and moment")
    func checkInIDsAreUnique() throws {
        let checkIns = try Self.decodeProfile(Self.readmeJSON).recentCheckIns

        #expect(Set(checkIns.map(\.id)).count == checkIns.count)
    }

    @Test("a check-in opens the place detail with the place id and no distance")
    func checkInMapsToPlace() throws {
        let checkIn = try Self.decodeProfile(Self.readmeJSON).recentCheckIns[0]

        #expect(checkIn.placeID == "ChIJ1")
        #expect(checkIn.mapPlace.id == "ChIJ1")
        #expect(checkIn.mapPlace.category == .bar)
        #expect(checkIn.mapPlace.distanceMeters == nil)
    }

    @Test("a check-in with an unparseable datetime is dropped without failing the profile")
    func invalidDateIsSkipped() throws {
        let json = Self.readmeJSON.replacingOccurrences(of: "2026-10-04T10:00:00Z", with: "yesterday")

        let profile = try Self.decodeProfile(json)

        #expect(profile.summary.name == "tiago")
        #expect(profile.recentCheckIns.count == 2)
    }

    @Test("repeated check-ins keep unique ids")
    func duplicateCheckInsGetUniqueIDs() throws {
        let json = """
        {
          "username": "tiago", "checkInCount": 2, "itinerariesCount": 0, "stampsCount": 0,
          "recentCheckIns": [
            { "placeId": "ChIJ1", "datetime": "2026-10-05T18:30:00Z" },
            { "placeId": "ChIJ1", "datetime": "2026-10-05T18:30:00Z" }
          ]
        }
        """

        let checkIns = try Self.decodeProfile(json).recentCheckIns

        #expect(checkIns.count == 2)
        #expect(Set(checkIns.map(\.id)).count == 2)
    }

    // MARK: - Requests

    @Test("fetchProfile requests the user's profile path with the limit")
    func fetchProfileRequest() async throws {
        let client = StubNetworkClient(responseJSON: Self.readmeJSON)
        let service = ProfileService(client: client)

        let profile = try await service.fetchProfile(userID: "user-1", limit: 4)

        #expect(client.lastGetPath == "user/user-1/profile")
        #expect(client.lastQueryItems == [URLQueryItem(name: "limit", value: "4")])
        #expect(profile.summary.name == "tiago")
    }

    @Test("fetchProfile refuses a user id that would add path segments")
    func fetchProfileRejectsMalformedUserID() async {
        let client = StubNetworkClient(responseJSON: Self.readmeJSON)
        let service = ProfileService(client: client)

        await #expect(throws: APIError.self) {
            try await service.fetchProfile(userID: "../logout", limit: 4)
        }
        #expect(client.lastGetPath == nil)
    }

    @Test("logout posts to /logout without a body")
    func logoutRequest() async throws {
        let client = StubNetworkClient(responseJSON: "{}")
        let service = ProfileService(client: client)

        try await service.logout()

        #expect(client.lastEmptyPath == "logout")
        #expect(client.lastEmptyMethod == .post)
    }

    @Test("logout propagates server errors")
    func logoutPropagatesErrors() async {
        let client = StubNetworkClient(responseJSON: "{}")
        client.emptyError = APIError.httpStatus(401, message: nil)
        let service = ProfileService(client: client)

        await #expect(throws: APIError.self) {
            try await service.logout()
        }
    }

    private static func decodeProfile(_ json: String) throws -> Profile {
        try JSONDecoder().decode(ProfileAPIResponse.self, from: Data(json.utf8)).makeProfile()
    }
}

/// Records the calls it receives; `get` decodes whatever JSON it was given.
private final class StubNetworkClient: NetworkClient, @unchecked Sendable {
    private let responseJSON: String
    var emptyError: Error?

    private(set) var lastGetPath: String?
    private(set) var lastQueryItems: [URLQueryItem]?
    private(set) var lastEmptyPath: String?
    private(set) var lastEmptyMethod: HTTPMethod?

    init(responseJSON: String) {
        self.responseJSON = responseJSON
    }

    func get<Response: Decodable>(path: String, queryItems: [URLQueryItem]) async throws -> Response {
        lastGetPath = path
        lastQueryItems = queryItems
        return try JSONDecoder().decode(Response.self, from: Data(responseJSON.utf8))
    }

    func send<Body: Encodable, Response: Decodable>(
        path: String,
        method: HTTPMethod,
        body: Body
    ) async throws -> Response {
        try JSONDecoder().decode(Response.self, from: Data(responseJSON.utf8))
    }

    func sendWithoutResponse(path: String, method: HTTPMethod) async throws {
        lastEmptyPath = path
        lastEmptyMethod = method
        if let emptyError { throw emptyError }
    }
}
