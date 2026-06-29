import CoreAudio
import Foundation

/// Thin CoreAudio wrapper around the default audio input device.
enum AudioInput {
    private static let system = AudioObjectID(kAudioObjectSystemObject)

    static func defaultInputDeviceID() -> AudioObjectID? {
        var address = property(kAudioHardwarePropertyDefaultInputDevice)
        var deviceID = AudioObjectID(0)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = AudioObjectGetPropertyData(system, &address, 0, nil, &size, &deviceID)
        return status == noErr && deviceID != 0 ? deviceID : nil
    }

    static func name(of device: AudioObjectID) -> String {
        var address = property(kAudioObjectPropertyName)
        var size = UInt32(MemoryLayout<CFString?>.size)
        var cfName: CFString?
        let status = withUnsafeMutablePointer(to: &cfName) {
            AudioObjectGetPropertyData(device, &address, 0, nil, &size, $0)
        }
        return (status == noErr ? (cfName as String?) : nil) ?? "Microphone"
    }

    /// Whether some app is currently capturing from this input device.
    static func isRunningSomewhere(_ device: AudioObjectID) -> Bool {
        var address = property(kAudioDevicePropertyDeviceIsRunningSomewhere)
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(device, &address, 0, nil, &size, &running)
        return status == noErr && running != 0
    }

    static func isMuted(_ device: AudioObjectID) -> Bool {
        if let mute = muteValue(device) { return mute }
        // No mute property: treat near-zero input volume as muted.
        if let volume = volume(device) { return volume < 0.01 }
        return false
    }

    /// Mutes or unmutes the input device. Returns true on success.
    @discardableResult
    static func setMuted(_ device: AudioObjectID, _ muted: Bool) -> Bool {
        var muteAddress = property(kAudioDevicePropertyMute, scope: kAudioObjectPropertyScopeInput)
        if AudioObjectHasProperty(device, &muteAddress) {
            var settable: DarwinBoolean = false
            if AudioObjectIsPropertySettable(device, &muteAddress, &settable) == noErr, settable.boolValue {
                var value: UInt32 = muted ? 1 : 0
                return AudioObjectSetPropertyData(
                    device, &muteAddress, 0, nil, UInt32(MemoryLayout<UInt32>.size), &value) == noErr
            }
        }
        // Fallback: drive the input volume to 0 (mute) or full (unmute).
        var volumeAddress = property(kAudioDevicePropertyVolumeScalar, scope: kAudioObjectPropertyScopeInput)
        guard AudioObjectHasProperty(device, &volumeAddress) else { return false }
        var value: Float32 = muted ? 0 : 1
        return AudioObjectSetPropertyData(
            device, &volumeAddress, 0, nil, UInt32(MemoryLayout<Float32>.size), &value) == noErr
    }

    /// Runs `block` on the main queue when the running state or default input changes.
    @discardableResult
    static func observeChanges(_ block: @escaping () -> Void) -> () -> Void {
        let listener: AudioObjectPropertyListenerBlock = { _, _ in block() }
        var defaultAddress = property(kAudioHardwarePropertyDefaultInputDevice)
        AudioObjectAddPropertyListenerBlock(system, &defaultAddress, DispatchQueue.main, listener)

        // Also watch the running state of the current default device.
        var deviceListener: (AudioObjectID, AudioObjectPropertyAddress)?
        if let device = defaultInputDeviceID() {
            var runAddress = property(kAudioDevicePropertyDeviceIsRunningSomewhere)
            AudioObjectAddPropertyListenerBlock(device, &runAddress, DispatchQueue.main, listener)
            deviceListener = (device, runAddress)
        }

        return {
            AudioObjectRemovePropertyListenerBlock(system, &defaultAddress, DispatchQueue.main, listener)
            if var entry = deviceListener {
                AudioObjectRemovePropertyListenerBlock(entry.0, &entry.1, DispatchQueue.main, listener)
            }
        }
    }

    // MARK: - Private

    private static func muteValue(_ device: AudioObjectID) -> Bool? {
        var address = property(kAudioDevicePropertyMute, scope: kAudioObjectPropertyScopeInput)
        guard AudioObjectHasProperty(device, &address) else { return nil }
        var muted: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &muted) == noErr else { return nil }
        return muted != 0
    }

    private static func volume(_ device: AudioObjectID) -> Float32? {
        var address = property(kAudioDevicePropertyVolumeScalar, scope: kAudioObjectPropertyScopeInput)
        guard AudioObjectHasProperty(device, &address) else { return nil }
        var value: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    private static func property(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }
}
