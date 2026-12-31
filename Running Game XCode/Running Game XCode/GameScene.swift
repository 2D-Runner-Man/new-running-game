import SpriteKit
import UIKit
import AVFoundation
    
class GameScene: SKScene {
    
    // MARK: - Scrolling Background
    var background1 = SKSpriteNode()
    var background2 = SKSpriteNode()

    let backgroundSpeed: CGFloat = 100
    let backgroundOverlap: CGFloat = 2
    
    // MARK: - Character Animation Frames
    var idleTextures: [SKTexture] = []
    var runTextures: [SKTexture] = []
    var hitTextures: [SKTexture] = []

    var jumpUpTexture = SKTexture(imageNamed: "redBoyJumpUp")
    var jumpFallTexture = SKTexture(imageNamed: "redBoyJumpFall")

    var isHitAnimating = false
    let hitAnimationDuration: TimeInterval = 0.35

    var currentAnimation = ""
    var facingRight = true

    // MARK: - Player
    var player = SKSpriteNode()

    let playerSpeed: CGFloat = 250
    let groundHeight: CGFloat = 70
    
    // MARK: - Player Lives
    var lives = 5
    var isInvincible = false

    let invincibilityDuration: TimeInterval = 2.0
    var lifeIcons: [SKSpriteNode] = []
    
#if DEBUG

    // MARK: - Keyboard Controls
    func handleKeyDown(_ keyCode: UIKeyboardHIDUsage) {

        guard currentScreen == .playing,
              !isGameOver,
              !isLevelTransitioning else { return }

        // Pause or resume using Escape
        if keyCode == .keyboardEscape {
            togglePause()
            return
        }

        guard !isGamePaused else { return }

        switch keyCode {

        case .keyboardLeftArrow:
            movingLeft = true

        case .keyboardRightArrow:
            movingRight = true

        case .keyboardSpacebar:
            jump()

        default:
            break
        }
    }

    // MARK: - Keyboard Release
    func handleKeyUp(_ keyCode: UIKeyboardHIDUsage) {

        switch keyCode {

        case .keyboardLeftArrow:
            movingLeft = false

        case .keyboardRightArrow:
            movingRight = false

        default:
            break
        }
    }

    #endif
    
    // MARK: - Movement
    var movingLeft = false
    var movingRight = false
    
    // MARK: - Jumping
    var verticalVelocity: CGFloat = 0
    var isJumping = false

    let gravity: CGFloat = -1200
    let jumpVelocity: CGFloat = 750
    
    // MARK: - Jump
    func jump() {

        if !isJumping {
            verticalVelocity = jumpVelocity
            isJumping = true
        }
    }
    
    // MARK: - Touch Controls
    var leftButton = SKShapeNode()
    var jumpButton = SKShapeNode()
    var rightButton = SKShapeNode()

    // Track multiple fingers independently
    var activeTouches: [UITouch: String] = [:]
    
    // MARK: - Preload Game Textures
    func preloadGameTextures(
        completion: @escaping () -> Void
    ) {

        var textures: [SKTexture] = []

        textures.append(contentsOf: coinTextures)
        textures.append(contentsOf: superCoinTextures)
        textures.append(contentsOf: flappyBirdTextures)
        textures.append(contentsOf: grumpyTextures)

        textures.append(SKTexture(imageNamed: "bee1"))
        textures.append(SKTexture(imageNamed: "bee2"))

        textures.append(SKTexture(imageNamed: "grassBackground"))
        textures.append(SKTexture(imageNamed: "mountainBackground"))
        textures.append(SKTexture(imageNamed: "desertBackground"))

        SKTexture.preload(textures) {
            DispatchQueue.main.async {
                completion()
            }
        }
    }

    // MARK: - Coins
    let coinTextures: [SKTexture] = (1...6).map {
        SKTexture(imageNamed: "Coin\($0)")
    }
    
    lazy var superCoinTextures: [SKTexture] = (1...6).map {
        GameScene.outlinedCoinTexture(
            imageNamed: "SuperCoin\($0)",
            thickness: 4
        )
    }
    
    var coins: [SKSpriteNode] = []
    
    let coinsPerGroup = 3
    let coinSpacing: CGFloat = 45
    let coinSafetyGap: CGFloat = 25
    
    // MARK: - Coin Sound
    var coinSoundPlayer: AVAudioPlayer?

    var coinSpawnTimer: TimeInterval = 0
    let coinSpawnInterval: TimeInterval = 3.0
    
    let coinSpeed: CGFloat = 180
    let coinSize = CGSize(width: 30, height: 30)
    
    // MARK: - Super Coins
    var superCoins: [SKSpriteNode] = []

    var superCoinSpawnTimer: TimeInterval = 0
    let superCoinSpawnInterval: TimeInterval = 6.0

    let superCoinSpeed: CGFloat = 180
    let superCoinSize = CGSize(width: 40, height: 40)
    
    // MARK: - Shared Coin Spawn Area
    let coinMinimumY: CGFloat = 180
    let coinMaximumY: CGFloat = 400
    
    // MARK: - Power-Ups
    enum PowerUpType: String, CaseIterable {
        case fist
        case health
        case shield
    }

    var powerUps: [SKSpriteNode] = []

    var powerUpSpawnTimer: TimeInterval = 0
    var powerUpSpawnInterval: TimeInterval = 20

    let powerUpSpeed: CGFloat = 180
    let powerUpSize = CGSize(width: 40, height: 40)
    
    let powerUpSafetyGap: CGFloat = 25

    // Fist Power-Up
    var isFistActive = false
    var fistTimeRemaining: TimeInterval = 0
    let fistDuration: TimeInterval = 15
    
    var fistAura: SKShapeNode?
    var isFistFlashing = false

    let fistWarningDuration: TimeInterval = 3
    
    var fistSoundPlayer: AVAudioPlayer?
    
    lazy var fistYellowShader = SKShader(source: """
        void main() {

            vec4 pixel = texture2D(u_texture, v_tex_coord);

            float brightness = max(
                pixel.r,
                max(pixel.g, pixel.b)
            );

            float yellowMask = step(
                0.15 * pixel.a,
                brightness
            );

            vec3 finalColor = vec3(
                yellowMask,
                yellowMask,
                0.0
            );

            gl_FragColor = vec4(
                finalColor * pixel.a,
                pixel.a
            );
        }
    """)
    
    var healthSoundPlayer: AVAudioPlayer?

    // Shield Power-Up
    var isShieldActive = false
    var shieldBarrier: SKShapeNode?
    
    var shieldSoundPlayer: AVAudioPlayer?
    
    
    // MARK: - Playable Characters
    enum PlayableCharacter: String, CaseIterable {
        case redBoy
        case chineseBoy
        case cat
    }

    var selectedCharacter: PlayableCharacter = .redBoy
    
    // MARK: - Level System
    var currentLevel = 1

    let levelTwoRequiredScore = 20000
    let levelThreeRequiredScore = 50000
    
    // MARK: - Skull-Biting Enemies
    var skullEnemies: [SKSpriteNode] = []
    var skullTextures: [SKTexture] = []

    var skullSpawnTimer: TimeInterval = 0
    let skullSpawnInterval: TimeInterval = 4.0

    let skullSpeed: CGFloat = 200
    let skullSize = CGSize(width: 55, height: 55)
    
    var skullSoundPlayer: AVAudioPlayer?
    
    var isLevelTransitioning = false
    
    // MARK: - Apple Monster Enemies
    var appleEnemies: [SKSpriteNode] = []
    var appleSpawnTimer: TimeInterval = 0

    let appleSpawnInterval: TimeInterval = 6.0
    let appleSpeed: CGFloat = 150

    let appleSize = CGSize(width: 60, height: 70)
    
    // MARK: - Land Monster
    var landEnemies: [SKSpriteNode] = []
    var landSpawnTimer: TimeInterval = 0

    let landMinimumSpawnInterval: TimeInterval = 6.0
    let landMaximumSpawnInterval: TimeInterval = 10.0

    var landSpawnInterval: TimeInterval = Double.random(in: 6.0...10.0)

    let landSize = CGSize(width: 45, height: 45)
    
    // MARK: - Grumpy Monster Enemies
    var grumpyEnemies: [SKSpriteNode] = []

    var grumpySpawnTimer: TimeInterval = 0
    let grumpySpawnInterval: TimeInterval = 8.0

    let grumpySpeed: CGFloat = 150
    let grumpyFallSpeed: CGFloat = 450

    let grumpySize = CGSize(width: 65, height: 60)

    lazy var grumpyTextures: [SKTexture] = (1...8).map {
        SKTexture(imageNamed: "Grumpy\($0)")
    }
    
    let grumpyWarningDuration: TimeInterval = 1.0
    let grumpyEnemySafetyGap: CGFloat = 25

    var grumpyWarning: SKNode?
    
    // MARK: - Bee Enemies
    var beeEnemies: [SKSpriteNode] = []
    var beeSpawnTimer: TimeInterval = 0
    let beeSpawnInterval: TimeInterval = 5
    let beeSpeed: CGFloat = 250
    
    // MARK: - Flappy Bird Enemies
    var flappyBirdEnemies: [SKSpriteNode] = []

    var flappyBirdSpawnTimer: TimeInterval = 0
    let flappyBirdSpawnInterval: TimeInterval = 7.0

    let flappyBirdSpeed: CGFloat = 200

    let flappyBirdSize = CGSize(width: 75, height: 60)

    lazy var flappyBirdTextures: [SKTexture] = (1...4).map {
        SKTexture(imageNamed: "flappyBird\($0)")
    }
    
    // MARK: - Scoring
    var score = 0
    var scoreTimer: TimeInterval = 0
    
    var highScore = UserDefaults.standard.integer(
        forKey: "runningGameHighScore"
    )

    let scoreLabel = SKLabelNode(fontNamed: "Arial-BoldMT")
    
    // MARK: - Level Achievement Celebration
    var hasCelebratedLevel = false
    var isCelebratingLevel = false
    var nextLevelSoundPlayer: AVAudioPlayer?

    // MARK: - Game Over
    var isGameOver = false
    var gameOverSoundPlayer: AVAudioPlayer?
    
    // MARK: - Pause System
    var isGamePaused = false
    var pauseButton = SKShapeNode()
    
    // MARK: - Music Toggle
    var musicButton = SKShapeNode()
    var musicIcon = SKSpriteNode()

    var isMusicMuted = UserDefaults.standard.bool(
        forKey: "runningGameMusicMuted"
    )

    // MARK: - Frame Timing
    var lastUpdateTime: TimeInterval = 0
    
    // MARK: - Background Music
    var backgroundMusic: AVAudioPlayer?
    
    var currentScreen: GameScreen = .start
    var playerName = ""
    
    // MARK: All Screens
    enum GameScreen {
        case start
        case controls
        case characterSelection
        case nameEntry
        case playing
        case scoreResults
        case gameOver
    }
    
    // MARK: - Configure Audio Session
    func configureAudioSession() {

        do {
            let audioSession = AVAudioSession.sharedInstance()

            try audioSession.setCategory(
                .playback,
                mode: .default,
                options: []
            )

            try audioSession.setActive(true)

        } catch {
            print("Audio session error: \(error)")
        }
    }
    
    // MARK: - Play Background Music
    func playBackgroundMusic() {

        guard let musicURL = Bundle.main.url(
            forResource: "backgroundMusic",
            withExtension: "mp3",
        ) else {
            print("Background music file not found")
            return
        }

        do {
            backgroundMusic = try AVAudioPlayer(contentsOf: musicURL)

            backgroundMusic?.numberOfLoops = -1
            backgroundMusic?.volume = 0.5
            backgroundMusic?.prepareToPlay()
            
            if !isMusicMuted {
                backgroundMusic?.play()
            }

        } catch {
            print("Unable to play background music: \(error)")
        }
    }
    
    // MARK: - Stop Background Music
    func stopBackgroundMusic() {
        backgroundMusic?.stop()
        backgroundMusic = nil
    }
    
    func showStartScreen() {

        currentScreen = .start

        let overlay = SKNode()
        overlay.name = "startScreen"
        overlay.zPosition = 300

        // Title screen background image
        let titleBackground = SKSpriteNode(
            // imageNamed: "titleScreenBackground"
            imageNamed: "titleBackgroundScreen"
        )

        titleBackground.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )

        titleBackground.size = size
        titleBackground.zPosition = 0

        overlay.addChild(titleBackground)

        let playButton = SKShapeNode(
            rectOf: CGSize(width: 180, height: 55),
            cornerRadius: 10
        )

        playButton.name = "playButton"
        playButton.fillColor = .white
        playButton.strokeColor = .black
        playButton.lineWidth = 3
        playButton.zPosition = 2
        playButton.position = CGPoint(
            // Old Title Screen
            // x: size.width / 2 + 100,  // Move right
            // y: size.width / 2 - 330  // Move down
            // New Title Screen
            x: size.width / 2 - 300,  // Move right
            y: size.width / 2 - 360  // Move down
        )

        let playLabel = SKLabelNode(fontNamed: "Arial-BoldMT")
        playLabel.text = "PLAY"
        playLabel.name = "playButton"
        playLabel.fontSize = 25
        playLabel.fontColor = .black
        playLabel.verticalAlignmentMode = .center

        playButton.addChild(playLabel)
        overlay.addChild(playButton)
        
        // Slowly zoom the PLAY button in and out
        let zoomIn = SKAction.scale(to: 1.20, duration: 1.0)
        let zoomOut = SKAction.scale(to: 1.0, duration: 1.0)

        let pulseAnimation = SKAction.sequence([
            zoomIn,
            zoomOut
        ])

        playButton.run(
            SKAction.repeatForever(pulseAnimation),
            withKey: "playButtonPulse"
        )

        addChild(overlay)
    }
    
    func showControlsScreen() {
        currentScreen = .controls

        let overlay = SKNode()
        overlay.name = "controlsScreen"
        overlay.zPosition = 300

        // Controls screen background
        let controlsBackground = SKSpriteNode(
            imageNamed: "controlsScreenBackground"
        )

        controlsBackground.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )

        controlsBackground.size = size
        controlsBackground.zPosition = 0

        overlay.addChild(controlsBackground)

        addChild(overlay)
    }
    
    // MARK: - Character Selection Screen
    func showCharacterSelectionScreen() {

        currentScreen = .characterSelection

        let overlay = SKNode()
        overlay.name = "characterSelectionScreen"
        overlay.zPosition = 300

        // Background
        let background = SKSpriteNode(
            color: .darkGray,
            size: size
        )

        background.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )

        overlay.addChild(background)

        // Title
        let title = SKLabelNode(fontNamed: "Matemasie-Regular")
        title.text = "SELECT YOUR CHARACTER"
        title.fontSize = 40
        title.fontColor = .white

        title.position = CGPoint(
            x: size.width / 2,
            y: size.height - 105
        )

        title.zPosition = 1
        overlay.addChild(title)

        let characters: [(PlayableCharacter, String, String)] = [
            (.redBoy, "Red-haired Boy", "redBoyIdle"),
            (.chineseBoy, "Jumping Boy", "chineseBoyIdle"),
            (.cat, "Mascot Cat", "catIdle")
        ]

        let spacing = size.width / CGFloat(characters.count + 1)

        for (index, character) in characters.enumerated() {

            let x = spacing * CGFloat(index + 1)

            // Character selection card
            let card = SKShapeNode(
                rectOf: CGSize(width: 160, height: 170),
                cornerRadius: 15
            )

            card.name = "character_\(character.0.rawValue)"
            card.fillColor = .black
            card.strokeColor = selectedCharacter == character.0
                ? .green : .white
            card.lineWidth = 3

            card.position = CGPoint(
                x: x,
                y: size.height / 2 - 15
            )

            card.zPosition = 2

            // Character preview
            let preview = SKSpriteNode(
                imageNamed: "\(character.2)1"
            )

            preview.size = CGSize(width: 75, height: 125)
            preview.position.y = 0
            preview.zPosition = 1

            let frames = (1...2).map {
                SKTexture(imageNamed: "\(character.2)\($0)")
            }

            preview.run(
                .repeatForever(
                    .animate(with: frames, timePerFrame: 0.15)
                )
            )

            card.addChild(preview)

            overlay.addChild(card)
        }

        // Continue button
        let continueButton = SKShapeNode(
            rectOf: CGSize(width: 200, height: 55),
            cornerRadius: 10
        )

        continueButton.name = "characterContinueButton"
        continueButton.fillColor = .systemGreen
        continueButton.strokeColor = .white
        continueButton.lineWidth = 3

        continueButton.position = CGPoint(
            x: size.width / 2,
            y: 65
        )

        continueButton.zPosition = 2

        let continueLabel = SKLabelNode(fontNamed: "Arial-BoldMT")
        continueLabel.text = "CONTINUE"
        continueLabel.fontSize = 25
        continueLabel.fontColor = .white
        continueLabel.verticalAlignmentMode = .center
        continueLabel.zPosition = 1

        continueButton.addChild(continueLabel)
        overlay.addChild(continueButton)

        addChild(overlay)
    }

    func showNameEntryScreen() {

        currentScreen = .nameEntry

        let overlay = SKNode()
        overlay.name = "nameEntryScreen"
        overlay.zPosition = 300

        // Background
        let background = SKShapeNode(rectOf: size)
        background.fillColor = UIColor(
            red: 32 / 255,
            green: 32 / 255,
            blue: 32 / 255,
            alpha: 1
        )
        background.strokeColor = .clear
        background.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )
        overlay.addChild(background)

        // Title
        let title = SKLabelNode(fontNamed: "LuckiestGuy-Regular")
        title.text = "Enter your name"
        title.fontSize = 45
        title.fontColor = .white
        title.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 + 100
        )
        overlay.addChild(title)

        // Name display
        let nameLabel = SKLabelNode(fontNamed: "Arial-BoldMT")
        nameLabel.name = "playerNameLabel"
        nameLabel.text = "Tap here to enter your name"
        nameLabel.fontSize = 25
        nameLabel.fontColor = .white
        nameLabel.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )
        overlay.addChild(nameLabel)

        // Start Game button
        let startButton = SKShapeNode(
            rectOf: CGSize(width: 200, height: 55),
            cornerRadius: 10
        )

        startButton.name = "startGameButton"
        startButton.fillColor = UIColor(
            red: 0 / 255,
            green: 166 / 255,
            blue: 37 / 255,
            alpha: 1
        )
        startButton.strokeColor = .white
        startButton.lineWidth = 3
        startButton.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 - 100
        )

        let startLabel = SKLabelNode(fontNamed: "Arial-BoldMT")
        startLabel.text = "START GAME"
        startLabel.name = "startGameButton"
        startLabel.fontSize = 23
        startLabel.fontColor = .white
        startLabel.verticalAlignmentMode = .center

        startButton.addChild(startLabel)
        overlay.addChild(startButton)

        addChild(overlay)
    }
    
    func promptForPlayerName() {

        guard let viewController = view?.window?.rootViewController else {
            return
        }

        let alert = UIAlertController(
            title: "Player Name",
            message: "Enter your name",
            preferredStyle: .alert
        )

        alert.addTextField { textField in
            textField.placeholder = "Your name"
            textField.text = self.playerName
            textField.autocapitalizationType = .words
            textField.returnKeyType = .done
        }

        let saveAction = UIAlertAction(
            title: "Save",
            style: .default
        ) { [weak self] _ in

            guard let self = self else { return }

            let enteredName = alert.textFields?.first?.text?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

            self.playerName = enteredName

            if let nameLabel = self.childNode(
                withName: "//playerNameLabel"
            ) as? SKLabelNode {

                nameLabel.text = enteredName.isEmpty
                    ? "Tap here to enter your name"
                    : enteredName
            }
        }

        alert.addAction(saveAction)

        alert.addAction(
            UIAlertAction(title: "Cancel", style: .cancel)
        )

        viewController.present(alert, animated: true)
    }
    
    // MARK: - Change Level Background
    func changeLevelBackground(imageName: String) {

        let texture = SKTexture(imageNamed: imageName)

        background1.texture = texture
        background2.texture = texture
    }
    
    // MARK: - Level Introduction
    func showLevelAnnouncement() {

        guard !isLevelTransitioning else { return }
        isLevelTransitioning = true

        // Black screen
        let overlay = SKSpriteNode(
            color: .black,
            size: size
        )

        overlay.name = "levelIntroduction"

        overlay.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )

        overlay.zPosition = 1000

        addChild(overlay)

        // Level title
        let announcement = SKLabelNode(
            fontNamed: "LuckiestGuy-Regular"
        )

        announcement.text = "LEVEL \(currentLevel)"
        announcement.fontSize = 75
        announcement.fontColor = .white

        announcement.position = .zero
        announcement.verticalAlignmentMode = .center
        announcement.horizontalAlignmentMode = .center

        announcement.zPosition = 1
        announcement.alpha = 0

        overlay.addChild(announcement)

        // Animate the level title
        announcement.run(
            SKAction.sequence([
                .fadeIn(withDuration: 0.4),
                .wait(forDuration: 1.5),
                .fadeOut(withDuration: 0.4)
            ])
        )

        // Fade from black into gameplay
        overlay.run(
            SKAction.sequence([
                .wait(forDuration: 2.3),
                .fadeOut(withDuration: 1.0),

                .run { [weak self] in
                    self?.lastUpdateTime = 0
                    self?.isLevelTransitioning = false
                },

                .removeFromParent()
            ])
        )
    }
    
    // MARK: - Clear Level Enemies
    // MARK: - Clear Level Enemies
    func clearLevelEnemies() {

        for apple in appleEnemies {
            apple.removeFromParent()
        }

        for monster in landEnemies {
            monster.removeFromParent()
        }

        for grumpy in grumpyEnemies {
            grumpy.removeFromParent()
        }

        // Clear enemy arrays
        appleEnemies.removeAll()
        landEnemies.removeAll()
        grumpyEnemies.removeAll()

        // Reset spawn timers
        appleSpawnTimer = 0
        landSpawnTimer = 0
        grumpySpawnTimer = 0
    }
    
    // MARK: - Smooth Level Transition
    func transitionToNextLevel() {

        guard !isLevelTransitioning else { return }

        isLevelTransitioning = true

        // Disable player controls
        movingLeft = false
        movingRight = false
        activeTouches.removeAll()

        // Make the player face right
        facingRight = true
        player.xScale = abs(player.xScale)

        // Start the running animation
        player.removeAction(forKey: "hitAnimation")
        isHitAnimating = false
        currentAnimation = ""

        playAnimation("running")

        player.position.y = groundHeight + player.size.height / 2

        // Gradually remove enemies and coins
        let disappearingNodes =
            appleEnemies +
            landEnemies +
            grumpyEnemies +
            skullEnemies +
            beeEnemies +
            flappyBirdEnemies +
            coins +
            superCoins +
            powerUps

        for node in disappearingNodes {
            node.run(
                .sequence([
                    .fadeOut(withDuration: 0.8),
                    .removeFromParent()
                ])
            )
        }

        appleEnemies.removeAll()
        landEnemies.removeAll()
        grumpyEnemies.removeAll()
        skullEnemies.removeAll()
        beeEnemies.removeAll()
        flappyBirdEnemies.removeAll()
        coins.removeAll()
        superCoins.removeAll()
        powerUps.removeAll()
        powerUpSpawnTimer = 0

        // Move the character toward the center
        player.run(
            .moveTo(x: size.width / 2, duration: 1.5),
            withKey: "transitionRunning"
        )

        // Select the next level's background
        let nextBackgroundName: String

        switch currentLevel {

        case 2:
            nextBackgroundName = "mountainBackground"

        case 3:
            nextBackgroundName = "pyramidBackground"

        default:
            nextBackgroundName = "grassBackground"
        }

        // Create the next level's background
        let nextBackground1 = SKSpriteNode(
            imageNamed: nextBackgroundName
        )

        let nextBackground2 = SKSpriteNode(
            imageNamed: nextBackgroundName
        )

        nextBackground1.size = background1.size
        nextBackground2.size = background2.size

        nextBackground1.position = background1.position
        nextBackground2.position = background2.position

        nextBackground1.zPosition = 0
        nextBackground2.zPosition = 0

        nextBackground1.alpha = 0
        nextBackground2.alpha = 0

        background1.addChild(nextBackground1)
        background2.addChild(nextBackground2)

        // Position the new backgrounds relative to their parents
        nextBackground1.position = .zero
        nextBackground2.position = .zero

        // Smoothly blend into the next background
        nextBackground1.run(
            .sequence([
                .wait(forDuration: 0.8),
                .fadeIn(withDuration: 2.0)
            ])
        )

        nextBackground2.run(
            .sequence([
                .wait(forDuration: 0.8),
                .fadeIn(withDuration: 2.0)
            ])
        )

        // Display the next level title
        let levelTitle = SKLabelNode(
            fontNamed: "LuckiestGuy-Regular"
        )

        levelTitle.text = "LEVEL \(currentLevel)"
        levelTitle.fontSize = 75
        levelTitle.fontColor = .black

        levelTitle.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 + 80
        )

        levelTitle.zPosition = 500
        levelTitle.alpha = 0

        addChild(levelTitle)

        levelTitle.run(
            .sequence([
                .wait(forDuration: 1.0),
                .fadeIn(withDuration: 0.5),
                .wait(forDuration: 1.5),
                .fadeOut(withDuration: 0.5),
                .removeFromParent()
            ])
        )

        // Finish the transition
        run(
            .sequence([
                .wait(forDuration: 3.5),

                .run { [weak self] in

                    guard let self = self else { return }

                    self.changeLevelBackground(
                        imageName: nextBackgroundName
                    )

                    nextBackground1.removeFromParent()
                    nextBackground2.removeFromParent()

                    self.appleSpawnTimer = 0
                    self.landSpawnTimer = 0
                    self.grumpySpawnTimer = 0
                    self.coinSpawnTimer = 0
                    self.superCoinSpawnTimer = 0
                    self.skullSpawnTimer = 0
                    self.beeSpawnTimer = 0
                    self.flappyBirdSpawnTimer = 0

                    self.movingLeft = false
                    self.movingRight = false
                    self.lastUpdateTime = 0

                    self.isLevelTransitioning = false
                }
            ]),
            withKey: "levelTransition"
        )
    }
    
    // MARK: - Level Achievement Celebration
    func celebrateLevelAchievement() {

        hasCelebratedLevel = true
        isCelebratingLevel = true

        // Play sound immediately
        playNextLevelSound()

        let zoomIn = SKAction.scale(
            to: 1.35,
            duration: 0.25
        )

        let zoomOut = SKAction.scale(
            to: 1.0,
            duration: 0.25
        )

        zoomIn.timingMode = .easeInEaseOut
        zoomOut.timingMode = .easeInEaseOut

        let pulse = SKAction.sequence([
            zoomIn,
            zoomOut
        ])

        scoreLabel.run(
            .sequence([
                .repeat(pulse, count: 3),

                .run { [weak self] in
                    self?.isCelebratingLevel = false
                }
            ]),
            withKey: "levelCelebration"
        )
    }
    
    // MARK: - Next Level Sound
    func playNextLevelSound() {

        guard let soundURL =
            Bundle.main.url(
                forResource: "nextLevel",
                withExtension: "wav"
            ) ??
            Bundle.main.url(
                forResource: "nextLevel",
                withExtension: "wav",
                subdirectory: "Sounds"
            )
        else {
            print("Next level sound not found")
            return
        }

        do {
            nextLevelSoundPlayer = try AVAudioPlayer(
                contentsOf: soundURL
            )

            nextLevelSoundPlayer?.volume = 1.0
            nextLevelSoundPlayer?.prepareToPlay()
            nextLevelSoundPlayer?.play()

        } catch {
            print("Unable to play next level sound: \(error)")
        }
    }
    
    // MARK: - Check Level Progression
    func checkLevelProgression() {

        guard !isGameOver,
              !isLevelTransitioning else { return }

        // Wait for the player to land
        guard !isJumping,
              !isHitAnimating else { return }

        switch currentLevel {

        case 1:

            guard score >= levelTwoRequiredScore else {
                return
            }

            currentLevel = 2

        case 2:

            guard score >= levelThreeRequiredScore else {
                return
            }

            currentLevel = 3
            
        case 3:

            // Level 3 enemies will be added here
            break

        default:
            return
        }

        // Celebrate every new level
        hasCelebratedLevel = false

        celebrateLevelAchievement()

        // Begin the level transition
        transitionToNextLevel()
    }
    
    func loadSkullAnimations() {

        skullTextures = (1...11).map {
            SKTexture(imageNamed: "skull-\($0)")
        }
    }
    
    func setupScoreLabel() {

        scoreLabel.text = "Score: 0"
        scoreLabel.fontSize = 24
        scoreLabel.fontColor = .black

        // Position score in the top-left corner
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.verticalAlignmentMode = .center

        scoreLabel.position = CGPoint(
            x: 20,
            y: size.height - 35
        )

        scoreLabel.zPosition = 100

        addChild(scoreLabel)
    }

    // MARK - Create Animation Frames
//    func loadPlayerAnimations() {
//        idleTextures = (1...2).map {
//            SKTexture(imageNamed: "idle\($0)")
//        }
//
//        runTextures = (1...6).map {
//            SKTexture(imageNamed: "run\($0)")
//        }
//    }
    
    func loadPlayerAnimations() {

        switch selectedCharacter {
            
        case .redBoy:

            idleTextures = (1...2).map {
                SKTexture(imageNamed: "redBoyIdle\($0)")
            }

            runTextures = (1...6).map {
                SKTexture(imageNamed: "redBoyRun\($0)")
            }

            jumpUpTexture = SKTexture(imageNamed: "redBoyJumpUp")
            jumpFallTexture = SKTexture(imageNamed: "redBoyJumpFall")

            hitTextures = [
                SKTexture(imageNamed: "redBoyHit")
            ]

        case .chineseBoy:

            idleTextures = (1...2).map {
                SKTexture(imageNamed: "chineseBoyIdle\($0)")
            }

            runTextures = (1...6).map {
                SKTexture(imageNamed: "chineseBoyRun\($0)")
            }

            jumpUpTexture = SKTexture(imageNamed: "chineseBoyJumpUp")
            jumpFallTexture = SKTexture(imageNamed: "chineseBoyJumpFall")

            hitTextures = [
                SKTexture(imageNamed: "chineseBoyHit")
            ]

        case .cat:

            idleTextures = (1...2).map {
                SKTexture(imageNamed: "catIdle\($0)")
            }

            runTextures = (1...5).map {
                SKTexture(imageNamed: "catRun\($0)")
            }

            jumpUpTexture = SKTexture(imageNamed: "catJumpUp")
            jumpFallTexture = SKTexture(imageNamed: "catJumpFall")

            hitTextures = (1...2).map {
                SKTexture(imageNamed: "catHit\($0)")
            }
        }
    }
    
    // MARK: - Player Hit Animation
    func playHitAnimation() {

        // Skip if the character has no hit sprites
        guard !hitTextures.isEmpty else { return }

        isHitAnimating = true

        player.removeAction(forKey: "playerAnimation")

        currentAnimation = "hit"

        player.size.width = 55
        player.size.height = 90

        player.texture = hitTextures[0]

        let hitAnimation = SKAction.animate(
            with: hitTextures,
            timePerFrame: hitAnimationDuration /
                Double(hitTextures.count)
        )

        let finish = SKAction.run { [weak self] in
            self?.isHitAnimating = false
            self?.currentAnimation = ""
        }

        player.run(
            SKAction.sequence([
                hitAnimation,
                finish
            ]),
            withKey: "hitAnimation"
        )
    }
    
    func playAnimation(_ animation: String) {
        guard !isHitAnimating else { return }
        guard currentAnimation != animation else { return }

        currentAnimation = animation
        player.size.width = 50
        player.size.height = 90
        player.removeAction(forKey: "playerAnimation")

        switch animation {
    
        case "idle":

            // Individual idle widths
            switch selectedCharacter {

            case .redBoy:
                player.size.width = 55

            case .chineseBoy:
                player.size.width = 55

            case .cat:
                player.size.width = 55
            }

            player.run(
                .repeatForever(
                    .animate(with: idleTextures, timePerFrame: 0.15)
                ),
                withKey: "playerAnimation"
            )

        case "running":
            
            // Individual idle widths
            switch selectedCharacter {

            case .redBoy:
                player.size.width = 55
                player.size.height = 95

            case .chineseBoy:
                player.size.width = 50

            case .cat:
                player.size.width = 55
            }
            
            player.run(
                .repeatForever(
                    .animate(with: runTextures, timePerFrame: 0.08)
                ),
                withKey: "playerAnimation"
            )
            
        case "jumpUp":

            player.texture = jumpUpTexture

            // Individual jump-up widths
            switch selectedCharacter {

            case .redBoy:
                player.size.width = 60

            case .chineseBoy:
                player.size.width = 55

            case .cat:
                player.size.width = 55
            }

        case "jumpFall":

            player.texture = jumpFallTexture

            // Individual jump-fall widths
            switch selectedCharacter {

            case .redBoy:
                player.size.width = 60

            case .chineseBoy:
                player.size.width = 55

            case .cat:
                player.size.width = 55
            }

        default:
            break
        }
    }
    
    // MARK: - Scene Setup
    override func didMove(to view: SKView) {
        
    #if DEBUG
    becomeFirstResponder()
    #endif

       setupScoreLabel()
       setupPauseButton()
       setupMusicButton()
        
       // MARK: - Scrolling Mountain Background
       backgroundColor = .black

       background1 = SKSpriteNode(
           imageNamed: "grassBackground"
       )

       background2 = SKSpriteNode(
           imageNamed: "grassBackground"
       )

        background1.size = CGSize(
            width: 900,
            height: 500
        )

        background2.size = CGSize(
            width: 900,
            height: 500
        )

       // Position backgrounds side by side
        background1.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )

        background2.position = CGPoint(
            x: size.width * 1.5 - backgroundOverlap,
            y: size.height / 2
        )

       // Keep mountains behind the game
       background1.zPosition = -1
       background2.zPosition = -1

       addChild(background1)
       addChild(background2)

        // Player
        player = SKSpriteNode(
            imageNamed: "redBoyIdle1"
        )

        player.size = CGSize(width: 45, height: 90)
        
        player.position = CGPoint(
            x: 150,
            y: groundHeight + player.size.height / 2
        )

        // Manual movement: no physics body
        player.physicsBody = nil

        player.zPosition = 2
        addChild(player)
        
        loadPlayerAnimations()
        playAnimation("idle")
        loadSkullAnimations()
        setupLives()
        
        // Touch Controls
        leftButton = createButton(
            title: "LEFT",
            x: 75,
            width: 115
        )

        jumpButton = createButton(
            title: "JUMP",
            x: size.width / 2,
            width: 120
        )

        rightButton = createButton(
            title: "RIGHT",
            x: size.width - 75,
            width: 115
        )

        // Align all three buttons vertically
        jumpButton.position.y += 5

        leftButton.position.y = jumpButton.position.y
        rightButton.position.y = jumpButton.position.y
        
        if currentScreen == .start {
            showStartScreen()
        }
        
        configureAudioSession()
        // Start background music as soon as the app opens
        playBackgroundMusic()
    }
    
    func animateButtonPress(
        _ button: SKNode,
        completion: @escaping () -> Void
    ) {
        let popUp = SKAction.scale(to: 1.12, duration: 0.10)
        let popDown = SKAction.scale(to: 1.0, duration: 0.12)

        let animation = SKAction.sequence([
            popUp,
            popDown,
            SKAction.run(completion)
        ])

        button.removeAction(forKey: "buttonPop")
        button.run(animation, withKey: "buttonPop")
    }
    
    // MARK - Pause Game
    func pauseGame() {

        guard currentScreen == .playing,
              !isGameOver,
              !isLevelTransitioning,
              !isGamePaused else { return }

        isGamePaused = true

        movingLeft = false
        movingRight = false
        activeTouches.removeAll()

        backgroundMusic?.pause()

        // Freeze existing gameplay nodes and animations
        for node in children {
            node.isPaused = true
        }

        let overlay = SKNode()
        overlay.name = "pauseOverlay"
        overlay.zPosition = 900

        // Dark transparent background
        let background = SKSpriteNode(
            color: .black.withAlphaComponent(0.65),
            size: size
        )

        background.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )

        overlay.addChild(background)

        // Paused title
        let title = SKLabelNode(
            fontNamed: "LuckiestGuy-Regular"
        )

        title.text = "GAME PAUSED"
        title.fontSize = 60
        title.fontColor = .white

        title.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 + 60
        )

        overlay.addChild(title)

        // Resume button
        let resumeButton = SKShapeNode(
            rectOf: CGSize(width: 200, height: 55),
            cornerRadius: 10
        )

        resumeButton.name = "resumeButton"
        resumeButton.fillColor = .white
        resumeButton.strokeColor = .black
        resumeButton.lineWidth = 3

        resumeButton.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 - 40
        )

        let resumeLabel = SKLabelNode(
            fontNamed: "Arial-BoldMT"
        )

        resumeLabel.text = "RESUME"
        resumeLabel.name = "resumeButton"
        resumeLabel.fontSize = 25
        resumeLabel.fontColor = .black
        resumeLabel.verticalAlignmentMode = .center

        resumeButton.addChild(resumeLabel)
        overlay.addChild(resumeButton)

        // Move the Resume button slightly upward
        resumeButton.position.y = size.height / 2

        // MARK: - Restart Button
        let restartButton = SKShapeNode(
            rectOf: CGSize(width: 200, height: 55),
            cornerRadius: 10
        )

        restartButton.name = "pauseRestartButton"
        restartButton.fillColor = .white
        restartButton.strokeColor = .black
        restartButton.lineWidth = 3

        restartButton.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 - 80
        )

        let restartLabel = SKLabelNode(
            fontNamed: "Arial-BoldMT"
        )

        restartLabel.text = "RESTART"
        restartLabel.name = "pauseRestartButton"
        restartLabel.fontSize = 25
        restartLabel.fontColor = .black
        restartLabel.verticalAlignmentMode = .center

        restartButton.addChild(restartLabel)
        overlay.addChild(restartButton)

        addChild(overlay)
    }
    
    var isRestarting = false
    
    // MARK: - Resume Game
    func resumeGame() {

        guard isGamePaused,
              !isRestarting else { return }

        childNode(withName: "pauseOverlay")?
            .removeFromParent()

        // Resume gameplay animations
        for node in children {
            node.isPaused = false
        }

        movingLeft = false
        movingRight = false
        activeTouches.removeAll()

        lastUpdateTime = 0
        isGamePaused = false

        backgroundMusic?.play()
    }

    // MARK: - Toggle Pause
    func togglePause() {

        if isGamePaused {
            resumeGame()
        } else {
            pauseGame()
        }
    }

    // MARK: - Setup Music Button
    func setupMusicButton() {

        musicButton = SKShapeNode(
            rectOf: CGSize(width: 45, height: 35),
            cornerRadius: 8
        )

        musicButton.name = "musicButton"

        musicButton.fillColor =
            UIColor.black.withAlphaComponent(0.85)

        musicButton.strokeColor = .clear

        musicButton.position = CGPoint(
            x: size.width - 100,
            y: size.height - 35
        )

        musicButton.zPosition = 100

        musicIcon.name = "musicButton"
        musicIcon.position = .zero
        musicIcon.zPosition = 1

        musicButton.addChild(musicIcon)

        addChild(musicButton)

        updateMusicIcon()
    }

    // MARK: - Update Speaker Icon
    func updateMusicIcon() {

        let symbolName = isMusicMuted
            ? "speaker.slash.fill"
            : "speaker.wave.2.fill"

        let configuration = UIImage.SymbolConfiguration(
            pointSize: 24,
            weight: .bold
        )

        guard let symbol = UIImage(
            systemName: symbolName,
            withConfiguration: configuration
        ) else {
            print("Speaker icon not found")
            return
        }

        let whiteSymbol = symbol.withTintColor(
            .white,
            renderingMode: .alwaysOriginal
        )

        // Convert SF Symbol into a rendered image
        let renderer = UIGraphicsImageRenderer(
            size: whiteSymbol.size
        )

        let renderedImage = renderer.image { _ in

            whiteSymbol.draw(
                in: CGRect(
                    origin: .zero,
                    size: whiteSymbol.size
                )
            )
        }

        musicIcon.texture = SKTexture(image: renderedImage)

        musicIcon.size = CGSize(
            width: 27,
            height: 27 * renderedImage.size.height /
                renderedImage.size.width
        )

        musicIcon.position = .zero
        musicIcon.zPosition = 1
        musicIcon.alpha = 1
        musicIcon.isHidden = false
        musicIcon.colorBlendFactor = 0
    }

    // MARK: - Toggle Background Music
    func toggleMusic() {

        isMusicMuted.toggle()

        UserDefaults.standard.set(
            isMusicMuted,
            forKey: "runningGameMusicMuted"
        )

        if isMusicMuted {

            backgroundMusic?.pause()

        } else if !isGamePaused && !isGameOver {

            backgroundMusic?.play()
        }

        updateMusicIcon()

        let shrink = SKAction.scale(
            to: 0.85,
            duration: 0.08
        )

        let expand = SKAction.scale(
            to: 1.0,
            duration: 0.08
        )

        musicButton.run(
            .sequence([shrink, expand]),
            withKey: "musicButtonPress"
        )
    }
    
    // MARK: - Create Pause Button
    func setupPauseButton() {

        pauseButton = SKShapeNode(
            rectOf: CGSize(width: 55, height: 35),
            cornerRadius: 8
        )

        pauseButton.name = "pauseButton"
        pauseButton.fillColor = .black.withAlphaComponent(0.85)
        pauseButton.strokeColor = .clear

        pauseButton.position = CGPoint(
            x: size.width - 40,
            y: size.height - 35
        )

        pauseButton.zPosition = 100

        // Create the two pause bars
        for x in [-5.0, 5.0] {

            let bar = SKShapeNode(
                rectOf: CGSize(width: 4, height: 18),
                cornerRadius: 1
            )

            bar.fillColor = .white
            bar.strokeColor = .clear
            bar.position.x = CGFloat(x)
            bar.name = "pauseButton"

            pauseButton.addChild(bar)
        }

        addChild(pauseButton)
    }
    
    // MARK: - Create Touch Button
    func createButton(
        title: String,
        x: CGFloat,
        width: CGFloat
    ) -> SKShapeNode {

        let buttonHeight: CGFloat = title == "JUMP" ? 55 : 60

        let button = SKShapeNode(
            rectOf: CGSize(width: width, height: buttonHeight),
            cornerRadius: 10
        )
        
        button.position = CGPoint(x: x, y: 30)
        button.fillColor = .black.withAlphaComponent(0.65)
        button.strokeColor = .white
        button.lineWidth = 2
        button.zPosition = 10

        button.name = title

        let label = SKLabelNode(text: title)
        label.fontName = "Helvetica-Bold"
        label.fontSize = 22
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.zPosition = 11

        button.addChild(label)
        addChild(button)

        return button
    }
    
    func setupLives() {

        for index in 0..<lives {

            let life = SKSpriteNode(imageNamed: "lives")

            life.size = CGSize(width: 25, height: 25)

            life.position = CGPoint(
                x: 35 + CGFloat(index) * 35,
                y: size.height - 75
            )

            life.zPosition = 100

            addChild(life)
            lifeIcons.append(life)
        }
    }
    
    // MARK: - Glowing Power-Up Box
    func addPowerUpBox(
        to powerUp: SKSpriteNode,
        type: PowerUpType
    ) {

        let boxSize = CGSize(
            width: 59,
            height: 59
        )

        // Glow color for each power-up
        let glowColor: UIColor

        switch type {
        case .health:
            glowColor = .systemPink

        case .shield:
            glowColor = .cyan

        case .fist:
            glowColor = .yellow
        }
        
        // MARK: - Zigzag Background

        let scribblePath = UIBezierPath()

        let scribbleLineWidth: CGFloat = 3.5
        let scribblePadding: CGFloat = 2.5

        let halfWidth = (boxSize.width
            - scribbleLineWidth) / 2 - scribblePadding

        let halfHeight = (boxSize.height
            - scribbleLineWidth) / 2 - scribblePadding

        // First half of the continuous zigzag
        let firstHalf: [CGPoint] = [
            CGPoint(x: -0.96, y:  0.76),
            CGPoint(x: -0.65, y:  0.96),
            CGPoint(x: -0.86, y:  0.59),
            CGPoint(x: -0.28, y:  0.96),
            CGPoint(x: -0.96, y:  0.22),
            CGPoint(x:  0.10, y:  0.96),
            CGPoint(x: -0.96, y: -0.12),
            CGPoint(x:  0.48, y:  0.96),
            CGPoint(x: -0.96, y: -0.48),
            CGPoint(x:  0.86, y:  0.86)
        ]

        // Mirror the first half for perfect symmetry
        let secondHalf = firstHalf.reversed().map {
            CGPoint(x: -$0.x, y: -$0.y)
        }

        let points = firstHalf + secondHalf

        for (index, point) in points.enumerated() {

            let fittedPoint = CGPoint(
                x: point.x * halfWidth,
                y: point.y * halfHeight
            )

            if index == 0 {
                scribblePath.move(to: fittedPoint)
            } else {
                scribblePath.addLine(to: fittedPoint)
            }
        }

        let scribble = SKShapeNode(
            path: scribblePath.cgPath
        )

        scribble.name = "powerUpScribble"
        scribble.strokeColor = .black
        scribble.fillColor = .clear
        scribble.lineWidth = scribbleLineWidth
        scribble.lineCap = .round
        scribble.lineJoin = .round
        scribble.glowWidth = 0
        scribble.alpha = 0.9
        scribble.position = .zero
        scribble.zPosition = -3

        powerUp.addChild(scribble)

        // Colored glowing outline
        let glow = SKShapeNode(
            rectOf: boxSize,
            cornerRadius: 6
        )

        glow.fillColor = .clear
        glow.strokeColor = glowColor
        glow.lineWidth = 4
        glow.glowWidth = 10
        glow.zPosition = -2
        glow.position = .zero

        powerUp.addChild(glow)

        // Transparent black box
        let borderSize = CGSize(
            width: boxSize.width + 9,
            height: boxSize.height + 9
        )

        let border = SKShapeNode(
            rectOf: borderSize,
            cornerRadius: 12
        )

        border.fillColor = .clear
        border.strokeColor = .black
        border.lineWidth = 0.5
        border.alpha = 1.0
        border.zPosition = -1
        border.position = .zero

        powerUp.addChild(border)

        // Slowly pulsating glow
        let glowDim = SKAction.fadeAlpha(
            to: 0.35,
            duration: 0.7
        )

        let glowBright = SKAction.fadeAlpha(
            to: 1.0,
            duration: 0.7
        )

        glowDim.timingMode = .easeInEaseOut
        glowBright.timingMode = .easeInEaseOut

        glow.run(
            .repeatForever(
                .sequence([glowDim, glowBright])
            ),
            withKey: "powerUpGlow"
        )
    }
    
    // MARK: - Spawn Power-Up
    func spawnPowerUp() {

        guard let type = PowerUpType.allCases.randomElement()
        else { return }

        let powerUp = SKSpriteNode(imageNamed: type.rawValue)

        powerUp.name = type.rawValue
        
        if type == .fist {
            powerUp.size = CGSize(width: 55, height: 55)
        } else {
            powerUp.size = powerUpSize
        }

        var validPosition: CGPoint?

        for _ in 0..<30 {

            let position = CGPoint(
                x: size.width + 50,
                y: CGFloat.random(in: 180...350)
            )

            let spawnFrame = CGRect(
                x: position.x - powerUp.size.width / 2,
                y: position.y - powerUp.size.height / 2,
                width: powerUp.size.width,
                height: powerUp.size.height
            )

            let safeArea = spawnFrame.insetBy(
                dx: -powerUpSafetyGap,
                dy: -powerUpSafetyGap
            )

            let overlapsCoin = (coins + superCoins).contains {
                safeArea.intersects($0.frame)
            }

            if !overlapsCoin {
                validPosition = position
                break
            }
        }

        guard let position = validPosition else { return }

        powerUp.position = position

        powerUp.zPosition = 6
        addPowerUpBox(to: powerUp, type: type)

        // MARK: - Slow Floating Animation
        let floatUp = SKAction.moveBy(
            x: 0, y: 8, duration: 1.5
        )

        let floatDown = SKAction.moveBy(
            x: 0, y: -8, duration: 1.5
        )

        floatUp.timingMode = .easeInEaseOut
        floatDown.timingMode = .easeInEaseOut

        powerUp.run(
            .repeatForever(
                .sequence([floatUp, floatDown])
            ),
            withKey: "floatingAnimation"
        )

        addChild(powerUp)
        powerUps.append(powerUp)
    }
    
    // MARK: - Heart Collection Effect
    func showHealthRechargeEffect() {

        for index in 0..<36 {

            // Random line dimensions
            let lineHeight = CGFloat.random(in: 8...28)
            let lineWidth = CGFloat.random(in: 1...2.5)

            let path = UIBezierPath()

            path.move(to: .zero)

            path.addLine(to: CGPoint(
                x: 0,
                y: lineHeight
            ))

            let energyLine = SKShapeNode(path: path.cgPath)

            // Mix green and white energy lines
            energyLine.strokeColor = index % 3 == 0
                ? .white
                : UIColor(
                    red: 1.0,
                    green: 0.3,
                    blue: 0.7,
                    alpha: 1.0
                )

            energyLine.lineWidth = lineWidth
            energyLine.glowWidth = 3
            energyLine.lineCap = .round
            energyLine.zPosition = 3
            energyLine.alpha = 0

            // Random starting positions around the player
            energyLine.position = CGPoint(
                x: CGFloat.random(in: -40...40),
                y: CGFloat.random(in: -60...10)
            )

            player.addChild(energyLine)

            // Random upward movement
            let duration = Double.random(in: 0.45...0.85)

            let rise = SKAction.moveBy(
                x: 0,
                y: CGFloat.random(in: 80...140),
                duration: duration
            )

            rise.timingMode = .easeOut

            // Gradually disappear while rising
            let fadeOut = SKAction.fadeOut(
                withDuration: duration
            )

            let delay = SKAction.wait(
                forDuration: Double.random(in: 0...0.4)
            )

            energyLine.run(.sequence([
                delay,
                .fadeIn(withDuration: 0.05),
                .group([
                    rise,
                    fadeOut
                ]),
                .removeFromParent()
            ]))
        }
    }
    
    // MARK: - Health Recharge Sound
    func playHealthRechargeSound() {

        guard let soundURL =
            Bundle.main.url(
                forResource: "healthGet",
                withExtension: "wav"
            )
        else {
            print("Health recharge sound not found")
            return
        }

        do {

            healthSoundPlayer = try AVAudioPlayer(
                contentsOf: soundURL
            )

            healthSoundPlayer?.volume = 0.5
            healthSoundPlayer?.prepareToPlay()
            healthSoundPlayer?.play()

        } catch {

            print("Unable to play health sound: \(error)")
        }
    }
    
    // MARK: - Collect Power-Up
    func collectPowerUp(_ type: PowerUpType) {

        switch type {

        case .fist:

            isFistActive = true
            fistTimeRemaining = fistDuration

            activateFistAura()
            playFistGetSound()

        case .health:

            if lives < 5 {

                lives += 1

                for icon in lifeIcons {
                    icon.removeFromParent()
                }

                lifeIcons.removeAll()
                setupLives()
            }

            // Always display the collection effect
            showHealthRechargeEffect()

            // Always play the collection sound
            playHealthRechargeSound()

        case .shield:

            activateShield()
            playShieldGetSound()
        }
    }
    
    // MARK: - Iron Fist Collection Sound
    func playFistGetSound() {

        guard let soundURL =
            Bundle.main.url(
                forResource: "fistGet",
                withExtension: "mp3"
            )
        else {
            print("Iron Fist sound not found")
            return
        }

        do {
            fistSoundPlayer = try AVAudioPlayer(
                contentsOf: soundURL
            )

            fistSoundPlayer?.volume = 0.5
            fistSoundPlayer?.numberOfLoops = 0
            fistSoundPlayer?.prepareToPlay()
            fistSoundPlayer?.play()

        } catch {
            print("Unable to play Iron Fist sound: \(error)")
        }
    }
    
    // MARK: - Activate Fist Aura
    func activateFistAura() {

        player.removeAction(forKey: "fistPlayerFlash")

        fistAura?.removeAllActions()
        fistAura?.removeFromParent()
        fistAura = nil

        isFistFlashing = false

        player.colorBlendFactor = 0.0

        // Make the entire character solid yellow
        player.shader = fistYellowShader
    }

    // MARK: - Flash Fist Aura
    func flashFistAura() {

        guard !isFistFlashing else { return }

        isFistFlashing = true

        player.removeAction(forKey: "fistPlayerFlash")

        let flash = SKAction.sequence([

            .run { [weak self] in
                self?.player.shader = nil
            },

            .wait(forDuration: 0.25),

            .run { [weak self] in
                guard let self = self else { return }

                self.player.shader = self.fistYellowShader
            },

            .wait(forDuration: 0.25)
        ])

        player.run(
            .repeatForever(flash),
            withKey: "fistPlayerFlash"
        )
    }

    // MARK: - Remove Fist Aura
    func removeFistAura() {

        player.removeAction(forKey: "fistPlayerFlash")

        fistAura?.removeAllActions()
        fistAura?.removeFromParent()
        fistAura = nil

        isFistFlashing = false

        // Restore the original character appearance
        player.shader = nil
        player.colorBlendFactor = 0.0
    }
    
    // MARK: - Shield Collection Sound
    func playShieldGetSound() {

        guard let soundURL =
            Bundle.main.url(
                forResource: "shieldGet",
                withExtension: "wav"
            )
        else {
            print("Shield collection sound not found")
            return
        }

        do {
            shieldSoundPlayer = try AVAudioPlayer(
                contentsOf: soundURL
            )

            shieldSoundPlayer?.volume = 0.5
            shieldSoundPlayer?.prepareToPlay()
            shieldSoundPlayer?.play()

        } catch {
            print("Unable to play shield sound: \(error)")
        }
    }
    
    // MARK: - Activate Shield
    func activateShield() {

        shieldBarrier?.removeFromParent()

        isShieldActive = true

        // MARK: - Main Shield Barrier
        let barrier = SKShapeNode(
            ellipseOf: CGSize(width: 90, height: 120)
        )

        barrier.fillColor = UIColor.cyan.withAlphaComponent(0.12)
        barrier.strokeColor = .cyan
        barrier.lineWidth = 3
        barrier.glowWidth = 5
        barrier.zPosition = 1
        barrier.position = .zero

        player.addChild(barrier)

        shieldBarrier = barrier

        // MARK: - Shield Ripple Effect
        for index in 0..<3 {

            let ripple = SKShapeNode(
                ellipseOf: CGSize(width: 90, height: 120)
            )

            ripple.fillColor = .clear
            ripple.strokeColor = UIColor(
                red: 0.5,
                green: 0.9,
                blue: 1.0,
                alpha: 1.0
            )

            ripple.lineWidth = 2.5
            ripple.glowWidth = 4
            ripple.zPosition = 2
            ripple.position = .zero

            ripple.setScale(0.35)
            ripple.alpha = 0

            barrier.addChild(ripple)

            // Expand outward
            let expand = SKAction.scale(
                to: 1.0,
                duration: 1.5
            )

            // Fade in and out
            let fade = SKAction.sequence([
                .fadeIn(withDuration: 0.15),
                .fadeOut(withDuration: 1.35)
            ])

            // Reset the ripple
            let reset = SKAction.run { [weak ripple] in
                ripple?.setScale(0.35)
                ripple?.alpha = 0
            }

            let rippleAnimation = SKAction.sequence([
                .group([
                    expand,
                    fade
                ]),
                reset
            ])

            // Stagger each ripple
            ripple.run(.sequence([
                .wait(forDuration: Double(index) * 0.5),
                .repeatForever(rippleAnimation)
            ]), withKey: "shieldRipple")
        }

        // MARK: - Outer Shield Pulse
        let pulse = SKAction.sequence([
            .fadeAlpha(to: 0.7, duration: 0.8),
            .fadeAlpha(to: 1.0, duration: 0.8)
        ])

        barrier.run(
            .repeatForever(pulse),
            withKey: "shieldPulse"
        )
    }
    
    // MARK: - Remove Shield
    func removeShield() {

        isShieldActive = false

        shieldBarrier?.removeFromParent()
        shieldBarrier = nil
    }
    
    // MARK: - Update Power-Ups
    func updatePowerUps(deltaTime: CGFloat) {

        // Spawn power-ups at random intervals
        powerUpSpawnTimer += TimeInterval(deltaTime)

        if powerUpSpawnTimer >= powerUpSpawnInterval {

            spawnPowerUp()

            powerUpSpawnTimer = 0

            powerUpSpawnInterval = Double.random(
                in: 15...25
            )
        }

        // Update fist duration
        if isFistActive {

            fistTimeRemaining -= TimeInterval(deltaTime)

            // Remove the ability when time runs out
            if fistTimeRemaining <= 0 {

                isFistActive = false
                fistTimeRemaining = 0

                removeFistAura()

            } else if fistTimeRemaining <= fistWarningDuration {

                // Flash during the final 3 seconds
                flashFistAura()
            }
        }

        // Move and collect power-ups
        for powerUp in powerUps.reversed() {

            powerUp.position.x -= powerUpSpeed * deltaTime

            if powerUp.frame.intersects(player.frame) {

                if let name = powerUp.name,
                   let type = PowerUpType(rawValue: name) {

                    collectPowerUp(type)
                }

                powerUp.removeFromParent()

                powerUps.removeAll {
                    $0 === powerUp
                }

                continue
            }

            if powerUp.position.x < -powerUp.size.width {

                powerUp.removeFromParent()

                powerUps.removeAll {
                    $0 === powerUp
                }
            }
        }
    }
    
    static func outlinedCoinTexture(
        imageNamed: String,
        thickness: CGFloat = 2
    ) -> SKTexture {

        guard let image = UIImage(named: imageNamed) else {
            print("Coin image not found: \(imageNamed)")
            return SKTexture(imageNamed: imageNamed)
        }

        let imageSize = CGSize(width: 64, height: 64)

        let canvasSize = CGSize(
            width: imageSize.width + thickness * 2,
            height: imageSize.height + thickness * 2
        )

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false

        let renderer = UIGraphicsImageRenderer(
            size: canvasSize,
            format: format
        )

        let outlinedImage = renderer.image { _ in

            let blackImage = image.withTintColor(
                .black,
                renderingMode: .alwaysOriginal
            )

            // Draw the black outline
            for degree in stride(from: 0, to: 360, by: 15) {

                let angle = CGFloat(degree) * .pi / 180

                blackImage.draw(in: CGRect(
                    x: thickness + cos(angle) * thickness,
                    y: thickness + sin(angle) * thickness,
                    width: imageSize.width,
                    height: imageSize.height
                ))
            }

            // Draw the original coin
            image.draw(in: CGRect(
                x: thickness,
                y: thickness,
                width: imageSize.width,
                height: imageSize.height
            ))
        }

        return SKTexture(image: outlinedImage)
    }

    // MARK: - Spawn Regular Coins
    func spawnCoin() {

        let spawnX = size.width + coinSize.width / 2

        // Try to find a safe spawning area
        for _ in 0..<20 {

            let spawnY = CGFloat.random(
                in: coinMinimumY...coinMaximumY
            )

            // Calculate all three coin positions
            let positions = (0..<coinsPerGroup).map { index in

                CGPoint(
                    x: spawnX + CGFloat(index) * coinSpacing,
                    y: spawnY
                )
            }

            // Calculate the area occupied by the entire row
            let groupFrame = CGRect(
                x: spawnX - coinSize.width / 2,
                y: spawnY - coinSize.height / 2,
                width: coinSize.width +
                    CGFloat(coinsPerGroup - 1) * coinSpacing,
                height: coinSize.height
            )

            let safeArea = groupFrame.insetBy(
                dx: -coinSafetyGap,
                dy: -coinSafetyGap
            )

            // Prevent spawning near super coins
            let overlapsSuperCoin = superCoins.contains { superCoin in

                safeArea.intersects(superCoin.frame)
            }

            if overlapsSuperCoin {
                continue
            }
            
            if powerUps.contains(where: {
                groupFrame.insetBy(
                    dx: -powerUpSafetyGap,
                    dy: -powerUpSafetyGap
                ).intersects($0.frame)
            }) {
                continue
            }

            // Spawn all three coins
            for position in positions {

                let coin = SKSpriteNode(
                    texture: coinTextures[0]
                )

                coin.size = coinSize
                coin.name = "coin"
                coin.zPosition = 5
                coin.position = position

                // Spinning animation
                let spinAnimation = SKAction.animate(
                    with: coinTextures,
                    timePerFrame: 0.10,
                    resize: false,
                    restore: false
                )

                coin.run(
                    .repeatForever(spinAnimation),
                    withKey: "coinSpin"
                )

                addChild(coin)
                coins.append(coin)
            }

            return
        }
    }
    
    // MARK: - Spawn Super Coin
    func spawnSuperCoin() {

        let spawnX = size.width + superCoinSize.width / 2

        // Try to find a safe spawning area
        for _ in 0..<20 {

            let spawnY = CGFloat.random(
                in: coinMinimumY...coinMaximumY
            )

            let spawnFrame = CGRect(
                x: spawnX - superCoinSize.width / 2,
                y: spawnY - superCoinSize.height / 2,
                width: superCoinSize.width,
                height: superCoinSize.height
            )

            let safeArea = spawnFrame.insetBy(
                dx: -coinSafetyGap,
                dy: -coinSafetyGap
            )

            // Prevent overlap with regular coins
            let overlapsRegularCoin = coins.contains { coin in

                safeArea.intersects(coin.frame)
            }

            if overlapsRegularCoin {
                continue
            }
            
            if powerUps.contains(where: {
                spawnFrame.insetBy(
                    dx: -powerUpSafetyGap,
                    dy: -powerUpSafetyGap
                ).intersects($0.frame)
            }) {
                continue
            }

            let superCoin = SKSpriteNode(
                texture: superCoinTextures[0]
            )

            superCoin.size = superCoinSize
            superCoin.name = "superCoin"
            superCoin.zPosition = 5

            superCoin.position = CGPoint(
                x: spawnX,
                y: spawnY
            )

            // Shining animation
            let shineAnimation = SKAction.animate(
                with: superCoinTextures,
                timePerFrame: 0.12,
                resize: false,
                restore: false
            )

            superCoin.run(
                .repeatForever(shineAnimation),
                withKey: "superCoinShine"
            )

            addChild(superCoin)
            superCoins.append(superCoin)

            return
        }
    }
    
    // MARK: - Play Coin Sound
    func playCoinSound() {

        guard let soundURL = Bundle.main.url(
            forResource: "coinGet",
            withExtension: "mp3"
        ) else {
            print("Coin sound file not found")
            return
        }

        do {
            coinSoundPlayer = try AVAudioPlayer(contentsOf: soundURL)
            coinSoundPlayer?.volume = 0.5
            coinSoundPlayer?.prepareToPlay()
            coinSoundPlayer?.play()

        } catch {
            print("Unable to play coin sound: \(error)")
        }
    }
    
    // MARK: - Coin Collection Effect
    func showCoinCollectionEffect(
        at position: CGPoint,
        isSuperCoin: Bool = false
    ) {

        let burst = SKNode()
        burst.position = position
        burst.zPosition = 20

        addChild(burst)

        let particleCount = 12
        let duration: TimeInterval = 0.45
        let effectScale: CGFloat = isSuperCoin ? 1.5 : 1.0

        for index in 0..<particleCount {

            let angle = CGFloat(index) /
                CGFloat(particleCount) * 2 * .pi

            let lineLength = CGFloat.random(in: 7...14)
                * effectScale

            // Create a golden streak
            let path = UIBezierPath()

            path.move(to: .zero)

            path.addLine(
                to: CGPoint(x: lineLength, y: 0)
            )

            let streak = SKShapeNode(path: path.cgPath)

            streak.strokeColor = index % 3 == 0
                ? UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1)
                : UIColor(red: 1, green: 0.78, blue: 0.2, alpha: 1)

            streak.lineWidth = 2.5 * effectScale
            streak.lineCap = .round
            streak.glowWidth = 1.5
            streak.zRotation = angle

            let startDistance: CGFloat = 5 * effectScale

            streak.position = CGPoint(
                x: cos(angle) * startDistance,
                y: sin(angle) * startDistance
            )

            streak.setScale(0.5)

            burst.addChild(streak)

            // Burst outward
            let distance = CGFloat.random(in: 22...35)
                * effectScale

            let moveOut = SKAction.moveBy(
                x: cos(angle) * distance,
                y: sin(angle) * distance,
                duration: duration
            )

            moveOut.timingMode = .easeOut

            // Grow, then shrink
            let grow = SKAction.scale(
                to: 1.0,
                duration: 0.10
            )

            let shrink = SKAction.scale(
                to: 0.05,
                duration: 0.35
            )

            let scaleAnimation = SKAction.sequence([
                grow,
                shrink
            ])

            // Disappear toward the end
            let fade = SKAction.sequence([
                .wait(forDuration: 0.20),
                .fadeOut(withDuration: 0.25)
            ])

            streak.run(
                .sequence([
                    .group([
                        moveOut,
                        scaleAnimation,
                        fade
                    ]),
                    .removeFromParent()
                ])
            )
        }

        // Remove the completed effect
        burst.run(
            .sequence([
                .wait(forDuration: duration),
                .removeFromParent()
            ])
        )

        // Play existing coin collection sound
        playCoinSound()
    }
    
    // MARK: - Skull Sound
    func playSkullSound() {
        guard let soundURL = Bundle.main.url(
            forResource: "skull-sound",
            withExtension: "wav",
//            subdirectory: "Sounds"
        ) else {
            return
        }

        do {
            skullSoundPlayer = try AVAudioPlayer(contentsOf: soundURL)
            skullSoundPlayer?.volume = 0.10
            skullSoundPlayer?.prepareToPlay()
            skullSoundPlayer?.play()
        } catch {
            print("Unable to play skull sound: \(error)")
        }
    }
    
    func spawnSkullEnemy() {

        guard !skullTextures.isEmpty else { return }

        let skull = SKSpriteNode(texture: skullTextures[0])

        skull.size = skullSize
        skull.name = "skullEnemy"
        skull.zPosition = 5

        // Spawn outside the right edge
        skull.position = CGPoint(
            x: size.width + skullSize.width / 2,
            y: groundHeight + skullSize.height / 2
        )

        // Animate the biting skull continuously
        let bitingAnimation = SKAction.animate(
            with: skullTextures,
            timePerFrame: 4.0 / 60.0
        )

        skull.run(
            SKAction.repeatForever(bitingAnimation),
            withKey: "skullBiting"
        )

        addChild(skull)
        skullEnemies.append(skull)
        
        // Play skull sound when it appears
        playSkullSound()
    }
    
    func checkSkullCollisions() {

        guard !isInvincible, lives > 0 else { return }

        for skull in skullEnemies {

            if player.frame.intersects(skull.frame) {

                takeDamage()
                break
            }
        }
    }
    
    // MARK: - Bee Animation
    func createBeeAnimation() -> SKAction {

        let beeFrames = [
            SKTexture(imageNamed: "bee1"),
            SKTexture(imageNamed: "bee2")
        ]

        let animation = SKAction.animate(
            with: beeFrames,
            timePerFrame: 0.06,
            resize: false,
            restore: false
        )

        return SKAction.repeatForever(animation)
    }
    
    // MARK: - Flappy Bird Animation
    func createFlappyBirdAnimation() -> SKAction {

        let animation = SKAction.animate(
            with: flappyBirdTextures,
            timePerFrame: 0.10,
            resize: false,
            restore: false
        )

        return SKAction.repeatForever(animation)
    }

    // MARK: - Spawn Bee Enemy
    func spawnBeeEnemy() {

        let bee = SKSpriteNode(imageNamed: "bee1")

        bee.size = CGSize(width: 55, height: 55)
        
        // Random flying height
        let minimumHeight = groundHeight + 150
        let maximumHeight = max(minimumHeight, size.height - 100)

        bee.position = CGPoint(
            x: size.width + 40,
            y: CGFloat.random(in: minimumHeight...maximumHeight)
        )

        bee.zPosition = 5
        
        // Start the wing animation
        bee.run(createBeeAnimation(), withKey: "wingAnimation")

        // Smooth floating movement
        let floatUp = SKAction.moveBy(
            x: 0,
            y: 8,
            duration: 0.45
        )

        let floatDown = SKAction.moveBy(
            x: 0,
            y: -8,
            duration: 0.45
        )

        floatUp.timingMode = .easeInEaseOut
        floatDown.timingMode = .easeInEaseOut

        let floatingAnimation = SKAction.repeatForever(
            SKAction.sequence([
                floatUp,
                floatDown
            ])
        )

        bee.run(floatingAnimation, withKey: "floatingAnimation")

        addChild(bee)
        beeEnemies.append(bee)
    }
    
    // MARK: - Spawn Flappy Bird
    func spawnFlappyBirdEnemy() {

        let bird = SKSpriteNode(
            texture: flappyBirdTextures[0]
        )

        bird.name = "flappyBird"
        bird.size = flappyBirdSize
        bird.zPosition = 5
        bird.xScale = -1

        // Lowest safe flying height
        let minimumHeight =
            groundHeight + 95 + flappyBirdSize.height / 2 + 20

        // Highest flying position
        let maximumHeight = max(
            minimumHeight,
            size.height - 100
        )

        bird.position = CGPoint(
            x: size.width + 50,
            y: maximumHeight
        )

        // Wing-flapping animation
        bird.run(
            createFlappyBirdAnimation(),
            withKey: "birdWingAnimation"
        )

        // Swoop downward
        let swoopDown = SKAction.moveTo(
            y: minimumHeight,
            duration: 1.2
        )

        swoopDown.timingMode = .easeInEaseOut

        // Fly back upward
        let swoopUp = SKAction.moveTo(
            y: maximumHeight,
            duration: 1.2
        )

        swoopUp.timingMode = .easeInEaseOut

        // Continuously swoop up and down
        let swoopAnimation = SKAction.sequence([
            swoopDown,
            swoopUp
        ])

        bird.run(
            .repeatForever(swoopAnimation),
            withKey: "birdFlyingAnimation"
        )

        addChild(bird)
        flappyBirdEnemies.append(bird)
    }
    
    // MARK: - Update Bee Enemies
    func updateBeeEnemies(deltaTime: CGFloat) {

        for bee in beeEnemies.reversed() {

            // Move the bee toward the left
            bee.position.x -= beeSpeed * deltaTime

            // Check if the bee hits the player
            if bee.frame.intersects(player.frame) {
                
                if isFistActive {

                    destroyEnemy(bee)

                    beeEnemies.removeAll {
                        $0 === bee
                    }

                    continue
                }

                // Damage the player without removing the bee
                takeDamage()

                if isGameOver {
                    return
                }
            }
            
            // Remove bees that leave the screen
            else if bee.position.x < -50 {
                
                // Remove the bee after it leaves the screen
                   bee.removeFromParent()
                   beeEnemies.removeAll { $0 === bee }
            }
        }
    }
    
    // MARK: - Update Flappy Bird Enemies
    func updateFlappyBirdEnemies(deltaTime: CGFloat) {

        for bird in flappyBirdEnemies.reversed() {

            // Move toward the left
            bird.position.x -= flappyBirdSpeed * deltaTime

            // Check collision with the player
            if bird.frame.intersects(player.frame) {

                // Destroy bird when fist is active
                if isFistActive {

                    destroyEnemy(bird)

                    flappyBirdEnemies.removeAll {
                        $0 === bird
                    }

                    continue
                }

                // Damage the player
                takeDamage()

                if isGameOver {
                    return
                }
            }

            // Remove bird after leaving the screen
            if bird.position.x < -60 {

                bird.removeFromParent()

                flappyBirdEnemies.removeAll {
                    $0 === bird
                }
            }
        }
    }
    
    // MARK: - Apple Monster Animation
    func createAppleAnimation() -> SKAction {
        let appleFrames = [
            SKTexture(imageNamed: "appleWalk1"),
            SKTexture(imageNamed: "appleWalk2")
        ]

        let animation = SKAction.animate(
            with: appleFrames,
            timePerFrame: 0.15
        )

        return SKAction.repeatForever(animation)
    }
    
    // MARK: - Spawn Apple Monster
    func spawnAppleEnemy() {
        let apple = SKSpriteNode(imageNamed: "appleWalk1")

        apple.size = appleSize

        apple.position = CGPoint(
            x: size.width + 50,
            y: groundHeight + apple.size.height / 2
        )

        apple.zPosition = 5
        apple.name = "appleEnemy"

        apple.run(createAppleAnimation())
        
        // Prevent the apple from catching up to a land monster
        let overlapsLand = landEnemies.contains { monster in

            let relativeSpeed = appleSpeed - backgroundSpeed

            let timeUntilOffScreen =
                (monster.frame.maxX + 50) / backgroundSpeed

            let distanceNeeded =
                relativeSpeed * timeUntilOffScreen + 30

            let currentGap =
                apple.frame.minX - monster.frame.maxX

            return currentGap < distanceNeeded
        }

        guard !overlapsLand else { return }
        
        guard !grumpyEnemies.contains(where: {
            apple.frame.insetBy(dx: -25, dy: -25)
                .intersects($0.frame)
        }) else { return }
        
        addChild(apple)
        appleEnemies.append(apple)
    }
    
    // MARK: - Update Apple Monsters
    func updateAppleEnemies(deltaTime: CGFloat) {
        for apple in appleEnemies.reversed() {

            moveEnemySafely(
                apple,
                speed: appleSpeed,
                deltaTime: deltaTime
            )

            // Detect collision with player
            if apple.frame.intersects(player.frame) {

                if isFistActive {

                    destroyEnemy(apple)

                    appleEnemies.removeAll {
                        $0 === apple
                    }

                    continue
                }

                takeDamage()

                if isGameOver {
                    return
                }
            }

            // Remove when off-screen
            if apple.position.x < -apple.size.width {
                apple.removeFromParent()

                appleEnemies.removeAll {
                    $0 === apple
                }
            }
        }
    }
    
    // MARK: - Spawn Land Monster
    func spawnLandEnemy() {
        let monster = SKSpriteNode(imageNamed: "landMonster")

        monster.size = landSize

        monster.position = CGPoint(
            x: size.width + 50,
            y: groundHeight + monster.size.height / 2
        )

        monster.zPosition = 5
        monster.name = "landEnemy"
        
        // Prevent spawning too close to an apple monster
        let overlapsApple = appleEnemies.contains { apple in
            monster.frame.insetBy(dx: -30, dy: 0)
                .intersects(apple.frame)
        }

        guard !overlapsApple else { return }
        
        guard !grumpyEnemies.contains(where: {
            monster.frame.insetBy(dx: -25, dy: -25)
                .intersects($0.frame)
        }) else { return }
        
        addChild(monster)
        landEnemies.append(monster)
    }
    
    // MARK: - Update Land Monsters
    func updateLandEnemies(deltaTime: CGFloat) {
        for monster in landEnemies.reversed() {

            // Move at the same speed as the background
            moveEnemySafely(
                monster,
                speed: backgroundSpeed,
                deltaTime: deltaTime
            )

            if monster.frame.intersects(player.frame) {
                
                if isFistActive {

                    destroyEnemy(monster)

                    landEnemies.removeAll {
                        $0 === monster
                    }

                    continue
                }
                
                takeDamage()

                if isGameOver {
                    return
                }
            }

            if monster.position.x < -monster.size.width {
                monster.removeFromParent()

                landEnemies.removeAll {
                    $0 === monster
                }
            }
        }
    }
    
    // MARK: - Grumpy Monster Animation
    func createGrumpyAnimation() -> SKAction {

        let animation = SKAction.animate(
            with: grumpyTextures,
            timePerFrame: 0.08,
            resize: false,
            restore: false
        )

        return SKAction.repeatForever(animation)
    }
    
    // MARK: - Grumpy Falling Warning
    func showGrumpyWarning(at x: CGFloat) {

        let warning = SKNode()

        warning.name = "grumpyWarning"
        warning.zPosition = 4
        warning.position.x = x

        let path = UIBezierPath()

        let halfWidth = grumpySize.width / 2 + 5

        // Create two vertical dashed lines
        for offset in [-halfWidth, halfWidth] {

            var y = groundHeight

            while y < size.height {

                path.move(to: CGPoint(
                    x: offset,
                    y: y
                ))

                path.addLine(to: CGPoint(
                    x: offset,
                    y: min(y + 15, size.height)
                ))

                y += 25
            }
        }

        let lines = SKShapeNode(path: path.cgPath)

        lines.strokeColor = .red
        lines.lineWidth = 3
        lines.glowWidth = 2
        lines.lineCap = .round

        warning.addChild(lines)
        addChild(warning)

        grumpyWarning = warning

        // Blink the warning lines
        warning.run(
            .repeatForever(
                .sequence([
                    .fadeAlpha(to: 0.2, duration: 0.15),
                    .fadeAlpha(to: 1.0, duration: 0.15)
                ])
            )
        )
    }

    // MARK: - Spawn Grumpy Monster
    // MARK: - Spawn Grumpy Monster
    func spawnGrumpyEnemy() {

        guard grumpyWarning == nil else { return }

        let minimumX = size.width * 0.25
        let maximumX = size.width - grumpySize.width / 2 - 15

        guard minimumX <= maximumX else { return }

        let enemies =
            appleEnemies + landEnemies + grumpyEnemies

        for _ in 0..<30 {

            let spawnX = CGFloat.random(
                in: minimumX...maximumX
            )

            let safeWidth =
                grumpySize.width / 2 + grumpyEnemySafetyGap

            // Check whether the falling area is clear
            let overlapsEnemy = enemies.contains { enemy in

                spawnX + safeWidth >= enemy.frame.minX &&
                spawnX - safeWidth <= enemy.frame.maxX
            }

            guard !overlapsEnemy else { continue }

            // Display the red warning lines
            showGrumpyWarning(at: spawnX)

            // Wait before dropping Grumpy
            grumpyWarning?.run(
                .sequence([

                    .wait(forDuration: grumpyWarningDuration),

                    .run { [weak self] in

                        guard let self = self else { return }

                        // Remove the warning lines
                        self.grumpyWarning?.removeFromParent()
                        self.grumpyWarning = nil

                        guard self.currentLevel == 1,
                              !self.isGameOver,
                              !self.isLevelTransitioning
                        else { return }

                        // Create Grumpy
                        let grumpy = SKSpriteNode(
                            texture: self.grumpyTextures[0]
                        )

                        grumpy.name = "grumpy"
                        grumpy.size = self.grumpySize
                        grumpy.zPosition = 5

                        // Drop at the exact warning location
                        grumpy.position = CGPoint(
                            x: spawnX,
                            y: self.size.height +
                                self.grumpySize.height / 2
                        )

                        // Continuously animate Grumpy
                        grumpy.run(
                            self.createGrumpyAnimation(),
                            withKey: "grumpyAnimation"
                        )

                        self.addChild(grumpy)
                        self.grumpyEnemies.append(grumpy)
                    }
                ]),
                withKey: "grumpyDrop"
            )

            return
        }
    }
    
    // MARK: - Enemy Separation
    func moveEnemySafely(
        _ enemy: SKSpriteNode,
        speed: CGFloat,
        deltaTime: CGFloat
    ) {

        var nextX = enemy.position.x - speed * deltaTime

        let enemies =
            appleEnemies + landEnemies + grumpyEnemies

        for other in enemies {

            guard other !== enemy else { continue }

            guard other.position.x < enemy.position.x
            else { continue }

            let verticalOverlap =
                enemy.frame.minY < other.frame.maxY &&
                enemy.frame.maxY > other.frame.minY

            guard verticalOverlap else { continue }

            let minimumX =
                other.frame.maxX +
                enemy.size.width / 2 +
                grumpyEnemySafetyGap

            nextX = max(
                nextX,
                min(enemy.position.x, minimumX)
            )
        }

        enemy.position.x = nextX
    }
    
    // MARK: - Update Grumpy Monsters
    func updateGrumpyEnemies(deltaTime: CGFloat) {

        for grumpy in grumpyEnemies.reversed() {

            let landingHeight =
                groundHeight + grumpy.size.height / 2

            if grumpy.position.y > landingHeight {

                // Calculate the next falling position
                let nextY = max(
                    landingHeight,
                    grumpy.position.y - grumpyFallSpeed * deltaTime
                )

                // Calculate Grumpy's next collision area
                let nextFrame = CGRect(
                    x: grumpy.position.x - grumpy.size.width / 2,
                    y: nextY - grumpy.size.height / 2,
                    width: grumpy.size.width,
                    height: grumpy.size.height
                )

                // Check all other Level 1 enemies
                let otherEnemies =
                    appleEnemies + landEnemies + grumpyEnemies

                let blocked = otherEnemies.contains { enemy in

                    enemy !== grumpy &&
                    nextFrame.insetBy(dx: -5, dy: -5)
                        .intersects(enemy.frame)
                }

                // Only fall if the path is clear
                if !blocked {
                    grumpy.position.y = nextY
                }

            } else {

                // Move left without touching other enemies
                moveEnemySafely(
                    grumpy,
                    speed: grumpySpeed,
                    deltaTime: deltaTime
                )
            }

            // Player collision
            if grumpy.frame.intersects(player.frame) {

                if isFistActive {

                    destroyEnemy(grumpy)

                    grumpyEnemies.removeAll {
                        $0 === grumpy
                    }

                    continue
                }

                takeDamage()

                if isGameOver {
                    return
                }
            }

            // Remove monster when it leaves the screen
            if grumpy.position.x < -grumpy.size.width {

                grumpy.removeFromParent()

                grumpyEnemies.removeAll {
                    $0 === grumpy
                }
            }
        }
    }
    
    func addScrollingResultsBackground(to overlay: SKNode) {

        let backgroundContainer = SKNode()
        backgroundContainer.zPosition = -10

        let backgroundWidth = size.height * 2.0

        for index in 0..<2 {
            let background = SKSpriteNode(
                imageNamed: "resultsSkyBackground"
            )

            background.size = CGSize(
                width: backgroundWidth,
                height: size.height
            )

            background.position = CGPoint(
                x: size.width / 2 + CGFloat(index) * backgroundWidth,
                y: size.height / 2
            )

            backgroundContainer.addChild(background)
        }

        overlay.addChild(backgroundContainer)

        let scroll = SKAction.moveBy(
            x: -backgroundWidth,
            y: 0,
            duration: 30
        )

        let reset = SKAction.moveTo(
            x: 0,
            duration: 0
        )

        backgroundContainer.run(
            SKAction.repeatForever(
                SKAction.sequence([scroll, reset])
            )
        )
    }
    
    func showScoreResultsScreen() {

        currentScreen = .scoreResults

        let isNewHighScore = score > highScore

        if isNewHighScore {
            highScore = score

            UserDefaults.standard.set(
                highScore,
                forKey: "runningGameHighScore"
            )
        }

        let overlay = SKNode()
        overlay.name = "scoreResultsScreen"
        overlay.zPosition = 300

        addScrollingResultsBackground(to: overlay)

        // Title
        let title = SKLabelNode(fontNamed: "LuckiestGuy-Regular")
        title.text = "YOUR RESULTS"
        title.fontSize = 50
        title.fontColor = .black
        title.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 + 130
        )
        overlay.addChild(title)

        // Final score
        let finalScoreLabel = SKLabelNode(fontNamed: "Arial-BoldMT")
        finalScoreLabel.text = "Final Score: \(score)"
        finalScoreLabel.fontSize = 32
        finalScoreLabel.fontColor = .black
        finalScoreLabel.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 - 10
        )
        overlay.addChild(finalScoreLabel)

        // High score
        let highScoreLabel = SKLabelNode(fontNamed: "Arial-BoldMT")
        highScoreLabel.text = "High Score: \(highScore)"
        highScoreLabel.fontSize = 32
        highScoreLabel.fontColor = .darkGray
        highScoreLabel.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 - 65
        )
        overlay.addChild(highScoreLabel)
        
        // Restart button
        let restartButton = SKShapeNode(
            rectOf: CGSize(width: 180, height: 55),
            cornerRadius: 10
        )

        restartButton.name = "resultsRestartButton"
        restartButton.fillColor = .black
        restartButton.strokeColor = .white
        restartButton.lineWidth = 3
        restartButton.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 - 145
        )

        let restartLabel = SKLabelNode(
            fontNamed: "Arial-BoldMT"
        )

        restartLabel.text = "RESTART"
        restartLabel.name = "resultsRestartButton"
        restartLabel.fontSize = 24
        restartLabel.fontColor = .white
        restartLabel.verticalAlignmentMode = .center

        restartButton.addChild(restartLabel)
        overlay.addChild(restartButton)
        
        // Display NEW HIGH SCORE message
        if isNewHighScore {

            let newHighScoreLabel = SKLabelNode(
                fontNamed: "Arial-BoldMT"
            )

            newHighScoreLabel.text = "NEW HIGH SCORE!"
            newHighScoreLabel.fontSize = 30
            newHighScoreLabel.fontColor = .yellow

            newHighScoreLabel.position = CGPoint(
                x: size.width / 2,
                y: size.height / 2 + 60
            )

            newHighScoreLabel.zPosition = 10

            overlay.addChild(newHighScoreLabel)

            // Blinking animation
//            let fadeOut = SKAction.fadeAlpha(
//                to: 0.2,
//                duration: 0.5
//            )
//
//            let fadeIn = SKAction.fadeAlpha(
//                to: 1.0,
//                duration: 0.5
//            )
//
//            let blinkAnimation = SKAction.repeatForever(
//                SKAction.sequence([
//                    fadeOut,
//                    fadeIn
//                ])
//            )
            
             let flash = SKAction.repeatForever(
                SKAction.sequence([
                    SKAction.fadeAlpha(to: 0.2, duration: 0.4),
                    SKAction.fadeAlpha(to: 1.0, duration: 0.4)
                ])
             )

            newHighScoreLabel.run(flash)
            
            // MARK: - High Score Trophies
            let leftTrophy = SKSpriteNode(imageNamed: "trophy")
            let rightTrophy = SKSpriteNode(imageNamed: "trophy")

            leftTrophy.size = CGSize(width: 40, height: 40)
            rightTrophy.size = CGSize(width: 40, height: 40)

            let trophySpacing: CGFloat = 45
            let textWidth = newHighScoreLabel.frame.width

            leftTrophy.position = CGPoint(
                x: newHighScoreLabel.position.x - textWidth / 2 - trophySpacing,
                y: newHighScoreLabel.frame.midY
            )

            rightTrophy.position = CGPoint(
                x: newHighScoreLabel.position.x + textWidth / 2 + trophySpacing,
                y: newHighScoreLabel.frame.midY
            )

            leftTrophy.zPosition = newHighScoreLabel.zPosition
            rightTrophy.zPosition = newHighScoreLabel.zPosition

            overlay.addChild(leftTrophy)
            overlay.addChild(rightTrophy)
        }
        // Add the Results Screen to the scene
            addChild(overlay)
    }
    
    // MARK: - Crying Game Over Animation
    func animateGameOverTitle(_ title: SKLabelNode) {

        let finalY = title.position.y
        let originalRotation = title.zRotation

        // Start above the screen and completely straight
        title.position.y = size.height + 100
        title.zRotation = 0

        // Drop down
        let drop = SKAction.moveTo(
            y: finalY - 8,
            duration: 0.65
        )

        drop.timingMode = .easeIn

        // Bounce
        let bounce = SKAction.moveTo(
            y: finalY + 10,
            duration: 0.15
        )

        bounce.timingMode = .easeOut

        let settle = SKAction.moveTo(
            y: finalY,
            duration: 0.15
        )

        settle.timingMode = .easeInEaseOut

        // Slowly tilt into the sad expression
        let sadTilt = SKAction.rotate(
            toAngle: originalRotation,
            duration: 0.6
        )

        sadTilt.timingMode = .easeInEaseOut

        // Sad shaking animation
        let shake = SKAction.sequence([
            .rotate(
                toAngle: originalRotation - 0.025,
                duration: 0.12
            ),

            .rotate(
                toAngle: originalRotation + 0.025,
                duration: 0.12
            ),

            .rotate(
                toAngle: originalRotation,
                duration: 0.12
            ),

            .wait(forDuration: 0.2)
        ])

        title.run(
            .sequence([
                drop,
                bounce,
                settle,
                .wait(forDuration: 0.3),
                sadTilt,
                .repeatForever(shake)
            ]),
            withKey: "cryingTitle"
        )

        // Start crying after the words tilt
        title.run(
            .sequence([
                .wait(forDuration: 1.85),

                .repeatForever(
                    .sequence([
                        .run { [weak self, weak title] in

                            guard let title = title else {
                                return
                            }

                            self?.spawnGameOverTears(from: title)
                        },

                        .wait(forDuration: 0.45)
                    ])
                )
            ]),
            withKey: "cryingTears"
        )
    }
    
    // MARK: - Game Over Tears
    func spawnGameOverTears(from title: SKLabelNode) {

        for direction: CGFloat in [-1, 1] {

            let path = UIBezierPath()

            path.move(to: CGPoint(x: 0, y: 12))

            path.addQuadCurve(
                to: CGPoint(x: 0, y: -8),
                controlPoint: CGPoint(x: -16, y: -8)
            )

            path.addQuadCurve(
                to: CGPoint(x: 0, y: 12),
                controlPoint: CGPoint(x: 16, y: -8)
            )

            path.close()

            let tear = SKShapeNode(path: path.cgPath)

            tear.fillColor = UIColor(
                red: 0.35,
                green: 0.75,
                blue: 1.0,
                alpha: 1.0
            )

            tear.strokeColor = .white
            tear.lineWidth = 1
            tear.zPosition = 2

            tear.position = CGPoint(
                x: direction * title.frame.width * 0.25,
                y: -40
            )

            title.addChild(tear)

            // Tears fall downward and outward
            let fall = SKAction.moveBy(
                x: direction * 35,
                y: -100,
                duration: 0.9
            )

            fall.timingMode = .easeIn

            let fade = SKAction.fadeOut(
                withDuration: 0.9
            )

            tear.run(
                .sequence([
                    .group([fall, fade]),
                    .removeFromParent()
                ])
            )
        }
    }
    
    // MARK: - Game Over Sound
    func playGameOverSound() {

        guard let soundURL =
            Bundle.main.url(
                forResource: "gameOver",
                withExtension: "wav"
            )
        else {
            print("Game Over sound not found")
            return
        }

        do {
            gameOverSoundPlayer = try AVAudioPlayer(
                contentsOf: soundURL
            )

            gameOverSoundPlayer?.volume = 0.5
            gameOverSoundPlayer?.numberOfLoops = 0
            gameOverSoundPlayer?.prepareToPlay()
            gameOverSoundPlayer?.play()

        } catch {
            print("Unable to play Game Over sound: \(error)")
        }
    }

    // MARK: - Game Over Screen
    func showGameOverScreen() {

        guard childNode(withName: "gameOverOverlay") == nil else {
            return
        }

        currentScreen = .gameOver

        playGameOverSound()

        let overlay = SKNode()
        overlay.name = "gameOverOverlay"
        overlay.zPosition = 200

        // MARK: - Game Over Background
        let background = SKSpriteNode(
            color: .black,
            size: size
        )

        background.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2
        )

        background.zPosition = 1

        overlay.addChild(background)

        // MARK: - Left Eye
        let leftEye = SKLabelNode(
            fontNamed: "LuckiestGuy-Regular"
        )

        leftEye.text = "GAME"
        leftEye.fontSize = 90
        leftEye.fontColor = .white
        leftEye.verticalAlignmentMode = .center

        leftEye.position = CGPoint(
            x: size.width / 2 - 150,
            y: size.height / 2 + 100
        )

        leftEye.zRotation = 0.20
        leftEye.zPosition = 2

        overlay.addChild(leftEye)

        // MARK: - Right Eye
        let rightEye = SKLabelNode(
            fontNamed: "LuckiestGuy-Regular"
        )

        rightEye.text = "OVER"
        rightEye.fontSize = 90
        rightEye.fontColor = .white
        rightEye.verticalAlignmentMode = .center

        rightEye.position = CGPoint(
            x: size.width / 2 + 150,
            y: size.height / 2 + 100
        )

        rightEye.zRotation = -0.20
        rightEye.zPosition = 2

        overlay.addChild(rightEye)

        // Animate both eyes
        animateGameOverTitle(leftEye)
        animateGameOverTitle(rightEye)

        // MARK: - Damage Message
        let message = SKLabelNode(
            fontNamed: "Arial-BoldMT"
        )

        message.text = "You got hit too many times"
        message.fontSize = 35
        message.fontColor = .white

        message.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 - 30
        )

        message.zPosition = 5
        message.alpha = 0

        overlay.addChild(message)

        // Animate the damage message
        message.position.y += 15

        message.run(
            .sequence([
                .wait(forDuration: 0.95),

                .group([
                    .fadeIn(withDuration: 0.5),

                    .moveBy(
                        x: 0,
                        y: -15,
                        duration: 0.5
                    )
                ])
            ])
        )

        // MARK: - Continue Button
        let continueButton = SKShapeNode(
            rectOf: CGSize(width: 180, height: 55),
            cornerRadius: 10
        )

        continueButton.name = "gameOverContinueButton"

        continueButton.fillColor = UIColor(
            red: 67 / 255,
            green: 127 / 255,
            blue: 181 / 255,
            alpha: 1
        )

        continueButton.strokeColor = .white
        continueButton.lineWidth = 3

        continueButton.position = CGPoint(
            x: size.width / 2,
            y: size.height / 2 - 110
        )

        continueButton.zPosition = 6

        let continueLabel = SKLabelNode(
            fontNamed: "Arial-BoldMT"
        )

        continueLabel.text = "CONTINUE"
        continueLabel.name = "gameOverContinueButton"
        continueLabel.fontSize = 25
        continueLabel.fontColor = .white
        continueLabel.verticalAlignmentMode = .center
        continueLabel.zPosition = 1

        continueButton.addChild(continueLabel)
        overlay.addChild(continueButton)

        // Fade in the Continue button
        continueButton.alpha = 0

        continueButton.run(
            .sequence([
                .wait(forDuration: 1.4),
                .fadeIn(withDuration: 0.4)
            ])
        )

        // Display the entire Game Over screen
        addChild(overlay)
    }
    
    func takeDamage() {

        guard !isInvincible, lives > 0 else { return }
        
        // Fist protects the player
        if isFistActive {
            return
        }

        // Shield absorbs one hit
        if isShieldActive {

            removeShield()

            isInvincible = true

            player.run(
                .sequence([
                    .wait(forDuration: 2.0),
                    .run { [weak self] in
                        self?.isInvincible = false
                    }
                ]),
                withKey: "shieldProtection"
            )

            return
        }

        lives -= 1
        isInvincible = true

        // Play the character's hit animation
        playHitAnimation()

        // Remove one life icon
        if let lastLife = lifeIcons.popLast() {
            lastLife.removeFromParent()
        }

        if lives == 0 {
            player.removeAllActions()
            player.alpha = 1.0

            // Stop gameplay
            isGameOver = true

            // Stop background music
            stopBackgroundMusic()

            // Display Game Over Screen
            showGameOverScreen()

            return
        }

        // Flash the player after taking damage
        let fadeOut = SKAction.fadeAlpha(to: 0.2, duration: 0.1)
        let fadeIn = SKAction.fadeAlpha(to: 1.0, duration: 0.1)

        let flash = SKAction.sequence([fadeOut, fadeIn])

        let repeatFlash = SKAction.repeat(
            flash,
            count: Int(invincibilityDuration / 0.2)
        )

        let finishInvincibility = SKAction.run { [weak self] in
            self?.player.alpha = 1.0
            self?.isInvincible = false
        }

        player.run(
            SKAction.sequence([
                repeatFlash,
                finishInvincibility
            ]),
            withKey: "invincibility"
        )
    }

    func updateCoins(deltaTime: CGFloat) {

        for coin in coins {

            // Move coin from right to left
            coin.position.x -= coinSpeed * deltaTime

            // Check whether the player collected it
            if coin.frame.intersects(player.frame) {

                score += 100
                scoreLabel.text = "Score: \(score)"

                // Show sparkle and play sound
                showCoinCollectionEffect(
                    at: coin.position
                )

                coin.removeFromParent()

            } else if coin.position.x < -coin.size.width {

                // Remove coins that leave the screen
                coin.removeFromParent()
            }
        }

        // Keep only coins that remain in the scene
        coins.removeAll { $0.parent == nil }
    }
    
    func updateSuperCoins(deltaTime: CGFloat) {

        for superCoin in superCoins {

            // Move from right to left
            superCoin.position.x -= superCoinSpeed * deltaTime

            // Check player collision
            if superCoin.frame.intersects(player.frame) {

                score += 500
                scoreLabel.text = "Score: \(score)"

                // Show sparkle and play sound
                showCoinCollectionEffect(
                    at: superCoin.position,
                    isSuperCoin: true
                )

                superCoin.removeFromParent()

            } else if superCoin.position.x < -superCoin.size.width {

                // Remove off-screen super coins
                superCoin.removeFromParent()
            }
        }

        // Remove collected or expired coins from array
        superCoins.removeAll { $0.parent == nil }
    }
    
    func updateSkullEnemies(deltaTime: CGFloat) {

        for skull in skullEnemies {

            // Move toward the player
            skull.position.x -= skullSpeed * deltaTime

            // Remove skulls after leaving the screen
            if skull.position.x < -skull.size.width {
                skull.removeFromParent()
            }
        }

        skullEnemies.removeAll { $0.parent == nil }
    }
    
    // MARK: - Enemy Destruction Sound
    func playEnemyDestroySound() {

        run(SKAction.playSoundFileNamed(
            "enemyDestroy.mp3",
            waitForCompletion: false
        ))
    }
    
    // MARK: - Destroy Enemy
    func destroyEnemy(_ enemy: SKSpriteNode) {

        let explosionPosition = enemy.position

        enemy.removeAllActions()
        enemy.removeFromParent()

        // Show smoke explosion
        showEnemyExplosion(at: explosionPosition)

        // Play poof sound
        playEnemyDestroySound()
    }
    
    // MARK: - Enemy Smoke Explosion
    func showEnemyExplosion(at position: CGPoint) {

        let explosion = SKNode()

        explosion.position = position
        explosion.zPosition = 20

        addChild(explosion)

        for index in 0..<12 {

            let smokeSize = CGFloat.random(in: 8...15)

            let smoke = SKNode()

            // Create a clustered smoke cloud
            for _ in 0..<4 {

                let puff = SKShapeNode(
                    circleOfRadius: smokeSize * 0.5
                )

                let shade = CGFloat.random(in: 0.65...0.95)

                puff.fillColor = UIColor(
                    white: shade,
                    alpha: 1.0
                )

                puff.strokeColor = .clear

                puff.position = CGPoint(
                    x: CGFloat.random(in: -5...5),
                    y: CGFloat.random(in: -5...5)
                )

                smoke.addChild(puff)
            }

            smoke.position = .zero
            smoke.setScale(0.1)

            explosion.addChild(smoke)

            // Spread smoke in every direction
            let angle = CGFloat(index) / 12 * 2 * .pi
            let distance = CGFloat.random(in: 30...55)

            let moveOut = SKAction.moveBy(
                x: cos(angle) * distance,
                y: sin(angle) * distance,
                duration: 0.65
            )

            moveOut.timingMode = .easeOut

            // Expand the smoke cloud
            let expand = SKAction.scale(
                to: 1.2,
                duration: 0.15
            )

            // Shrink as the smoke disappears
            let shrink = SKAction.scale(
                to: 0.1,
                duration: 0.5
            )

            let scaleAnimation = SKAction.sequence([
                expand,
                shrink
            ])

            let fade = SKAction.sequence([
                .wait(forDuration: 0.15),
                .fadeOut(withDuration: 0.5)
            ])

            smoke.run(.sequence([
                .group([
                    moveOut,
                    scaleAnimation,
                    fade
                ]),
                .removeFromParent()
            ]))
        }

        // Remove the explosion after it finishes
        explosion.run(.sequence([
            .wait(forDuration: 0.7),
            .removeFromParent()
        ]))
    }
    
    // MARK: - Create Gradient Transition
    func createGradientOverlay() -> SKSpriteNode {

        let fadeWidth: CGFloat = 180

        let textureWidth = size.width + fadeWidth * 2

        let renderer = UIGraphicsImageRenderer(
            size: CGSize(
                width: textureWidth,
                height: 4
            )
        )

        let image = renderer.image { context in

            let colors = [
                UIColor.clear.cgColor,
                UIColor.black.cgColor,
                UIColor.black.cgColor,
                UIColor.clear.cgColor
            ] as CFArray

            let locations: [CGFloat] = [
                0,
                fadeWidth / textureWidth,
                (fadeWidth + size.width) / textureWidth,
                1
            ]

            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: locations
            ) {

                context.cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: textureWidth, y: 0),
                    options: []
                )
            }
        }

        let overlay = SKSpriteNode(
            texture: SKTexture(image: image)
        )

        overlay.size = CGSize(
            width: textureWidth,
            height: size.height
        )

        overlay.anchorPoint = CGPoint(
            x: 0,
            y: 0.5
        )

        overlay.zPosition = 2000

        return overlay
    }
    
    // MARK: - Restart From Pause Screen
    func restartFromPause() {

        guard isGamePaused,
              !isRestarting,
              let view = self.view else { return }

        isRestarting = true
        isLevelTransitioning = true
        
        grumpyWarning?.removeAllActions()
        grumpyWarning?.removeFromParent()
        grumpyWarning = nil

        movingLeft = false
        movingRight = false
        activeTouches.removeAll()

        // Create the gradient overlay
        let blackOverlay = createGradientOverlay()

        blackOverlay.name = "restartTransition"

        let fadeWidth =
            (blackOverlay.size.width - size.width) / 2

        // Start completely outside the screen
        blackOverlay.position = CGPoint(
            x: -blackOverlay.size.width,
            y: size.height / 2
        )

        addChild(blackOverlay)

        // Fade across the screen from left to right
        let wipeIn = SKAction.moveTo(
            x: -fadeWidth,
            duration: 0.85
        )

        wipeIn.timingMode = .easeInEaseOut

        blackOverlay.run(
            .sequence([
                wipeIn,

                .wait(forDuration: 0.25),

                .run { [weak self] in

                    guard let self = self else { return }

                    // Stop the previous game's audio
                    self.stopBackgroundMusic()

                    self.coinSoundPlayer?.stop()
                    self.healthSoundPlayer?.stop()
                    self.shieldSoundPlayer?.stop()
                    self.nextLevelSoundPlayer?.stop()
                    self.skullSoundPlayer?.stop()

                    // Create a fresh game
                    let newScene = GameScene(
                        size: self.size
                    )

                    newScene.scaleMode = self.scaleMode

                    newScene.selectedCharacter =
                        self.selectedCharacter

                    newScene.playerName =
                        self.playerName

                    newScene.isMusicMuted =
                        self.isMusicMuted

                    newScene.currentScreen = .playing

                    newScene.isLevelTransitioning = true

                    // Create the reveal gradient
                    let revealOverlay =
                        newScene.createGradientOverlay()

                    revealOverlay.position = CGPoint(
                        x: -fadeWidth,
                        y: newScene.size.height / 2
                    )

                    newScene.addChild(revealOverlay)

                    // Present the restarted game
                    view.presentScene(newScene)

                    // Gradually reveal the new game
                    let wipeOut = SKAction.moveTo(
                        x: newScene.size.width,
                        duration: 0.85
                    )

                    wipeOut.timingMode = .easeInEaseOut

                    revealOverlay.run(
                        .sequence([
                            wipeOut,

                            .run { [weak newScene] in

                                newScene?.lastUpdateTime = 0

                                newScene?.isLevelTransitioning = false
                            },

                            .removeFromParent()
                        ])
                    )
                }
            ])
        )
    }

    func restartGame() {

        guard let view = self.view else { return }

        let newScene = GameScene(size: size)
        newScene.scaleMode = scaleMode

        // Preserve the selected character
        newScene.selectedCharacter = selectedCharacter

        // Preserve the player's name
        newScene.playerName = playerName

        // Skip the Start Screen when restarting
        newScene.currentScreen = .playing

        view.presentScene(
            newScene,
            transition: SKTransition.fade(withDuration: 0.5)
        )
    }

    // MARK: - Update Game
    override func update(_ currentTime: TimeInterval) {

        guard currentScreen == .playing,
              !isGameOver,
              !isGamePaused else { return }

        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }

        let deltaTime = min(
            CGFloat(currentTime - lastUpdateTime),
            1.0 / 30.0
        )

        lastUpdateTime = currentTime

        // Keep the background moving during the transition
        if isLevelTransitioning {

            if action(forKey: "levelTransition") != nil {
                scrollBackground(deltaTime: deltaTime)
            }

            return
        }
        
        // MARK: - Automatic Scoring
        scoreTimer += deltaTime

        while scoreTimer >= 1.0 {
            score += 100
            scoreTimer -= 1.0
            scoreLabel.text = "Score: \(score)"
        }
        
        checkLevelProgression()
        
        if isLevelTransitioning {
            return
        }

        // Scroll mountains continuously
        scrollBackground(deltaTime: deltaTime)

        // Horizontal movement
        if movingLeft {
            player.position.x -= playerSpeed * deltaTime
        }

        if movingRight {
            player.position.x += playerSpeed * deltaTime
        }

        // Keep player inside screen
        let halfWidth = player.size.width / 2

        player.position.x = max(
            halfWidth,
            min(size.width - halfWidth, player.position.x)
        )

        // Gravity
        verticalVelocity += gravity * deltaTime

        player.position.y += verticalVelocity * deltaTime

        // Ground collision
        let groundLevel = groundHeight + player.size.height / 2

        if player.position.y <= groundLevel {
            player.position.y = groundLevel
            verticalVelocity = 0
            isJumping = false
        }
        
        if isJumping {
            if verticalVelocity > 0 {
                playAnimation("jumpUp")
            } else {
                playAnimation("jumpFall")
            }
        } else if movingLeft || movingRight {
            playAnimation("running")
        } else {
            playAnimation("idle")
        }

        if movingRight && !movingLeft {
            facingRight = true
        } else if movingLeft && !movingRight {
            facingRight = false
        }

        player.xScale = facingRight ? 1 : -1
        
        // MARK: - Coin Spawning
        coinSpawnTimer += deltaTime

        if coinSpawnTimer >= coinSpawnInterval {
            spawnCoin()
            coinSpawnTimer = 0
        }

        // Move coins and detect collection
        updateCoins(deltaTime: deltaTime)
        
        // MARK: - Super Coin Spawning
        superCoinSpawnTimer += deltaTime

        if superCoinSpawnTimer >= superCoinSpawnInterval {
            spawnSuperCoin()
            superCoinSpawnTimer = 0
        }

        // Move and collect super coins
        updateSuperCoins(deltaTime: deltaTime)
        
        
        // MARK: - Skull Enemy Spawning
//        skullSpawnTimer += deltaTime
//
//        if skullSpawnTimer >= skullSpawnInterval {
//            spawnSkullEnemy()
//            skullSpawnTimer = 0
//        }
//
//        // Move skull enemies
//        updateSkullEnemies(deltaTime: deltaTime)
//        
//        // Spawn bees every 5 seconds
//        beeSpawnTimer += deltaTime
//
//        if beeSpawnTimer >= beeSpawnInterval {
//            spawnBeeEnemy()
//            beeSpawnTimer = 0
//        }
//
//        // Update existing bees
//        updateBeeEnemies(deltaTime: CGFloat(deltaTime))
        
//        // Apple Monster Spawn Timer
//        appleSpawnTimer += deltaTime
//
//        if appleSpawnTimer >= appleSpawnInterval {
//            spawnAppleEnemy()
//            appleSpawnTimer = 0
//        }
//
//        updateAppleEnemies(deltaTime: deltaTime)
//
        // MARK: - Update Power-Ups
        updatePowerUps(deltaTime: deltaTime)
        
        // MARK: - Level Enemy Spawning
        switch currentLevel {

        case 1:

            appleSpawnTimer += deltaTime
            landSpawnTimer += deltaTime
            grumpySpawnTimer += deltaTime

            // Spawn Apple Monsters
            if appleSpawnTimer >= appleSpawnInterval {

                spawnAppleEnemy()
                appleSpawnTimer = 0
            }

            // Spawn Land Monsters
            if landSpawnTimer >= landSpawnInterval {

                spawnLandEnemy()
                landSpawnTimer = 0

                landSpawnInterval = Double.random(
                    in: landMinimumSpawnInterval...landMaximumSpawnInterval
                )
            }

            // Spawn Grumpy Monsters
            if grumpySpawnTimer >= grumpySpawnInterval {

                spawnGrumpyEnemy()
                grumpySpawnTimer = 0
            }

            // Update Apple Monsters
            updateAppleEnemies(deltaTime: deltaTime)

            if isGameOver { return }

            // Update Land Monsters
            updateLandEnemies(deltaTime: deltaTime)

            if isGameOver { return }

            // Update Grumpy Monsters
            updateGrumpyEnemies(deltaTime: deltaTime)
            
        case 2:

            // MARK: - Spawn Bees
            beeSpawnTimer += deltaTime

            if beeSpawnTimer >= beeSpawnInterval {

                spawnBeeEnemy()
                beeSpawnTimer = 0
            }

            // MARK: - Spawn Flappy Birds
            flappyBirdSpawnTimer += deltaTime

            if flappyBirdSpawnTimer >= flappyBirdSpawnInterval {

                spawnFlappyBirdEnemy()
                flappyBirdSpawnTimer = 0
            }

            // Update both flying enemies
            updateBeeEnemies(deltaTime: deltaTime)

            if isGameOver { return }

            updateFlappyBirdEnemies(deltaTime: deltaTime)

        default:
            break

        }

    }
    
    // MARK: - Scroll Background
    func scrollBackground(deltaTime: CGFloat) {

        let movement = backgroundSpeed * deltaTime
        let spacing = size.width - backgroundOverlap
        let halfWidth = size.width / 2

        // Move both backgrounds to the left
        background1.position.x -= movement
        background2.position.x -= movement

        // Reposition background 1
        if background1.position.x <= -halfWidth {
            background1.position.x =
                background2.position.x + spacing
        }

        // Reposition background 2
        if background2.position.x <= -halfWidth {
            background2.position.x =
                background1.position.x + spacing
        }
    }

    // MARK: - Determine Touch Action
    func actionForTouch(_ touch: UITouch) -> String? {

        let location = touch.location(in: self)

        if leftButton.contains(location) {
            return "LEFT"
        }

        if jumpButton.contains(location) {
            return "JUMP"
        }

        if rightButton.contains(location) {
            return "RIGHT"
        }

        return nil
    }

    // MARK: - Update Movement Controls
    func updateMovementControls() {

        movingLeft = activeTouches.values.contains("LEFT")
        movingRight = activeTouches.values.contains("RIGHT")
    }

    // MARK: - Touch Began
    override func touchesBegan(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        guard !isLevelTransitioning else { return }
        
        // MARK: - Pause Controls
        if currentScreen == .playing && !isGameOver {

            for touch in touches {

                let location = touch.location(in: self)
                let touchedNodes = nodes(at: location)

                if isGamePaused {

                    // Resume the game
                    if touchedNodes.contains(where: {
                        $0.name == "resumeButton"
                    }) {

                        resumeGame()
                        return
                    }

                    // Restart the game
                    if touchedNodes.contains(where: {
                        $0.name == "pauseRestartButton"
                    }) {

                        restartFromPause()
                        return
                    }

                } else if musicButton.contains(location) {

                    toggleMusic()
                    return

                } else if pauseButton.contains(location) {

                    pauseGame()
                    return
                }
            }

            // Disable gameplay controls while paused
            if isGamePaused {
                return
            }
        }

        if currentScreen == .start {
            for touch in touches {
                let location = touch.location(in: self)
                let touchedNodes = nodes(at: location)

                if touchedNodes.contains(where: {
                    $0.name == "playButton" ||
                    $0.parent?.name == "playButton"
                }) {

                    if let playButton = childNode(withName: "//playButton") {
                        animateButtonPress(playButton) {
                            self.childNode(withName: "startScreen")?.removeFromParent()
                            self.showControlsScreen()
                        }
                    }

                    return
                }
            }

            return
        }

        // MARK: - CONTROLS SCREEN
        if currentScreen == .controls {
            childNode(withName: "controlsScreen")?.removeFromParent()
            showCharacterSelectionScreen()
            return
        }
        
        // MARK: - CHARACTER SELECTION SCREEN
        if currentScreen == .characterSelection {

            for touch in touches {

                let location = touch.location(in: self)
                let touchedNodes = nodes(at: location)

                for character in PlayableCharacter.allCases {

                    let characterName = "character_\(character.rawValue)"

                    if touchedNodes.contains(where: {
                        $0.name == characterName ||
                        $0.parent?.name == characterName
                    }) {

                        selectedCharacter = character

                        // Update selection border
                        for option in PlayableCharacter.allCases {

                            if let card = childNode(
                                withName: "//character_\(option.rawValue)"
                            ) as? SKShapeNode {

                                card.strokeColor =
                                    option == selectedCharacter
                                    ? .green : .white
                            }
                        }

                        return
                    }
                }

                // Continue to name entry
                if touchedNodes.contains(where: {
                    $0.name == "characterContinueButton" ||
                    $0.parent?.name == "characterContinueButton"
                }) {

                    if let button = childNode(
                        withName: "//characterContinueButton"
                    ) {

                        animateButtonPress(button) {

                            self.loadPlayerAnimations()

                            self.currentAnimation = ""
                            self.playAnimation("idle")

                            self.childNode(
                                withName: "characterSelectionScreen"
                            )?.removeFromParent()

                            self.showNameEntryScreen()
                        }
                    }

                    return
                }
            }

            return
        }

        // MARK: - NAME ENTRY SCREEN

        if currentScreen == .nameEntry {
            for touch in touches {
                let location = touch.location(in: self)
                let touchedNodes = nodes(at: location)

                // Tap the name label to enter a name
                if touchedNodes.contains(where: {
                    $0.name == "playerNameLabel" ||
                    $0.parent?.name == "playerNameLabel"
                }) {
                    promptForPlayerName()
                    return
                }

                // Start gameplay
                if touchedNodes.contains(where: {
                    $0.name == "startGameButton" ||
                    $0.parent?.name == "startGameButton"
                }) {

                    guard !playerName
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .isEmpty else {
                        promptForPlayerName()
                        return
                    }

                    if let startGameButton = childNode(
                        withName: "//startGameButton"
                    ) {
                        animateButtonPress(startGameButton) {
                            self.childNode(withName: "nameEntryScreen")?.removeFromParent()
                            self.currentScreen = .playing
                            self.showLevelAnnouncement()
                            self.lastUpdateTime = 0
                        }
                    }

                    return
                }
            }

            return
        }

        // MARK: - RESULTS SCREEN
        if currentScreen == .scoreResults {
            for touch in touches {
                let location = touch.location(in: self)
                let touchedNodes = nodes(at: location)

                if touchedNodes.contains(where: {
                    $0.name == "resultsRestartButton" ||
                    $0.parent?.name == "resultsRestartButton"
                }) {

                    if let restartButton = childNode(
                        withName: "//resultsRestartButton"
                    ) {
                        animateButtonPress(restartButton) {
                            self.restartGame()
                        }
                    }

                    return
                }
            }

            return
        }

        // MARK: - GAME OVER SCREEN
        if isGameOver {
            for touch in touches {
                let location = touch.location(in: self)
                let touchedNodes = nodes(at: location)

                if touchedNodes.contains(where: {
                    $0.name == "gameOverContinueButton" ||
                    $0.parent?.name == "gameOverContinueButton"
                }) {

                    if let continueButton = childNode(
                        withName: "//gameOverContinueButton"
                    ) {
                        animateButtonPress(continueButton) {

                            // Remove the Game Over screen
                            self.childNode(
                                withName: "gameOverOverlay"
                            )?.removeFromParent()

                            // Display the Results Screen
                            self.showScoreResultsScreen()
                        }
                    }

                    return
                }
            }

            return
        }

        // MARK: - GAMEPLAY CONTROLS

        for touch in touches {
            if let action = actionForTouch(touch) {
                activeTouches[touch] = action

                if action == "JUMP" {
                    jump()
                }
            }
        }

        updateMovementControls()
    }

    // MARK: - Touch Moved
    override func touchesMoved(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        
        guard currentScreen == .playing,
              !isGameOver,
              !isGamePaused,
              !isLevelTransitioning else { return }

        for touch in touches {

            let oldAction = activeTouches[touch]
            let newAction = actionForTouch(touch)

            if newAction == "JUMP" && oldAction != "JUMP" {
                jump()
            }

            if let newAction = newAction {
                activeTouches[touch] = newAction
            } else {
                activeTouches.removeValue(forKey: touch)
            }
        }

        updateMovementControls()
    }

    // MARK: - Touch Ended
    override func touchesEnded(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        guard !isGameOver else { return }

        for touch in touches {
            activeTouches.removeValue(forKey: touch)
        }

        updateMovementControls()
    }

    // MARK: - Touch Cancelled
    override func touchesCancelled(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {

        for touch in touches {
            activeTouches.removeValue(forKey: touch)
        }

        updateMovementControls()
    }

}
