import DownloadKit
import Foundation
import Testing
@testable import FetchThings

/// The App Sandbox changes: folders kept with bookmarks, downloads whose folder lost its access, and the relaunch that
/// must not run two instances on the same job files. The test host is itself sandboxed (Debug entitlements), so the
/// checks that depend on it run against the real sandbox.
@MainActor
@Suite("App Sandbox", .serialized)
struct SandboxTests {
    private func started(_ snapshots: [DownloadSnapshot], _ ctx: (model: AppModel, engine: FakeEngine, pasteboard: FakePasteboard, settings: AppSettings)) async -> Bool {
        ctx.model.start()
        _ = await eventually { await ctx.engine.calls.contains("load") }
        try? await Task.sleep(for: .milliseconds(30))
        for s in snapshots { await ctx.engine.send(.snapshot(s)) }
        return await eventually { ctx.model.flushEvents(); return ctx.model.downloads.count == snapshots.count }
    }

    private func throwawayDefaults() -> UserDefaults {
        let suite = "FetchThingsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    private func blocked(_ name: String, in folder: String) -> DownloadSnapshot {
        var download = snapshot(name, state: .failed, failure: "no permission")
        download.destinationDirectory = URL(filePath: folder, directoryHint: .isDirectory)
        download.failureKind = .folderAccessDenied
        return download
    }

    @Test func theTestHostRunsSandboxed() {
        #expect(UserFolders.isSandboxed, "the Debug entitlements must turn the sandbox on, or these tests check nothing")
    }

    @Test(.enabled(if: UserFolders.isSandboxed))
    func onlyDownloadsTheContainerAndRememberedFoldersCanBeWritten() throws {
        let access = FolderAccess(defaults: throwawayDefaults())
        #expect(access.canWrite(to: URL(filePath: UserFolders.downloadsPath).appending(path: "Sub")))
        #expect(access.canWrite(to: AppSettings.defaultDownloadFolder), "the container's Downloads link is the real Downloads")
        #expect(access.canWrite(to: URL(filePath: NSTemporaryDirectory())))
        #expect(!access.canWrite(to: URL(filePath: UserFolders.homePath).appending(path: "Movies")))
        #expect(!access.canWrite(to: URL(filePath: "/Volumes/Elsewhere")))
    }

    @Test func aGrantedFolderIsRememberedAcrossLaunches() throws {
        let defaults = throwawayDefaults()
        let folder = URL(filePath: NSTemporaryDirectory()).appending(path: "granted-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        FolderAccess(defaults: defaults).grant(folder)
        let relaunched = FolderAccess(defaults: defaults)
        relaunched.restore()
        #expect(relaunched.rememberedFolders == [FolderAccess.canonicalPath(of: folder)])
    }

    @Test func foldersStayWhileADownloadOrASettingUsesThem() throws {
        let defaults = throwawayDefaults()
        let root = URL(filePath: NSTemporaryDirectory()).appending(path: "forget-\(UUID().uuidString)", directoryHint: .isDirectory)
        let kept = root.appending(path: "Kept", directoryHint: .isDirectory)
        let parent = root.appending(path: "Parent", directoryHint: .isDirectory)
        let unused = root.appending(path: "Unused", directoryHint: .isDirectory)
        for folder in [kept, parent, unused] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        defer { try? FileManager.default.removeItem(at: root) }

        let access = FolderAccess(defaults: defaults)
        [kept, parent, unused].forEach(access.grant)
        // A download saves into a folder inside `parent`: access to the parent covers it, so the parent stays.
        access.forget(allExcept: [FolderAccess.canonicalPath(of: kept), FolderAccess.canonicalPath(of: parent) + "/Inner"])
        #expect(access.rememberedFolders == [FolderAccess.canonicalPath(of: kept), FolderAccess.canonicalPath(of: parent)])
        #expect(FolderAccess(defaults: defaults).rememberedFolders == access.rememberedFolders, "the change must be saved")
    }

    @Test func grantingAccessRetriesEveryDownloadInThatFolderAndNoOther() async {
        let ctx = makeModel()
        let one = blocked("one.zip", in: "/Volumes/Disk/Movies")
        let two = blocked("two.zip", in: "/Volumes/Disk/Movies/Sub")
        let elsewhere = blocked("three.zip", in: "/Volumes/Other")
        #expect(await started([one, two, elsewhere], ctx))
        #expect(ctx.model.needsFolderAccess(one))

        var askedFor: URL?
        ctx.model.chooseFolderForAccess = { folder in
            askedFor = folder
            return URL(filePath: "/Volumes/Disk/Movies", directoryHint: .isDirectory)
        }
        ctx.model.grantFolderAccess([one.id])

        #expect(askedFor == one.destinationDirectory, "the panel must open at the download's own folder")
        #expect(await eventually { await ctx.engine.calls.filter { $0.hasPrefix("resume") }.count == 2 })
        let resumed = await ctx.engine.calls.filter { $0.hasPrefix("resume") }
        #expect(Set(resumed) == ["resume \(one.id)", "resume \(two.id)"])
        await ctx.model.shutdown()
    }

    @Test func choosingAFolderThatDoesNotHoldTheDownloadRetriesNothing() async {
        let ctx = makeModel()
        let one = blocked("one.zip", in: "/Volumes/Disk/Movies")
        #expect(await started([one], ctx))

        ctx.model.chooseFolderForAccess = { _ in URL(filePath: "/Volumes/Disk/Music", directoryHint: .isDirectory) }
        ctx.model.grantFolderAccess([one.id])
        try? await Task.sleep(for: .milliseconds(100))

        #expect(ctx.model.alert != nil, "the user must be told why nothing happened")
        #expect(!(await ctx.engine.calls.contains { $0.hasPrefix("resume") }))
        await ctx.model.shutdown()
    }

    @Test(.enabled(if: UserFolders.isSandboxed))
    func aDownloadFolderOutOfReachFallsBackToDownloads() async {
        let ctx = makeModel { $0.downloadFolder = URL(filePath: "/Volumes/Gone/Downloads", directoryHint: .isDirectory) }
        ctx.model.prepareFolders()
        #expect(ctx.settings.downloadFolder == AppSettings.defaultDownloadFolder)
        #expect(ctx.model.draft.folder == AppSettings.defaultDownloadFolder)
        #expect(ctx.model.alert != nil)
    }

    @Test func aReachableDownloadFolderIsKept() async {
        let folder = AppSettings.defaultDownloadFolder.appending(path: "Sub", directoryHint: .isDirectory)
        let ctx = makeModel { $0.downloadFolder = folder }
        ctx.model.prepareFolders()
        #expect(ctx.settings.downloadFolder == folder)
        #expect(ctx.model.alert == nil)
    }

    /// The relaunch for a new language: the new instance loads the same job files at once, so this one must have
    /// stopped its transfers before the new one is opened, and quit only after that.
    @Test func relaunchingStopsTheTransfersBeforeOpeningTheNewInstance() async {
        let ctx = makeModel()
        ctx.model.start()
        _ = await eventually { await ctx.engine.calls.contains("load") }

        var steps: [String] = []
        ctx.model.openNewInstance = {
            steps.append(await ctx.engine.calls.contains("shutdown") ? "open after shutdown" : "open before shutdown")
        }
        ctx.model.terminate = { steps.append("terminate") }
        ctx.model.relaunch()

        #expect(await eventually { steps.count == 2 })
        #expect(steps == ["open after shutdown", "terminate"])
    }

    @Test func pathsAreShortenedAgainstTheRealHomeFolder() {
        let movies = URL(filePath: UserFolders.homePath).appending(path: "Movies/New", directoryHint: .isDirectory)
        #expect(movies.displayPath.hasPrefix("~/Movies/New"))
        #expect(URL(filePath: "/Volumes/Disk/Files").displayPath == "/Volumes/Disk/Files")
    }
}
