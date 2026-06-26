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
                }

                Button {
                    store.send(.generateTapped)
                } label: {
                    Group {
                        if store.isWorking {
                            ProgressView().tint(.white)
                        } else {
                            Text("Generate Route").bold()
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!store.canGenerate)
            }
            .padding()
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
