import Foundation
import IOKit

@MainActor
final class HotplugMonitor {
    var onChange: (() -> Void)?
    private var port: IONotificationPortRef?
    private var iterators: [io_iterator_t] = []

    func start() {
        guard port == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        self.port = port
        IONotificationPortSetDispatchQueue(port, .main)
        for event in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var iterator: io_iterator_t = 0
            let matching = IOServiceMatching("AppleMultitouchDevice")
            let status = IOServiceAddMatchingNotification(port, event, matching, hotplugNotification,
                                                          Unmanaged.passUnretained(self).toOpaque(), &iterator)
            if status == KERN_SUCCESS {
                iterators.append(iterator)
                drainServices(iterator)
            }
        }
    }

    func stop() {
        for iterator in iterators { IOObjectRelease(iterator) }
        iterators.removeAll()
        if let port { IONotificationPortDestroy(port) }
        port = nil
    }
}

private func drainServices(_ iterator: io_iterator_t) {
    var service = IOIteratorNext(iterator)
    while service != 0 {
        IOObjectRelease(service)
        service = IOIteratorNext(iterator)
    }
}

private let hotplugNotification: IOServiceMatchingCallback = { pointer, iterator in
    drainServices(iterator)
    if let pointer {
        MainActor.assumeIsolated { Unmanaged<HotplugMonitor>.fromOpaque(pointer).takeUnretainedValue().onChange?() }
    }
}
