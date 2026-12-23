// A minimal player for Lucid Engine (libmpv for iOS and tvOS 17 or later).
//
// Copyright (C) 2026 blurbery
// SPDX-License-Identifier: LGPL-2.1-or-later
//
// Two rules matter more than anything else here:
//  1. Never make a blocking mpv call on the main thread. The video output
//     hops to main synchronously, so mpv_get_property, mpv_command,
//     mpv_set_property or mpv_terminate_destroy on main can deadlock.
//     This file uses only the *_async calls outside the event queue.
//  2. `wid` is just an address. The layer must stay alive until
//     mpv_terminate_destroy has returned, and must already be in a layer
//     tree when a file starts.

import AVFoundation
import Libmpv
import UIKit

// MARK: - The view

/// Hosts the layer the engine draws into. Subtitles go on a sibling layer
/// that the engine adds itself.
final class LucidVideoView: UIView {
    let videoLayer = AVSampleBufferDisplayLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        videoLayer.videoGravity = .resizeAspect
        layer.addSublayer(videoLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        // The engine sizes subtitles from bounds and contentsScale, so write
        // final values only, without animation.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        videoLayer.frame = bounds
        videoLayer.contentsScale = traitCollection.displayScale
        CATransaction.commit()
    }
}

// MARK: - The player

@MainActor
final class LucidPlayer {
    enum Event: Sendable {
        case fileLoaded
        case firstFrame                 // also sent after every seek
        case time(Double)
        case duration(Double)
        case paused(Bool)
        case buffering(Bool)
        case ended
        case failed(String)
    }

    enum StartError: Error {
        case couldNotCreate
        case option(name: String, reason: String)
        case couldNotInitialise(String)
    }

    let view = LucidVideoView()
    var onEvent: ((Event) -> Void)?

    /// Keep playing sound in the background. Needs the `audio` entry in the
    /// app's UIBackgroundModes.
    var playsInBackground = false

    private var engine: LucidEngineHandle?
    private var observers: [NSObjectProtocol] = []
    private var isPaused = true

    init() throws {
        try Self.activateAudioSession()
        engine = try LucidEngineHandle(layer: view.videoLayer) { [weak self] event in
            // Called on the engine's queue, in order.
            DispatchQueue.main.async { self?.receive(event) }
        }
        observeSystem()
    }

    // The mpv callback keeps the engine alive, so it must be shut down even if
    // the owner forgot to call close().
    deinit { engine?.shutDown() }

    // MARK: Transport

    func load(_ url: URL, headers: [String: String] = [:], startAt seconds: Double = 0) {
        reactivateAudioSession()
        engine?.setStringList("http-header-fields", headers.map { "\($0.key): \($0.value)" })
        engine?.set("start", String(seconds))
        engine?.set("pause", "no")
        engine?.command(["loadfile", url.isFileURL ? url.path : url.absoluteString, "replace"])
    }

    func play() {
        reactivateAudioSession()
        engine?.set("pause", "no")
    }
    func pause() { engine?.set("pause", "yes") }
    func setRate(_ rate: Double) { engine?.set("speed", String(rate)) }

    func seek(to seconds: Double) {
        engine?.command(["seek", String(seconds), "absolute+exact"])
    }

    func skip(by seconds: Double) {
        engine?.command(["seek", String(seconds), "relative+exact"])
    }

    func selectAudioTrack(id: Int) { engine?.set("aid", String(id)) }
    func selectSubtitleTrack(id: Int?) { engine?.set("sid", id.map(String.init) ?? "no") }

    /// Safe to call more than once. The engine shuts down on its own queue.
    func close() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        engine?.shutDown()
        engine = nil
    }

    // MARK: Events

    private func receive(_ event: Event) {
        guard engine != nil else { return }
        if case .paused(let paused) = event { isPaused = paused }
        onEvent?(event)
    }

    // MARK: Audio session and app lifecycle

    /// The app owns the session (see the manage-audio-session option below),
    /// so replacing one player with another never deactivates it.
    private static func activateAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .moviePlayback)
        try session.setActive(true)
    }

    /// An interruption such as a phone call deactivates the session, and only
    /// the app can bring it back.
    private func reactivateAudioSession() {
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func observeSystem() {
        observe(AVAudioSession.interruptionNotification) { player, info in
            guard info[AVAudioSessionInterruptionTypeKey]
                    == AVAudioSession.InterruptionType.began.rawValue else { return }
            player.pause()
        }
        observe(AVAudioSession.routeChangeNotification) { player, info in
            // Headphones unplugged.
            guard info[AVAudioSessionRouteChangeReasonKey]
                    == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else { return }
            player.pause()
        }
        observe(UIApplication.didEnterBackgroundNotification) { player, _ in
            if !player.playsInBackground { player.pause() }
            // Takes the video output down. Sound carries on.
            player.engine?.set("vid", "no")
        }
        observe(UIApplication.willEnterForegroundNotification) { player, _ in
            player.engine?.set("vid", "auto")
        }
    }

    /// Hands over only the notification's unsigned integers, which are Sendable.
    private func observe(_ name: Notification.Name,
                         _ handler: @escaping @MainActor (LucidPlayer, [String: UInt]) -> Void) {
        observers.append(NotificationCenter.default.addObserver(
            forName: name, object: nil, queue: .main
        ) { [weak self] note in
            var numbers: [String: UInt] = [:]
            for (key, value) in note.userInfo ?? [:] {
                if let key = key as? String, let value = value as? UInt { numbers[key] = value }
            }
            let info = numbers
            MainActor.assumeIsolated {
                if let self { handler(self, info) }
            }
        })
    }
}

// MARK: - The mpv handle

/// One mpv instance and its event queue.
///
/// `@unchecked Sendable`: libmpv is thread-safe, `handle` never changes after
/// `init`, and `shutDown` is the only thing that ends it. The owner drops its
/// reference in the same step, so nothing calls mpv afterwards.
nonisolated final class LucidEngineHandle: @unchecked Sendable {
    private let handle: OpaquePointer
    private let queue = DispatchQueue(label: "lucid.events", qos: .userInitiated)
    private let onEvent: @Sendable (LucidPlayer.Event) -> Void
    /// Held until mpv is gone, because mpv knows only the layer's address.
    private var layer: AVSampleBufferDisplayLayer?
    private var isShutDown = false      // queue only
    private var lastTime = -1.0         // queue only

    init(layer: AVSampleBufferDisplayLayer,
         onEvent: @escaping @Sendable (LucidPlayer.Event) -> Void) throws {
        guard let handle = mpv_create() else { throw LucidPlayer.StartError.couldNotCreate }
        self.handle = handle
        self.layer = layer
        self.onEvent = onEvent

        do {
            var address = Int64(Int(bitPattern: Unmanaged.passUnretained(layer).toOpaque()))
            try Self.check("wid", mpv_set_option(handle, "wid", MPV_FORMAT_INT64, &address))
            for (name, value) in Self.options {
                try Self.check(name, mpv_set_option_string(handle, name, value))
            }
            let status = mpv_initialize(handle)
            guard status >= 0 else {
                throw LucidPlayer.StartError.couldNotInitialise(Self.text(status))
            }
        } catch {
            // No file was loaded, so there is no video output to wait for.
            mpv_terminate_destroy(handle)
            throw error
        }

        mpv_observe_property(handle, 0, "time-pos", MPV_FORMAT_DOUBLE)
        mpv_observe_property(handle, 0, "duration", MPV_FORMAT_DOUBLE)
        mpv_observe_property(handle, 0, "pause", MPV_FORMAT_FLAG)
        mpv_observe_property(handle, 0, "paused-for-cache", MPV_FORMAT_FLAG)
        mpv_observe_property(handle, 0, "eof-reached", MPV_FORMAT_FLAG)

        // mpv calls this on its own threads and allows no mpv call inside it.
        // The retain is balanced in shutDown.
        mpv_set_wakeup_callback(handle, { context in
            guard let context else { return }
            let engine = Unmanaged<LucidEngineHandle>.fromOpaque(context).takeUnretainedValue()
            engine.queue.async { engine.drain() }
        }, Unmanaged.passRetained(self).toOpaque())
    }

    private static let options: [(String, String)] = {
        var options = [
            ("vo", "avfoundation"),
            ("ao", "avfoundation"),
            ("ao-avfoundation-manage-audio-session", "no"),
            ("tls-verify", "yes"),          // off by default in mpv
            ("keep-open", "yes"),           // hold the last frame at the end
            ("osd-level", "0"),
            ("cache", "yes"),
            ("demuxer-max-bytes", "64MiB"),
            ("demuxer-max-back-bytes", "32MiB"),
        ]
        #if targetEnvironment(simulator)
        options.append(("hwdec", "no"))
        #else
        options.append(("hwdec", "videotoolbox"))
        #endif
        return options
    }()

    // MARK: Requests (any thread, never blocking)

    func set(_ name: String, _ value: String) {
        value.withCString { string in
            var string: UnsafePointer<CChar>? = string
            _ = mpv_set_property_async(handle, 0, name, MPV_FORMAT_STRING, &string)
        }
    }

    func command(_ arguments: [String]) {
        let copies = arguments.map { strdup($0) }
        defer { copies.forEach { free($0) } }
        var pointers = copies.map { UnsafePointer<CChar>($0) } + [nil]
        _ = mpv_command_async(handle, 0, &pointers)
    }

    /// Typed, so a comma in a header value is not read as a separator.
    func setStringList(_ name: String, _ strings: [String]) {
        let copies = strings.map { strdup($0) }
        defer { copies.forEach { free($0) } }
        var nodes = copies.map { copy in
            var node = mpv_node()
            node.format = MPV_FORMAT_STRING
            node.u.string = copy
            return node
        }
        nodes.withUnsafeMutableBufferPointer { values in
            var list = mpv_node_list(num: Int32(values.count), values: values.baseAddress, keys: nil)
            withUnsafeMutablePointer(to: &list) { list in
                var node = mpv_node()
                node.format = MPV_FORMAT_NODE_ARRAY
                node.u.list = list
                _ = mpv_set_property_async(handle, 0, name, MPV_FORMAT_NODE, &node)
            }
        }
    }

    // MARK: Teardown

    func shutDown() {
        queue.async { [self] in
            guard !isShutDown else { return }
            isShutDown = true
            // No callback runs once this returns.
            mpv_set_wakeup_callback(handle, nil, nil)
            // Waits for the video output, which needs a free main thread.
            mpv_terminate_destroy(handle)
            DispatchQueue.main.async { self.layer = nil }
            Unmanaged.passUnretained(self).release()    // the callback's retain
        }
    }

    // MARK: Events (queue only)

    private func drain() {
        while !isShutDown, let event = mpv_wait_event(handle, 0)?.pointee,
              event.event_id != MPV_EVENT_NONE {
            handleEvent(event)
        }
    }

    private func handleEvent(_ event: mpv_event) {
        switch event.event_id {
        case MPV_EVENT_FILE_LOADED:
            onEvent(.fileLoaded)
        case MPV_EVENT_PLAYBACK_RESTART:
            onEvent(.firstFrame)
        case MPV_EVENT_END_FILE:
            guard let end = event.data?.load(as: mpv_event_end_file.self) else { return }
            if end.reason == MPV_END_FILE_REASON_ERROR {
                onEvent(.failed(Self.text(end.error)))
            } else if end.reason == MPV_END_FILE_REASON_EOF {
                onEvent(.ended)
            }
        case MPV_EVENT_SET_PROPERTY_REPLY, MPV_EVENT_COMMAND_REPLY:
            if event.error < 0 { print("Lucid: request failed: \(Self.text(event.error))") }
        case MPV_EVENT_PROPERTY_CHANGE:
            guard let property = event.data?.load(as: mpv_event_property.self) else { return }
            handleProperty(property)
        default:
            break
        }
    }

    private func handleProperty(_ property: mpv_event_property) {
        // The format is MPV_FORMAT_NONE while a property has no value.
        guard let data = property.data else { return }
        let name = String(cString: property.name)
        switch property.format {
        case MPV_FORMAT_DOUBLE:
            let value = data.load(as: Double.self)
            // Changes on almost every frame, so pass on about four a second.
            if name == "time-pos", abs(value - lastTime) >= 0.25 {
                lastTime = value
                onEvent(.time(value))
            }
            if name == "duration" { onEvent(.duration(value)) }
        case MPV_FORMAT_FLAG:
            let value = data.load(as: CInt.self) != 0
            if name == "pause" { onEvent(.paused(value)) }
            if name == "paused-for-cache" { onEvent(.buffering(value)) }
            // With keep-open the file stays loaded, so there is no END_FILE.
            if name == "eof-reached", value { onEvent(.ended) }
        default:
            break
        }
    }

    private static func check(_ name: String, _ status: CInt) throws {
        guard status < 0 else { return }
        throw LucidPlayer.StartError.option(name: name, reason: text(status))
    }

    private static func text(_ status: CInt) -> String { String(cString: mpv_error_string(status)) }
}
