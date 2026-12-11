import Foundation

private final class VoiceShortcutHost: VoiceHost {
    var shown = false
    func voiceShow(status: String?, partial: String) { shown = true }
    func voiceCommit(_ text: String) { shown = true }
}

func runVoiceShortcutTests() {
    let voice = VoiceInput.shared
    let host = VoiceShortcutHost()
    let missingModel = state.supportDir.appendingPathComponent("missing-voice-model").path
    var config = WowtypeConfig()
    config.voice = true
    config.voiceKey = "F8"
    voice.configure(config, modelDir: missingModel)
    let f8 = VoiceKey(name: "F8")!
    check(!voice.keyEvent(keyCode: f8.keyCode, up: false, composing: false, host: host),
          "没有语音模型时快捷键不被拦截")
    check(!voice.isActive && !host.shown, "没有语音模型时不唤出语音")

    config.voiceKey = "Alt_R"
    voice.configure(config, modelDir: missingModel)
    let option = VoiceKey(name: "Alt_R")!
    voice.flagsChanged(keyCode: option.keyCode, rawFlags: option.deviceMask | option.genericMask,
                       composing: false, host: host)
    voice.flagsChanged(keyCode: option.keyCode, rawFlags: 0, composing: false, host: host)
    check(!voice.isActive && !host.shown, "没有语音模型时修饰键不唤出语音")

    config.voice = false
    config.voiceKey = "F8"
    voice.configure(config, modelDir: missingModel)
    check(voice.key == nil && !voice.keyEvent(keyCode: f8.keyCode, up: false, composing: false, host: host),
          "关闭语音后快捷键不被拦截")

    let model = state.supportDir.appendingPathComponent("voice-shortcut-test", isDirectory: true)
    try! FileManager.default.createDirectory(at: model, withIntermediateDirectories: true)
    FileManager.default.createFile(atPath: model.appendingPathComponent(VoiceModelInstaller.dict).path, contents: Data())
    FileManager.default.createFile(atPath: model.appendingPathComponent("model.xnet").path, contents: Data())
    config.voice = true
    voice.configure(config, modelDir: model.path)
    check(voice.key == f8, "开启语音且模型存在时保留快捷键")
    voice.cancel()
}
