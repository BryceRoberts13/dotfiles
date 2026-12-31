// Sends the media buttons to Spotify, never to Apple Music.
//
//   spotify-keys                     run in the background (the LaunchAgent does this)
//   spotify-keys toggle|next|previous   tell the running copy about a key press (Karabiner does this)
//
// Keyboard keys come from Karabiner. AirPods and other headphones go straight to
// macOS, which opens Music when nothing is playing, so Music is closed again if a
// button is what opened it. Opening Music yourself is left alone.

import AppKit

let spotifyID = "com.spotify.client"
let musicID = "com.apple.Music"
let keyPressed = Notification.Name("com.bryceroberts.spotify-keys")
let home = FileManager.default.homeDirectoryForCurrentUser
let dryRun = CommandLine.arguments.contains("--dry-run")  // log what would happen, leave Spotify alone

func log(_ text: String) {
    print("\(Date().formatted(.iso8601)) \(text)")
    fflush(stdout)
}

// MARK: - Spotify

func spotifyApp() -> NSRunningApplication? {
    NSRunningApplication.runningApplications(withBundleIdentifier: spotifyID).first { !$0.isTerminated }
}

/// Runs AppleScript inside a `tell Spotify` block. Nil means it failed.
@discardableResult
func spotify(_ body: String) -> String? {
    let source = """
        with timeout of 5 seconds
        tell application id "\(spotifyID)"
        \(body)
        end tell
        end timeout
        """
    var error: NSDictionary?
    let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
    if let error {
        log("Spotify: \(error[NSAppleScript.errorMessage] ?? error)")
        return nil
    }
    return result?.stringValue ?? ""
}

/// Liked Songs belongs to an account, and Spotify keeps the signed-in one in its prefs file.
func likedSongs() -> String? {
    let prefs = home.appending(path: "Library/Application Support/Spotify/prefs")
    guard let text = try? String(contentsOf: prefs, encoding: .utf8),
          let match = text.firstMatch(of: #/autologin\.canonical_username="([^"]+)"/#) else { return nil }
    return "spotify:user:\(match.1):collection"
}

func isPlaying() -> Bool { spotify("return (player state is playing) as text") == "true" }

var starting = false

/// Opens Spotify if needed, then keeps asking for Liked Songs until it plays.
func playLikedSongs() {
    guard !starting else { return }
    guard let liked = likedSongs() else { return log("no Spotify account in its prefs file") }
    starting = true
    let deadline = Date().addingTimeInterval(45)
    var lastAsked = Date.distantPast

    func attempt() {
        if spotifyApp()?.isFinishedLaunching == true {
            if lastAsked != .distantPast, isPlaying() {
                starting = false
                return log("playing Liked Songs")
            }
            // Asking again too soon would restart a song that is still loading.
            if Date().timeIntervalSince(lastAsked) > 3 {
                spotify("play track \"\(liked)\"")
                lastAsked = Date()
            }
        }
        guard Date() < deadline else {
            starting = false
            return log("gave up: Spotify didn't start playing")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: attempt)
    }

    if spotifyApp() == nil {
        let themed = home.appending(path: "Applications/Spotify TUI.app")
        let app = FileManager.default.fileExists(atPath: themed.path)
            ? themed : NSWorkspace.shared.urlForApplication(withBundleIdentifier: spotifyID)
        guard let app else { starting = false; return log("Spotify isn't installed") }
        log("opening Spotify")
        let options = NSWorkspace.OpenConfiguration()
        options.activates = false
        NSWorkspace.shared.openApplication(at: app, configuration: options)
    }
    attempt()
}

func press(_ key: String) {
    if dryRun { return log("would press \(key)") }
    guard !starting else { return }
    // Open but with nothing loaded counts as not being up.
    guard spotifyApp() != nil, spotify("return id of current track") != nil else { return playLikedSongs() }
    switch key {
    case "toggle": spotify("playpause")
    case "play": spotify("play")
    case "next": spotify("next track")
    case "previous": spotify("previous track")
    default: log("unknown key \(key)")
    }
}

// MARK: - Music

/// Whether a media button is what just opened Music. Only the system log says so.
func mediaButtonOpenedMusic() -> Bool {
    let show = Process()
    show.executableURL = URL(filePath: "/usr/bin/log")
    show.arguments = ["show", "--last", "4s", "--style", "compact", "--predicate", """
        process == "mediaremoted" AND eventMessage BEGINSWITH "Request: MRDLaunchApplicationWithReason" \
        AND eventMessage ENDSWITH "for \(musicID)"
        """]
    let output = Pipe()
    show.standardOutput = output
    do { try show.run() } catch { log("can't read the system log: \(error)"); return false }
    let text = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    return text.contains("MRDLaunchApplicationWithReason")
}

func musicOpening(_ note: Notification) {
    guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
          app.bundleIdentifier == musicID else { return }
    // Freeze it while checking, so it can't show a window or play anything.
    kill(app.processIdentifier, SIGSTOP)
    if mediaButtonOpenedMusic() {
        kill(app.processIdentifier, SIGKILL)
        log("closed Music, a media button opened it")
        press("play")
    } else {
        kill(app.processIdentifier, SIGCONT)
        log("left Music alone, you opened it")
    }
}

// MARK: - Main

if let key = CommandLine.arguments.dropFirst().first, !key.hasPrefix("-") {
    DistributedNotificationCenter.default().postNotificationName(
        keyPressed, object: key, userInfo: nil, deliverImmediately: true)
    exit(0)
}

NSApplication.shared.setActivationPolicy(.prohibited)
DistributedNotificationCenter.default().addObserver(forName: keyPressed, object: nil, queue: .main) {
    if let key = $0.object as? String { press(key) }
}
NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.willLaunchApplicationNotification, object: nil, queue: .main, using: musicOpening)
// Harmless question, so macOS asks for permission now and not on the first key press.
if !dryRun, spotifyApp() != nil { spotify("return player state as text") }
log("ready\(dryRun ? " (dry run)" : "")")
NSApplication.shared.run()
