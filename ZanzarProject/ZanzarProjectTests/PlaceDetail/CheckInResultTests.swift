import Foundation
import Testing
@testable import ZanzarProject

@MainActor
@Suite("CheckInResult")
struct CheckInResultTests {
    private static let responseJSON = """
    {
      "stampIdGranted": "stamp_bar",
      "isNewStamp": true,
      "itineraryProgress": { "completedSlots": 2, "totalSlots": 5 },
      "isItineraryCompleted": false
    }
    """

    @Test("maps the synchronous check-in payload")
    func mapsResponse() throws {
        let result = try Self.decode(Self.responseJSON)

        #expect(result.stampID == "stamp_bar")
        #expect(result.isNewStamp)
        #expect(result.sealCategory == .bar)
        #expect(result.completedItinerarySlots == 2)
        #expect(result.totalItinerarySlots == 5)
        #expect(result.isItineraryCompleted == false)
    }

    @Test("maps a payload without itinerary progress")
    func mapsWithoutItineraryProgress() throws {
        let json = """
        {
          "stampIdGranted": "stamp_park",
          "isNewStamp": false,
          "itineraryProgress": null,
          "isItineraryCompleted": false
        }
        """

        let result = try Self.decode(json)

        #expect(result.isNewStamp == false)
        #expect(result.completedItinerarySlots == nil)
        #expect(result.totalItinerarySlots == nil)
    }

    @Test("a special stamp keeps its own art and the category of its place")
    func mapsSpecialStamp() throws {
        let result = try Self.decode(Self.responseJSON.replacingOccurrences(of: "stamp_bar", with: "stamp_macro"))

        #expect(result.specialSeal == .macro)
        #expect(result.sealCategory == .curiosity)
    }

    @Test("the place payload carries the stamp it grants")
    func decodesPlaceStampID() throws {
        let json = #"{ "category": "curiosity", "stampId": "stamp_macro" }"#

        let zanzar = try JSONDecoder().decode(PlaceDetailZanzarResponse.self, from: Data(json.utf8))

        #expect(zanzar.stampId.flatMap(SpecialSeal.init(rawValue:)) == .macro)
    }

    private static func decode(_ json: String) throws -> CheckInResult {
        try JSONDecoder().decode(CheckInAPIResponse.self, from: Data(json.utf8)).makeCheckInResult()
    }
}
