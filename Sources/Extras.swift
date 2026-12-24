import SwiftUI
import ApplicationServices

private struct Extra: Identifiable {
    let id = UUID()
    let app: String
    let name: String
    let icon: NSImage?
    let element: AXUIElement
}
private func attribute(_ element:AXUIElement,_ key:String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element,key as CFString,&value) == .success else { return nil }
    return value
}
private func readExtras(_ apps:[NSRunningApplication]) -> [Extra] {
    var results = [Extra]()
    for app in apps where app.processIdentifier != getpid() && !app.isTerminated {
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(ax,0.18)
        guard let bar = attribute(ax,"AXExtrasMenuBar"), CFGetTypeID(bar) == AXUIElementGetTypeID(),
              let children = attribute(bar as! AXUIElement,"AXChildren") as? [AXUIElement] else { continue }
        for child in children {
            let name = ["AXDescription","AXTitle","AXHelp"].compactMap{ attribute(child,$0) as? String }.first{ !$0.isEmpty }
            results.append(Extra(app:app.localizedName ?? "菜单栏",name:name ?? "",icon:app.icon,element:child))
        }
    }
    return results.sorted{$0.app.localizedStandardCompare($1.app) == .orderedAscending}
}
struct ExtrasView: View {
    @State private var allowed = AXIsProcessTrusted()
    @State private var entries = [Extra]()
    @State private var busy = false
    @State private var message = ""
    @State private var query = ""
    func reload(){
        allowed = AXIsProcessTrusted()
        guard allowed, !busy else { return }
        busy = true
        message = ""
        let apps = NSWorkspace.shared.runningApplications
        DispatchQueue.global(qos:.userInitiated).async {
            let found = readExtras(apps)
            DispatchQueue.main.async { entries = found; busy = false }
        }
    }
    var body: some View {
        VStack(spacing:12){
            if allowed {
                HStack{
                    TextField("搜索应用或菜单",text:$query)
                    Button(busy ? "读取中" : "刷新"){ reload() }.disabled(busy)
                }
                if !message.isEmpty { Text(message).foregroundStyle(.orange) }
                ScrollView {
                    LazyVStack{
                        ForEach(entries.filter{ query.isEmpty || ($0.app+$0.name).localizedCaseInsensitiveContains(query) }){ e in
                            Button {
                                AXUIElementSetMessagingTimeout(e.element,0.5)
                                let result = AXUIElementPerformAction(e.element,kAXPressAction as CFString)
                                if result != .success && AXUIElementPerformAction(e.element,kAXShowMenuAction as CFString) != .success {
                                    message = "无法打开该菜单，请先展开图标或刷新列表。"
                                } else { message = "" }
                            } label:{
                                HStack{
                                    if let icon = e.icon { Image(nsImage:icon).resizable().frame(width:24,height:24) }
                                    Text(e.app)
                                    Text(e.name).foregroundStyle(.secondary).lineLimit(1)
                                    Spacer()
                                    Image(systemName:"chevron.right")
                                }.padding(7).background(.background,in:RoundedRectangle(cornerRadius:8))
                            }.buttonStyle(.plain)
                        }
                    }
                }
                Text("列出系统允许读取的菜单项，部分应用不支持远程打开。").font(.caption).foregroundStyle(.secondary)
            } else {
                Spacer()
                Image(systemName:"menubar.rectangle").font(.system(size:38)).foregroundColor(accent)
                Text("从列表打开菜单").font(.headline)
                Text("刘海右侧放不下全部图标时，可通过辅助功能读取并打开应用菜单。基础收起与展开无需此权限。").multilineTextAlignment(.center).lineSpacing(4).frame(width:355)
                Button("打开辅助功能设置"){
                    NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                }.buttonStyle(.borderedProminent).controlSize(.large)
                Button("重新检测"){ reload() }
                Spacer()
            }
        }.onAppear{ reload() }.onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)){ _ in if !allowed { reload() } }
    }
}
