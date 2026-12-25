import SwiftUI

struct FontComparison: View {
    private func sample(_ name: String, chinese: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(name).font(.menuText(11)).foregroundStyle(.secondary)
            Text("管理账号    添加账号    重新登录")
                .font(.menuText(13, chinese: chinese))
            Text("切换将重启 Codex，请先结束任务")
                .font(.menuText(11, chinese: chinese))
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 9))
    }

    var body: some View {
        VStack(spacing: 10) {
            sample("Menlo + PingFang SC Regular", chinese: "PingFangSC-Regular")
            sample("Menlo + PingFang SC Medium", chinese: "PingFangSC-Medium")
            sample("Menlo + Heiti SC Light", chinese: "STHeitiSC-Light")
        }.padding(14).frame(width: 340).background(.background)
    }
}
