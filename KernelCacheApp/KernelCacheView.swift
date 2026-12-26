import SwiftUI

struct KernelCacheView: View {
    @State private var machine = "…"
    @State private var build = "…"
    @State private var status = "Готов к загрузке"
    @State private var logLines: [String] = []
    @State private var isWorking = false
    @State private var savedPath: String?
    @State private var fileSize = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Group {
                    LabeledContent("Device", value: machine)
                    LabeledContent("Build", value: build)
                }
                .font(.body.monospaced())

                Text(status)
                    .font(.headline)
                    .foregroundStyle(statusColor)

                if let path = savedPath {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Сохранено:").font(.caption).foregroundStyle(.secondary)
                        Text(path)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                        if !fileSize.isEmpty {
                            Text(fileSize).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(8)
                    .background(Color.secondary.opacity(0.15))
                    .cornerRadius(8)
                }

                Button {
                    download()
                } label: {
                    HStack {
                        if isWorking { ProgressView().controlSize(.small) }
                        Text(isWorking ? "Качаю…" : "Скачать kernelcache")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isWorking)

                Button("Показать кэш") { refreshIdentity() }
                    .buttonStyle(.bordered)
                    .disabled(isWorking)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(logLines.enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(.system(.caption2, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .padding()
            .navigationTitle("KernelCache Grab")
            .onAppear(perform: refreshIdentity)
        }
    }

    private var statusColor: Color {
        if status.contains("OK") || status.contains("уже") { return .green }
        if status.contains("Ошибка") { return .red }
        if isWorking { return .orange }
        return .primary
    }

    private func log(_ s: String) {
        logLines.append(s)
        if logLines.count > 200 { logLines.removeFirst(logLines.count - 200) }
    }

    private func refreshIdentity() {
        machine = (kc_current_machine() as String?) ?? "unknown"
        build = (kc_current_build() as String?) ?? "unknown"
        log("machine=\(machine) build=\(build)")
        if let p = kc_cached_kernelcache_path() as String? {
            savedPath = p
            updateSize(p)
            status = "Кэш уже есть"
            log("cache: \(p)")
        } else {
            savedPath = nil
            fileSize = ""
        }
    }

    private func updateSize(_ path: String) {
        if let attrs = try? FileManager.default.attributesOfItem(atPath: path),
           let size = attrs[.size] as? NSNumber {
            fileSize = String(format: "%.1f MB", size.doubleValue / (1024.0 * 1024.0))
        } else {
            fileSize = ""
        }
    }

    private func download() {
        isWorking = true
        status = "Загрузка…"
        savedPath = nil
        fileSize = ""
        log("start…")
        DispatchQueue.global(qos: .userInitiated).async {
            let path = kc_auto_fetch_kernelcache()
            DispatchQueue.main.async {
                isWorking = false
                if let path = path as String? {
                    savedPath = path
                    updateSize(path)
                    status = "OK — kernelcache готов"
                    log("saved: \(path)")
                } else {
                    status = "Ошибка загрузки"
                    log("fail: слинкуй libgrabkernel2 + сеть")
                }
            }
        }
    }
}
