import CoreAudio
import AudioToolbox
import Foundation

enum OutputVolume {
    private static func property(_ selector: AudioObjectPropertySelector,
                                 scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private static func output() -> AudioDeviceID? {
        var device = AudioDeviceID(0)
        var size = UInt32(MemoryLayout.size(ofValue: device))
        var address = property(kAudioHardwarePropertyDefaultOutputDevice)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr,
              device != kAudioObjectUnknown else { return nil }
        return device
    }

    private static func control(_ device: AudioDeviceID) -> AudioObjectPropertyAddress? {
        for selector in [kAudioHardwareServiceDeviceProperty_VirtualMainVolume, kAudioDevicePropertyVolumeScalar] {
            var address = property(selector, scope: kAudioDevicePropertyScopeOutput)
            var writable = DarwinBoolean(false)
            if AudioObjectHasProperty(device, &address),
               AudioObjectIsPropertySettable(device, &address, &writable) == noErr, writable.boolValue { return address }
        }
        return nil
    }

    private static func muteControl(_ device: AudioDeviceID) -> AudioObjectPropertyAddress? {
        var address = property(kAudioDevicePropertyMute, scope: kAudioDevicePropertyScopeOutput)
        var writable = DarwinBoolean(false)
        guard AudioObjectHasProperty(device, &address),
              AudioObjectIsPropertySettable(device, &address, &writable) == noErr, writable.boolValue else { return nil }
        return address
    }

    static func muted() -> Bool? {
        guard let device = output(), var address = muteControl(device) else { return nil }
        var flag: UInt32 = 0
        var size = UInt32(MemoryLayout.size(ofValue: flag))
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &flag) == noErr else { return nil }
        return flag != 0
    }

    static func setMuted(_ muted: Bool) -> Bool {
        guard let device = output(), var address = muteControl(device) else { return false }
        var flag: UInt32 = muted ? 1 : 0
        return AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout.size(ofValue: flag)), &flag) == noErr
    }

    static func level() -> Int? {
        guard let device = output(), var address = control(device) else { return nil }
        var scalar: Float32 = 0
        var size = UInt32(MemoryLayout.size(ofValue: scalar))
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &scalar) == noErr, scalar.isFinite else { return nil }
        return Int((min(1,max(0,scalar)) * 100).rounded())
    }

    static func set(_ level: Int) -> Bool {
        guard (0...100).contains(level), let device = output(), var address = control(device) else { return false }
        var scalar = Float32(level) / 100
        return AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout.size(ofValue: scalar)), &scalar) == noErr
    }
}
