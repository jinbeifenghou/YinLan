import SwiftUI
import ServiceManagement

let accent = Color(red:0.25,green:0.39,blue:0.91)
struct SettingsView: View {
    @ObservedObject var model: Controller
    @State var login = SMAppService.mainApp.status == .enabled
    @State var error = ""
    var body: some View {
        VStack(spacing:18) {
            HStack(spacing:12){
                Image(nsImage: NSApp.applicationIconImage).resizable().interpolation(.high).frame(width:52,height:52).accessibilityHidden(true)
                VStack(alignment:.leading,spacing:3){
                    Text("隐栏").font(.title2.bold())
                    Text("菜单栏管理").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Picker("",selection:$model.page){
                    Text("图标布局").tag(0)
                    Text("快捷访问").tag(1)
                    Text("通用").tag(2)
                }.labelsHidden().pickerStyle(.segmented).frame(width:260)
            }
            if model.page == 0 { arrangement }
            else if model.page == 1 { ExtrasView() }
            else { general }
            Spacer(minLength:0)
            Divider()
            HStack {
                Circle().fill(model.folded ? Color.orange : Color.green).frame(width:7,height:7)
                Text(model.folded ? "已收起" : "已展开")
                Text(model.shortcutOK ? "⌥ ⌘ B 切换" : "快捷键已被占用").foregroundStyle(.secondary)
                Spacer()
                Button("退出隐栏"){ model.quit() }.buttonStyle(.plain).foregroundStyle(.secondary)
            }.font(.callout)
        }.padding(.horizontal,28).padding(.top,36).padding(.bottom,18).frame(width:570,height:465).background(Color(nsColor:.windowBackgroundColor)).tint(accent)
    }
    var arrangement: some View {
        VStack(alignment:.leading, spacing:16){
            VStack(spacing:14){
                HStack(spacing:12){
                    HStack(spacing:16){
                        ForEach(["cloud","headphones","paperplane","moon"],id:\.self){ Image(systemName:$0) }
                    }.foregroundColor(accent).opacity(model.folded ? 0 : 1).frame(maxWidth:.infinity)
                    Button { model.flip() } label:{
                        Image(systemName:model.folded ? "chevron.left":"chevron.right").font(.body.bold()).foregroundStyle(.white).frame(width:26,height:26).background(accent,in:Circle())
                    }.buttonStyle(.plain)
                    Image(systemName:"wifi")
                    Image(systemName:"battery.100")
                    Image(systemName:"switch.2")
                    Text("09:41").font(.system(.body,design:.rounded).weight(.medium))
                }.font(.system(size:16)).padding(.horizontal,16).frame(height:46).background(.background,in:RoundedRectangle(cornerRadius:12))
                HStack {
                    Text("隐藏区").foregroundColor(accent).frame(maxWidth:.infinity)
                    Text("常驻区").frame(width:190)
                }.font(.callout.weight(.medium))
            }.padding(18).background(accent.opacity(0.09),in:RoundedRectangle(cornerRadius:16)).animation(.easeOut(duration:0.18),value:model.folded)
            Text("在屏幕顶部整理图标").font(.headline)
            if !model.warning.isEmpty { Text(model.warning).foregroundStyle(.orange).font(.callout) }
            Text("先单击箭头展开，再按住 ⌘ 拖动屏幕顶部的图标。拖到箭头右侧，在希望常驻的位置松开。拖回左侧，下次收起时就会隐藏。").lineSpacing(4).fixedSize(horizontal:false,vertical:true)
            HStack{
                Text("单击箭头切换，右键打开设置菜单。").foregroundStyle(.secondary)
                Spacer()
                Button(model.folded ? "展开隐藏图标" : "收起左侧图标"){ model.flip() }.controlSize(.large).buttonStyle(.borderedProminent)
            }
        }
    }
    var general: some View {
        VStack(alignment:.leading,spacing:14){
            Toggle("登录后自动启动",isOn:Binding(get:{login},set:{v in
                do {
                    if v { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    error = SMAppService.mainApp.status == .requiresApproval ? "请在系统设置的登录项中允许隐栏启动。" : ""
                } catch { self.error = error.localizedDescription }
                login = SMAppService.mainApp.status == .enabled
            })).toggleStyle(.switch)
            if !error.isEmpty { Text(error).foregroundStyle(.orange).lineLimit(2) }
            Picker("展开后自动收起",selection:$model.delay){
                Text("手动收起").tag(0)
                ForEach([5,10,20,30,60],id:\.self){ Text("\($0) 秒").tag($0) }
            }.frame(width:260)
            Divider()
            Text("已连接的显示器").font(.headline)
            ScrollView {
                ForEach(model.displays,id:\.self){ screen in
                    HStack{
                        Image(systemName:screen.layout.rightArea == nil ? "display":"laptopcomputer")
                        Text(screen.localizedName)
                        Spacer()
                        Text(screen.layout.rightArea == nil ? "普通屏" : "刘海屏")
                        Text("布局宽度 \(Int(screen.layout.available)) pt").foregroundStyle(.secondary)
                    }.padding(10).background(.background,in:RoundedRectangle(cornerRadius:9))
                }
            }
            Text("各屏幕共用同一组图标顺序。部分系统图标由 macOS 固定。").font(.callout).foregroundStyle(.secondary)
        }
    }
}
