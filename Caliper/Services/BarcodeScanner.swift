import SwiftUI
import VisionKit

// Live camera barcode scanner (VisionKit DataScannerViewController, iOS 16+).
struct BarcodeScannerScreen: View {
    let onFound: (String) -> Void
    let onCancel: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                DataScannerRepresentable(onFound: onFound)
                    .ignoresSafeArea()
            } else {
                Color.black.ignoresSafeArea()
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "barcode.viewfinder").font(.system(size: 50)).foregroundStyle(.white)
                    Text("Barcode scanning needs a device with a camera and iOS 16+.\nRun on a real iPhone (not the Simulator).")
                        .multilineTextAlignment(.center).foregroundStyle(.white).padding()
                    Spacer()
                }
            }
            HStack {
                Button("Cancel", action: onCancel).padding(12).background(.ultraThinMaterial).clipShape(Capsule())
                Spacer()
                Text("Point at a barcode").font(.footnote).foregroundStyle(.white).padding(10).background(.black.opacity(0.4)).clipShape(Capsule())
            }.padding()
        }
    }
}

private struct DataScannerRepresentable: UIViewControllerRepresentable {
    let onFound: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(
            recognizedDataTypes: [.barcode()],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true)
        vc.delegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ vc: DataScannerViewController, context: Context) {
        try? vc.startScanning()
    }
    func makeCoordinator() -> Coordinator { Coordinator(onFound: onFound) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onFound: (String) -> Void
        private var fired = false
        init(onFound: @escaping (String) -> Void) { self.onFound = onFound }
        func dataScanner(_ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            handle(addedItems)
        }
        func dataScanner(_ scanner: DataScannerViewController, didTapOn item: RecognizedItem) { handle([item]) }
        private func handle(_ items: [RecognizedItem]) {
            guard !fired else { return }
            for item in items {
                if case let .barcode(bc) = item, let payload = bc.payloadStringValue, !payload.isEmpty {
                    fired = true
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    onFound(payload); return
                }
            }
        }
    }
}
