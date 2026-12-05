import Foundation

struct USBDevice: Equatable {
    var isHub: Bool
    var productName: String?
    var powerSinkMilliamps: Int
}

enum USBRegistryAncestor: Equatable {
    case macUSBCPort(Int)
    case otherEntry
}

struct USBDeviceInRegistry: Equatable {
    var device: USBDevice
    var ancestors: [USBRegistryAncestor]

    var macUSBCPort: Int? {
        for ancestor in ancestors { if case let .macUSBCPort(number) = ancestor { return number } }
        return nil
    }
}

func usbDeviceNamesByMacPort(_ devices: [USBDeviceInRegistry]) -> [Int: String] {
    var chosen: [Int: (negatedMilliamps: Int, name: String)] = [:]
    for entry in devices where !entry.device.isHub {
        guard let port = entry.macUSBCPort, let name = entry.device.productName else { continue }
        let candidate = (negatedMilliamps: -entry.device.powerSinkMilliamps, name: name)
        if let current = chosen[port], current <= candidate { continue }
        chosen[port] = candidate
    }
    return chosen.mapValues(\.name)
}
