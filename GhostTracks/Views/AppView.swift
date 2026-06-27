import SwiftUI
import ComposableArchitecture

struct AppView: View {
    @Bindable var store: StoreOf<AppFeature>

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                DrawingCanvasView(store: store.scope(state: \.drawing, action: \.drawing))
                    .frame(maxWidth: .infinity, minHeight: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(alignment: .topTrailing) {
                        Button {
                            store.send(.drawing(.clearTapped))
                        } label: {
                            Image(systemName: "trash")
                                .padding(8)
                                .background(.thinMaterial, in: Circle())
                        }
                        .padding(8)
                    }

                controls

                if let error = store.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                Button {
                    store.send(.generateTapped)
                } label: {
                    ZStack {
                        // Cross-fade label and spinner in place so the button
                        // never resizes when work starts.
                        Text("Generate Route")
                            .opacity(store.isWorking ? 0 : 1)
                        ProgressView()
                            .tint(.white)
                            .opacity(store.isWorking ? 1 : 0)
                    }
                    .animation(.power2Out(0.25), value: store.isWorking)
                }
                .buttonStyle(GenerateButtonStyle(isWorking: store.isWorking))
                .disabled(!store.canGenerate)
                .sensoryFeedback(.impact(weight: .light), trigger: store.isWorking)
            }
            .padding()
            .animation(.power2Out(0.3), value: store.errorMessage)
            .navigationTitle("Ghost Tracks")
            .sheet(item: $store.scope(state: \.results, action: \.results)) { resultsStore in
                ResultsView(store: resultsStore)
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Mode", selection: $store.mode.sending(\.modeChanged)) {
                ForEach(GenerationMode.allCases, id: \.self) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Distance: \(Int(store.minKm))–\(Int(store.maxKm)) km")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack {
                    Slider(value: $store.minKm.sending(\.minKmChanged), in: 1...20, step: 1)
                    Slider(value: $store.maxKm.sending(\.maxKmChanged), in: 1...30, step: 1)
                }
            }
        }
    }
}

#Preview {
    AppView(
        store: Store(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0.apiClient = .mock
        }
    )
}
