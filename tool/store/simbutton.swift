// Presses a simulator's lock or home button, as Simulator's Device menu does,
// through Xcode's private SimulatorKit HID client (the way idb does it).
// capture.sh builds it once: xcrun swiftc -O tool/store/simbutton.swift -o build/store/simbutton
//   build/store/simbutton <udid> lock|home
// Exits non-zero when the private API is not there; capture.sh then waits
// for the button to be pressed by hand.
import Foundation
import ObjectiveC

func fail(_ message: String) -> Never {
  FileHandle.standardError.write((message + "\n").data(using: .utf8)!)
  exit(1)
}

let args = CommandLine.arguments
// SimulatorKit's button sources; the hardware target; down and up.
let sources: [String: Int32] = ["home": 0x0, "lock": 0x1]
guard args.count == 3, let source = sources[args[2]] else { fail("usage: simbutton <udid> lock|home") }
let udid = args[1].uppercased()

let pipe = Pipe()
let select = Process()
select.executableURL = URL(fileURLWithPath: "/usr/bin/xcode-select")
select.arguments = ["-p"]
select.standardOutput = pipe
try? select.run()
select.waitUntilExit()
let developer = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)!
  .trimmingCharacters(in: .whitespacesAndNewlines)

guard dlopen("/Library/Developer/PrivateFrameworks/CoreSimulator.framework/CoreSimulator", RTLD_NOW) != nil,
  let kit = dlopen(developer + "/../SharedFrameworks/SimulatorKit.framework/SimulatorKit", RTLD_NOW)
    ?? dlopen(developer + "/Library/PrivateFrameworks/SimulatorKit.framework/SimulatorKit", RTLD_NOW)
else { fail("CoreSimulator or SimulatorKit not found") }

guard let contextClass = NSClassFromString("SimServiceContext") as? NSObject.Type,
  let context = contextClass.perform(
    NSSelectorFromString("sharedServiceContextForDeveloperDir:error:"), with: developer, with: nil)?
    .takeUnretainedValue() as? NSObject,
  let set = context.perform(NSSelectorFromString("defaultDeviceSetWithError:"), with: nil)?
    .takeUnretainedValue() as? NSObject,
  let devices = set.value(forKey: "devices") as? [NSObject],
  let device = devices.first(where: { ($0.value(forKey: "UDID") as? NSUUID)?.uuidString == udid })
else { fail("no simulator \(udid)") }

guard
  let clientClass = (NSClassFromString("SimulatorKit.SimDeviceLegacyHIDClient")
    ?? NSClassFromString("_TtC12SimulatorKit24SimDeviceLegacyHIDClient")) as? NSObject.Type,
  let client = (clientClass.perform(NSSelectorFromString("alloc"))?.takeUnretainedValue() as? NSObject)?
    .perform(NSSelectorFromString("initWithDevice:error:"), with: device, with: nil)?
    .takeUnretainedValue() as? NSObject,
  let symbol = dlsym(kit, "IndigoHIDMessageForButton")
else { fail("SimulatorKit's HID client is not there") }

typealias MessageForButton = @convention(c) (Int32, Int32, Int32) -> UnsafeMutableRawPointer
let messageFor = unsafeBitCast(symbol, to: MessageForButton.self)
typealias Send = @convention(c) (
  AnyObject, Selector, UnsafeMutableRawPointer, ObjCBool, DispatchQueue,
  @convention(block) (NSError?) -> Void
) -> Void
let sendSelector = NSSelectorFromString("sendWithMessage:freeWhenDone:completionQueue:completion:")
guard client.responds(to: sendSelector) else { fail("the HID client cannot send") }
let send = unsafeBitCast(client.method(for: sendSelector), to: Send.self)

let queue = DispatchQueue(label: "simbutton")
for direction: Int32 in [1, 2] {  // down, up
  let done = DispatchSemaphore(value: 0)
  var failure: NSError?
  send(client, sendSelector, messageFor(source, direction, 0x33), true, queue) { error in
    failure = error
    done.signal()
  }
  if done.wait(timeout: .now() + 5) == .timedOut { fail("the simulator did not answer") }
  if let failure { fail(failure.localizedDescription) }
  usleep(80_000)
}
