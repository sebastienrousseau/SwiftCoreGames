/// The scores, limits and starting values of a raid.
public enum GameRules {
  /// Lives at the start of a run.
  public static let initialLives = 3
  /// Lives at the start of a run in assist mode.
  public static let assistInitialLives = 10
  /// Slice charges at the start of a run.
  public static let initialSlices = 30
  /// Most slice charges a player can hold.
  public static let maximumSlices = 30
  /// Shriek charges at the start of a run.
  public static let initialBooms = 50
  /// Most shriek charges a player can hold.
  public static let maximumBooms = 50
  /// Points for letting a pumpkin pass.
  public static let avoidedPumpkinScore = 5
  /// Points for destroying a pumpkin.
  public static let destroyedPumpkinScore = 10
  /// Points for each kind of sweet, by its index.
  public static let sweetScores = [500, 750, 1_000]
  /// Points that earn one extra life.
  public static let pointsPerExtraLife = 10_000
  /// Pumpkins kept on screen at once.
  public static let enemyCount = 6
}
