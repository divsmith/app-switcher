import Foundation
import Testing
@testable import AppSwitcherCore

private func temporaryStore() -> ConfigStore {
    ConfigStore(url: FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString)
        .appendingPathComponent("config.json"))
}

private let chrome = Shortcut(keyCode: 8, key: "C", bundleID: "com.google.Chrome", name: "Google Chrome")

@Test func missingFileGivesHyperAndNoShortcuts() {
    let (config, problems) = temporaryStore().load()
    #expect(config.leaderSymbols == "⌃⌥⇧⌘")
    #expect(config.shortcuts.isEmpty)
    #expect(problems.isEmpty)
}

@Test func savedConfigLoadsBack() throws {
    let store = temporaryStore()
    let config = Config(leader: [.control, .option], shortcuts: [chrome])
    try store.save(config)
    #expect(store.load().config == config)
}

@Test func duplicateKeysKeepTheFirst() {
    var other = chrome
    other.name = "Other"
    let (config, problems) = Config(shortcuts: [chrome, other]).sanitized()
    #expect(config.shortcuts == [chrome])
    #expect(problems.count == 1)
}

@Test func shiftOnlyOrEmptyLeaderIsReplaced() {
    #expect(Config(leader: [.shift]).sanitized().config.leader == Modifier.allCases)
    #expect(Config(leader: []).sanitized().config.leader == Modifier.allCases)
}

@Test func corruptFileIsMovedAsideNotOverwritten() throws {
    let store = temporaryStore()
    let folder = store.url.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data("{ nope".utf8).write(to: store.url)
    let (config, problems) = store.load()
    #expect(config == Config())
    #expect(problems.count == 1)
    let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
    #expect(names.count == 1 && names[0].hasPrefix("config.corrupt-"))
}
