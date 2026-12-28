import SwiftUI

public struct ReconConfigListView: View {
    
    @State private var viewModel: ReconConfigListViewModel
    
    let authorised: Bool
    
    public init(
        recon: Recon = .shared,
        authorised: Bool = true
    ) {
        _viewModel = State(initialValue: ReconConfigListViewModel(recon: recon))
        self.authorised = authorised
    }

    public var body: some View {
        VStack {
            List {
                HStack {
                    Spacer()
                    Text("\(authorised ? "Tap to edit values. Swipe to remove overrides.".uppercased() : "You do not have permissions to manually override values.".uppercased())")
                        .font(.system(size: 9))
                        .foregroundStyle(.gray)
                    Spacer()
                }
                .frame(height: 20)
                .listRowBackground(EmptyView())
                ForEach(viewModel.displayedKeys, id: \.rawKey) { key in
                    RemoteConfigListRow(key: key, provider: viewModel.provider, recon: viewModel.recon, refreshTrigger: viewModel.overridesVersion)
                        .disabled(authorised == false)
                        .swipeActions {
                            if authorised && viewModel.provider?.isOverridden(for: key, in: viewModel.recon) == true {
                                Button {
                                    viewModel.removeOverride(for: key)
                                } label: {
                                    Label("Remove\nOverride", systemImage: "xmark")
                                }
                                .tint(.red)
                            } else {
                                EmptyView()
                            }
                        }
                }
                HStack {
                    Spacer()
                    Text("Recon - Remote Config List")
                        .font(.system(size: 9))
                        .foregroundStyle(.gray.opacity(0.5))
                    Spacer()
                }
                .frame(height: 20)
                .listRowBackground(EmptyView())
            }
            .refreshable {
                await viewModel.refreshProvider()
            }
            .listSectionSpacing(10)
            .listSectionSpacing(.compact)
            .listSectionIndexVisibilityIfAvailable(.visible)
            .tint(.gray)
            .contentMargins(.top, 0, for: .scrollContent)
            .safeAreaInset(edge: .top) {
                Color.clear.frame(height: 50)
                    .background(.ultraThinMaterial)
                    .padding(.top, -10)
                Picker("Provider", selection: $viewModel.selectedProvider) {
                    ForEach(viewModel.providerTitles, id: \.self) { title in
                        Text(title).tag(title)
                    }
                }
                .background(.ultraThinMaterial)
                .clipped()
                .pickerStyle(.segmented)
                .padding([.horizontal])
            }
        }
        .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer(displayMode: .always))
        .textInputAutocapitalization(.never)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .onAppear {
            viewModel.refreshOrder()
        }
        .onChange(of: viewModel.searchText) { _, _ in
            viewModel.refreshOrder()
        }
        .onChange(of: viewModel.selectedProvider) { _, _ in
            viewModel.refreshOrder()
        }
    }
}

// MARK: - RemoteConfigListRow

struct RemoteConfigListRow: View {
    
    let key: any ReconConfigKey
    let provider: (any ReconRemoteConfigProvider)?
    let recon: Recon
    /// Bumped by the parent when it changes an override, so the row re-reads the store.
    let refreshTrigger: Int
    @State private var value: String = "?"
    @State private var source: ReconConfigSource = .local
    @State private var text: String = ""
    @FocusState private var isFocused: Bool
    @State private var cancelOverride: Bool = false
    @State private var doOverride: Bool = true
    
    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 5) {
                    Text(".\(key.caseName)")
                        .font(.system(size: 15))
                        .bold()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .truncationMode(.tail)
                    Spacer()
                    if doOverride {
                        Button {
                            provider?.setOverride(for: key, value: .init(text), in: recon)
                            isFocused = false
                            refresh()
                        } label: {
                            Text("OVERRIDE ?")
                                .font(.caption2)
                                .bold()
                                .foregroundStyle(.white)
                                .padding(.vertical, 4)
                                .padding(.horizontal, 6)
                                .background {
                                    Capsule()
                                        .fill(.orange)
                                }
                        }
                    } else {
                        sourceTag(source: source)
                    }
                }
                Divider()
                HStack {
                    TextField("", text: $text, axis: .vertical)
                        .lineLimit(1...5)
                        .monospaced()
                        .foregroundStyle(source == .override ? .red : .gray)
                        .focused($isFocused)
                        .submitLabel(.done)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.asciiCapable)
                        .onChange(of: text) { _, newValue in
                            if newValue.contains("\n") {
                                text = newValue.replacingOccurrences(of: "\n", with: "")
                                isFocused = false
                            }
                        }
                }
            }
        }
        .sectionIndexLabelIfAvailable("\(key.rawKey.first?.uppercased(), default: "")")
        .onChange(of: text, { oldValue, newValue in
            guard newValue != value else { doOverride = false; return }
            doOverride = true
        })
        .onChange(of: refreshTrigger) { _, _ in
            refresh()
        }
        .onAppear {
            refresh()
        }
    }
    
    func refresh() {
        self.value = provider?.anyValue(for: key, in: recon)?.stringValue ?? "?"
        self.source = provider?.anySource(for: key, in: recon) ?? .local
        self.text = value
        self.cancelOverride = source == .override
        self.doOverride = false
    }
    
    @ViewBuilder
    func sourceTag(source: ReconConfigSource) -> some View {
        Text(source == .remote ? "REMOTE" : (source == .override ? "OVERRIDDE" : "LOCAL"))
            .font(.caption2)
            .bold()
            .foregroundStyle(source == .remote ? Color.green : (source == .override ? Color.white : Color.blue))
            .padding(.vertical, 4)
            .padding(.horizontal, 6)
            .background {
                Capsule().fill(source == .remote ? Color.green : (source == .override ? Color.red : Color.blue))
                    .opacity(source == .override ? 1.0 : 0.1)
            }
    }
}

// MARK: - Previews

fileprivate struct PreviewConfigProvider: ReconRemoteConfigProvider {
    
    enum Key: String, CaseIterable, ReconConfigKey {
        case remote_key
        case local_key
        case override_key
        
        var defaultValue: ReconConfigValue { "Hello, world!" }
        var expectedType: ReconConfigValueType { .string }
    }
    
    let title = "Preview"
    
    func refresh() async {}
    
    func providerValue(for key: Key) -> ReconConfigValue {
        key.defaultValue
    }
    
    func providerSource(for key: Key) -> ReconConfigSource {
        switch key {
        case .local_key: return .local
        case .remote_key: return .remote
        case .override_key: return .override
        }
    }
}

#Preview {
    NavigationStack {
        ReconConfigListView()
    }
    .task {
        await Recon.shared.addRemoteConfigProvider(PreviewConfigProvider())
    }
}
