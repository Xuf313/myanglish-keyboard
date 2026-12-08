import Foundation
import JavaScriptCore

public struct TypedWord: Equatable {
    public let typed: String
    public let chosen: String

    public init(typed: String, chosen: String) {
        self.typed = typed
        self.chosen = chosen
    }
}

public protocol CandidateSource: AnyObject {
    func candidates(for input: String, history: [TypedWord]) -> [String]
}

public extension CandidateSource {
    func candidates(for input: String) -> [String] { candidates(for: input, history: []) }
}

public enum EngineError: Error {
    case loadFailed(String)
}

public final class MyanglishEngine: CandidateSource {
    private let context: JSContext
    private let engine: JSValue
    private var lastException: String?

    public init(scriptURL: URL, dataURL: URL, englishWordCheck: ((String) -> Bool)? = nil) throws {
        let script: String
        let dataText: String
        do {
            script = try String(contentsOf: scriptURL, encoding: .utf8)
            dataText = try String(contentsOf: dataURL, encoding: .utf8)
        } catch {
            throw EngineError.loadFailed("cannot read resources: \(error.localizedDescription)")
        }
        guard let context = JSContext() else { throw EngineError.loadFailed("cannot create JSContext") }
        self.context = context
        var loadException: String?
        context.exceptionHandler = { _, exception in loadException = exception?.toString() }
        context.evaluateScript(script)
        context.setObject(dataText, forKeyedSubscript: "myanglishDataText" as NSString)
        var options = "{}"
        if let englishWordCheck {
            let checkBlock: @convention(block) (String) -> Bool = { word in englishWordCheck(word) }
            context.setObject(checkBlock, forKeyedSubscript: "myanglishIsEnglishWord" as NSString)
            options = "{ isEnglishWord: word => myanglishIsEnglishWord(word) }"
        }
        let created = context.evaluateScript("MyanglishEngine.createEngine(JSON.parse(myanglishDataText), \(options))")
        context.evaluateScript("delete myanglishDataText")
        if let loadException { throw EngineError.loadFailed(loadException) }
        guard let created, created.isObject, created.hasProperty("convert") else {
            throw EngineError.loadFailed("engine has no convert function")
        }
        engine = created
        context.exceptionHandler = { [weak self] _, exception in self?.lastException = exception?.toString() }
    }

    public func candidates(for input: String, history: [TypedWord]) -> [String] {
        lastException = nil
        let options = ["history": history.map { ["typed": $0.typed, "chosen": $0.chosen] }]
        guard let result = engine.invokeMethod("convert", withArguments: [input, options]), lastException == nil,
              let rows = result.toArray() as? [[String: Any]] else {
            if let lastException { NSLog("Myanglish convert failed: %@", lastException) }
            return []
        }
        return rows.compactMap { $0["text"] as? String }
    }
}
