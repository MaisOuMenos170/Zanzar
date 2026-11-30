import SwiftUI

struct ProfileSealsSection: View {
    /// One check-in per distinct seal, newest first.
    let checkIns: [ProfileCheckIn]
    let onSeeMore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "profile.sealsSection.title", onSeeMore: onSeeMore)

            if checkIns.isEmpty {
                ListEmptyState(message: "profile.sealsSection.empty")
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(checkIns) { checkIn in
                            if let category = checkIn.sealCategory {
                                PlaceCategorySealView(category: category, size: 90, specialSeal: checkIn.specialSeal)
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                // Seals scrolling out of the 16pt margin are not cut at its edge, they slide off the screen.
                .scrollClipDisabled()
            }
        }
    }
}

#if DEBUG
#Preview {
    ProfileSealsSection(checkIns: Profile.preview.recentCheckIns, onSeeMore: {})
        .padding()
        .background(Color.profileBackground)
}
#endif
