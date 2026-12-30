import Foundation

/// The player's saved preferences.
public struct GameSettings: Codable, Equatable, Sendable {
  /// Whether music plays.
  public var musicEnabled: Bool
  /// Whether sound effects play.
  public var effectsEnabled: Bool
  /// Whether the device vibrates.
  public var vibrationEnabled: Bool
  /// Whether captions are shown.
  public var captionsEnabled: Bool
  /// Whether motion effects are reduced.
  public var reducedMotionEnabled: Bool
  /// Whether the screen shakes on impact.
  public var screenShakeEnabled: Bool
  /// Whether high-contrast colours are used.
  public var highContrastEnabled: Bool
  /// Whether tilting the device moves the ghost.
  public var tiltControlsEnabled: Bool
  /// Whether controls are laid out for the left hand.
  public var leftHandedControls: Bool
  /// Multiplier applied to movement input.
  public var inputSensitivity: Double
  /// Whether assist mode makes the game easier.
  public var assistModeEnabled: Bool

  /// Creates settings; every argument has the default a new player gets.
  public init(
    musicEnabled: Bool = true,
    effectsEnabled: Bool = true,
    vibrationEnabled: Bool = true,
    captionsEnabled: Bool = true,
    reducedMotionEnabled: Bool = false,
    screenShakeEnabled: Bool = true,
    highContrastEnabled: Bool = false,
    tiltControlsEnabled: Bool = true,
    leftHandedControls: Bool = false,
    inputSensitivity: Double = 1,
    assistModeEnabled: Bool = false
  ) {
    self.musicEnabled = musicEnabled
    self.effectsEnabled = effectsEnabled
    self.vibrationEnabled = vibrationEnabled
    self.captionsEnabled = captionsEnabled
    self.reducedMotionEnabled = reducedMotionEnabled
    self.screenShakeEnabled = screenShakeEnabled
    self.highContrastEnabled = highContrastEnabled
    self.tiltControlsEnabled = tiltControlsEnabled
    self.leftHandedControls = leftHandedControls
    self.inputSensitivity = min(1.5, max(0.5, inputSensitivity))
    self.assistModeEnabled = assistModeEnabled
  }

  private enum CodingKeys: String, CodingKey {
    case musicEnabled
    case effectsEnabled
    case vibrationEnabled
    case captionsEnabled
    case reducedMotionEnabled
    case screenShakeEnabled
    case highContrastEnabled
    case tiltControlsEnabled
    case leftHandedControls
    case inputSensitivity
    case assistModeEnabled
  }

  public init(from decoder: Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      musicEnabled: try values.decodeIfPresent(Bool.self, forKey: .musicEnabled) ?? true,
      effectsEnabled: try values.decodeIfPresent(Bool.self, forKey: .effectsEnabled) ?? true,
      vibrationEnabled: try values.decodeIfPresent(Bool.self, forKey: .vibrationEnabled) ?? true,
      captionsEnabled: try values.decodeIfPresent(Bool.self, forKey: .captionsEnabled) ?? true,
      reducedMotionEnabled: try values.decodeIfPresent(Bool.self, forKey: .reducedMotionEnabled)
        ?? false,
      screenShakeEnabled: try values.decodeIfPresent(Bool.self, forKey: .screenShakeEnabled)
        ?? true,
      highContrastEnabled: try values.decodeIfPresent(Bool.self, forKey: .highContrastEnabled)
        ?? false,
      tiltControlsEnabled: try values.decodeIfPresent(Bool.self, forKey: .tiltControlsEnabled)
        ?? true,
      leftHandedControls: try values.decodeIfPresent(Bool.self, forKey: .leftHandedControls)
        ?? false,
      inputSensitivity: try values.decodeIfPresent(Double.self, forKey: .inputSensitivity) ?? 1,
      assistModeEnabled: try values.decodeIfPresent(Bool.self, forKey: .assistModeEnabled) ?? false
    )
  }
}
