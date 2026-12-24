## User request

> assertRender and assertSnapshot are explicitly different but it would be nice if the user didn't have to worry about that.. investigate a solution.. it should work all the time and not be a weird hack otherwise we'll keep this distinction

## Investigation

Keep both assertions. For new tests where the view hierarchy is unknown, start with `assertSnapshot`. Use `assertRender` when the test specifically targets SwiftUI's `ImageRenderer` output.

In a temporary package copy on macOS 27.3 and an iPhone 17 simulator running iOS 26.5, I recorded an HStack with a SwiftUI color and a native red square, then changed the square to blue. On both platforms, `assertSnapshot` reported the change and `assertRender` passed with identical placeholder pixels. Both paths captured the color change when the square was pure SwiftUI. [Apple documents the placeholder behavior](https://developer.apple.com/documentation/swiftui/imagerenderer). The public API gives no signal that a child was replaced.

Trying both strategies invoked `onAppear` twice. Always hosting would change existing reference sizes and switch from 0.99 perceptual precision to exact comparison.
