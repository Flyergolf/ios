import SwiftUI

/// Fullscreen, swipeable image gallery used as a lightbox for listing images.
///
/// - Tap the X button (top-right) to dismiss.
/// - Swipe up on the image to dismiss.
/// - Swipe horizontally to page through images (when more than one).
/// - Pinch to zoom; double-tap to reset.
struct LightboxView: View {
    let images: [ListingImageData]
    @Binding var selectedIndex: Int
    let onDismiss: () -> Void

    @State private var dragOffset: CGSize = .zero

    private let dismissThreshold: CGFloat = 120

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()

            // Image pager
            TabView(selection: $selectedIndex) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, img in
                    ZoomableScrollView {
                        if let url = imageURL(for: img) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFit()
                                case .failure:
                                    placeholder
                                case .empty:
                                    ProgressView()
                                        .tint(.white)
                                @unknown default:
                                    placeholder
                                }
                            }
                        } else {
                            placeholder
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: images.count > 1 ? .always : .never))
            .indexViewStyle(.page(backgroundDisplayMode: .interactive))

            // Top overlay: counter + close
            VStack {
                HStack(alignment: .top) {
                    if images.count > 1 {
                        Text("\(selectedIndex + 1) / \(images.count)")
                            .font(.outfit(size: 14, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.4))
                            .clipShape(Capsule())
                    }
                    Spacer()
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.outfit(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .background(Color.black.opacity(0.4))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()
            }
        }
        .offset(y: dragOffset.height)
        .opacity(displayOpacity)
        .simultaneousGesture(
            DragGesture(minimumDistance: 20)
                .onChanged { value in
                    let dy = value.translation.height
                    let dx = value.translation.width
                    if dy < 0 && abs(dy) > abs(dx) {
                        dragOffset = CGSize(width: 0, height: dy)
                    }
                }
                .onEnded { value in
                    let dy = value.translation.height
                    let predictedDy = value.predictedEndTranslation.height
                    if dy < -dismissThreshold || predictedDy < -dismissThreshold * 2 {
                        onDismiss()
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            dragOffset = .zero
                        }
                    }
                }
        )
        .statusBarHidden(true)
    }

    private var backgroundColor: Color {
        Color.black.opacity(1.0 - min(abs(dragOffset.height) / 400, 0.4))
    }

    private var displayOpacity: Double {
        let progress = min(abs(dragOffset.height) / 400, 1.0)
        return 1.0 - (progress * 0.4)
    }

    private var placeholder: some View {
        Image(systemName: "photo")
            .font(.outfit(size: 64))
            .foregroundColor(.white.opacity(0.4))
    }

    private func imageURL(for img: ListingImageData) -> URL? {
        if img.data.hasPrefix("http") {
            return URL(string: img.data)
        } else if img.data.hasPrefix("data:") {
            return URL(string: img.data)
        } else {
            return URL(string: "data:\(img.contentType ?? "image/jpeg");base64,\(img.data)")
        }
    }
}

// MARK: - Zoomable scroll view

private struct ZoomableScrollView<Content: View>: UIViewRepresentable {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIScrollView {
        let scrollView = UIScrollView()
        scrollView.delegate = context.coordinator
        scrollView.minimumZoomScale = 1
        scrollView.maximumZoomScale = 4
        scrollView.bouncesZoom = true
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.backgroundColor = .clear
        // Start with scrolling off so TabView paging works at 1x zoom
        scrollView.isScrollEnabled = false

        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            host.view.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            host.view.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor),
        ])

        // Double-tap to reset zoom
        let doubleTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        scrollView.addGestureRecognizer(doubleTap)

        context.coordinator.scrollView = scrollView
        context.coordinator.hostedView = host.view
        return scrollView
    }

    func updateUIView(_ uiView: UIScrollView, context: Context) {}

    class Coordinator: NSObject, UIScrollViewDelegate {
        weak var scrollView: UIScrollView?
        weak var hostedView: UIView?

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { hostedView }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            // Enable scrolling only when zoomed in so TabView can page at 1x
            scrollView.isScrollEnabled = scrollView.zoomScale > 1
            centerContent(in: scrollView)
        }

        func scrollViewDidEndZooming(_ scrollView: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
            if scale <= 1 {
                withAnimation { scrollView.setZoomScale(1, animated: true) }
                scrollView.isScrollEnabled = false
            }
        }

        @objc func handleDoubleTap(_ recognizer: UITapGestureRecognizer) {
            guard let scrollView else { return }
            if scrollView.zoomScale > 1 {
                scrollView.setZoomScale(1, animated: true)
            } else {
                let point = recognizer.location(in: hostedView)
                let rect = CGRect(x: point.x - 50, y: point.y - 50, width: 100, height: 100)
                scrollView.zoom(to: rect, animated: true)
            }
        }

        private func centerContent(in scrollView: UIScrollView) {
            guard let view = hostedView else { return }
            let offsetX = max((scrollView.bounds.width - scrollView.contentSize.width) / 2, 0)
            let offsetY = max((scrollView.bounds.height - scrollView.contentSize.height) / 2, 0)
            view.center = CGPoint(
                x: scrollView.contentSize.width / 2 + offsetX,
                y: scrollView.contentSize.height / 2 + offsetY
            )
        }
    }
}
