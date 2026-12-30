import Foundation

/// One result on a leaderboard.
public struct LeaderboardEntry: Identifiable, Equatable, Codable, Sendable {
  public let id: UUID
  /// Name shown on the board.
  public let playerName: String
  /// Points scored.
  public let score: Int
  /// When the score was reached; the earlier of two equal scores ranks higher.
  public let achievedAt: Date

  /// Creates an entry, by default with a new identifier and the current time.
  public init(id: UUID = UUID(), playerName: String, score: Int, achievedAt: Date = Date()) {
    self.id = id
    self.playerName = playerName
    self.score = score
    self.achievedAt = achievedAt
  }
}

/// The best results, highest first.
public struct Leaderboard: Equatable, Codable, Sendable {
  /// The entries, best first.
  public private(set) var entries: [LeaderboardEntry]
  /// Most entries the board keeps.
  public let capacity: Int

  /// Creates a board that ranks `entries` and keeps the best `capacity`.
  public init(entries: [LeaderboardEntry] = [], capacity: Int = 10) {
    self.capacity = max(1, capacity)
    self.entries = Array(Self.ranked(entries).prefix(max(1, capacity)))
  }

  /// Adds an entry and returns its rank from 1, or `nil` when it did not make the board.
  @discardableResult public mutating func submit(_ entry: LeaderboardEntry) -> Int? {
    entries.append(entry)
    entries = Array(Self.ranked(entries).prefix(capacity))
    return entries.firstIndex(where: { $0.id == entry.id }).map { $0 + 1 }
  }

  /// The highest score, or 0 for an empty board.
  public var bestScore: Int { entries.first?.score ?? 0 }

  private static func ranked(_ values: [LeaderboardEntry]) -> [LeaderboardEntry] {
    values.sorted {
      if $0.score != $1.score { return $0.score > $1.score }
      if $0.achievedAt != $1.achievedAt { return $0.achievedAt < $1.achievedAt }
      return $0.id.uuidString < $1.id.uuidString
    }
  }
}
