import SwiftUI
import SpriteKit
import UIKit

struct ContentView: View {
    var body: some View {
        GameView()
            .ignoresSafeArea()
    }
}

// MARK: - Keyboard Support
class KeyboardSKView: SKView {

    override var canBecomeFirstResponder: Bool {
        return true
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()

        #if DEBUG
        if window != nil {
            becomeFirstResponder()
        }
        #endif
    }

    #if DEBUG

    override func pressesBegan(
        _ presses: Set<UIPress>,
        with event: UIPressesEvent?
    ) {
        if let gameScene = scene as? GameScene {
            for press in presses {
                guard let key = press.key else { continue }
                gameScene.handleKeyDown(key.keyCode)
            }
        }
    }

    override func pressesEnded(
        _ presses: Set<UIPress>,
        with event: UIPressesEvent?
    ) {
        if let gameScene = scene as? GameScene {
            for press in presses {
                guard let key = press.key else { continue }
                gameScene.handleKeyUp(key.keyCode)
            }
        }
    }

    override func pressesCancelled(
        _ presses: Set<UIPress>,
        with event: UIPressesEvent?
    ) {
        if let gameScene = scene as? GameScene {
            gameScene.movingLeft = false
            gameScene.movingRight = false
        }
    }

    #endif
}

// MARK: - Game View
struct GameView: UIViewRepresentable {

    func makeUIView(context: Context) -> SKView {

        let view = KeyboardSKView()

        // Keep the game targeting 60 FPS
        view.preferredFramesPerSecond = 60
        
        view.ignoresSiblingOrder = false
        view.shouldCullNonVisibleNodes = false

        // Hide performance statistics
        view.showsFPS = false
        view.showsNodeCount = false

        let scene = GameScene(
            size: CGSize(width: 900, height: 500)
        )

        scene.scaleMode = .aspectFit

        view.presentScene(scene)

        return view
    }

    func updateUIView(_ uiView: SKView, context: Context) {}
}
