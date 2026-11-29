import SwiftUI
import UIKit
import PhotosUI
import UniformTypeIdentifiers

struct PhotoPicker: UIViewControllerRepresentable {
    var maxSide: CGFloat = 2048
    var onPreviewPick: ((UIImage) -> Void)? = nil
    var onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var cfg = PHPickerConfiguration()
        cfg.filter = .images
        cfg.selectionLimit = 1
        cfg.preferredAssetRepresentationMode = .current
        let vc = PHPickerViewController(configuration: cfg)
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) { }

    func makeCoordinator() -> Coordinator {
        Coordinator(maxSide: maxSide,
                    onPreviewPick: onPreviewPick,
                    onPick: onPick)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let maxSide: CGFloat
        let onPreviewPick: ((UIImage) -> Void)?
        let onPick: (UIImage) -> Void
        init(maxSide: CGFloat,
             onPreviewPick: ((UIImage) -> Void)?,
             onPick: @escaping (UIImage) -> Void) {
            self.maxSide = maxSide
            self.onPreviewPick = onPreviewPick
            self.onPick = onPick
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider else { return }
            let deliver: (UIImage?) -> Void = { image in
                guard let image else { return }
                DispatchQueue.main.async { self.onPick(image) }
            }
            let decodeSide = maxSide
            let previewSide = min(decodeSide, 1600)
            provider.loadDataRepresentation(
                forTypeIdentifier: UTType.image.identifier
            ) { data, _ in
                if let data {
                    DispatchQueue.global(qos: .userInitiated).async {
                        if let preview = RemoteImage.downsampled(
                            data,
                            maxSide: previewSide
                        ), let onPreviewPick = self.onPreviewPick {
                            DispatchQueue.main.async { onPreviewPick(preview) }
                        }
                        deliver(RemoteImage.downsampled(data, maxSide: decodeSide))
                    }
                    return
                }
                guard provider.canLoadObject(ofClass: UIImage.self) else {
                    deliver(nil)
                    return
                }
                provider.loadObject(ofClass: UIImage.self) { object, _ in
                    deliver(object as? UIImage)
                }
            }
        }
    }
}

struct NativeAvatarPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.mediaTypes = [UTType.image.identifier]
        picker.allowsEditing = true
        picker.imageExportPreset = .current
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController,
                                context: Context) { }

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject,
                             UIImagePickerControllerDelegate,
                             UINavigationControllerDelegate {
        private let onPick: (UIImage) -> Void

        init(onPick: @escaping (UIImage) -> Void) {
            self.onPick = onPick
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            let image = info[.editedImage] as? UIImage
                ?? info[.originalImage] as? UIImage
            picker.dismiss(animated: true)
            if let image {
                DispatchQueue.main.async { self.onPick(image) }
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}

enum AlbumPicker {
    private static var keep: AlbumDelegate?

    static func present(_ onPick: @escaping (UIImage) -> Void) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
                ?? scene.windows.first?.rootViewController else { return }
        var cfg = PHPickerConfiguration()
        cfg.filter = .images
        cfg.selectionLimit = 1
        cfg.preferredAssetRepresentationMode = .current
        let vc = PHPickerViewController(configuration: cfg)
        let d = AlbumDelegate(onPick: onPick)
        vc.delegate = d
        keep = d
        var top = root
        while let p = top.presentedViewController { top = p }
        top.present(vc, animated: true)
    }

    final class AlbumDelegate: NSObject, PHPickerViewControllerDelegate {
        private let onPick: (UIImage) -> Void
        init(onPick: @escaping (UIImage) -> Void) { self.onPick = onPick }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider else {
                AlbumPicker.keep = nil
                return
            }
            let finish: (UIImage?) -> Void = { img in
                DispatchQueue.main.async {
                    if let img = img { self.onPick(img) }
                    AlbumPicker.keep = nil
                }
            }

            provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
                if let d = data, let img = RemoteImage.downsampled(d, maxSide: 2048) { finish(img); return }
                if provider.canLoadObject(ofClass: UIImage.self) {
                    provider.loadObject(ofClass: UIImage.self) { object, _ in
                        finish((object as? UIImage) ?? data.flatMap { UIImage(data: $0) })
                    }
                } else {
                    finish(data.flatMap { UIImage(data: $0) })
                }
            }
        }
    }
}

struct PhotosPicker: UIViewControllerRepresentable {
    var limit: Int = 9
    var onPick: ([UIImage]) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var cfg = PHPickerConfiguration()
        cfg.filter = .images
        cfg.selectionLimit = limit
        cfg.preferredAssetRepresentationMode = .current
        let vc = PHPickerViewController(configuration: cfg)
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) { }

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPick: ([UIImage]) -> Void
        init(onPick: @escaping ([UIImage]) -> Void) { self.onPick = onPick }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard !results.isEmpty else { return }
            let group = DispatchGroup()
            var images = [UIImage?](repeating: nil, count: results.count)
            results.enumerated().forEach { idx, r in
                guard r.itemProvider.canLoadObject(ofClass: UIImage.self) else { return }
                group.enter()
                r.itemProvider.loadObject(ofClass: UIImage.self) { obj, _ in
                    images[idx] = obj as? UIImage
                    group.leave()
                }
            }
            group.notify(queue: .main) {
                let list = images.compactMap { $0 }
                if !list.isEmpty { self.onPick(list) }
            }
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void

    var onVideo: ((URL) -> Void)? = nil

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let vc = UIImagePickerController()
        vc.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        if onVideo != nil {
            vc.mediaTypes = ["public.image", "public.movie"]
            vc.videoQuality = .typeHigh
            vc.videoMaximumDuration = 60
        }
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) { }

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick, onVideo: onVideo) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPick: (UIImage) -> Void
        let onVideo: ((URL) -> Void)?
        init(onPick: @escaping (UIImage) -> Void, onVideo: ((URL) -> Void)?) {
            self.onPick = onPick
            self.onVideo = onVideo
        }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            picker.dismiss(animated: true)

            if let url = info[.mediaURL] as? URL, let cb = onVideo {
                cb(url)
                return
            }
            if let image = info[.originalImage] as? UIImage { onPick(image) }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}

struct CameraVideoPicker: UIViewControllerRepresentable {

    var onPick: (URL) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let vc = UIImagePickerController()
        let hasCamera = UIImagePickerController.isSourceTypeAvailable(.camera)
        vc.sourceType = hasCamera ? .camera : .photoLibrary

        vc.mediaTypes = ["public.movie"]
        vc.videoQuality = .typeHigh
        vc.videoMaximumDuration = 60

        if hasCamera { vc.cameraCaptureMode = .video }
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) { }

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPick: (URL) -> Void
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            picker.dismiss(animated: true)

            if let url = (info[.mediaURL] as? URL) {
                onPick(url)
            } else if let url = (info[.referenceURL] as? URL) {
                onPick(url)
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
