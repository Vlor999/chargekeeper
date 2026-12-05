import Foundation

enum USBDeviceKind: Equatable {
    case hub, billboard, other
}

struct USBDevice: Equatable {
    var kind: USBDeviceKind
    var productName: String?
    var powerSinkMilliamps: Int
}

struct USBDeviceInRegistry: Equatable {
    var device: USBDevice
    var macUSBCPort: Int?
    var behindHub: Bool
}

extension USBDeviceInRegistry {
    var canNameItsPort: Bool {
        guard device.kind != .hub else { return false }
        return !behindHub || (device.kind != .billboard && device.powerSinkMilliamps > 0)
    }

    func preference(name: String) -> (behindHub: Int, negatedMilliamps: Int, name: String) {
        behindHub ? (1, -device.powerSinkMilliamps, name) : (0, 0, name)
    }
}

func usbDeviceNamesByMacPort(_ devices: [USBDeviceInRegistry]) -> [Int: String] {
    var chosen: [Int: (behindHub: Int, negatedMilliamps: Int, name: String)] = [:]
    for entry in devices where entry.canNameItsPort {
        guard let port = entry.macUSBCPort, let name = entry.device.productName else { continue }
        let candidate = entry.preference(name: name)
        if let current = chosen[port], current <= candidate { continue }
        chosen[port] = candidate
    }
    return chosen.mapValues(\.name)
}
