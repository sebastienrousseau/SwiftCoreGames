/// The score, lives and charges of one run.
public struct GameSession: Equatable, Codable, Sendable {
  /// Points earned so far.
  public private(set) var score = 0
  /// Lives left.
  public private(set) var lives = GameRules.initialLives
  /// Slice charges left.
  public private(set) var slices = GameRules.initialSlices
  /// Shriek charges left.
  public private(set) var booms = GameRules.initialBooms
  /// Points counted toward the next extra life.
  public private(set) var pointsTowardExtraLife = 0

  /// Starts a run; each argument is clamped to the range the rules allow.
  public init(
    lives: Int = GameRules.initialLives,
    slices: Int = GameRules.initialSlices,
    booms: Int = GameRules.initialBooms
  ) {
    self.lives = max(1, lives)
    self.slices = max(0, min(GameRules.maximumSlices, slices))
    self.booms = max(0, min(GameRules.maximumBooms, booms))
  }
  /// Whether the run has no lives left.
  public var isGameOver: Bool { lives <= 0 }

  /// Scores a pumpkin that passed the ghost and returns the points.
  @discardableResult public mutating func avoidPumpkin() -> Int {
    addScore(GameRules.avoidedPumpkinScore)
  }

  /// Takes one life; returns `false` when the run is already over.
  @discardableResult public mutating func collideWithPumpkin() -> Bool {
    guard !isGameOver else { return false }
    lives -= 1
    return true
  }

  /// Spends a slice charge to destroy a pumpkin; returns `false` when there is none.
  @discardableResult public mutating func slicePumpkin() -> Bool {
    guard useSliceCharge() else { return false }
    addScore(GameRules.destroyedPumpkinScore)
    return true
  }

  /// Spends a slice charge without scoring; returns `false` when there is none.
  @discardableResult public mutating func useSliceCharge() -> Bool {
    guard slices > 0, !isGameOver else { return false }
    slices -= 1
    return true
  }

  /// Spends a shriek charge to destroy a pumpkin; returns `false` when there is none.
  @discardableResult public mutating func boomPumpkin() -> Bool {
    guard useBoomCharge() else { return false }
    addScore(GameRules.destroyedPumpkinScore)
    return true
  }

  /// Spends a shriek charge without scoring; returns `false` when there is none.
  @discardableResult public mutating func useBoomCharge() -> Bool {
    guard booms > 0, !isGameOver else { return false }
    booms -= 1
    return true
  }

  /// Scores a sweet of the given kind; returns 0 for an unknown kind.
  @discardableResult public mutating func collectSweet(kind: Int) -> Int {
    guard GameRules.sweetScores.indices.contains(kind), !isGameOver else { return 0 }
    return addScore(GameRules.sweetScores[kind])
  }

  /// Adds bonus points and returns the points added.
  @discardableResult public mutating func awardBonus(_ points: Int) -> Int {
    guard !isGameOver else { return 0 }
    return addScore(points)
  }

  /// Adds slice charges, up to the limit.
  public mutating func rechargeSlices(_ amount: Int = 2) {
    slices = min(GameRules.maximumSlices, slices + max(0, amount))
  }

  /// Adds shriek charges, up to the limit.
  public mutating func rechargeBooms(_ amount: Int = 1) {
    booms = min(GameRules.maximumBooms, booms + max(0, amount))
  }

  @discardableResult private mutating func addScore(_ points: Int) -> Int {
    guard points > 0 else { return 0 }
    score += points
    pointsTowardExtraLife += points
    while pointsTowardExtraLife >= GameRules.pointsPerExtraLife {
      lives += 1
      pointsTowardExtraLife -= GameRules.pointsPerExtraLife
    }
    return points
  }
}
