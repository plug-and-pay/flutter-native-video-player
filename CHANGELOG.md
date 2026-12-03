# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.10.1] - 2026-12-03

### Fixed
- **iOS: HLS videos recorded in HDR on an iPhone no longer fail to load
  with `CoreMediaErrorDomain error -12927`.** Some transcoders (Bunny Stream,
  for one) turn such a recording into 8-bit H.264 but keep the HDR10 colour
  tags, while the master playlist declares no `VIDEO-RANGE`. AVFoundation
  then refuses the whole master, although each variant plays fine on its
  own. When a master fails with -12927, the player now retries once with
  one of its variants: the largest that fits the viewport cap or the
  screen. The video plays at that fixed quality instead of not at all. The
  first failure sends no `error` event; only a failed retry does. Masters
  with a separate audio rendition and DRM loads are not retried, since a
  lone variant would play without sound or licence.

## [1.10.0] - 2026-11-24

### Added
- **`NativeVideoPlayerAudioTrack.isOriginal` marks the original-language
  track of a dubbed stream**, so an app can label it "English (original)".
  It is set when the stream marks at least one other audio track as dubbed
  (HLS `CHARACTERISTICS="public.translation.dubbed"`, as Vimeo's AI dubs do)
  and this track isn't; a track marked `public.original-content` wins, then
  the stream's DEFAULT one. A stream without dub markings has no original.
  Android reads the characteristics from the master playlist, because Media3
  does not map the dub marking to a role flag.

## [1.9.4] - 2026-11-24

### Fixed
- **iOS: the quality list is there when the video is ready to play.** 1.9.3
  sent it about a second after ready (the package downloaded the master
  playlist again and waited so that request would not compete with startup),
  so a settings sheet opened right after playback started had no qualities
  yet. On iOS 15+ the list now comes from AVFoundation's own parse of the
  master playlist (`AVURLAsset.variants`), which the player needs before it
  can be ready anyway: no extra request, and no measurable change in time to
  first frame. iOS 12–14 keep the playlist download. On this path a quality's
  `url` is empty, as AVFoundation does not expose variant URLs;
  `setQuality` caps by resolution and bitrate and never used it.
- **Audio and subtitle tracks are named by their language on Android too, the
  same as on iOS.** Android showed the HLS `NAME` attribute, which packagers
  fill with ids (`stream_5`) or their own wording ("Nederlands (AI
  generated)"), where iOS showed "German", or "Duits" on a Dutch phone. Both
  platforms now name a track by its language in the device language, with
  its region when the tag has one ("Portuguese (Brazil)").
- **Two tracks of the same language stay distinguishable on both
  platforms.** iOS only sometimes told them apart ("stream_6 - English" on
  one stream, "English" three times on another). When tracks of the same kind
  share a language, the `NAME` is added: "English (Commentary)", or just
  "English 5.1" when the name already contains the language. A sidecar
  subtitle keeps the label the app passed.

## [1.9.3] - 2026-11-24

### Fixed
- **iOS: the HLS quality list now reaches Dart.** iOS reads the master
  playlist a second after the item is ready, so `getAvailableQualities` right
  after `load()` answered `[]` and `controller.qualities` / `qualitiesStream`
  stayed empty: apps never showed a quality picker. Native now sends the list
  with the `qualityChange` event it already sent once the playlist was read
  (Android too, for its playlist-download fallback), and the controller takes
  it in. An empty answer from `getAvailableQualities` no longer overwrites a
  list that already arrived.
- **Loading a different video drops the previous video's qualities** on both
  platforms, instead of showing them until the new list arrives. A re-load of
  the same URL keeps them.
- **Android: a manual quality pick no longer carries over to the next video.**
  The pick is set on the player itself, so a 360p pick stayed in force after
  `load()`; a new video now starts in Auto, as on iOS. The viewport cap is
  untouched.
- **iOS: variant URLs with a query string count.** The master playlist parser
  only took lines ending in `.m3u8`, so signed variant URLs
  (`video.m3u8?token=…`) and CRLF playlists gave no qualities. It now takes the
  line after each `#EXT-X-STREAM-INF`, and no longer reads `AVERAGE-BANDWIDTH`
  as the bitrate.

### Changed
- **One quality per resolution.** A master playlist that lists a resolution
  more than once (one variant per codec, audio group or CDN) shows it once in
  `controller.qualities`, as the variant with the highest bitrate.

## [1.9.2] - 2026-11-17

### Changed
- **The package passes pub.dev's static analysis on Flutter 3.50 again**
  (back to 160/160 pub points). Flutter 3.50 deprecates the SDK's
  `package:flutter/material.dart`, and the player still imports it on purpose
  so apps that haven't moved to `material_ui` keep their slider colours and
  ink in fullscreen; that one import is now marked as intended.
  `PositionCheckpoints` takes `onCheckpoint` through a private named
  initializing formal, and the Android Picture-in-Picture platform file is
  formatted. No behaviour or API change: callers still pass `onCheckpoint:`.

## [1.9.1] - 2026-11-16

### Fixed
- **Android: a `deferNativePlayer` tile went blank for a moment on first
  play.** While its texture was being created, the video surface took no
  space, so the whole player — your controls overlay and poster included —
  disappeared for a few frames and showed whatever was behind it. The surface
  now fills the player while it waits, as the unplayed tile already did.
  Without `deferNativePlayer` the same gap happened when the player was first
  built, usually before it was on screen.

## [1.9.0] - 2026-11-12

### Added
- **`deferNativePlayer` on `NativeVideoPlayerController`.** With
  `deferNativePlayer: true`, `NativeVideoPlayer` shows its Flutter layers
  (poster, subtitles, your controls overlay) over black and creates no native
  player, platform view or texture until the video is first used: `load`,
  `play`, `seekTo`, fullscreen, PiP, the AirPlay picker, or a speed, volume,
  quality or track change. `initialize()` completes right away. Meant for
  Android feeds where most videos are never played; on iOS the inline views
  are cheap enough that creating the player up front scrolled better in our
  tests. Off by default.
- **`NativeVideoPlayerPreloader` for reels-style feeds.** Call
  `setWindow(items, currentIndex)` when the page changes and the next two
  videos and the previous one are preloaded; a controller that later loads
  one of those URLs starts from the preloaded data automatically. On iOS the
  video's asset is loaded ahead (the HLS playlists, or a file's header) and
  `load()` starts from it when the URL and headers match. On Android the
  first segments go into the disk cache, so it needs `androidEnableDiskCache`. DRM sources
  are never preloaded, at most three items are held, and anything that
  leaves the window is released. The example app has a reels screen with a
  time-to-first-frame readout.

### Changed
- **Android: the media notification is now Media3's own.** The plugin's
  foreground service is a Media3 `MediaSessionService`, and Media3 builds the
  notification from the player's session: title, subtitle, artwork from
  `artworkUrl`, and rewind 10 s, play/pause and forward 10 s. 1.8.1 built the
  notification by hand and attached the session with a Media3 method that no
  longer exists, so it had no media player in quick settings or on the lock
  screen on Android 11–12. Media3 also handles the foreground-service rules
  (foreground while playing, a dismissible notification after a pause, and
  Android 12+ background-start limits), which the plugin did itself before.
  What stays the same: one notification for all players, owned by the player
  that started playing last; a mixing player never shows one; disposing the
  player removes it; a drawable named `ic_notification` (or the FCM default
  notification icon) is the small icon. If you style or test the
  notification, expect the media layout. After a crash, the service no longer
  restarts by itself with an empty notification.
- **Android: Media3 1.11.1** (was 1.5.0).
- **Android: built-in Kotlin.** The plugin no longer applies the Kotlin
  Gradle Plugin itself and relies on AGP's built-in Kotlin, following
  Flutter's migration guide for plugins. Nothing changes for apps on
  Flutter 3.44+. Upgrading from 1.8.x needs no `flutter clean`: the plugin
  drops the Kotlin Gradle Plugin's leftover build state once, which otherwise
  made the first build after the upgrade fail with unresolved references.
- **iOS: Swift Package Manager is the single source.** CocoaPods now builds
  the same files as the Swift package, and both ship the privacy manifest
  (`PrivacyInfo.xcprivacy`), which neither build included before.
- **The HLS quality list no longer downloads the playlist a second time.**
  Android reads the qualities from the playlist the player already loaded.
  iOS still has to fetch it, but now sends the headers the video was loaded
  with (streams behind a token or Referer showed no qualities before) and
  waits until the video is ready, so it no longer competes with startup.
- **AirPlay route detection and the AirPlay picker work before any player
  view exists** (for example with `deferNativePlayer`).

### Fixed
- **Opening a playing video's detail page paused it when
  `maxConcurrentPlayingPlayers` was set.** The feed tile and the detail page
  share one player through the same controller `id`, but the cap counted them
  as two players and paused the older one, which stopped the shared video.
  Controllers that share an `id` now count as one player.
- **Android: every controller stayed in memory forever.** Each controller
  registered an app-lifecycle observer that was never removed, so disposed
  controllers (with their streams and state) were kept alive and still got
  lifecycle calls.
- **iOS: pressing play could block the main thread.** Now Playing read the
  asset's duration synchronously on every play, and the audio session was
  configured and activated again on every play. Both now happen only when
  something changed.
- **Android: a 1-second timer per player that did nothing** was removed.

## [1.8.1] - 2026-11-09

### Fixed
- **Android: crash when scrolling quickly through a feed of players.** Starting
  a video and pausing or disposing it before Android had started the playback
  service crashed the app with `ForegroundServiceDidNotStartInTimeException`
  (shorts/reels-style feeds, usually after 5–10 fast swipes). The stop now waits
  until the service has started. Thanks to @dejancencelj (#81).
- **Android: one player could stop another player's background playback.** All
  players share one playback service and one media notification, so pausing,
  ending or disposing any player stopped the service or replaced the
  notification of the video that was still playing, which then lost its
  background network access. The service now belongs to the player that
  started it; other players can no longer stop it or change its notification.
- **Android: stale notification after a quick pause.** Pausing right after
  pressing play could leave a "playing" notification on screen for a paused
  video.
- **Android: playback resumed right after a pause could lose its foreground
  service.** Playing again while the service was still shutting down only
  refreshed the notification of a service that was going away; it now starts
  the service again.
- **Android: a disposed player could keep its notification.** Releasing the
  player that owned the notification now removes it (and stops the service if
  it was playing), and notification updates still queued for a disposed player
  are dropped.

## [1.8.0] - 2026-10-29

### Changed
- **Built on `material_ui`.** The player now imports Flutter's standalone
  [`material_ui`](https://pub.dev/packages/material_ui) package instead of
  `package:flutter/material.dart`, so it fits apps that moved with
  `dart fix --apply --code=migrate_design_widgets`. Nothing in the public API
  changes.
- **Apps still on `package:flutter/material.dart` keep working.** The progress
  bar takes its default colours from whichever Material theme the app has, and
  the Dart fullscreen page gives the app's own `InkWell`s an SDK `Material` as
  well, so overlay controls don't assert with "No Material widget found".
- Requires Flutter 3.44 / Dart 3.12 or newer, the minimum of `material_ui`.
  Older Flutter versions keep resolving to 1.7.x.

## [1.7.8] - 2026-10-29

### Added
- **`borderRadius` on `NativeVideoPlayer`** for rounded inline players. Use it
  instead of wrapping the player in a `ClipRRect`. On iOS the native view rounds
  its own corners and only the Flutter layers on top (poster, subtitles,
  controls overlay) are clipped; Android and texture views are clipped in
  Flutter as before.

### Fixed
- **A rounded iOS player could show on top of a drawer or dialog.** On Flutter
  3.47, a rounded Flutter clip around an iOS platform view clips the overlay
  that Flutter draws above it to that view's shape. With two rounded platform
  views on screen (two videos in a feed), whatever covers the first one (a
  drawer, a dialog, its scrim) was cut away, so the video and its controls
  showed through, and the rounded edge of a covered player bled through as a
  thin outline. Flutter reverted the change on master (3.48 and later); with
  `borderRadius` instead of a `ClipRRect` the player never has a rounded
  Flutter clip, on any Flutter version.

## [1.7.7] - 2026-10-27

### Fixed
- **Builds with Android Gradle Plugin 9's built-in Kotlin.** The plugin applied
  the Kotlin Gradle Plugin unconditionally, so an app on AGP 9 had to keep
  `android.builtInKotlin=false`. It now applies it only on AGP 8 or when the app
  sets `android.builtInKotlin=false`, and sets the Kotlin JVM target through
  `kotlin { compilerOptions { } }` instead of the deprecated `kotlinOptions`.

### Changed
- **No longer depends on the `floating` package.** Android picture-in-picture
  is now part of the plugin's own Android code, with the same behaviour:
  `enterPictureInPicture()` from Dart fullscreen on Android 8+, automatic PiP
  on leaving the app on Android 12+, and the same PiP status polling while
  fullscreen. The public API is unchanged and apps need no changes.

## [1.7.6] - 2026-10-26

### Fixed
- **Builds with Swift Package Manager.** The automatic Picture-in-Picture restore
  called an iOS 14 method without an availability check. The package declares
  iOS 12, so a Swift Package Manager build (which compiles each package for its
  own minimum) failed with "'handlePipRestoreRequest' is only available in iOS
  14.0 or newer". CocoaPods apps that raise every pod to iOS 14 or later never
  saw it. On iOS 12 and 13 the restore now reports that it did not restore.

## [1.7.5] - 2026-10-21

### Changed
- **The scrub preview frame has no border by default.** `thumbnailBorder` was
  a 2 px white border; it is now null. Pass
  `thumbnailBorder: Border.all(color: Colors.white, width: 2)` for the old
  YouTube look. `thumbnailBorderRadius` rounds the frame with or without a
  border (`BorderRadius.zero` for square corners).

### Fixed
- **Scrub preview frame corners and edges.** With a border, the image had
  square corners inside the round border, which left white wedges in each
  corner, and the border took 2 px off each side, so the frame was slightly
  squashed. The image is now clipped to the round corners at the frame's own
  aspect ratio, with the border drawn over its edge. Scaled-down sprite cells
  no longer show a thin line of the neighbouring frame along their edges.

## [1.7.4] - 2026-10-20

### Added
- **`mixWithOthers` on `NativeVideoPlayerController`**, for muted feed tiles
  and decorative background loops: playing them no longer stops Spotify or a
  podcast. Even a muted video took a non-mixable audio session on iOS and
  audio focus on Android. With `mixWithOthers: true` the iOS session gets
  `.mixWithOthers` (also when it is re-activated on background, foreground,
  interruptions and Now Playing updates) and Android never requests audio
  focus. While a player that doesn't mix plays, a mixing one leaves the
  session to it; one that ended or that an interruption paused no longer
  counts. A mixing player stays off the lock screen and out of the media
  notification, and doesn't take automatic Picture-in-Picture, so a real
  video next to it keeps them. Defaults to `false`, so existing players are
  unchanged.

### Changed
- **`loaded` now means "not started yet" on both platforms.** Once the first
  buffer filled, a never-played video reported a pause by itself (Android:
  loading finished in READY, iOS: playbackLikelyToKeepUp), so
  `activityState` went from `loaded` to `paused` without the viewer doing
  anything, at a moment that depended on the network. It now stays `loaded`
  until the first play or seek, or the next load. Apps that treated that
  early `paused` as "ready to play" should check `loaded` too.
- **`load()` with a different URL loads it, without `force`.** The guard
  against double loads skipped any `load()` while the state was `loaded`,
  whatever the URL, which now that `loaded` lasts until the first play
  would silently drop a new video. It only skips the same URL now; `force`
  still reloads that.

### Fixed
- **iOS: `paused` right before `completed` at the end of a video.** The
  player sent its rewind's pause (reported at once by AVPlayer) before
  `completed`, so `activityState` went `playing` → `paused` → `completed`.
  It sends `completed` first now, like Android, and the pause after it is
  kept out of the state.
- **iOS: loading into a player that had a video flashed `paused`.** Replacing
  the item reports a pause before the new video's `loaded`, so a reload went
  `loading` → `paused` → `loaded`. `loading` now stays until `loaded`.
- **Android: a seek on a paused video left the state at `loaded`.** ExoPlayer
  reports READY again when the seek lands, and that was sent as `loaded`, so
  `activityState` read as "not started yet" (iOS reports `paused`). Only the
  first READY of a source is `loaded` now; later ones (seek, rebuffer, track
  switch) report `paused` while not playing, like iOS.
- **Android: a paused seek flashed the buffering state.** ExoPlayer buffers
  for a moment before READY. The seek hold now also covers seeks on a paused
  or loaded video, for buffering and loading only: the pause that ends the
  seek still applies right away, and a wait longer than the hold still shows
  as buffering.
- **The seek hold could run out before the seek started.** Its 600 ms
  counted from the `seekTo` call, but a busy platform thread can run the
  native seek hundreds of ms later (seen in Huddle on an Android phone right
  after a load), so a seek right after loading still flashed buffering. The
  window now counts from when the native seek has run.
- **Android: ExoPlayer's own controls flashed when going fullscreen with
  custom controls.** A new `PlayerView` draws its controller until its first
  hide animation ends (~300 ms), even with native controls off, so the Dart
  fullscreen view showed them over black before the video appeared. Views
  without native controls now start with the controller hidden.
- **Going fullscreen flipped a paused video to `loaded` for a moment.** A
  new view on the shared player re-sends `loaded` and then its play state;
  on a playing or paused video that `loaded` now only updates the duration.
- **`completed` was replaced right after the end of a video.** Both native
  players rewind to the start and pause at the end, and reported that rewind
  (a pause, a buffering blip; Android: READY again) right after `completed`,
  so `activityState` ended `paused` (or `loaded` on Android). It now stays
  `completed` until playback starts again, the viewer seeks (which ends
  `paused`) or another video loads.

## [1.7.3] - 2026-10-20

### Fixed
- **A scrub preview stayed on screen after the drag.** Some Android touch
  screens report a hover (of an unknown pointer kind) at every touch-down and
  never an exit, so `NativeVideoPlayerProgressBar` kept a mouse-hover preview
  pinned where the drag began, shown again whenever the controls appeared.
  Hover previews now only follow a real mouse, and a touch clears any hover.
  The bar also drops its scrub and preview when it leaves the tree mid-drag.
- **The thumb jumped back after a seek on a video that wasn't loaded yet.**
  The bar keeps the thumb on the seek target until the player gets there,
  but it gave up after 1.5 s, and an unplayed video at 0:00 counted as
  already there; the thumb then showed the old or resume position until the
  seek landed. It now waits until the seek returned and the player reports a
  new position near the target while not loading or buffering (up to 10 s
  while it loads, 2 s after).
- **Android: a paused player could show buffering forever after a seek.**
  The time update sent with the seek says buffering, which arms a 400 ms
  delay; the `loaded` that followed didn't cancel it, and a paused player
  sends no further time updates, so the state flipped to buffering for good
  (a spinner that never stopped, e.g. when a shared player was handed to a
  detail page). Any non-buffering state now clears it.
- **A drag couldn't start on the thumb at the very start or end.** Half of
  that thumb lay outside the bar's touch area. The track is now inset by the
  thumb's radius (`NativeVideoPlayerProgressBarStyle.trackInset`), so the
  whole thumb is touchable and a drag runs from 0:00 to the end and back.

## [1.7.2] - 2026-10-20

### Added
- **Chapters, like YouTube.** `NativeVideoPlayerChapter` (start + title,
  optional thumbnail), set with `controller.setChapters(...)` or
  `load(chapters: ...)`. `NativeVideoPlayerChapters.parseText` reads the
  "0:00 Intro" list from a video description, `parseVtt` / `fromVttUrl` a
  WebVTT chapters track. The controller reports `currentChapter` and
  `currentChapterStream`, and `seekToNextChapter()` / `seekToPreviousChapter()`
  skip between them. Chapters are ignored for live streams; loading another
  URL clears them.
- **`NativeVideoPlayerProgressBar`**, a seek bar for custom overlays: buffered
  range, chapter segments with small gaps, the touched segment grows, drags
  snap to a chapter start within `snapDistance` (8 px) with a haptic tick,
  and an animated scrub preview with the storyboard frame, chapter title and
  time. Everything is styleable (`NativeVideoPlayerProgressBarStyle`,
  `NativeVideoPlayerScrubPreviewStyle`, or a `previewBuilder`), `showPreview`
  turns the bubble off, and `position` / `duration` / `onSeek` overrides let
  it run without a controller (casting, audio). Storyboard images take
  `storyboardHeaders` or a custom image provider, are precached around the
  playing position (`storyboardPrecacheLimit`), and a failed load just leaves
  the frame out. `NativeVideoPlayerScrubPreview` is the bubble on its own;
  `NativeVideoPlayerChapters.segments` / `snapTarget` the math for a bar of
  your own.
- Chapter events: `PlayerControlState.chapterChanged` (with `index`, `title`,
  `startMs`) and `chaptersChanged` reach control listeners, next to
  `currentChapterStream` / `chaptersStream` and `currentChapterIndex`. They
  don't restart the overlay's hide timer. The progress bar adds
  `onScrubChapterChanged`, `onSnap` and `onPreviewChanged` (which also fires
  with `showPreview: false`, to draw the preview elsewhere).
- `controller.holdOverlay()` keeps the custom overlay visible until the
  returned callback runs, without touching `lockOverlay()`.
  `NativeVideoPlayerProgressBar` holds it while the viewer scrubs, so the
  controls never hide mid-drag.
- Scrub previews fit the player: the bubble is bounded by the room above
  the bar (up to the top of the `NativeVideoPlayer`) and the bar's width,
  scaled down when it doesn't fit, and left out when there is no room;
  `previewMaxHeight` caps it. Frames keep their real aspect ratio
  (`thumbnailMaxHeight` bounds portrait ones), failed images are retried on
  a later scrub, and the bar's default `height` fits the bar (24 px).
- Bunny storyboards without an `aspectRatio` measure the frame height from
  each loaded sheet (`StoryboardThumbnail.regionIn`, `gridCell`; sheets are
  padded to the full 6 × 6 grid), so portrait videos show the right frame.
- The progress bar keeps the storyboard sheets around the position loaded
  (at most `storyboardPrecacheLimit`), so a busy image cache can't drop them
  before the first scrub; while a sheet loads the bubble shows the time only.
- `StoryboardThumbnails.bunnyFromPlaylistUrl(playlistUrl, duration:)`, which
  keeps a signed URL's token, and `headers:` on `StoryboardThumbnails.fromUrl`.

## [1.7.1] - 2026-10-20

### Fixed
- **Fullscreen lands in the wrong player when one controller shows on two
  screens.** With a feed tile and the page it opens sharing a controller,
  Dart fullscreen opened from (and flew back into) the first view that was
  attached, the tile under the page on top. It now uses the view on the top
  route, then the most recently attached one.
- **Fullscreen of a video that isn't loaded yet went through a black
  screen.** An app that loads a video only on its first play (showing its own
  thumbnail until then) had no frame to fly, so fullscreen faded through
  black on the way in and out. The flight now carries what the player shows
  in Flutter (its poster and controls) when there is no video frame.
- **The seek bar jumped back after a seek.** Position updates sent just
  before a seek arrived after it, so the position snapped back to the old
  time before the new one. `seekTo` now shows the target right away and
  drops those leftovers until the native seek is done.
- **The play button flashed while seeking a playing video.** The native
  player reports a moment of pause, loading or buffering during a seek (iOS
  also sent `loading` every time the buffer refilled). Those blips are now
  held back for up to 600 ms while a playing video seeks; a stall that lasts
  longer still shows as buffering.
- **Leaving PiP with its own button took about three seconds on iOS.** An
  app without `onPictureInPictureRestore` never answered the restore request,
  so AVKit waited for the plugin's backstop. The controller now always
  answers right away.
- **The inline player could stay empty after fullscreen.** When the way
  back from Dart fullscreen was cut short (PiP starting as fullscreen
  closes), the inline slot stayed empty while the video played on. It now
  comes back once fullscreen is gone.
- **A video that isn't loaded yet flew as a squeezed box and dragged as a
  black page.** It now flies as the player's box, keeps its overlay (where
  an app's thumbnail often lives) while a swipe drags fullscreen down, and
  flies back what fullscreen shows.

### Added
- `NativeVideoPlayerPoster.bunny(headers:)` for pull zones that need request
  headers.

### Changed
- The pub.dev screenshots are square tiles with a caption, so they fill the
  package page's preview.


## [1.7.0] - 2026-10-19

### Added
- **Posters and preview animations.** `NativeVideoPlayer(poster:)` shows a
  custom thumbnail over the video until it plays, so a loading player is
  never a black box. After `animationDelay` (default 3 s) of looking at the
  unplayed video, an animated preview (GIF / animated WebP, e.g. highlights)
  fades in over it; `animationDuration` and `repeatAnimation` cycle it back
  to the still. A duration badge ("9:56", "LIVE") shows by default, from
  `duration:` until the player reports its own. Fit, alignment, fade,
  background, when it hides (`onPlay` / `onLoaded`), showing it again at the
  end (`showOnCompleted`), the badge (`badgeBuilder`) and anything on top
  (`overlayBuilder`, with the loading state) are all configurable.
- **Bunny Stream helpers.** `NativeVideoPlayerPoster.bunny(videoBaseUrl)`
  uses the video's `thumbnail.jpg` and `preview.webp` (or `.gif`), and
  `StoryboardThumbnails.bunny(videoBaseUrl:, duration:)` its `seek/_N.jpg`
  scrub sprites (6×6 grids of 300 px frames, 2 s apart).
- **Live streams.** `isLive` / `isLiveStream` tell a live HLS stream from
  VOD, `seekToLiveEdge()` jumps back to live, and `liveEdgeOffset` says how
  far behind live playback is. For a live stream `duration` is the DVR
  window and `currentPosition` and `seekTo` work within it, so a regular
  scrubber works as a DVR scrubber.
- **iOS: `onPictureInPictureRestore`, to open the video's screen from the
  PiP window.** Called when the user taps the window's "back to app" button
  (not for `exitPictureInPicture()`, `dispose()` or the window's X). The
  window waits for the handler (at most 1.5 s) and then until a player of
  the controller is fully visible (at most 1 s more), and flies into it; the
  player a newly opened screen builds takes over the window. Also
  `isPlayerFullyVisible`, to skip navigating when the player already shows.
  A player under a pushed page or dialog, or whose route is still
  animating, no longer counts as fully visible, so the window also closes in
  place instead of flying over that page. Automatic PiP restores through the
  same path now.
- **Dart fullscreen grows out of the inline player.** With a custom
  overlay, opening fullscreen no longer fades in: the video flies from the
  inline player to fullscreen (and back on close, also from where a swipe
  dismissed it) while the backdrop darkens, and keeps playing during the
  flight. iOS flies a
  short-lived engine texture of the shared player; Android flies the
  player's own texture, so it needs `androidTextureMode` (the Dart
  fullscreen host is then a texture too) and keeps the fade with platform
  views. The way back follows the inline player as the page relayouts
  (system bars return when it starts), and the inline slot stays empty
  until the video lands. Falls back to the fade when no frame can be
  captured or the screen rotates on the way in (`lockToLandscape` from
  portrait). `NativeVideoPlayerController(fullscreenFlightBorderRadius:)`
  sets the inline corners the flight rounds from and back to (default
  square).
- **Swipe down to close fullscreen, Instagram style.** Once a downward drag
  starts, the video follows the finger (sideways too), shrinks, rounds its
  corners the further it is pulled down, and the background fades; the
  controls fade away. Letting go past 15% of the height, or flicking down,
  closes fullscreen: with a flight (above) the video flies back into the
  inline player from where it was let go, and the page underneath shows
  through while dragging, its inline slot left empty. Otherwise it springs
  back. The Dart fullscreen video is now sized to the
  video's own aspect-fit rect, so only the video moves, not a screen-sized
  black box.
- `NativeVideoPlayerController.capturePosterFrame()` / `posterFrame` (iOS):
  a JPEG of the frame the player shows, from the item's video output.
- **Android: `onPictureInPictureRestore` on expand.** Expanding the PiP
  window back into the app now calls the same handler, so one handler serves
  both platforms. Android's window is the whole activity, so the app comes
  back as it was (normally on the player's fullscreen) and nothing waits for
  the handler; it runs once the app is back, up to 3 s later on devices that
  report it only on the next touch. Closing the window with its X still
  pauses and does not call it.

### Fixed
- **Android: remote videos fail in release builds of apps without the
  INTERNET permission.** Flutter adds it to debug builds only, so a release
  build got "Source error" (`getaddrinfo EPERM`) for every stream. The
  plugin's manifest now declares it.
- **iOS: seeking in a live stream jumped to the start of its DVR window.**
  Live positions are reported relative to the window, but `seekTo` took them
  as absolute stream times. The buffered position was absolute too.
- **Android: a live stream without a seekable window reported position 0.**
  The position was offset by the window's wall-clock start time.
- **iOS: a tile scrolled back while its PiP window is open plays the video
  next to the window.** Scrolling a feed tile far enough disposes its platform
  view; since 1.6.5 the native view is kept while its window is open, and
  scrolling back creates a new view for the same controller. That view got a
  surface of its own, so the tile played the video inline next to the PiP
  window, and closing the window sent it back to the old, off-screen surface.
  The new view now takes over the window and the surface it plays from: the
  tile shows the PiP placeholder, and closing the window returns it to the
  tile where it is now.
- **iOS: closing PiP over a tile that is not fully visible.** AVKit flies the
  window to the player's whole frame and draws it above the app, so for a
  tile half under the app bar the video covered the app bar until the
  animation ended, and for a tile scrolled off screen it flew off screen. The
  window now only flies back into a player the widget reports as fully
  visible (no scroll view or clip cuts it). Otherwise it closes in place and
  the video plays on in the tile.
- **iOS: the video draws over the next page during a route transition.**
  A page pushed over a playing (or paused) video could slide in underneath
  it: the native player view stayed on top of the incoming page until the
  transition ended. Seen on devices (iOS 27), not in the simulator. While
  another page route covers the player (animating over it or sitting on
  top, including a page pushed on an outer navigator above a tab shell),
  the platform view now leaves the scene and a still frame of the video is
  painted in its place; the live view returns once the page is gone.
  Dialogs and bottom sheets don't cover it. Texture tiles are unaffected.
- **Android: a page's video pops in and out at full size during route
  transitions.** A hybrid-composition view ignores its route's fade and
  zoom, so it showed before its page had faded in and stayed until its page
  was gone. The native view is now created once its page has finished
  coming in and released as soon as a pop starts; black moves with the page
  meanwhile. Hybrid composition still flickers for a frame when views come
  and go; `androidTextureMode` (recommended for feeds) has none of this.

## [1.6.7] - 2026-10-15

### Fixed
- **iOS: the AirPlay picker opens after another video's screen closed.**
  `AirPlayStateManager` sends AirPlay actions (picker, disconnect) through
  the first registered controller, and they are routed to that controller's
  view. A controller kept alive after its last view closed (PiP, AirPlay, or
  an app holding it) stayed registered, so the picker went to a view that no
  longer existed and nothing happened. Such a controller now unregisters, and
  registers again when a view attaches.

## [1.6.6] - 2026-10-15

### Fixed
- **iOS: `getPictureInPictureStatus()` asks the native side.** It returned
  the last `pipStart`/`pipStop` event, so a `pipStop` that never reached Dart
  left `isPipEnabled` on forever, for example after the window outlived its
  screen. It now asks the controller's native views, including a view kept
  alive for its open window, and replays the missed `pipStop`. It only clears
  the flag: `pipStop` is sent before the window finishes closing.

## [1.6.5] - 2026-10-15

### Fixed
- **iOS: PiP keeps playing after its screen closes.** Disposing the platform
  view released the native view that owns the PiP controller (and is its
  delegate), and its `deinit` stopped PiP: the window disappeared while the
  player played on without a view. A view whose PiP window is open is now kept
  until the window closes. Closing it (X, or "back to app" without a screen to
  return to) pauses the player; when the screen was opened again, playback
  goes on there. Disposing the controller also closes the window.
- **iOS: `enterPictureInPicture()` right after `exitFullScreen()` opens PiP.**
  With a custom overlay, fullscreen is a Flutter route with its own platform
  view. `exitFullScreen()` only starts that route's pop, and until its fade-out
  ends the fullscreen view stays the primary view. The PiP request went to that
  view and ended when the view was disposed, so the first tap only closed
  fullscreen and a second tap was needed. The request now waits (at most a
  second) for the fullscreen view to go and starts PiP on the inline view.

## [1.6.4] - 2026-10-14

### Fixed
- **The same video on two screens keeps playing when one of them closes.**
  Controllers with the same `id` share one native player. Disposing one of
  them paused and released that player, so the other screen's video stopped
  or went black. The player is now left to the remaining controller, and the
  last controller with the ID releases it.
- **`pause()` reaches the player when its view is gone.** The native player
  keeps playing without a view: the engine disposes a platform view before
  the widget's `dispose()` runs, and an app may keep a controller after its
  view is unmounted. The pause failed with `NO_VIEW` and the audio played on.
  It now pauses the controller's player by its ID, and the controller
  reports `paused`.
- **Android: a playing video that scrolled out of view no longer draws over
  the app.** Flutter hides a hybrid-composition platform view that left the
  viewport, but the video's `SurfaceView` does not follow its parents'
  visibility, so it kept showing the video at its last position, for
  example over a bottom navigation bar. The surface is now hidden with its
  view, and shown again (playing or on the paused frame) when the view
  returns.
- **Android: expanding the Picture-in-Picture window back into the app no
  longer pauses the video.** The app stays `inactive` until its window
  regains focus, which on some devices only happens on the next touch; the
  plugin waited for `resumed` and paused when it did not arrive. It now only
  pauses when the PiP window was really closed (the app went to the
  background).
- **iOS: `enterPictureInPicture()` reports whether PiP really started.** It
  answered `true` as soon as it asked AVKit, so a start that AVKit refused
  read as success. It now waits for AVKit's answer and fails with
  `PIP_FAILED` and AVKit's reason. A failed start no longer leaves the
  player's own PiP and automatic PiP switched off.
- **iOS: control listeners get each PiP change once.** `pipStarted` and
  `pipStopped` arrived twice (on the view's channel and the controller's),
  and a view that attached sent a `pipStopped` although nothing changed.

## [1.6.3] - 2026-10-14

### Added
- **FairPlay provider formats** (#55): optional Base64 certificate/CKC
  decoding and a form-encoded SPC request, for providers such as
  DoveRunner. Binary stays the default.

### Fixed
- **iOS: no more crash in `VideoPlayerView.sendEvent`**
  (`objc_release ← swift_release ← _Block_release`). A queued event block
  retained the view, and a block created while the view was deallocating
  crashed when it was released. Events now hold a small sink instead of the
  view, player and notification callbacks run on the main thread, and a
  removed player no longer keeps calling into freed views (their KVO and
  time observers are removed first).
- **No more `MissingPluginException` or "No active stream to cancel" from
  the event channels.** A listen or cancel on a per-view channel whose
  native handler is already gone (the view was disposed first) is now
  handled quietly instead of being reported to `FlutterError.onError`, and
  no subscription is made for a view that is already gone. Controllers that
  share an ID (the same video on two screens) share one controller-level
  event channel; only the last one to leave tears it down.
- **Android: players keep working when the app runs a second Flutter
  engine** (#59, #60). `firebase_messaging` starts one as soon as
  `onBackgroundMessage` is set. Every controller then logged
  `MissingPluginException` for `listen` and `cancel` on
  `native_video_player_controller_<id>`, and when that engine was destroyed,
  it released the app's players, so playback stopped and every later
  controller's channel stayed broken. Controller channels, players and
  texture views now belong to the engine that created them.
- **Android: `activityState` stays `playing` after an autoplay `load()`.**
  `load()` overwrote the `playing` that native had already reported with
  `loaded`. Android sends no further play event, so the state read `loaded`
  for seconds while the video played.
- **Android: tapping the player's own fullscreen button no longer leaves a
  black screen** (#57). Dart mirrored the native `fullscreenChange` by
  sending the command back, so one tap ran the transition twice and left a
  second, orphaned fullscreen dialog behind that only the back button could
  close. A fullscreen change the native player made itself (its fullscreen
  button, or Done on iOS) is now only mirrored in Dart, and control
  listeners receive it once.
- **iOS: a controller keeps reporting after one of its views goes away.**
  Only the view that loaded the video observed the player. When a controller
  had several views and that one was removed, the others kept playing but
  sent no more position, buffering or play/pause updates to Dart. A
  remaining view now takes over observing the player.
- **iOS: `enterFullScreen()` / `exitFullScreen()` report the change once.**
  The present/dismiss completion and the `AVPlayerViewController` delegate
  both sent `fullscreenChange`, so control listeners got every
  `fullscreenEntered` and `fullscreenExited` twice.
- **No more `Error calling pause/dispose: NO_VIEW` on dispose.** The widget
  usually unmounts before its controller is disposed, and `dispose()` still
  sent `pause` and `dispose` to the view that was gone. Those calls are now
  only made while a view is alive; `disposeController` releases the native
  player either way.
- **iOS: FairPlay generates a real SPC** (#55). It is now built from the
  application certificate and the HLS `skd://` content identifier, so
  content key requests no longer fail when
  `AVContentKeyRequest.initializationData` is absent, and requests that
  arrive while the certificate is loading are queued.
- **iOS: a FairPlay configuration error fails `load()` right away.** A
  missing license or certificate URL, or an unknown format option, now ends
  the load with that message and the `error` state, instead of loading until
  the load watchdog fires. In the iOS Simulator, which has no FairPlay, this
  replaces a crash (`AVContentKeySession` threw an Objective-C exception).

### Changed
- **iOS Swift Package Manager: the package now depends on
  `FlutterFramework`**, as Flutter 3.44+ asks of plugins (this removes the
  "missing a dependency on FlutterFramework" warning). Apps that use SwiftPM
  need Flutter 3.44 or later, where SwiftPM is on by default; before 3.44
  SwiftPM was opt-in, and CocoaPods builds are not affected.
- **Android: the plugin's native classes are per Flutter engine.**
  `SharedPlayerManager` is no longer a process-wide `object` but one instance
  per plugin (engine), and the constructors of the internal view, backend
  and handler classes changed. The Dart API is unchanged; only app code
  that called these native internals directly (for example
  `SharedPlayerManager.clearAll` from a `MainActivity`) needs updating.

## [1.6.2] - 2026-09-29

### Added
- **`NativeVideoPlayerConfig.iosAllowsVideoFrameAnalysis`** (default `false`).
  iOS 16+ showed its own Live Text / Visual Look Up button on a paused frame
  that contains text, on top of custom overlays. It is now off by default;
  set the flag to `true` to get Apple's behavior back. Applies to every
  `AVPlayerViewController` the plugin shows (inline, shared, Dart and native
  fullscreen). Android ignores it.

### Fixed
- **iOS: other apps' audio is only interrupted while a video plays.** The
  plugin re-activated its non-mixable `playback` audio session on every return
  to the foreground, on backgrounding, when an interruption ended and when Now
  Playing was refreshed — also for a paused video. Pausing a video, resuming
  Spotify and returning to the app therefore stopped Spotify again. The session
  is now only (re)activated while the player is playing, in Picture-in-Picture
  or on AirPlay.
- **iOS: an interruption no longer starts a video the user had paused.** When
  an interruption ended with `shouldResume`, the player resumed even if it had
  been paused before the interruption began. It now only resumes playback the
  user had actually started.
- **Android: losing audio focus for good releases the plugin's request.** The
  focus request had no listener, so a permanent loss (another app taking over)
  left a stale request behind. It is now abandoned on `AUDIOFOCUS_LOSS`; the
  next `play()` requests focus again.
- **Android: Chromecast discovery no longer floods the log with
  `` `reusePort` not supported on this platform``** (#51, #52). mDNS sockets
  are bound without `reusePort`, which Android does not support.
- **iOS: ready for the mandatory UIScene life cycle (iOS 27 SDK).** Native
  fullscreen, the AirPlay picker and the texture renderer looked up their host
  through the deprecated `UIApplication.keyWindow`, which does not follow the
  scene life cycle. They now resolve the key window through the
  foreground-active window scene. The example app is migrated to UIScene.
- Static analysis: no more analyzer warnings, lints or formatting issues
  (`await` inside `try` in the subtitle loader, null-aware map entries).
- Example app: Android build updated for Flutter 3.47 (Gradle 8.14.3, AGP
  8.11.1, Kotlin 2.2.20).

## [1.6.1] - 2026-09-28

### Fixed
- **iOS: a player no longer spins forever when its first view is replaced
  before it initialized.** When a list tile rebuilds right after mounting, the
  controller's first platform view is disposed before its event listener
  attaches, so `isInitialized` from that view is never delivered. The next view
  is created while the previous native view still holds the shared player and
  therefore counts as a shared player, whose listener only replayed playback
  state when an item was loaded — with nothing loaded it sent nothing,
  `initialize()` never completed, and the player showed a spinner until the
  load watchdog turned it into an error. A shared player without an item now
  sends `isInitialized` like a new one (Android already sent `idle` here).
- The iOS podspec version now matches the package version.

## [1.6.0] - 2026-09-09

### Changed
- **iOS: an item starts with subtitles off instead of with no opinion.** 1.5.3
  stopped AVFoundation picking a legible rendition from the system language and
  accessibility caption settings, but `appliesMediaSelectionCriteriaAutomatically
  = false` does not cover the manifest: an HLS caption rendition flagged
  `DEFAULT` was still selected by the item itself as soon as the legible group
  resolved. Loading a source now records "off" as the controller's selection, so
  that rendition is corrected away and captions appear only once the app calls
  `setSubtitleTrack`. Apps that relied on a `DEFAULT`-flagged caption track
  turning itself on must select it explicitly.

### Fixed
- **iOS: entering fullscreen no longer turns captions on.** The recorded choice
  was re-applied one main-queue tick after the fullscreen `AVPlayerViewController`
  was created, which is before AVKit runs its own media selection during
  presentation — so the correction landed first and AVKit's pick stood. The
  item's `currentMediaSelection` is now the trigger: any selection that deviates
  from the recorded choice is put back whenever it happens, so attach-time
  selection loses regardless of its timing. A view showing native playback
  controls is exempt after its first correction, so a pick from AVKit's own CC
  menu still sticks.
- **iOS: a subtitle choice made before the legible group resolved is no longer
  dropped.** HLS legible renditions can arrive after the item reports ready, and
  `setSubtitleTrack` then failed with `NO_SUBTITLES` *without recording the
  choice* — leaving nothing to oppose the manifest's `DEFAULT` rendition for the
  rest of the session, since the per-controller re-apply had nothing to re-apply.
  The choice is now recorded and applied as soon as the group shows up, and the
  call reports success rather than an error the Dart side only logged.
- **iOS: media-selection changes are handled on the main thread.** The
  `currentMediaSelection` observer ran wherever AVFoundation happened to be,
  touching per-view report state and the Flutter event sink off the platform
  thread.

## [1.5.3] - 2026-09-08

### Fixed
- **iOS: embedded subtitles no longer switch themselves on when the player
  enters fullscreen** (or when a second inline view / the native fullscreen
  controller attaches to the shared `AVPlayer`). Each attachment re-ran AVKit's
  automatic media selection, which picked a legible rendition from the system
  language / accessibility caption settings on top of the app's explicit
  "off". Shared players now run with `appliesMediaSelectionCriteriaAutomatically
  = false`, the app's last `setSubtitleTrack` choice is remembered per
  controller and re-applied after every view attachment, and the Dart
  controller re-sends it to each newly created platform view.
- **iOS: `subtitleTrackChanged` is now emitted for native-initiated subtitle
  changes** (the item's `currentMediaSelection` is observed), so an app's
  subtitle picker can mirror what the player actually renders instead of
  trusting its own last write.
- `NativeVideoPlayerSubtitleTrack.toMap()`/`fromMap()` round-trip `source`, so
  a sidecar selection delivered through `PlayerControlState.subtitleTrackChanged`
  is no longer mistaken for an embedded track (old payloads without `source`
  still decode as embedded).

## [1.5.2] - 2026-07-07

### Fixed
- **Android: video no longer pauses when expanding the PiP window back into
  the app.** The close-button detection sampled the Flutter lifecycle once,
  300 ms after the PiP flag flipped off — but on expand-back `resumed` often
  arrives later than that (the exit animation has to finish first), so the
  return was misclassified as a dismissal and playback was paused. The check
  now waits up to 2 s for `resumed` and only pauses when it never arrives
  (the genuine X-button dismiss case).

## [1.5.1] - 2026-07-07

### Changed
- **Removed the `dismissible_page` dependency** (#50). The fullscreen player's
  swipe-down-to-dismiss is now a small built-in implementation with the same
  behavior (drag follows the finger with scale/corner-radius/background-fade,
  15% release threshold). `dismissible_page` had been unmaintained since 2023;
  dropping it also fixes dependency resolution on pub mirrors that are missing
  that package. No API changes.
- Package metadata (`homepage`/`repository`/`issue_tracker`) now points at the
  canonical `plug-and-pay/flutter-native-video-player` repository.

## [1.5.0] - 2026-07-07

Playback resilience release: stalled-load watchdog, Android decoder fallback, iOS total-player cap, and PiP audio fixes.

### Added
- **Stalled-playback watchdog.** New `NativeVideoPlayerConfig.loadTimeout` (default 30 s) and `bufferingTimeout` (default off). The native load path only ever reports "ready" or an explicit player error — a stalled decoder emits neither, leaving apps on an infinite spinner. When a player now sits in `initializing`/`loading` (or, opted-in, `buffering`) past the timeout, the controller synthesizes the same `error` activity event a native failure produces (message: "Load timed out…"/"Buffering timed out…") and best-effort pauses the stuck pipeline, so app error/retry UI actually shows. `null` disables either watchdog.
- **Android decoder fallback (default on).** The shared player is now built with `DefaultRenderersFactory.setEnableDecoderFallback(true)`: when the primary hardware decoder fails to initialize, ExoPlayer falls back to the next decoder instead of failing playback.
- **`androidForceSoftwareDecoders` (opt-in, default off).** Restricts `MediaCodec` selection to software decoders (`OMX.google.*` / `c2.android.*`) via a custom `MediaCodecSelector`, falling back to the default list when no software decoder exists for a mime type. Escape hatch for devices whose vendor hardware decoders crash; expect higher CPU use and possibly dropped frames on high-res content.
- **iOS total-player cap with LRU eviction.** New `NativeVideoPlayerConfig.iosMaxTotalPlayers` (default 6). `maxConcurrentPlayingPlayers` bounds *playing* players, but paused players keep their `AVPlayerItem` alive — and iOS's finite decode pipeline makes NEW items fail once enough accumulate. Creating a player beyond the cap now tears down the least-recently-used player that is not playing, not in PiP, not on AirPlay, and not texture-backed (soft cap: active playback is never killed). The evicted controller is notified (`playerEvicted`) and transparently re-loads its last source at the eviction position on its next `play()`.
- **`getPictureInPictureStatus()`.** Ground-truth PiP query: `isPipEnabled` is event-driven on iOS but poll-derived on Android (150 ms, fullscreen-only), so it can be stale exactly when the app backgrounds into PiP. The new call queries the platform directly on Android and refreshes the flag.

### Fixed
- **Android PiP no longer goes silent.** Two races conspired to mute PiP (video kept playing without sound): (1) `BackgroundPlaybackGuard` read the stale polled `isPipEnabled` on the `paused`/`hidden` transition and could pause an active PiP session — it now confirms via `getPictureInPictureStatus()` and re-checks the playback state after the await; the Android PiP poll also fires its first check immediately instead of after the first 150 ms tick. (2) Audio focus was abandoned the instant `isPlaying` flipped false — a plain pause now defers the abandon by a 30 s grace period (cancelled on resume; stop/end/dispose still abandon immediately), so a transient pause during the PiP transition no longer surrenders the audio session.

## [1.4.0] - 2026-07-02

### Added

- **Embedded caption text-size scaling** (#43): `NativeVideoPlayerSubtitleStyle.embeddedTextScale`
  (default `1.0` = platform default) and the convenience method
  `controller.setNativeSubtitleTextScale(double)` scale the text size of EMBEDDED
  (native-rendered) subtitle tracks — ExoPlayer's `SubtitleView` on Android (both the
  lightweight and PlayerView display paths), `AVPlayerItem.textStyleRules` on iOS.
  Takes effect live without a playback restart, survives quality/audio/variant switches,
  item reloads, and native view recreation, and scales relative to the user's system
  caption size preference. Sidecar overlay sizing (`subtitleStyle.fontSize`) is unaffected.

## [1.3.2] - 2026-07-02

### Fixed

- **Android**: dismissing the Dart fullscreen dialog (back button) now disarms the
  activity-global auto-enter PiP (`cancelOnLeavePiP`). Previously the armed state leaked
  permanently after one fullscreen visit, so any later app-leave entered PiP — even from
  inline playback or with no video playing (Huddle HAB-837).
- **Android**: closing the PiP window with its X button now pauses playback instead of
  leaving the media session playing audio in the background. Expanding the PiP window back
  into the app keeps playing as before (Huddle HAB-838).
- **Android**: the media notification uses a proper monochrome small icon (host
  `ic_notification` drawable, then the FCM default-notification-icon meta-data) instead of
  the tinted launcher icon that rendered as a white square (#45).
- **Cast**: LIVE streams start at the live edge instead of the beginning of the DVR
  window — `currentTime` is omitted from the LOAD request unless explicitly set (#44).

## [1.3.1] - 2026-06-24

iOS Swift Package Manager build fix.

### Fixed
- **iOS: SwiftPM builds failed with `Cannot find 'npLog' in scope`.** The plugin keeps two parallel iOS source trees: CocoaPods compiles everything under `Classes/` (`s.source_files = 'Classes/**/*.swift'`), while the Swift Package Manager target (`ios/better_native_video_player`) symlinks each *subdirectory* of `Classes/` into its `Sources/` folder. `Logging.swift` — which defines `npLog` and is the only file at the top level of `Classes/` — had no symlink, so it was excluded from the SPM target and any call site (e.g. `VideoPlayerView.swift`) failed to compile under a SwiftPM build. CocoaPods builds were unaffected. Added the missing `Logging.swift` symlink to the SPM target. (#36, #42)

## [1.3.0] - 2026-06-23

Quality-selection and Android background-playback fixes.

### Fixed
- **Quality switching no longer drops audio (iOS + Android).** Selecting an HLS quality — or switching back to Auto — previously reloaded a single video-only variant playlist, replacing the master. On adaptive streams that carry audio as a separate rendition (`#EXT-X-MEDIA:TYPE=AUDIO`), that silenced the audio while video kept playing. The plugin now keeps the master loaded and constrains the **video track** via the player's track selector (`preferredMaximumResolution`/`preferredPeakBitRate` on iOS, `setMaxVideoSize`/`setMaxVideoBitrate` on Android), so audio is untouched and the switch is instant (no buffering reload).
- **`qualityChangedStream` now emits the selected quality.** Native emits the quality fields flat in the event map, but the Dart handler only accepted a nested `quality` key, so the stream stayed silent and any UI bound to it was stuck on "Auto". The handler now accepts both shapes.
- **iOS: position/time updates no longer stop when Auto quality is enabled.** The old auto-quality monitor reused the shared periodic time observer that drives `timeUpdate`, clobbering position reporting. The monitor is removed — AVPlayer's native ABR handles Auto.
- **Android: background playback (live + VOD) no longer dies after a few minutes.** The plugin posted a media notification but never ran a real foreground service, so Doze/App-Standby cut the app's network and ExoPlayer failed with `UnknownHostException`. Playback now runs as a real foreground service while playing (stopped on pause/stop), and the shared player uses `setWakeMode(WAKE_MODE_NETWORK)` (partial WakeLock + WifiLock). Adds the `WAKE_LOCK` permission to the plugin manifest.

## [1.2.1] - 2026-06-22

Android Picture-in-Picture subtitle fix.

### Fixed
- **Subtitles no longer render oversized in Android Picture-in-Picture.** Android never reported PiP state (only iOS emitted PiP events), so the Flutter caption overlay stayed visible and drew its large fullscreen-landscape font into the small PiP window. The controller now tracks Android PiP via the `floating` package's status while fullscreen — entering PiP hides the caption overlay and suppresses native (embedded/sidecar) caption rendering; exiting restores the previous selection. As a side effect, `isPipEnabled` / `isPipEnabledStream` now reflect PiP state on Android. iOS unchanged.

## [1.2.0] - 2026-06-18

Orientation- and fullscreen-aware sidecar caption sizing.

### Added
- **Captions can grow when fullscreen in landscape.** `NativeVideoPlayerSubtitleStyle` gains three optional overrides — `fullscreenLandscapeFontSize`, `fullscreenLandscapeFontWeight`, and `fullscreenLandscapeLineHeight` — applied only while the player is fullscreen *and* in landscape orientation. Each falls back to the matching base value (`fontSize` / `fontWeight` / `lineHeight`) when null, so inline and fullscreen-portrait keep the base typography. The widget reads live `MediaQuery` orientation, so both the inline player and the Dart fullscreen route restyle on rotation.

### Fixed
- **A player constructed while another is fullscreen no longer forces the device back to portrait.** When several players are alive (e.g. multiple video tiles on one screen) and one is in Dart fullscreen, constructing or re-mounting another player ran its `preferredOrientations` through `FullscreenManager.setPreferredOrientations`, which immediately reset the device orientation — fighting the fullscreen player and snapping it out of landscape on rotation. `FullscreenManager` now tracks whether a player is fullscreen and, while one is, records a constructed player's preferred orientations as the restore baseline **without** applying them to the device. No effect on the single-player case.

## [1.1.3] - 2026-06-18

Android subtitle de-duplication and exact-track selection fixes.

### Fixed
- **A sidecar caption no longer appears twice on Android.** URL sidecar subtitles are attached natively (so captions render in PiP and native fullscreen), which made them echo back from the native track list *in addition to* the Dart sidecar entry — e.g. two identical "Nederlands" rows. `getAvailableSubtitleTracks()` now suppresses, by language, the native echo of any sidecar it attached natively, so each caption is listed once. iOS is unaffected (no native sideload), so a genuine embedded track such as "CC" still appears alongside the sidecar.
- **Selecting a subtitle pins the exact track instead of every track in that language.** Android selection used `setPreferredTextLanguage`, which enabled *all* text tracks sharing the language — with a sidecar and an embedded track both in, say, Dutch, both were enabled at once, rendering two overlapping caption tracks and crashing playback. `setSubtitleTrack()` now applies a `TrackSelectionOverride` on the specific track group (the same approach as audio-track selection), and subtitle tracks are enumerated/selected by a stable flat index across track groups (a per-group index collided between the embedded and sidecar groups).

## [1.1.2] - 2026-06-18

Re-release of 1.1.1 with a clean package archive — 1.1.1 accidentally bundled
the local `build/` directory (~13 MB). No code changes from 1.1.1.

## [1.1.1] - 2026-06-18

Sidecar (VTT/SRT) subtitle fixes for fullscreen and outline rendering.

### Fixed
- **Captions anchor to the video, not the screen, in fullscreen.** The Flutter sidecar-subtitle overlay now constrains its cue block to the video's content rect (`Center` + `AspectRatio`, matching the texture path's letterbox fit) instead of the full widget bounds. Previously, in portrait fullscreen with a 16:9 video, captions sat at the bottom of the *screen* — well below the letterboxed video.
- **`videoSize` is now reported from platform-view players too** (iOS `AVPlayerItem.presentationSize` KVO; Android `Player.Listener.onVideoSizeChanged` on the SurfaceView/PlayerView paths), so `controller.videoSize` / `videoSizeStream` is populated in all rendering modes — including Dart fullscreen, which the overlay needs to letterbox-match captions.
- **`subtitleStyle` is forwarded into the Dart fullscreen player.** `FullscreenVideoPlayer` (and the controller's `_enterDartFullscreen`) now pass the app's `subtitleStyle` to the fullscreen `NativeVideoPlayer`, so fullscreen captions match the inline player instead of falling back to the default style.
- **Crisp caption outline.** The caption outline is now a true vector stroke (a stroked text pass under the filled pass) instead of four diagonal corner shadows, which left the cardinal edges uncovered and doubled visibly once `outlineWidth >= 1`. `outlineWidth` is now an even stroke width in logical pixels at any value.

## [1.1.0] - 2026-06-12

The performance release: every item of `PERFORMANCE_ROADMAP.md` is
implemented and verified on physical devices (Galaxy S21, iPhone 13 Pro
Max) — full before/after measurements live in the roadmap's "Final A/B
comparison" section. All new behavior is opt-in; defaults are unchanged
except for the two leak fixes below, which apply automatically.

### Added
- **Lightweight inline views** (`NativeVideoPlayerConfig.lightweightInlineViews`, default off): views created with native controls hidden (`showNativeControls: false` or a custom `overlayBuilder`) host a bare video surface — `UIView` + `AVPlayerLayer` on iOS instead of a per-tile `AVPlayerViewController`, `SurfaceView` + `AspectRatioFrameLayout` (+ `SubtitleView` for captions) on Android instead of a full Media3 `PlayerView`. Measured on the N=6 stress feed (iOS simulator): janky frames 37% → 24%, average frame total 9.1ms → 6.6ms. PiP, Now Playing, fullscreen, subtitles, and the native sidecar caption handoff keep working. Limitation: `setShowNativeControls(true)` at runtime is ignored for a view created lightweight.
- **Android disk cache + precache** (`androidEnableDiskCache`, default off): opt-in Media3 `SimpleCache` (LRU-evicted, `androidDiskCacheMaxBytes`, default 100MB) wrapped around playback and quality-switch data sources, plus `NativeVideoPlayerCache.precache(url)` to warm upcoming feed items up to `androidPrecacheBytes` (default 2MB; HLS precaching covers the playlists and leading segments). DRM and non-HTTP sources bypass the cache; cached items replay offline. Silent no-op on iOS.
- **Texture rendering mode** (experimental: `androidTextureMode` / `iosTextureMode`, default off): inline tiles with hidden native controls render as Flutter textures — `TextureRegistry.createSurfaceProducer()` on Android (Impeller-compatible), `FlutterTexture` + `AVPlayerItemVideoOutput` on iOS (BT.709-correct, AES-HLS compatible). Feed scrolling stops fighting platform-view gesture claiming and hybrid-composition overhead disappears. Automatic platform-view fallback preserves every capability: tiles with automatic PiP stay (light) platform views; manual `enterPictureInPicture()` from a texture tile live-swaps the tile to a platform view (same shared player) before starting PiP; fullscreen falls back to the Dart fullscreen player; FairPlay DRM requires platform-view mode. New `controller.videoSizeStream` reports the natural video size (used for texture letterboxing, available in all modes on Android and in texture mode on iOS).
- **`NativeVideoPlayerConfig.viewportCapHeadroom`** (iOS, default 1.5): controls the headroom multiplier of the viewport quality cap. 1.5 keeps the first HLS variant at-or-above the tile size selectable (visually lossless); 1.0 maximizes savings.

### Fixed
- **iOS platform views now deallocate when disposed.** Every platform view was permanently retained by its per-view EventChannel handler registration (the engine's handler block strongly captures the view and was never deregistered), so a view's `deinit` could never run — each created view leaked along with its notification observers. The Dart widget now notifies the native side on platform-view disposal (`viewDisposed`), which deregisters the per-view channels and lets the view deallocate; KVO registration is now bookkept so teardown removes exactly what was added (re-loads no longer stack duplicate item/player observers either). Verified with `heap(1)`: view counts return to baseline after open/close cycles, in both display modes.
- **`dispose()` no longer leaks the native player when it races platform-view teardown.** Disposing a controller routed the native release through the view-bound `dispose` call, which lands after the platform view unregisters when a tile unmounts (`NO_VIEW`, silently swallowed) — leaking one fully-buffered native player per disposed controller. On a Galaxy S21 this OOM-killed the app after a few feed visits (Java heap ratcheting ~+1.1MB per visit, MediaCodec allocation failure at the 256MB limit). `dispose()` now always issues the controller-ID-routed `disposeController` as the authoritative release (idempotent on both platforms). Measured after the fix: heap flat across six feed re-entries (6.2→6.3MB) vs the baseline's monotonic 4.6→12.6MB climb. Pre-existing on 1.0.1.

## [1.0.1] - 2026-06-11

### Changed
- Removed internal development notes from the repository and package archive; clarified a few doc comments. No functional changes.

## [1.0.0] - 2026-06-11

First stable release. Everything below is additive — no breaking changes to
the existing controller/widget API.

### Added
- **Sidecar subtitles**: load external VTT/SRT files (URL, local file, or raw content) via `load(sidecarSubtitles:)` or `setSidecarSubtitles()`, rendered in a fully styleable Flutter overlay (`NativeVideoPlayerSubtitleStyle`). Sidecar and embedded HLS tracks are merged into one list (`getAvailableSubtitleTracks()` / `setSubtitleTrack()`). On Android, sidecar sources are also sideloaded natively so captions stay visible in PiP and native fullscreen.
- **Audio track selection**: `getAvailableAudioTracks()` / `setAudioTrack()` for multi-audio HLS streams, with an `audioTrackChanged` control event.
- **Chromecast** (separate `package:better_native_video_player/cast.dart` entrypoint): pure-Dart CASTV2 session — load with metadata and caption tracks, play/pause/seek/stop, volume/mute, caption switching, looping, and a live `statusStream` reflecting receiver-side changes. Device discovery uses the system Bonjour browser on iOS (works on physical devices without the restricted multicast entitlement) and pure-Dart mDNS elsewhere.
- **Offline downloads**: `VideoDownloadController` with progress streams, persistent index, cancel/remove, and `localPathFor()` for offline playback.
- **Resume positions**: `load(startAt:)` applied natively before the first frame, plus `PositionCheckpoints` for throttled position persistence.
- **A-B playback ranges**: `setPlaybackRange(start, end, loop:)` / `clearPlaybackRange()`.
- **Playlists**: `NativeVideoPlayerPlaylist` with auto-advance and per-item startAt.
- **Playback analytics**: `PlaybackAnalytics` QoE event stream (startup time, stalls, watched time, quality switches, completion).
- **Background playback guard**: `BackgroundPlaybackGuard` pauses on background and resumes on foreground (PiP/AirPlay exempt).
- **Scrub-preview storyboards**: `StoryboardThumbnails` parses WebVTT storyboards and uniform sprite grids (Vimeo/Bunny style); example ships a drag-to-preview seek bar.
- **Performance configuration**: `NativeVideoPlayerConfig` with concurrent-playback caps, viewport-based HLS quality capping, buffer presets, and Android playback prioritization.
- **Companion package** `better_native_video_extractor` (in-repo): WebView-free Vimeo/YouTube extraction (Referer support, thumbnails, storyboards, expiry-aware cache, extraction-failure event stream).
- Example app: AirPlay + subtitles test bench, Chromecast remote-control screen, downloads screen, audio/sidecar/extractor/playlist/player-features demos.

### Fixed
- Chromecast discovery crashed with an unhandled `SocketException` on physical iPhones; scans now run natively (iOS) and failures surface as a catchable `CastDiscoveryException` with actionable guidance.
- Chromecast seek snapping the position back to zero (receiver statuses without `currentTime` were treated as position 0; seeking exactly at the duration finished the stream).
- Vimeo playback compatibility: the extractor prefers the H.264 `avc_url` HLS variant (AVPlayer could fail to decode the default variant).

### Changed
- Internal refactors for maintainability: the iOS method handler is split into topical files and the Dart controller's event plumbing into a part file. No public API changes.

## [0.4.11] - 2026-01-27

### Added
- **Swipe to dismiss**: Fullscreen video player can now be dismissed by swiping down.

### Fixed
- **Black screen**: Resolved black screen during video playback on iOS and Android.
- **Black screen after fullscreen**: Fixed black screen that could occur after exiting fullscreen mode.

## [0.4.10] - 2026-01-27

### Fixed
- **Audio focus timing**: Video now requests audio focus only when playback starts, not during initialization. Avoids unnecessary audio focus grabs when the player is created but not yet playing, improving behavior when multiple audio sources are present.

## [0.4.9] - 2026-01-15

### Improved
- **Initialization Logic Enhancement**: Enhanced initialization logic in NativeVideoPlayerController
  - Updated the initialization check to consider the presence of the method channel and platform view IDs, allowing for a more flexible initialization process
  - Improved the completion handling of the initialization completer to ensure it is only completed if not already done, preventing potential issues during the initialization phase

## [0.4.8] - 2026-01-15

### Improved
- **Android VideoPlayerObserver Refactoring**: Refactored VideoPlayerObserver to avoid redundant loading events
  - Updated comments to clarify that the "loaded" event is already sent by `onPlaybackStateChanged` when the player reaches `STATE_READY`
  - Eliminates duplicate event emissions for better event handling efficiency
  - Improved code clarity and documentation

## [0.4.7] - 2026-01-14

### Added
- **DRM (Digital Rights Management) Support**: Comprehensive DRM support for protected content playback
  - **FairPlay Streaming** support on iOS with certificate and license server configuration
  - **Widevine** support on Android for protected content playback
  - **AES-128** (Standard HLS Encryption) support on both platforms
  - **ClearKey** DRM support for testing and development
  - DRM configuration via `drmConfig` parameter in `load()`, `loadUrl()`, and `loadFile()` methods
  - License server URL configuration for all DRM types
  - Certificate URL support for FairPlay (iOS) with automatic certificate fetching
  - Custom HTTP headers for license requests (authentication tokens, etc.)
  - VideoPlayerDrmHandler class for DRM setup and license requests on iOS
  - Comprehensive DRM handling in VideoPlayerMethodHandler for both iOS and Android
  - Picture-in-Picture (PiP) state notifications in video player UI

## [0.4.6] - 2025-12-29

### Fixed
- **Event Thread Safety**: Fixed event sending to ensure thread safety on both platforms
  - Android: Events now sent on main thread using `Handler(Looper.getMainLooper())`
  - iOS: Events now sent on main queue using `DispatchQueue.main.async`
  - Prevents potential crashes or race conditions when events are sent from background threads
  - Ensures UI updates happen on the correct thread for better stability

- **Subscription Cancellation Safety**: Fixed potential exceptions during controller disposal
  - Added `_safeCancelSubscription()` method to gracefully handle `MissingPluginException` during disposal
  - Prevents errors when native side has already disposed EventChannel StreamHandler
  - Improves reliability of controller cleanup and resource management

## [0.4.5] - 2025-12-29

### Added
- **Native Controls Visibility Control**: Added `showNativeControls` parameter to `NativeVideoPlayerController` constructor
  - Defaults to `true` to maintain backward compatibility
  - When set to `false`, native controls are hidden
  - Custom overlays automatically hide native controls regardless of this setting
  - Provides fine-grained control over native control visibility

### Improved
- **Code Quality and Formatting**: Enhanced code formatting and consistency across the controller
  - Improved line formatting and spacing throughout `NativeVideoPlayerController`
  - Better code readability with consistent formatting patterns
  - Removed unnecessary line breaks for cleaner code structure

### Fixed
- **Event Thread Safety**: Fixed event sending to ensure thread safety on both platforms
  - Android: Events now sent on main thread using `Handler(Looper.getMainLooper())`
  - iOS: Events now sent on main queue using `DispatchQueue.main.async`
  - Prevents potential crashes or race conditions when events are sent from background threads
  - Ensures UI updates happen on the correct thread for better stability

## [0.4.4] - 2025-12-29

### Improved
- **Code Quality and Formatting**: Enhanced code formatting and consistency across the controller
  - Improved line formatting and spacing throughout `NativeVideoPlayerController`
  - Better code readability with consistent formatting patterns
  - Removed unnecessary line breaks for cleaner code structure
  - Improved import organization

### Fixed
- **Initialization Check**: Fixed initialization check in `load()` method to use `_isInitialized` flag instead of state check
  - More reliable initialization validation before loading video
  - Prevents potential issues when checking controller readiness

## [0.4.3] - 2025-12-29

### Fixed
- **iOS Background Playback**: Fixed video playback stopping when device goes to background or screen locks
  - Added `audiovisualBackgroundPlaybackPolicy` configuration to allow playback to continue in background (iOS 15.0+)
  - Configured both shared players and standalone players for background playback
  - Video now continues playing when device is locked or app goes to background
  - Ensures seamless playback experience during background transitions

## [0.4.2] - 2025-11-27

### Added
- **Automatic Inline Picture-in-Picture**: New methods to enable/disable automatic PiP when app goes to background
  - Added `enableAutomaticInlinePip()` method to automatically start PiP when app goes to background
  - Added `disableAutomaticInlinePip()` method to turn off automatic PiP behavior
  - iOS: Uses `canStartPictureInPictureAutomaticallyFromInline` (requires iOS 14.2+)
  - Android: Integrates with the existing floating package for automatic PiP on home button press (requires Android 8+)
  - Automatic PiP settings persist across view recreations for shared players
  - Comprehensive platform checks and error handling with descriptive messages
  - Manual PiP controls via `enterPictureInPicture()` remain fully functional

### Improved
- **iOS Automatic PiP State Management**: Enhanced SharedPlayerManager to store automatic PiP settings
  - Added `setAutomaticPiPEnabled()` method to persist automatic PiP preference per controller
  - Settings are maintained when views are recreated with shared controllers
  - Better logging for debugging automatic PiP activation

## [0.4.1] - 2025-11-25

### Changed
- Version bump and maintenance release

## [0.4.0] - 2025-11-25

### Added
- **Subtitle/Closed Caption Support**: Comprehensive subtitle functionality for HLS streams
  - Added `NativeVideoPlayerSubtitleTrack` model with language code and display name
  - Added `getSubtitleTracks()` method to retrieve available subtitle tracks
  - Added `setSubtitleTrack()` method to select a specific subtitle track or disable subtitles
  - iOS: Uses AVFoundation's `AVMediaSelectionGroup` for native subtitle track management
  - Android: Uses ExoPlayer's text track selection API for subtitle rendering
  - Support for both VOD and Live HLS streams with embedded subtitles
  - Support for WebVTT and standard HLS subtitle formats on both platforms
  - Added `SubtitlePickerModal` widget with beautiful Material Design UI
  - Font size control (12-32px) for subtitle customization
  - Language selection with localized display names
  - Enable/disable subtitles toggle
  - Integrated subtitle picker into custom video overlay controls
  - Added comprehensive subtitle example screen demonstrating VOD and Live HLS streams

### Improved
- **Example App**: Enhanced with subtitle examples and better UI organization
  - Added `subtitle_example_screen.dart` with multiple subtitle examples
  - Updated `video_list_screen_with_players.dart` with subtitle track access
  - Cleaned up example code for better maintainability

### Documentation
- Updated README with detailed subtitle documentation and usage examples
- Added API reference for subtitle-related methods
- Included examples for getting available tracks and selecting subtitle languages

## [0.3.10] - 2025-11-20

### Improved
- **AirPlay State Manager Initialization**: Enhanced initialization flow to support app startup initialization
  - Added `_initRequested` flag to track initialization requests before controllers are created
  - `AirPlayStateManager.init()` can now be safely called at app startup before creating any video player controllers
  - Automatic AirPlay detection now starts when the first controller is created if `init()` was called earlier
  - Removed `StateError` exception when calling `init()` without available controllers
  - Improved developer experience by allowing flexible initialization timing
  - Added proper cleanup of `_initRequested` flag in `dispose()` method

### Documentation
- Updated `init()` method documentation to clarify safe usage at app startup
- Improved comments explaining automatic initialization behavior when channels become available

## [0.3.9] - 2025-11-20

### Fixed
- **Android AirPlay Method Handlers**: Fixed missing method handlers causing errors when calling AirPlay methods on Android
  - Added `startAirPlayDetection()` method handler (no-op on Android, returns success)
  - Added `stopAirPlayDetection()` method handler (no-op on Android, returns success)
  - Added `disconnectAirPlay()` method handler (no-op on Android, returns success)
  - Fixed "No video player controller available" error when calling `AirPlayStateManager.instance.init()` on Android

### Improved
- **AirPlay State Manager Platform Safety**: Enhanced platform checking for better cross-platform compatibility
  - Added platform checks to all AirPlay methods (`init()`, `showAirPlayPicker()`, `disconnectAirPlay()`, `dispose()`)
  - Methods now return early without error on non-iOS platforms (Android, Web)
  - AirPlay methods are now safe to call on any platform without platform-specific guards
  - Improved documentation to clarify iOS-only functionality with cross-platform safety

## [0.3.8] - 2025-11-20

### Added
- **HLS Live Stream Support**: Full support for HLS live streams with indefinite duration
  - iOS: Uses `seekableTimeRanges` to calculate duration and position for live content
  - Android: Uses `Timeline.Window` to handle dynamic, non-seekable live streams
  - Position and duration now calculated relative to the seekable window for live streams
  - Proper detection of live vs VOD content (including VOD HLS)
  - Accurate time updates and progress reporting for live streams

### Improved
- **iOS Autoplay Reliability**: Enhanced autoplay functionality with proper initialization
  - Added `prepareForPlayback()` method that consolidates audio session, Now Playing info, and PiP setup
  - Autoplay now properly prepares audio session and media controls before starting playback
  - Ensures playback rate is set correctly during autoplay
  - Now Playing info is properly initialized before video starts

- **iOS Background Audio During Screen Lock**: Major improvements to maintain playback when screen locks
  - Player now actively resumes playback after screen lock transition completes
  - Added 100ms delay to ensure background transition completes before resuming
  - Stores playback state before lock to restore correctly
  - Sets playback rate to `desiredPlaybackSpeed` when resuming after lock
  - Fixes issue where iOS would pause video when device locks

- **iOS Audio Session Management**: Enhanced audio session preparation for remote commands
  - Audio session is now prepared before resuming playback in Now Playing handler
  - Critical for proper playback after interruptions (phone calls, alarms)
  - Ensures audio session is active when handling remote control commands

- **Android Autoplay Timing**: Fixed autoplay to happen after player is ready
  - Moved `player.play()` call to execute only after `STATE_READY` is reached
  - Prevents autoplay attempts before player has loaded media
  - Play event is now sent automatically by `VideoPlayerObserver` after successful play
  - More reliable autoplay behavior across different video formats

### Fixed
- **HLS Live Stream Position**: Fixed incorrect position and duration reporting for live streams
  - Live streams no longer show indefinite or incorrect duration values
  - Position now properly tracks within the seekable window
  - Prevents position from going negative or exceeding duration

- **iOS Screen Lock Playback**: Fixed video audio stopping when screen locks during playback
  - Playback now continues seamlessly when device locks
  - Audio maintains at correct playback speed after lock
  - Resolves interruption in background audio during screen lock transitions

### Technical Details
- **iOS Implementation**: Enhanced time observer to detect indefinite duration and use seekable ranges
- **Android Implementation**: Added Timeline and Window inspection to differentiate live from VOD content
- **Example App**: Added CNN livestream example with autoplay enabled for testing

## [0.3.7] - 2025-11-19

### Added
- **iOS Global AirPlay Device Detection**: Enhanced AirPlay monitoring with global route detection
  - Added `AirPlayStateManager.init()` method to start global AirPlay device detection at app startup
  - Added `startAirPlayDetection()` and `stopAirPlayDetection()` native methods in `SharedPlayerManager`
  - Global `AVRouteDetector` monitors AirPlay device availability across the entire app
  - AirPlay availability events now sent from shared manager to all controllers
  - Improved device discovery with centralized detection logic
  - Added `setMethodChannel()` to enable event communication from shared manager

### Improved
- **iOS Audio Session Management**: Major enhancements to background audio and lock screen playback
  - Added `prepareAudioSession()` method for centralized audio session configuration
  - Critical fix: Audio session now activated BEFORE calling `player.play()` to ensure lock screen playback
  - Added `handleAppDidEnterBackground()` observer to maintain audio session when screen locks
  - Audio session stays active during screen lock to prevent iOS from pausing video
  - Better audio session error handling with detailed logging
  - Consolidated audio session setup in initialization and play methods

- **iOS Audio Interruption Handling**: Enhanced handling of phone calls, alarms, and other audio interruptions
  - Added auto-resume functionality when system recommends resumption after interruption
  - Better detection of interruption end with `shouldResume` flag handling
  - Improved Now Playing info restoration after audio session reactivation
  - Ensures playback continues correctly after interruptions when appropriate

- **Android Error Handling**: Better PiP event listener error management
  - Improved error handling for MainActivity PiP events (non-critical errors)
  - Fixed platform check ordering to prevent unnecessary iOS errors
  - Added `cancelOnError: false` to prevent event stream from stopping on error
  - Better debug logging for `MissingPluginException` cases

- **AirPlayStateManager Lifecycle**: Enhanced initialization and disposal
  - `dispose()` now stops AirPlay detection before cleaning up resources
  - `init()` provides clear API for starting AirPlay detection at app startup
  - Better error handling during disposal to prevent crashes
  - Cleaner resource cleanup with proper detection stop

### Fixed
- **iOS Lock Screen Audio**: Fixed video audio stopping when screen locks
  - Audio session now properly configured before playback starts
  - Background audio maintained correctly during screen lock transitions
  - Prevents iOS from automatically pausing playback when device locks

### Documentation
- Added usage examples for `AirPlayStateManager.init()` in code documentation
- Updated `prepareAudioSession()` with detailed explanation of importance
- Improved comments explaining critical audio session activation timing

## [0.3.6] - 2025-11-17

### Added
- **Android PiP Enhancement**: Integrated `floating` package (version 6.0.0) for improved Picture-in-Picture functionality on Android
  - Automatic PiP management with seamless transitions
  - Simplified PiP implementation using the floating package

### Improved
- **Android PiP Implementation**: Major refactor of Android Picture-in-Picture handling
  - Removed legacy PiP handling code, simplifying the codebase
  - Enhanced NativeVideoPlayerController to utilize the floating package for PiP management
  - Better PiP user experience with automatic handling

### Changed
- Updated dependencies with floating package for Android PiP support
- Code formatting improvements across the codebase

### Documentation
- Updated documentation to reflect new automatic PiP integration and requirements

## [0.3.5] - 2025-11-17

### Changed
- Version bump and maintenance release
- Code formatting and quality improvements

## [0.3.4] - 2025-11-16

### Added
- **Global AirPlay State Management**: Complete refactor to use centralized AirPlay state across all video player instances
  - Added `AirPlayStateManager` singleton service for global AirPlay state management
  - Added `airPlayDeviceName` property with stream support to track connected AirPlay device name
  - Added `isAirplayConnecting` state to track connection progress between device selection and streaming
  - Added `AirPlayStateManager.instance.showAirPlayPicker()` - Show AirPlay picker from anywhere in the app
  - Added `AirPlayStateManager.instance.disconnectAirPlay()` - Disconnect from AirPlay globally
  - Added `controller.disconnectAirPlay()` method for programmatic AirPlay disconnection
  - Controllers now delegate to global manager for consistent state across all instances

### Improved
- **iOS AirPlay Device Name Detection**: Enhanced reliability with robust retry mechanism
  - Implemented multi-attempt retry with exponential backoff (4 attempts: 0.1s, 0.3s, 0.6s, 1.0s delays)
  - Added smart device name caching to prevent null values during temporary iOS audio route updates
  - Comprehensive logging for audio route inspection and device detection
  - Device names persist correctly even when iOS has timing issues with audio route updates
  - Retry logic used in both initial state detection and audio route change events

- **iOS AirPlay State Emission**: Improved state synchronization across multiple controllers
  - New controllers immediately receive current global AirPlay state on subscription
  - Modified stream getters to emit current state immediately to new subscribers
  - All controllers stay synchronized regardless of creation order
  - Fixed issue where AirPlay state was only visible on first controller

- **iOS AirPlay Connection Detection**: Enhanced initial connection state handling
  - Checks both player-level and system-level (audio route) AirPlay state on initialization
  - Correctly detects existing AirPlay connections when new players are created
  - Emits initial connection state even if AirPlay was active before player initialization
  - Added audio route change observer to track AirPlay device switches

- **iOS AirPlay Connecting State Logic**: Fixed inconsistent state detection
  - Unified logic between initial state check and audio route change handler
  - Consistently checks both `player.isExternalPlaybackActive` and system audio route
  - Added detailed debug logging showing playerActive, systemActive, connected, and connecting states

### Fixed
- **iOS AirPlay Connecting State**: Fixed `isAirPlayConnecting` incorrectly showing true when connected and playing
  - Audio route change handler now uses same detection logic as initial state check
  - `isConnecting` properly calculated as: systemActive AND NOT playerActive AND isConnected
  - Prevents showing "connecting" UI when already connected and playing
  - Fixed state calculation issues during audio route changes while connected

- **iOS Redundant State Updates**: Prevented unnecessary global state updates with multiple controllers
  - Added pre-checks before calling `updateConnection()` and `updateAvailability()`
  - Only updates global state if values differ from current state
  - Prevents duplicate stream emissions when multiple controllers report same state
  - Maintains single source of truth in `AirPlayStateManager`

### Technical Details
- **iOS Implementation**: Added `getAirPlayDeviceName()` method using `AVAudioSession` to detect device names
- **iOS Audio Route Handling**: Added `handleAudioRouteChange()` observer for device switching and state monitoring
- **Flutter State Model**: Extended with `airPlayDeviceName` and `isAirplayConnecting` properties
- **API Compatibility**: Backward compatibility maintained for controller-level listener handlers
- **Event Protocol**: Updated `airPlayConnectionChanged` event to include `deviceName` parameter

### Breaking Changes
- AirPlay state is now global across all video player instances (shared via `AirPlayStateManager`)
- All controllers see the same AirPlay state regardless of which controller initiated the connection
- This change provides more accurate representation of system-level AirPlay connectivity

## [0.3.3] - 2025-11-12

### Improved
- **iOS Picture-in-Picture Multi-View Handling**: Enhanced PiP functionality when using multiple views with shared controllers
  - Added checks for active PiP across multiple views to prevent conflicts
  - Improved PiP stopping actions to work correctly even when navigating between views
  - Better error handling for cases where no active PiP is found
  - Enhanced user experience by ensuring PiP can be stopped from any active view

- **iOS Picture-in-Picture Reliability**: Major improvements to PiP start/stop mechanisms
  - Implemented retry mechanism for starting PiP with detailed logging for attempts and outcomes
  - Enhanced automatic PiP handling with improved player state detection
  - Better PiP activation and transfer logic to improve reliability during playback
  - Added comprehensive diagnostics and logging for debugging PiP transitions

- **iOS Audio Session Interruption Handling**: Added robust handling for audio session interruptions
  - Implemented observer for audio session interruptions (e.g., phone calls, alarms)
  - Automatic reactivation of audio session after interruption ends
  - Restoration of Now Playing info post-interruption
  - Enhanced logging for better tracking of audio session states during playback

- **iOS Now Playing Info Persistence**: Comprehensive improvements to media control reliability
  - Implemented foreground notification handling to restore Now Playing info when app returns from background
  - Added fallback mechanism to retrieve media info from SharedPlayerManager when local data is unavailable
  - Enhanced media info retrieval in VideoPlayerObserver for accurate Now Playing info during playback
  - Improved PiP restoration logic with proper cleanup during view disposal
  - Media info now persists correctly when PiP is active or during restoration transitions
  - Added `isPipActiveForController` method to check PiP status across all views for a controller

- **iOS Remote Command Management**: Enhanced reliability of media control registration
  - Refined remote command re-registration logic to prevent unnecessary re-registration
  - Added ownership status checks before re-registering commands
  - Introduced flag to track registration status for better management during ownership transfers
  - Force re-registration capability with immediate and delayed verification checks
  - Improved Now Playing info accuracy with better tracking of command status

- **iOS Audio Session Activation**: Enhanced audio session handling for Now Playing info
  - Activate audio session in VideoPlayerNowPlayingHandler to ensure info displays correctly
  - Added error handling for session activation to improve reliability
  - Added playback rate logging and detailed checks for audio session state
  - Comprehensive diagnostics for remote command targets and Now Playing info completeness

### Fixed
- **iOS Now Playing Controls**: Fixed media controls becoming unresponsive after various transitions
  - Fixed Now Playing info not displaying after returning from background
  - Fixed media info being lost during PiP restoration
  - Fixed remote command targets not being properly re-registered during ownership transfers
  - Prevents "Unknown" or blank media info from appearing in Control Center and lock screen

- **iOS HDR Performance**: Removed outdated HDR correction code for improved performance optimization

## [0.3.2] - 2025-11-10

### Changed
- **HDR Enabled by Default**: Changed `enableHDR` default value from `false` to `true`
  - HDR content will now display with proper HDR rendering by default
  - Set to `false` if you prefer SDR tone-mapping for HDR content

### Improved
- **iOS Media Info Persistence**: Enhanced media info handling during Picture-in-Picture transitions
  - Added media info caching in SharedPlayerManager to persist across view recreations
  - Media info now survives view disposal during PiP mode
  - Ensures Now Playing controls remain functional with correct title/subtitle during PiP
  - Prevents media info from being cleared when transitioning between views
  - Media info automatically stored when loading video and persists throughout controller lifetime

- **iOS Manual PiP vs Automatic PiP**: Added tracking to prevent conflicts between manual and automatic PiP
  - Added `controllersWithManualPiP` tracking in SharedPlayerManager
  - Prevents automatic PiP from interfering when user manually enters PiP
  - Automatic PiP re-enabling skipped when manual PiP is active
  - Improves reliability when using both PiP modes in the same app

- **iOS PiP State Tracking**: Enhanced PiP state detection and handling
  - Added `isPipCurrentlyActive` flag to VideoPlayerView for reliable PiP state tracking
  - Better synchronization between PiP controller state and view state
  - Improved cleanup logic when view is disposed while PiP is active
  - More accurate detection of PiP transitions for proper event delivery

- **Code Quality**: Code formatting improvements across Flutter controller
  - Removed unnecessary line breaks for cleaner code structure
  - Better readability with consistent formatting
  - Improved maintainability of the codebase

### Fixed
- **iOS Media Controls During PiP**: Fixed media controls becoming unresponsive during PiP transitions
  - Media info no longer cleared from SharedPlayerManager when view is disposed during PiP
  - Lock screen and Control Center controls remain functional throughout PiP lifecycle
  - Prevents "Unknown" or blank media info from appearing in system controls

## [0.3.1] - 2025-11-09

### Fixed
- **iOS Picture-in-Picture Event Delivery**: Fixed issue where PiP stop events could fail when exiting PiP with disposed views
  - Added `findAllViewsForController()` method to SharedPlayerManager to locate active views for a controller
  - Enhanced PiP stop event handling to fallback to alternative active views when primary view is disposed
  - Fixed `pictureInPictureController:restoreUserInterfaceForPictureInPictureStopWithCompletionHandler:` to handle disposed views
  - Now attempts to find and restore UI on alternative active views with the same controller
  - Completes with false when no active view exists, allowing iOS to exit PiP gracefully
  - Added PiP state detection in `deinit` to send pipStop events before view disposal
  - Ensures pipStop events are always delivered when exiting PiP, even with disposed or inactive views
  - Prevents app crashes or inconsistent state when exiting PiP after navigating away from video view

## [0.3.0] - 2025-11-08

### Added
- **Video Looping Support**: Comprehensive video looping functionality with smooth native playback
  - Added `enableLooping` parameter to `NativeVideoPlayerController` constructor (default: false)
  - Added `setLooping(bool)` method for dynamic looping control during playback
  - Android uses ExoPlayer's `REPEAT_MODE_ONE` for seamless native looping
  - iOS implements looping via seek to beginning and automatic replay without gaps
  - Smooth looping without visible pause or stuttering across both platforms

- **Multiple Video Format Support**: Extended support beyond HLS streams
  - Added support for MP4 video URLs (remote)
  - Added support for local video files (file:// URIs)
  - Android uses `ProgressiveMediaSource` for non-HLS content
  - iOS AVPlayer natively supports multiple formats (MP4, MOV, M4V)
  - Android supports additional formats (WebM, MKV)
  - Added `isHlsUrl()` helper function for improved format detection on both platforms
  - Quality selection remains available for HLS streams

- **Convenience Loading Methods**: New explicit methods for improved API clarity
  - Added `loadUrl({required String url, Map<String, String>? headers})` for remote videos
  - Added `loadFile({required String path})` for local files (automatically constructs file:// URIs)
  - Existing `load()` method remains for backward compatibility
  - Better IDE autocomplete and discoverability

- **Asset Video Support**: Local video file playback from Flutter assets
  - Implemented new MethodChannel for resolving asset paths on both platforms
  - Assets are automatically extracted to cache directory for playback
  - Seamless integration with existing loading methods
  - Added example with local asset (ElephantsDream.mp4)

### Improved
- **iOS Media Controls**: Fixed critical issues with native media controls across multiple scenarios
  - Fixed MPRemoteCommandCenter conflicts when using multiple videos with shared controllers
  - Added `RemoteCommandManager` singleton to centralize ownership of remote commands
  - Remote command ownership now tracked by viewId instead of media title for reliability
  - Fixed media controls becoming unresponsive when entering/exiting PiP
  - Fixed lock screen controls showing incorrect media info or becoming unresponsive
  - Proper cleanup of remote command targets in deinit to prevent dangling references
  - Remote command handlers now verify ownership before processing events
  - Fixed periodic observer conflicts causing incorrect Now Playing info updates

- **Remote Command Ownership Transfer**: Automatic management between multiple views
  - Only the "owner" view can register remote command handlers and update Now Playing info
  - Ownership automatically transfers when entering/exiting PiP
  - Prevents conflicts when multiple VideoPlayerView instances exist simultaneously
  - Ensures consistent media control behavior across app lifecycle

### Fixed
- **iOS Now Playing Info Persistence**: Fixed Now Playing info disappearing or showing wrong data
  - Now Playing ownership no longer fails with duplicate titles or disposed views
  - Media controls remain functional when switching between videos
  - Lock screen and Control Center always show correct media information

- **Race Conditions**: Consolidated cleanup logic to prevent race conditions
  - Better synchronization between view lifecycle and remote command management
  - Improved timing of ownership transfers during PiP transitions

- **HLS Detection**: Improved quality switching and HLS stream detection
  - More reliable detection of HLS vs progressive video formats
  - Quality fetching only attempted for actual HLS streams
  - Better logging for source type detection and debugging

### Documentation
- Updated README with "Supported Video Formats" section
- Added examples for HLS, MP4, and local file usage
- Updated feature list to highlight multi-format support
- Added test URLs for both HLS and MP4 formats
- Updated API Reference with new convenience methods
- Added path_provider example for local file handling
- Updated example app with mixed HLS and MP4 examples

## [0.2.20] - 2025-11-06

### Improved
- **Android Auto Picture-in-Picture**: Major enhancements to automatic PiP mode when pressing home button
  - Unified PiP entry logic with single `enterPictureInPictureInternal()` method that handles both manual and automatic triggers
  - Removed `setAutoEnterEnabled(true)` which was bypassing custom PiP logic and `onUserLeaveHint` callback
  - Improved fullscreen transition before PiP entry - now enters fullscreen silently without sending intermediate events
  - Added `onStop()` lifecycle method in example MainActivity to catch auto PiP on devices where `onUserLeaveHint` isn't reliably called
  - Better source rect calculation for PiP window positioning when transitioning from fullscreen
  - Enhanced logging throughout PiP flow for better debugging
  - Auto PiP now enabled by default in example app with proper state tracking

- **Android MainActivity Configuration**: Cleaned up example app MainActivity
  - Removed `android:taskAffinity=""` from AndroidManifest which could cause activity lifecycle issues
  - Added `isInPipMode` flag to track PiP state across lifecycle methods
  - Created unified `tryEnterAutoPip()` method called from both `onUserLeaveHint` and `onStop`
  - Improved PiP state restoration with immediate event emission after exiting PiP
  - Enhanced logging with warning emojis for better visibility in logcat

### Fixed
- **Android 12+ PiP Behavior**: Fixed `setAutoEnterEnabled` causing Android to automatically enter PiP without proper custom logic
  - Android's auto-enter was bypassing the plugin's fullscreen transition and state management
  - Now uses only `setSeamlessResizeEnabled` for smooth transitions while maintaining control over PiP entry
  - Ensures proper event flow and state synchronization when entering PiP

- **Auto PiP Reliability**: Fixed auto PiP not working reliably on all Android devices
  - Added fallback to `onStop()` when `onUserLeaveHint()` isn't called (device-specific behavior)
  - Better detection of home button press across different Android versions and manufacturers
  - Prevents entering PiP when activity is finishing (back button vs home button)

## [0.2.19] - 2025-11-06

### Improved
- **Video Completion Behavior**: Enhanced video completion handling to provide better user experience
  - Video now automatically resets to the beginning when playback completes
  - Player automatically pauses after completion instead of staying in ended state
  - Applies to both iOS (AVPlayer) and Android (ExoPlayer) platforms
  - Ensures consistent behavior across platforms for replay scenarios

- **Android State Restoration After Exiting PiP**: Enhanced state synchronization when exiting Picture-in-Picture mode
  - Added `emitCurrentState()` method to re-emit all player states after PiP exit
  - Ensures UI components receive accurate position, duration, buffered position, and playback state
  - Automatically emits current timeUpdate with buffering state
  - Emits current play/pause state to synchronize UI controls
  - Prevents UI from displaying stale state after returning from PiP mode on Android

## [0.2.18] - 2025-11-05

### Fixed
- **State Restoration After Exiting PiP**: Fixed issue where player state would not be properly restored after exiting Picture-in-Picture mode
  - Added `emitCurrentState()` method on both iOS and Android to re-emit all player states after PiP exit
  - Ensures UI components receive accurate position, duration, buffered position, and playback state
  - Prevents UI from showing stale or incorrect state after returning from PiP mode
  - Applies to both platforms when user exits PiP via system gesture or button

### Improved
- **Code Quality (Flutter)**: Improved code formatting across `NativeVideoPlayerController`
  - Better line formatting and consistency throughout the codebase
  - Enhanced readability with improved code organization
  - Removed unnecessary line breaks for cleaner code structure

### Documentation
- **Android PiP Setup**: Added comprehensive documentation for required MainActivity PiP callback
  - Documented why MainActivity callback is necessary for proper PiP state restoration
  - Added complete code example for MainActivity implementation
  - Clarified consequences of not implementing the callback

## [0.2.17] - 2025-11-05

### Improved
- **Code Quality (Android)**: Enhanced import organization in VideoPlayerMethodHandler
  - Added explicit import for SharedPlayerManager
  - Simplified fully qualified class name references
  - Improved code readability and maintainability

## [0.2.16] - 2025-11-04

### Improved
- **Enhanced Initialization Handling**: Improved controller initialization with better state tracking
  - Added `_isInitialized` and `_isInitializing` flags to prevent duplicate initialization
  - Initialize completer now waits properly for existing initialization to complete
  - Early return when platform view is already created with method channel
  - Added `isInitialized` getter to check initialization status programmatically

- **Immediate State Emission for New Listeners**: Event listeners now receive current state immediately upon registration
  - New activity listeners immediately receive current activity state (playing, paused, etc.)
  - New control listeners immediately receive current position, duration, and buffer state
  - Eliminates the need to wait for the next event when adding listeners after initialization
  - Includes debug logging to track listener registration and state emission

- **Duration Persistence During AirPlay**: Fixed duration being lost during AirPlay transitions
  - Duration is now protected from being overwritten with 0 during AirPlay connection/disconnection
  - Duration controller explicitly re-emits when AirPlay connects to ensure UI stays updated
  - Prevents progress bars and time displays from temporarily showing 0:00 during transitions

- **Unified Event Name Handling**: Added support for both 'timeUpdate' and 'timeUpdated' event names
  - Native platforms can now use either naming convention
  - Improves compatibility and reduces potential event parsing issues

### Fixed
- **Duration Lost During Navigation**: Fixed issue where duration would be temporarily lost when listeners are added after player initialization
  - Controller now notifies all listeners with current state when duration becomes available
  - Ensures UI components added dynamically receive accurate state information

## [0.2.15] - 2025-10-31

### Added
- **Buffering State Debounce**: Added 400ms debounce to buffering state changes to prevent UI flicker
  - Buffering state is only emitted if it persists for more than 400ms
  - Prevents brief buffering periods from causing UI flicker
  - Automatically restores previous play/pause state when buffering completes
  - Tracks last non-buffering state for accurate restoration

### Improved
- **Code Quality**: Removed all `debugPrint` statements from the package
  - Cleaner production code without debug output
  - Better performance by avoiding unnecessary string operations
  - Error handling now uses silent catch blocks or returns appropriate defaults

### Fixed
- **Custom Overlay Not Working After Navigation**: Fixed critical issue where custom overlays would break after using `releaseResources()`
  - `_overlayBuilder` is now preserved across `releaseResources()` calls
  - Native controls properly hide/show based on overlay presence after reconnection
  - Overlay builder persists like other state (`_state`, `_url`) for quick resumption
  - Fixes issue where controls would be completely non-functional on second visit
  - Only cleared on final `dispose()`, not on temporary `releaseResources()`

## [0.2.14] - 2025-10-31

### Added
- **Continuous Buffering State Reporting**: Buffering state is now always reported in real-time
  - Added `isBuffering` boolean to `timeUpdate` events (sent every 500ms)
  - Android: Tracks `player.playbackState == Player.STATE_BUFFERING`
  - iOS: Tracks `player.timeControlStatus == .waitingToPlayAtSpecifiedRate`
  - Flutter controller automatically transitions to `PlayerActivityState.buffering` when buffering starts
  - Ensures UI always reflects accurate buffering status, even when video is in play state

### Improved
- **Qualities Persistence After Re-initialization**: Video qualities now persist across view recreations
  - Added `qualitiesCache` storage to `SharedPlayerManager` on both iOS and Android
  - Qualities are automatically cached when fetched and restored when view is recreated
  - Eliminates the need to re-fetch qualities from network after navigation
  - Ensures qualities are immediately available after calling `releaseResources()` and re-initializing

### Fixed
- **Buffering Not Visible During Playback**: Fixed issue where video would buffer while in play state without indicating buffering status
  - Buffering state is now continuously tracked and reported every 500ms
  - UI can now simultaneously show that video wants to play but is currently buffering
  - Prevents confusion when video stalls during playback

- **Missing Qualities After Navigation**: Fixed issue where video qualities would disappear after navigating away and back
  - Qualities are now stored in `SharedPlayerManager` which survives view recreation
  - `getAvailableQualities()` automatically restores from cache when view instance is empty
  - Works correctly with the release/re-init pattern used when navigating

## [0.2.13] - 2025-10-30

### Added
- **Overlay Lock Feature**: Added ability to lock custom overlay to always be visible
  - New `lockOverlay()` method to keep overlay permanently visible
  - New `unlockOverlay()` method to restore normal tap-to-hide behavior
  - New `isOverlayLocked` getter to check current lock state
  - New `isOverlayLockedStream` for reactive lock state updates
  - When locked, overlay cannot be dismissed by tapping or auto-hide timer
  - Useful for live streams, interactive content, or when constant access to controls is needed

### Fixed
- **AirPlay Connection State Updates**: Fixed issue where AirPlay connection state was not properly updating the controller state
  - Now properly updates `_state.isAirplayConnected` when receiving `airPlayConnectionChanged` events
  - Ensures `isAirplayConnectedStream` emits correctly when connection state changes
  - Provides consistent state tracking between event handlers and controller state
  
## [0.2.12] - 2025-10-30

### Added
- **Automatic Overlay Management for PiP**: Custom overlays now automatically hide when entering PiP and show when exiting PiP on Android
  - Prevents overlay from appearing in PiP window
  - Seamless user experience when transitioning to/from PiP mode
  - Only affects Android platform (iOS handles PiP differently)

### Improved
- **Enhanced Picture-in-Picture Transitions (Android)**: Major improvements to PiP mode behavior
  - Added automatic fullscreen entry before PiP for better visual transitions
  - Added `wasFullscreenBeforePip` tracking to restore correct state after PiP
  - Implemented source rect hints for more accurate PiP window positioning
  - Added seamless resize support for Android 12+ for smoother PiP transitions
  - PiP window now correctly restores to inline or fullscreen mode based on state before PiP entry
  - Improved visual consistency when entering and exiting PiP mode

- **Shared Player Surface Reconnection**: Enhanced surface handling for shared players
  - Added automatic surface reconnection after `releaseResources()` is called
  - Ensures video playback resumes correctly when returning to a video with a shared player
  - Prevents black screen issues when navigating back to previously viewed videos

- **PiP Availability Detection**: Improved activity context handling for PiP feature detection
  - Added `getActivity()` helper method to properly unwrap `ContextWrapper` instances
  - More reliable PiP availability checks across different context types
  - Better error handling when activity context is not immediately available

### Fixed
- **Custom Overlay in PiP Window**: Fixed issue where custom overlays would appear in the PiP window on Android
  - Overlay is now automatically hidden before entering PiP
  - Overlay automatically reappears when exiting PiP
  - Provides clean PiP experience with only native system controls

- **Fullscreen State After PiP**: Fixed incorrect fullscreen state restoration after exiting PiP
  - Now properly tracks fullscreen state before entering PiP
  - Restores to inline mode if video was inline before PiP
  - Maintains fullscreen mode if video was fullscreen before PiP
  - Eliminates unexpected fullscreen state changes after PiP

## [0.2.11] - 2025-10-28

### Fixed
- **Progress Bar Seek Jump**: Fixed issue where progress bar would jump back briefly after seeking
  - Added `_targetSeekPosition` to track where we're seeking to
  - Modified seek handling to ignore old position events during seek operation
  - Progress bar now stays at target position until native player confirms seek completion
  - Position updates within 200ms of target are considered successful seeks
  - Eliminates the 500ms "jump back" behavior when seeking

## [0.2.10] - 2025-10-28

### Added
- **Quality List Stream**: Added `qualitiesStream` to track changes in available video qualities
  - Stream emits `List<NativeVideoPlayerQuality>` whenever quality list changes
  - Useful for updating UI when qualities are loaded or changed
  - Follows the same pattern as other property streams
  - Example usage in `custom_video_overlay.dart` demonstrates reactive quality selector updates

- **Automatic Orientation Restoration**: Enhanced `FullscreenManager` with intelligent orientation tracking
  - Automatically saves current orientation preferences when entering fullscreen
  - Restores original orientations when exiting fullscreen (no manual setup required)
  - Added `setPreferredOrientations()` helper method as optional drop-in replacement for `SystemChrome.setPreferredOrientations()`
  - Added `preferredOrientations` parameter to `NativeVideoPlayerController` for easy orientation configuration
  - Supports per-controller orientation preferences (e.g., portrait-only apps can specify this when creating the controller)

- **Tap-to-Hide Overlay**: Enhanced custom overlay interaction
  - Tapping on visible overlay now hides it (in addition to the auto-hide timer)
  - Tapping on hidden overlay shows it (existing behavior)
  - Interactive elements (buttons, sliders) are unaffected and work normally
  - Uses `HitTestBehavior.deferToChild` for proper gesture handling

### Fixed
- **Stream Disposal Race Condition**: Fixed "Bad state: Cannot add new events after calling close" error
  - Added `_isDisposed` flag to prevent state updates after disposal
  - Added `isClosed` checks before adding events to all stream controllers
  - Improved disposal order: now cancels event subscriptions before closing stream controllers
  - Added double-disposal guard to prevent errors from multiple dispose calls
  - Affects: `bufferedPositionController`, `durationController`, `playerStateController`, `positionController`, `speedController`, `isPipEnabledController`, `isPipAvailableController`, `isAirplayAvailableController`, `isAirplayConnectedController`, `isFullscreenController`, `qualityChangedController`, and `qualitiesController`

### Changed
- **Custom Video Overlay**: Refactored to use streams instead of control events
  - Now uses `bufferedPositionStream` for reactive buffer position updates
  - Now uses `qualitiesStream` for reactive quality list updates
  - Reduced dependency on control event polling
  - Improved code organization and separation of concerns
  - Added `dart:async` import for `StreamSubscription` support

### Documentation
- Updated `NativeVideoPlayerController` documentation with `preferredOrientations` usage examples
- Updated `FullscreenManager` documentation explaining automatic orientation tracking
- Added comprehensive explanation of auto quality feature and buffer health thresholds

## [0.2.9] - 2025-10-27

### Added
- **HDR Control**: Added `enableHDR` parameter to `NativeVideoPlayerController`
  - Defaults to `false` to prevent washed-out/too-white video appearance on HDR content
  - Set to `true` to enable HDR playback when desired
  - Applies to both iOS and Android platforms
  - ExoPlayer automatically handles tone-mapping to SDR when HDR is disabled

- **AirPlay Connection State Tracking**: Enhanced AirPlay monitoring with connection state
  - Added `isAirplayConnected` property to `NativeVideoPlayerState`
  - Added `isAirplayConnected` getter to `NativeVideoPlayerController`
  - Added `isAirplayConnectedStream` for real-time connection state updates
  - New `PlayerControlState` events: `airPlayConnected` and `airPlayDisconnected`
  - Allows UI to respond to active AirPlay streaming state

- **Convenience State Getters**: Added direct property access to controller state
  - `speed` - Current playback speed
  - `isPipEnabled` - Current Picture-in-Picture state
  - `isPipAvailable` - PiP device availability
  - `isAirplayAvailable` - AirPlay device availability
  - `isAirplayConnected` - Active AirPlay connection state

### Fixed
- **Android Picture-in-Picture Media Session**: Fixed media info not displaying correctly in PiP mode
  - Media session now properly updates when entering PiP mode (manual, automatic, and exit)
  - Ensures notification and lock screen controls show correct title, subtitle, and artwork
  - Applies to all PiP entry/exit scenarios: manual start/stop and automatic transitions

### Changed
- Enhanced `NativeVideoPlayerState` model with `isAirplayConnected` property
- Updated event handling to process AirPlay connection state changes
- Improved Android PiP lifecycle to ensure media session consistency

## [0.2.8] - 2025-10-27

### Added
- **Individual Property Streams**: Added dedicated broadcast streams for convenient property monitoring
  - `bufferedPositionStream` - Stream of buffered position changes
  - `durationStream` - Stream of duration changes
  - `playerStateStream` - Stream of player state changes (playing, paused, buffering, etc.)
  - `positionStream` - Stream of playback position changes
  - `speedStream` - Stream of playback speed changes
  - `isPipEnabledStream` - Stream of Picture-in-Picture state changes
  - `isPipAvailableStream` - Stream of Picture-in-Picture availability changes
  - `isAirplayAvailableStream` - Stream of AirPlay availability changes
  - `isFullscreenStream` - Stream of fullscreen state changes
  - `qualityChangedStream` - Stream of quality changes
  - Streams only emit when values actually change (no duplicate emissions)
  - All streams are broadcast streams allowing multiple listeners

- **Toggle Picture-in-Picture**: Added `togglePictureInPicture()` method for easy PiP toggling
  - Automatically checks current PiP state and enters/exits accordingly
  - Returns `bool` indicating success/failure of the operation
  - Follows the same pattern as `toggleFullScreen()` for consistency

### Changed
- **Enhanced State Model**: Extended `NativeVideoPlayerState` with new properties
  - Added `speed` property to track playback speed
  - Added `isPipEnabled` property to track current PiP state
  - Added `isPipAvailable` property to track PiP device availability
  - Added `isAirplayAvailable` property to track AirPlay device availability
  - Updated `copyWith()`, `operator==`, and `hashCode` to include new properties

- **Improved Event Handling**: Enhanced event processing to update state properties
  - Quality changes now update state and emit to quality stream
  - Speed changes now update state and emit to speed stream
  - PiP state changes (both platform view and MainActivity events) now update state and emit to PiP streams
  - PiP availability changes now update state and emit to availability stream
  - AirPlay availability changes now update state and emit to AirPlay stream

### Documentation
- Added comprehensive documentation for individual property streams in README
- Added usage examples showing how to use streams vs event listeners
- Updated API Reference section with new streams and toggle method
- Added dedicated Streams subsection in API Reference documenting all 10 available streams
- Updated Picture-in-Picture section with `togglePictureInPicture()` usage examples

### Note
- The original event listeners (`addActivityListener`, `addControlListener`) continue to work as before
- Users can choose between using dedicated streams or event listeners based on their use case
- Stream controllers are properly disposed in the `dispose()` method to prevent memory leaks

## [0.2.7] - 2025-10-23

### Improved
- **Enhanced Player Disposal and Cleanup**: Improved SharedPlayerManager on both iOS and Android platforms
  - Added `stopAllViewsForController()` method to properly stop playback and clear player from all views when disposing
  - Enhanced iOS disposal to pause player and clear current item before removing
  - Enhanced Android disposal to stop playback and clear active views
  - Improved logging for better debugging of player lifecycle
  - Better cleanup of view references when controller is disposed

### Changed
- Code formatting improvements across the codebase to comply with Dart style guidelines
- Improved readability with better line formatting in `NativeVideoPlayerController`

## [0.2.6] - 2025-10-23

### Fixed
- **Critical Controller Disposal Bug**: Fixed incomplete resource cleanup in `NativeVideoPlayerController.dispose()` method
  - Added proper cleanup of PiP event subscription (Android global listener)
  - Added cleanup of AirPlay listeners (availability and connection handlers)
  - Added cleanup of platform view contexts map
  - Added cleanup of overlay builder and fullscreen callback references
  - Fixed memory leaks by ensuring all event handlers and subscriptions are properly cancelled

- **Android Player Reinitialization Issue**: Fixed critical bug where Android players could not be reinitialized after disposal
  - Fixed `VideoPlayerMethodHandler.handleDispose()` to properly remove player from `SharedPlayerManager`
  - Added `controllerId` parameter to `VideoPlayerMethodHandler` constructor
  - Now properly releases ExoPlayer, notification handler, and clears PiP settings on disposal
  - Android players can now be disposed and recreated just like iOS players

### Changed
- Enhanced `VideoPlayerMethodChannel` with new `dispose()` method that calls native platform disposal
- Updated Flutter controller `dispose()` to call native cleanup via method channel
- Improved disposal flow to ensure both Flutter and native resources are properly cleaned up

### Documentation
- Updated `dispose()` method documentation to reflect proper disposal of both Flutter and native platform resources

## [0.2.5] - 2025-10-23

### Improved
- **Android Media Info Management**: Refactored VideoPlayerNotificationHandler and VideoPlayerObserver for improved media information management
  - Enhanced media session and notification updates to occur consistently when playback starts
  - Improved user experience in both normal playback and Picture-in-Picture modes
  - Cleaned up code for better readability and maintainability
  - Enhanced logging for better debugging capabilities

## [0.2.4] - 2025-10-23

### Fixed
- **iOS Automatic Picture-in-Picture for Shared Controllers**: Fixed critical issue where automatic PiP would not work correctly when multiple views share the same controller (e.g., list view + detail view scenario)
  - Fixed race condition where multiple views observing the same shared player would compete for PiP control
  - Added primary view tracking to ensure only the most recently active view can trigger automatic PiP
  - Fixed automatic PiP not working for videos started with native controls (non-programmatic playback)
  - Improved SharedPlayerManager to properly handle PiP state transfers between views with the same controller ID
  - Added `isPrimaryView()` and `getPrimaryViewId()` methods to prevent observer conflicts

### Changed
- Enhanced observer logic to detect when playback starts via native controls and automatically set the view as primary
- Improved logging for debugging PiP state transitions across multiple views

## [0.2.3] - 2025-10-21

### Fixed
- Fixed Dart formatting issues in `native_video_player_controller.dart` and `fullscreen_manager.dart` to comply with pub.dev static analysis requirements

## [0.2.2] - 2025-10-21

### Added
- WASM compatibility: Package now supports Web Assembly (WASM) runtime
  - Implemented conditional imports using `dart:io` only on native platforms
  - Added `PlatformUtils` class for platform detection without direct `dart:io` dependency
  - Exported `PlatformUtils` for users who need platform-agnostic code

### Changed
- Replaced direct `Platform` checks with `PlatformUtils` in fullscreen manager and controller
- Code formatting improvements across all files

## [0.2.1] - 2025-10-21

### Fixed
- Updated iOS podspec version to match package version (0.2.1)

## [0.2.0] - 2025-10-21

### Added
- **AirPlay Support (iOS)**: Complete AirPlay integration for streaming to Apple TV and AirPlay-enabled devices
  - `isAirPlayAvailable()` method to check for available AirPlay devices
  - `showAirPlayPicker()` method to display native AirPlay device picker
  - `addAirPlayAvailabilityListener()` to monitor when AirPlay devices become available/unavailable
  - `addAirPlayConnectionListener()` to track AirPlay connection state changes
  - Automatic detection of AirPlay-enabled devices on the network
  - Support for streaming video to multiple AirPlay receivers

- **Custom Overlay Controls**: Build your own video player UI on top of the native player
  - New `overlayBuilder` parameter in `NativeVideoPlayer` widget
  - Full access to controller state for custom UI implementations
  - Allows building custom controls while maintaining native video decoding performance
  - Example implementation in `example/lib/widgets/custom_video_overlay.dart` with:
    - Play/pause control
    - Progress slider with buffered position indicator
    - Speed controls (0.25x - 2.0x)
    - Quality selector for HLS streams
    - Fullscreen toggle
    - Volume control
    - AirPlay button (iOS)
    - Auto-hide functionality

- **Dart-side Fullscreen Management**: New `FullscreenManager` class for Flutter-based fullscreen
  - `FullscreenVideoPlayer` widget for fullscreen video playback in a Flutter overlay
  - `enterFullscreen()` and `exitFullscreen()` methods
  - System UI management (hide/show status bar and navigation bar)
  - Device orientation locking options
  - Fullscreen dialog helper for easy integration
  - Works alongside native fullscreen for maximum flexibility

- **Buffered Position Tracking**: Real-time buffered position updates
  - New `bufferedPosition` property in controller
  - Included in `timeUpdated` control events
  - Enables showing how much video has been preloaded
  - Perfect for showing secondary progress indicator in custom overlays

### Improved
- Enhanced controller state management with better activity and control state tracking
- Improved fullscreen state synchronization between native and Dart layers
- Better event listener management with separate activity and control listeners
- Enhanced example app with new `video_with_overlay_screen.dart` demonstrating custom controls
- Improved documentation with comprehensive AirPlay and custom overlay usage examples
- Better error handling and state validation throughout the player lifecycle

### Documentation
- Updated README with comprehensive sections on AirPlay and custom overlays
- Added example code for all new features

## [0.1.4] - 2025-10-20

### Fixed
- Fixed Dart SDK constraint to use proper version range (>=3.9.0 <4.0.0) instead of exact version, allowing compatibility with all Dart 3.9.x and 3.x versions

## [0.1.3] - 2025-10-20

### Fixed
- Fixed fullscreen exit handling on iOS when user dismisses by swiping down or tapping Done button
- Fixed iOS playback state preservation when exiting fullscreen (video now resumes playing if it was playing before)
- Fixed Android fullscreen button icon synchronization when fullscreen is toggled from Flutter code
- Fixed fullscreen event parsing to properly distinguish between entering and exiting fullscreen states
- Fixed shared player state synchronization by sending current playback state when new views attach

### Improved
- Standardized event naming by renaming `videoLoaded` to `loaded` across all platforms for consistency
- Enhanced Android fullscreen button to detect and correct icon desynchronization
- Improved shared player initial state callback mechanism to properly communicate loaded state with duration
- Better fullscreen state event notifications on Android with proper `isFullscreen` data
- Enhanced iOS fullscreen delegate handling with playback state restoration

## [0.1.2] - 2025-01-16

### Fixed
- Fixed iOS player state tracking by observing `timeControlStatus` instead of relying only on item observers
- Fixed shared player initialization to properly handle existing players vs new players
- Fixed Android PiP event channel setup to only initialize on Android platform (prevents iOS errors)
- Fixed playback state synchronization when connecting to shared players
- Fixed unnecessary buffering/loading events for shared players during reattachment

### Improved
- Enhanced iOS player observer to distinguish between play/pause and buffering states
- Improved shared player management with better state tracking and event handling
- Enhanced Android player controls by hiding unnecessary buttons (next, previous, settings)
- Better error handling and logging throughout the player lifecycle

## [0.1.1] - 2025-10-20

### Fixed
- Fixed Android package name to match plugin name (com.huddlecommunity.better_native_video_player)
- Fixed plugin registration in Android

## [0.1.0] - 2025-10-20

### Changed
- Updated Flutter SDK constraint to 3.9.2
- Updated flutter_lints to 6.0.0

## [0.0.1] - 2025-01-16

### Added
- Initial release of native_video_player plugin
- Native video playback using AVPlayerViewController (iOS) and ExoPlayer/Media3 (Android)
- HLS streaming support with adaptive quality selection
- Picture-in-Picture (PiP) mode on both platforms
- Native fullscreen playback
- Now Playing integration (Control Center on iOS, lock screen on Android)
- Background playback with media notifications
- Comprehensive playback controls:
  - Play/pause
  - Seek to position
  - Volume control
  - Playback speed adjustment (0.5x to 2.0x)
  - Quality selection for HLS streams
- Event streaming for player state changes
- Support for custom media info (title, subtitle, album, artwork)
- Configurable PiP behavior
- Native player controls toggle
- Example app demonstrating all features
- Comprehensive documentation and API reference

### Platform Support
- iOS 12.0+
- Android API 24+ (Android 7.0+)

### Dependencies
- Flutter SDK ^3.9.2
- iOS: AVFoundation framework
- Android: androidx.media3 1.5.0 (ExoPlayer, HLS, Session)

[0.0.1]: https://github.com/DaniKemper010/native-video-player/releases/tag/v0.0.1
