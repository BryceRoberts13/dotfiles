# Spotify keys

Play/pause, next and previous always go to Spotify, never Apple Music. If Spotify is closed, any of them opens it and plays Liked Songs.

- **Keyboard:** the "Media keys → Spotify" rule in `karabiner/karabiner.json` (Shift Leader profile) calls `spotify-keys`. This holds even while a browser video is playing. To give the keys back to whatever is playing, turn that rule off in Karabiner.
- **AirPods and other headphones:** these go straight to macOS, so they still control whatever is playing. When nothing is, macOS opens Music; the helper closes it and starts Spotify instead. It leaves Music alone when you open it yourself.

## New Mac

```bash
cd ~/.config/spotify-keys
swiftc -O spotify-keys.swift -o spotify-keys
cp com.bryceroberts.spotify-keys.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.bryceroberts.spotify-keys.plist
```

Allow it to control Spotify when macOS asks. After a rebuild, run `launchctl kickstart -k gui/$(id -u)/com.bryceroberts.spotify-keys`; macOS may ask again.

- Log: `~/Library/Logs/spotify-keys.log`
- Turn it off: `launchctl bootout gui/$(id -u)/com.bryceroberts.spotify-keys`, and turn off the Karabiner rule.
