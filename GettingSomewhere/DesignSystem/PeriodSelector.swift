//
//  PeriodSelector.swift
//  GettingSomewhere
//

import SwiftUI

/// Typographic tabs rather than a segmented control: the stock control is a
/// heavy grey slab directly beneath the title, and it reads as a form field
/// rather than as a dimension of the analysis. The underline is neutral so the
/// accent keeps meaning one thing — the trend line.
struct PeriodSelector: View {
    @Binding var selection: MovementPeriod
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 22) {
            ForEach(MovementPeriod.allCases) { period in
                let isSelected = period == selection
                Button {
                    // Deliberately unanimated: an animated transaction here
                    // reaches the chart too, and Swift Charts responds by
                    // morphing one period's bars into another's.
                    selection = period
                } label: {
                    Text(period.label)
                        .font(.subheadline.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                        // The rule is an overlay rather than a stacked sibling:
                        // a Capsule has no intrinsic width, so as a sibling it
                        // stretches and drags the whole row apart.
                        .padding(.bottom, 6)
                        .overlay(alignment: .bottom) {
                            if isSelected {
                                Capsule()
                                    .fill(Color.primary)
                                    .frame(height: 1.5)
                                    .matchedGeometryEffect(id: "selectedPeriod", in: namespace)
                            }
                        }
                        // Outside the overlay, so the tap target can reach 44pt
                        // without pushing the rule away from its label.
                        .padding(.vertical, 9)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(period.title)
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
        // Scoped to the selector, so only the rule slides.
        .animation(.snappy(duration: 0.25), value: selection)
    }
}

#Preview {
    @Previewable @State var period = MovementPeriod.ninetyDays
    PeriodSelector(selection: $period)
}
