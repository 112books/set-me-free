import Darwin

enum MemoryReader {
    static func read() -> MemoryStats? {
        guard let vm = readVM() else { return nil }
        let page = UInt64(getpagesize())

        let free = UInt64(vm.free_count) &- UInt64(vm.speculative_count)
        let internalPages = UInt64(vm.internal_page_count)
        let purgeable = UInt64(vm.purgeable_count)
        let appPages = internalPages > purgeable ? internalPages - purgeable : 0

        return MemoryStats(
            total: totalMemory(),
            free: (UInt64(vm.free_count) > UInt64(vm.speculative_count) ? free : 0) * page,
            appMemory: appPages * page,
            wired: UInt64(vm.wire_count) * page,
            compressed: UInt64(vm.compressor_page_count) * page,
            cached: (UInt64(vm.external_page_count) + purgeable) * page,
            swapUsed: swapUsed(),
            pressure: pressure()
        )
    }

    private static func readVM() -> vm_statistics64? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let kr = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        return kr == KERN_SUCCESS ? stats : nil
    }

    private static func totalMemory() -> UInt64 {
        var value: UInt64 = 0
        var size = MemoryLayout<UInt64>.size
        sysctlbyname("hw.memsize", &value, &size, nil, 0)
        return value
    }

    private static func swapUsed() -> UInt64 {
        var sw = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        guard sysctlbyname("vm.swapusage", &sw, &size, nil, 0) == 0 else { return 0 }
        return sw.xsu_used
    }

    private static func pressure() -> Pressure {
        var level: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0) == 0 else {
            return .normal
        }
        return Pressure(rawValue: level) ?? .normal
    }
}
