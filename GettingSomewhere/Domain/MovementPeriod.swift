//
//  MovementPeriod.swift
//  GettingSomewhere
//

import Foundation

/// A display window ending on the most recent day.
nonisolated enum MovementPeriod: String, CaseIterable, Identifiable, Sendable {
    case thirtyDays
    case ninetyDays
    case sixMonths
    case oneYear

    var id: Self { self }

    /// Compact label for the period control.
    var label: String {
        switch self {
        case .thirtyDays: "30D"
        case .ninetyDays: "90D"
        case .sixMonths: "6M"
        case .oneYear: "1Y"
        }
    }

    /// Spelled out, for prose beneath the headline figure.
    var title: String {
        switch self {
        case .thirtyDays: "Past 30 days"
        case .ninetyDays: "Past 90 days"
        case .sixMonths: "Past 6 months"
        case .oneYear: "Past year"
        }
    }

    private var span: (component: Calendar.Component, value: Int) {
        switch self {
        case .thirtyDays: (.day, 30)
        case .ninetyDays: (.day, 90)
        case .sixMonths: (.month, 6)
        case .oneYear: (.year, 1)
        }
    }

    /// First day of the period, inclusive, as a start-of-day date.
    func startDate(endingOn endDate: Date, calendar: Calendar = .current) -> Date {
        let lastDay = calendar.startOfDay(for: endDate)
        guard let shifted = calendar.date(byAdding: span.component, value: -span.value, to: lastDay),
              let start = calendar.date(byAdding: .day, value: 1, to: shifted)
        else { return lastDay }
        return start
    }

    /// Calendar days in the period, inclusive of both ends. Month- and
    /// year-based periods vary in length, which is the honest answer.
    func dayCount(endingOn endDate: Date, calendar: Calendar = .current) -> Int {
        let lastDay = calendar.startOfDay(for: endDate)
        let start = startDate(endingOn: lastDay, calendar: calendar)
        let days = calendar.dateComponents([.day], from: start, to: lastDay).day ?? 0
        return days + 1
    }

    /// Date format for axis labels at this zoom level.
    var axisLabelFormat: Date.FormatStyle {
        switch self {
        case .thirtyDays, .ninetyDays: .dateTime.month(.abbreviated).day()
        case .sixMonths, .oneYear: .dateTime.month(.abbreviated)
        }
    }
}
