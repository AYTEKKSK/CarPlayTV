import SwiftUI
import Combine

/// iPhone'da açılan normal uygulama ekranı.
/// Karplay içindeki deneyimi taklit eder ve bağlantı durumunu gösterir.
struct ContentView: View {
    @EnvironmentObject private var store: ChannelStore
    @EnvironmentObject private var player: StreamPlayer

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Durum")) {
                    LabeledContent("Kaynak", value: store.sourceDescription)
                    LabeledContent("Kanal sayısı", value: "\(store.channels.count)")
                    if let updated = store.lastUpdated {
                        LabeledContent("Güncelleme", value: updated.formatted(date: .omitted, time: .shortened))
                    }
                }

                if let channel = player.currentChannel {
                    Section(header: Text("Şu an oynatılıyor")) {
                        HStack {
                            Image(systemName: player.isPlaying ? "play.circle.fill" : "pause.circle")
                            VStack(alignment: .leading) {
                                Text(channel.name).font(.headline)
                                Text(channel.group).font(.caption).foregroundColor(.secondary)
                            }
                            Spacer()
                            Button {
                                player.togglePlayPause()
                            } label: {
                                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                if let error = player.errorMessage {
                    Section(header: Text("Hata")) {
                        Text(error).foregroundColor(.red).font(.footnote)
                    }
                }

                Section(header: Text("Kanal grupları")) {
                    ForEach(ChannelGroup.grouped(store.channels), id: \.name) { group in
                        DisclosureGroup {
                            ForEach(group.channels) { channel in
                                Button {
                                    player.play(channel)
                                } label: {
                                    HStack {
                                        Text(channel.name)
                                        Spacer()
                                        if player.currentChannel?.id == channel.id {
                                            Image(systemName: "play.circle.fill").foregroundColor(.accentColor)
                                        }
                                    }
                                }
                            }
                        } label: {
                            HStack {
                                Text(group.name)
                                Spacer()
                                Text("\(group.channels.count)")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Canlı TV")
            .task {
                await store.load()
            }
            .refreshable {
                await store.load()
            }
        }
    }
}
