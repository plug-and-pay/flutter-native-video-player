import Flutter
import UIKit
import AVFoundation

// Variant fallback for HLS masters that AVFoundation refuses.
//
// An iPhone HDR recording that a transcoder (Bunny Stream, for one) turns into
// 8-bit H.264 can keep its HDR10 colour tags (PQ transfer, BT.2020
// primaries). Its master playlist declares no VIDEO-RANGE, so it says SDR,
// and AVFoundation refuses the whole master with CoreMediaErrorDomain -12927.
// Each variant on its own plays fine, because a media playlist makes no
// claim about the range. Declaring VIDEO-RANGE=PQ is no way out either:
// H.264 can't carry PQ, so that fails with -12646.
//
// So when a master fails with -12927, the load is retried once with one of
// its variants. The video then plays at a fixed quality instead of not at all.
extension VideoPlayerView {
    /// Load argument that marks the retry, so a variant that fails too is
    /// reported instead of retried again.
    static let variantFallbackKey = "isVariantFallback"

    /// Whether [error] is AVFoundation refusing a master playlist it can
    /// download (CoreMediaErrorDomain -12927), directly or as the underlying
    /// error of an AVFoundationErrorDomain error.
    static func isRefusedMasterPlaylist(_ error: Error?) -> Bool {
        guard let error = error as NSError? else { return false }

        let refusedCode = -12927
        if error.domain == "CoreMediaErrorDomain" && error.code == refusedCode {
            return true
        }

        guard let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError else { return false }
        return underlying.domain == "CoreMediaErrorDomain" && underlying.code == refusedCode
    }

    /// Whether the failure of [item] is retried with a variant: it is the
    /// current item of a load that may fall back, refused as a master. The
    /// item observer then holds back its error event, so Dart only hears
    /// about a failure when the retry fails too.
    func willFallBackToVariant(after item: AVPlayerItem) -> Bool {
        canFallBackToVariant && player?.currentItem === item && Self.isRefusedMasterPlaylist(item.error)
    }

    /// Downloads the master playlist at [masterUrl] and loads one of its
    /// variants with the arguments of the original load [call]. Reports the
    /// original failure when the master has no variant that can play on its
    /// own (see VideoPlayerQualityHandler.fallbackVariant).
    func loadVariantFallback(
        call: FlutterMethodCall,
        masterUrl: URL,
        headers: [String: String]?,
        result: @escaping FlutterResult
    ) {
        let refusedError = FlutterError(
            code: "LOAD_ERROR",
            message: "The operation couldn’t be completed. (CoreMediaErrorDomain error -12927.)",
            details: nil
        )

        var request = URLRequest(url: masterUrl)
        headers?.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }

        URLSession.shared.dataTask(with: request) { [weak self] data, _, _ in
            DispatchQueue.main.async {
                guard let self = self else { return }

                guard let data = data,
                      let playlist = String(data: data, encoding: .utf8),
                      let variantUrl = VideoPlayerQualityHandler.fallbackVariant(
                        in: playlist,
                        baseUrl: masterUrl,
                        maxSize: self.variantFallbackMaxSize
                      ),
                      var arguments = call.arguments as? [String: Any]
                else {
                    npLog("🎬 Master playlist refused and no variant to fall back to")
                    result(refusedError)
                    return
                }

                npLog("🎬 Master playlist refused (-12927), loading one of its variants instead")
                arguments["url"] = variantUrl.absoluteString
                arguments[Self.variantFallbackKey] = true
                self.handleLoad(
                    call: FlutterMethodCall(methodName: call.method, arguments: arguments),
                    result: result
                )
            }
        }.resume()
    }

    /// The largest video the fallback variant may be: the viewport cap when
    /// one is set, otherwise the screen in pixels.
    private var variantFallbackMaxSize: CGSize {
        if qualityForViewport, let cap = viewportCapSize {
            return cap
        }

        return UIScreen.main.nativeBounds.size
    }
}
