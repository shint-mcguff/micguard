import AppKit
import CoreAudio

let version = "0.1.0"

func printUsage() {
    print("""
    micguard \(version) — see when your mic is live, mute it in one click

    USAGE:
      micguard              Launch the menu bar app (icon turns red when the mic is in use)
      micguard status       Show the current input device, whether it's in use, and mute state
      micguard mute         Mute the microphone
      micguard unmute       Unmute the microphone
      micguard toggle       Toggle mute
      micguard --version    Print the version
      micguard --help       Show this help
    """)
}

func requireDevice() -> AudioObjectID {
    guard let device = AudioInput.defaultInputDeviceID() else {
        FileHandle.standardError.write(Data("No microphone found.\n".utf8))
        exit(1)
    }
    return device
}

func setMute(_ muted: Bool) {
    let device = requireDevice()
    if AudioInput.setMuted(device, muted) {
        print("Microphone \(muted ? "muted" : "unmuted")")
    } else {
        FileHandle.standardError.write(Data("This device doesn't support muting via CoreAudio.\n".utf8))
        exit(1)
    }
}

let arguments = Array(CommandLine.arguments.dropFirst())

switch arguments.first {
case "--version", "-v":
    print(version)

case "--help", "-h":
    printUsage()

case "status":
    let device = requireDevice()
    print("Mic:    \(AudioInput.name(of: device))")
    print("In use: \(AudioInput.isRunningSomewhere(device) ? "yes" : "no")")
    print("Muted:  \(AudioInput.isMuted(device) ? "yes" : "no")")

case "mute":
    setMute(true)

case "unmute":
    setMute(false)

case "toggle":
    let device = requireDevice()
    setMute(!AudioInput.isMuted(device))

case .some(let unknown) where unknown.hasPrefix("-"):
    FileHandle.standardError.write(Data("Unknown option: \(unknown)\n".utf8))
    printUsage()
    exit(2)

default:
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
