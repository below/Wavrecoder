import SwiftUI
import AVFoundation
import AppKit

struct ContentView: View {
    @State private var recorder: AVAudioRecorder?
    @State private var isRecording = false
    @State private var statusText = "Ready to record"
    @State private var lastSavedFileName: String?
    @State private var lastSavedFileURL: URL?
    @State private var pendingRecordingURL: URL?

    var body: some View {
        VStack(spacing: 20) {
            Text("Wavrecoder")
                .font(.title)
                .fontWeight(.semibold)

            Text(statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button(action: toggleRecording) {
                Text(isRecording ? "Stop Recording" : "Start Recording")
            }
            .buttonStyle(.borderedProminent)

            if let lastSavedFileName, let lastSavedFileURL {
                Text("Saved: \(lastSavedFileName)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .contextMenu {
                        Button("Show in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([lastSavedFileURL])
                        }
                    }
            }
        }
        .padding()
    }

    private func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            requestMicrophoneAccessAndStart()
        }
    }

    private func requestMicrophoneAccessAndStart() {
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async {
                if granted {
                    self.beginRecording()
                } else {
                    self.statusText = "Microphone access denied"
                }
            }
        }
    }

    private func beginRecording() {
        let fileURL = makeTempRecordingURL()
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false
        ]

        do {
            recorder = try AVAudioRecorder(url: fileURL, settings: settings)
            recorder?.prepareToRecord()
            recorder?.record()
            pendingRecordingURL = fileURL
            isRecording = true
            statusText = "Recording..."
            lastSavedFileName = nil
            lastSavedFileURL = nil
        } catch {
            statusText = "Recording failed: \(error.localizedDescription)"
        }
    }

    private func stopRecording() {
        recorder?.stop()
        isRecording = false
        if let tempURL = pendingRecordingURL ?? recorder?.url {
            showSavePanel(for: tempURL)
        } else {
            statusText = "Recording stopped"
        }
        recorder = nil
        pendingRecordingURL = nil
    }

    private func makeTempRecordingURL() -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let fileName = "Recording_\(formatter.string(from: Date())).wav"
        return documents.appendingPathComponent("Temp_\(fileName)")
    }

    private func showSavePanel(for tempURL: URL) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let defaultName = "Recording_\(formatter.string(from: Date())).wav"

        let panel = NSSavePanel()
        panel.title = "Save Recording"
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = [.wav]
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let destinationURL = panel.url {
            do {
                if FileManager.default.fileExists(atPath: destinationURL.path) {
                    try FileManager.default.removeItem(at: destinationURL)
                }
                try FileManager.default.moveItem(at: tempURL, to: destinationURL)
                lastSavedFileName = destinationURL.lastPathComponent
                lastSavedFileURL = destinationURL
                statusText = "Recording saved"
            } catch {
                statusText = "Save failed: \(error.localizedDescription)"
            }
        } else {
            do {
                if FileManager.default.fileExists(atPath: tempURL.path) {
                    try FileManager.default.removeItem(at: tempURL)
                }
            } catch {
                statusText = "Cleanup failed: \(error.localizedDescription)"
                return
            }
            statusText = "Save cancelled"
        }
    }
}

#Preview {
    ContentView()
}
