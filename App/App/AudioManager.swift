import AVFoundation
import WebKit

class AudioManager: NSObject, WKScriptMessageHandler {
    private var bgmPlayer: AVAudioPlayer?
    private var sfxPlayers: [String: AVAudioPlayer] = [:]
    private var bgmVolume: Float = 0.45
    private var sfxVolume: Float = 0.80
    private var bgmStarted = false

    override init() {
        super.init()
        setupAudioSession()
        preloadSFX()
    }

    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("[AudioManager] Audio session error: \(error)")
        }
    }

    private func preloadSFX() {
        for name in ["hanabi_one", "hanabi_rensa"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "mp3", subdirectory: "public"),
                  let player = try? AVAudioPlayer(contentsOf: url) else {
                print("[AudioManager] SFX not found: \(name)")
                continue
            }
            player.volume = sfxVolume
            player.prepareToPlay()
            sfxPlayers[name] = player
        }
    }

    // Called on main thread by WebKit
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let cmd = body["cmd"] as? String else { return }

        switch cmd {
        case "playBGM":
            let filename = body["filename"] as? String ?? "Midnight_Matsuri.mp3"
            playBGM(filename: filename)
        case "stopBGM":
            bgmPlayer?.stop()
            bgmStarted = false
        case "pauseBGM":
            bgmPlayer?.pause()
        case "resumeBGM":
            if bgmStarted && bgmVolume > 0,
               let player = bgmPlayer, !player.isPlaying {
                player.play()
            }
        case "setBGMVolume":
            let vol = Float((body["volume"] as? Double) ?? Double(bgmVolume))
            bgmVolume = max(0, min(1, vol))
            bgmPlayer?.volume = bgmVolume
            if bgmVolume == 0 {
                bgmPlayer?.pause()
            } else if bgmStarted, let player = bgmPlayer, !player.isPlaying {
                player.play()
            }
        case "playSFX":
            let name = body["name"] as? String ?? ""
            playSFX(name: name)
        case "stopSFX":
            let name = body["name"] as? String ?? ""
            let fade = (body["fadeDuration"] as? Double) ?? 0.2
            stopSFX(name: name, fadeDuration: fade)
        case "stopAllSFX":
            let fade = (body["fadeDuration"] as? Double) ?? 0.2
            stopAllSFX(fadeDuration: fade)
        case "setSFXVolume":
            let vol = Float((body["volume"] as? Double) ?? Double(sfxVolume))
            sfxVolume = max(0, min(1, vol))
            for (_, player) in sfxPlayers where !player.isPlaying {
                player.volume = sfxVolume
            }
        default:
            break
        }
    }

    private func playBGM(filename: String) {
        let base = filename.hasSuffix(".mp3") ? String(filename.dropLast(4)) : filename
        guard let url = Bundle.main.url(forResource: base, withExtension: "mp3", subdirectory: "public") else {
            print("[AudioManager] BGM file not found: \(filename)")
            return
        }
        do {
            bgmPlayer = try AVAudioPlayer(contentsOf: url)
            bgmPlayer?.numberOfLoops = -1
            bgmPlayer?.volume = bgmVolume
            bgmPlayer?.prepareToPlay()
            if bgmVolume > 0 {
                bgmPlayer?.play()
                bgmStarted = true
            }
        } catch {
            print("[AudioManager] BGM playback error: \(error)")
        }
    }

    private func playSFX(name: String) {
        guard !name.isEmpty, let player = sfxPlayers[name] else { return }
        player.volume = sfxVolume
        if player.isPlaying { player.stop() }
        player.currentTime = 0
        player.play()
    }

    private func stopSFX(name: String, fadeDuration: Double) {
        guard let player = sfxPlayers[name], player.isPlaying else { return }
        let restoreVol = sfxVolume
        if fadeDuration > 0 {
            player.setVolume(0, fadeDuration: fadeDuration)
            DispatchQueue.main.asyncAfter(deadline: .now() + fadeDuration + 0.05) {
                player.stop()
                player.volume = restoreVol
            }
        } else {
            player.stop()
            player.volume = restoreVol
        }
    }

    private func stopAllSFX(fadeDuration: Double) {
        for (_, player) in sfxPlayers {
            guard player.isPlaying else { continue }
            let restoreVol = sfxVolume
            if fadeDuration > 0 {
                player.setVolume(0, fadeDuration: fadeDuration)
                DispatchQueue.main.asyncAfter(deadline: .now() + fadeDuration + 0.05) {
                    player.stop()
                    player.volume = restoreVol
                }
            } else {
                player.stop()
                player.volume = restoreVol
            }
        }
    }
}
