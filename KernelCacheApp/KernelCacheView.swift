import SwiftUI

struct KernelCacheView: View {
    @State private var machine = "…"
    @State private var product = "…"
    @State private var board = "…"
    @State private var build = "…"
    @State private var status = "Готов"
    @State private var logLines: [String] = []
    @State private var isWorking = false
    @State private var savedPath: String?
    @State private var fileSize = ""
    @State private var verified = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Group {
                    LabeledContent("machine", value: machine)
                    LabeledContent("product", value: product)
                    LabeledContent("board", value: board)
                    LabeledContent("build", value: build)
                }
                .font(.body.monospaced())

                Text(status)
                    .font(.headline)
                    .foregroundStyle(statusColor)

                if let path = savedPath {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verified ? "Проверено (build в файле)" : "Файл без проверки")
                            .font(.caption)
                            .foregroundStyle(verified ? .green : .orange)
                        Text(path)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                        if !fileSize.isEmpty {
                            Text(fileSize).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(8)
                    .background(Color.secondary.opacity(0.12))
                    .cornerRadius(8)
                }

                Button {
                    download(force: false)
                } label: {
                    HStack {
                        if isWorking { ProgressView().controlSize(.small) }
                        Text(isWorking ? "Качаю / проверяю…" : "Скачать точный kernelcache")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isWorking)

                Button("Сбросить кэш и скачать заново") {
                    download(force: true)
                }
                .buttonStyle(.bordered)
                .disabled(isWorking)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 3) {
                        ForEach(Array(logLines.enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(.system(.caption2, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .padding()
            .navigationTitle("KernelCache Grab")
            .onAppear { refresh() }
        }
    }

    private var statusColor: Color {
        if status.contains("OK") || status.contains("уже") { return .green }
        if status.contains("Ошибка") || status.contains("REJECT") { return .red }
        if isWorking { return .orange }
        return .primary
    }

    private func log(_ s: String) {
        logLines.append(s)
        if logLines.count > 400 { logLines.removeFirst(logLines.count - 400) }
    }

    private func refresh() {
        machine = (kc_current_machine() as String?) ?? "?"
        product = (kc_current_product() as String?) ?? "?"
        board = (kc_current_board() as String?) ?? "?"
        build = (kc_current_build() as String?) ?? "?"
        log("machine=\(machine) product=\(product) board=\(board) build=\(build)")
        if let p = kc_cached_kernelcache_path() as String? {
            savedPath = p
            verified = true
            updateSize(p)
            status = "Кэш уже есть (build проверен)"
            log("cache OK \(p)")
        } else {
            savedPath = nil
            verified = false
            fileSize = ""
            status = "Нужно скачать для \(build)"
        }
    }

    private func updateSize(_ path: String) {
        if let attrs = try? FileManager.default.attributesOfItem(atPath: path),
           let size = attrs[.size] as? NSNumber {
            fileSize = String(format: "%.1f MB", size.doubleValue / (1024 * 1024))
        } else {
            fileSize = ""
        }
    }

    private func download(force: Bool) {
        isWorking = true
        status = force ? "Сброс + загрузка \(build)…" : "Загрузка \(build)…"
        savedPath = nil
        verified = false
        fileSize = ""
        if force {
            kc_clear_cache()
            log("cache cleared")
        }
        log("start exact grab for \(build)")

        DispatchQueue.global(qos: .userInitiated).async {
            let path = kc_auto_fetch_kernelcache()
            DispatchQueue.main.async {
                isWorking = false
                if let path = path as String? {
                    savedPath = path
                    verified = true
                    updateSize(path)
                    status = "OK — \(build) в файле"
                    log("OK \(path)")
                } else {
                    status = "Ошибка: нет verified kernelcache для \(build)"
                    log("FAIL — API/CDN не отдали точный \(build)")
                }
                refresh()
            }
        }
    }
}
