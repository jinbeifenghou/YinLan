import SwiftUI
import Carbon
import ServiceManagement

extension NSScreen {
    var layout: Layout { Layout(width: frame.width, rightArea: auxiliaryTopRightArea?.width) }
}
let prefs = UserDefaults.standard
final class Controller: NSObject, NSApplicationDelegate, ObservableObject {
    @Published var folded = false
    @Published var warning = ""
    private var revision = 0
    private var checking = false
    @Published var page = 0
    @Published var displays = [NSScreen]()
    @Published var shortcutOK = false
    @Published var delay = prefs.integer(forKey:"delay") {
        didSet { prefs.set(delay, forKey:"delay"); schedule() }
    }
    var toggleItem: NSStatusItem!
    var divider: NSStatusItem?
    var window: NSWindow?
    var timer: Timer?
    var hotkey: EventHotKeyRef?
    var smoke = CommandLine.arguments.contains("--smoke")
    var probe: NSStatusItem?
    var pinned: NSStatusItem?

    func item(_ name:String, _ length:CGFloat, _ position:Int) -> NSStatusItem {
        let key = "NSStatusItem Preferred Position " + name
        if prefs.object(forKey:key) == nil { prefs.set(position, forKey:key) }
        let result = NSStatusBar.system.statusItem(withLength:length)
        result.autosaveName = name
        return result
    }
    func applicationDidFinishLaunching(_ note: Notification) {
        displays = NSScreen.screens
        toggleItem = item("Toggle", 16, 180)
        if smoke {
            probe = item("Probe",14,260)
            probe?.button?.title = "A"
            pinned = item("Pinned",14,150)
            pinned?.button?.title = "B"
        }
        toggleItem.button?.target = self
        toggleItem.button?.action = #selector(click)
        toggleItem.button?.sendAction(on:[.leftMouseUp,.rightMouseDown])
        NotificationCenter.default.addObserver(self,selector:#selector(refresh),name:NSApplication.didChangeScreenParametersNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(schedule),name:NSWindow.didResignKeyNotification,object:nil)
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _,_,_ in
            controller.flip()
            return noErr
        },1,&event,nil,nil)
        shortcutOK = RegisterEventHotKey(UInt32(kVK_ANSI_B),UInt32(cmdKey | optionKey),EventHotKeyID(signature:0x464F4C44,id:1),GetApplicationEventTarget(),0,&hotkey) == noErr
        render()
        if smoke { testCycle(); return }
        if !prefs.bool(forKey:"started") {
            prefs.set(true,forKey:"started")
            show()
        } else if prefs.bool(forKey:"folded") {
            let initial = revision
            DispatchQueue.main.asyncAfter(deadline:.now()+0.8){
                if self.revision == initial { self.setFold(true) }
            }
        } else { schedule() }
    }
    func applicationShouldHandleReopen(_ sender:NSApplication, hasVisibleWindows flag:Bool)->Bool { setFold(false); show(); return true }
    func applicationWillTerminate(_ notification: Notification) {
        removeSpacer()
        if let key = hotkey { UnregisterEventHotKey(key) }
    }
    @objc func refresh() {
        displays = NSScreen.screens
        let restore = folded || checking
        setFold(false)
        let token = revision
        if restore {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.6) {
                if self.revision == token { self.setFold(true) }
            }
        }
    }
    func removeSpacer() {
        if let spacer = divider {
            NSStatusBar.system.removeStatusItem(spacer)
            divider = nil
        }
    }
    func render() {
        let label = folded ? "展开隐藏图标" : "收起左侧图标"
        toggleItem.button?.image = NSImage(systemSymbolName:folded ? "chevron.left" : "chevron.right",accessibilityDescription:label)
        toggleItem.button?.toolTip = label + "  ⌥⌘B · 右键设置 · ⌘ 拖到右侧常驻，左侧隐藏"
    }
    @objc func schedule() {
        timer?.invalidate()
        guard !folded, !checking, warning.isEmpty, delay > 0, window?.isKeyWindow != true, !smoke else { return }
        timer = Timer.scheduledTimer(withTimeInterval:Double(delay),repeats:false){ [weak self] _ in guard let owner = self else { return }
            if NSEvent.pressedMouseButtons & 1 != 0 || NSEvent.modifierFlags.contains(.command) {
                owner.schedule()
            } else { owner.setFold(true) }
        }
    }
    @objc func flip() { setFold(!(folded || checking)) }

    private func visibleArrow() -> NSWindow? {
        guard let w = toggleItem.button?.window, w.occlusionState.contains(.visible),
              let screen = w.screen, screen.frame.contains(NSPoint(x:w.frame.midX,y:w.frame.midY))
              else { return nil }
        return w
    }
    private func recover() {
        setFold(false)
        timer?.invalidate()
        warning = "箭头位置异常，已取消收起。请将箭头向右移一格后重试。"
        if !smoke { show() }
    }
    func setFold(_ value:Bool) {
        revision += 1
        timer?.invalidate()
        warning = ""
        checking = false
        removeSpacer()
        folded = false
        if !smoke { prefs.set(false,forKey:"folded") }
        render()
        guard value else { schedule(); return }
        guard let arrow = visibleArrow(), let screen = arrow.screen else { recover(); return }
        checking = true
        let saved = prefs.object(forKey:"NSStatusItem Preferred Position Toggle") as? NSNumber ?? 180
        let measured = max(1, Int((screen.frame.maxX - arrow.frame.maxX).rounded()))
        let candidates = [saved.intValue, saved.intValue + 1, measured, measured + 1]
        placeSpacer(candidates[...], token:revision, low:0, high:max(measured+100,saved.intValue+100), remaining:12)
    }
    private func placeSpacer(_ candidates:ArraySlice<Int>, token:Int, low:Int, high:Int, remaining:Int) {
        guard remaining > 0, low <= high else { recover(); return }
        let position = candidates.first ?? (low + (high - low)/2)
        let name = "Spacer-\(position)"
        prefs.set(position,forKey:"NSStatusItem Preferred Position " + name)
        let spacer = item(name,1,position)
        divider = spacer
        spacer.button?.isEnabled = false
        // Let the menu bar settle at minimum width before hiding anything.
        DispatchQueue.main.asyncAfter(deadline:.now()+0.095) {
            guard token == self.revision else { return }
            guard let arrow = self.visibleArrow(), let screen = arrow.screen,
                  let w = spacer.button?.window, w.occlusionState.contains(.visible),
                  Layout.adjacentLeft(w.frame,of:arrow.frame) else {
                let tooFarRight: Bool
                if let frame = spacer.button?.window?.frame, let anchor = self.toggleItem.button?.window?.frame,
                   spacer.button?.window?.occlusionState.contains(.visible) == true {
                    tooFarRight = frame.midX > anchor.midX || self.visibleArrow() == nil
                } else {
                    tooFarRight = false
                }
                self.removeSpacer()
                let lower = tooFarRight ? max(low,position+1) : low
                let upper = tooFarRight ? high : min(high,position-1)
                let next = candidates.dropFirst().filter { $0 >= lower && $0 <= upper }
                self.placeSpacer(next[...],token:token,low:lower,high:upper,remaining:remaining-1)
                return
            }
            spacer.length = screen.layout.spacer
            for delay in [0.18,0.55,1.25] {
                DispatchQueue.main.asyncAfter(deadline:.now()+delay) {
                    guard token == self.revision else { return }
                    guard self.visibleArrow() != nil else { self.recover(); return }
                    if self.checking {
                        self.checking = false
                        self.folded = true
                        self.render()
                        if !self.smoke { prefs.set(true,forKey:"folded") }
                    }
                }
            }
        }
    }
    @objc func click(_ sender:NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseDown || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            timer?.invalidate()
            defer { schedule() }
            let menu = NSMenu()
            menu.addItem(withTitle:"设置…",action:#selector(show),keyEquivalent:",").target = self
            menu.addItem(withTitle:"通用设置…",action:#selector(general),keyEquivalent:"").target = self
            menu.addItem(.separator())
            for (title,action) in [(folded ? "展开隐藏图标":"收起左侧图标",#selector(flip)),("快捷访问…",#selector(access)),("退出 隐栏",#selector(quit))] {
                if action == #selector(quit) { menu.addItem(.separator()) }
                menu.addItem(withTitle:title,action:action,keyEquivalent:"").target = self
            }
            let y = sender.isFlipped ? sender.bounds.maxY + 3 : sender.bounds.minY - 3
            menu.popUp(positioning:nil,at:NSPoint(x:0,y:y),in:sender)
        } else { flip() }
    }
    @objc func quit(){ NSApp.terminate(nil) }
    @objc func general(){ show(); page = 2 }
    @objc func access(){ show(); page = 1 }
    @objc func show() {
        page = 0
        if window == nil {
            let w = NSWindow(contentRect:NSRect(x:0,y:0,width:570,height:465),styleMask:[.titled,.closable,.miniaturizable,.fullSizeContentView],backing:.buffered,defer:false)
            w.title = "隐栏"
            w.titleVisibility = .hidden
            w.titlebarAppearsTransparent = true
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView:SettingsView(model:self))
            w.center()
            window = w
        }
        timer?.invalidate()
        NSApp.activate(ignoringOtherApps:true)
        window?.makeKeyAndOrderFront(nil)
    }
    func testCycle() {
        show()
        for n in 1...5 {
            DispatchQueue.main.asyncAfter(deadline:.now()+Double(n)*1.9) {
                let visible = { (i:NSStatusItem) in i.button!.window!.occlusionState.contains(.visible) }
                let states = [visible(self.toggleItem),visible(self.pinned!),visible(self.probe!)]
                print(n,states)
                precondition(states == [true,true,n % 2 == 1])
                if n == 5 { self.quit() } else { self.setFold(n % 2 == 1); self.page = n % 3 }
            }
        }
    }
}
let app = NSApplication.shared
let controller = Controller()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
